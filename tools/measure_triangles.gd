# What costs the triangles on the lowest level: hides one kind of object after another at four places of three regions.
# xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/measure_triangles.gd
extends "res://tools/look_check.gd"
func _tri(m: Mesh) -> int:
	var n := 0
	for k in m.get_surface_count():
		var a := m.surface_get_arrays(k); n += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null and a[Mesh.ARRAY_INDEX].size()>0 else a[Mesh.ARRAY_VERTEX].size())/3
	return n
func _run() -> void:
	main = M.instantiate(); root.add_child(main); eye = Camera3D.new(); eye.far = 1600; root.add_child(eye)
	for i in 4: await process_frame
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main._save_and_apply(main.settings.preset_values(0)); main._save_and_apply({"auto_optimize":false})
	for r in [0,2,5]:
		for i in 3: main.journeys.delete_slot(i)
		main._start_quick({"truck":1,"region":r,"start":START,"traffic":3,"weather":0,"time_of_day":0}); main.set_physics_process(false); main.set_process(false); main.calm.step(); main.ui.visible = false
		for i in 20: await process_frame
		var sum := {}; var total := 0.0; var places := [700.0,1500.0,2300.0,3100.0]
		for s in places:
			main.world.follow(0,s,true); var p: Dictionary = main.world.road(0).pose(s); eye.global_position = Vector3(p.position)+Vector3.UP*2.6; eye.look_at(eye.global_position+Vector3(p.forward)*20.0); eye.fov = 62; eye.make_current()
			for i in 6: await process_frame
			var full := _num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME); total += full
			var groups := {}
			for n in main.find_children("*","GeometryInstance3D",true,false):
				if not n.is_visible_in_tree(): continue
				var key: String = str(n.name).rstrip("0123456789"); var par: String = str(n.get_parent().name).rstrip("0123456789"); if n is MeshInstance3D: key = par+"/"+key
				groups.get_or_add(key,[]).append(n)
			# Costly groups by an upper estimate, then measured by hiding them.
			for key in groups:
				var est := 0
				for n in groups[key]:
					var m: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh!=null else (n.mesh if n is MeshInstance3D else null)
					if m!=null: est += _tri(m)*(n.multimesh.instance_count if n is MultiMeshInstance3D else 1)
				if est<2500: continue
				for n in groups[key]: n.visible = false
				await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
				sum[key] = sum.get(key,0.0)+full-_num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
				for n in groups[key]: n.visible = true
				await process_frame
		var keys := sum.keys(); keys.sort_custom(func(a,b): return sum[a]>sum[b])
		print("TRI region ",r," mean ",int(total/4.0))
		for k in keys.slice(0,14): print("TRI    ",k," ",int(sum[k]/4.0))
		main._return_to_menu(); await process_frame
	quit()
