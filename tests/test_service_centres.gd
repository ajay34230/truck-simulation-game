extends SceneTree
## Service centres: every region has them, every truck gets in and out by driving, the work is paid
## once and really done, the menu garage agrees, a save in the middle is safe, and upgrades show.
const Game = preload("res://scenes/main.tscn")
const Orders = preload("res://scripts/service_orders.gd")
const Hall = preload("res://scripts/service_hall.gd")
const DT: float = 1.0/30.0
var failures: int = 0
var main
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("_run")
func spin(n: int) -> void: for i in n: main._physics_process(DT)
func button(meta: String) -> Button:
	for b: Node in main.front.find_children("*","Button",true,false): if str(b.get_meta("service","")) == meta: return b
	return null
## A plain robot driver: from the road beside the yard into the hall. Returns true once inside.
func drive_in(place: Dictionary, way: float) -> bool:
	var truck = main.truck; var road: Node = main.world.road(int(place.road)); var side: float = float(place.side)
	truck.set_road(int(place.road)); truck.reset_at(float(place.s)-way*46.0)
	if way < 0.0: truck.heading_error = PI
	truck.lateral_m = side*float(road._half_at(float(place.s)))*0.45; truck.settle(road.pose(truck.distance_m)); main.service.stage = ""; main.traffic.reset(-5000.0,0)
	for i in 1500:
		main.ui.throttle = 0.0; main.ui.brake = 0.0
		if main.service.stage in ["","in"]:
			var left: float = (float(place.s)-float(truck.distance_m))*way; var want: float = side*(float(road._half_at(float(place.s)))+Hall.MIDDLE)
			var line: float = want if left < 41.0 else side*float(road._half_at(float(place.s)))*0.45
			var off: float = (float(truck.lateral_m)-line)*way; var turn: float = float(truck.heading_error) if way > 0.0 else wrapf(float(truck.heading_error)-PI,-PI,PI)
			main.ui.steering = clampf((clampf(-off*0.16,-0.45,0.45)-turn)*2.4,-1.0,1.0)
			main.ui.throttle = 0.55 if float(truck.speed_mps) < 3.4 else 0.0; main.ui.brake = 0.4 if float(truck.speed_mps) > 4.2 else 0.0
		main._physics_process(DT)
		if main.service.stage == "choose": main.ui.throttle = 0.0; main.ui.steering = 0.0; return true
	print("  stuck: paused ",main.paused," phase ",main.delivery_phase," page ",main.menu_page," rolled ",truck.rolled_over," stage ",main.service.stage," s ",truck.distance_m-float(place.s)," lat ",truck.lateral_m," v ",truck.speed_mps," hits ",truck.last_hit," traffic ",truck.traffic_status," ",truck._traffic_limit_mps," ",truck._traffic_stop_s," gear ",truck.gear," surface ",truck.road_profile.get("surface","")," road ",truck.road_warning," lat dist ",main.traffic.active_count() if main.traffic.has_method("active_count") else 0); return false
## Out at the other end and back onto the road.
func drive_out(place: Dictionary, way: float) -> bool:
	var truck = main.truck; var side: float = float(place.side); var road: Node = main.world.road(int(place.road))
	for i in 1500:
		if main.service.stage in ["out",""]:
			var gone: float = (float(truck.distance_m)-float(place.s))*way; var want: float = side*(float(road._half_at(float(place.s)))+Hall.MIDDLE) if gone < 12.0+truck.get_vehicle_length()*0.4 else side*float(road._half_at(float(place.s)))*0.4
			var off: float = (float(truck.lateral_m)-want)*way; var turn: float = float(truck.heading_error) if way > 0.0 else wrapf(float(truck.heading_error)-PI,-PI,PI)
			main.ui.steering = clampf((clampf(-off*0.16,-0.45,0.45)-turn)*2.4,-1.0,1.0); main.ui.throttle = 0.5 if float(truck.speed_mps) < 3.6 else 0.0
			if gone > 45.0 and absf(float(truck.lateral_m)) < float(road._half_at(float(place.s))): main.ui.throttle = 0.0; main.ui.steering = 0.0; return true
		main._physics_process(DT)
	print("  stuck outside: stage ",main.service.stage," s ",truck.distance_m-float(place.s)," lat ",truck.lateral_m," v ",truck.speed_mps); return false
