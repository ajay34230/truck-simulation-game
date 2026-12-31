extends SceneTree
## Broken-down trucks, closed roads and check posts: found on fitting places, solid, and passable.
const Events = preload("res://scripts/road_events.gd")
const M = preload("res://scripts/missions.gd")
const Map = preload("res://scripts/road_map.gd")
var fails: int = 0
var main
var rng := RandomNumberGenerator.new()
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func garage() -> Array: return [{"truck":0,"bodies":["open"],"levels":{}},{"truck":1,"bodies":["open"],"levels":{}}]
func find(kind: String, region: int) -> Dictionary:
	for i in 60:
		var job: Dictionary = M.make(region,{"level":3,"trucks":main.economy.garage(),"recent":[]},rng,false,true)
		if job.is_empty() or bool(job.get("fast",false)): continue
		for n in 6:
			var e: Dictionary = Events.plan(main.world,job,rng.randi(),kind)
			if not e.is_empty(): return {"job":job,"event":e}
	return {}
func begin(found: Dictionary) -> void:
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	main._start_contract({"job":found.job}); main.happenings.clear(); main.happenings._world = main.world; main.happenings.event = found.event
	main.delivery_phase = "drive"; main.traffic.density = 0; main.traffic.active_count = 0; main.traffic._full = 0
func at(gap: float, lat: float = 0.0) -> void:
	var e: Dictionary = main.happenings.event; var t: Node = main.truck
	t.set_road(int(e.road)); t.reset_at(float(e.s)-float(e.dir)*gap); t.heading_error = 0.0 if int(e.dir)>0 else PI; t.lateral_m = lat*float(e.dir); t._place(t._pose(t.distance_m))
	main.world.follow(int(e.road),t.distance_m,true)
func steps(n: int) -> void: for i in n: main.happenings.step(1.0/30.0,main.truck,main.traffic,false); main._road_news()
func drive(speed: float, seconds: float) -> void:
	main.truck.speed_mps = speed
	for i in int(seconds*60.0): main.truck.step(1.0/60.0,0.35,0.0,0.0,false); main.happenings.step(1.0/60.0,main.truck,main.traffic,false)
func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false); rng.seed = 11
	var count: Dictionary = {}; var made: int = 0; var begun: int = Time.get_ticks_msec()
	main._set_region(1)
	for i in 90:
		var job: Dictionary = M.make(1,{"level":3,"trucks":main.economy.garage(),"recent":[]},rng,false,true)
		if job.is_empty(): continue
		made += 1; var e: Dictionary = Events.plan(main.world,job,rng.randi()); var k: String = str(e.get("kind","nothing")); count[k] = int(count.get(k,0))+1
	check(count.size()>=4 and int(count.nothing)>made/4,"%d trips meet %s, %.0f ms each"%[made,str(count),float(Time.get_ticks_msec()-begun)/90.0])
	# A broken-down truck.
	var found: Dictionary = find("breakdown",1); begin(found); at(24.0); steps(20)
	check(main.happenings._nodes.size()>5,"a broken-down truck with cones, a sign and its driver stands there")
	var before: int = main.economy.coins
	main.truck.speed_mps = 0.0; check(main.happenings.can_help(main.truck),"stopped near it the driver can be helped")
	main._action(); steps(170); check(main.economy.coins==before+Events.HELP_PAY and main.happenings.done,"helping takes five seconds and brings %d coins"%(main.economy.coins-before))
	var hurt: float = main.truck.damage; at(40.0,-float(main.happenings.event.half)*0.45); drive(10.0,6.0)
	check(main.truck.damage>hurt and main.happenings.ahead(main.truck)>0.0,"driving straight into it stops and damages the truck")
	hurt = main.truck.damage; at(40.0,float(main.happenings.event.half)-1.5); drive(8.0,9.0)
	check(main.happenings.ahead(main.truck)<-5.0 and main.truck.damage-hurt<1.0,"there is room to go round it")
	# Traffic goes round it too.
	at(120.0,0.0); main.traffic.density = 3; main.traffic.active_count = 1; steps(5)
	var tr = main.traffic; var e: Dictionary = main.happenings.event
	tr._put(0,int(e.road),float(e.s)-float(e.dir)*90.0); tr.directions[0] = int(e.dir); tr._put(0,int(e.road),float(e.s)-float(e.dir)*90.0); tr.directions[0] = int(e.dir)
	main.truck.reset_at(float(e.s)-float(e.dir)*170.0); main.truck.lateral_m = 0.0; main.truck.speed_mps = 0.0; main.truck.heading_error = 0.0 if int(e.dir)>0 else PI
	for i in 1500:
		main.happenings.step(1.0/30.0,main.truck,tr,false); tr._full = 1; tr.active_count = 1; tr.step(1.0/30.0,main.truck,1)
		if (tr.positions[0]-float(e.s))*float(e.dir)>25.0: break
	check((tr.positions[0]-float(e.s))*float(e.dir)>20.0,"traffic drives round it as well (%.0f m past)"%((tr.positions[0]-float(e.s))*float(e.dir)))
	# A check post.
	found = find("check",1); begin(found); at(60.0,-1.5); steps(20)
	main.truck.speed_mps = 0.0; at(float(main.truck.get_vehicle_length())*0.5+1.0,-1.5); steps(110); before = main.economy.coins
	check(main.happenings.done and main.economy.coins==before,"stopping at the line three seconds is enough")
	begin(found); at(30.0,-1.5); steps(20); before = main.economy.coins; drive(12.0,4.0); main._road_news()
	check(main.economy.coins==before-Events.NO_STOP_FINE,"driving on costs %d coins"%(before-main.economy.coins))
	# A closed road.
	var turns: int = 0; var shown: Dictionary = {}
	for r in 10:
		main._set_region(r); var f: Dictionary = find("closed",r)
		if f.is_empty(): print("INFO region %d has no closed road in this sample"%r)
		else: turns += 1; shown = f if shown.is_empty() or r==4 else shown
	check(turns>=7,"%d of 10 regions can close a road and have another way"%turns)
	main._set_region(int(shown.event.region)); begin(shown); var ev: Dictionary = shown.event
	main.truck.set_road(int(ev.turn.road)); main.truck.reset_at(float(ev.turn.s)-float(ev.turn.dir)*300.0); steps(30)
	check(main.happenings.known,"it is announced before the turn-off")
	main._way_left(); var free: bool = true
	for leg: Dictionary in main.guide.way.legs: if int(leg.road)==int(ev.road) and (float(leg.from)-float(ev.s))*(float(leg.to)-float(ev.s))<0.0: free = false
	check(free and not main.guide.way.legs.is_empty(),"the map leads round it, %.0f m longer, for %d coins"%[float(ev.extra),main.happenings.detour_pay()])
	at(45.0,0.0); steps(20); drive(10.0,8.0); check(main.happenings.ahead(main.truck)>0.0,"nobody gets through the barrier")
	main.delivery_phase = "pickup"
	var snap: Dictionary = main._snapshot(); check(bool(snap.event_known) and not main.journeys.validate_snapshot(snap).is_empty(),"a saved trip remembers it")
	main._return_to_menu(); check(main.happenings._nodes.is_empty(),"nothing is left in the menu")
	for i in 3: main.journeys.delete_slot(i)
	print("%d failed"%fails); quit(1 if fails>0 else 0)
