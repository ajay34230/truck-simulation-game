extends SceneTree
const World=preload("res://scripts/mountain_world.gd")
const Truck=preload("res://scripts/truck.gd")
const Cargo=preload("res://scripts/cargo_manifest.gd")
const Road=preload("res://scripts/road_surface.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var world=World.new();root.add_child(world)
	var t=Truck.new();root.add_child(t);t.setup(world,1,{},2200.0)
	t.steering_assist = true # automated traversal driver
	var cargo=Cargo.new();cargo.setup("Construction materials",2200.0)
	var steps:int=0
	var peak:float=0.0
	var chunks:int=0
	while t.distance_m<9999.0 and steps<60000 and not t.rolled_over and t.fuel>0.0:
		var b:Dictionary=world.bridge_info(t.distance_m)
		if not b.is_empty() and t.get_gross_mass_kg()>float(b.max_mass_kg) and t.can_choose_detour():t.choose_detour()
		var profile:Dictionary=Road.sample(world.pose(t.distance_m,t.branch_id),t.distance_m,0,t.branch_id)
		var h:Dictionary=profile.hazard
		var target:float=13.0
		if not h.is_empty() and float(h.center)>=t.distance_m:
			var recommended:float=float(h.speed)/3.6*0.90
			target=minf(target,sqrt(recommended*recommended+2.0*1.7*maxf(0.0,float(h.center)-t.distance_m-3.0)))
		if not h.is_empty() and absf(float(h.center)-t.distance_m)<3.0:
			target=minf(target,float(h.speed)/3.6*0.90)
		var gas:float=clampf((target-t.speed_mps)*0.9,0.0,1.0)
		var brake:float=clampf((t.speed_mps-target)*0.9,0.0,1.0)
		var previous_condition:float=t.cargo_condition
		t.step(1.0/30.0,gas,brake,0.0,false)
		cargo.step(1.0/30.0,t.longitudinal_acceleration,t.lateral_acceleration,t.bump_g,maxf(0.0,previous_condition-t.cargo_condition),t.distance_m,t.branch_id,t.rolled_over,true)
		t.cargo_condition=cargo.quality()
		if not is_equal_approx(t.cargo_kg,cargo.loaded_mass()):t.set_cargo(cargo.loaded_mass())
		peak=maxf(peak,t.bump_g)
		if steps%90==0:
			world.update_stream(t.distance_m);chunks=maxi(chunks,world.active_chunk_count())
		if steps%900==0:await process_frame
		steps+=1
	var ok:bool=t.distance_m>=9999.0 and cargo.value_factor()>=0.95 and t.damage<5.0 and chunks<=6 and not t.rolled_over
	print(("PASS " if ok else "FAIL ")+"Careful loaded 10 km drive | %.1f m | %.0f s | %.1f%% cargo value | %d/%d items lost | %.2f%% damage | %.2f g peak bump | %d chunks"%[t.distance_m,float(steps)/30.0,cargo.value_factor()*100,cargo.lost,cargo.original,t.damage,peak,chunks])
	quit(0 if ok else 1)
