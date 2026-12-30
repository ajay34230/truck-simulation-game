extends Node3D
class_name MountainWorld
## Deterministic, asset-free mountain corridor. Physics uses pose() rather than
## costly collision meshes: the road visual and vehicle model share this path.

const TOTAL_LENGTH: float = 10000.0
const SAMPLE_STEP: float = 5.0
const CHUNK_LENGTH: float = 250.0
const CHUNK_COUNT: int = 40
const STREAM_BEHIND: int = 2
const STREAM_AHEAD: int = 3
const SEED_VALUE: int = 452109
const BRIDGES: Array[Vector2] = [Vector2(3320.0, 3420.0), Vector2(7710.0, 7810.0)]
const TUNNEL: Vector2 = Vector2(6020.0, 6140.0)
const CHECKPOINTS: Array[float] = [1000.0, 2450.0, 4000.0, 5500.0, 7200.0, 8700.0]
# Heading controls are in degrees. Smooth reversals create deliberate, broad
# mountain hairpins while the remaining legs are relaxed delivery roads.
const HEADING_KEYS: Array[Vector2] = [
	Vector2(0, 0), Vector2(170, 0), Vector2(450, 43), Vector2(680, 22),
	Vector2(950, 68), Vector2(1240, 68), Vector2(1400, -73), Vector2(1730, -73),
	Vector2(1890, 70), Vector2(2210, 70), Vector2(2370, -68), Vector2(2640, -68),
	Vector2(2850, -20), Vector2(3100, 18), Vector2(3350, 18), Vector2(3570, -27),
	Vector2(3950, -36), Vector2(4190, 65), Vector2(4470, 65), Vector2(4630, -75),
	Vector2(4920, -75), Vector2(5095, 55), Vector2(5370, 55), Vector2(5650, 14),
	Vector2(5900, -20), Vector2(6250, -20), Vector2(6650, 30), Vector2(7000, 69),
	Vector2(7230, 69), Vector2(7420, -48), Vector2(7650, -48), Vector2(7900, -16),
	Vector2(8200, 61), Vector2(8480, 61), Vector2(8650, -70), Vector2(8860, -70),
	Vector2(9060, 30), Vector2(9400, 14), Vector2(9750, 0), Vector2(10000, 0)
]

var total_length: float = TOTAL_LENGTH
var _positions: PackedVector3Array = PackedVector3Array()
var _forwards: PackedVector3Array = PackedVector3Array()
var _widths: PackedFloat32Array = PackedFloat32Array()
var _slopes: PackedFloat32Array = PackedFloat32Array()
var _active_chunks: Dictionary = {}
var _stream_center: int = -100
var _quality_index: int = 1
var _density_override: int = -1
var _geometry_material: StandardMaterial3D
var _foliage_mesh: CylinderMesh
var _trunk_mesh: CylinderMesh
var _rock_mesh: SphereMesh
var _post_mesh: BoxMesh
var _peak_mesh: ArrayMesh
var _wood_material: StandardMaterial3D
var _leaf_material: StandardMaterial3D
var _rock_material: StandardMaterial3D
var _post_material: StandardMaterial3D
var _peak_material: StandardMaterial3D
var _building_material: StandardMaterial3D
var _roof_material: StandardMaterial3D
var _sign_material: StandardMaterial3D

func _ready() -> void:
	_ensure_route()
	_ensure_resources()

func _ensure_route() -> void:
	if not _positions.is_empty():
		return
	var count: int = int(TOTAL_LENGTH / SAMPLE_STEP) + 1
	var position_value := Vector3(0.0, 145.0, 0.0)
	for i in range(count):
		var s: float = float(i) * SAMPLE_STEP
		var heading: float = _heading(s)
		var slope: float = _grade(s)
		var f := Vector3(sin(heading), slope, -cos(heading)).normalized()
		_positions.append(position_value)
		_forwards.append(f)
		_widths.append(_road_width(s))
		_slopes.append(slope)
		if i < count - 1:
			var next_s: float = s + SAMPLE_STEP * 0.5
			var next_heading: float = _heading(next_s)
			var next_grade: float = _grade(next_s)
			var next_f := Vector3(sin(next_heading), next_grade, -cos(next_heading)).normalized()
			position_value += next_f * SAMPLE_STEP

