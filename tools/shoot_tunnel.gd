extends SceneTree
## Pictures of the drive through a tunnel between two regions, from the camera behind the truck.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##     --script res://tools/shoot_tunnel.gd -- /tmp/pictures from=3 to=2 at=-130,-25,60,450,790,860,1000
## at = metres driven past the first mouth; more than 900 is outside in the next region. cam=0..3, hour=0..3.
const Tunnel = preload("res://scripts/tunnel_shape.gd")
var main: Node
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var arg: Dictionary = {"from":"3","to":"2","at":"-130,-25,60,450,790,860,1000","cam":"0","hour":"0","weather":"0","truck":"2"}; var folder: String = "/tmp/pictures"
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="): arg[a.get_slice("=",0)] = a.get_slice("=",1)
		else: folder = a
	DirAccess.make_dir_recursive_absolute(folder)
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_physics_process(false); for i in 3: main.journeys.delete_slot(i)
	main._save_and_apply({"auto_optimize":false}); for i in main.economy.owned.size(): main.economy.owned[i] = true
	RenderingServer.render_loop_enabled = false
	main._start_quick({"region":int(arg.from),"truck":int(arg.truck),"traffic":2,"weather":int(arg.weather),"time_of_day":int(arg.hour)})
	main.camera_mode = int(arg.cam)
	var t: Node = main.truck; var road: int = int(main.world.map.gate_to(int(arg.to)).road)
	t.set_road(road); t.reset_at(main.world.map.portal(road)-300.0); main.traffic.reset(t.distance_m,road)
	main.world.follow(road,t.distance_m,true); main.tunnels.reset()
	var gone: float = -300.0
	for want: String in str(arg.at).split(","):
		while gone<float(want):
			var dir: float = 1.0 if cos(t.heading_error)>0.0 else -1.0; var bend: float = wrapf(t.heading_error-(0.0 if dir>0.0 else PI),-PI,PI)
			main.ui.steering = clampf((-dir*2.0-t.lateral_m)*dir*0.12-bend*2.2,-1.0,1.0); main.ui.throttle = 0.9 if t.speed_mps<15.0 else 0.0
			var was: float = t.distance_m; var region: int = main.world.region_id
			main._physics_process(1.0/30.0); main._update_camera(1.0/30.0,false)
			if main.tunnels._task>=0: OS.delay_msec(25)
			if region==main.world.region_id: gone += absf(t.distance_m-was)
			if fmod(gone,4.0)<0.6: await process_frame
		for i in 3: await process_frame
		RenderingServer.force_draw(); RenderingServer.force_draw()
		var file: String = "%s/tunnel_%s_%s_%s.png"%[folder,arg.from,arg.to,want]
		root.get_viewport().get_texture().get_image().save_png(file)
		print("%s region %d, %.0f m in, land %s, video memory %.1f MB"%[file.get_file(),main.world.region_id,main.tunnels.depth(),main.tunnels.outside,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1.0e6])
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	quit()
