extends SceneTree
const Help=preload("res://tests/dock_help.gd")

const W = preload("res://scripts/mountain_world.gd")
const T = preload("res://scripts/truck.gd")
const E = preload("res://scripts/economy.gd")
const M = preload("res://scenes/main.tscn")
var failures: int = 0
var max_chunks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1

func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	var start_ms := Time.get_ticks_msec()
	var world = W.new()
	root.add_child(world)
	var length: float = 0.0
	var grade: float = 0.0
	var min_width: float = 100.0
	var prior: Vector3 = world.pose(0.0).position
	for s in range(5,10001,5):
		var p: Dictionary = world.pose(float(s))
		length += prior.distance_to(p.position)
		prior = p.position
		grade = maxf(grade,absf(p.slope))
		min_width = minf(min_width,float(p.width))
	check(absf(length-10000.0) < 2.0,"continuous 10 km route: %.2f m; max grade %.2f%%; min width %.2f m" % [length,grade*100.0,min_width])
	var truck = T.new()
	root.add_child(truck)
	var weights := [500.0,2200.0,4800.0]
	for i in range(3):
		truck.setup(world,i,{},weights[i])
		truck.steering_assist = true # automated traversal driver
		var steps: int = 0
		var start_run := Time.get_ticks_msec()
		while truck.distance_m < 9999.0 and steps < 54000 and not truck.rolled_over and truck.fuel > 0.0:
			# Test driver explicitly selects the bypass for overweight vehicles.
			var bridge: Dictionary=world.bridge_info(truck.distance_m)
			if not bridge.is_empty() and truck.get_gross_mass_kg()>float(bridge.max_mass_kg) and truck.can_choose_detour(): truck.choose_detour()
			# Drive conservatively: no full-throttle high-speed cornering.
			var gas: float=1.0 if truck.speed_mps<15.0 else 0.0
			var slow: float=0.25 if truck.speed_mps>16.0 else 0.0
			truck.step(1.0/30.0,gas,slow,0.0,false)
			if steps % 90 == 0:
				world.update_stream(truck.distance_m)
				max_chunks = maxi(max_chunks,world.active_chunk_count())
			if steps % 900 == 0: await process_frame
			steps += 1
		check(truck.distance_m >= 9999.0 and not truck.rolled_over,"truck %d with %d kg completed %.1f m; simulated %.1f s; fuel %.1f%%; cargo %.1f%%; damage %.1f%%; host %.2f s" % [i,int(weights[i]),truck.distance_m,float(steps)/30.0,truck.fuel,truck.cargo_condition,truck.damage,float(Time.get_ticks_msec()-start_run)/1000.0])
	check(max_chunks <= 6,"streamed chunk maximum: %d" % max_chunks)
	truck.setup(world,0,{},350.0)
	truck.steering_assist = true # automated traversal driver
	truck.reset_at(200.0)
	for i in range(120): truck.step(1.0/30.0,1.0,0.0,0.0,false)
	for i in range(180): truck.step(1.0/30.0,0.0,1.0,0.0,false)
	check(truck.speed_mps < -0.2,"service brake to reverse; speed %.2f m/s" % truck.speed_mps)
	truck.reset_at(200.0)
	for i in range(900):
		truck.step(1.0/30.0,1.0,0.0,1.0,false)
		if truck.rolled_over: break
	check(truck.damage > 0.0,"edge impact/rollover damage %.1f" % truck.damage)
	truck.reset_at(200.0)
	check(not truck.rolled_over and absf(truck.speed_mps) < 0.01 and absf(truck.lateral_m) < 0.01,"recovery")
	truck.queue_free()
	world.queue_free()
	await process_frame
	var main = M.instantiate()
	root.add_child(main)
	await process_frame
	main.set_physics_process(false)
	main.set_process(false)
	main.economy.coins = 400
	main.economy.own(1)
	main.economy.upgrades.fill(0)
	main.economy.selected_truck = 0
	main.economy.selected_contract = 0
	main._start_contract()
	check(main.delivery_phase == "pickup","start contract -> pickup")
	Help.pick_up(main)
	check(main.delivery_phase == "drive" and main.truck.cargo_kg == 350.0,"pickup -> cargo loaded and drive")
	# Stage a genuine closing contact on the oncoming lane, away from endpoint spawning.
	main.truck.reset_at(200.0)
	main.traffic.density = 2
	main.traffic.reset(200.0)
	main.traffic.positions[0] = main.truck.distance_m + 2.0
	main.traffic.directions[0] = -1
	main.traffic.speeds[0] = 10.0
	main.truck.lateral_m = main.traffic.lanes[0]
	main.truck.speed_mps = 14.0
	main.traffic.step(1.0/30.0,main.truck,1)
	check(main.truck.damage > 0.0,"traffic lane contact damage")
	main.truck.damage = 0.0
	main.truck.cargo_condition = 100.0
	main.truck.reset_at(0.0)
	main.traffic.reset(0.0)
	main._set_controls(2,1,0)
	check(main.economy.control_size == 2 and main.economy.control_opacity == 1 and main.economy.steering_sensitivity == 0,"control preference state")
	main._action()
	check(main.delivery_phase == "drive","delivery prevented before destination")
	main.truck.steering_assist = true # scripted route completion; player default remains manual
	var steps: int = 0
	while main.truck.distance_m < main.destination - 35.0 and steps < 20000:
		var gas: float = 1.0 if main.truck.speed_mps<13.0 else 0.0
		main.truck.step(1.0/30.0,gas,0.0,0.0,false)
		main.elapsed += 1.0/30.0
		if steps%90 == 0: main.world.update_stream(main.truck.distance_m)
		if steps%900 == 0: await process_frame
		steps+=1
	# Park carefully, using service brake until nearly stopped.
	while main.truck.speed_mps > 1.0 and steps < 22000:
		main.truck.step(1.0/30.0,0.0,1.0,0.0,false)
		steps+=1
	# Final low-speed approach if the safe braking point was conservative.
	while main.truck.distance_m < main.destination - 9.0 and steps < 24000:
		var gas: float = 0.23 if main.truck.speed_mps < 3.0 else 0.0
		main.truck.step(1.0/30.0,gas,0.0,0.0,false)
		steps += 1
	for i in range(45): main.truck.step(1.0/30.0,0.0,0.0,0.0,true)
	print("PARK distance=%.2f target=%.2f speed=%.2f" % [main.truck.distance_m,main.destination,main.truck.speed_mps])
	Help.hand_over(main)
	check(main.delivery_phase == "complete" and main.last_reward > 0 and main.economy.coins > 400,"delivery -> rewarded -> completed; reward %d" % main.last_reward)
	var saved = E.new()
	saved.load_progress()
	check(saved.coins == main.economy.coins,"saved coins reload: %d" % saved.coins)
	main.economy.coins = 19000
	check(main.economy.buy(1) and main.economy.owned[1],"garage purchase")
	check(main.economy.upgrade(1) and main.economy.upgrades[1] == 1,"garage upgrade")
	main._action()
	check(main.delivery_phase == "menu","return to garage")
	main.free()
	print("RESULT failures=%d; headless elapsed=%dms" % [failures,Time.get_ticks_msec()-start_ms])
	quit(1 if failures > 0 else 0)
