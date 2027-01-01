extends SceneTree
## Realism look check (P01.2, P01.3): the same six pictures of every region, one 3 minute drive, and the numbers.
##   xvfb-run -a -s "-screen 0 1280x640x24" godot --path . --rendering-driver opengl3 --resolution 1280x640 \
##     --script res://tools/look_check.gd -- <folder> regions=0,1 preset=1 weather=0 time=0 truck=1 drive=1 shots=1 id=look places=cabin,chase steer=-0.4 shift=1
## traffic=3 puts the most vehicles on the road (default: none).
## Places: cabin, cabin_side, chase, roadside, bridge, stop. Same input, same pictures: no traffic, animals or clock.
## Writes <folder>/look_<preset>.jsonl, one line per region. Frame time on a computer without a graphics
## card says nothing about a phone; draw calls, triangles and picture memory do.
const M = preload("res://scenes/main.tscn")
const PLACES := ["cabin","cabin_side","chase","roadside","bridge","stop"]
const DT: float = 1.0/30.0
const DRIVE_S: float = 180.0
const START: float = 1200.0
var main: Node
var folder: String
var eye: Camera3D

func _initialize() -> void: call_deferred("_run")

func _num(id: Performance.Monitor) -> float: return Performance.get_monitor(id)
func _middle(a: Array, part: float) -> float:
	if a.is_empty(): return 0.0
	a.sort(); return a[mini(a.size()-1,int(a.size()*part))]

## Truck, land and cameras to one place, then nothing moves.
func _stand(road: int, s: float, mode: int, yaw: float = 0.0, pitch: float = 0.0) -> void:
	var t: Node = main.truck
	t.set_road(road); t.reset_at(s); t.speed_mps = 0.0; t.settle(main._road().pose(s))
	main.world.follow(road,s,true)
	main.camera_mode = mode; main.camera_yaw = yaw; main.camera_pitch = pitch
	main.weather.time_s = 0.0
	main._update_camera(1.0,true); main.camera.make_current()

func _place(name: String) -> void:
	# "at:ROAD:METRE" stands there, "over:ROAD:METRE" looks down on it from 30 m, "side:ROAD:METRE" from the roadside,
	# "run:ROAD:METRE" drives there at 58 km/h first, for dust and spray.
	if name.contains(":"):
		var part: PackedStringArray = name.split(":"); _stand(int(part[1]),float(part[2]),0)
		if part[0] in ["over","side"]:
			var road: Dictionary = main.world.pose(float(part[2]),int(part[1])); var high: bool = part[0]=="over"
			eye.global_position = road.position+road.right*(22.0 if high else float(road.width)*0.5+4.0)+Vector3.UP*(30.0 if high else 1.7)
			eye.look_at(road.position-road.right.cross(Vector3.UP)*(30.0 if not high else 6.0)+Vector3.UP,Vector3.UP); eye.make_current()
		return
	match name:
		"cabin": _stand(0,START,1)
		"cabin_side": _stand(0,START,1,-0.75,-0.12)
		"chase": _stand(0,START,0)
		"roadside":
			_stand(0,START,0)
			var p: Dictionary = main.world.pose(START+26.0)
			eye.global_position = p.position+p.right*(float(p.width)*0.5+2.5)+Vector3.UP*1.6
			eye.look_at(main.truck.global_position+Vector3.UP*1.2,Vector3.UP); eye.make_current()
		"dirty": _place("front"); main.truck._dirt_colour = main.truck.DIRT.sand; main.truck.set_dirt(0.8)
		"front":
			_stand(0,START,0); var t: Transform3D = main.truck.global_transform
			eye.global_position = t*Vector3(7.5,2.0,-10.5); eye.look_at(t*Vector3(0,1.7,2.0),Vector3.UP); eye.make_current()
		"behind":
			_stand(0,START,0); var t: Transform3D = main.truck.global_transform
			eye.global_position = t*Vector3(9.0,2.6,19.0); eye.look_at(t*Vector3(0,1.6,4.0),Vector3.UP); eye.make_current()
		"bridge":
			var s: float = START
			for x in range(200,int(main.world.total_length)-200,20):
				if str(main.world.pose(float(x)).surface)=="bridge": s = float(x)-22.0; break
			_stand(0,s,0)
		"stop":
			var spots: Array = main.world.map.places.filter(func(q: Dictionary) -> bool: return int(q.road)==0) if "map" in main.world and main.world.map!=null else []
			if spots.is_empty(): _stand(0,START+600.0,0); return
			var spot: Dictionary = spots[0]; _stand(0,maxf(30.0,float(spot.s)-14.0),0,0.5*float(spot.get("side",1.0)))

func _run_up() -> void:
	main.paused = false; main.delivery_phase = "drive"
	for n in 30:
		for k in 6: main.truck.speed_mps = 16.0; main.truck.heading_error = 0.0; main._physics_process(DT)
		main._update_camera(DT*6.0,n==0); await process_frame
	main.paused = false

