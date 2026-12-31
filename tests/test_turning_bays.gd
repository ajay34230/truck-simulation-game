extends SceneTree
func _initialize() -> void: call_deferred("_run")
var failures: int=0
func check(ok:bool,label:String) -> void:
	if not ok: failures+=1; print("FAIL ",label)
func _run() -> void:
	var w=load("res://scripts/mountain_world.gd").new(); root.add_child(w)
	for rid in range(10):
		w.configure_region(rid)
		var bays:Array=w.turning_bays(); var grade:float=0.0; var max_curve:float=0.0; var max_gap:float=0.0; var prior:float=0.0
		check(bays.size()>=3,"region %d has enough pads: %d" % [rid,bays.size()])
		for b:Dictionary in bays:
			max_gap=maxf(max_gap,float(b.center)-prior); prior=float(b.center)
			check(float(b.width)>=22.0,"bay width")
			check(w.turning_bay_info(float(b.center)).id==b.id,"bay API")
			var f:Vector3=w.pose(float(b.flat_start)).forward
			var y:float=Vector3(w.pose(float(b.flat_start)).position).y
			for s in range(int(b.flat_start),int(b.flat_end)+1,5):
				var p:Dictionary=w.pose(float(s)); grade=maxf(grade,absf(float(p.slope)))
				check(absf(float(p.slope))<0.0001 and absf(float(p.width)-24.0)<0.01,"flat wide core")
				check(absf(Vector3(p.position).y-y)<0.002 and Vector3(p.forward).angle_to(f)<0.001,"flat straight geometry")
			for bridge:Dictionary in w.bridges(): check(float(b.end)<float(bridge.branch_start)-89.0 or float(b.start)>float(bridge.branch_end)+89.0,"separate from bridge/bypass")
		var oldf:Vector3=w.pose(0.0).forward
		for s in range(5,int(w.total_length)+1,5):
			var f:Vector3=w.pose(float(s)).forward; max_curve=maxf(max_curve,oldf.angle_to(f)/5.0); oldf=f
		max_gap=maxf(max_gap,w.total_length-prior)
		print("Region %d bay centers %s max slope %.4f max curve %.4f gap %.0fm" % [rid,str(bays.map(func(b):return int(b.center))),grade,max_curve,max_gap])
		check(max_curve<0.04,"maximum main centerline curvature")
		if not bays.is_empty():
			w.update_stream(float(bays[0].center)); await physics_frame; await physics_frame
			for child:Node in w.get_children():
				var body:StaticBody3D=child.get_node_or_null("CameraCollision")
				check(body!=null and body.collision_layer==1024 and body.collision_mask==0,"chunk collider layer")
				if body: check(body.get_child_count() in [1,2] and body.get_children().all(func(n):return n.shape is ConcavePolygonShape3D),"one ground shape and at most one for scenery")
			var p:Vector3=w.pose(float(bays[0].center)).position
			var space:PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
			var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*5.0,p-Vector3.UP*3.0,1024))
			check(not hit.is_empty(),"camera ray hits road")
			var ghost:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*5.0,p-Vector3.UP*3.0,1))
			check(ghost.is_empty(),"camera collision excluded default physics layer")
			w.set_vegetation_density(0); await physics_frame
			check(w.active_chunk_count()<=6,"bounded chunks")
	print("TURN BAY RESULT failures=",failures); quit(1 if failures>0 else 0)