func quick(region: int, truck: int) -> void:
	if main.delivery_phase != "menu": main._return_to_menu()
	for i in 3: main.journeys.delete_slot(i)
	main._start_quick({"region":region,"truck":truck,"traffic":0})
func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0
	main = Game.instantiate(); root.add_child(main); await process_frame
	main.economy.own(8); main.economy.coins = 500000; main.settings.set_values({"tutorial_hints":false})
	_rules(); _looks()
	# Places
	for r in 10:
		var map: RoadMap = RoadMap.of(r); var list: Array = map.places_of("service")
		check(list.size() >= 2,"region %d has %d service centres" % [r,list.size()])
	# One truck in every region, another one each time, from both ends of the hall.
	# With "-- all" every truck in every region, which also visits every centre from both ends.
	var every: bool = OS.get_cmdline_user_args().has("all")
	for turn in 80 if every else 10:
		var r: int = turn/8 if every else turn; var t: int = turn%8; quick(r,t); var list: Array = main.world.map.places_of("service"); var place: Dictionary = list[turn%list.size()]; var way: float = 1.0 if (turn/list.size()+turn)%2 == 0 else -1.0
		main.truck.damage = 40.0; main.truck.component_wear["tyres"] = 60.0; var hits: int = main.truck.hits
		var inside: bool = drive_in(place,way)
		check(inside and main.truck.hits == hits,"region %d: %s rolls in without a scratch" % [r,Fleet.TRUCKS[t].name])
		if not inside: continue
		var solid: Dictionary = {}
		for h: Dictionary in main.world.road(int(place.road)).roadside.halls: if absf(float(h.s)-float(place.s)) < 1.0: solid = h
		check(solid.shut == [true,true] and main.service._open == [0.0,0.0],"  both doors are shut while the list is open")
		main._menu_request("service_all",{}); main._menu_request("service_start",{})
		check(main.service.stage == "work" and main.truck.damage == 0.0 and main.truck.component_wear.tyres == 0.0,"  the repair is done")
		spin(400); check(main.service.stage == "out" and not main.paused and main.ui.visible,"  the far door opens and the wheel is the player's again")
		check(drive_out(place,way) and main.truck.hits == hits,"  and it drives back onto the road")
	await _trip()
	_shown()
	print("failures: ",failures); quit(1 if failures else 0)

func _rules() -> void:
	var e: MountainEconomy = main.economy; e.truck_damage[1] = 50.0; e.truck_wear[1] = {"brakes":80.0,"engine":45.0}
	var state: Dictionary = {"damage":50.0,"wear":{"brakes":80.0,"engine":45.0,"tyres":0.0},"free":false}
	check(Orders.price(e,1,Orders.repair_all(state),state) == e.repair_price(1),"repairing everything costs the same as in the menu garage (%d)" % e.repair_price(1))
	var order: Dictionary = Orders.empty(); order.levels = ["engine","tyres"]; order.looks = {"wheels":"gold"}; order.color = "#8d4957"
	var want: int = e.component_price(1,"engine")+e.component_price(1,"tyres")+1800; check(Orders.price(e,1,order,state) == want,"upgrades and looks cost what the menu garage asks (%d)" % want)
	var had: int = e.coins; e.coins = want-1; check(Orders.run(e,1,order,state,"trip-0000001",1).is_empty() and e.coins == want-1 and e.component_level(1,"engine") == 0,"one coin short: nothing is done and nothing is paid"); e.coins = had
	var spent: int = int(e.stats.total_spent); var done: Dictionary = Orders.run(e,1,order,state,"trip-0000001",1)
	check(int(done.paid) == want and e.coins == had-want and int(e.stats.total_spent) == spent+want,"paid once")
	check(e.component_level(1,"engine") == 1 and e.component_level(1,"tyres") == 1 and e.extra(1,"wheels") == "gold" and e.truck_colors[1] == "#8d4957","the menu garage shows the same upgrades")
	check(done.damage == 50.0 and float(e.truck_damage[1]) == 50.0,"what was not ordered stays as it was")
	var again: MountainEconomy = MountainEconomy.new(); again.save_path = e.save_path; again.load_progress()
	check(again.coins == e.coins and again.component_level(1,"engine") == 1 and again.service_stamps[1] == {"trip":"trip-0000001","count":1},"the save holds coins, work and stamp together")
	check(Orders.missed(e,1,"trip-0000001",0).get("count",0) == 1 and Orders.missed(e,1,"trip-0000001",1).is_empty() and Orders.missed(e,1,"trip-0000002",0).is_empty(),"only the same trip with an older save gets the missed work back")
	e.truck_damage[1] = 0.0; e.truck_wear[1] = {}

