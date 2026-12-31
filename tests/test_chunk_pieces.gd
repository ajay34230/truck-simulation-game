extends SceneTree
## G06: the road ahead is built in small pieces over several frames, with the same result as at once.
const World=preload("res://scripts/mountain_world.gd")
var failures:=0
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func _print_of(chunk:Node3D)->Array:
	var out:=[]
	for n in chunk.get_children():
		var row:=[str(n.name) if not str(n.name).begins_with("@") else n.get_class()]
		if n is MeshInstance3D and n.mesh is ArrayMesh: row.append(hash(n.mesh.surface_get_arrays(0)))
		if n is MultiMeshInstance3D: row.append([n.multimesh.instance_count,n.multimesh.visible_instance_count,hash(n.multimesh.buffer)])
		out.append(row)
	return out
func _run()->void:
	for region in [0,2,6]:
		var w:=World.new();root.add_child(w);w.configure_region(region)
		w.build_in_pieces=true
		w.update_stream(600.0)
		check(w.pieces_waiting()==0 and w.active_chunk_count()==6,"region %d: a new place is complete at once"%region)
		w.update_stream(760.0)
		check(w.pieces_waiting()==1,"region %d: driving on starts one new chunk"%region)
		var frames:=0
		while w.pieces_waiting()>0 and frames<600: await process_frame;frames+=1
		check(frames>=3 and frames<600,"region %d: it is spread over several frames (%d)"%[region,frames])
		var built:Node3D=w.get("_active_chunks")[6]
		var whole:Node3D=w._build_chunk(6);w._apply_chunk_quality(whole)
		check(_print_of(built)==_print_of(whole) and built.get_child_count()>3,"region %d: same chunk as built at once (%d parts)"%[region,built.get_child_count()])
		whole.free()
		# Turning round or leaving in the middle of a chunk must not leave anything behind.
		w.update_stream(1010.0);await process_frame;w.update_stream(100.0)
		for i in 5: await process_frame
		check(w.pieces_waiting()==0 and w.active_chunk_count()==4,"region %d: a chunk no longer needed is dropped"%region)
		w.update_stream(300.0);w.configure_region(region+1);w.update_stream(100.0)
		for i in 5: await process_frame
		check(w.pieces_waiting()==0,"region %d: changing the region stops the work"%region)
		w.update_stream(300.0);w.free();await process_frame
	# The network: main.gd follows the truck on any road.
	var w:=World.new();root.add_child(w);w.configure_region(0);w.build_in_pieces=true
	w.follow(0,300.0,true);check(w.pieces_waiting()==0,"network: a new place is complete at once")
	check(w.active_chunk_count()<=12,"network: only the road near the truck is drawn (%d chunks)"%w.active_chunk_count())
	var most:=0;var built:=0
	for i in 400:
		w.follow(0,300.0+float(i)*1.5)
		var now:=0
		for k in range(0,w.map.roads.size()):
			if k==0 or w.get("_others").has(k): now+=w.road(k).pieces_waiting()
		most=maxi(most,now);built+=int(now>0);await process_frame
	check(built>20,"network: chunks are built in pieces while driving (%d frames)"%built)
	check(most==1,"network: one at a time (%d)"%most)
	var here:Node3D=w.get("_active_chunks").get(3)
	check(w.active_chunk_count()<=14,"network: and what is behind is freed (%d chunks)"%w.active_chunk_count())
	check(here!=null and here.get_node_or_null("CameraCollision")!=null,"network: the chunk under the truck is finished")
	w.free()
	print("chunk_pieces failures=%d"%failures);quit(1 if failures else 0)
