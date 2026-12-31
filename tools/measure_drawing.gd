extends SceneTree
## Draw calls, triangles and video memory in every region (needs a screen): xvfb-run ... --script tools/measure_drawing.gd
const M = preload("res://scenes/main.tscn")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var main = M.instantiate(); root.add_child(main); for i in 4: await process_frame
	for preset in [0,1,3]:
		var rows := []
		for region in 10:
			for i in 3: main.journeys.delete_slot(i)
			main._save_and_apply(main.settings.preset_values(preset)); main._save_and_apply({"auto_optimize":false})
			main._start_quick({"truck":0,"region":region,"start":1200.0,"traffic":3}); main.set_physics_process(false)
			for i in 60: main._physics_process(1.0/30.0)
			for i in 6: await process_frame
			rows.append([region,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000)])
			main._return_to_menu()
		print("DRAW preset %d [region, draws, thousand triangles] %s, video memory %d MB" % [preset,str(rows),int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)])
	quit()
