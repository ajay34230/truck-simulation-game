extends Node3D
class_name MountainWorld
## Deterministic, asset-free mountain corridor. Physics uses pose() rather than
## costly collision meshes: the road visual and vehicle model share this path.

const Catalog = preload("res://scripts/region_catalog.gd")
const SurfaceProfile = preload("res://scripts/road_surface.gd")
const Suspension = preload("res://scripts/truck_suspension.gd")
const RoadsideScript = preload("res://scripts/roadside.gd")
const TOTAL_LENGTH: float = 10000.0
const SAMPLE_STEP: float = 5.0
const CHUNK_LENGTH: float = 250.0
const CHUNK_COUNT: int = 40
const STREAM_BEHIND: int = 2
const STREAM_AHEAD: int = 3
const SEED_VALUE: int = 452109
const CAMERA_COLLISION_LAYER: int = 1024
const TURN_BAY_WIDTH: float = 24.0
const TURN_BAY_HALF: float = 55.0
const TURN_BAY_CORE_HALF: float = 30.0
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

var region_id: int = 0
var total_length: float = TOTAL_LENGTH
var _region: Dictionary = Catalog.get_region(0)
var _headings: Array[Vector2] = []
var _bridges: Array[Dictionary] = []
var _tunnel: Vector2 = TUNNEL
var _checkpoints: Array[float] = []
var _turning_bays: Array[Dictionary] = []
var _chunk_count: int = CHUNK_COUNT
var _positions: PackedVector3Array = PackedVector3Array()
var _forwards: PackedVector3Array = PackedVector3Array()
var _widths: PackedFloat32Array = PackedFloat32Array()
var _slopes: PackedFloat32Array = PackedFloat32Array()
var _curves: PackedFloat32Array = PackedFloat32Array() # rad/m, right turn positive
var roadside: Roadside = null # road edges, open strips and everything solid
var _falling: Array[Dictionary] = []
var _frames: Dictionary = {} # bypass position and right vector by (s, id)
var _rows: Dictionary = {} # drawn cross-sections of the strips by (station, side)
var _crate_mesh: BoxMesh
var _tuft_mesh: ArrayMesh
var _active_chunks: Dictionary = {}
var _stream_center: int = -100
## While driving, a new chunk is built in pieces of about SLICE_USEC per frame (main.gd switches this on).
const SLICE_USEC: int = 2000
signal _slice
var build_in_pieces: bool = false
var slowest_slice_usec: int = 0
var _slice_start: int = 0
var _building: Dictionary = {}
var _quality_index: int = 1
var _density_override: int = -1
var _geometry_material: StandardMaterial3D
var _road_material: StandardMaterial3D
var _pine_impostor: ArrayMesh
var _foliage_mesh: CylinderMesh
var _trunk_mesh: CylinderMesh
var _rock_mesh: SphereMesh
var _post_mesh: BoxMesh
var _peak_mesh: ArrayMesh
var _horizon_peak_mesh: ArrayMesh
var _wood_material: StandardMaterial3D
var _leaf_material: StandardMaterial3D
var _rock_material: StandardMaterial3D
var _post_material: StandardMaterial3D
var _peak_material: StandardMaterial3D
var _building_material: StandardMaterial3D
var _roof_material: StandardMaterial3D
var _sign_material: StandardMaterial3D
var _prop_mesh: BoxMesh
var _roof_mesh: BoxMesh
var _water_material: StandardMaterial3D

func _ready() -> void:
	_ensure_route()
	_ensure_resources()

func get_region_info() -> Dictionary:
	return _region.duplicate(true)

func configure_region(id: int) -> void:
	region_id = clampi(id,0,Catalog.REGIONS.size()-1)
	_region = Catalog.get_region(region_id)
	total_length = float(_region.length)
	_chunk_count = ceili(total_length / CHUNK_LENGTH)
	for chunk in _active_chunks.values():
		remove_child(chunk)
		chunk.queue_free()
	_active_chunks.clear(); _building.clear()
	_stream_center = -100
	_positions.clear(); _forwards.clear(); _widths.clear(); _slopes.clear(); _curves.clear()
	roadside = null; _falling.clear(); _frames.clear(); _rows.clear()
	_headings.clear(); _bridges.clear(); _checkpoints.clear(); _turning_bays.clear()
	_geometry_material = null
	_ensure_route()
	_ensure_resources()

func _make_bridge(id: int, start: float, end: float, speed: float, limit_kg: float, single: bool, side: float, offset_value: float, width_value: float) -> Dictionary:
	return {"id":id,"start":start,"end":end,"speed_kmh":speed,"max_mass_kg":limit_kg,"single_lane":single,"width":width_value,"branch_id":id,"branch_start":start-220.0,"branch_end":end+220.0,"detour_side":side,"branch_speed_kmh":40.0,"branch_length":0.0,"branch_offset":offset_value}

func _prepare_region() -> void:
	if not _bridges.is_empty(): return
	if region_id == 0:
		_bridges = [_make_bridge(1,3320.0,3420.0,22.0,8000.0,true,1.0,76.0,4.9),_make_bridge(2,7710.0,7810.0,30.0,12000.0,true,-1.0,72.0,5.4)]
		_headings = HEADING_KEYS.duplicate()
		_tunnel = TUNNEL
		_checkpoints = CHECKPOINTS.duplicate()
	else:
		var center: float = snappedf(total_length * 0.43,SAMPLE_STEP)
		var span: float = 80.0 if region_id in [2,5,8] else 100.0
		var heavy: float = 9500.0 if region_id in [2,8] else 7600.0
		var one_lane: bool = region_id not in [2,8]
		_bridges = [_make_bridge(1,center-span*0.5,center+span*0.5,24.0 if one_lane else 38.0,heavy,one_lane,-1.0 if region_id%2==1 else 1.0,68.0 if region_id in [2,5,8] else 76.0,5.1 if one_lane else 8.4)]
		_tunnel = Vector2(-1.0,-1.0)
		if region_id in [4,7,9]:
			var tunnel_start: float = snappedf(total_length*0.71,SAMPLE_STEP)
			_tunnel = Vector2(tunnel_start,tunnel_start+90.0)
		for k in range(1000,int(total_length),1000): _checkpoints.append(float(k))
		# Alternating broad heading targets; longitudinal progress remains positive.
		var rng := RandomNumberGenerator.new(); rng.seed = SEED_VALUE + region_id*104729
		_headings.append(Vector2(0.0,0.0)); _headings.append(Vector2(150.0,0.0))
		var spacing: float = float(_region.turn_spacing)
		var heading_max: float = float(_region.turn)
		var s: float = 150.0
		var side: float = 1.0 if region_id%2==0 else -1.0
		while s < total_length - 340.0:
			var heading_next: float = s+spacing*rng.randf_range(0.9,1.2)
			if heading_next>total_length-315.0: break
			s = heading_next
			_headings.append(Vector2(s,side*heading_max*rng.randf_range(0.48,1.0)))
			# Holding a leg between reversals makes curves feel deliberate.
			if s+70.0 < total_length-315.0:
				s += spacing*0.26
				_headings.append(Vector2(s,_headings[-1].y))
			side *= -1.0
		_headings.append(Vector2(total_length-160.0,0.0)); _headings.append(Vector2(total_length,0.0))

func _ensure_route() -> void:
	if not _positions.is_empty(): return
	_prepare_region()
	_prepare_turning_bays()
	var count: int = int(total_length / SAMPLE_STEP) + 1
	var position_value := Vector3(0.0, float(_region.base_y), 0.0)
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
	for i in range(count):
		var a: Vector3 = _forwards[i]; var b: Vector3 = _forwards[mini(i+1,count-1)]
		_curves.append(Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))/SAMPLE_STEP)
	for bridge: Dictionary in _bridges:
		var length_m: float = 0.0
		var last: Vector3 = _branch_position(float(bridge.branch_start),bridge)
		for j in range(int(bridge.branch_start)+5,int(bridge.branch_end)+1,5):
			var current: Vector3 = _branch_position(float(j),bridge)
			length_m += last.distance_to(current); last = current
		bridge.branch_length = length_m
	roadside = RoadsideScript.new(self)
	roadside.build()

func _base_heading(s: float) -> float:
	var value: float = 0.0
	for i in range(_headings.size() - 1):
		var a: Vector2 = _headings[i]
		var b: Vector2 = _headings[i + 1]
		if s <= b.x:
			var u: float = clampf((s - a.x) / maxf(b.x - a.x,0.001), 0.0, 1.0)
			u = u*u*(3.0-2.0*u)
			value = deg_to_rad(lerpf(a.y,b.y,u)); break
	# The non-Himalayan bypasses occupy broad, nearly-straight approaches.
	if region_id != 0:
		for bridge: Dictionary in _bridges:
			var flatten: float = smoothstep(float(bridge.branch_start)-170.0,float(bridge.branch_start),s)*(1.0-smoothstep(float(bridge.branch_end),float(bridge.branch_end)+170.0,s))
			value = lerpf(value,0.0,flatten)
	return value

