extends SceneTree
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
const Regions=preload("res://scripts/region_catalog.gd")
var failures: int=0
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var world=W.new(); root.add_child(world)
	var truck=T.new(); root.add_child(truck)
	for id in range(Regions.REGIONS.size()):
		world.configure_region(id)
		truck.setup(world,0,{},500.0)
		truck.steering_assist = true # automated traversal driver
		var steps: int=0
		var max_chunks: int=0
		var start: int=Time.get_ticks_msec()
		while truck.distance_m < world.total_length-1.0 and steps<54000 and not truck.rolled_over and truck.fuel>0.0 and truck.damage<100.0:
			var bridge: Dictionary=world.bridge_info(truck.distance_m)
			if not bridge.is_empty() and truck.get_gross_mass_kg()>float(bridge.max_mass_kg) and truck.can_choose_detour(): truck.choose_detour()
			# Conservative driver speed respects surface grip; actual bridge governor also applies.
			var friction: float=float(world.pose(truck.distance_m,truck.branch_id).friction)
			var target_speed: float=13.0*sqrt(friction)
			truck.step(1.0/30.0,1.0 if truck.speed_mps<target_speed else 0.0,0.22 if truck.speed_mps>target_speed+1.0 else 0.0,0.0,false)
			if steps%180==0:
				world.update_stream(truck.distance_m)
				max_chunks=maxi(max_chunks,world.active_chunk_count())
			if steps%900==0: await process_frame
			steps+=1
		var ok: bool=truck.distance_m>=world.total_length-1.0 and not truck.rolled_over and max_chunks<=6 and truck.fuel>0.0 and truck.damage<100.0
		print(("%s %s | %.1f/%.1f m | %.1f%% fuel | %.1f%% damage | %d chunks | %.2fs host" % ["PASS" if ok else "FAIL",Regions.REGIONS[id].name,truck.distance_m,world.total_length,truck.fuel,truck.damage,max_chunks,float(Time.get_ticks_msec()-start)/1000.0]))
		if not ok: failures+=1
		await process_frame
	truck.free(); world.free()
	print("REGION DRIVING RESULT failures=%d" % failures)
	quit(1 if failures>0 else 0)
