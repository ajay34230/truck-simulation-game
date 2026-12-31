extends SceneTree
## Pictures of one mission from start to finish in the real game:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x640 --script tools/shoot_mission.gd -- /tmp/shots fuel_round 0 3 [seed]
const M = preload("res://scripts/missions.gd")
const Trucks = preload("res://scripts/fleet.gd")
var folder: String
var main: Node
func _init() -> void: _run()
func snap(label: String) -> void:
	for k in 5: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png"%[folder,label])
func park() -> void:
	var spot: Dictionary = main._target_spot()
	main.truck.set_road(int(spot.road)); main.truck.reset_at(float(spot.s)-2.0)
	main.truck.lateral_m = float(spot.side)*(float(main._road().pose(float(spot.s)).width)*0.5+2.3); main.truck.settle(main._road().pose(float(spot.s)-2.0))
	main.world.follow(int(spot.road),float(spot.s),true); main._update_camera(1.0,true)
func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args(); folder = a[0]; DirAccess.make_dir_recursive_absolute(folder)
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	for slot in 3: main.journeys.delete_slot(slot)
	main.economy.reset_career(); var t: int = int(a[3]); main.economy.owned[t] = true; main.economy.selected_truck = t
	main._save_and_apply({"preset":2,"auto_optimize":false})
	var rng := RandomNumberGenerator.new(); rng.seed = int(a[4]) if a.size()>4 else 5; var job: Dictionary = {}
	for i in 5000:
		job = M.make(int(a[2]),{"level":9,"trucks":main.economy.garage().filter(func(g: Dictionary) -> bool: return int(g.truck)==t),"recent":[]},rng,false,true)
		if not job.is_empty() and job.type==a[1]: break
	main._start_contract({"job":job}); main.weather.set_time(0); print(job.type," ",job.cargo," ",job.cargo_kg," kg ",job.distance," m, pay ",job.reward," stops ",job.stops.size())
	await create_timer(1.0).timeout; await snap("%s_1_start"%a[1])
	park(); await snap("%s_2_yard"%a[1])
	if main.delivery_phase=="pickup": main._action(); await snap("%s_2b_plan"%a[1]); main._start_loading()
	else: main._action()
	main.camera_yaw = 2.2*signf(float(job.start.side)); main._update_camera(1.0,true)
	for k in 60:
		await process_frame
		if main.dock.share()>0.4: break
	await snap("%s_3_loading"%a[1]); main.dock.skip(); await create_timer(0.3).timeout; main.camera_yaw = 0.0
	main.truck.set_road(int(job.start.road)); main.truck.reset_at(main.truck.distance_m); main._update_camera(1.0,true); await create_timer(0.4).timeout; await snap("%s_4_way"%a[1])
	park(); await snap("%s_5_stop"%a[1]); main._action(); main.camera_yaw = -2.4*signf(float(main._target_spot().side)); main._update_camera(1.0,true)
	for k in 400:
		await process_frame
		if main.dock.kind in ["unload","load"] and main.dock.share()>0.45: break
	await snap("%s_6_supply"%a[1]); quit()