func _bay_clear(center: float) -> bool:
	var lo: float = center-TURN_BAY_HALF
	var hi: float = center+TURN_BAY_HALF
	if lo<205.0 or hi>total_length-180.0: return false
	for b: Dictionary in _bridges:
		if hi>=float(b.branch_start)-90.0 and lo<=float(b.branch_end)+90.0: return false
	if _tunnel.x>=0.0 and hi>=_tunnel.x-90.0 and lo<=_tunnel.y+90.0: return false
	for b: Dictionary in _turning_bays:
		if absf(center-float(b.center))<440.0: return false
	# Keep the flat pad free of the regular potholes/speed-breakers.
	var hazard: Dictionary=SurfaceProfile.hazard(center,region_id)
	if not hazard.is_empty() and absf(center-float(hazard.center))<TURN_BAY_HALF+12.0: return false
	return true

func _prepare_turning_bays() -> void:
	if not _turning_bays.is_empty(): return
	# Plan distributed pads on genuinely straight/near-straight existing legs.
	# The candidate scan examines original heading controls, never a modified pad.
	for target_raw in range(800,int(total_length)-250,1100):
		var target: float=float(target_raw)
		var best: float=-1.0
		var best_score: float=1.0e9
		for c_raw in range(maxi(260,target_raw-510),mini(int(total_length)-230,target_raw+511),5):
			var center: float=float(c_raw)
			if not _bay_clear(center): continue
			var heading: float=_base_heading(center)
			var max_dev: float=0.0
			var core_dev: float=0.0
			for d in range(-55,56,10):
				var deviation: float=absf(_base_heading(center+float(d))-heading)
				max_dev=maxf(max_dev,deviation)
				if abs(d)<=30: core_dev=maxf(core_dev,deviation)
			if max_dev>deg_to_rad(14.0) or core_dev>deg_to_rad(5.0): continue
			var score: float=max_dev*100.0+core_dev*100.0+absf(center-target)*0.012
			if score<best_score: best_score=score; best=center
		if best>=0.0:
			_turning_bays.append({"id":_turning_bays.size()+1,"center":best,"start":best-TURN_BAY_HALF,"end":best+TURN_BAY_HALF,"flat_start":best-TURN_BAY_CORE_HALF,"flat_end":best+TURN_BAY_CORE_HALF,"width":TURN_BAY_WIDTH,"heading":_base_heading(best)})

func _turning_bay_at(s: float) -> Dictionary:
	for bay: Dictionary in _turning_bays:
		if s>=float(bay.start) and s<=float(bay.end): return bay
	return {}

func _bay_blend(s: float,bay: Dictionary) -> float:
	return smoothstep(float(bay.start),float(bay.flat_start),s)*(1.0-smoothstep(float(bay.flat_end),float(bay.end),s))

func turning_bays() -> Array[Dictionary]:
	_ensure_route()
	return _turning_bays.duplicate(true)

func turning_bay_info(s: float) -> Dictionary:
	_ensure_route()
	return _turning_bay_at(s).duplicate()

func _heading(s: float) -> float:
	var value: float=_base_heading(s)
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): value=lerpf(value,float(bay.heading),_bay_blend(s,bay))
	return value

func _grade(s: float) -> float:
	var blend_value: float = smoothstep(0.0, 180.0, s) * (1.0 - smoothstep(total_length-200.0,total_length,s))
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): blend_value*=1.0-_bay_blend(s,bay)
	if region_id == 0:
		var rise: float = 0.021 + 0.057 * sin(s / 490.0) + 0.024 * sin(s / 119.0) + 0.012 * sin(s / 310.0)
		return clampf(rise, -0.079, 0.095) * blend_value
	var max_grade: float = float(_region.grade)
	var shape: float = 0.13 + 0.66*sin(s/440.0+float(region_id)*0.75)+0.23*sin(s/147.0)+0.10*sin(s/85.0)
	return max_grade * clampf(shape,-0.92,1.0)*blend_value

func _bridge_at(s: float) -> Dictionary:
	for b: Dictionary in _bridges:
		if s >= float(b.start) and s < float(b.end): return b
	return {}

func _branch_at(s: float) -> Dictionary:
	for b: Dictionary in _bridges:
		if s >= float(b.branch_start) and s <= float(b.branch_end): return b
	return {}

func bridge_info(s: float) -> Dictionary:
	_ensure_route()
	for b: Dictionary in _bridges:
		if s >= float(b.branch_start)-100.0 and s <= float(b.branch_end)+100.0: return b.duplicate()
	return {}

func branch_info(s: float) -> Dictionary:
	return bridge_info(s)

func bridges() -> Array[Dictionary]:
	_ensure_route()
	return _bridges.duplicate(true)

func _road_width(s: float) -> float:
	var base: float = float(_region.width) + 0.65*sin(s/340.0)
	var pad: float = maxf(1.0-smoothstep(90.0,160.0,s),smoothstep(total_length-175.0,total_length-105.0,s))
	base = lerpf(base,maxf(9.5,float(_region.width)),pad)
	for bridge: Dictionary in _bridges:
		# Spacious graded junctions provide room to choose the bypass or turn back.
		var start_dist: float = absf(s-float(bridge.branch_start))
		var end_dist: float = absf(s-float(bridge.branch_end))
		var junction: float = maxf(1.0-smoothstep(22.0,75.0,start_dist),1.0-smoothstep(22.0,75.0,end_dist))
		base = lerpf(base,maxf(base,14.0),junction)
		var narrow: float = smoothstep(float(bridge.start)-25.0,float(bridge.start),s)*(1.0-smoothstep(float(bridge.end),float(bridge.end)+25.0,s))
		base = lerpf(base,float(bridge.width),narrow)
	if _is_tunnel(s): return maxf(base,7.8)
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): base=lerpf(base,float(bay.width),_bay_blend(s,bay))
	return maxf(base,4.7)

func _main_pose(s: float) -> Dictionary:
	var past: float = s-clampf(s,0.0,total_length) # the yard behind each end wall is straight
	var q: float = clampf(s,0.0,total_length)/SAMPLE_STEP
	var i: int = mini(int(floor(q)),_positions.size()-2)
	var blend: float = q-float(i)
	var f: Vector3 = _forwards[i].lerp(_forwards[i+1],blend).normalized()
	var p: Vector3 = _positions[i].lerp(_positions[i+1],blend)+f*past
	var surface: String = str(_region.surface)
	var friction: float = float(_region.friction)
	var variation: float = sin(s/87.0)+0.6*sin(s/31.0)
	if region_id == 4 and variation > 0.88: surface="ice"; friction=0.46
	elif region_id == 3 and variation > 0.8: surface="mud"; friction=0.69
	elif region_id == 1 and variation > 0.92: friction=0.64
	elif region_id == 9 and variation > 0.88: friction=0.74
	return {"position":p,"forward":f,"right":f.cross(Vector3.UP).normalized(),"slope":lerpf(_slopes[i],_slopes[i+1],blend),"width":lerpf(_widths[i],_widths[i+1],blend),"progress_scale":1.0,"curvature":_curves[i],"surface":surface,"friction":friction,"turning_bay":not _turning_bay_at(s).is_empty()}

func _branch_offset(s: float, bridge: Dictionary) -> float:
	var t: float = clampf((s-float(bridge.branch_start))/maxf(1.0,float(bridge.branch_end)-float(bridge.branch_start)),0.0,1.0)
	return pow(sin(PI*t),2.0)*float(bridge.branch_offset)*float(bridge.detour_side)

func _branch_position(s: float, bridge: Dictionary) -> Vector3:
	var p: Dictionary = _main_pose(s)
	var center: Vector3 = p.position
	var right: Vector3 = p.right
	var offset: float = _branch_offset(s,bridge)
	return center+right*offset+Vector3.UP*(maxf(0.0,absf(offset)-16.0)*0.055)

func pose(s: float, branch_id: int = 0) -> Dictionary:
	_ensure_route()
	var p: Dictionary = _main_pose(s)
	if branch_id > 0:
		var bridge: Dictionary = _branch_at(s)
		if not bridge.is_empty() and int(bridge.id)==branch_id:
			var before: float = maxf(0.0,s-0.5)
			var after: float = minf(total_length,s+0.5)
			var delta: Vector3 = _branch_position(after,bridge)-_branch_position(before,bridge)
			var f: Vector3 = delta.normalized()
			p.position = _branch_position(s,bridge); p.forward=f; p.right=f.cross(Vector3.UP).normalized()
			p.slope = f.y/maxf(Vector2(f.x,f.z).length(),0.01)
			p.progress_scale = maxf(0.15,delta.length()/maxf(after-before,0.001))
			p.width = lerpf(maxf(float(_region.width),7.4),14.0,1.0-smoothstep(0.0,17.0,absf(_branch_offset(s,bridge))))
			p.curvature = 0.0
			p.surface = "gravel"; p.friction = minf(float(_region.friction),0.89)
			return p
	if not _bridge_at(s).is_empty():
		p.surface = "bridge"
		p.friction = minf(float(_region.friction),0.90)
	return p

func _hill(s: float, side: float) -> float:
	return -side*sin((s+445.0)/730.0)*(1.0 if float(_region.roughness)>0.4 else 0.0)

