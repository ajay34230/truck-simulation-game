extends SceneTree
## B04: every pothole and breaker is drawn exactly where the wheels feel it, in all ten
## regions, and always at the same places.
const World=preload("res://scripts/mountain_world.gd")
const Surface=preload("res://scripts/road_surface.gd")
const Suspension=preload("res://scripts/truck_suspension.gd")
var failures:int=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func near(c:Color,html:String)->bool:
	var k:=Color(html);return absf(c.r-k.r)<0.012 and absf(c.g-k.g)<0.012 and absf(c.b-k.b)<0.012
func drawn(chunk:Node3D,target:Vector3)->Dictionary:
	# Box, in road axes, around the vertices painted as hazard near the target.
	var out:Dictionary={"n":0,"sum":Vector3.ZERO}
	for node in chunk.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=node.mesh
		if mesh==null:continue
		for i in mesh.get_surface_count():
			if not mesh is ArrayMesh:continue
			var arrays:Array=mesh.surface_get_arrays(i)
			if arrays[Mesh.ARRAY_COLOR]==null:continue
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			if colors.size()!=verts.size():continue
			for v in verts.size():
				if not (near(colors[v],"1f2325") or near(colors[v],"554b42")):continue
				var p:Vector3=node.global_transform*verts[v]
				if p.distance_to(target)<14.0:out.n+=1;out.sum+=p
	return out
func _run()->void:
	for region in 10:
		var w:=World.new();root.add_child(w);w.configure_region(region)
		var length:float=float(w.get("total_length"));var list:Array=[];var again:Array=[];var bad:Array=[];var seen:int=0;var skipped:int=0
		for i in int(length/Surface.SPACING)+1:
			var c:float=Surface.OFFSET+i*Surface.SPACING
			if c>=length:break
			var pose:Dictionary=w.pose(c)
			var felt:Dictionary=Surface.sample(pose,c,region,0).hazard
			list.append(str(felt));again.append(str(Surface.sample(w.pose(c),c,region,0).hazard))
			var on_bridge:bool=w._is_bridge(c)
			if felt.is_empty():
				skipped+=1
				if not on_bridge:bad.append("%d m drawn, not felt"%roundi(c))
				continue
			if on_bridge:bad.append("%d m felt, not drawn"%roundi(c));continue
			if seen>=6:continue # six per region are compared in the built road
			seen+=1
			var chunk:Node3D=w._build_chunk(int(c/250.0))
			if chunk.get_parent()==null:root.add_child(chunk)
			var side:float=0.0 if felt.kind=="speed breaker" else Suspension.pothole_lateral(felt)
			var place:Vector3=w._point(c,side)
			var d:Dictionary=drawn(chunk,place)
			if d.n==0 or (d.sum/float(d.n)).distance_to(place)>0.45:bad.append("%d m off by %.2f"%[roundi(c),-1.0 if d.n==0 else (d.sum/float(d.n)).distance_to(place)])
			chunk.free()
		check(bad.is_empty() and seen>0 and list==again,"region %d: %d hazards, %d on bridges left out, %d compared with the drawn road %s"%[region,list.size(),skipped,seen,"" if bad.is_empty() else str(bad)])
		w.free()
	print("ROAD HAZARDS RESULT failures=",failures);quit(1 if failures else 0)