func _heading(s: float) -> float:
	for i in range(HEADING_KEYS.size() - 1):
		var a: Vector2 = HEADING_KEYS[i]
		var b: Vector2 = HEADING_KEYS[i + 1]
		if s <= b.x:
			var u: float = clampf((s - a.x) / (b.x - a.x), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			return deg_to_rad(lerpf(a.y, b.y, u))
	return 0.0

func _grade(s: float) -> float:
	# Strong but drivable Himalayan slopes; ease into/out of endpoint pads.
	var blend_value: float = smoothstep(0.0, 180.0, s) * (1.0 - smoothstep(9800.0, 10000.0, s))
	var rise: float = 0.021 + 0.057 * sin(s / 490.0) + 0.024 * sin(s / 119.0) + 0.012 * sin(s / 310.0)
	return clampf(rise, -0.079, 0.095) * blend_value

func _road_width(s: float) -> float:
	var base: float = 7.1 + 0.65 * sin(s / 340.0)
	var endpoint_blend: float = maxf(1.0 - smoothstep(90.0, 160.0, s), smoothstep(9825.0, 9895.0, s))
	if endpoint_blend > 0.0:
		return lerpf(base, 9.5, endpoint_blend)
	if _is_bridge(s):
		return 7.0
	if _is_tunnel(s):
		return 7.8
	return clampf(base, 6.45, 7.75)

func pose(s: float) -> Dictionary:
	_ensure_route()
	var q: float = clampf(s, 0.0, TOTAL_LENGTH) / SAMPLE_STEP
	var i: int = mini(int(floor(q)), _positions.size() - 2)
	var blend_value: float = q - float(i)
	var forward_value: Vector3 = _forwards[i].lerp(_forwards[i + 1], blend_value).normalized()
	var right: Vector3 = forward_value.cross(Vector3.UP).normalized()
	return {
		"position": _positions[i].lerp(_positions[i + 1], blend_value),
		"forward": forward_value,
		"right": right,
		"slope": lerpf(_slopes[i], _slopes[i + 1], blend_value),
		"width": lerpf(_widths[i], _widths[i + 1], blend_value)
	}

func active_chunk_count() -> int:
	return _active_chunks.size()

func update_stream(s: float) -> void:
	_ensure_route()
	_ensure_resources()
	var center: int = clampi(int(floor(clampf(s, 0.0, TOTAL_LENGTH) / CHUNK_LENGTH)), 0, CHUNK_COUNT - 1)
	if center == _stream_center:
		return
	_stream_center = center
	var first: int = maxi(0, center - STREAM_BEHIND)
	var last: int = mini(CHUNK_COUNT - 1, center + STREAM_AHEAD)
	for old_key in _active_chunks.keys():
		var old: int = int(old_key)
		if old < first or old > last:
			var old_node: Node3D = _active_chunks[old]
			_active_chunks.erase(old)
			remove_child(old_node)
			old_node.queue_free()
	for chunk_index in range(first, last + 1):
		if not _active_chunks.has(chunk_index):
			var chunk: Node3D = _build_chunk(chunk_index)
			_active_chunks[chunk_index] = chunk
			add_child(chunk)
			_apply_chunk_quality(chunk)

func set_quality(index: int) -> void:
	_quality_index = clampi(index,0,3)
	for chunk in _active_chunks.values():
		_apply_chunk_quality(chunk)

func set_vegetation_density(index: int) -> void:
	_density_override = clampi(index,0,2)
	for chunk in _active_chunks.values(): _apply_chunk_quality(chunk)

func _apply_chunk_quality(chunk: Node3D) -> void:
	var density: float = [0.38,0.68,1.0,1.0][_quality_index]
	if _density_override >= 0: density = float([0.0,0.45,1.0][_density_override])
	for node in chunk.get_children():
		if node is MultiMeshInstance3D and str(node.name) in ["Trees","TreeTrunks","RockInstances"]:
			node.multimesh.visible_instance_count = ceili(node.multimesh.instance_count*density)

func _material(color_value: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_value
	mat.roughness = 1.0
	return mat

func _ensure_resources() -> void:
	if _geometry_material != null:
		return
	_geometry_material = _material(Color.WHITE)
	_geometry_material.vertex_color_use_as_albedo = true
	_geometry_material.vertex_color_is_srgb = true
	_geometry_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wood_material = _material(Color(0.23, 0.16, 0.10))
	_leaf_material = _material(Color(0.18, 0.35, 0.19))
	_rock_material = _material(Color(0.44, 0.43, 0.39))
	_post_material = _material(Color(0.77, 0.76, 0.67))
	_peak_material = _material(Color(0.41, 0.48, 0.46))
	_building_material = _material(Color(0.58, 0.53, 0.40))
	_roof_material = _material(Color(0.27, 0.35, 0.38))
	_sign_material = _material(Color(0.12, 0.47, 0.33))
	_foliage_mesh = CylinderMesh.new()
	_foliage_mesh.top_radius = 0.05
	_foliage_mesh.bottom_radius = 0.9
	_foliage_mesh.height = 3.3
	_foliage_mesh.radial_segments = 5
	_foliage_mesh.rings = 1
	_foliage_mesh.material = _leaf_material
	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.10
	_trunk_mesh.bottom_radius = 0.16
	_trunk_mesh.height = 1.8
	_trunk_mesh.radial_segments = 5
	_trunk_mesh.rings = 1
	_trunk_mesh.material = _wood_material
	_rock_mesh = SphereMesh.new()
	_rock_mesh.radius = 1.0
	_rock_mesh.height = 2.0
	_rock_mesh.radial_segments = 6
	_rock_mesh.rings = 2
	_rock_mesh.material = _rock_material
	_post_mesh = BoxMesh.new()
	_post_mesh.size = Vector3(0.11, 0.91, 0.12)
	_post_mesh.material = _post_material
	_peak_mesh = _make_peak_mesh()

func _make_peak_mesh() -> ArrayMesh:
	# One reusable faceted mountain silhouette for all far scenery.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boundary: Array[Vector3] = [
		Vector3(-0.9, 0, -0.7), Vector3(0.1, 0, -1.0), Vector3(1, 0, -0.65),
		Vector3(0.95, 0, 0.55), Vector3(-0.15, 0, 1.0), Vector3(-1, 0, 0.35)
	]
	var mid: Array[Vector3] = [
		Vector3(-0.54, 0.46, -0.38), Vector3(0.04, 0.63, -0.43), Vector3(0.50, 0.42, -0.26),
		Vector3(0.42, 0.58, 0.28), Vector3(-0.1, 0.40, 0.45), Vector3(-0.52, 0.65, 0.13)
	]
	var tip := Vector3(-0.17, 1.0, 0.08)
	for i in range(boundary.size()):
		var j: int = (i + 1) % boundary.size()
		var shade_value: float = 0.83 + (float(i % 3) * 0.09)
		var base_color := Color(0.43, 0.49, 0.48) * shade_value
		base_color.a = 1.0
		_quad(st, boundary[i], boundary[j], mid[i], mid[j], base_color)
		_triangle(st, mid[i], mid[j], tip, Color(0.52, 0.59, 0.58) * shade_value)
	st.generate_normals()
	st.set_material(_geometry_material)
	return st.commit()

func _is_bridge(s: float) -> bool:
	for span: Vector2 in BRIDGES:
		if s >= span.x and s < span.y:
			return true
	return false

func _is_tunnel(s: float) -> bool:
	return s >= TUNNEL.x and s < TUNNEL.y

func _point(s: float, offset: float, dy: float = 0.0) -> Vector3:
	var p: Dictionary = pose(s)
	var position_value: Vector3 = p["position"]
	var right_value: Vector3 = p["right"]
	return position_value + right_value * offset + Vector3.UP * dy

func _terrain_point(s: float, side: float, distance_index: int) -> Vector3:
	var p: Dictionary = pose(s)
	var width: float = float(p["width"]) * 0.5
	var layers: Array[float] = [0.8, 3.2, 9.5, 20.0, 37.0, 100.0]
	var distances: Array[float] = [0.0, 0.5, 1.1, 1.6, 1.8, 3.0]
	var distance: float = layers[distance_index]
	var uphill: float = -side * sin((s + 445.0) / 730.0)
	# Both sides slope variably, with steep valley drop on either side.
	var steepness: float = 1.0 + 0.8 * sin(s / 318.0 + side * 2.0)
	var height_value: float = uphill * distance * steepness * 0.68
	var noise_value: float = sin(s / 18.6 + side * 2.5) * distances[distance_index]
	noise_value += sin(s / 47.0 + side * 4.2) * distances[distance_index] * 1.5
	if distance_index == 0:
		height_value = -0.18
	elif distance_index == 1:
		height_value *= 0.52
	elif distance_index == 5:
		height_value = -48.0 + 10.0 * sin(s / 220.0 + side)
	if _is_bridge(s):
		height_value = -16.0 - distance * 0.32
	var right_value: Vector3 = p["right"]
	var center: Vector3 = p["position"]
	return center + right_value * side * (width + distance) + Vector3.UP * (height_value + noise_value)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color_value: Color) -> void:
	var safe_color := color_value
	safe_color.a = 1.0
	st.set_color(safe_color); st.add_vertex(a)
	st.set_color(safe_color); st.add_vertex(b)
	st.set_color(safe_color); st.add_vertex(c)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color) -> void:
	# Godot's front-face winding is clockwise. Culling is intentionally off
	# to keep both sides of mountain cut faces visible.
	_triangle(st, a, c, b, color_value)
	_triangle(st, b, c, d, color_value)

