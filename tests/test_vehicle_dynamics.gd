extends SceneTree
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
const C=preload("res://scripts/traffic.gd")
var failures: int=0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _run() -> void:
	var w=W.new(); root.add_child(w)
	var t=T.new(); root.add_child(t)
	var traffic=C.new(); root.add_child(traffic); traffic.setup(w)
	var speeds: Array[float]=[]
	var braking: Array[float]=[]
	for cargo: float in [0.0,4800.0]:
		t.setup(w,2,{},cargo); t.reset_at(100.0)
		t.steering_assist = true # automated traversal driver
		for i in range(120): t.step(1.0/30.0,1.0,0.0,0.0,false)
		speeds.append(t.speed_mps)
		t.reset_at(100.0); t.speed_mps=12.0
		for i in range(30): t.step(1.0/30.0,0.0,1.0,0.0,false)
		braking.append(t.speed_mps)
	check(speeds[0]>speeds[1]+0.5,"cargo mass reduces acceleration: %.2f vs %.2f m/s"%[speeds[0],speeds[1]])
	check(braking[1]>braking[0]+0.5,"load increases braking distance: residual speed %.2f vs %.2f m/s"%[braking[0],braking[1]])
	t.setup(w,0,{},350.0); t.reset_at(3260.0)
	t.steering_assist = true # automated traversal driver
	var bridge_peak: float=0.0
	for i in range(1150):
		t.step(1.0/30.0,1.0,0.0,0.0,false)
		if t.distance_m>=3320.0 and t.distance_m<=3420.0: bridge_peak=maxf(bridge_peak,t.speed_mps)
	check(t.distance_m>3420.0 and bridge_peak>0.5 and bridge_peak<=22.0/3.6+0.4,"posted bridge speed limit: %.2f km/h"%(bridge_peak*3.6))
	t.setup(w,2,{},4800.0); t.reset_at(3000.0)
	t.steering_assist = true # automated traversal driver
	for i in range(2100): t.step(1.0/30.0,1.0,0.0,0.0,false)
	check(t.distance_m<3320.0 and t.distance_m>3290.0 and absf(t.speed_mps)<0.2,"weight gate stopped %.2fm before deck"%t.distance_m)
	t.reset_at(3040.0)
	check(t.choose_detour(),"select bypass before junction")
	var max_offset: float=0.0
	for i in range(2400):
		t.step(1.0/30.0,1.0,0.0,0.0,false)
		if t.branch_id>0: max_offset=maxf(max_offset,Vector3(w.pose(t.distance_m,t.branch_id).position).distance_to(Vector3(w.pose(t.distance_m).position)))
	check(t.distance_m>3640.0 and t.branch_id==0 and max_offset>20.0,"bypass actual spatial route %.1fm offset, rejoined at %.1fm"%[max_offset,t.distance_m])
	t.setup(w,0,{},350.0); t.reset_at(200.0)
	t.steering_assist = true # automated traversal driver
	for d in range(4):
		traffic.reset(200.0); traffic.density=d; traffic.step(1.0/30.0,t,1)
		check(traffic.active_count==[0,3,6,9][d],"traffic density %d -> %d active"%[d,traffic.active_count])
	t.reset_at(200.0); traffic.reset(200.0); traffic.density=1
	t.lateral_m=traffic.lanes[0]; t.speed_mps=14.0
	traffic.positions[0]=202.0; traffic.speeds[0]=10.0
	traffic.step(1.0/30.0,t,1)
	check(t.damage>0.0 and t.speed_mps<14.0 and traffic.speeds[0]<10.0,"two-body impulse: damage %.1f, truck speed %.2f, car speed %.2f"%[t.damage,t.speed_mps,traffic.speeds[0]])
	t.setup(w,0,{},350.0); t.reset_at(200.0)
	t.steering_assist = true # automated traversal driver
	traffic.density=2; traffic.reset(200.0)
	traffic.positions[0]=500.0
	traffic.positions[1]=224.0; traffic.speeds[1]=5.0
	t.lateral_m=traffic.lanes[1]; t.speed_mps=13.0
	traffic.step(1.0/30.0,t,1)
	check(traffic.status.begins_with("Slower"),"lead-vehicle following constraint visible")
	t.setup(w,0,{},350.0); t.reset_at(3280.0)
	t.steering_assist = true # automated traversal driver
	traffic.density=2; traffic.share=0.3; traffic.reset(3280.0) # two vehicles, for the bridge alone
	traffic.positions[0]=3360.0; traffic.speeds[0]=5.0; traffic.lanes[0]=0.0
	traffic.positions[1]=3700.0
	var yielded: bool=false
	var stopped: bool=false
	for i in range(1650):
		t.step(1.0/30.0,1.0,0.0,0.0,false)
		traffic.step(1.0/30.0,t,1)
		if traffic.upcoming_bridge_status.begins_with("Yield"):
			yielded=true
			if t.distance_m<3320 and t.speed_mps<0.1: stopped=true
		# Stop this bridge-specific check immediately after clearing the deck;
		# the v0.4 pothole at 3550m deliberately causes separate road damage.
		if t.distance_m>3425.0: break
	check(yielded and stopped and t.distance_m>3420.0 and t.damage<0.1,"opposing traffic yields, clears, truck resumes without impact, %.1fm damage %.2f"%[t.distance_m,t.damage])
	traffic.setup(w); traffic.setup(w)
	check(traffic.actors.size()==traffic.POOL and traffic.get_child_count()==traffic.POOL,"region setup reuses bounded pool")
	print("RESULT failures=",failures)
	quit(1 if failures>0 else 0)
