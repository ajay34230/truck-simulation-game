extends SceneTree
## Real frames on the region maps: xvfb-run ... --script tools/shoot_map.gd -- <folder> <region> <road:metres[:way]> ...
## Without spots: one picture in the middle of each new road, one junction and one stop.
const M = preload("res://scenes/main.tscn")
var main; var folder: String = "/tmp/shots"; var cam: Camera3D
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png"%[folder,name]); print("SHOT ",name)
func go(road: int, s: float, way: float, from: Vector3, to: Vector3) -> void:
	var t = main.truck
	t.set_road(road); t.branch_id = 0; t.reset_at(s); t.lateral_m = -1.6*way; t.heading_error = 0.0 if way>0.0 else PI; t._place(t._pose(s))
	main.world.follow(road,s,true)
	cam.global_position = t.global_transform*from; cam.look_at(t.global_transform*to)
func _run() -> void:
	var args := OS.get_cmdline_user_args(); folder = args[0]; var region: int = int(args[1])
	main = M.instantiate(); root.add_child(main)
	for i in 4: await process_frame
	main._menu_request("start_quick",{"region":region,"truck":0,"cargo_kg":0.0,"traffic":0,"weather":0,"time_of_day":0}); await process_frame
	if main.delivery_phase=="menu": main._set_region(region)
	main.set_physics_process(false); main.set_process(false); main.ui.visible = false; main.front.hide_menu()
	cam = Camera3D.new(); cam.fov = 62.0; cam.far = 1000.0; main.add_child(cam); cam.make_current()
	for n in main.traffic.actors: n.visible = false
	var map: RoadMap = main.world.network()
	if args.size()>2:
		for a: String in args.slice(2):
			var q: PackedStringArray = a.split(":"); var way: float = float(q[2]) if q.size()>2 else 1.0
			go(int(q[0]),float(q[1]),way,Vector3(-1.5,4.6,12.0),Vector3(0.5,1.2,-14.0)); await _shot("r%d_%s_%s"%[region,q[0],q[1]])
	else:
		for r in range(1,map.roads.size()):
			go(r,float(map.roads[r].length)*0.42,1.0,Vector3(-1.5,4.6,12.0),Vector3(0.5,1.2,-14.0)); await _shot("r%d_road%d"%[region,r])
		var j: Array = map.roads[1].start
		go(int(j[0]),float(j[1])-48.0,1.0,Vector3(-1.0,9.0,16.0),Vector3(float(j[2])*5.0,0.0,-30.0)); await _shot("r%d_junction"%region)
		var p: Dictionary = map.places[1]
		go(int(p.road),float(p.s),1.0,Vector3(-float(p.side)*11.0,6.5,17.0),Vector3(float(p.side)*9.0,1.0,-4.0)); await _shot("r%d_stop"%region)
	quit()
