extends SceneTree
## Real frames of the strips, edges and limits: xvfb-run ... --script tools/shoot_off_road.gd -- <folder>
const M = preload("res://scenes/main.tscn")
const DT: float = 1.0/30.0
var main
var folder: String = "/tmp/shots"
var cam: Camera3D
func _initialize() -> void: call_deferred("_run")
func _shot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [folder,name]); print("SHOT ",name)
func _look(t, from: Vector3, to: Vector3) -> void:
	cam.global_position = t.global_transform*from; cam.look_at(t.global_transform*to)
func _put(t, region: int, s: float, lat: float, heading: float, v: float) -> void:
	if int(main.world.region_id)!=region: main.world.configure_region(region)
	t.reset_at(s); t.lateral_m = lat; t.heading_error = heading; t.settle(main.world.pose(s)); t.speed_mps = v; main.world.update_stream(s)
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()>0: folder = args[0]
	main = M.instantiate(); root.add_child(main)
	for i in 4: await process_frame
	main._menu_request("start_contract",{"index":0}); main.truck.reset_at(0.0); main._action()
	main.set_physics_process(false); main.set_process(false); main.ui.visible = false
	cam = Camera3D.new(); cam.fov = 58.0; main.add_child(cam); cam.make_current()
	var t = main.truck
	for n in main.traffic.actors: n.visible = false
	for region in 10:
		main.world.configure_region(region)
		var list: Array = main.world.roadside.strips.filter(func(x): return not x.yard)
		var strip = list[1 if bool(main.world.roadside.style.water) and list.size()>1 and list[1].water else 0]
		for x in list:
			if x.water: strip = x; break
		var s: float = float(strip.first)*5.0+16.0
		t.setup(main.world,region%3,{},1500.0 if region%3>0 else 300.0)
		_put(t,region,s,strip.side*(float(main.world.pose(s).width)*0.5+1.6),strip.side*0.06,6.0)
		for i in 8: t.step(DT,0.4,0,0,false)
		_look(t,Vector3(-strip.side*6.5,4.6,11.0),Vector3(strip.side*1.0,0.6,-8.0)); await _shot("region_%d"%region)
	# Hitting the edge.
	main.world.configure_region(0); t.setup(main.world,2,{},4000.0); _put(t,0,300.0,1.0,deg_to_rad(28.0),12.0)
	for i in 40:
		t.step(DT,0,0,0,false)
		if t.hits>0: break
	_look(t,Vector3(-7.0,3.4,-9.5),Vector3(0.8,0.8,-2.5)); await _shot("edge_hit")
	# Knocking down a tree.
	for region in [3,9,4]:
		main.world.configure_region(region)
		for x in main.world.roadside.strips:
			for thing in x.things:
				if str(thing.kind)=="tree" and float(thing.size)<1.25 and not main.has_meta("fell"):
					var ts: float = float(thing.station)*5.0; var tl: float = thing.side*(main.world.roadside._half[thing.station]+thing.d)
					t.setup(main.world,2,{},5000.0); _put(t,region,ts-9.0,tl-thing.side*0.4,0.0,15.0)
					for i in 60:
						t.step(DT,0,0,0,false)
						if main.world.roadside.broken.size()>0: break
					if main.world.roadside.broken.size()==0: continue
					main.set_meta("fell",true)
					for i in 14: main.world._process(DT)
					_look(t,Vector3(-thing.side*7.0,3.0,-9.0),Vector3(0,0.9,-4.0)); await _shot("tree_down")
	# Fork: the split between main road and bypass.
	main.world.configure_region(2); var b: Dictionary = main.world.bridges()[0]
	t.setup(main.world,1,{},1000.0); _put(t,2,float(b.branch_start)+30.0,float(b.detour_side)*3.0,0.0,5.0)
	_look(t,Vector3(0,9.0,14.0),Vector3(0,0,-22.0)); await _shot("fork")
	_put(t,0,2.0,0.0,0.0,0.0); _look(t,Vector3(-7.0,4.0,-9.0),Vector3(0,0.5,3.0)); await _shot("start_yard")
	quit()
