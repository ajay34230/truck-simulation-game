extends "res://tools/play_through.gd"
## Drives missions in the busy city for a long time with automatic graphics on, feeding the game
## slow and fast frame times by turns, and watches memory, graphics level, traffic and jams.
func _run() -> void:
	main = Main.instantiate(); root.add_child(main); for i in 3: await process_frame
	main.set_physics_process(false)
	for i in 3: main.journeys.delete_slot(i)
	main.economy.reset_career(); main._save_and_apply({"steering_assist":true,"auto_optimize":true,"driving_style":1,"traffic_density":3})
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main.economy.coins = 5000; var rng := RandomNumberGenerator.new(); rng.seed = 77
	for round in 6:
		var job: Dictionary = {}
		while job.is_empty() or job.type=="long": job = M.make([2,8][round%2],{"level":6,"trucks":main.economy.garage(),"recent":[]},rng,false,true)
		main._save_and_apply({"auto_optimize":true,"traffic_density":3}); seen.clear()
		await play(job)
		print("   memory %.0f MB, objects %d, nodes %d, most vehicles %d, seconds at each graphics step %s"%[OS.get_static_memory_usage()/1048576.0,Performance.get_monitor(Performance.OBJECT_COUNT),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),most,str(seen.keys().map(func(k: int) -> String: return "%d: %d"%[k,seen[k]/30]))])
	print("CITY, %d with a problem"%bad); quit(1 if bad>0 else 0)
var seen: Dictionary = {}
func _each(n: int) -> void:
	# 90 seconds as a slow phone, 90 as a fast one, by turns. The game's own rule decides.
	if main.smooth.frame(62.0 if (n/2700)%2==0 else 20.0,30.0): main._apply_smooth()
	seen[main.smooth.level] = int(seen.get(main.smooth.level,0))+1; most = maxi(most,main.traffic.active_count)
var most: int = 0
