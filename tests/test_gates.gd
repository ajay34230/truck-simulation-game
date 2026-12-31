extends SceneTree
## The link roads: driving over a gate changes the region and the trip goes on.
var fails: int = 0
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	var worst: int = 0
	for r in 10:
		main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
		main._start_quick({"region":r,"truck":0,"traffic":1})
		var next: int = (r+1)%10; var gate: Dictionary = main.world.map.gate_to(next); var t: Node = main.truck
		var out: bool = float(gate.s)>main.world.map.length(int(gate.road))*0.5
		t.set_road(int(gate.road)); t.reset_at(float(gate.s)-(30.0 if out else -30.0)); t.heading_error = 0.0 if out else PI; t.speed_mps = 12.0
		var began: int = Time.get_ticks_msec()
		for i in 400:
			t.speed_mps = 12.0; t.step(1.0/30.0,0.5,0.0,0.0,false); main._watch_gate()
			if int(main.world.region_id)==next: break
		worst = maxi(worst,Time.get_ticks_msec()-began)
		var ok: bool = int(main.world.region_id)==next and int(main.world.map.roads[int(t.road_id)].gate)==r
		for i in 60: t.step(1.0/30.0,0.5,0.0,0.0,false)
		check(ok and not t.rolled_over and absf(t.speed_mps)>3.0,"region %d leads into region %d and the truck drives on"%[r,next])
		var snap: Dictionary = main._snapshot(); check(not main.journeys.validate_snapshot(snap).is_empty(),"a trip there can be saved")
	print("INFO slowest crossing %d ms"%worst); main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	print("%d failed"%fails); quit(1 if fails>0 else 0)
