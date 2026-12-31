extends SceneTree
## Time to build one 250 m road chunk, by region (G06). Desktop numbers, not a phone.
const World=preload("res://scripts/mountain_world.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var all:Array[float]=[]
	for region in 10:
		var w:=World.new();root.add_child(w);w.configure_region(region);w.pose(10.0);w._build_chunk(0).free()
		var mine:Array[float]=[]
		for index in range(1,int(float(w.get("total_length"))/250.0)-1,2):
			var at:int=Time.get_ticks_usec();var c:Node3D=w._build_chunk(index);mine.append(float(Time.get_ticks_usec()-at)/1000.0);c.free()
		mine.sort();all.append_array(mine)
		print("CHUNK region %d: median %.1f ms, slowest %.1f ms, %d chunks"%[region,mine[mine.size()/2],mine[-1],mine.size()]);w.free()
	all.sort();print("CHUNK all: median %.1f ms, 95%% under %.1f ms, slowest %.1f ms"%[all[all.size()/2],all[int(all.size()*0.95)],all[-1]]);quit()
