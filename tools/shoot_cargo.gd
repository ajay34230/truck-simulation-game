extends SceneTree
const Help=preload("res://tests/dock_help.gd")
## Real frames of the load: xvfb-run ... --script tools/shoot_cargo.gd -- <folder>
const M = preload("res://scenes/main.tscn")
var main
var folder: String = "/tmp/shots"
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _view(camera: Camera3D, from: Vector3) -> void:
	var t: Transform3D = main.truck.global_transform
	camera.global_position = t*from; camera.look_at(t*Vector3(0,1.5,1.0))
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: folder = args[0]
	main = M.instantiate(); root.add_child(main); for i in 4: await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main.economy.owned = [true,true,true]; main.economy.selected_truck = 1; main.economy.selected_contract = 2
	main._start_contract({"index":2}); Help.pick_up(main); main.set_physics_process(false)
	var c = main.cargo_manifest; var t = main.truck
	t.reset_at(420.0)
	# Loose straps after rough driving: a hard right turn, straight from the rules.
	c.tension = 0.55
	for i in 200:
		if absf(c.shift) >= 0.48: break
		c.step(1.0/30.0,0.0,9.6,0.0,0.0,420.0,0,false,true)
	print("shift ",c.shift); main._show_cargo(); t._update_contact_loads(t._pose(420.0))
	for i in 60: t.step(1.0/30.0,0,0,0,true)
	main.message_timer = 0.0; main._update_dashboard()
	var cam := Camera3D.new(); cam.fov = 48.0; main.add_child(cam); cam.make_current()
	_view(cam,Vector3(2.4,3.6,10.5)); await _shot("1-loose-and-shifted")
	main.front.visible = true; main._toggle_pause(); main._open_page("delivery_details"); await _shot("2-trip-page")
	main._menu_request("cargo_work",{"kind":"tighten"}); await process_frame
	for i in 170: main._step_cargo_work(1.0/30.0)
	main.weather.set_weather(2); for i in 600: main.weather.tick(1.0/30.0)
	main._action(); for i in 125: main._step_cargo_work(1.0/30.0)
	main._update_dashboard(); cam.make_current(); _view(cam,Vector3(4.6,3.4,8.8)); await _shot("3-covered-in-rain")
	# A trip with some damage, rain and loss, delivered.
	c.good -= 9; c.partial += 7; c.rain_damaged = 5; c.ruined += 2; c.lose_items(3,500.0,0); t.set_cargo(c.loaded_mass())
	t.cargo_condition = c.quality(); t.damage = 6.0; t.fuel = 71.0; main.elapsed = 1500.0
	t.reset_at(main.destination); Help.hand_over(main); await _shot("4-receipt")
	main._return_to_menu(); main._open_page("quick_drive"); await _shot("5-free-drive")
	main._start_quick({"truck":1,"region":0,"start":0,"cargo_kg":1250,"cargo_type":"Drinking water"}); main.set_physics_process(false)
	t.reset_at(420.0); cam.make_current(); _view(cam,Vector3(5.2,3.2,8.2)); await _shot("6-water-tank")
	quit()
