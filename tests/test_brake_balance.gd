extends SceneTree
const L=preload("res://scripts/vehicle_loads.gd")
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
var failures:int=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _run()->void:
	var loads:=Vector4(3000,3000,2000,2000)
	var split:Vector2=L.brake_split(5000,loads,0.8)
	check(split.x>split.y and absf(split.x+split.y-5000)<0.01 and split.x<=4800 and split.y<=3200,"bounded slight front-biased brake split %.1f/%.1f N"%[split.x,split.y])
	split=L.brake_split(15000,loads,0.8)
	check(split.is_equal_approx(Vector2(4800,3200)),"emergency demand saturates at each axle cap")
	check(L.combined_lateral_limit(4000,5000,5000)==0 and absf(L.combined_lateral_limit(4000,5000,3000)-3200)<0.1,"combined grip ellipse at partial/full longitudinal demand")
	var w=W.new();root.add_child(w)
	var t=T.new();root.add_child(t)
	var center:float=float(w.turning_bays()[0].center)
	var distances:Array[float]=[]
	var lock_seen:bool=false
	for case:Array in [[0.0,1.0],[4800.0,1.0],[4800.0,0.40],[4800.0,0.20]]:
		t.setup(w,2,{},float(case[0]));t.reset_at(center-25.0);t.weather_grip=float(case[1]);t.speed_mps=10.0
		var start:float=t.distance_m
		var ticks:int=0
		var valid:bool=true
		while t.speed_mps>0.12 and ticks<600:
			t.step(1.0/30.0,0,1.0,0,false)
			valid=valid and is_finite(t.speed_mps) and t.service_brake_forces.x>=0 and t.service_brake_forces.y>=0 and t.speed_mps>=0.0
			lock_seen=lock_seen or t.brake_grip_limited
			ticks+=1
		distances.append(t.distance_m-start)
		check(valid and ticks<600,"emergency stop cargo %.0fkg grip %.2f, %.2fm"%[case[0],case[1],distances[-1]])
		t.step(1.0/30.0,0,0,0,false)
		check(absf(t.speed_mps)<0.12,"release brake at stop prevents unintended reverse")
	check(distances[1]>distances[0] and distances[3]>distances[2] and distances[2]>distances[1],"hardware/load limited and dry/wet/ice stopping distances ordered")
	check(lock_seen,"grip saturation reported (not simulated wheel lock)")
	t.setup(w,1,{},1800);t.reset_at(center-15.0);t.speed_mps=12;t.weather_grip=0.45
	for i in range(20):t.step(1.0/30.0,0,0.7,0.5,false)
	check(is_finite(t.lateral_acceleration) and t.combined_lateral_budget<=t.lateral_force_capacity+0.001 and not t.rolled_over and t.damage<0.1,"in-turn braking stays finite within lateral force budget")
	t.free();w.free();print("BRAKE BALANCE RESULT failures=",failures);quit(1 if failures else 0)
