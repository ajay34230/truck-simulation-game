extends SceneTree
## Real frames of loading and unloading: xvfb-run ... --script tools/shoot_delivery.gd -- <folder>
const M = preload("res://scenes/main.tscn")
var main
var folder: String = "/tmp/shots"
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	main._update_dashboard()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _dock(seconds: float) -> void:
	for i in int(seconds*10.0): main._step_dock(0.1)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: folder = args[0]
	main = M.instantiate(); root.add_child(main); for i in 4: await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main.economy.owned = [true,true,true]; main.economy.selected_truck = 1; main.economy.selected_contract = 2
	main._start_contract({"index":2}); main.set_physics_process(false); main.truck.reset_at(4.0)
	main._action(); await _shot("plan")
	main._menu_request("start_loading",{}); main.camera_yaw = 0.55; _dock(4.6); await _shot("loading")
	_dock(20.0); await _shot("loaded")
	main._action(); for i in 60: main._step_cargo_work(0.1)
	main.cargo_manifest.good -= 6; main.cargo_manifest.partial += 6; main.truck.cargo_condition = main.cargo_manifest.quality()
	main.truck.reset_at(main.destination-3.0); main.world.update_stream(main.truck.distance_m); main._update_camera(1.0,true)
	main._action(); _dock(2.7); await _shot("receiver"); _dock(5.0); await _shot("unloading"); _dock(20.0); await _shot("receipt")
	quit()