func _offset_range_quad(st: SurfaceTool, s0: float, s1: float, side0: float, side1: float, height: float, color_value: Color) -> void:
	_quad(st, _point(s0, side0, height), _point(s0, side1, height), _point(s1, side0, height), _point(s1, side1, height), color_value)

func _build_chunk(chunk_index: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "RoadChunk_%02d" % chunk_index
	var start: float = float(chunk_index) * CHUNK_LENGTH
	var end: float = minf(start + CHUNK_LENGTH, TOTAL_LENGTH)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_VALUE + chunk_index * 1931
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var peaks: Array[Transform3D] = []
	var sections: int = int(round((end - start) / SAMPLE_STEP))
	for i in range(sections):
		var s0: float = start + float(i) * SAMPLE_STEP
		var s1: float = s0 + SAMPLE_STEP
		var mid: float = (s0 + s1) * 0.5
		var p0: Dictionary = pose(s0)
		var p1: Dictionary = pose(s1)
		var w0: float = float(p0["width"]) * 0.5
		var w1: float = float(p1["width"]) * 0.5
		var road_shade: float = 0.98 + 0.025 * sin(mid / 20.0)
		_quad(geometry, _point(s0, -w0), _point(s0, w0), _point(s1, -w1), _point(s1, w1), Color(0.22, 0.235, 0.235) * road_shade)
		# Compact dashed centreline (one dash for every two samples).
		if int(s0 / SAMPLE_STEP) % 2 == 0:
			_offset_range_quad(geometry, s0 + 0.6, s1 - 1.0, -0.07, 0.07, 0.023, Color(0.91, 0.80, 0.40))
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			var edge0: float = side * (w0 - 0.13)
			var edge1: float = side * (w1 - 0.13)
			_quad(geometry, _point(s0, edge0 - 0.045, 0.021), _point(s0, edge0 + 0.045, 0.021), _point(s1, edge1 - 0.045, 0.021), _point(s1, edge1 + 0.045, 0.021), Color(0.84, 0.85, 0.80))
			# Shoulder and layered low-poly terrain. Bridge shoulders stay on the deck.
			_quad(geometry, _point(s0, side * w0), _point(s0, side * (w0 + 0.8), -0.18), _point(s1, side * w1), _point(s1, side * (w1 + 0.8), -0.18), Color(0.52, 0.45, 0.33))
			if not _is_bridge(mid):
				for layer_index in range(5):
					var a: Vector3 = _terrain_point(s0, side, layer_index)
					var b: Vector3 = _terrain_point(s0, side, layer_index + 1)
					var c: Vector3 = _terrain_point(s1, side, layer_index)
					var d: Vector3 = _terrain_point(s1, side, layer_index + 1)
					var noise: float = 0.91 + 0.13 * rng.randf()
					var hill: float = -side * sin((mid + 445.0) / 730.0)
					var terrain_color := Color(0.36, 0.43, 0.30)
					if layer_index == 0:
						terrain_color = Color(0.47, 0.42, 0.32)
					elif absf(hill) > 0.65 and layer_index > 1:
						terrain_color = Color(0.43, 0.43, 0.38)
					_quad(geometry, a, b, c, d, terrain_color * noise)
			else:
				# Visible deck side / structure without collision overhead.
				_quad(geometry, _point(s0, side * (w0 + 0.8), -0.18), _point(s0, side * (w0 + 0.8), -0.9), _point(s1, side * (w1 + 0.8), -0.18), _point(s1, side * (w1 + 0.8), -0.9), Color(0.5, 0.49, 0.44))
			var cliffside: bool = _is_bridge(mid) or side * sin((mid + 445.0) / 730.0) > 0.42
			if cliffside and not _is_tunnel(mid):
				var rail0: float = side * (w0 + 0.62)
				var rail1: float = side * (w1 + 0.62)
				_quad(geometry, _point(s0, rail0, 0.63), _point(s0, rail0, 0.83), _point(s1, rail1, 0.63), _point(s1, rail1, 0.83), Color(0.67, 0.67, 0.61))
				posts.append(Transform3D(Basis.IDENTITY, _point(s0, rail0, 0.40)))
		if _is_tunnel(mid):
			_add_tunnel_section(geometry, s0, s1, w0, w1)
		if _is_bridge(mid) and int(s0) % 20 == 0:
			_add_box(chunk, Vector3(7.5, 15.0, 1.3), _point(s0, 0, -8.2), _rock_material, float(atan2(Vector3(p0["forward"]).x, -Vector3(p0["forward"]).z)))
		# Sparse deterministic scenery instance batches; no individual scene nodes.
		if i % 4 == 0 and not _is_bridge(mid) and not _is_tunnel(mid):
			for side_value in [-1.0, 1.0]:
				var side: float = float(side_value)
				var tpos: Vector3 = _terrain_point(mid, side, rng.randi_range(1, 3))
				if rng.randf() < 0.46 and absf(tpos.y - Vector3(p0["position"]).y) < 13.0:
					var scale_value: float = rng.randf_range(0.75, 1.65)
					var angle: float = rng.randf_range(0.0, TAU)
					var tree_basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * scale_value)
					trees.append(Transform3D(tree_basis, tpos + Vector3.UP * 2.45 * scale_value))
					trunks.append(Transform3D(tree_basis, tpos + Vector3.UP * 0.78 * scale_value))
				else:
					var rock_scale := Vector3(rng.randf_range(0.55, 1.5), rng.randf_range(0.35, 0.95), rng.randf_range(0.45, 1.7))
					rocks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(rock_scale), tpos + Vector3.UP * 0.31))
	geometry.generate_normals()
	geometry.set_material(_geometry_material)
	var road := MeshInstance3D.new()
	road.name = "RoadTerrainMarkings"
	road.mesh = geometry.commit()
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(road)
	# Distant low-poly peaks are shared geometry, not heavy terrain meshes.
	for i in range(4):
		var s: float = rng.randf_range(start, end)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var distance: float = rng.randf_range(190.0, 310.0)
		var location: Vector3 = _point(s, side * distance, rng.randf_range(-65.0, -28.0))
		var sc := Vector3(rng.randf_range(70.0, 120.0), rng.randf_range(55.0, 145.0), rng.randf_range(75.0, 120.0))
		# Avoid drawing across a neighbouring hairpin. Sample the entire route
		# sparsely (already cached) before placing the decorative peak.
		var clear: bool = true
		for j in range(0, _positions.size(), 8):
			var near: Vector3 = _positions[j]
			if Vector2(location.x - near.x, location.z - near.z).length_squared() < pow(maxf(sc.x, sc.z) * 1.2 + 20.0, 2.0):
				clear = false
				break
		if clear:
			peaks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(sc), location))
	_add_multimesh(chunk, "GuardPosts", _post_mesh, posts)
	_add_multimesh(chunk, "Trees", _foliage_mesh, trees)
	_add_multimesh(chunk, "TreeTrunks", _trunk_mesh, trunks)
	_add_multimesh(chunk, "RockInstances", _rock_mesh, rocks)
	_add_multimesh(chunk, "MountainSilhouettes", _peak_mesh, peaks)
	for checkpoint: float in CHECKPOINTS:
		if checkpoint >= start and checkpoint < end:
			_add_checkpoint(chunk, checkpoint)
	if chunk_index == 0:
		_add_depot(chunk, 38.0, false)
	if chunk_index == CHUNK_COUNT - 1:
		_add_depot(chunk, 9945.0, true)
	return chunk

