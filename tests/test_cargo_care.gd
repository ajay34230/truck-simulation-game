extends SceneTree
const Help=preload("res://tests/dock_help.gd")
## C01 to C10: load data, tie-downs, sliding, weight shift, liquid, rain, cover, saves and pay.
const Cargo = preload("res://scripts/cargo_manifest.gd")
const Game = preload("res://scenes/main.tscn")
const Economy = preload("res://scripts/economy.gd")
const Weather = preload("res://scripts/weather_manager.gd")
const DT := 1.0/30.0
var failures: int = 0
var main

func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func fresh(name: String = "Food supplies", kg: float = 500.0, held: String = "straps") -> RefCounted:
	var c = Cargo.new(); c.setup(name,kg); c.secure_with(held); return c
func run(c, seconds: float, ax: float, ay: float, rain: float = 0.0, metres: float = 0.0, bump: float = 0.0) -> void:
	for i in roundi(seconds/DT): c.step(DT,ax,ay,bump,0.0,100.0,0,false,true,1.0,metres*DT/seconds,0.025,rain)
func counts(c) -> bool: return c.good+c.partial+c.ruined+c.lost == c.original and mini(mini(c.good,c.partial),mini(c.ruined,c.lost)) >= 0

func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	_data(); _tie_downs(); _sliding(); _liquid(); _rain(); _saves(); _pay()
	main = Game.instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	_truck(); _trip(); _regressions()
	main.free()
	print("RESULT failures=%d" % failures); quit(1 if failures else 0)

func _data() -> void:
	var bad: Array = []
	for name: String in Cargo.PROFILES:
		var p: Array = Cargo.PROFILES[name]
		if p.size() != 6 or p[0] <= 0.0 or p[1] < 0.0 or p[1] > 1.0 or p[2] < 0.2 or p[2] > 0.7 or not Cargo.SECURING.has(p[3]) or p[4] < 0.0 or p[4] > 1.0 or absf(p[5]) > 0.2: bad.append(name)
	for job: Dictionary in Economy.CONTRACTS: if not Cargo.PROFILES.has(job.cargo): bad.append(job.cargo)
	check(bad.is_empty(),"C01 every load has weight, fragility, friction, tie-down, rain harm and height: "+str(bad))
	var c = fresh("Industrial machinery",4800.0,"chains")
	var ok: bool = c.original == 20 and is_equal_approx(c.loaded_mass(),4800.0)
	c.lose_items(3,50.0,0); ok = ok and is_equal_approx(c.loaded_mass(),4080.0) and counts(c)
	c.recover(50.0,0); ok = ok and is_equal_approx(c.loaded_mass(),4800.0) and counts(c)
	check(ok,"C02 weight and count hold through loading, loss and recovery")

func _tie_downs() -> void:
	var order: Array = ["unsecured","rope","net","straps","chains","container"].map(func(h): return fresh("Food supplies",500.0,h).holding_g())
	var rising: bool = true
	for i in 5: rising = rising and order[i+1] > order[i]
	check(rising,"C03 holding strength rises rope to container (g): "+str(order.map(func(v): return snappedf(v,0.01))))
	var left: Dictionary = {}
	for held: String in ["rope","net","straps","chains","container"]:
		var c = fresh("Food supplies",500.0,held); run(c,240.0,0,0,0,3000.0); left[held] = snappedf(c.tension,0.01)
	check(left.rope < left.net and left.net < left.straps and left.straps < left.chains and left.container == 1.0,"tension left after 3 km of good road: "+str(left))
	var far = fresh(); run(far,600.0,0,0,0,60000.0)
	check(far.tension >= 0.5 and far.tension < 0.51,"straps settle at half tension, never at zero: %.2f" % far.tension)
	var rough = fresh(); var smooth = fresh()
	for i in 3000: rough.step(DT,0,0,0,0,0,0,false,true,1.0,0.5,0.10); smooth.step(DT,0,0,0,0,0,0,false,true,1.0,0.5,0.025)
	check(rough.tension < smooth.tension-0.05,"rough road loosens faster: %.2f vs %.2f" % [rough.tension,smooth.tension])
	var parked = fresh(); run(parked,600.0,0,0)
	check(parked.tension == 1.0,"a parked load stays tight")
	check(far.needs_tightening(),"loose straps ask for tightening")
	var loose_g: float = far.holding_g(); far.tighten()
	check(far.tension == 1.0 and far.holding_g() > loose_g+0.15 and not far.needs_tightening(),"tightening gives the grip back: %.2f to %.2f g" % [loose_g,far.holding_g()])
	run(far,240.0,0,0,0,3000.0)
	check(far.tension > left.straps+0.05,"a settled load stays tight longer: %.2f vs %.2f" % [far.tension,left.straps])