## Limits of the road and its strips for a vehicle centre, before its own width.
func edge_limits(s: float) -> Vector2:
	_ensure_route()
	return roadside.limits(s)

## Which road carries a vehicle: near a fork the wheels decide, without a button.
## Returns {} when nothing changes, else the same place on the other road.
func change_road(s: float, lat: float, branch_id: int, margin: float) -> Dictionary:
	var b: Dictionary = _branch_at(s)
	if b.is_empty(): return {}
	var off: float = absf(_branch_offset(s,b))
	if off<0.4 or off>24.0: return {}
	var here: Dictionary = pose(s,branch_id)
	var other: int = int(b.id) if branch_id==0 else 0
	var toward: float = float(b.detour_side) if branch_id==0 else -float(b.detour_side)
	if lat*toward<=float(here.width)*0.5-margin: return {}
	var at: Vector3 = Vector3(here.position)+Vector3(here.right)*lat
	var s2: float = s; var q: Dictionary = {}
	for k in 4:
		q = pose(s2,other)
		var f: Vector3 = q.forward
		s2 += Vector2(at.x-q.position.x,at.z-q.position.z).dot(Vector2(f.x,f.z).normalized())/float(q.progress_scale)
	q = pose(s2,other)
	if (_branch_at(s2)).is_empty(): return {}
	var r: Vector3 = q.right
	var lat2: float = Vector2(at.x-q.position.x,at.z-q.position.z).dot(Vector2(r.x,r.z).normalized())
	if absf(lat2)>=absf(lat) or absf(lat2)>float(q.width)*0.5: return {}
	var f0: Vector3 = here.forward; var f1: Vector3 = q.forward
	return {"branch_id":other,"s":s2,"lateral":lat2,"turn":Vector2(f0.x,f0.z).angle_to(Vector2(f1.x,f1.z))}

func active_chunk_count() -> int:
	return _active_chunks.size()

func update_stream(s: float) -> void:
	_ensure_route()
	_ensure_resources()
	var center: int = clampi(int(floor(clampf(s, 0.0, total_length) / CHUNK_LENGTH)), 0, _chunk_count - 1)
	if center == _stream_center:
		return
	var spread: bool = build_in_pieces and is_inside_tree() and absi(center-_stream_center)==1
	_stream_center = center
	var first: int = maxi(0, center - STREAM_BEHIND)
	var last: int = mini(_chunk_count - 1, center + STREAM_AHEAD)
	for old_key in _active_chunks.keys():
		var old: int = int(old_key)
		if old < first or old > last:
			var old_node: Node3D = _active_chunks[old]
			_active_chunks.erase(old)
			_building.erase(old_node.get_instance_id())
			remove_child(old_node)
			old_node.queue_free()
	for chunk_index in range(first, last + 1):
		if not _active_chunks.has(chunk_index):
			var chunk: Node3D = _new_chunk(chunk_index)
			_active_chunks[chunk_index] = chunk
			add_child(chunk)
			if spread: _building[chunk.get_instance_id()] = true; _slice_start = Time.get_ticks_usec()-SLICE_USEC
			_fill_chunk(chunk_index,chunk,spread)
			if not spread: _apply_chunk_quality(chunk)

## Chunks that are still being built, piece by piece.
func pieces_waiting() -> int:
	return _building.size()

func _build_next_piece() -> void:
	if _building.is_empty(): return
	_slice_start = Time.get_ticks_usec()
	_slice.emit()
	slowest_slice_usec = maxi(slowest_slice_usec,Time.get_ticks_usec()-_slice_start)

## True when this frame has used its share. The builder then waits for the next frame.
func _slice_used() -> bool:
	return Time.get_ticks_usec()-_slice_start >= SLICE_USEC

func set_quality(index: int) -> void:
	_quality_index = clampi(index,0,3)
	for chunk in _active_chunks.values():
		_apply_chunk_quality(chunk)

func set_vegetation_density(index: int) -> void:
	_density_override = clampi(index,0,2)
	for chunk in _active_chunks.values(): _apply_chunk_quality(chunk)

## Automatic graphics: 1 fewer small plants, 2 fewer trees and rocks as well. One chunk per frame.
var _thinning: int = 0
var _to_thin: Array = []
func set_thinning(step: int) -> void:
	if step == _thinning: return
	_thinning = step
	_to_thin = _active_chunks.values()

func _thin_next() -> void:
	if _to_thin.is_empty(): return
	var chunk: Variant = _to_thin.pop_front()
	if is_instance_valid(chunk) and not _building.has(chunk.get_instance_id()) and not chunk.is_queued_for_deletion(): _apply_chunk_quality(chunk)

func _apply_chunk_quality(chunk: Node3D) -> void:
	var density: float = [0.38,0.68,1.0,1.0][_quality_index]
	if _density_override >= 0: density = float([0.0,0.45,1.0][_density_override])
	for node in chunk.get_children():
		if node is MultiMeshInstance3D and str(node.name) in ["Trees","TreeTrunks","RockInstances","PineImpostors","GrassTufts"]:
			node.multimesh.visible_instance_count = ceili(node.multimesh.instance_count*density*([1.0,0.35,0.2][_thinning] if str(node.name)=="GrassTufts" else [1.0,1.0,0.55][_thinning]))
	_update_chunk_camera_collider(chunk)

## Ray-only collision for the camera: one shape for terrain, road, barriers and boxes, one for
## the scenery batches. Distant peaks, impostors and text are left out, and scenery that the
## graphics setting hides cannot block the camera. The truck never queries this layer.
const CAMERA_BATCHES: Array[String]=["GuardPosts","Trees","TreeTrunks","RockInstances","RegionalStructures","StructureRoofs","StripRocks"]

func _update_chunk_camera_collider(chunk: Node3D) -> void:
	if chunk.get_node_or_null("CameraCollision/GroundShape")==null: _add_ground_shape(chunk)
	_add_scenery_shape(chunk)

func _add_ground_shape(chunk: Node3D) -> void:
	var faces := PackedVector3Array()
	for node: Node in chunk.get_children():
		if node is MeshInstance3D and node.mesh!=null: faces.append_array(node.transform*node.mesh.get_faces())
	_set_camera_shape(chunk,"GroundShape",faces)

func _add_scenery_shape(chunk: Node3D) -> void:
	var signature: Array[int]=[]
	var shown: Array[MultiMeshInstance3D]=[]
	for node: Node in chunk.get_children():
		if node is MultiMeshInstance3D and str(node.name) in CAMERA_BATCHES:
			var batch: MultiMesh=node.multimesh
			signature.append(batch.instance_count if batch.visible_instance_count<0 else mini(batch.visible_instance_count,batch.instance_count))
			shown.append(node)
	if chunk.get_meta("camera_counts",[-1])==signature: return
	var faces := PackedVector3Array()
	for k in shown.size():
		var source: PackedVector3Array=shown[k].multimesh.mesh.get_faces()
		for i in signature[k]: faces.append_array((shown[k].transform*shown[k].multimesh.get_instance_transform(i))*source)
	_set_camera_shape(chunk,"SceneryShape",faces)
	chunk.set_meta("camera_counts",signature)

func _set_camera_shape(chunk: Node3D, name_value: String, faces: PackedVector3Array) -> void:
	var body: StaticBody3D=chunk.get_node_or_null("CameraCollision")
	if body==null:
		body=StaticBody3D.new(); body.name="CameraCollision"
		body.collision_layer=CAMERA_COLLISION_LAYER; body.collision_mask=0
		chunk.add_child(body)
	var collision: CollisionShape3D=body.get_node_or_null(name_value)
	if collision==null:
		if faces.is_empty(): return
		collision=CollisionShape3D.new(); collision.name=name_value; body.add_child(collision)
	collision.disabled=faces.is_empty()
	if faces.is_empty(): collision.shape=null; return
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	collision.shape=shape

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
	_road_material = _geometry_material.duplicate() as StandardMaterial3D
	_wood_material = _material(Color(0.23, 0.16, 0.10))
	_leaf_material = _material(Color(_region.leaf))
	_rock_material = _material(Color(_region.rock))
	_post_material = _material(Color(0.77, 0.76, 0.67))
	_peak_material = _material(Color(_region.peak))
	_building_material = _material(Color("#7e99a1") if region_id == 2 else (Color("#858b84") if region_id == 8 else Color("#b4a182")))
	_roof_material = _material(Color("#485c64") if region_id in [2,8] else Color("#735647"))
	_sign_material = _material(Color(0.12, 0.47, 0.33))
	_foliage_mesh = CylinderMesh.new()
	_foliage_mesh.top_radius = 0.55 if region_id in [6,9] else 0.05
	_foliage_mesh.bottom_radius = 1.4 if region_id in [6,9] else 0.9
	_foliage_mesh.height = 1.8 if region_id in [6,9] else 3.3
	_foliage_mesh.radial_segments = 5
	_foliage_mesh.rings = 1
	_foliage_mesh.material = _leaf_material
	if region_id==0: _pine_impostor=_make_pine_impostor()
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
	if region_id==0: _horizon_peak_mesh=_make_peak_mesh(Color("8299a5"))
	_prop_mesh = BoxMesh.new(); _prop_mesh.size=Vector3.ONE; _prop_mesh.material=_building_material
	_roof_mesh = BoxMesh.new(); _roof_mesh.size=Vector3.ONE; _roof_mesh.material=_roof_material
	_water_material = _material(Color("#387b8d"))
	_crate_mesh = BoxMesh.new(); _crate_mesh.size=Vector3.ONE; _crate_mesh.material=_material(Color("#b98a4e"))
	_tuft_mesh = _make_tuft_mesh()

