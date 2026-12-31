extends SceneTree
## P07.1 to P07.3: work sites, surfaces as data and places that can be changed alone (docs/FUTURE_WORK.md).
const World = preload("res://scripts/mountain_world.gd")
var failed: int = 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else: failed += 1; print("FAIL ",label)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	check(WorkSites.MARKS.size()==10 and range(10).all(func(r: int) -> bool: return RoadMap.of(r).sites.is_empty()),"every region loads without work sites")
	var map: RoadMap = RoadMap.of(1)
	var sites: Array[Dictionary] = WorkSites.read([[1,500.0,1,40.0,40.0,-1],[1,2.0,-1,500.0,3.0,0],[99,10.0,1,40.0,40.0,-1],[1,10.0,1,40.0,40.0,9999],[1,5.0]],map.roads,map.places)
	check(sites.size()==2 and is_equal_approx(sites[0].length,40.0),"good marks are read, broken ones are left out")
	check(sites[1].length<=WorkSites.MOST and sites[1].depth>=8.0 and sites[1].s>=sites[1].length*0.5,"a mark stays beside its road and small")
	var bad: Array = []
	for region: int in GroundLook.SETS:
		for r: Dictionary in RoadMap.of(region).roads:
			if not RoadSurface.PROFILES.has(str(r.surface)) or not GroundLook.ROADS.has(str(r.surface)): bad.append(r.surface)
	check(bad.is_empty(),"every road has a grip in one table and a look in the other: %s"%[bad])
	var before: Dictionary = RoadSurface.sample({"surface":"sand"},20.0,1,0); GroundLook.set_detail(0)
	check(before==RoadSurface.sample({"surface":"sand"},20.0,1,0),"the look never changes the grip"); GroundLook.set_detail(2)
	# One place taken away and built again, the rest of the road untouched.
	var w := World.new(); root.add_child(w); w.configure_region(1); var places: Array = map.place_on(0).filter(func(p: Dictionary) -> bool: return str(p.kind)!="gate")
	check(not places.is_empty(),"the main road has a stop"); var id: int = places[0].id; w.update_stream(float(places[0].s))
	var own: Node = w.find_child("Place_%d"%id,true,false); check(own!=null and int(own.get_meta("place"))==id and own.get_child_count()>1,"a stop stands under its own number")
	var chunk: Node = own.get_parent(); var others: int = chunk.get_child_count()-1; var parts: int = own.get_child_count()
	check(w.rebuild_place(id,true) and w.find_child("Place_%d"%id,true,false)==null and chunk.get_child_count()==others,"it goes away alone")
	w._add_place(chunk,places[0]); check(w.rebuild_place(id) and w.find_child("Place_%d"%id,true,false).get_child_count()==parts and chunk.get_child_count()==others+1,"and is built again the same")
	var far: Array = map.places.filter(func(p: Dictionary) -> bool: return int(p.road)!=0)
	check(not w.rebuild_place(int(far[0].id)),"a stop on another road is not this road's to change")
	w.free(); print("RESULT %d failed"%failed); quit(1 if failed>0 else 0)