func _sliding() -> void:
	var right = fresh("Food supplies",500.0,"unsecured"); run(right,0.4,0.0,6.0)
	var turn_left = fresh("Food supplies",500.0,"unsecured"); run(turn_left,0.4,0.0,-6.0)
	check(right.shift < -0.02 and is_equal_approx(right.shift,-turn_left.shift),"C04 goods slide to the outside of the turn, evenly both ways: %.2f / %.2f m" % [right.shift,turn_left.shift])
	var brake = fresh("Food supplies",500.0,"unsecured"); run(brake,0.4,-7.0,0.0)
	check(brake.shift_long > 0.05 and brake.shift == 0.0,"braking slides goods toward the cab: %.2f m" % brake.shift_long)
	var tight = fresh(); run(tight,3.0,-7.0,0.0); run(tight,3.0,0.0,5.5)
	check(tight.offset() == Vector2.ZERO,"tight straps hold hard braking and a hard turn")
	var loose = fresh(); loose.tension = 0.5; run(loose,0.5,0.0,6.6)
	check(loose.shift < -0.01,"the same goods on loose straps slide in a hard turn: %.2f m" % loose.shift)
	var gentle = fresh("Food supplies",500.0,"unsecured"); run(gentle,30.0,-2.0,2.0)
	check(gentle.offset() == Vector2.ZERO,"gentle driving moves nothing, even untied")
	var one = fresh("Food supplies",500.0,"rope"); var two = fresh("Food supplies",500.0,"rope")
	run(one,1.0,-3.0,7.5); run(two,1.0,-3.0,7.5)
	check(one.snapshot() == two.snapshot(),"same driving gives the same result, no luck involved")
	var slam = fresh("Glass products",500.0,"unsecured"); run(slam,1.5,-8.0,0.0)
	check(slam.shift_long <= Cargo.END_GAP+0.001 and slam.partial > 0,"goods stop at the headboard and break there: %d damaged" % slam.partial)
	var wild = fresh("Food supplies",500.0,"unsecured"); run(wild,40.0,0.0,9.0)
	check(wild.lost > 0 and wild.packets.size() <= 16 and counts(wild),"C06 hard cornering throws goods off, at most 16 piles kept, count holds (%d of %d lost)" % [wild.lost,wild.original])
	var heavy = fresh("Industrial machinery",4800.0,"chains"); heavy.shift = -0.3; heavy.tension = 0.7; heavy.tighten()
	var light = fresh(); light.shift = -0.3; light.tighten()
	check(is_equal_approx(heavy.shift,-0.3) and heavy.tension == 1.0 and light.shift == 0.0,"a driver restacks boxes, but not a 240 kg machine")