func _make_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade: Color = Color(_region.leaf).lerp(Color(_region.earth),0.35).lightened(0.12)
	for k in 3:
		var a: float = TAU*float(k)/3.0; var out := Vector3(cos(a),0,sin(a))
		var across := Vector3(-out.z,0,out.x)*0.10
		_triangle(st,out*0.05-across,out*0.05+across,out*0.22+Vector3.UP*(0.34+0.07*float(k)),shade.darkened(0.06*float(k)))
	st.generate_normals(); st.set_material(_geometry_material)
	return st.commit()

func set_wetness(wet: float) -> void:
	if not is_instance_valid(_road_material): return
	var value:float=clampf(wet,0.0,1.0)
	_road_material.roughness=lerpf(1.0,0.48,value)
	_road_material.albedo_color=Color.WHITE.lerp(Color(0.66,0.72,0.78),value)

func _make_pine_impostor() -> ArrayMesh:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://assets/environment/pine_cutout.png")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold=0.48
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.0
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Crossed quads face two axes and preserve silhouette during camera rotation.
	for angle in [0.0,PI*0.5]:
		var axis:=Vector3(cos(angle),0,sin(angle))*1.55
		var corners:Array[Vector3]=[-axis+Vector3.DOWN*2.45,axis+Vector3.DOWN*2.45,-axis+Vector3.UP*2.65,axis+Vector3.UP*2.65]
		var uv:Array[Vector2]=[Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,0)]
		for k in [0,1,2,2,1,3]:
			st.set_uv(uv[k]); st.add_vertex(corners[k])
	st.generate_normals()
	st.set_material(mat)
	return st.commit()

func _make_peak_mesh(tint:Color=Color.TRANSPARENT) -> ArrayMesh:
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
	var ridge_color:Color=Color(_region.peak) if tint.a==0.0 else tint
	for i in range(boundary.size()):
		var j: int = (i + 1) % boundary.size()
		var shade_value: float = 0.83 + (float(i % 3) * 0.09)
		var base_color: Color = ridge_color * shade_value
		base_color.a = 1.0
		_quad(st, boundary[i], boundary[j], mid[i], mid[j], base_color)
		_triangle(st, mid[i], mid[j], tip, ridge_color.lightened(0.12) * shade_value)
	st.generate_normals()
	st.set_material(_geometry_material)
	return st.commit()

func _is_bridge(s: float) -> bool:
	return not _bridge_at(s).is_empty()

func _is_tunnel(s: float) -> bool:
	return s >= _tunnel.x and s < _tunnel.y

func _point(s: float, offset: float, dy: float = 0.0, branch_id: int = 0) -> Vector3:
	if branch_id!=0:
		var frame: Array = _branch_frame(s,branch_id)
		return Vector3(frame[0])+Vector3(frame[1])*offset+Vector3.UP*dy
	# Same numbers as _main_pose without building a Dictionary: drawing calls this thousands of times.
	var past: float = s-clampf(s,0.0,total_length)
	var q: float = clampf(s,0.0,total_length)/SAMPLE_STEP
	var i: int = mini(int(q),_positions.size()-2); var u: float = q-float(i)
	var f: Vector3 = _forwards[i].lerp(_forwards[i+1],u).normalized()
	return _positions[i].lerp(_positions[i+1],u)+f*past+f.cross(Vector3.UP).normalized()*offset+Vector3.UP*dy

func _branch_frame(s: float, branch_id: int) -> Array:
	var key := Vector2(s,branch_id)
	if not _frames.has(key):
		if _frames.size()>600: _frames.clear()
		var p: Dictionary = pose(s,branch_id)
		_frames[key] = [p.position,p.right]
	return _frames[key]

func _terrain_point(s: float, side: float, distance_index: int) -> Vector3:
	var p: Dictionary = _main_pose(s)
	var station: int = roundi(s/SAMPLE_STEP)
	if absf(s-float(station)*SAMPLE_STEP)<0.01 and roadside.has_row(station,side):
		var point: Vector2 = _strip_row(station,side)[distance_index]
		return Vector3(p.position)+Vector3(p.right)*side*(float(p.width)*0.5+point.x)+Vector3.UP*point.y
	return _natural_point(p,s,side,distance_index)

func _strip_row(station: int, side: float) -> PackedVector2Array:
	var key := Vector2(station,side)
	if _rows.has(key): return _rows[key]
	if _rows.size()>200: _rows.clear()
	var s: float = float(station)*SAMPLE_STEP
	var p: Dictionary = _main_pose(s)
	var y: float = Vector3(p.position).y
	_rows[key] = roadside.row(station,side,_natural_point(p,s,side,3).y-y,_natural_point(p,s,side,5).y-y)
	return _rows[key]

func _natural_point(p: Dictionary, s: float, side: float, distance_index: int) -> Vector3:
	var width: float = float(p.width)*0.5
	var layers: Array[float] = [0.8,3.2,9.5,20.0,37.0,100.0]
	var distances: Array[float] = [0.0,0.5,1.1,1.6,1.8,3.0]
	var distance: float = layers[distance_index]
	var uphill: float = -side*sin((s+445.0)/730.0)
	var roughness: float = float(_region.roughness)
	var steepness: float = 1.0+0.8*sin(s/318.0+side*2.0)
	var height_value: float = uphill*distance*steepness*0.68*roughness
	var noise_value: float = (sin(s/18.6+side*2.5)*distances[distance_index]+sin(s/47.0+side*4.2)*distances[distance_index]*1.5)*roughness
	if region_id==1: height_value=sin(s/111.0+side*2.0+distance/17.0)*distance*0.16
	if distance_index==0: height_value=-0.18; noise_value=0.0
	elif distance_index==1: height_value*=0.52
	elif distance_index==5: height_value=(-48.0+10.0*sin(s/220.0+side))*roughness-3.0
	if region_id==6 and side>0.0 and distance_index>1:
		height_value = -minf(float(Vector3(p.position).y)-5.0,distance*0.8)
	if _is_bridge(s): height_value=-14.0-distance*0.20; noise_value=0.0
	# Keep the hillside underneath the alternate road corridor rather than
	# letting the main terrain cross through its rendered road surface.
	var branch: Dictionary = _branch_at(s)
	if not branch.is_empty() and side==float(branch.detour_side) and absf(_branch_offset(s,branch))>7.0:
		height_value=minf(height_value,-0.45); noise_value=minf(noise_value,0.0)
	return Vector3(p.position)+Vector3(p.right)*side*(width+distance)+Vector3.UP*(height_value+noise_value)

func _strip_color(strip: Roadside.Strip, layer: int, mid: float) -> Color:
	# Layers: 0 and 1 the ground a truck drives on, 2 the solid face, 3 and 4 the land behind.
	if strip.yard: return Color(_region.road).lightened(0.10) if layer<2 else Color("#8d8b84")
	var ground: Color = Color(_region.earth)
	match region_id:
		2,8: ground = Color(_region.road).lightened(0.16)
		3: ground = Color("#5f6b3c")
		6: ground = Color("#d3bf8c")
		7: ground = Color(_region.shoulder)
	if strip.water and layer<2: return ground.darkened(0.18 if layer==1 else 0.05)
	if layer<2: return ground.lightened(0.05 if (int(mid/10.0)+layer)%2==0 else 0.0)
	if layer==2:
		match str(roadside.style.face):
			"wall": return Color("#a39a8d") if region_id==2 else Color("#8f8d86")
			"stone": return Color("#a59a80")
			"bank": return Color("#6d5638") if region_id==3 else Color("#5b5a34")
		return Color(_region.rock).darkened(0.10)
	return Color(_region.rock).lerp(Color(_region.earth),0.35) if layer==3 and str(roadside.style.face)=="rock" else Color(_region.earth)

func _road_color(s: float) -> Color:
	var color_value: Color = Color(_region.road)
	var variation: float = sin(s/87.0)+0.6*sin(s/31.0)
	if region_id==4 and variation>0.88: color_value=color_value.lightened(0.18)
	elif region_id in [3,9] and variation>0.8: color_value=color_value.darkened(0.14)
	elif region_id==1 and variation>0.92: color_value=color_value.lightened(0.12)
	if _is_bridge(s):
		if region_id==3: color_value=Color("#795b3f").lightened(0.06 if int(s/5.0)%2==0 else 0.0)
		else: color_value=Color("#656762")
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): color_value=color_value.lightened(0.10*_bay_blend(s,bay))
	return color_value*(0.98+0.025*sin(s/20.0))

