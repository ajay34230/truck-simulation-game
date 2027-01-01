extends SceneTree
## Step P07.18: bushes and stones beside the desert's side roads, smooth dunes, light far stones, and the pump that is lit at night.
var failed: int = 0
func check(ok: bool, label: String) -> void:
	if not ok: failed += 1
	print(("PASS " if ok else "FAIL ")+label)
func _initialize() -> void: call_deferred("_run")

func _tris(m: Mesh) -> int:
	var n: int = 0
	for k in m.get_surface_count(): n += (m.surface_get_arrays(k)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3
	return n

func _run() -> void:
	var list: Array[Transform3D] = []
	for i in 97: list.append(Transform3D(Basis.IDENTITY,Vector3(i,0,0)))
	var mixed: Array[Transform3D] = MountainWorld.mixed(list); var seen: Dictionary = {}; var early: float = 0.0
	for t: Transform3D in mixed: seen[int(t.origin.x)] = true
	for i in 30: early = maxf(early,mixed[i].origin.x)
	check(seen.size()==97 and early>85.0,"a lower level shows plants along the whole road piece, none twice")
	var one: Array[Transform3D] = [Transform3D.IDENTITY]; check(MountainWorld.mixed(one).size()==1 and MountainWorld.mixed([] as Array[Transform3D]).is_empty(),"short lists work")
	var dune: ArrayMesh = SceneKit.meshes()[7]; var box: AABB = dune.get_aabb(); var marked: bool = false
	for uv: Vector2 in dune.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]: marked = marked or uv!=Vector2.ZERO
	var upright: bool = true
	for n: Vector3 in dune.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]: upright = upright and n.y>-0.05
	check(_tris(dune)<=180 and not marked and upright and absf(box.end.y-0.5)<0.01,"a dune has %d triangles, faces up and is not taken for a cut bank"%_tris(dune))
	check(_tris(SceneKit.parts("real:namaqualand_boulder_04_far")[0][0])<=300 and SceneKit.parts("real:namaqualand_boulder_04_far")[0][0].surface_get_material(0)==SceneKit.parts("real:namaqualand_boulder_04")[0][0].surface_get_material(0),"the light stone wears the same pictures as the full one")
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false); main._set_region(1); var w: MountainWorld = main.world
	var bad: Array = []; var count: int = 0; var first: Array = []
	for road: int in [1,4,8]:
		w.follow(road,900.0 if road!=4 else 400.0,true); var on: MountainWorld = w.road(road); var line: PackedVector3Array = on._positions
		for chunk: Node in on._active_chunks.values():
			for name_value: String in RealModels.FILL[1]:
				var batch: MultiMeshInstance3D = chunk.get_node_or_null(name_value)
				if batch==null: continue
				for i in batch.multimesh.instance_count:
					var at: Vector3 = batch.multimesh.get_instance_transform(i).origin; var near: float = 1.0e9
					for p: Vector3 in line: near = minf(near,Vector2(p.x-at.x,p.z-at.z).length())
					count += 1
					if near<float(on._region.width)*0.5+2.4: bad.append([road,name_value,near])
					if road==1 and first.size()<40: first.append(at)
	check(count>300 and bad.is_empty(),"%d bushes and stones, none on a road: %s"%[count,bad.slice(0,3)])
	w.follow(0,200.0,true); w.follow(1,900.0,true); var again: Array = []
	for chunk: Node in w.road(1)._active_chunks.values():
		for name_value: String in RealModels.FILL[1]:
			var batch: MultiMeshInstance3D = chunk.get_node_or_null(name_value)
			if batch!=null: for i in batch.multimesh.instance_count: again.append(batch.multimesh.get_instance_transform(i).origin)
	check(first.all(func(p: Vector3) -> bool: return again.has(p)),"they stand in the same places when the road is built again")
	var pump: Dictionary = w.map.places_of("pump").filter(func(p: Dictionary) -> bool: return int(p.road)==1)[0]
	PumpLight.set_night(0.0,1.0); w.follow(1,float(pump.s),true); var light: PumpLight = w.road(1).find_child("PumpLight",true,false)
	check(light!=null and not light.visible,"by day the pump's lamps are off")
	PumpLight.set_night(1.0,0.4); check(light.visible and light._lamp.light_energy>1.0 and not light._lamp.shadow_enabled,"at night they are on, without a shadow")
	check(OwnPicture.material("fuel_station_sign").emission_enabled,"and the price sign is lit"); PumpLight.set_night(0.0,1.0)
	check(not light.visible and not OwnPicture.material("fuel_station_sign").emission_enabled,"in the morning both go off")
	check(PumpLight.need(0,0.0)==0.0 and PumpLight.need(3,0.0)==1.0 and PumpLight.need(0,0.8)>0.0,"lamps follow the hour and a dark storm")
	print("RESULT %d failed"%failed); main.queue_free(); await process_frame; quit(1 if failed>0 else 0)
