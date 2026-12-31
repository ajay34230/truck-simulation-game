extends SceneTree
const Help=preload("res://tests/dock_help.gd")
## Real rendered frames of the running game, not mock-ups.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 --rendering-driver opengl3 --script tools/shoot_menu.gd -- <folder> [name ...]
const M = preload("res://scenes/main.tscn")
var main
var folder: String = "/tmp/shots"
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name])
	print("SHOT ",name)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: folder = args[0]
	var wanted := args.slice(1)
	var take := func(name: String) -> bool: return wanted.is_empty() or wanted.has(name)
	DirAccess.make_dir_recursive_absolute(folder)
	main = M.instantiate(); root.add_child(main)
	for i in 4: await process_frame
	main.economy.coins = 2350
	if OS.get_environment("SHOT_WORN") == "1":
		main.economy.record_component_wear(0,{"tyres":81.0,"brakes":52.0,"engine":18.0,"suspension":31.0,"transmission":12.0})
		main.economy.component_upgrades[0] = {"engine":2,"brakes":1,"tyres":3}
	main._settings_request("apply",{"values":{"text_size":int(OS.get_environment("SHOT_TEXT")) if OS.has_environment("SHOT_TEXT") else 1,"high_contrast":OS.get_environment("SHOT_CONTRAST") == "1","language":1 if OS.get_environment("SHOT_HINDI") == "1" else 0,"steering_mode":int(OS.get_environment("SHOT_STEER")) if OS.has_environment("SHOT_STEER") else 1}})
	main._open_page("home")
	if take.call("home"): await _shot("home")
	for item in [["jobs","contracts"],["quick","quick_missions"],["free_drive","quick_drive"],["map","map"],["garage","garage"],["career","career"],["awards","achievements"],["driver","profile"],["help","help"],["credits","credits"]]:
		if take.call(item[0]):
			main._menu_request("navigate",{"page":item[1]}); await _shot(item[0])
	for tab in ["body","repair","paint"]:
		if take.call("garage_"+tab):
			main.front._garage_tab = tab
			if tab=="body": main.economy.owned[1]=true; main.economy.selected_truck=1
			main._menu_request("navigate",{"page":"garage"}); await _shot("garage_"+tab)
	main._open_page("home")
	main._open_settings()
	for tab in ["controls","graphics","audio","gameplay","hud","storage"]:
		if take.call("settings_"+tab):
			main.settings_ui._select_category(tab); await _shot("settings_"+tab)
	main.settings_ui.go_back()
	if take.call("graphics") or take.call("driving") or take.call("cabin") or take.call("pause") or take.call("trip") or take.call("done"):
		main._menu_request("start_contract",{"index":0})
		Help.pick_up(main)
		main.set_physics_process(true)
		main.ui._mouse_holds["throttle"] = true; main.ui._refresh_holds()
		for i in 260: await physics_frame
		if take.call("driving"): await _shot("driving")
		if take.call("cabin"):
			main.camera_mode = 1; await _shot("cabin")
		main._toggle_pause()
		if take.call("pause"): await _shot("pause")
		if take.call("graphics"):
			main._menu_request("navigate",{"page":"graphics"}); await _shot("graphics")
			main._menu_request("set_graphics",{"key":"preset","value":3}); await _shot("graphics_high")
			main._menu_request("set_graphics",{"key":"preset","value":0}); await _shot("graphics_lite")
		if take.call("trip"):
			main._menu_request("navigate",{"page":"delivery_details"}); await _shot("trip")
		main._resume(); main.set_physics_process(false)
		if take.call("done"):
			main.truck.reset_at(main.destination); Help.hand_over(main); await _shot("done")
	main.queue_free(); quit()