func _terrain_color(s: float, side: float, layer: int) -> Color:
	if layer==0: return Color(_region.shoulder)
	if region_id==5 and layer>1:
		return Color("#b2a65e") if (int(s/35.0)+layer)%3==0 else Color("#76974c")
	if region_id in [2,8]: return Color(_region.earth).darkened(0.04 if layer==1 else 0.0)
	if region_id==6 and side>0 and layer>=3: return Color("#818878")
	var hill: float=-side*sin((s+445.0)/730.0)
	if absf(hill)>0.65 and layer>1: return Color(_region.rock)
	return Color(_region.earth)

func _add_bypass_section(st: SurfaceTool,s0: float,s1: float,bridge: Dictionary) -> void:
	var id: int=int(bridge.id)
	var p0: Dictionary=pose(s0,id); var p1: Dictionary=pose(s1,id)
	var w0: float=float(p0.width)*0.5; var w1: float=float(p1.width)*0.5
	var offset0: float=absf(_branch_offset(s0,bridge)); var offset1: float=absf(_branch_offset(s1,bridge))
	if maxf(offset0,offset1)<0.25: return
	var road_color: Color=Color(_region.road).lerp(Color(_region.shoulder),0.3)
	_quad(st,_point(s0,-w0,0.04,id),_point(s0,w0,0.04,id),_point(s1,-w1,0.04,id),_point(s1,w1,0.04,id),road_color)
	if int(s0/SAMPLE_STEP)%2==0 and maxf(offset0,offset1)>8.0:
		_quad(st,_point(s0,-0.08,0.07,id),_point(s0,0.08,0.07,id),_point(s1-1.2,-0.08,0.07,id),_point(s1-1.2,0.08,0.07,id),Color("#dfcf9a"))
	for side_value in [-1.0,1.0]:
		var side: float=float(side_value)
		_quad(st,_point(s0,side*w0,0.04,id),_point(s0,side*(w0+0.9),-0.12,id),_point(s1,side*w1,0.04,id),_point(s1,side*(w1+0.9),-0.12,id),Color(_region.shoulder))
		# Graded embankments under the separated route. At the merge, blend
		# into the same widened junction without a wall across its surface.
		if minf(offset0,offset1)>11.0:
			var bank_depth: float=12.0 if _is_bridge((s0+s1)*0.5) else 4.0
			_quad(st,_point(s0,side*(w0+0.9),-0.12,id),_point(s0,side*(w0+8.0),-bank_depth,id),_point(s1,side*(w1+0.9),-0.12,id),_point(s1,side*(w1+8.0),-bank_depth,id),Color(_region.earth).darkened(0.12))

func _add_river_section(st: SurfaceTool,s0: float,s1: float,bridge: Dictionary) -> void:
	# Turquoise water between steep banks. The bypass bends around a short
	# channel end/embankment rather than crossing the restricted deck.
	var side: float=float(bridge.detour_side)
	var water_y: float=-11.8 if region_id in [2,5,8] else -17.0
	var a: float=-side*92.0; var b: float=side*52.0
	_quad(st,_point(s0,a,water_y),_point(s0,b,water_y),_point(s1,a,water_y),_point(s1,b,water_y),Color("#467e94"))
	_quad(st,_point(s0,a,water_y),_point(s0,a*1.2,-5.0),_point(s1,a,water_y),_point(s1,a*1.2,-5.0),Color(_region.rock))
	_quad(st,_point(s0,b,water_y),_point(s0,b+side*16.0,-5.0),_point(s1,b,water_y),_point(s1,b+side*16.0,-5.0),Color(_region.rock))

func _add_coast_section(st: SurfaceTool,s0: float,s1: float) -> void:
	var p0: Dictionary=_main_pose(s0); var p1: Dictionary=_main_pose(s1)
	var y0: float=5.0-float(Vector3(p0.position).y); var y1: float=5.0-float(Vector3(p1.position).y)
	_quad(st,_point(s0,37.0,y0),_point(s0,240.0,y0),_point(s1,37.0,y1),_point(s1,240.0,y1),Color("#3e8da4"))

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