func _drive() -> Dictionary:
	_stand(0,150.0,1); main.paused = false
	var calls: Array = []; var tris: Array = []; var steps: Array = []; var frames: Array = []; var vram: float = 0.0
	var t: Node = main.truck
	for n in int(DRIVE_S/DT):
		t.speed_mps = 16.0; t.heading_error = 0.0; t.lateral_m = -1.5
		var a: int = Time.get_ticks_usec(); main._physics_process(DT); steps.append((Time.get_ticks_usec()-a)/1000.0)
		if n%45==0:
			main._update_camera(1.0,true); a = Time.get_ticks_usec(); await process_frame; frames.append((Time.get_ticks_usec()-a)/1000.0)
			calls.append(_num(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)); tris.append(_num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); vram = maxf(vram,_num(Performance.RENDER_VIDEO_MEM_USED))
	return {"m":roundi(t.distance_m-150.0),"calls_mid":_middle(calls,0.5),"calls_max":calls[-1],"tris_mid":_middle(tris,0.5),"tris_max":tris[-1],"step_ms_mid":snappedf(_middle(steps,0.5),0.01),"step_ms_99":snappedf(_middle(steps,0.99),0.01),"step_ms_max":snappedf(steps[-1],0.1),"frame_ms_mid":snappedf(_middle(frames,0.5),0.1),"video_mb":snappedf(vram/1048576.0,0.1)}

func _run() -> void:
	var arg: Dictionary = {}; var plain: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="): arg[a.get_slice("=",0)] = a.get_slice("=",1)
		else: plain.append(a)
	folder = plain[0] if plain.size()>0 else "/tmp/look"; DirAccess.make_dir_recursive_absolute(folder)
	var preset: int = int(arg.get("preset","1")); Engine.max_fps = 0
	main = M.instantiate(); root.add_child(main); eye = Camera3D.new(); eye.fov = 60.0; eye.far = 1600.0; root.add_child(eye)
	for i in 4: await process_frame
	for i in 3: main.journeys.delete_slot(i)
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main._save_and_apply(main.settings.preset_values(preset)); main._save_and_apply({"auto_optimize":false,"reduced_motion":true})
	if arg.has("set"): # for example set=shadows:true,sky_quality:2
		for pair: String in arg.set.split(","): main._save_and_apply({pair.get_slice(":",0):str_to_var(pair.get_slice(":",1))})
	var out := FileAccess.open("%s/look_%d.jsonl"%[folder,preset],FileAccess.WRITE)
	for r: String in arg.get("regions","0,1,2,3,4,5,6,7,8,9").split(","):
		seed(7)
		var row: Dictionary = {"region":int(r),"preset":preset}
		var a: int = Time.get_ticks_usec()
		main._start_quick({"truck":int(arg.get("truck","1")),"region":int(r),"start":START,"traffic":int(arg.get("traffic","0")),"weather":int(arg.get("weather","0")),"time_of_day":int(arg.get("time","0"))})
		main.set_physics_process(false)
		main.calm.step(); await process_frame # the 3D world wakes up from the menu
		row.load_ms = roundi((Time.get_ticks_usec()-a)/1000.0)
		main.journey_id = arg.get("id","look"); main.weather._choose_sky(); main.weather._apply_visuals() # the same sky every time
		for i in (900 if int(arg.get("weather","0"))>0 else 90): main.weather.tick(DT)
		if arg.get("shots","1")=="1":
			main.ui.visible = false; main.set_process(false); row.places = {}
			for i in 24: await process_frame # the light of a new sky is worked out over some frames
			for name: String in (arg.places.split(",") if arg.has("places") else PLACES):
				if arg.has("left"): main.cockpit.wheel_side = -1.0; main.truck.wheel_side = -1.0
				_place(name)
				if arg.has("signal"): main.truck.signal_way = int(arg.signal); main.truck.hazard = int(arg.signal)==0; main.truck._show_signals()
				if arg.has("ui"): main.ui.visible = true; main._update_dashboard()
				if arg.has("yaw"): main.camera_yaw = float(arg.yaw); main._update_camera(0.1,true)
				if name.begins_with("run:"): await _run_up()
				var cab: bool = name.begins_with("cabin")
				main.cockpit._next_mirror_ms = 0
				for i in 8:
					if main.has_method("_follow_view"): main._follow_view(0.05)
					main.cockpit._next_mirror_ms = 0
					main.cockpit.glass = preset>0; main.cockpit.rain = float(main.weather.soaking)*(1.0-float(main.weather.snow_cover))
					main.cockpit.update_view(cab,main.truck,main.camera,false,preset,40.0,"2" if arg.has("shift") and i>2 else "1",80.0,float(arg.get("steer","0"))); await process_frame
				await RenderingServer.frame_post_draw
				row.places[name] = [int(_num(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(_num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]
				root.get_texture().get_image().save_png("%s/r%s_%s_p%d_t%s.png"%[folder,r,name,preset,arg.get("time","0")])
			main.set_process(true); main.ui.visible = true
		if arg.get("drive","1")=="1": row.drive = await _drive()
		row.video_mb = snappedf(_num(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,0.1); row.texture_mb = snappedf(_num(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,0.1); row.static_mb = snappedf(_num(Performance.MEMORY_STATIC)/1048576.0,0.1)
		out.store_line(JSON.stringify(row)); out.flush(); print("LOOK ",JSON.stringify(row))
		main._return_to_menu(); await process_frame
	quit()
