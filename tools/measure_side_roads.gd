extends "res://tools/look_check.gd"
## Triangles, draw calls and picture memory along every side road of a region, chase view, no traffic (P07.18).
##   xvfb-run -a -s "-screen 0 1280x640x24" godot --path . --rendering-driver opengl3 --resolution 1280x640 \
##     --script res://tools/measure_side_roads.gd -- region=1 preset=0 step=300 top=12
## Looks both ways at each place. Prints one line a road, then the heaviest places.

func _run() -> void:
	var arg: Dictionary = {}
	for a: String in OS.get_cmdline_user_args(): arg[a.get_slice("=",0)] = a.get_slice("=",1)
	var preset: int = int(arg.get("preset","0")); var region: int = int(arg.get("region","1")); var step: float = float(arg.get("step","300")); Engine.max_fps = 0
	main = M.instantiate(); root.add_child(main); eye = Camera3D.new(); root.add_child(eye)
	for i in 4: await process_frame
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main._save_and_apply(main.settings.preset_values(preset)); main._save_and_apply({"auto_optimize":false,"reduced_motion":true})
	seed(7); main._start_quick({"truck":1,"region":region,"start":START,"traffic":0,"weather":0,"time_of_day":0})
	main.set_physics_process(false); main.calm.step(); await process_frame
	main.ui.visible = false; main.set_process(false)
	for i in 24: await process_frame
	var all: Array = []; var memory: float = 0.0
	for road in range(1,main.world.map.roads.size()):
		var w: Node = main.world.road(road)
		if w==null: continue
		var most: int = 0; var sum: float = 0.0; var n: int = 0; var s: float = 60.0
		while s<w.drawn_length()-40.0:
			for yaw: float in [0.0,PI]:
				_stand(road,s,0,yaw); main.cockpit.update_view(false,main.truck,main.camera,false,preset,40.0,"1",80.0,0.0)
				for i in 3: await process_frame
				await RenderingServer.frame_post_draw
				var tris: int = int(_num(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); most = maxi(most,tris); sum += tris; n += 1
				memory = maxf(memory,_num(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0)
				all.append([tris,int(_num(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),road,int(s),yaw>0.0])
			s += step
		print("ROAD %d %s: middle %d, most %d triangles"%[road,w.info.get("scenery","-"),int(sum/maxi(n,1)),most])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0]>b[0])
	for row: Array in all.slice(0,int(arg.get("top","12"))): print("HEAVY %d triangles, %d draws, road %d at %d m%s"%[row[0],row[1],row[2],row[3],", looking back" if row[4] else ""])
	print("SUM %d views, %d over 90000, picture memory at most %.1f MB, places: %s"%[all.size(),all.filter(func(r: Array) -> bool: return r[0]>90000).size(),memory,main.world.map.places.filter(func(p: Dictionary) -> bool: return str(p.kind)=="pump").map(func(p: Dictionary) -> String: return "pump %d:%d"%[p.road,p.s])])
	quit()
