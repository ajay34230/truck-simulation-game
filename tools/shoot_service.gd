extends SceneTree
## Pictures of the service centres: godot ... --script res://tools/shoot_service.gd -- /tmp/out [region] [which] [truck] [views]
const Game = preload("res://scenes/main.tscn")
var main; var out: String
func _initialize() -> void: call_deferred("_run")
func snap(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out,name])
func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args(); out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/weather_manager.gd").always = 0
	main = Game.instantiate(); root.add_child(main); await process_frame
	var region: int = int(a[1]) if a.size()>1 else 2; var which: int = int(a[2]) if a.size()>2 else 0
	main.economy.own(11); main.economy.coins = 20000; main._start_quick({"region":region,"truck":int(a[3]) if a.size()>3 else 1,"traffic":0})
	var place: Dictionary = main.world.map.places_of("service")[which]; var road: Node = main.world.road(int(place.road)); var side: float = float(place.side); var truck = main.truck
	truck.set_road(int(place.road)); truck.reset_at(float(place.s)-22.0); truck.lateral_m = side*(road._half_at(float(place.s))+3.96); truck.settle(road.pose(truck.distance_m))
	truck.damage = 46.0; truck.wear_state({"tyres":81.0,"brakes":52.0,"engine":44.0,"suspension":21.0}); main.world.follow(int(place.road),float(truck.distance_m),true); main.traffic.reset(-5000.0,0)
	main.set_physics_process(false); main.message_timer = 0.0
	for i in 12: main._physics_process(1.0/30.0)
	main._update_camera(1.0,true); main._update_dashboard(); await snap("1_arrive")
	for i in 900:
		main.ui.throttle = 0.5 if float(truck.speed_mps) < 3.0 else 0.0; main._physics_process(1.0/30.0)
		if main.service.stage == "closing" and main.service._clock > 0.8: break
	await snap("2_closing")
	for i in 60: main._physics_process(1.0/30.0)
	await snap("3_choose"); main._menu_request("service_all",{}); ServicePage.tab = "style"
	for one: Array in [["wheels","spoke"],["roof","four"],["visor","chrome"],["horn","tune"]]: main._menu_request("service_toggle",{"list":"looks","key":one[0],"id":one[1]})
	main._menu_request("service_toggle",{"list":"color","key":"#8d4957"}); await snap("4_style"); ServicePage.tab = "upgrade"
	for c: String in ["engine","brakes","tyres","fuel","durability","suspension","cargo_capacity"]: main._menu_request("service_toggle",{"list":"levels","key":c})
	main._open_page("service"); await snap("5_upgrade"); main._menu_request("service_start",{})
	for i in 170: main._physics_process(1.0/30.0)
	await snap("6_work")
	while main.service.stage == "work": main._physics_process(1.0/30.0)
	for i in 66: main._physics_process(1.0/30.0)
	await snap("7_open")
	for i in 260: main.ui.throttle = 0.5 if float(truck.speed_mps) < 4.0 else 0.0; main._physics_process(1.0/30.0)
	main.message_timer = 0.0; main._update_dashboard(); main.camera_yaw = 2.4; main._update_camera(1.0,true); await snap("8_out")
	quit()
