extends SceneTree
## People stand near the places of the map; animals cross where the road is open, get away, and a
## careless driver pays a small fine.
const Life = preload("res://scripts/road_life.gd")
var fails: int = 0
var main
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func cross(speed: float, brake: bool, horn: bool) -> Dictionary:
	var life: Life = main.life; life.clear(); life._road = int(main.truck.road_id)
	var out: Dictionary = {"met":false,"fine":0,"slow":99.0,"left":0}
	for tries in 40:
		main.truck.reset_at(200.0+float(tries)*180.0); main.truck.speed_mps = speed; life._start_crossing(main.truck)
		if not life._herd.is_empty(): break
	if life._herd.is_empty(): return out
	out.met = true
	var v: float = speed; var dt: float = 1.0/30.0
	for i in 1500:
		var near: float = 1.0e9; var on: bool = false
		for a: Dictionary in life._herd:
			var g: float = float(a.s)-main.truck.distance_m
			if g>-3.0: near = minf(near,g)
			if a.mood in ["walk","run"] and g>0.0: on = true
		if brake: v = move_toward(v,0.0 if on and near<v*v/6.0+14.0 else speed,(4.0 if on else 2.0)*dt)
		else: v = speed
		if horn and i%60==0: life.horn(main.truck)
		main.truck.speed_mps = v; main.truck.distance_m += v*dt; main.truck._place(main.truck._pose(main.truck.distance_m))
		life.step(dt,main.truck,null)
		for e: Dictionary in life.events: out.fine += int(e.fine)
		life.events.clear(); out.slow = minf(out.slow,v); out.left = i
		if life._herd.is_empty(): break
	return out
func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main._start_quick({"region":5,"truck":0,"traffic":0}); main.traffic.density = 0
	var place: Dictionary = main.world.map.places_of("house")[0]
	main.truck.set_road(int(place.road)); main.truck.reset_at(float(place.s)-40.0)
	for i in 30: main.life.step(0.1,main.truck,null)
	var folk: Array = main.life._people.get(int(place.id),[]); check(folk.size()==3,"three people stand at a village house")
	var road: Node = main.world.road(int(place.road)); var pose: Dictionary = road.pose(float(place.s)); var clear: bool = true
	for one: Array in folk: if absf((one[0].position-pose.position).dot(pose.right))<float(pose.width)*0.5+3.0: clear = false
	check(clear,"beside the paving, not on it")
	main.life.step(0.6,main.truck,null,{"road":place.road,"s":place.s}); check(not main.life._people.has(int(place.id)),"where the truck loads, only the workers are there")
	main.truck.reset_at(float(place.s)-400.0); for i in 10: main.life.step(0.1,main.truck,null)
	check(not main.life._people.has(int(place.id)),"nobody is kept far away")
	if main.life._scene("animals/cow_brown")==null: print("INFO animal models are not in this copy, crossings are not tested")
	else:
		main.truck.set_road(0)
		var careful: Dictionary = cross(12.0,true,false); check(careful.met and careful.fine==0,"cows cross, a driver who brakes has no trouble (down to %.1f m/s)"%careful.slow)
		var horn: Dictionary = cross(8.0,true,true); check(horn.met and horn.fine==0,"with the horn they hurry")
		var fines: int = 0; var met: int = 0
		for i in 8:
			var rash: Dictionary = cross(17.0,false,false); met += 1 if rash.met else 0; fines += rash.fine
		check(met==8 and fines<=60*8*3,"eight rash passes: %d coins of fines, truck damage %.0f"%[fines,main.truck.damage])
	main._return_to_menu(); check(main.life._people.is_empty() and main.life._herd.is_empty(),"nobody is left in the menu")
	print("%d failed"%fails); quit(1 if fails>0 else 0)