## Washing, paint finish and what is seen of the work.
func _looks() -> void:
	var e: MountainEconomy = MountainEconomy.new(); var clean: Dictionary = {"damage":0.0,"wear":{},"dirt":0.02}; var muddy: Dictionary = {"damage":0.0,"wear":{},"dirt":0.7}
	check(not bool(Orders.repair_all(clean).wash) and bool(Orders.repair_all(muddy).wash) and Orders.wash_price(2,muddy) > Orders.wash_price(0,muddy),"only a dirty truck is washed, a big one costs more")
	e.own(3); e.coins = 1000; e.truck_dirt[1] = 0.7; var order: Dictionary = Orders.empty(); order.wash = true; var done: Dictionary = Orders.run(e,1,order,muddy,"trip-0000009",1)
	check(int(done.paid) == 25 and e.coins == 975 and float(e.truck_dirt[1]) == 0.0,"a wash is paid and the truck is clean")
	main.delivery_phase = "menu"; main._start_quick({"region":2,"truck":1,"traffic":0}); var place: Dictionary = main.world.map.places_of("service")[0]; main.traffic.reset(-5000.0,0)
	check(drive_in(place,1.0),"a dirty truck drives in"); main.truck.set_dirt(0.8); main.truck.wear_state({"tyres":60.0}); main._menu_request("service_all",{}); main._menu_request("service_toggle",{"list":"looks","key":"finish","id":"matte"}); main._menu_request("service_start",{})
	var s = main.service; var kinds: Dictionary = {}; var far: float = 0.0; var wet: bool = false; var half: float = 1.0
	while s.stage == "work":
		spin(1); var k: String = s.current_kind()
		if k.is_empty(): break
		kinds[k] = float(kinds.get(k,0.0))+DT; wet = wet or s._look.water.emitting
		if k == "wash" and float(s._now()[1]) > 0.6: half = minf(half,float(main.truck.dirt))
		if k == "wheel": for w: Node3D in main.truck._wheel_pivots.slice(0,2): far = maxf(far,w.position.length())
	check(kinds.has("wash") and kinds.has("wheel") and kinds.has("paint") and kinds.values().min() > 1.0 and s.work_total <= 15.0,"every kind of work is seen for more than a second: %s" % str(kinds))
	check(wet and half < 0.6 and float(main.truck.dirt) == 0.0,"water runs and the dirt goes while the player watches")
	check(far > 0.5 and main.truck._wheel_pivots.slice(0,2).all(func(w: Node3D) -> bool: return w.position.length() < 0.001),"the front wheel comes off (%.2f m) and is back on" % far)
	check(not s._look.water.emitting and not s._look.sparks.emitting,"nothing sprays after the work")
	check(main.truck.upgrades.look.finish == "matte","the truck wears matte paint")

