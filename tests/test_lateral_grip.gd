extends SceneTree
const T=preload("res://scripts/truck.gd")
const W=preload("res://scripts/mountain_world.gd")
const L=preload("res://scripts/vehicle_loads.gd")
var failures:int=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _run()->void:
	var equal:=Vector4(2500,2500,2500,2500)
	var uneven:=Vector4(4500,500,4500,500)
	check(L.lateral_capacity(uneven,1.0)<L.lateral_capacity(equal,1.0) and L.lateral_capacity(Vector4.ZERO,1.0)==0,"load-sensitive lateral grip reduces with uneven support, zero when unloaded")
	var w=W.new();root.add_child(w)
	var t=T.new();root.add_child(t)
	var bay:Dictionary=w.turning_bays()[0];var center:float=bay.center
	var peaks:Array[float]=[];var slips:Array[float]=[];var limits:Array[float]=[]
	for grip:float in [1.0,0.16]:
		t.setup(w,1,{},1800);t.reset_at(center-15.0);t.speed_mps=14.0;t.weather_grip=grip
		var peak:float=0.0;var slip:float=0.0
		for i in range(18):
			t.step(1.0/30.0,0,0,0.7,false)
			peak=maxf(peak,absf(t.lateral_acceleration));slip=maxf(slip,absf(t.lateral_slip_mps))
		peaks.append(peak);slips.append(slip);limits.append(t.lateral_force_capacity)
		check(is_finite(t.lateral_acceleration) and is_finite(t.lateral_slip_mps) and not t.rolled_over and t.damage<0.1,"steering response finite and stable grip %.2f"%grip)
	check(peaks[0]>peaks[1]+0.3 and limits[0]>limits[1]*2,"dry vs slick steering lateral acceleration %.2f / %.2f m/s², capacity %.1f / %.1f N"%[peaks[0],peaks[1],limits[0],limits[1]])
	check(slips[1]>slips[0]+0.10,"slick tyre lateral slip %.3f vs dry %.3f m/s"%[slips[1],slips[0]])
	t.setup(w,0,{},0);t.reset_at(center-10.0);t.speed_mps=2.5
	for i in range(30):t.step(1.0/30.0,0.3,0,1.0,false)
	check(t.heading_error>0.25 and absf(t.lateral_slip_mps)<0.05,"parking turn responds geometrically, minimal skid")
	t.free();w.free();print("LATERAL GRIP RESULT failures=",failures);quit(1 if failures else 0)
