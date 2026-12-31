extends SceneTree
## Pictures of heat, weather and automatic graphics: xvfb-run ... --script tools/shoot_progress.gd -- <folder>
const M = preload("res://scenes/main.tscn")
var main
var folder: String = "/tmp/shots"
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	if not main.paused: main._update_dashboard()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _place(s: float, v: float) -> void:
	main.truck.reset_at(s); main.truck.speed_mps = v; main.world.update_stream(s); main.traffic.reset(s)
	for i in 30: main.truck.speed_mps = v; main.truck.step(1.0/30.0,0.4,0.0,0.0,false)
	for i in 3: main.traffic.step(0.03,main.truck,main.quality)
	main._update_camera(1.0,true)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: folder = args[0]
	main = M.instantiate(); root.add_child(main); for i in 4: await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main.economy.owned = [true,true,true]
	main._save_and_apply(main.settings.preset_values(3)); main._save_and_apply({"auto_optimize":true,"traffic_density":3,"tutorial_hints":false})
	main._start_quick({"truck":1,"region":0,"traffic":3,"cargo_kg":9000}); main.set_physics_process(false)
	for i in 6: await process_frame
	_place(900.0,15.0)
	main.smooth.pause(100000.0)
	await _shot("full")
	main.smooth.level = 6; main._apply_smooth(); main._view_m = 185.0
	for i in 40: await process_frame
	await _shot("automatic")
	main._toggle_pause(); main._open_page("graphics"); await _shot("pause_graphics")
	main._menu_request("resume",{}); main.smooth.reset(); main._apply_smooth(); main.smooth.pause(100000.0)
	main.truck.heat.brakes = 372.0; main.truck.heat.engine = 96.0
	main.truck.step(0.033,0.0,0.6,0.0,false); await _shot("hot_brakes")
	main._toggle_pause(); main._open_page("truck_status"); await _shot("truck_page"); main._menu_request("resume",{})
	for item: Array in [[4,5,"snow"],[1,6,"dust"],[3,2,"rain"]]:
		main.queue_free(); await process_frame
		main = M.instantiate(); root.add_child(main); for i in 4: await process_frame
		for i in 3: main.journeys.delete_slot(i)
		main._start_quick({"truck":0,"region":item[0],"traffic":2,"cargo_kg":600,"weather":item[1]}); main.set_physics_process(false)
		for i in 4: await process_frame
		_place(1200.0,12.0)
		for i in 300: main.weather.tick(0.1)
		main.weather.apply_rules(main.run_rules); main.weather._apply_visuals(); main.truck.step(0.033,0.2,0.0,0.0,false)
		for i in 60: main.smooth.pause(1000.0); await process_frame
		await _shot(item[2])
	quit()