func _new_chunk(chunk_index: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "RoadChunk_%02d" % chunk_index
	return chunk

## A whole chunk at once.
func _build_chunk(chunk_index: int) -> Node3D:
	var chunk: Node3D = _new_chunk(chunk_index)
	_fill_chunk(chunk_index,chunk,false)
	return chunk

## With spread the work stops after each piece and goes on in the next frame. Every stop checks
## _building: a chunk that was dropped in the meantime is no longer in it.
func _fill_chunk(chunk_index: int, chunk: Node3D, spread: bool) -> void:
	var ticket: int = chunk.get_instance_id()
	var start: float = float(chunk_index) * CHUNK_LENGTH
	var end: float = minf(start + CHUNK_LENGTH, total_length)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_VALUE + chunk_index * 1931 + region_id * 105563
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var road_top:=SurfaceTool.new()
	road_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var peaks: Array[Transform3D] = []
	var horizon_peaks: Array[Transform3D] = []
	var structures: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var ends: Array[Transform3D] = []
	var tufts: Array[Transform3D] = []
	var sections: int = int(round((end - start) / SAMPLE_STEP))
	for i in range(sections):
		if spread and _slice_used():
			await _slice
			if not _building.has(ticket): return
		var s0: float = start + float(i) * SAMPLE_STEP
		var s1: float = s0 + SAMPLE_STEP
		var mid: float = (s0 + s1) * 0.5
		var i0: int = roundi(s0/SAMPLE_STEP)
		var p0: Dictionary = pose(s0)
		var p1: Dictionary = pose(s1)
		var w0: float = float(p0["width"]) * 0.5
		var w1: float = float(p1["width"]) * 0.5
		_quad(road_top, _point(s0, -w0), _point(s0, w0), _point(s1, -w1), _point(s1, w1), _road_color(mid))
		var hazard:Dictionary=SurfaceProfile.hazard(mid,region_id)
		if not hazard.is_empty() and float(hazard.center)>=s0 and float(hazard.center)<s1 and not _is_bridge(float(hazard.center)):
			var hs:float=float(hazard.center)
			var half:float=float(hazard.width)*0.5
			var hw:float=float(pose(hs).width)*0.5-0.3
			if str(hazard.kind)=="speed breaker":
				_offset_range_quad(geometry,hs-half,hs+half,-hw,hw,0.029,Color("554b42"))
				for stripe in range(6):
					var left:float=lerpf(-hw,hw,float(stripe)/6.0)
					_offset_range_quad(geometry,hs-half,hs+half,left,left+hw/7.0,0.033,Color("dbbd62"))
			else:
				# Drawn where the wheels feel it: one side of the road, so it can be avoided.
				var hole:float=Suspension.pothole_lateral(hazard)
				var reach:float=Suspension.POTHOLE_HALF_WIDTH
				_offset_range_quad(geometry,hs-half,hs+half,maxf(-hw,hole-reach),minf(hw,hole+reach),0.027,Color("373b3b"))
				_offset_range_quad(geometry,hs-half*0.6,hs+half*0.6,maxf(-hw,hole-reach*0.72),minf(hw,hole+reach*0.72),0.032,Color("1f2325"))
		# Compact dashed centreline (one dash for every two samples).
		var turning_bay: Dictionary=_turning_bay_at(mid)
		if int(s0 / SAMPLE_STEP) % 2 == 0 and (turning_bay.is_empty() or _bay_blend(mid,turning_bay)<0.98):
			_offset_range_quad(geometry, s0 + 0.6, s1 - 1.0, -0.07, 0.07, 0.023, Color(0.91, 0.80, 0.40))
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			var edge0: float = side * (w0 - 0.13)
			var edge1: float = side * (w1 - 0.13)
			_quad(geometry, _point(s0, edge0 - 0.045, 0.021), _point(s0, edge0 + 0.045, 0.021), _point(s1, edge1 - 0.045, 0.021), _point(s1, edge1 + 0.045, 0.021), Color(0.84, 0.85, 0.80))
			# Shoulder and layered low-poly terrain. Bridge shoulders stay on the deck.
			var near_strip: Roadside.Strip = roadside.strip_at(i0,side) if roadside.strip_at(i0,side)!=null else roadside.strip_at(i0+1,side)
			if near_strip==null:
				_quad(geometry, _point(s0, side * w0), _point(s0, side * (w0 + 0.8), -0.18), _point(s1, side * w1), _point(s1, side * (w1 + 0.8), -0.18), Color(_region.shoulder))
			else:
				var e0: Vector3 = _terrain_point(s0,side,0); var e1: Vector3 = _terrain_point(s1,side,0)
				_quad(geometry,_point(s0,side*w0),e0,_point(s1,side*w1),e1,_strip_color(near_strip,0,mid) if near_strip.yard else Color(_region.shoulder))
			if not _is_bridge(mid):
				for layer_index in range(5):
					var a: Vector3 = _terrain_point(s0, side, layer_index)
					var b: Vector3 = _terrain_point(s0, side, layer_index + 1)
					var c: Vector3 = _terrain_point(s1, side, layer_index)
					var d: Vector3 = _terrain_point(s1, side, layer_index + 1)
					var noise: float = 0.91 + 0.13 * rng.randf()
					var terrain_color: Color = _terrain_color(mid,side,layer_index)
					if near_strip!=null: terrain_color = _strip_color(near_strip,layer_index,mid)
					_quad(geometry, a, b, c, d, terrain_color * noise)
			else:
				# Visible deck side / structure without collision overhead.
				_quad(geometry, _point(s0, side * (w0 + 0.8), -0.18), _point(s0, side * (w0 + 0.8), -0.9), _point(s1, side * (w1 + 0.8), -0.18), _point(s1, side * (w1 + 0.8), -0.9), Color(0.5, 0.49, 0.44))
			if roadside.has_edge(i0,side) and not _is_tunnel(mid):
				_add_edge(geometry,posts,s0,s1,side*(w0+Roadside.EDGE),side*(w1+Roadside.EDGE),side,0)
			if near_strip!=null: _add_strip_details(geometry,ends,tufts,near_strip,i0,side,rng)
		if _is_tunnel(mid):
			_add_tunnel_section(geometry, s0, s1, w0, w1)
		var bridge: Dictionary = _bridge_at(mid)
		if not bridge.is_empty():
			_add_river_section(geometry,s0,s1,bridge)
			if int(s0)%20==0:
				_add_box(chunk,Vector3(float(bridge.width)+1.0,17.0,1.3),_point(s0,0,-8.7),_wood_material if region_id==3 else _rock_material,float(atan2(Vector3(p0.forward).x,-Vector3(p0.forward).z)))
		var branch: Dictionary = _branch_at(mid)
		if not branch.is_empty():
			_add_bypass_section(road_top,s0,s1,branch)
			for side: float in [-1.0,1.0]:
				if roadside.bypass_edge(i0,side):
					var id: int=int(branch.id)
					_add_edge(geometry,posts,s0,s1,side*(float(pose(s0,id).width)*0.5+Roadside.EDGE),side*(float(pose(s1,id).width)*0.5+Roadside.EDGE),side,id)
		if region_id==6: _add_coast_section(geometry,s0,s1)
		# Urban lane mouths and crosswalks provide visual context without extra
		# physics nodes. Main route and true bypasses remain the driveable graph.
		if region_id in [2,8] and int(s0)%400==0 and branch.is_empty() and turning_bay.is_empty():
			for k in range(5):
				var stripe: float=-w0+0.4+float(k)*w0*0.4
				_quad(geometry,_point(s0,stripe,0.04),_point(s0,stripe+0.45,0.04),_point(s1,stripe,0.04),_point(s1,stripe+0.45,0.04),Color("#cbcfcb"))
			for side_value in [-1.0,1.0]:
				var side: float=float(side_value)
				if roadside.strip_at(i0,side)!=null or roadside.strip_at(i0+1,side)!=null: continue
				_quad(geometry,_point(s0,side*w0,-0.01),_point(s0,side*(w0+27.0),-0.14),_point(s1+4.0,side*w1,-0.01),_point(s1+4.0,side*(w1+27.0),-0.14),Color(_region.road))
		# Sparse deterministic scenery instance batches; no individual scene nodes.
		if i % (2 if region_id in [3,9] else 4) == 0 and not _is_bridge(mid) and not _is_tunnel(mid) and turning_bay.is_empty():
			for side_value in [-1.0, 1.0]:
				var side: float = float(side_value)
				var layer: int = rng.randi_range(1, 3)
				var strip_here: Roadside.Strip = roadside.strip_at(i0,side) if roadside.strip_at(i0,side)!=null else roadside.strip_at(i0+1,side)
				var tpos: Vector3 = _terrain_point(mid, side, layer)
				if strip_here!=null:
					if strip_here.yard: continue
					tpos = _terrain_point(s0,side,3).lerp(_terrain_point(s0,side,4),0.12+0.25*float(layer-1))
				if not branch.is_empty() and side==float(branch.detour_side): continue
				if region_id==6 and side>0.0: continue
				if region_id in [2,8,5] and i%(4 if region_id!=5 else 8)==0:
					var building_pos: Vector3=_natural_point(_main_pose(mid),mid,side,3)
					var dims: Vector3=Vector3(rng.randf_range(8,15),rng.randf_range(14,32) if region_id==2 else rng.randf_range(5,10),rng.randf_range(8,19))
					if region_id==5: dims=Vector3(5.5,3.7,6.5)
					if region_id==8: dims=Vector3(13.0,5.5,19.0)
					var angle: float=atan2(-Vector3(p0.forward).x,-Vector3(p0.forward).z)
					structures.append(Transform3D(Basis(Vector3.UP,angle).scaled(dims),building_pos+Vector3.UP*dims.y*0.48))
					roofs.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(dims.x*1.08,0.4,dims.z*1.08)),building_pos+Vector3.UP*dims.y))
					continue
				if rng.randf() < float(_region.tree_density) and absf(tpos.y - Vector3(p0["position"]).y) < 13.0:
					var scale_value: float = rng.randf_range(0.75, 1.65)
					var angle: float = rng.randf_range(0.0, TAU)
					var tree_basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * scale_value)
					trees.append(Transform3D(tree_basis, tpos + Vector3.UP * 2.45 * scale_value))
					trunks.append(Transform3D(tree_basis, tpos + Vector3.UP * 0.78 * scale_value))
				else:
					var rock_scale := Vector3(rng.randf_range(0.55, 1.5), rng.randf_range(0.35, 0.95), rng.randf_range(0.45, 1.7))
					if region_id in [1,7]: rock_scale*=1.8
					rocks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(rock_scale), tpos + Vector3.UP * 0.31))
	if chunk_index==0: _add_end_yard(geometry,road_top,0.0,-1.0)
	if chunk_index==_chunk_count-1: _add_end_yard(geometry,road_top,total_length,1.0)
	for g: Dictionary in roadside._gores:
		var gs: float = float(g.station)*SAMPLE_STEP
		if gs>=start and gs<end: _add_gore(geometry,g,gs)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	geometry.generate_normals()
	geometry.set_material(_geometry_material)
	var road := MeshInstance3D.new()
	road.name = "RoadTerrainMarkings"
	road.mesh = geometry.commit()
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(road)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	road_top.generate_normals()
	road_top.set_material(_road_material)
	var surface_mesh:=MeshInstance3D.new()
	surface_mesh.name="WeatherReactiveRoad"
	surface_mesh.mesh=road_top.commit()
	surface_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(surface_mesh)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	# Distant low-poly peaks are shared geometry, not heavy terrain meshes.
	for i in range(0 if region_id in [2,8] else (2 if region_id in [5,6] else 4)):
		var s: float = rng.randf_range(start, end)
		var side: float = -1.0 if i % 2 == 0 or region_id==6 else 1.0
		var distance: float = rng.randf_range(190.0, 310.0)
		var location: Vector3 = _point(s, side * distance, rng.randf_range(-65.0, -28.0))
		var sc := Vector3(rng.randf_range(70.0, 120.0), rng.randf_range(55.0, 145.0), rng.randf_range(75.0, 120.0))
		if region_id in [1,5,6]: sc.y*=0.32
		elif region_id==3: sc.y*=0.58
		elif region_id==7: sc.y*=1.15
		# Avoid drawing across a neighbouring hairpin. Sample the entire route
		# sparsely (already cached) before placing the decorative peak.
		var clear: bool = true
		for j in range(0, _positions.size(), 8):
			var near: Vector3 = _positions[j]
			if Vector2(location.x - near.x, location.z - near.z).length_squared() < pow(maxf(sc.x, sc.z) * 1.2 + 20.0, 2.0):
				clear = false
				break
		if clear:
			for fork: Dictionary in _bridges:
				for j in range(int(fork.branch_start),int(fork.branch_end)+1,30):
					var near: Vector3=_branch_position(float(j),fork)
					if Vector2(location.x-near.x,location.z-near.z).length_squared()<pow(maxf(sc.x,sc.z)*1.2+18.0,2.0): clear=false; break
				if not clear: break
		if clear:
			peaks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(sc), location))
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	if region_id==0:
		for side in [-1.0,1.0]:
			var hs:float=(start+end)*0.5
			var far_loc:Vector3=_point(hs,side*510.0,-72.0)
			var radius:float=170.0
			var clear_horizon:bool=true
			for j in range(0,_positions.size(),20):
				var near:Vector3=_positions[j]
				if Vector2(far_loc.x-near.x,far_loc.z-near.z).length_squared()<pow(radius+100.0,2.0):
					clear_horizon=false;break
			if clear_horizon:
				horizon_peaks.append(Transform3D(Basis(Vector3.UP,float(chunk_index)*0.37).scaled(Vector3(radius,210.0,radius)),far_loc))
		_add_multimesh(chunk,"HorizonRidges",_horizon_peak_mesh,horizon_peaks)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_multimesh(chunk, "GuardPosts", _post_mesh, posts)
	_add_multimesh(chunk, "Trees", _foliage_mesh, trees)
	_add_multimesh(chunk, "TreeTrunks", _trunk_mesh, trunks)
	if region_id==0 and not trees.is_empty():
		_add_multimesh(chunk,"PineImpostors",_pine_impostor,trees)
		# Chunk-local visibility ranges avoid per-tree processing.
		for name_value in ["Trees","TreeTrunks"]:
			var near_batch:GeometryInstance3D=chunk.get_node_or_null(name_value)
			if near_batch: near_batch.visibility_range_end=145.0
		var medium_batch:GeometryInstance3D=chunk.get_node_or_null("PineImpostors")
		if medium_batch:
			medium_batch.visibility_range_begin=145.0
			medium_batch.visibility_range_end=490.0
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_multimesh(chunk, "RockInstances", _rock_mesh, rocks)
	_add_multimesh(chunk,"EdgeEnds",_prop_mesh,ends)
	_add_multimesh(chunk,"GrassTufts",_tuft_mesh,tufts)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_strip_things(chunk,int(start/SAMPLE_STEP),int(end/SAMPLE_STEP))
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_multimesh(chunk, "MountainSilhouettes", _peak_mesh, peaks)
	_add_multimesh(chunk,"RegionalStructures",_prop_mesh,structures)
	_add_multimesh(chunk,"StructureRoofs",_roof_mesh,roofs)
	for bridge: Dictionary in _bridges:
		for mark in [float(bridge.branch_start)-45.0,float(bridge.start)-45.0,float(bridge.branch_end)-35.0]:
			if float(mark)>=start and float(mark)<end: _add_bridge_sign(chunk,float(mark),bridge)
	for bay: Dictionary in _turning_bays:
		for mark in [float(bay.start)-24.0,float(bay.end)+24.0]:
			if float(mark)>=start and float(mark)<end: _add_turning_bay_sign(chunk,float(mark),bay)
	for checkpoint: float in _checkpoints:
		if checkpoint >= start and checkpoint < end:
			_add_checkpoint(chunk, checkpoint)
	if chunk_index == 0:
		_add_depot(chunk, 38.0, false)
	if chunk_index == _chunk_count - 1:
		_add_depot(chunk, total_length-55.0, true)
	if spread:
		# These two are the heaviest single pieces, so each gets a frame of its own.
		await _slice
		if not _building.has(ticket): return
		_add_ground_shape(chunk)
		await _slice
		if not _building.has(ticket): return
		_apply_chunk_quality(chunk)
		_building.erase(ticket)

