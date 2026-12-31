extends SceneTree
## The next stop can lie behind the truck. One press turns it round, free, when the road is clear.
const M = preload("res://scripts/missions.gd")
var fails: int = 0
var main
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false); var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 3: main.journeys.delete_slot(i)
	var job: Dictionary = {}
	while job.is_empty() or job.type!="two_stop": job = M.make(4,{"level":3,"trucks":main.economy.garage(),"recent":[]},rng,false,true)
	main._menu_request("start_contract",{"job":job}); var t: Node = main.truck; var tr: Node = main.traffic
	check(main.delivery_phase=="pickup","the trip begins %s"%main.delivery_phase)
	main.delivery_phase = "drive"; tr.active_count = 0; tr._full = 0; main.happenings.clear()
	var s: float = 1200.0
	t.set_road(0); t.reset_at(s); main._way_left()
	var dir: float = signf(float(main.guide.way.legs[0].to)-float(main.guide.way.legs[0].from))
	t.heading_error = 0.0 if dir>0.0 else PI; t.settle(t._pose(s)); main._update_dashboard()
	check(not main._can_turn_round(),"facing the right way there is nothing to turn")
	t.heading_error = PI if dir>0.0 else 0.0; t.lateral_m = dir*1.5; t.speed_mps = 4.0; t.settle(t._pose(s))
	check(not main._can_turn_round() and main._directions("").contains("TURN ROUND"),"driving away from the stop, the driver is told to stop: %s"%main._directions(""))
	t.speed_mps = 0.0; main._update_dashboard()
	check(main._can_turn_round() and main.ui._hud["action"].visible,"standing, the button turns the truck")
	# Somebody comes along the other lane.
	tr.active_count = 1; tr._dress(0,"car_sedan"); tr.roads[0] = 0; tr.directions[0] = int(dir); tr.positions[0] = s-dir*20.0; tr.waiting[0] = 0.0; tr.speeds[0] = 10.0; tr.lanes[0] = tr._lane_at(s-dir*20.0,int(dir),0)
	var damage: float = t.damage; var cargo: float = t.cargo_condition; var fuel: float = t.fuel; var coins: int = main.economy.coins
	main._action(); check(signf(cos(t.heading_error))!=dir,"not in front of a car that comes")
	# Somebody waits close behind the truck in the lane it leaves.
	tr.directions[0] = -int(dir); tr.positions[0] = s+dir*8.0; tr.speeds[0] = 0.0; tr.lanes[0] = tr._lane_at(s,-int(dir),0)
	main._action()
	check(signf(cos(t.heading_error))==dir and t.lateral_m*dir<0.0 and absf(t.lateral_m)<3.0 and t.distance_m==s,"with one waiting behind it the truck turns and stands the right way in its own lane (%.1f, %.1f m)"%[t.heading_error,t.lateral_m])
	check(t.damage==damage and t.cargo_condition==cargo and t.fuel==fuel and main.economy.coins==coins,"and it costs nothing")
	check(not main._can_turn_round(),"once is enough")
	# A long row of cars comes along the lane the truck wants: they stop for it after one press.
	t.heading_error = PI if dir>0.0 else 0.0; t.lateral_m = dir*1.5; t.settle(t._pose(s)); tr.active_count = 10; tr._full = 10; tr.share = 3.0
	for i in 10: tr._dress(i,"car_sedan"); tr.roads[i] = 0; tr.directions[i] = int(dir); tr.positions[i] = s-dir*(16.0+27.0*i); tr.waiting[i] = 0.0; tr.cruise[i] = 12.0; tr.speeds[i] = 12.0; tr.lanes[i] = tr._lane_at(tr.positions[i],int(dir),i); tr.turning[i] = {}; tr.passing[i] = false; tr.give_way[i] = 0.0; tr._blend[i] = 1.0; tr.asked[i] = -1.0
	main._action(); var turned: float = -1.0
	for n in 450:
		main._physics_process(1.0/30.0)
		if turned<0.0 and signf(cos(t.heading_error))==dir: turned = n/30.0
	check(turned>0.0 and turned<12.0 and t.damage==damage,"in a row of traffic the others let it turn after %.1f s, damage %.1f"%[turned,t.damage-damage])
	tr.active_count = 0; tr._full = 0; t.reset_at(s); t.speed_mps = 0.0
	# Recover points the truck along the way too.
	t.heading_error = PI if dir>0.0 else 0.0; t.settle(t._pose(s)); main._recover()
	check(signf(cos(t.heading_error))==dir,"Recover puts the truck back facing the next stop")
	# Nose to nose with a bus on a narrow road: Recover gets the truck out of it.
	t.reset_at(s); t.heading_error = 0.0 if dir>0.0 else PI; t.lateral_m = 0.0; t.settle(t._pose(s)); tr.active_count = 1; tr._full = 1
	tr._dress(0,"indian_bus"); tr.roads[0] = 0; tr.directions[0] = -int(dir); tr.positions[0] = s+dir*9.0; tr.waiting[0] = 0.0; tr.speeds[0] = 0.0; tr.lanes[0] = tr._lane_at(tr.positions[0],-int(dir),0)
	main._recover()
	check((tr.waiting[0]>0.0 or absf(tr.positions[0]-t.distance_m)>24.0) and t.lateral_m*dir<-0.8,"Recover clears the road in front and stands in its own lane, %.1f m"%t.lateral_m)
	tr.active_count = 0; tr._full = 0
	# Badly damaged but not broken down: nobody comes to help yet, so the truck still climbs.
	var weak: Array = []
	for model in 8:
		var hill: Node3D = load("res://scripts/truck.gd").new(); root.add_child(hill); var w: Node = load("res://scripts/mountain_world.gd").new(); root.add_child(w); w.configure_region(0)
		hill.setup(w,model,{},float(load("res://scripts/economy.gd").TRUCKS[model].capacity_kg)); hill.reset_at(800.0)
		for n in 1500:
			hill.damage = 97.0; hill.lateral_m = 0.0; hill.heading_error = 0.0; hill.step(1.0/30.0,1.0,0.0,0.0,false)
		if hill.distance_m<850.0: weak.append([model,roundf(hill.distance_m)])
		hill.free(); w.free()
	check(weak.is_empty(),"every full truck climbs the steepest road with 97 %% damage %s"%str(weak))
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	print("%s"%("ALL PASS" if fails==0 else "%d FAIL"%fails)); quit(1 if fails>0 else 0)
