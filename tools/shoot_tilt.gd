extends SceneTree
## The driving screen with the small gauge on top, tilt driving and its settings.
##   xvfb-run ... --script res://tools/shoot_tilt.gd -- <folder>
var main
var folder: String = "/tmp/shots"
var pull := Vector3(0,-7.5,-6.3)
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _drive(seconds: float) -> void:
	for i in int(seconds*30.0):
		main._physics_process(1.0/30.0)
		if i%6==0: await process_frame
	main._update_camera(1.0,true); main._update_dashboard()
func _run() -> void:
	if OS.get_cmdline_user_args().size() > 0: folder = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); for i in 4: await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main.tilt_source = func() -> Array: return [pull,Vector3.ZERO]
	main.settings_ui.tilt_source = main.tilt_source
	main._save_and_apply(main.settings.preset_values(2)); main._save_and_apply({"auto_optimize":false,"tutorial_hints":false,"steering_mode":2,"language":0,"steering_assist":true})
	main._start_quick({"truck":1,"region":1,"start":800.0,"traffic":3,"cargo_kg":500}); main.set_physics_process(false)
	await _drive(1.0); pull = Vector3(0,-4.9,-8.5); await _drive(9.0); pull = Vector3(2.4,-5.2,-7.9); await _drive(0.7); await _shot("tilt-gas-and-right")
	pull = Vector3(0,-9.6,-1.6); await _drive(0.8); await _shot("tilt-brake")
	main.camera_mode = 1; pull = Vector3(0,-7.5,-6.3); await _drive(0.6); await _shot("cabin")
	main.camera_mode = 0; main._toggle_pause(); main._menu_request("settings",{}); main.settings_ui._select_category("controls"); pull = Vector3(-2.2,-5.2,-7.9)
	main.settings_ui._rebuild_now()
	for i in 60: await process_frame
	pull = Vector3(-2.2,-3.6,-8.6); for i in 40: await process_frame
	await _shot("settings")
	main._resume(); main._menu_request("abandon",{}); main._save_and_apply({"steering_mode":1,"steering_assist":false}); quit()