## One 5 m piece of road edge. Its road side stands exactly on the solid line of roadside.gd.
func _add_edge(st: SurfaceTool, posts: Array[Transform3D], s0: float, s1: float, lat0: float, lat1: float, side: float, branch: int) -> void:
	var origin: Array[Vector3] = [_point(s0,lat0,0.0,branch),_point(s1,lat1,0.0,branch)]
	var out: Array[Vector3] = [(_point(s0,lat0+side,0.0,branch)-origin[0]),(_point(s1,lat1+side,0.0,branch)-origin[1])]
	var look: String = str(roadside.style.edge)
	if branch==0 and _is_bridge((s0+s1)*0.5): look = "log" if region_id==3 else "rail"
	match look:
		"concrete": # sloped concrete block, with a yellow band in every second piece
			var body: Color = Color("#b9b6ac")
			_edge_band(st,origin,out,0.0,-0.2,0.09,0.86,body)
			_edge_band(st,origin,out,0.09,0.86,0.36,0.86,body.lightened(0.08))
			_edge_band(st,origin,out,0.36,0.86,0.52,-0.2,body.darkened(0.12))
			if int(s0/SAMPLE_STEP)%2==0: _edge_band(st,[origin[0].lerp(origin[1],0.12),origin[0].lerp(origin[1],0.88)],out,0.045,0.50,0.062,0.70,Color("#d9a93c"))
		"stone": # low stone wall
			var stone: Color = Color(_region.rock).lerp(Color("#8d8674"),0.5)*(0.92+0.10*sin(s0*1.7)); stone.a=1.0
			_edge_band(st,origin,out,0.0,-0.25,0.05,0.80,stone)
			_edge_band(st,origin,out,0.05,0.80,0.45,0.80,stone.lightened(0.14))
			_edge_band(st,origin,out,0.45,0.80,0.50,-0.4,stone.darkened(0.12))
		"log": # two thick logs on posts
			for y: float in [0.26,0.66]:
				var wood: Color = Color("#7a5a38") if y<0.5 else Color("#8d6a43")
				_edge_band(st,origin,out,0.0,y,0.0,y+0.22,wood)
				_edge_band(st,origin,out,0.0,y+0.22,0.18,y+0.22,wood.lightened(0.12))
				_edge_band(st,origin,out,0.18,y+0.22,0.18,y,wood.darkened(0.15))
			_edge_post(posts,s0,lat0+side*0.09,branch,1.75)
		_: # steel guard rail
			var steel: Color = Color(0.70,0.71,0.68)
			_edge_band(st,origin,out,0.0,0.44,0.05,0.62,steel.darkened(0.10))
			_edge_band(st,origin,out,0.05,0.62,0.0,0.82,steel)
			_edge_band(st,origin,out,0.0,0.82,0.12,0.82,steel.lightened(0.10))
			_edge_post(posts,s0,lat0+side*0.14,branch,1.0)

func _edge_band(st: SurfaceTool, origin: Array[Vector3], out: Array[Vector3], in0: float, y0: float, in1: float, y1: float, color_value: Color) -> void:
	var a: Vector3 = out[0]*in0+Vector3.UP*y0; var b: Vector3 = out[0]*in1+Vector3.UP*y1
	var c: Vector3 = out[1]*in0+Vector3.UP*y0; var d: Vector3 = out[1]*in1+Vector3.UP*y1
	_quad(st,origin[0]+a,origin[0]+b,origin[1]+c,origin[1]+d,color_value)

func _edge_post(posts: Array[Transform3D], s: float, lat: float, branch: int, thick: float) -> void:
	posts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(thick,1.0,thick)),_point(s,lat,0.40,branch)))

func _add_strip_details(st: SurfaceTool, ends: Array[Transform3D], tufts: Array[Transform3D], strip: Roadside.Strip, i: int, side: float, rng: RandomNumberGenerator) -> void:
	var s0: float = float(i)*SAMPLE_STEP; var s1: float = s0+SAMPLE_STEP
	if i==strip.first or i==strip.last:
		# A solid end block where the road edge stops, easy to see from the cab.
		var p: Dictionary = _main_pose(s0); var f: Vector3 = p.forward
		ends.append(Transform3D(Basis(Vector3.UP,atan2(-f.x,-f.z)).scaled(Vector3(0.30,1.15,0.30)),_point(s0,side*(float(p.width)*0.5+Roadside.EDGE),0.40)))
	if not roadside.is_open(i,side): return
	var a: PackedVector2Array = _strip_row(i,side); var b: PackedVector2Array = _strip_row(i+1,side)
	var w0: float = _widths[i]*0.5; var w1: float = _widths[i+1]*0.5
	if str(roadside.style.face) in ["wall","stone"] or strip.yard:
		# Top of the wall, so it reads as a block and not as a sheet.
		var cap: Color = _strip_color(strip,2,s0).lightened(0.16)
		_quad(st,_point(s0,side*(w0+a[3].x-0.02),a[3].y),_point(s0,side*(w0+a[3].x+0.32),a[3].y),_point(s1,side*(w1+b[3].x-0.02),b[3].y),_point(s1,side*(w1+b[3].x+0.32),b[3].y),cap)
		_quad(st,_point(s0,side*(w0+a[3].x+0.32),a[3].y),_point(s0,side*(w0+a[3].x+0.32),a[3].y-2.8),_point(s1,side*(w1+b[3].x+0.32),b[3].y),_point(s1,side*(w1+b[3].x+0.32),b[3].y-2.8),cap.darkened(0.25))
	if strip.water and minf(a[2].y,b[2].y)<Roadside.WATER_LEVEL:
		var y: float = Roadside.WATER_LEVEL
		_quad(st,_point(s0,side*(w0+0.8),y),_point(s0,side*(w0+a[2].x),y),_point(s1,side*(w1+0.8),y),_point(s1,side*(w1+b[2].x),y),Color("#4f93a8"))
	elif not strip.yard and region_id not in [2,8]:
		for k in (2 if region_id in [1,4,7] else 6):
			var u: float = rng.randf(); var s: float = s0+u*SAMPLE_STEP*0.98
			var d: float = lerpf(1.0,lerpf(a[2].x,b[2].x,u)-0.25,rng.randf())
			if d<1.0: continue
			var lat: float = side*(lerpf(w0,w1,u)+d)
			tufts.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3.ONE*rng.randf_range(0.8,1.7)),_point(s,lat,float(roadside.ground(s,lat).h)-0.02)))