func _liquid() -> void:
	var peak: Dictionary = {}
	for part: float in [0.05,0.25,0.5,0.75,1.0]:
		var c = Cargo.new(); c.setup("Drinking water",2500.0*part); c.tank_kg = 2500.0
		var most: float = 0.0
		for i in 150:
			c.step(DT,0.0,3.0,0,0,0,0,false,true); most = maxf(most,absf(c.shift)*part)
		peak[part] = snappedf(most,0.001)
	check(peak[0.5] > peak[0.05]*3.0 and peak[0.75] > peak[0.25] and peak[1.0] == 0.0,"C07 part-full tank pulls hardest, a full one is still (weight x movement): "+str(peak))
	var tank = Cargo.new(); tank.setup("Drinking water",1250.0); tank.tank_kg = 2500.0
	run(tank,1.0,0.0,3.0); var out: float = tank.shift
	run(tank,40.0,0.0,0.0)
	check(out < -0.05 and absf(tank.shift) < 0.005 and tank.lost == 0,"liquid swings out and settles again, nothing spills")
	for i in 3000: tank.step(DT,8.0*sin(i*0.127),8.0*sin(i*0.127),0,0,0,0,false,true)
	check(absf(tank.shift) <= Cargo.TANK_REACH.x+0.001 and absf(tank.shift_long) <= Cargo.TANK_REACH.y+0.001,"even steering in rhythm keeps it inside the tank")
	tank.apply_damage(3.0); var kept: int = tank.lost; tank.apply_damage(15.0)
	check(kept == 0 and tank.lost > 0 and tank.packets.is_empty() and counts(tank),"a hard hit leaks water that cannot be picked up again")

func _rain() -> void:
	var state: Dictionary = {}
	for item: Array in [["dry",0.0,false],["covered",1.0,true],["light rain",0.45,false],["open",1.0,false]]:
		var c = fresh("Medical supplies",500.0); c.covered = item[2]; run(c,300.0,0,0,item[1]); state[item[0]] = roundi(c.value_factor()*100.0)
		if not counts(c) or c.rain_damaged > c.original: check(false,"rain keeps the count")
	check(state.dry == 100 and state.covered == 100 and state["light rain"] < 95 and state.open < state["light rain"],"C08 value of medicine after 5 minutes (%): "+str(state))
	var glass = fresh("Glass products",500.0); run(glass,600.0,0,0,1.0)
	check(glass.value_factor() == 1.0,"rain does not hurt glass")
	var flap = fresh("Medical supplies",500.0); flap.covered = true; var full: float = flap.cover_effect(); flap.tension = 0.5
	check(flap.cover_effect() < full-0.05,"a loose cover lets rain in: %.2f vs %.2f" % [flap.cover_effect(),full])
	var wet = fresh(); var c2 = fresh(); c2.covered = true
	check(wet.holding_g(1.0) < wet.holding_g(0.0)-0.05 and c2.holding_g(1.0) > wet.holding_g(1.0),"a wet deck holds less, a cover helps")
	check(Weather.SOAK.size() == Weather.NAMES.size(),"every weather says how wet it makes goods")

func _saves() -> void:
	var c = fresh("Medical supplies",500.0,"rope"); c.covered = true; c.tension = 0.61; c.soak = 0.4; c.shift_long = 0.12; c.shift = -0.2; c.tightened = 2
	c.good -= 5; c.partial += 5; c.rain_damaged = 5; c.lose_items(3,100.0,0)
	var data: Dictionary = str_to_var(var_to_str(c.snapshot()))
	var back = Cargo.new(); back.restore(Cargo.validate(data,"Medical supplies",500.0,10000.0))
	check(back.snapshot() == c.snapshot(),"C09 save and load keep every load value")
	var old: Dictionary = c.snapshot()
	for key in ["shift_long","slide_long","tension","tightened","covered","soak","rain_accumulator","rain_damaged"]: old.erase(key)
	var loaded: Dictionary = Cargo.validate(old,"Medical supplies",500.0,10000.0)
	check(not loaded.is_empty() and loaded.tension == 1.0 and loaded.soak == 0.0 and not loaded.covered and loaded.lost == 3,"a v0.6 save still loads")
	var refused: int = 0
	for item: Array in [["tension",1.4],["tension","x"],["soak",-1.0],["covered",1],["rain_damaged",999],["shift_long",3.0],["tightened",1.5]]:
		var bad: Dictionary = c.snapshot(); bad[item[0]] = item[1]
		if Cargo.validate(bad,"Medical supplies",500.0,10000.0).is_empty(): refused += 1
	check(refused == 7,"broken values are refused")

