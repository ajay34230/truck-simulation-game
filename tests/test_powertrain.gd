extends SceneTree
const P=preload("res://scripts/truck_powertrain.gd")
const T=preload("res://scripts/truck.gd")
var failures:int=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:
	for model in range(3):
		var radius:float=float(T.SPECS[model].wheel)
		var monotonic:bool=true
		for gear in range(1,6):
			monotonic=monotonic and P.ratio(model,gear)>P.ratio(model,gear+1) and P.shaft_rpm(model,gear,8,radius)>P.shaft_rpm(model,gear+1,8,radius)
		check(monotonic and P.shaft_rpm(model,2,5,radius)<P.shaft_rpm(model,2,10,radius),"model %d descending ratios, RPM grows with speed"%model)
		var p:Dictionary=P.profile(model)
		check(P.torque_factor(model,p.peak)==1.0 and P.torque_factor(model,p.idle)<1.0 and P.torque_factor(model,p.redline)<1.0 and P.torque_factor(model,-1)==0 and P.torque_factor(model,p.redline+50)==0,"model %d bounded normalized torque envelope"%model)
		check(P.select_gear(model,1,-1.0,radius,1,1,1)==-1 and P.select_gear(model,-1,1.0,radius,1,1,1)==1 and P.select_gear(model,2,0,radius,0,0,1)==0,"model %d reverse / neutral / forward exclusive"%model)
		check(P.engine_rpm(model,0,0,radius)==p.idle and P.shaft_rpm(model,9,10,radius)==0,"model %d idle and invalid gear safe"%model)
		var speed:float=0.79*float(p.redline)*TAU*radius/(60.0*P.ratio(model,2)*float(p.final))
		var light:int=P.select_gear(model,2,speed,radius,0.12,0.0,1)
		var heavy:int=P.select_gear(model,2,speed,radius,0.85,1.0,1)
		check(light==3 and heavy==2,"model %d load/throttle retains lower gear (light %d, heavy %d)"%[model,light,heavy])
		check(P.select_gear(model,2,speed,radius,0.12,0,0.2)==2,"model %d minimum shift interval"%model)
		check(P.select_gear(model,3,speed*0.99,radius,0.12,0,1)==3,"model %d post-upshift hysteresis prevents hunting"%model)
	print("POWERTRAIN RESULT failures=",failures);quit(1 if failures else 0)
