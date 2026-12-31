extends SceneTree
const Help=preload("res://tests/dock_help.gd")
## Real frames of the v0.6 mechanics: xvfb-run ... --script tools/shoot_ride.gd -- <folder>
const M = preload("res://scenes/main.tscn")
var main
var folder: String = "/tmp/shots"
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: folder = args[0]
	main = M.instantiate(); root.add_child(main)
	for i in 4: await process_frame
	main._menu_request("start_contract",{"index":0}); Help.pick_up(main)
	main.set_physics_process(false)
	var t = main.truck
	t.setup(main.world,2,{},5000.0)
	# Climb in a low gear.
	var steep: float = 0.0; var best: float = 0.0; var s: float = 150.0
	while s < 3000.0:
		if float(main.world.pose(s).slope) > best: best = main.world.pose(s).slope; steep = s
		s += 25.0
	t.reset_at(steep); t.speed_mps = 6.0; main.set_physics_process(true); main.ui._mouse_holds["throttle"] = true; main.ui._refresh_holds()
	for i in 90: await physics_frame
	await _shot("climb")
	main.set_physics_process(false); main.ui.visible = false
	main.set_process(false)
	var cam := Camera3D.new(); cam.fov = 50.0; main.add_child(cam); cam.make_current()
	# A wheel in a pothole, close up.
	t.setup(main.world,0,{},300.0); t.reset_at(1016.0)
	while t.distance_m < 1028.9: t.speed_mps = 6.0; t.heading_error = 0.0; t.step(1.0/30.0,0,0,0,false)
	cam.global_position = t.global_transform * Vector3(4.4,1.1,-3.6); cam.look_at(t.global_transform * Vector3(0.2,0.7,-0.6)); await _shot("pothole")
	# Loaded Summit with its inner wheels off the road.
	t.setup(main.world,2,{},5000.0); t.reset_at(300.0)
	while rad_to_deg(absf(t.tip_angle)) < 9.0 and t._runtime < 200.0 and not t.rolled_over:
		t.speed_mps = 17.0; t.heading_error = 0.0; t.lateral_m = 0.0
		if t.distance_m > 500.0: t.distance_m = 300.0
		t.step(1.0/30.0,0,0,1.0,false)
	cam.global_position = t.global_transform * Vector3(3.0,1.5,-11.0); cam.look_at(t.global_transform * Vector3(0,1.3,-2.0)); await _shot("tipping")
	quit()