func _pay() -> void:
	var e = Economy.new(); var wrong: Array = []; var tried: int = 0
	for job in Economy.CONTRACTS.size():
		for mix: Array in [[1.0,0.0,0.0],[0.7,0.2,0.0],[0.4,0.3,0.2],[0.0,1.0,0.0],[0.0,0.0,1.0],[0.0,0.0,0.0]]:
			for hurt: float in [0.0,33.0]:
				var c = Cargo.new(); c.setup(str(Economy.CONTRACTS[job].cargo),float(Economy.CONTRACTS[job].cargo_kg))
				c.good = floori(c.original*mix[0]); c.partial = floori(c.original*mix[1]); c.ruined = floori(c.original*mix[2]); c.lost = c.original-c.good-c.partial-c.ruined
				var b: Dictionary = e.reward_breakdown(job,c.quality(),hurt,50.0,99999.0,1.17,c.receipt()); tried += 1
				var sum: int = b.transport_fee+b.good_paid+b.partial_paid-b.vehicle_deduction+b.bonus+b.multiplier_adjustment-b.container_fee
				if absi(sum-b.total) > 1 or b.good_paid < 0 or b.partial_paid < 0: wrong.append([job,mix,hurt,sum,b.total])
				if c.good+c.partial == 0 and b.total != 0: wrong.append(["paid for nothing",job])
	check(wrong.is_empty(),"C10 the bill adds up in %d cases and an empty truck earns nothing: %s" % [tried,str(wrong.slice(0,4))])

func _drive_until_tip(shift: float) -> float:
	# Slowly faster circles: sideways g at which the truck starts to tip.
	var t = main.truck
	t.setup(main.world,2,{},5000.0); t.reset_at(300.0); t.steering_assist = false; t.set_cargo_shift(shift)
	return (t.Loads.rollover_limit(t.get_track_width(),t.center_of_gravity.y)+9.81*5000.0/t.get_gross_mass_kg()*shift/t.center_of_gravity.y)/9.81

func _truck() -> void:
	var t = main.truck
	t.setup(main.world,1,{},2500.0); t.reset_at(300.0)
	var mid: Vector4 = t.contact_loads; var total: float = t.Loads.total(mid); var front: float = t.front_axle_load
	t.set_cargo_shift(-0.4,0.0); t._update_contact_loads(t._pose(300.0)); var left: Vector4 = t.contact_loads
	check(left.x+left.z > mid.x+mid.z+1500.0 and absf(t.Loads.total(left)-total) < 1.0 and minf(minf(left.x,left.y),minf(left.z,left.w)) >= 0.0,"C05 a load 40 cm to the left presses the left wheels: +%d N, total unchanged" % roundi(left.x+left.z-mid.x-mid.z))
	t.set_cargo_shift(0.0,0.35); t._update_contact_loads(t._pose(300.0))
	check(t.front_axle_load > front+300.0,"a load slid forward presses the front axle: +%d N" % roundi(t.front_axle_load-front))
	check(_drive_until_tip(-0.4) < _drive_until_tip(0.0)-0.05,"the truck tips earlier toward a shifted load: %.2f vs %.2f g" % [_drive_until_tip(-0.4),_drive_until_tip(0.0)])
	var angle: Array = []
	for shift: float in [0.0,-0.6]:
		t.setup(main.world,2,{},5000.0); t.reset_at(300.0); t.steering_assist = false
		var most: float = 0.0
		for i in 60:
			t.speed_mps = 13.5; t.heading_error = 0.0; t.lateral_m = 0.0
			if t.distance_m > 420.0: t.distance_m = 300.0
			t.set_cargo_shift(shift); t.step(DT,0,0,0.8,false); most = maxf(most,absf(rad_to_deg(t.tip_angle)))
			if t.rolled_over: most = 90.0; break
		angle.append(snappedf(most,0.1))
	check(angle[1] > angle[0]+1.0,"same turn, same speed: centred load lifts %.1f degrees, load slid outward %.1f" % angle)
	t.setup(main.world,0,{},500.0); t.reset_at(300.0); var plain: float = t.center_of_gravity.y
	t.set_cargo_look({"held":"straps"},0.12); t._update_contact_loads(t._pose(300.0))
	check(t.center_of_gravity.y > plain+0.02,"tall furniture raises the centre of gravity")