func _trip() -> void:
	# A paid job: load, clock, coins, a save in the middle of the work, and a new start of the game.
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	main.economy.selected_truck = 1; main.economy.selected_contract = 0; main.created_job = {}
	main._start_contract({"index":0}); preload("res://tests/dock_help.gd").pick_up(main)
	check(main.delivery_phase == "drive","a paid job is running")
	var place: Dictionary = main.world.map.places_of("service")[0]; main.truck.damage = 60.0; main.truck.component_wear["brakes"] = 78.0
	var load_kg: float = main.truck.cargo_kg; var clock: float = 0.0
	check(drive_in(place,1.0),"the loaded truck drives in during the job"); clock = main.elapsed; spin(90); check(main.elapsed == clock,"the trip clock waits inside")
	button("all").pressed.emit(); check(button("start") != null and not button("start").disabled,"the page offers the work"); var coins: int = main.economy.coins; var price: int = int(main.service.data().price)
	var speed_was: float = main.truck.get_max_speed(); ServicePage.tab = "upgrade"; main._open_page("service"); button("level/engine").pressed.emit(); price = int(main.service.data().price)
	var old: Dictionary = main._snapshot(); button("start").pressed.emit()
	check(price > 0 and main.economy.coins == coins-price,"the price is taken once (%d)" % price); check(main.truck.cargo_kg == load_kg and main.cargo_manifest.remaining() > 0,"the load stays on the truck")
	main._menu_request("service_start",{}); main._menu_request("service_skip",{}); main._menu_request("service_skip",{}); check(main.economy.coins == coins-price,"pressing again costs nothing")
	check(main.truck.get_max_speed() > speed_was,"the engine upgrade makes this truck faster at once")
	# The game dies after paying: the trip on disk is the one from before.
	var bill: int = main.economy.coins; main.journeys.save_snapshot(old,main.journey_slot); var slot: int = main.journey_slot
	main._return_to_menu(); main.economy.load_progress(); main._load_journey(slot)
	check(main.economy.coins == bill and main.truck.damage == 0.0 and float(main.truck.component_wear.brakes) == 0.0 and main.service.count == 1,"closed right after paying: the repair is there, the coins are gone once")
	check(main.service.stage == "out","a trip saved inside starts inside, with open doors"); spin(30); check(main.service.stage == "out" and not main.service.holds(),"and does not close the door again by itself")
	check(drive_out(place,1.0),"and drives out")
	# Too broken to drive: the tow truck.
	main.truck.damage = 100.0; main.truck.speed_mps = 0.0; main._physics_process(DT); check(main.menu_page == "help_call" and button("tow") != null,"a broken truck can be towed")
	bill = main.economy.coins+0; price = main.service.tow_price(); main._menu_request("tow",{}); check(main.economy.coins == bill-price and main.truck.damage < 100.0 and main.truck.cargo_kg == load_kg,"the tow costs %d coins and keeps the load" % price)
	for i in 900:
		main.ui.throttle = 0.5 if float(main.truck.speed_mps) < 3.0 and main.service.stage != "choose" else 0.0; main._physics_process(DT)
		if main.service.stage == "choose": break
	check(main.service.stage == "choose","and it can still drive in by itself"); main._menu_request("service_leave",{}); spin(200); check(main.service.stage == "out","leaving without work is free")
	# Being led there
	main._menu_request("service_guide",{}); check(not main.service.goal.is_empty() and not main.service.directions().is_empty(),"the way to the nearest centre is shown"); main._menu_request("service_guide",{}); check(main.service.goal.is_empty(),"and can be switched off")

func _shown() -> void:
	# Each upgrade can be seen on every truck, and paint and looks too.
	var truck = main.truck; main._return_to_menu()
	for t in 8:
		var bare: Dictionary = {"color":"#ffffff"}; truck.setup(main.world,t,bare,0.0); var before: int = truck._visual.find_children("*","MeshInstance3D",true,false).size(); var fine: Array = []
		for c: String in TruckParts.SHOWN:
			for level: int in [1,3]:
				var up: Dictionary = bare.duplicate(); up[c] = float(level); truck.refit(up)
				var names: Array = truck._visual.find_children("*","MeshInstance3D",true,false).map(func(n: Node) -> String: return str(n.name))
				if names.size() == before and not names.any(func(n: String) -> bool: return n.begins_with("Tyre")): fine.append("%s %d" % [c,level])
		for part: String in ["wheels","roof","visor","flaps"]:
			for one: Array in Fleet.EXTRAS[part].list:
				if one[0] == "plain": continue
				truck.refit({"color":"#ffffff","look":{part:one[0]}}); if truck._visual.get_node_or_null("Parts") == null: fine.append(part)
		check(fine.is_empty(),"%s: every upgrade and look can be seen %s" % [Fleet.TRUCKS[t].name,str(fine) if not fine.is_empty() else ""])
	truck.setup(main.world,1,{},0.0); truck.distance_m = 50.0; truck.speed_mps = 7.0; truck.fuel = 55.0; truck.damage = 12.0; truck.refit({"engine":2.0}); check(truck.speed_mps == 7.0 and truck.fuel == 55.0 and truck.damage == 12.0 and truck.distance_m == 50.0,"new parts change nothing about place, speed, fuel or damage")
