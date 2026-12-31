extends SceneTree
## G09 and E18: long drives through every region with everything switched on. Nothing may grow
## without end, no number may go wrong, and the whole game must fit a phone with 4 GB.
const M=preload("res://scenes/main.tscn")
const DT:=1.0/30.0
var failures:=0
var main
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func _mb()->float: return float(Performance.get_monitor(Performance.MEMORY_STATIC))/1048576.0
func _nodes()->int: return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
func _objects()->int: return int(Performance.get_monitor(Performance.OBJECT_COUNT))
func _sound()->bool:
	var t=main.truck
	for v in [t.speed_mps,t.distance_m,t.lateral_m,t.heading_error,t.fuel,t.damage,t.heat.brakes,t.heat.engine,main.weather.sight_m,main.elapsed]: if not is_finite(float(v)): return false
	for i in main.traffic.active_count: if not main.traffic.actors[i].position.is_finite() or not is_finite(main.traffic.speeds[i]): return false
	return t.position.is_finite() and t.fuel>=0.0 and t.damage>=0.0 and t.damage<=100.0
func _run()->void:
	main=M.instantiate();root.add_child(main);for i in 4: await process_frame
	main.set_physics_process(false);main.economy.owned=[true,true,true]
	for i in 3: main.journeys.delete_slot(i)
	main._save_and_apply({"traffic_density":3,"steering_assist":true,"tutorial_hints":false})
	Engine.max_fps=0
	var peak:=0.0;var slow:=0.0;var wrong:=0;var chunks:=0;var nodes_first:=0;var objects_first:=0;var driven:=0.0;var stuck:=[];var steps:=0;var worst:="";var spent:=0
	var memory_first:=0.0
	# Two rounds: the second one shows what the first left behind.
	for round in 2:
		for region in 10:
			if main.delivery_phase!="menu": main._return_to_menu()
			for i in 3: main.journeys.delete_slot(i)
			main._start_quick({"truck":region%3,"region":region,"start":300.0+round*900.0,"traffic":3,"cargo_kg":400.0,"weather":region%12});main.set_physics_process(false);main.truck.steering_assist=true
			main.ui.throttle=1.0;Engine.max_fps=0
			var from:float=main.truck.distance_m;var far:=from
			for n in 600: # 20 s of driving; frames in between let the world build in pieces
				main.truck.fuel=60.0
				var at:=Time.get_ticks_usec();main._physics_process(DT);var took:=float(Time.get_ticks_usec()-at)/1000.0
				spent+=int(took*1000.0);steps+=1;
				if n>5 and took>slow: slow=took;worst="region %d, step %d, %d m"%[region,n,int(main.truck.distance_m)]
				if not _sound(): wrong+=1
				far=maxf(far,main.truck.distance_m)
				if n%2==0: await process_frame
			chunks=maxi(chunks,main.world.active_chunk_count());peak=maxf(peak,_mb())
			driven+=far-from;if far-from<60.0: stuck.append(region)
		main._return_to_menu();for i in 20: await process_frame
		if round==0: nodes_first=_nodes();objects_first=_objects();memory_first=_mb()
	print("   memory %.0f MB at most, %.0f then %.0f MB in the menu; nodes %d then %d; objects %d then %d; step %.2f ms mean, %.1f ms at most; %.1f km; slowest at %s"%[peak,memory_first,_mb(),nodes_first,_nodes(),objects_first,_objects(),float(spent)/steps/1000.0,slow,driven/1000.0,worst])
	check(wrong==0,"no broken number in %d steps"%steps)
	check(stuck.is_empty(),"the truck gets on in every region %s"%str(stuck))
	check(chunks<=16,"only the road near the truck is held (%d pieces)"%chunks)
	check(absi(_nodes()-nodes_first)<60 and _objects()-objects_first<400,"a second round leaves nothing behind")
	check(_mb()-memory_first<12.0,"memory stays level (%.1f MB more)"%(_mb()-memory_first))
	check(slow<40.0,"no single step stops the game (%.0f ms at most on this computer)"%slow)
	check(peak<400.0,"the game's own data stays small (%.0f MB)"%peak)
	# Hammering the menus and the trip during a drive.
	main._start_quick({"truck":0,"region":2,"traffic":3,"cargo_kg":200.0});main.set_physics_process(false)
	var before:=_nodes()
	for n in 60:
		main._toggle_pause();for page in ["graphics","truck_status","world_map","pause"]: main._open_page(page)
		main._menu_request("resume",{});main._horn();main._recover();main._switch_camera();main._toggle_headlights();main._physics_process(DT)
		if n%10==0: main._set_graphics("preset",n/10%4);main._menu_request("resume",{});await process_frame
	for i in 20: await process_frame
	check(main.delivery_phase=="quick" and _sound() and _nodes()-before<80,"sixty rounds of pause, menu, horn and recover (%d nodes more)"%(_nodes()-before))
	main._return_to_menu();for i in 3: main.journeys.delete_slot(i)
	main.queue_free();await process_frame
	print("stress failures=%d"%failures);quit(1 if failures else 0)
