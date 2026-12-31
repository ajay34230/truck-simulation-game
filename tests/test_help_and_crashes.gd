extends SceneTree
## Faults from the owner's phone, 31 December 2026: help after a breakdown did nothing on the way to the loading place, one long
## scrape counted as many crashes, and a hit scooter stayed standing. The buttons are pressed by touch, as a finger does.
const DT: float = 1.0/30.0
const M = preload("res://scripts/missions.gd")
var main: Node
var checks: int = 0
var bad: int = 0

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes: bad += 1; print("BAD ",what)

func frames(n: int) -> void: for i in n: await process_frame

func tap(at: Vector2) -> void:
	for down: bool in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.position = root.get_final_transform()*at; e.pressed = down
		Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)

func find(text: String) -> Button:
	for b: Button in main.front.find_children("*","Button",true,false): if b.is_visible_in_tree() and b.text.begins_with(text): return b
	return null

func begin() -> void:
	for i in 3: main.journeys.delete_slot(i)
	main.economy.reset_career(); main.economy.coins = 50
	var rng := RandomNumberGenerator.new(); rng.seed = 11; var job: Dictionary = {}
	for t in 3000:
		job = M.make(1,{"level":1,"trucks":main.economy.garage().filter(func(g: Dictionary) -> bool: return int(g.truck)==0),"recent":[]},rng,false,true,[],[],false)
		if not job.is_empty(): break
	main._menu_request("start_contract",{"job":job}); await frames(3)

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await frames(5); main.set_physics_process(false)
	for phase: String in ["pickup","drive"]:
		for kind: String in ["repair","fuel"]:
			for option: String in ["Call help","Tow to service","Watch an ad","Give up trip"]:
				await begin()
				if phase=="drive": main.delivery_phase = "drive"
				for i in 5: main._physics_process(DT)
				main.truck.speed_mps = 0.0
				if kind=="repair": main.truck.damage = 100.0
				else: main.truck.fuel = 0.0
				for i in 5: main._physics_process(DT); await process_frame
				var what: String = "%s, %s, %s" % [phase,kind,option]; var b: Button = find(option)
				ok(main.menu_page=="help_call" and b!=null,"is offered: "+what)
				if b!=null:
					await tap(b.get_global_rect().get_center())
					if option=="Watch an ad":
						var until: int = Time.get_ticks_msec()+9000
						while main.paused and Time.get_ticks_msec()<until: await process_frame
					if option=="Give up trip": ok(main.delivery_phase=="menu" and float(main.economy.truck_damage[0])<100.0,"goes home with a truck that can start again: "+what)
					else:
						ok(not main.paused and main.delivery_phase==phase and main.truck.damage<=90.0 and main.truck.fuel>=30.0-0.01,"mended: "+what)
						ok(float(main.economy.truck_damage[0])<100.0,"the garage knows it too: "+what)
						var from: float = main.truck.distance_m; var most: float = 0.0
						for i in 90: main.truck.step(DT,1.0,0.0,0.0,false); most = maxf(most,absf(main.truck.distance_m-from))
						ok(most>3.0,"drives on, %.1f m: %s" % [most,what])
				if main.delivery_phase!="menu": main._return_to_menu()
				await frames(2)
	# Warnings long before it stops.
	await begin(); main._service_timer = 0.0; main.message = ""; main.truck.damage = 52.0; main._ask_for_service(2.0); ok("52%" in main.message,"warns at half: "+main.message)
	main.truck.damage = 91.0; main._ask_for_service(2.0); ok("91%" in main.message,"warns before it stops: "+main.message)
	# One long scrape along a railing is one crash, not one every 0.4 s.
	var t: Node = main.truck; t.damage = 0.0; t.reset_at(300.0); t.barriers.clear(); var hits: int = t.hits; var p: Dictionary = t._pose(300.0); var driven: float = 0.0
	for i in 600:
		p = t._pose(t.distance_m); var f := Vector2(p.forward.x,p.forward.z); var r := Vector2(-f.y,f.x); var c := Vector2(p.position.x,p.position.z)
		t.barriers = [[c-f*20.0+r*0.8,c+f*20.0+r*0.8,"edge"]]
		t.lateral_m = minf(t.lateral_m,0.0); t.speed_mps = 10.0; t.heading_error = 0.03; var a: float = t.distance_m; t.step(DT,0.5,0,0.1,false); driven += absf(t.distance_m-a)
	t.barriers = []
	ok(driven>120.0 and t.damage<6.0 and t.damage>0.3,"%.0f m along a railing cost %.1f %%, %d hits" % [driven,t.damage,t.hits-hits])
	# A scooter falls and slides, a car is shoved; neither leaves the road, and the truck pays once.
	var tr: Node = main.traffic
	for kind: String in ["scooter","car_sedan"]:
		t.reset_at(400.0); t.damage = 0.0; tr.active_count = 1; tr._put(0,int(t.road_id),415.0); tr._dress(0,kind); tr.lanes[0] = 0.4; tr.speeds[0] = 0.0; tr.cruise[0] = 0.0; tr.directions[0] = 1; t.lateral_m = 0.0
		var from: float = tr.positions[0]; var out: float = -INF; var roll: float = 0.0; var fell: bool = false; var hidden: bool = false
		for i in 210:
			t.speed_mps = 12.0 if i<30 else maxf(0.0,t.speed_mps-0.35); t.step(DT,0,0,0,false); tr.step(DT,t,2)
			if not tr.struck[0].is_empty():
				fell = true; roll = maxf(roll,absf(float(tr.struck[0].roll)))
				var free: Vector2 = tr._free(tr._road(tr.roads[0]),tr.positions[0]); out = maxf(out,maxf(free.x-tr.lanes[0],tr.lanes[0]-free.y))
			hidden = hidden or not tr.actors[0].visible
		ok(fell and tr.positions[0]-from>6.0,"%s is thrown %.1f m" % [kind,tr.positions[0]-from]); ok(out<0.01,kind+" stays inside the railings"); ok(not hidden,kind+" stays in sight")
		ok(roll>1.3 if kind=="scooter" else roll<0.1,"%s rolls %.1f" % [kind,roll]); ok(t.damage>0.5 and t.damage<(10.0 if kind=="scooter" else 40.0),"%s costs the truck %.1f %%" % [kind,t.damage])
		t.reset_at(300.0); t.speed_mps = 0.0
		for i in 900: tr.step(DT,t,2); if tr.struck[0].is_empty(): break
		ok(tr.struck[0].is_empty(),kind+" goes on after a while")
	print("help and crashes: %d checks, %d failures" % [checks,bad]); quit(1 if bad>0 else 0)
