extends "res://tools/look_check.gd"
## What one picture of a drive costs in the cabin on the lowest level: with and without the picture of the rear camera,
## then by kind of object (each kind is hidden in turn).
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/measure_drive_parts.gd -- 2,5 [preset]
func _picture() -> float:
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; return _num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
func _run() -> void:
	main = M.instantiate(); root.add_child(main)
	for i in 4: await process_frame
	var words := OS.get_cmdline_user_args(); var preset := int(words[1]) if words.size()>1 else 0
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main._save_and_apply(main.settings.preset_values(preset)); main._save_and_apply({"auto_optimize":false})
	for word: String in words[0].split(","):
		for i in 3: main.journeys.delete_slot(i)
		seed(7); main._start_quick({"truck":1,"region":int(word),"start":START,"traffic":3,"weather":0,"time_of_day":0}); main.set_physics_process(false); main.calm.step()
		for i in 20: await process_frame
		_stand(0,150.0,1); main.paused = false; var t: Node = main.truck; var all: Array = []; var bare: Array = []; var sum: Dictionary = {}; var looks: int = 0
		for n in 3600:
			t.speed_mps = 16.0; t.heading_error = 0.0; t.lateral_m = -1.5; main._physics_process(DT)
			if n%150!=149: continue
			main._update_camera(1.0,true); await RenderingServer.frame_post_draw; var full: float = _num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			main.set_process(false)
			for v: SubViewport in main.cockpit._views: v.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var main_view: float = await _picture(); all.append(full); bare.append(main_view)
			if n%600!=149: main.set_process(true); continue
			looks += 1; var groups: Dictionary = {}
			for item: Node in root.find_children("*","GeometryInstance3D",true,false):
				if not item.is_visible_in_tree(): continue
				var up: Node = item; var key: String = ""
				while up!=null and up!=main:
					if up==main.cockpit._interior: key = "CABIN"
					elif up==t: key = "OWN TRUCK"
					elif up==main.traffic: key = "TRAFFIC"
					elif main.get("life")!=null and up==main.life: key = "PEOPLE"
					if key!="": break
					up = up.get_parent()
				if key=="": key = str(item.name).rstrip("0123456789") if item is MultiMeshInstance3D else str(item.get_parent().name).rstrip("0123456789")+"/"+str(item.name).rstrip("0123456789")
				groups.get_or_add(key,[]).append(item)
			for key: String in groups:
				for item: Node in groups[key]: item.visible = false
				sum[key] = float(sum.get(key,0.0))+main_view-await _picture()
				for item: Node in groups[key]: item.visible = true
			if looks==1:
				for item: Node in main.cockpit._interior.find_children("*","MeshInstance3D",true,false):
					if item.mesh!=null and item.is_visible_in_tree():
						var size: int = 0
						for k in item.mesh.get_surface_count(): var a: Array = item.mesh.surface_get_arrays(k); size += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
						if size>800: print("PARTS    cabin piece ",item.name," ",size)
			main.set_process(true)
		all.sort(); bare.sort(); var keys: Array = sum.keys(); keys.sort_custom(func(a: String, b: String) -> bool: return sum[a]>sum[b])
		print("PARTS region %s: with a mirror picture %d / %d, main picture alone %d / %d (middle / most)"%[word,all[all.size()/2],all[-1],bare[bare.size()/2],bare[-1]])
		for key: String in keys.slice(0,16): print("PARTS    %6d %s"%[sum[key]/looks,key])
		main._return_to_menu(); await process_frame
	quit()
