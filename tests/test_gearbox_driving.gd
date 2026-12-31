extends SceneTree
## A08: the gearbox and torque curve really move the truck (no isolated maths here).
const T=preload("res://scripts/truck.gd")
const P=preload("res://scripts/truck_powertrain.gd")
const DT:float=1.0/30.0
class Road extends Node:
	var total_length:float=20000.0
	var region_id:int=0
	var grade:float=0.0
	func pose(s:float,_branch:int=0)->Dictionary:
		return {"position":Vector3(0,s*grade,-s),"forward":Vector3(0,grade,-1).normalized(),"right":Vector3.RIGHT,"slope":grade,"width":9.0,"surface":"concrete","friction":1.0}
var failures:int=0
var w:Road
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func drive(t,seconds:float,throttle:float,brake:float=0.0)->int:
	# Returns the number of gear changes made.
	var changes:int=0;var last:String=t.gear
	for i in roundi(seconds/DT):
		t.step(DT,throttle,brake,0,false)
		if t.gear!=last:changes+=1
		last=t.gear
	return changes
func _run()->void:
	w=Road.new();root.add_child(w)
	for m in 3:
		var t:=T.new();root.add_child(t)
		var cap:float=T.SPECS[m].capacity
		var times:Array[float]=[]
		for kg in [0.0,cap]:
			w.grade=0.0;t.setup(w,m,{},kg);t.road_sim_enabled=false
			var seen:Dictionary={};var worst:float=0.0;var c:float=0.0;var order:bool=true;var prev:int=1;var rpm_ok:bool=true
			while t.speed_mps<50.0/3.6 and c<60.0:
				var v:float=t.speed_mps
				t.step(DT,1,0,0,false);c+=DT
				worst=maxf(worst,absf(t.speed_mps-v)/DT)
				rpm_ok=rpm_ok and t.rpm>=float(P.profile(m).idle)-1.0 and t.rpm<=t.get_redline_rpm()*1.05
				if t.gear.is_valid_int():
					order=order and int(t.gear)>=prev and int(t.gear)<=prev+1;prev=int(t.gear);seen[t.gear]=true
			times.append(c)
			check(c<20.0 and seen.size()>=2 and order and rpm_ok and worst<6.0,"model %d cargo %d: 0-50 km/h %.1f s through gears %s, no skipped gear, peak %.1f m/s2"%[m,int(kg),c,",".join(PackedStringArray(seen.keys())),worst])
		check(times[1]>times[0]*1.15,"model %d load slows acceleration %.1f to %.1f s"%[m,times[0],times[1]])
		w.grade=0.06;t.reset_at(50.0);t.speed_mps=8.0;drive(t,40.0,1.0)
		var climb6:float=t.speed_mps*3.6
		var hunting:int=drive(t,20.0,1.0)
		w.grade=0.15;t.reset_at(50.0);t.speed_mps=8.0;drive(t,40.0,1.0)
		var climb15:float=t.speed_mps*3.6
		check(climb6>climb15+5.0 and climb15>12.0 and hunting<=1,"model %d loaded climbs 6%% at %.0f and 15%% at %.0f km/h, %d gear changes in 20 s"%[m,climb6,climb15,hunting])
		w.grade=0.15;t.reset_at(50.0);drive(t,6.0,1.0)
		check(t.speed_mps>1.0 and t.distance_m>52.0,"model %d loaded starts on a 15%% hill: %.1f km/h after 6 s"%[m,t.speed_mps*3.6])
		w.grade=-0.08;t.reset_at(50.0);t.speed_mps=30.0/3.6
		var low:float=99.0;var high:float=0.0;var changes:int=0
		for i in 60:
			changes+=drive(t,1.0,0.0);low=minf(low,t.speed_mps*3.6);high=maxf(high,t.speed_mps*3.6)
		check(low>8.0 and high<60.0 and changes<=6,"model %d engine brake holds an 8%% descent at %.0f to %.0f km/h, %d gear changes in 60 s"%[m,low,high,changes])
		var in_low:float=P.engine_brake_force(m,2,8.0,T.SPECS[m].wheel);var in_high:float=P.engine_brake_force(m,4,8.0,T.SPECS[m].wheel)
		check(in_low>in_high*1.5 and in_high>0.0,"model %d lower gear brakes harder: %.0f vs %.0f N"%[m,in_low,in_high])
		w.grade=0.0;t.reset_at(50.0);drive(t,3.0,0.0,1.0)
		check(t.gear=="R" and t.speed_mps<-1.0 and t.speed_mps>=-6.0,"model %d reverse uses the reverse gear: %.1f km/h"%[m,t.speed_mps*3.6])
		drive(t,3.0,1.0)
		check(t.speed_mps>0.5 and t.gear.is_valid_int(),"model %d throttle stops the roll back, then goes forward"%m)
		t.reset_at(50.0);t.speed_mps=1.0;drive(t,25.0,0.0)
		check(t.speed_mps==0.0 and t.gear=="N","model %d rolls to rest in neutral"%m)
		t.wear_state({"engine":60.0});w.grade=0.0;t.reset_at(50.0);var c2:float=0.0
		while t.speed_mps<50.0/3.6 and c2<60.0:t.step(DT,1,0,0,false);c2+=DT
		check(c2>times[1]*1.1,"model %d worn engine is slower: %.1f s"%[m,c2])
		t.free()
	print("GEARBOX DRIVING RESULT failures=",failures);quit(1 if failures else 0)
