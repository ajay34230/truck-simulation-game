extends SceneTree
## Time to build one 250 m road chunk, by region (G06). Desktop numbers, not a phone.
const World=preload("res://scripts/mountain_world.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var all:Array[float]=[];var worst:Array[float]=[]
	for region in 10:
		var w:=World.new();root.add_child(w);w.configure_region(region);w.pose(10.0);w._build_chunk(0).free()
		var mine:Array[float]=[]
		for index in range(1,int(float(w.get("total_length"))/250.0)-1,2):
			var at:int=Time.get_ticks_usec();var c:Node3D=w._build_chunk(index);mine.append(float(Time.get_ticks_usec()-at)/1000.0);c.free()
		mine.sort();all.append_array(mine)
		print("CHUNK region %d: median %.1f ms, slowest %.1f ms, %d chunks"%[region,mine[mine.size()/2],mine[-1],mine.size()])
		# The same road while driving: the longest single frame spent on building.
		w.build_in_pieces=true;w.update_stream(100.0);var most:=0;var frames:=0
		for c in range(1,int(float(w.get("total_length"))/250.0)):
			w.slowest_slice_usec=0;w.update_stream(c*250.0+10.0)
			while w._anything_waiting(): await process_frame;frames+=1
			worst.append(w.slowest_slice_usec/1000.0);most=maxi(most,w.slowest_slice_usec)
		print("PIECES region %d: longest frame %.1f ms"%[region,most/1000.0]);w.free()
	all.sort();print("CHUNK all: median %.1f ms, 95%% under %.1f ms, slowest %.1f ms"%[all[all.size()/2],all[int(all.size()*0.95)],all[-1]])
	worst.sort();print("PIECES all: median longest frame %.1f ms, 95%% under %.1f ms, slowest %.1f ms"%[worst[worst.size()/2],worst[int(worst.size()*0.95)],worst[-1]]);quit()