func _add_tunnel_section(st: SurfaceTool, s0: float, s1: float, w0: float, w1: float) -> void:
	# Polygonal arch with clear inner road space and open portals on both ends.
	var ends0: Array[Vector2] = [Vector2(-w0 - 0.65, 0.0), Vector2(-w0 - 0.65, 4.3), Vector2(-w0 * 0.55, 5.7), Vector2(w0 * 0.55, 5.7), Vector2(w0 + 0.65, 4.3), Vector2(w0 + 0.65, 0.0)]
	var ends1: Array[Vector2] = [Vector2(-w1 - 0.65, 0.0), Vector2(-w1 - 0.65, 4.3), Vector2(-w1 * 0.55, 5.7), Vector2(w1 * 0.55, 5.7), Vector2(w1 + 0.65, 4.3), Vector2(w1 + 0.65, 0.0)]
	for i in range(ends0.size() - 1):
		_quad(st, _point(s0, ends0[i].x, ends0[i].y), _point(s0, ends0[i + 1].x, ends0[i + 1].y), _point(s1, ends1[i].x, ends1[i].y), _point(s1, ends1[i + 1].x, ends1[i + 1].y), Color(0.30, 0.31, 0.30))

func _add_multimesh(parent: Node3D, name_value: String, mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in range(transforms.size()):
		batch.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = name_value
	instance.multimesh = batch
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _add_box(parent: Node3D, size: Vector3, origin: Vector3, material: Material, yaw: float = 0.0) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.position = origin
	instance.rotation.y = yaw
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _add_checkpoint(parent: Node3D, s: float) -> void:
	var p: Dictionary = pose(s)
	var f: Vector3 = p["forward"]
	var yaw: float = atan2(-f.x, -f.z)
	var side: float = float(p["width"]) * 0.5 + 1.25
	_add_box(parent, Vector3(0.14, 2.3, 0.14), _point(s, side, 1.12), _post_material, yaw)
	_add_box(parent, Vector3(1.5, 0.68, 0.13), _point(s, side, 2.2), _sign_material, yaw)
	var label := Label3D.new()
	label.text = "%d km" % int(round(s / 1000.0))
	label.font_size = 34
	label.pixel_size = 0.009
	label.modulate = Color.WHITE
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = _point(s, side, 2.2)
	label.no_depth_test = false
	parent.add_child(label)

func _add_depot(parent: Node3D, s: float, destination: bool) -> void:
	var p: Dictionary = pose(s)
	var f: Vector3 = p["forward"]
	var yaw: float = atan2(-f.x, -f.z)
	var side: float = float(p["width"]) * 0.5 + 9.0
	_add_box(parent, Vector3(15.5, 0.22, 38.0), _point(s, side - 3.0, -0.08), _rock_material, yaw)
	_add_box(parent, Vector3(13.0, 4.6, 21.0), _point(s, side + 3.4, 2.3), _building_material, yaw)
	_add_box(parent, Vector3(13.6, 0.45, 21.6), _point(s, side + 3.4, 4.74), _roof_material, yaw)
	for i in range(3):
		_add_box(parent, Vector3(0.13, 3.1, 4.0), _point(s - 6.0 + float(i) * 6.0, side - 3.17, 1.56), _roof_material, yaw)
	var label := Label3D.new()
	label.text = "DESTINATION" if destination else "MOUNTAIN CARGO"
	label.font_size = 38
	label.pixel_size = 0.025
	label.modulate = Color(1.0, 0.93, 0.67)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = _point(s, side - 2.5, 5.65)
	parent.add_child(label)
