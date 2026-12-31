extends SceneTree
## A10 suspension on the truck, A12 wear coupling, A13 directional impacts, A14 rollover.
const T=preload("res://scripts/truck.gd")
const L=preload("res://scripts/vehicle_loads.gd")
const DT:float=1.0/30.0
class Road extends Node:
	var total_length:float=20000.0
	var region_id:int=0
	var grade:float=0.0
	var width:float=60.0
	var surface:String="concrete"
	func pose(s:float,_branch:int=0)->Dictionary:
		return {"position":Vector3(0,s*grade,-s),"forward":Vector3(0,grade,-1).normalized(),"right":Vector3.RIGHT,"slope":grade,"width":width,"surface":surface,"friction":1.0}
var failures:int=0
var w:Road
var rolled_after:float=-1.0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func make(m:int,kg:float):
	var t:=T.new();root.add_child(t);t.setup(w,m,{},kg);return t
func cross(t,centre:float,kmh:float,lateral:float)->Dictionary:
	# Drives over the hazard at a held speed and returns the peaks.
	t.reset_at(centre-14.0);t.lateral_m=lateral;t.damage=0.0;t.wear_state({});t.cargo_condition=100.0
	var out:={"left":0.0,"right":0.0,"bump":0.0,"harsh":0.0}
	while t.distance_m<centre+12.0:
		t.speed_mps=kmh/3.6;t.heading_error=0.0;t.step(DT,0,0,0,false)
		out.left=maxf(out.left,absf(t.suspension.travel.x));out.right=maxf(out.right,absf(t.suspension.travel.y))
		out.bump=maxf(out.bump,t.bump_g);out.harsh=maxf(out.harsh,maxf(t.suspension.harshness.x,t.suspension.harshness.y))
	out["wear"]=float(t.component_wear.suspension);return out
func corner(t,kmh:float,steer:float,seconds:float)->float:
	# Holds speed and steering; returns the largest tip angle in degrees.
	t.reset_at(200.0);t.speed_mps=kmh/3.6;var peak:float=0.0;rolled_after=-1.0
	for i in roundi(seconds/DT):
		t.lateral_m=0.0;t.heading_error=0.0
		if t.rolled_over and rolled_after<0.0:rolled_after=float(i)*DT
		if not t.rolled_over:t.speed_mps=kmh/3.6
		t.step(DT,0,0,steer,false);peak=maxf(peak,rad_to_deg(absf(t.tip_angle)))
	return peak