func _drive_phase(job: int = 0) -> void:
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	main.economy.own(3); main.economy.selected_contract = job
	main._start_contract({"index":job}); Help.pick_up(main)

func _ticks(count: int) -> void:
	for i in count: main._physics_process(DT)

func _trip() -> void:
	main.economy.reset_career(); main._apply_settings(main.settings.default_values())
	_drive_phase()
	var c = main.cargo_manifest
	main._update_dashboard(); check(not main.ui._hud["action"].visible,"no load button while the load is fine")
	c.tension = 0.55; main._update_dashboard()
	check(main.ui._hud["action"].visible and main.ui._hud["action"].text == "TIGHTEN LOAD","TIGHTEN LOAD appears when straps are loose and the truck stands")
	main.truck.speed_mps = 6.0; main._update_dashboard()
	check(not main.ui._hud["action"].visible,"the button is gone while driving"); main.truck.speed_mps = 0.0
	main._action(); _ticks(45)
	check(c.tension < 0.6 and not main.cargo_work.is_empty(),"tightening takes time"); main.truck.speed_mps = 4.0; _ticks(1)
	check(main.cargo_work.is_empty() and c.tension < 0.6,"driving off stops the work"); main.truck.speed_mps = 0.0; main.truck.reset_at(0.0)
	main._action(); _ticks(160)
	check(c.tension > 0.99,"standing still finishes it")
	# Rain, cover, save, load.
	main.weather.set_weather(2); main._update_dashboard()
	check(main.ui._hud["action"].text == "COVER LOAD" and main.ui._hud["action"].visible,"COVER LOAD appears when it rains")
	main._action(); _ticks(150)
	check(c.covered and is_instance_valid(main.truck._cargo_visual.get_node_or_null("Cover")),"the cover is on, in the rules and on the truck")
	c.shift = -0.25; c.tension = 0.8; c.lose_items(2,20.0,0); main.truck.set_cargo(c.loaded_mass()); main._show_cargo()
	var before: Dictionary = c.snapshot(); var slot: int = main.journey_slot
	check(main._save_journey(slot,false),"trip with a covered, shifted, part-lost load saves")
	main._return_to_menu(); check(main.cargo_manifest.original == 0 and main.truck.cargo_shift == Vector2.ZERO,"leaving a trip clears the load")
	main._load_journey(slot)
	check(JSON.parse_string(JSON.stringify(main.cargo_manifest.snapshot())) == JSON.parse_string(JSON.stringify(before)) and is_equal_approx(main.truck.cargo_shift.x,-0.25) and is_equal_approx(main.truck.cargo_kg,main.cargo_manifest.loaded_mass()),"loading brings back exactly the same load")
	c = main.cargo_manifest; main.truck.reset_at(20.0); main._action()
	var again: int = c.recover(20.0,0)
	main._save_journey(slot,false); main._load_journey(slot)
	check(again == 0 and main.cargo_manifest.lost == 0 and main.cargo_manifest.remaining() == main.cargo_manifest.original and main.cargo_manifest.recover(20.0,0) == 0,"fallen goods are picked up once, also after a reload")
	main.truck.reset_at(main.destination); main.truck.speed_mps = 0.0; var coins: int = main.economy.coins
	Help.hand_over(main); var paid: int = main.economy.coins-coins; main._action()
	check(paid > 0 and paid == main.last_reward and main.economy.coins == coins+paid,"delivery pays once")
	# Pause page actions.
	_drive_phase(); main.cargo_manifest.tension = 0.6; main._toggle_pause(); main._menu_request("cargo_work",{"kind":"tighten"})
	check(not main.paused and main.cargo_work.get("kind","") == "tighten","Pause, Trip starts the work and returns to the truck")
	main.cargo_work.clear(); main.truck.speed_mps = 5.0; main._toggle_pause(); main._menu_request("cargo_work",{"kind":"cover"})
	check(main.paused and main.cargo_work.is_empty(),"no load work on a moving truck"); main._resume()
	# Faults found in review.
	_drive_phase(); c = main.cargo_manifest; var t = main.truck; t.reset_at(200.0); t._overturn(1.0); main.message_timer = 0.0; _ticks(300)
	var piled: int = 0
	for packet in c.packets: piled += int(packet.qty)
	check(c.lost > 0 and c.remaining() > 0 and piled == c.lost and counts(c),"a rollover throws out part of the load and all of it can be picked up (%d of %d)" % [c.lost,c.original])
	var said: String = main.message; var lost_then: int = c.lost; main._action()
	check(said.contains("Recover") and c.lost == lost_then,"a rolled truck says Recover and loads nothing")
	main._recover(); t.reset_at(200.0); main._action()
	check(c.lost < lost_then,"after recovery the goods can be picked up")
	_drive_phase(3); c = main.cargo_manifest; c.shift = 0.5; main.message_timer = 0.0; _ticks(30)
	check(c.warning.is_empty(),"a machine that lies still gives no sliding warning")
	_drive_phase(); c = main.cargo_manifest; main._start_cargo_work("cover"); main._toggle_pause(); main._menu_request("secure_cargo",{"method":"container"}); main._resume(); _ticks(150)
	check(c.securement == "container" and not c.covered and main.cargo_work.is_empty(),"changing the tie-down ends other work")
	var hired: Dictionary = main.economy.reward_breakdown(0,100,0,100,9999,1.0,c.receipt()); c.secure_with("straps")
	check(hired.container_fee == 32 and hired.total == main.economy.reward_breakdown(0,100,0,100,9999,1.0,c.receipt()).total-32,"a hired container costs 8% of the job")
	# Free drive with water.
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	main._start_quick({"truck":0,"region":0,"start":0,"cargo_kg":300,"cargo_type":"Drinking water"})
	check(main.cargo_manifest.is_tank() and is_instance_valid(main.truck._cargo_visual.get_node_or_null("Tank")) and main._save_journey(main.journey_slot,false),"free drive carries a water tank")
	var water: String = main.cargo_manifest.cargo_type; main._load_journey(main.journey_slot)
	check(main.cargo_manifest.cargo_type == water and main.cargo_manifest.tank_kg > 300.0,"the water tank survives a save")
	main._start_quick({"truck":0,"cargo_kg":100,"cargo_type":"../bad"})
	check(main.quick_config.cargo_type != "../bad","unknown load names are refused")

