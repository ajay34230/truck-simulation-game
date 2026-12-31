extends SceneTree
const T=preload("res://scripts/truck.gd")
const W=preload("res://scripts/mountain_world.gd")
var failures:int=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _run()->void:
	var w=W.new();root.add_child(w)
	var t=T.new();root.add_child(t)
	var flat:float=float(w.turning_bays()[0].center)
	var speeds:Array[float]=[]
	var limits:Array[float]=[]
	for grip:float in [1.0,0.16]:
		t.setup(w,1,{},1800.0);t.reset_at(flat);t.weather_grip=grip
		for i in range(90):t.step(1.0/30.0,1.0,0.0,0.0,false)
		speeds.append(t.speed_mps);limits.append(t.tractive_force_limit)
		check(t.engine_tractive_force<=t.tractive_force_limit+0.001 and t.engine_tractive_force>=0,"engine respects driven-axle cap: %.1f N / %.1f N"%[t.engine_tractive_force,t.tractive_force_limit])
	check(speeds[0]>speeds[1]+1.0 and limits[0]>limits[1]*2,"equal demand dry vs slick: %.2f / %.2f m/s, caps %.1f / %.1f N"%[speeds[0],speeds[1],limits[0],limits[1]])
	t.setup(w,1,{},0);t.reset_at(flat)
	t.step(1.0/30.0,1,0,0,false)
	var rear_ratio:float=t.tractive_force_limit/t.get_gross_mass_kg()
	t.setup(w,2,{},0);t.reset_at(flat);t.step(1.0/30.0,1,0,0,false)
	var all_ratio:float=t.tractive_force_limit/t.get_gross_mass_kg()
	check(all_ratio>rear_ratio*1.5,"4x2 vs AWD available grip per kg %.2f / %.2f N/kg"%[rear_ratio,all_ratio])
	# Select a sustained positive grade outside a bay; at standstill the uphill reaction shifts support rearward.
	var slope:float=0.0;var uphill:float=flat
	for s:int in range(200,1800,5):
		var grade:float=float(w.pose(float(s)).slope)
		if grade>slope:slope=grade;uphill=float(s)
	t.setup(w,1,{},1800);t.reset_at(flat)
	var front_flat:float=t.front_axle_load
	t.reset_at(uphill)
	check(slope>0.03 and t.front_axle_load<front_flat,"uphill support shifts rear: %.1f / %.1f N, grade %.2f%%"%[front_flat,t.front_axle_load,slope*100.0])
	t.weather_grip=1.0
	for i in range(120):t.step(1.0/30.0,1,0,0,false)
	check(t.speed_mps>0.5 and is_finite(t.speed_mps) and t.engine_tractive_force<=t.tractive_force_limit+0.001,"loaded uphill acceleration finite %.2f m/s"%t.speed_mps)
	t.free();w.free();print("DRIVEN TRACTION RESULT failures=",failures);quit(1 if failures else 0)