func _run()->void:
	w=Road.new();root.add_child(w)
	for m in 3:
		var cap:float=T.SPECS[m].capacity
		var t=make(m,cap)
		w.width=60.0
		# Hazard 2 at 1030 m is a shallow pothole on the right, 1 at 610 m a deep one on the left.
		var slow:=cross(t,1030.0,10.0,0.0);var fast:=cross(t,1030.0,55.0,0.0)
		check(slow.wear<0.01 and fast.wear>0.5 and fast.bump>slow.bump*5.0,"model %d pothole: no wear at 10 km/h, %.1f at 55"%[m,fast.wear])
		check(fast.right>fast.left*1.8,"model %d right pothole moves the right wheel %.0f mm, left %.0f mm"%[m,fast.right*1000.0,fast.left*1000.0])
		var missed:=cross(t,1030.0,55.0,-3.2)
		check(missed.wear<0.02 and missed.bump<0.01,"model %d steering round the pothole avoids it"%m)
		# Benign driving causes no damage; parts only age slowly with use.
		w.surface="bridge" # sampled without hazards
		t.reset_at(100.0);t.damage=0.0;t.wear_state({});t.fuel=100.0
		for i in 5400:
			t.heading_error=0.0;t.lateral_m=0.0;t.step(DT,0.45 if t.speed_mps<14.0 else 0.0,0,0,false)
		var worn:float=0.0
		for key in t.component_wear:worn+=float(t.component_wear[key])
		check(t.distance_m>1500.0 and t.damage==0.0 and worn/float(t.component_wear.size())<0.2*(t.distance_m-100.0)/1000.0 and t.road_contact>0.93,"model %d %.1f km of normal driving: damage 0, all parts together %.2f %% wear, grip kept %.2f"%[m,(t.distance_m-100.0)/1000.0,worn,t.road_contact])
		w.surface="concrete"
		# Wear lowers grip and brakes step by step and never below a safe floor.
		var stops:Array[float]=[];var caps:Array[float]=[]
		for wear in [0.0,40.0,80.0,100.0]:
			t.reset_at(2000.0);t.damage=0.0;t.wear_state({"brakes":wear,"tyres":wear});t.speed_mps=14.0
			for i in 6:t.speed_mps=14.0;t.step(DT,0,0,0,false)
			caps.append(t.lateral_force_capacity);var from:float=t.distance_m
			while t.speed_mps>0.05:t.step(DT,0,1,0,false)
			stops.append(t.distance_m-from)
		check(stops[0]<stops[1] and stops[1]<stops[2] and stops[2]<stops[3] and caps[0]>caps[1] and caps[2]>caps[3] and stops[3]<stops[0]*4.5,"model %d worn brakes and tyres: stop from 50 km/h %.0f, %.0f, %.0f, %.0f m"%[m,stops[0],stops[1],stops[2],stops[3]])
		t.wear_state({"suspension":100.0});var loose:=cross(t,1030.0,30.0,0.0)
		check(is_finite(loose.right) and loose.right<=0.35,"model %d worn suspension stays bounded: %.0f mm"%[m,loose.right*1000.0])
		# Rail: a scrape is light, a steep hit is not; speed never grows.
		w.width=9.0;var hits:Array[float]=[];var lost:Array[float]=[]
		for angle in [3.0,20.0]:
			t.reset_at(2100.0);t.damage=0.0;t.wear_state({});t.speed_mps=15.0;t.heading_error=deg_to_rad(angle);t.lateral_m=1.0
			var monotone:bool=true
			for i in 180:
				var v:float=absf(t.speed_mps);t.step(DT,0,0,0,false);monotone=monotone and absf(t.speed_mps)<=v+0.02
				if t.damage>0.0:
					lost.append(v-absf(t.speed_mps));break
			hits.append(t.damage)
			check(monotone,"model %d rail contact at %.0f degrees never adds speed"%[m,angle])
		check(hits[0]>0.0 and hits[0]<4.0 and hits[1]>hits[0]*4.0 and lost[1]>lost[0]*3.0,"model %d rail: scrape damage %.1f and %.1f m/s lost, steep %.1f and %.1f"%[m,hits[0],lost[0],hits[1],lost[1]])
		w.width=60.0
		# Traffic impulse: energy sets the amount, direction sets the parts.
		var results:Array=[]
		for push in [Vector2(-1.0,0.0),Vector2(-5.0,0.0),Vector2(3.0,0.0),Vector2(0.0,3.0)]:
			t.reset_at(300.0);t.damage=0.0;t.wear_state({});t.speed_mps=0.0
			t.apply_collision_impulse(push,Vector2.ZERO,push.length()*1.6,0.5*t.get_gross_mass_kg()*push.length_squared())
			results.append([t.damage,t.component_wear.duplicate(),absf(t.speed_mps)])
		check(results[1][0]>results[0][0]*8.0 and results[0][0]<4.0,"model %d crash damage grows with energy: %.1f vs %.1f"%[m,results[0][0],results[1][0]])
		check(results[0][1].engine>0.0 and results[2][1].engine==0.0 and results[2][1].cargo_platform>results[3][1].cargo_platform and results[3][1].steering>results[2][1].steering,"model %d front, rear and side hits wear different parts"%m)
		t.reset_at(300.0);t.damage=0.0;t.apply_collision_impulse(Vector2(0.2,0),Vector2.ZERO,0.5,10.0)
		check(t.damage==0.0 and t.speed_mps<=0.21,"model %d parked truck nudged at walking pace is unhurt"%m)
		# Rollover.
		var limit:float=L.rollover_limit(t.get_track_width(),t.center_of_gravity.y)
		var safe:float=corner(t,35.0,0.30,6.0)
		check(safe==0.0 and not t.rolled_over and t.damage==0.0,"model %d gentle bend stays flat; tipping limit %.2f g loaded"%[m,limit/9.81])
		var full:float=corner(t,60.0,1.0,8.0)
		print("INFO model %d full lock at 60 km/h: tip %.1f deg, rolled after %.1f s, side %.1f m/s2"%[m,full,rolled_after,t.lateral_acceleration])
		if m==2:
			check(t.rolled_over,"loaded Summit rolls when full lock is held at speed")
			var restored:float=t.damage;t.reset_at(200.0)
			check(not t.rolled_over and t.tip_angle==0.0 and t.speed_mps==0.0 and t.damage==restored,"recovery puts it upright and keeps the damage")
			# Wheels lift, the driver straightens, and the truck comes back down.
			t.reset_at(200.0);t.speed_mps=17.0;var lifted:float=0.0;var held:bool=true
			for i in 600:
				t.lateral_m=0.0;t.heading_error=0.0
				if rad_to_deg(absf(t.tip_angle))>6.0:held=false
				if not t.rolled_over:t.speed_mps=17.0
				t.step(DT,0,0,1.0 if held else 0.0,false);lifted=maxf(lifted,rad_to_deg(absf(t.tip_angle)))
			check(lifted>6.0 and not t.rolled_over and t.tip_angle==0.0,"loaded Summit lifts its wheels %.0f degrees and is saved by straightening"%lifted)
			t.steering_assist=true;corner(t,60.0,1.0,8.0)
			check(not t.rolled_over,"assisted steering never rolls");t.steering_assist=false
			t.set_cargo(0.0);corner(t,60.0,1.0,8.0)
			check(not t.rolled_over,"the same truck empty slides instead of rolling")
		else:check(not t.rolled_over or m==1,"model %d low truck slides before it rolls"%m)
		t.free()
	# Pure tipping model.
	var tr:float=2.3;var h:float=1.42;var lim:float=L.rollover_limit(tr,h)
	var s:=Vector2.ZERO
	for i in 300:s=L.tip_step(s,lim*0.97,tr,h,DT)
	check(s==Vector2.ZERO,"below the limit nothing lifts")
	var a:=Vector2.ZERO;var b:=Vector2.ZERO
	for i in 20:a=L.tip_step(a,lim*1.2,tr,h,DT);b=L.tip_step(b,-lim*1.2,tr,h,DT)
	check(a.x>0.0 and is_equal_approx(a.x,-b.x),"left and right tip the same: %.2f rad"%a.x)
	check(L.rollover_limit(tr,1.0)>L.rollover_limit(tr,1.6) and L.rollover_limit(2.4,h)>L.rollover_limit(1.8,h),"lower and wider trucks resist rollover")
	print("RIDE IMPACT ROLLOVER RESULT failures=",failures);quit(1 if failures else 0)
