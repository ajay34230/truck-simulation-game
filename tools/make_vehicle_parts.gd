extends SceneTree
## Makes, from the downloaded models, what the traffic draws beside them:
## far/<kind>.res     one piece with few triangles, for vehicles of more than 1500 triangles
## riders/<name>.res  a person of assets/models/people in the sitting pose
## Run it again when a model changes: xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/make_vehicle_parts.gd
const Fleet = preload("res://scripts/traffic_fleet.gd")
## With "-- trucks" only the detailed trucks of the traffic are made: assets/realism/trucks/far_<name>.res
const FAR_FROM: int = 1500
const FAR_MOST: int = 700
const RIDERS: Dictionary = {"driver_red_cap":"sit","driver_white_shirt":"sit","woman_purple":"sit"}
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	if not OS.get_cmdline_user_args().has("trucks"): _old()
	var real: Array = Fleet.TYPES.values().filter(func(t: Dictionary) -> bool: return t.has("real")).map(func(t: Dictionary) -> String: return t.real)
	for name: String in real: _far(name,"res://assets/realism/trucks/%s.glb","res://assets/realism/trucks/far_%s.res",1500)
	if OS.get_cmdline_user_args().has("trucks"): quit(); return
	for person: String in RIDERS: await _rider(person,RIDERS[person])
	quit()

func _old() -> void:
	for folder: String in ["far","riders"]: DirAccess.make_dir_recursive_absolute("res://assets/vehicles/"+folder)
	for file: String in DirAccess.get_files_at("res://assets/vehicles"):
		if file.ends_with(".glb"): _far(file.get_basename(),"res://assets/vehicles/%s.glb","res://assets/vehicles/far/%s.res",FAR_MOST)

func _far(kind: String, from: String, to: String, most: int) -> void:
	var root_node: Node3D = load(from%kind).instantiate()
	var parts: Array = []; var full: int = 0; var material: Material
	for m: MeshInstance3D in root_node.find_children("*","MeshInstance3D",true,false):
		var at := Transform3D.IDENTITY; var up: Node = m
		while up!=root_node: at = (up as Node3D).transform*at; up = up.get_parent()
		var count: int = m.mesh.get_faces().size()/3; full += count
		parts.append([m.mesh,at,count]); material = m.mesh.surface_get_material(0)
	if full>FAR_FROM:
		var whole := SurfaceTool.new()
		for part: Array in parts: whole.append_from(_lighter(part[0],maxi(60,int(part[2])*most/full)),0,part[1])
		var mesh: ArrayMesh = whole.commit(); if material!=null: mesh.surface_set_material(0,material)
		ResourceSaver.save(mesh,to%kind,ResourceSaver.FLAG_COMPRESS)
		print(kind," ",full," -> ",mesh.get_faces().size()/3," triangles, ",mesh.get_aabb())
	root_node.free()

## The part with about so many triangles, as long as it keeps its size.
func _lighter(source: Mesh, most: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.append_from(source,0,Transform3D.IDENTITY); _smooth(st); st.index()
	var arrays: Array = st.commit_to_arrays()
	var work := ImporterMesh.new(); work.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays); work.generate_lods(60.0,25.0,[])
	var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k in work.get_surface_lod_count(0):
		if best.size()/3<=most: break
		var next: PackedInt32Array = work.get_surface_lod_indices(0,k); var box := AABB(arrays[Mesh.ARRAY_VERTEX][next[0]],Vector3.ZERO)
		for i: int in next: box = box.expand(arrays[Mesh.ARRAY_VERTEX][i])
		var lost: Vector3 = source.get_aabb().size-box.size; var allow: Vector3 = source.get_aabb().size*(0.06 if most<700 else 0.30)+Vector3.ONE*0.03
		if lost.x>allow.x or lost.y>allow.y or lost.z>allow.z: break
		best = next
	# Only the vertices that are still used.
	var place: Dictionary = {}; var order: Array[int] = []; var index := PackedInt32Array()
	for i: int in best:
		if not place.has(i): place[i] = order.size(); order.append(i)
		index.append(place[i])
	var out: Array = []; out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		if arrays[slot]==null or arrays[slot].is_empty(): continue
		var list: Variant = arrays[slot].duplicate(); list.resize(order.size())
		for k in order.size(): list[k] = arrays[slot][order[k]]
		out[slot] = list
	out[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
	if most>=700 and index.size()/3>most*1.3 and index.size()<arrays[Mesh.ARRAY_INDEX].size()*0.9: return _lighter(mesh,most) # it halves once at a time
	return mesh

## One normal per place, so that fewer edges are kept only because of their shading.
func _smooth(st: SurfaceTool) -> void:
	st.deindex(); var a: Array = st.commit_to_arrays(); var sum: Dictionary = {}
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for k in points.size(): sum[points[k].snappedf(0.01)] = sum.get(points[k].snappedf(0.01),Vector3.ZERO)+normals[k]
	for k in points.size(): normals[k] = (sum[points[k].snappedf(0.01)] as Vector3).normalized() if sum[points[k].snappedf(0.01)].length()>0.1 else normals[k]
	a[Mesh.ARRAY_NORMAL] = normals; st.clear(); st.create_from_arrays(a)

func _rider(person: String, pose: String) -> void:
	var node: Node3D = load("res://assets/models/people/%s.glb"%person).instantiate(); root.add_child(node)
	var player: AnimationPlayer = node.find_children("*","AnimationPlayer",true,false)[0]
	for n: String in player.get_animation_list():
		if n.get_file()==pose or n==pose: player.play(n); player.seek(player.current_animation_length*0.5,true)
	for i in 3: await process_frame
	var skinned: MeshInstance3D = node.find_children("*","MeshInstance3D",true,false)[0]
	var baked: ArrayMesh = skinned.bake_mesh_from_current_skeleton_pose()
	baked.surface_set_material(0,skinned.get_active_material(0))
	ResourceSaver.save(baked,"res://assets/vehicles/riders/%s.res"%person,ResourceSaver.FLAG_COMPRESS)
	print(person," ",baked.get_faces().size()/3," triangles ",baked.get_aabb()," node ",skinned.transform); node.queue_free()
