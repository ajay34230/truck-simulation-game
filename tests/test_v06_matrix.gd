extends SceneTree
## A15 regression matrix on the real mountain road: three trucks, empty and loaded.
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
const DT:float=1.0/30.0
var failures:int=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func stop_from(t,kmh:float,at:float,grip:float)->float:
	t.reset_at(at);t.weather_grip=grip;t.speed_mps=kmh/3.6
	var from:float=t.distance_m;var c:float=0.0
	while t.speed_mps>0.05 and c<20.0:t.step(DT,0,1,0,false);c+=DT
	return t.distance_m-from
func _run()->void:
	var w:=W.new();root.add_child(w)
	var bays:Array=w.turning_bays()
	# Steepest climb of the route, away from bridges.
	var steep:float=0.0;var best:float=0.0;var s:float=150.0
	while s<9800.0:
		var g:float=float(w.pose(s).slope)
		if g>best and w.pose(s).surface!="bridge":best=g;steep=s
		s+=25.0
	for m in 3:
		var t:=T.new();root.add_child(t);var cap:float=T.SPECS[m].capacity
		var empty:Array=[];var full:Array=[]
		t.setup(w,m,{},0.0);t.steering_assist=true
		for g in [1.0,0.5]:empty.append(stop_from(t,45.0,80.0,g))
		t.setup(w,m,{},cap);t.steering_assist=true
		for g in [1.0,0.5]:full.append(stop_from(t,45.0,80.0,g))
		check(empty[0]<empty[1] and full[0]<full[1] and empty[0]<full[0] and full[1]<60.0,"model %d emergency stop from 45 km/h: empty dry %.1f wet %.1f, loaded dry %.1f wet %.1f m"%[m,empty[0],empty[1],full[0],full[1]])
		# Loaded on the steepest climb: holds, starts, and the handbrake keeps it there.
		t.reset_at(steep);t.weather_grip=1.0
		for i in 150:t.step(DT,0,0,0,true)
		var crept:float=absf(t.distance_m-steep)
		for i in 240:t.step(DT,1,0,0,false)
		check(crept<0.05 and t.speed_mps>1.5 and not t.rolled_over,"model %d on the %.1f%% climb: handbrake creep %.0f mm, then %.0f km/h in gear %s after 8 s"%[m,best*100.0,crept*1000.0,t.speed_mps*3.6,t.gear])
		# U-turn, then drive back: the front wheels must meet the road first both ways.
		t.steering_assist=false;t.reset_at(float(bays[0].center)-8.0);t.lateral_m=-8.0;t.speed_mps=3.0;t.damage=0.0
		for i in 700:
			t.step(DT,0.55 if t.speed_mps<3.2 else 0.0,0,1.0,false)
			if absf(t.heading_error)>2.95:break
		var turned:float=rad_to_deg(absf(t.heading_error));var here:float=t.distance_m
		for i in 90:t.step(DT,0.5,0,0,false)
		check(turned>165.0 and t.distance_m<here-2.0 and t.damage<0.1 and not t.rolled_over,"model %d loaded U-turn %.0f degrees and drives back %.0f m in gear %s"%[m,turned,here-t.distance_m,t.gear])
		# Reverse in a straight line, steer a little, stop.
		t.reset_at(600.0)
		for i in 120:t.step(DT,0,0.7,0,false)
		var back:float=600.0-t.distance_m;var gear_back:String=t.gear
		for i in 60:t.step(DT,0,0,0,true)
		check(back>3.0 and gear_back=="R" and t.speed_mps==0.0,"model %d reverses %.1f m and stops"%[m,back])
		# The simulation never reads a picture setting.
		var runs:Array=[]
		for visual in [true,false]:
			t.setup(w,m,{},cap*0.5);t._visual.visible=visual;t.set_realtime_shadows(visual);t.set_headlights(visual)
			for i in 600:t.step(DT,0.8,0,0.02,false)
			runs.append([t.distance_m,t.lateral_m,t.speed_mps,t.damage,t.suspension.heave,t.rpm])
		check(runs[0]==runs[1],"model %d same drive with graphics extras on and off"%m)
		t.free()
	print("V06 MATRIX RESULT failures=",failures);quit(1 if failures else 0)
