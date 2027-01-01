extends "res://tools/look_check.gd"
## Every own picture, board and sign as a driver sees it, one of each kind a region, for checking by eye.
##   xvfb-run -a -s "-screen 0 800x480x24" godot --path . --rendering-driver opengl3 --resolution 800x480 --script res://tools/shoot_pictures.gd -- <folder> regions=0,1 each=1 time=0
##   ... -- <folder> vehicles=1      every truck with its painting and every painted vehicle of the traffic, from three sides
##   ... preset=0                    the lowest graphics level (default: 2, Medium)
##   ... only=wall_,hoarding_        pictures whose names start like that
## The eye stands over the road in front of the picture. File names: r<region>_<picture>_<road>_<metre>.

func _save(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg"%[folder,name],0.9)

func _run() -> void:
	var arg: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="): arg[a.get_slice("=",0)] = a.get_slice("=",1)
		else: folder = a
	DirAccess.make_dir_recursive_absolute(folder); Engine.max_fps = 0
	if arg.has("vehicles"): await _vehicles(); quit(); return
	main = M.instantiate(); root.add_child(main); eye = Camera3D.new(); eye.far = 1600.0; root.add_child(eye)
	for i in 4: await process_frame
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main._save_and_apply(main.settings.preset_values(int(arg.get("preset","2")))); main._save_and_apply({"auto_optimize":false,"reduced_motion":true})
	var each: int = int(arg.get("each","1")); var only: PackedStringArray = str(arg.get("only","")).split(",",false)
	for r: String in arg.get("regions","0,1,2,3,4,5,6,7,8,9").split(","):
		for i in 3: main.journeys.delete_slot(i)
		seed(7); main._start_quick({"truck":1,"region":int(r),"start":START,"traffic":0,"weather":0,"time_of_day":int(arg.get("time","0"))})
		main.set_physics_process(false); main.calm.step(); await process_frame
		main.ui.visible = false; main.set_process(false); main.truck.visible = false
		for i in 24: await process_frame
		var had: Dictionary = {}
		for road in main.world.map.roads.size():
			var s: float = 130.0; var end: float = float(main.world.map.roads[road].length)
			while s<end:
				main.world.follow(road,s,true)
				var w: Node = main.world.road(road); var found: Array = [] # [name, middle, way it looks, width]
				for item: Node in main.world.find_children("*_picture_*","MultiMeshInstance3D",true,false):
					if item.is_queued_for_deletion(): continue
					for x: Transform3D in item.get_meta("places"): found.append([str(item.name).get_slice("_picture_",1),x.origin,x.basis.z.normalized(),x.basis.x.length()])
				for it: Node in get_nodes_in_group("small_signs"): if it.is_inside_tree() and not it.is_queued_for_deletion(): found.append(["sign "+str(it.get_meta("sign")),it.global_position,it.global_basis.z,1.0])
				for it: Node in get_nodes_in_group("road_signs"): if it.is_inside_tree() and not it.is_queued_for_deletion(): found.append(["board "+it.kind,it.global_position,it.global_basis.z,it.size.x])
				for f: Array in found:
					if int(had.get(f[0],0))>=each or not only.is_empty() and not Array(only).any(func(q: String) -> bool: return str(f[0]).begins_with(q)): continue
					var at: Vector3 = f[1]; var near: float = 1.0e9; var best: float = s; var q: float = maxf(0.0,s-260.0)
					while q<minf(end,s+260.0):
						var d: float = (at+Vector3(f[2])*clampf(float(f[3])*2.6,9.0,20.0)).distance_to(w.pose(q).position)
						if d<near: near = d; best = q
						q += 4.0
					if near>30.0: continue # belongs to another road
					had[f[0]] = int(had.get(f[0],0))+1
					eye.global_position = Vector3(w.pose(best).position)+Vector3.UP*2.1; var far: float = eye.global_position.distance_to(at)
					eye.look_at(at-Vector3.UP*0.3,Vector3.UP); eye.fov = clampf(rad_to_deg(2.0*atan(float(f[3])*0.85/far)),9.0,60.0); eye.make_current()
					await _save("r%s_%s_%d_%d%s"%[r,str(f[0]).replace(" ","-"),road,int(best),"_night" if arg.get("time","0")=="3" else ""])
				s += 450.0
			await process_frame
		print("REGION ",r," ",had.size()," kinds"); main._return_to_menu(); await process_frame
	quit()

func _vehicles() -> void:
	const T = preload("res://scripts/truck.gd"); const Trucks = preload("res://scripts/fleet.gd")
	var world: Node = load("res://scripts/mountain_world.gd").new(); world.configure_region(0); var stage := Node3D.new(); root.add_child(stage)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("#9fb0ba"); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("#cadbd9"); env.environment.ambient_light_energy = 0.8; stage.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-47,-32,0); stage.add_child(sun); var cam := Camera3D.new(); cam.fov = 38; stage.add_child(cam); cam.current = true
	var list: Array = []
	for i in Trucks.count(): list.append([i,"truck%d_%s"%[i,str(Trucks.TRUCKS[i].name).replace(" ","-")]])
	var fleet: RefCounted = load("res://scripts/traffic_fleet.gd").new()
	for kind: String in fleet.TYPES: for k in fleet._sheets(kind).size(): list.append([kind,"traffic_%s_%d"%[kind,k],k])
	for row: Array in list:
		var it: Node3D; var long: float = 7.5
		if row[0] is int: it = T.new(); stage.add_child(it); it.setup(world,row[0],{"body":str(Trucks.TRUCKS[row[0]].body),"look":Trucks.first_look(row[0])},0.0); it.global_transform = Transform3D.IDENTITY; long = float(it._spec.length)*(2.0 if row[0]==8 else 1.0)
		else: it = fleet.build(row[0],row[2]); stage.add_child(it)
		for view: Array in [["left",Vector3(-1.0,0.28,-0.55)],["right",Vector3(1.0,0.28,0.55)],["top",Vector3(-0.45,0.75,-0.8)]]:
			var mid := Vector3(0,1.4,4.0 if row[0] is int and row[0]==8 else 0.0); cam.look_at_from_position(mid+Vector3(view[1])*maxf(long,6.0)*1.35,mid); await _save("%s_%s"%[row[1],view[0]])
		it.free()
	print("VEHICLES ",list.size())
