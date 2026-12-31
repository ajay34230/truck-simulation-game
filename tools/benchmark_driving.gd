extends SceneTree
## A16 desktop benchmark: truck step cost, chunk cap and object growth over a long drive.
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	Engine.max_fps=0
	var w:=W.new();root.add_child(w);var t:=T.new();root.add_child(t)
	t.setup(w,2,{},4800.0);t.steering_assist=true
	var costs:Array[float]=[];var chunks:int=0;var bodies:int=0;var first:int=0;var last:int=0
	for i in 21000:
		if t.distance_m>9900.0:t.reset_at(0.0)
		t.fuel=100.0;t.damage=0.0
		var at:int=Time.get_ticks_usec();t.step(1.0/30.0,1,0,0,false);costs.append(float(Time.get_ticks_usec()-at))
		if i%10==0:
			w.update_stream(t.distance_m)
			await process_frame
			chunks=maxi(chunks,w.active_chunk_count() if w.has_method("active_chunk_count") else w.get_child_count())
			var objects:int=int(Performance.get_monitor(Performance.OBJECT_COUNT))
			if i==6000:first=objects
			last=objects
			bodies=maxi(bodies,int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)))
	costs.sort();var sum:float=0.0
	for c in costs:sum+=c
	print("BENCH steps %d | mean %.0f us | median %.0f | p99 %.0f | max %.0f | chunks peak %d | active bodies %d | objects %d to %d | static memory %.0f MB"%[costs.size(),sum/costs.size(),costs[costs.size()/2],costs[int(costs.size()*0.99)],costs[-1],chunks,bodies,first,last,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0])
	# Long drive: 60 km of road streamed past; memory must come back to the same level.
	var marks:PackedStringArray=[]
	for lap in 6:
		var s:float=0.0
		while s<9900.0:
			w.update_stream(s);await process_frame;s+=6.0
		w.update_stream(5000.0)
		for i in 8:await process_frame
		var rss:String="?"
		for line in FileAccess.get_file_as_string("/proc/self/status").split("\n"):
			if line.begins_with("VmRSS"):rss="%.0f"%(float(line.split(":")[1].strip_edges().split(" ")[0])/1024.0)
		marks.append("%.1f/%s/%d"%[Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,rss,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	print("BENCH memory after each 10 km (static MB/process MB/nodes): ",", ".join(marks)," | chunks ",w.active_chunk_count())
	quit()