## Trees, rocks and crates that stand inside a strip. They are solid, so every graphics
## setting shows all of them; fallen ones stay down until the next drive.
func _add_strip_things(chunk: Node3D, first: int, last: int) -> void:
	var crowns: Array[Transform3D] = []; var trunks: Array[Transform3D] = []; var rocks: Array[Transform3D] = []; var crates: Array[Transform3D] = []
	var where: Dictionary = {}
	for strip: Roadside.Strip in roadside.strips:
		if strip.last<first or strip.first>=last: continue
		for thing: Dictionary in strip.things:
			if int(thing.station)<first or int(thing.station)>=last: continue
			var id: int = int(thing.id)
			var push: Variant = roadside.broken.get(id)
			var parts: Array = _thing_parts(thing,push,1.0)
			match str(thing.kind):
				"tree": where[id]=trunks.size(); trunks.append(parts[0]); crowns.append(parts[1])
				"crate": where[id]=crates.size(); crates.append(parts[0])
				_: where[id]=rocks.size(); rocks.append(parts[0])
	_add_multimesh(chunk,"StripTrunks",_trunk_mesh,trunks); _add_multimesh(chunk,"StripCrowns",_foliage_mesh,crowns)
	_add_multimesh(chunk,"StripRocks",_rock_mesh,rocks); _add_multimesh(chunk,"StripCrates",_crate_mesh,crates)
	chunk.set_meta("things",where)

func _thing_parts(thing: Dictionary, push: Variant, fall: float) -> Array:
	var at: Vector3 = roadside.thing_position(thing); var size: float = float(thing.size)
	var turn := Basis(Vector3.UP,float(thing.yaw))
	var lean := Transform3D(Basis.IDENTITY,at)
	if push!=null:
		var dir := Vector3(push.x,0,push.y)
		var axis: Vector3 = Vector3.UP.cross(dir).normalized()
		if str(thing.kind)=="crate": lean = Transform3D(Basis(axis,fall*PI),at+dir*fall*2.6+Vector3.UP*(0.9*size*sin(PI*fall)))
		else: lean = Transform3D(Basis(axis,fall*deg_to_rad(84.0)),at)
	match str(thing.kind):
		"tree": return [lean*Transform3D(turn.scaled(Vector3.ONE*size),Vector3.UP*0.78*size),lean*Transform3D(turn.scaled(Vector3.ONE*size),Vector3.UP*2.45*size)]
		"crate": return [lean*Transform3D(turn.scaled(Vector3.ONE*0.95*size),Vector3.UP*0.47*size if push==null or fall<0.5 else Vector3.DOWN*0.47*size)]
	return [Transform3D(turn.scaled(Vector3(size,size*0.95,size)),at+Vector3.UP*0.34*size)]

## A truck hit something that gives way: it falls in the push direction and stays down.
func knock_down(id: int, push: Vector2) -> void:
	if id<0 or roadside.broken.has(id): return
	roadside.knock_down(id,push)
	_falling.append({"thing":roadside.strips[id/100].things[id%100],"push":push.normalized(),"t":0.0})

func _process(delta: float) -> void:
	_build_next_piece()
	_thin_next()
	for n in range(_falling.size()-1,-1,-1):
		var f: Dictionary = _falling[n]
		f.t = minf(1.0,float(f.t)+delta*1.7)
		_show_fall(f.thing,f.push,float(f.t)*float(f.t))
		if float(f.t)>=1.0: _falling.remove_at(n)

func _show_fall(thing: Dictionary, push: Variant, fall: float) -> void:
	var chunk: Node3D = _active_chunks.get(int(float(thing.station)*SAMPLE_STEP/CHUNK_LENGTH))
	if not is_instance_valid(chunk): return
	var where: Dictionary = chunk.get_meta("things",{})
	if not where.has(int(thing.id)): return
	var parts: Array = _thing_parts(thing,push,fall)
	var names: Array = ["StripTrunks","StripCrowns"] if str(thing.kind)=="tree" else ["StripCrates"]
	for k in names.size():
		var batch: MultiMeshInstance3D = chunk.get_node_or_null(str(names[k]))
		if batch: batch.multimesh.set_instance_transform(int(where[int(thing.id)]),parts[k])

## Everything stands again at the start of a drive.
func stand_up_all() -> void:
	_ensure_route()
	_falling.clear()
	var fallen: Array = roadside.broken.keys()
	roadside.stand_up_all()
	for id: int in fallen: _show_fall(roadside.strips[id/100].things[id%100],null,0.0)

func _add_end_yard(st: SurfaceTool, road_top: SurfaceTool, at: float, way: float) -> void:
	var out: float = at+way*Roadside.END_WALL
	var w: float = float(_main_pose(at).width)*0.5
	var a: float = minf(at,out); var b: float = maxf(at,out)
	_quad(road_top,_point(a,-w),_point(a,w),_point(b,-w),_point(b,w),_road_color(at))
	for side: float in [-1.0,1.0]:
		_quad(st,_point(a,side*w),_point(a,side*(w+0.8),-0.18),_point(b,side*w),_point(b,side*(w+0.8),-0.18),Color(_region.shoulder))
		var lat: float = side*(w+Roadside.EDGE)
		_quad(st,_point(a,lat,-0.2),_point(a,lat,1.15),_point(b,lat,-0.2),_point(b,lat,1.15),Color("#9b988e"))
	# Striped wall across the end of the road.
	for k in 8:
		var x0: float = lerpf(-w-Roadside.EDGE,w+Roadside.EDGE,float(k)/8.0); var x1: float = lerpf(-w-Roadside.EDGE,w+Roadside.EDGE,float(k+1)/8.0)
		var paint: Color = Color("#d9a93c") if k%2==0 else Color("#3a3d3f")
		_quad(st,_point(out,x0,-0.3),_point(out,x0,1.15),_point(out,x1,-0.3),_point(out,x1,1.15),paint)
		_quad(st,_point(out,x0,1.15),_point(out+way*0.4,x0,1.15),_point(out,x1,1.15),_point(out+way*0.4,x1,1.15),paint.lightened(0.15))
		_quad(st,_point(out+way*0.4,x0,1.15),_point(out+way*0.4,x0,-6.0),_point(out+way*0.4,x1,1.15),_point(out+way*0.4,x1,-6.0),Color("#8d8b84"))

func _add_gore(st: SurfaceTool, g: Dictionary, s: float) -> void:
	# Round yellow cushion where the bypass and the main road part.
	var at: Vector2 = roadside.gore_point(g); var y: float = Vector3(_main_pose(s).position).y
	for k in 8:
		var a: float = TAU*float(k)/8.0; var b: float = TAU*float(k+1)/8.0
		var p := Vector3(at.x+cos(a)*0.55,y-0.3,at.y+sin(a)*0.55); var q := Vector3(at.x+cos(b)*0.55,y-0.3,at.y+sin(b)*0.55)
		_quad(st,p,p+Vector3.UP*1.4,q,q+Vector3.UP*1.4,Color("#e0ad35") if k%2==0 else Color("#34383a"))
		_triangle(st,p+Vector3.UP*1.4,q+Vector3.UP*1.4,Vector3(at.x,y+1.1,at.y),Color("#e9c25c"))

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

func _add_bridge_sign(parent: Node3D,s: float,bridge: Dictionary) -> void:
	var p: Dictionary=pose(s)
	var f: Vector3=p.forward
	var yaw: float=atan2(-f.x,-f.z)
	var side: float=float(p.width)*0.5+1.55
	var text: String="BYPASS / MAIN ROAD"
	if s<float(bridge.branch_start): text="DETOUR %s  ·  %dt" % ["RIGHT →" if float(bridge.detour_side)>0 else "← LEFT",roundi(float(bridge.max_mass_kg)/1000.0)]
	elif s<float(bridge.start): text="BRIDGE  %d km/h  ·  %dt" % [roundi(float(bridge.speed_kmh)),roundi(float(bridge.max_mass_kg)/1000.0)]
	_add_box(parent,Vector3(0.13,2.7,0.13),_point(s,side,1.35),_post_material,yaw)
	_add_box(parent,Vector3(5.3,1.04,0.16),_point(s,side,2.5),_sign_material,yaw)
	var label := Label3D.new(); label.text=text; label.font_size=42; label.pixel_size=0.015
	label.modulate=Color("#ffdc8f"); label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=_point(s,side,2.5)+f*-0.11; parent.add_child(label)

func _add_turning_bay_sign(parent: Node3D,s: float,bay: Dictionary) -> void:
	var p: Dictionary=pose(s)
	var f: Vector3=p.forward
	var side: float=float(p.width)*0.5+2.8
	var yaw: float=atan2(-f.x,-f.z)
	_add_box(parent,Vector3(0.13,2.5,0.13),_point(s,side,1.25),_post_material,yaw)
	_add_box(parent,Vector3(3.8,1.0,0.14),_point(s,side,2.4),_sign_material,yaw)
	var label:=Label3D.new()
	label.text="U-TURN BAY  |  20 km/h"
	label.font_size=38; label.pixel_size=0.012
	label.modulate=Color("#ffdc8f"); label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=_point(s,side,2.4)-f*0.10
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
	label.text = "DESTINATION" if destination else str(_region.name).to_upper() + " CARGO"
	label.font_size = 38
	label.pixel_size = 0.025
	label.modulate = Color(1.0, 0.93, 0.67)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = _point(s, side - 2.5, 5.65)
	parent.add_child(label)