func _regressions() -> void:
	# A careful trip keeps the load; reckless driving with rope does not.
	var result: Array = []
	for careful: bool in [true,false]:
		_drive_phase(); main.weather.set_weather(0); var c = main.cargo_manifest
		if not careful: c.secure_with("rope")
		var t = main.truck; t.steering_assist = true
		for i in 10800:
			if t.distance_m > 2300.0 or t.rolled_over: break
			var fast: float = 9.0 if careful else 20.0
			if careful:
				var ahead: Dictionary = t.road_profile.get("hazard",{})
				if not ahead.is_empty() and absf(float(ahead.center)-t.distance_m) < 30.0: fast = 3.5
			t.fuel = 100.0; t.damage = 0.0
			t.step(DT,1.0 if t.speed_mps < fast else 0.0,1.0 if t.speed_mps > fast+1.0 or (not careful and i%240 > 200) else 0.0,0.0,false)
			c.step(DT,t.load_push.y,t.load_push.x,t.bump_g,0.0,t.distance_m,0,false,true,1.0,absf(t.speed_mps)*DT,float(t.road_profile.get("roughness",0.025)),0.0)
			t.set_cargo_shift(c.shift,c.shift_long)
		result.append([snappedf(c.tension,0.01),snappedf(c.offset().length(),0.01),c.lost,roundi(t.distance_m)])
	check(result[0][1] == 0.0 and result[0][2] == 0 and result[0][3] >= 2300,"careful trip: nothing moves [tension, moved m, lost, metres] "+str(result[0]))
	check(result[1][1] > 0.02 or result[1][2] > 0,"reckless trip on rope: the load moves "+str(result[1]))
