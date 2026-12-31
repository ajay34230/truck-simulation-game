extends SceneTree
## Pictures of traffic, signals, roadside help: xvfb-run ... --script tools/shoot_traffic.gd -- <folder>
const M = preload("res://scenes/main.tscn")
var main
var folder: String = "/tmp/shots"
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	if not main.paused: main._update_dashboard()
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _fresh(region: int, traffic: int) -> void:
	if is_instance_valid(main): main.queue_free(); await process_frame
	main = M.instantiate(); root.add_child(main); for i in 4: await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main._save_and_apply(main.settings.preset_values(2)); main._save_and_apply({"auto_optimize":false,"tutorial_hints":false})
	main._start_quick({"truck":0,"region":region,"traffic":traffic,"cargo_kg":500}); main.set_physics_process(false)
	for i in 4: await process_frame
func _drive(s: float, kmh: float, seconds: float) -> void:
	main.truck.reset_at(s); main.traffic.reset(s)
	for i in int(seconds*30.0):
		main.truck.distance_m += kmh/3.6/30.0; main.truck.speed_mps = kmh/3.6; main.truck.lateral_m = main.traffic._lane_at(main.truck.distance_m,1)
		main.truck._place(main.truck._pose(main.truck.distance_m)); main.traffic.step(1.0/30.0,main.truck,2)
	for i in 30: main.truck.speed_mps = kmh/3.6; main.truck.step(1.0/30.0,0.4,0.0,0.0,false) # the gearbox picks its gear
	main.traffic.events.clear(); main.world.follow(0,main.truck.distance_m,true); main._update_camera(1.0,true)
	for i in 6: await process_frame
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: folder = args[0]
	await _fresh(2,3)
	var m: Dictionary = main.world.mouths[1]
	while TrafficRules.light(main.traffic.clock,float(m.s),false) != "red" or TrafficRules.light(main.traffic.clock+9.0,float(m.s),false) != "red": main.traffic.clock += 0.1
	main.traffic.clock -= 8.0
	await _drive(float(m.s)-115.0,40.0,8.2); await _shot("city")
	await _drive(1500.0,30.0,9.0); await _shot("street")
	main.camera_mode = 1; await _drive(1500.0,30.0,14.0)
	for i in 10: main.cockpit.update_view(true,main.truck,main.camera,false,2,30.0,"3",80.0,0.0); main._update_camera(0.1,true); await process_frame
	await _shot("cabin"); main.camera_mode = 0; main.cockpit.set_active(false); main.set_process(false)
	# One of each kind in a row, seen from the side.
	var t = main.traffic; t.reset(2000.0); t.active_count = 12
	# Two lanes of parked vehicles, the same kinds in other colours.
	var row := ["auto","car_hatchback","mini_truck_orange","city_bus","mini_truck_yellow","box_truck_small"]
	main.truck.reset_at(1960.0); main.truck._place(main.truck._pose(1960.0))
	for lane in 2:
		var at := 1996.0
		for k in 6:
			var i: int = lane*6+k; t._hide(i,0.0); t._dress(i,row[k],lane*2+1); t.roads[i] = 0; t.directions[i] = 1 if lane == 0 else -1
			t.positions[i] = at+t.lengths[i]*0.5; at += t.lengths[i]+1.6; t.lanes[i] = -2.3 if lane == 0 else 2.0; t.waiting[i] = 0.0; t._blend[i] = 1.0
			t._place(i,main.world,420.0,main.truck,0.0)
	main.world.follow(0,2000.0,true); main.set_process(false); main.ui.visible = false
	var p: Dictionary = main.world.pose(2008.0); main.camera.global_position = p.position+p.right*15.0+Vector3.UP*8.0-p.forward*9.0; main.camera.look_at(p.position+p.forward*4.0+Vector3.UP*0.5); await _shot("fleet")
	await _fresh(5,3); await _drive(1500.0,35.0,14.0); await _shot("village")
	main.truck.fuel = 0.0; main.truck.speed_mps = 0.0; main.delivery_phase = "drive"; main._ask_for_help(); await _shot("help")
	quit()
