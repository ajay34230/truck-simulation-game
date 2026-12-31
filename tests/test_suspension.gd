extends SceneTree
const S=preload("res://scripts/truck_suspension.gd")
const L=preload("res://scripts/vehicle_loads.gd")
const T=preload("res://scripts/truck.gd")
const NAMES:=["pickup","medium","heavy"]
const TICK:=1.0/30.0
const BREAKER:={"id":2,"center":60.0,"width":3.2,"height":0.085,"kind":"speed breaker"}
const POTHOLE:={"id":1,"center":60.0,"width":1.65,"height":0.095,"kind":"pothole"}
var failures: int=0
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _initialize() -> void: call_deferred("_run")

## Drive a straight pass; returns the largest harshness, travel use and roll seen.
func cross(params: Dictionary,hazard: Dictionary,kph: float,lateral: float,dt: float=TICK) -> Dictionary:
	var state:=S.State.new()
	var v: float=kph/3.6
	var s: float=45.0
	var out:={"harsh":0.0,"travel":0.0,"roll":0.0,"left":0.0,"right":0.0,"lift":INF}
	for i in ceili(35.0/v/dt):
		S.advance(state,s,s+v*dt,lateral,0.0,hazard,params.static_load,params,dt)
		s+=v*dt
		out.harsh=maxf(out.harsh,maxf(state.harshness.x,state.harshness.y))
		out.left=maxf(out.left,maxf(absf(state.travel.x),absf(state.travel.z)))
		out.right=maxf(out.right,maxf(absf(state.travel.y),absf(state.travel.w)))
		out.roll=maxf(out.roll,absf(state.roll))
		out.lift=minf(out.lift,minf(minf(state.contact.x,state.contact.y),minf(state.contact.z,state.contact.w)))
	return out

func _run() -> void:
	road()
	solver()
	quit(1 if failures else 0)

func road() -> void:
	var peak: float=0.0
	var differ: float=0.0
	var jump: float=0.0
	for i in 4000:
		var s: float=float(i)*25.0/30.0
		var left: float=S.road_height(s,-0.9,0,0.1,{})
		peak=maxf(peak,absf(left))
		differ=maxf(differ,absf(left-S.road_height(s,0.9,1,0.1,{})))
		jump=maxf(jump,absf(S.road_height(s+0.01,-0.9,0,0.1,{})-left))
	check(peak>0.008 and peak<0.02 and differ>0.005 and jump<0.0005,"rocky roughness is low, smooth, left/right different: peak %.1f mm, side difference %.1f mm"%[peak*1000,differ*1000])
	check(S.road_height(123.4,0,0,0.0,{})==0.0 and S.road_height(77.7,0.9,3,0.05,{})==S.road_height(77.7,0.9,1,0.05,{}),"smooth road is flat; rear wheels follow the front track")
	var hump_ok: bool=true
	for lateral in [-2.5,0.0,2.5]:
		hump_ok=hump_ok and absf(S.road_height(60.0,lateral,0,0.0,BREAKER)-0.085)<1e-9
	check(hump_ok and S.road_height(58.4,0,0,0.0,BREAKER)<1e-9 and S.road_height(61.7,0,0,0.0,BREAKER)==0.0,"speed breaker is a full-width half cosine")
	var side: float=signf(S.pothole_lateral(POTHOLE))
	check(absf(S.road_height(60.0,side*0.9,0,0.0,POTHOLE)+0.095)<1e-9 and S.road_height(60.0,-side*0.9,1,0.0,POTHOLE)==0.0 and S.road_height(60.0,side*2.5,1,0.0,POTHOLE)==0.0,"pothole dips inside one side band only")

func solver() -> void:
	for model in 3:
		var spec: Dictionary=T.SPECS[model]
		var cap: float=float(spec.capacity)
		var empty: Dictionary=S.params_for(model,spec,0,0)
		var half: Dictionary=S.params_for(model,spec,cap*0.5,0)
		var full: Dictionary=S.params_for(model,spec,cap,0)
		var n: String=NAMES[model]
		# Static equilibrium on the loads truck.gd really produces.
		var cg: Vector2=L.combined_cg(float(spec.mass),cap,float(spec.empty_front),float(spec.cargo_front),float(spec.empty_cg_y),float(spec.cargo_cg_y))
		var loads: Vector4=L.contacts(float(spec.mass)+cap,float(spec.base),full.track,cg.x,cg.y,0,0)
		var state:=S.State.new()
		for i in 300: S.step(state,Vector4.ZERO,loads,full,TICK)
		var off: float=maxf(maxf(absf(state.travel.x),absf(state.travel.y)),maxf(absf(state.travel.z),absf(state.travel.w)))
		check(off<0.002 and state.force_increment.length()<1.0 and absf(L.total(loads)-L.total(full.static_load))<1.0,"%s static equilibrium: %.4f mm"%[n,off*1000])
		check(empty.ride_drop<half.ride_drop and half.ride_drop<full.ride_drop and empty.sag.z<full.sag.z and full.sag.z>full.sag.x,"%s sag rises with cargo: front %.0f mm, rear %.0f mm at rated load"%[n,full.sag.x*1000,full.sag.z*1000])
		check(empty.frequency.y>half.frequency.y and half.frequency.y>full.frequency.y and full.frequency.y<2.0,"%s stiffer empty: front/rear %.2f/%.2f Hz empty, %.2f/%.2f Hz loaded"%[n,empty.frequency.x,empty.frequency.y,full.frequency.x,full.frequency.y])
		# Corner: transfer from the loads must lean the body outward and lift nothing.
		var turn: Vector4=L.contacts(float(spec.mass)+cap,float(spec.base),full.track,cg.x,cg.y,0,2.5)
		var brake: Vector4=L.contacts(float(spec.mass)+cap,float(spec.base),full.track,cg.x,cg.y,-4,0)
		state.reset()
		for i in 300: S.step(state,Vector4.ZERO,turn,full,TICK)
		var lean: float=state.roll
		var residual: float=state.force_increment.length()
		for i in 300: S.step(state,Vector4.ZERO,brake,full,TICK)
		check(lean>0.005 and lean<0.12 and residual<5.0 and state.pitch<-0.002 and state.pitch>-0.06,"%s right turn at 2.5 m/s2 leans left %.1f deg; 4 m/s2 braking dips %.1f deg"%[n,rad_to_deg(lean),rad_to_deg(state.pitch)])
		# Extreme input.
		state.reset()
		var bounded: bool=true
		var sane: bool=true
		for i in 1800:
			var kick: Vector4=Vector4(sin(i*1.7),cos(i*2.3),sin(i*0.9),-1.0 if i%2 else 1.0)*1.5
			if i==900: kick=Vector4(NAN,INF,0,0)
			S.step(state,kick,loads*(3.0 if i%5==0 else 0.0),full,TICK)
			for w in 4:
				bounded=bounded and state.travel[w]<=full.bump[w]+1e-6 and state.travel[w]>=-full.droop[w]-1e-6
				bounded=bounded and state.contact[w]>=0.0 and absf(state.contact[w]-state.force_increment[w]-loads[w]*(3.0 if i%5==0 else 0.0))<0.1
			sane=sane and state.body.is_finite() and state.wheel_v.is_finite() and is_finite(state.pitch)
		check(bounded and sane,"%s +-1.5 m random road: travel bounded, contact never negative, no NaN"%n)
		# Left-only bump.
		state.reset()
		var left: float=0.0
		var right: float=0.0
		for i in 60:
			var z: float=0.06 if i>5 and i<12 else 0.0
			S.step(state,Vector4(z,0,z,0),loads,full,TICK)
			left=maxf(left,absf(state.travel.x)); right=maxf(right,absf(state.travel.y))
		check(left>0.01 and right<left*0.2,"%s left bump moves left %.1f mm, right %.1f mm"%[n,left*1000,right*1000])
		# Bump against rebound: release from +-30 mm and time the way back to 10 mm.
		var times: Array[float]=[0.0,0.0]
		for k in 2:
			state.reset(); state.primed=true
			state.body=Vector4.ONE*(0.03 if k==0 else -0.03) # raised body compresses on its way down
			while absf(state.body.z)>0.01 and times[k]<2.0:
				S.step(state,Vector4.ZERO,loads,full,1.0/240.0); times[k]+=1.0/240.0
		check(times[1]>times[0]*1.05 and full.damp_rebound.x>full.damp_bump.x*1.5,"%s rebound slower than compression: %.0f ms against %.0f ms"%[n,times[1]*1000,times[0]*1000])
		rough(model,n,full,loads)
		# Speed breaker and pothole, 30 Hz against 120 Hz.
		var slow: Dictionary=cross(full,BREAKER,10,0)
		var fast: Dictionary=cross(full,BREAKER,40,0)
		var fast_empty: Dictionary=cross(empty,BREAKER,40,0)
		var fine: Dictionary=cross(full,BREAKER,40,0,1.0/120.0)
		check(slow.harsh<0.35 and fast.harsh>slow.harsh*2.0,"%s breaker harshness g: %.2f at 10 km/h, %.2f at 40 km/h loaded, %.2f at 40 km/h empty"%[n,slow.harsh,fast.harsh,fast_empty.harsh])
		check(absf(fine.harsh-fast.harsh)<=0.05*fine.harsh and absf(fine.left-fast.left)<=maxf(0.001,0.05*fine.left),"%s 30 Hz within 5%% of 120 Hz: harshness %.3f/%.3f, travel %.1f/%.1f mm"%[n,fast.harsh,fine.harsh,fast.left*1000,fine.left*1000])
		var side: float=signf(S.pothole_lateral(POTHOLE))
		var hole: Dictionary=cross(full,POTHOLE,25,0)
		var hole_fast: Dictionary=cross(full,POTHOLE,45,0)
		var missed: Dictionary=cross(full,POTHOLE,45,-side*2.2)
		check((hole.left if side<0 else hole.right)>0.01 and (hole.right if side<0 else hole.left)<0.001 and missed.harsh<0.01,"%s one-sided pothole: %.2f g at 25 km/h, %.2f g at 45 km/h, 0 when steered around"%[n,hole.harsh,hole_fast.harsh])
		check(hole_fast.lift>=0.0,"%s contact stays nonnegative over the pothole: minimum %.0f N"%[n,hole_fast.lift])
		var upgraded: Dictionary=S.params_for(model,spec,cap,5)
		var up_b: Dictionary=cross(upgraded,BREAKER,40,0)
		check(up_b.harsh<=fast.harsh*1.001 and upgraded.sag.z<full.sag.z,"%s level 5 suspension is not harsher: %.2f g against %.2f g"%[n,up_b.harsh,fast.harsh])
		# Cargo change under a live body keeps its height, then settles.
		state.reset()
		for i in 30: S.step(state,Vector4.ZERO,empty.static_load,empty,TICK)
		S.rebase(state,empty,full)
		var first: float=state.heave-full.ride_drop
		for i in 150: S.step(state,Vector4.ZERO,full.static_load,full,TICK)
		check(absf(first)<1e-4 and absf(state.heave)<0.001,"%s loading cargo settles %.0f mm without a jump"%[n,full.ride_drop*1000])
	cost()

func rough(model: int,n: String,params: Dictionary,loads: Vector4) -> void:
	var a:=S.State.new()
	var b:=S.State.new()
	var energy: Array[float]=[0.0,0.0]
	var force: float=0.0
	var same: bool=true
	var harsh: float=0.0
	var v: float=25.0*TICK
	for i in 1800:
		S.advance(a,i*v,(i+1)*v,0.4,0.10,{},loads,params,TICK)
		S.advance(b,i*v,(i+1)*v,0.4,0.10,{},loads,params,TICK)
		same=same and a.body==b.body and a.force_increment==b.force_increment
		harsh=maxf(harsh,maxf(a.harshness.x,a.harshness.y))
		var e: float=a.body_v.length_squared()+a.travel.length_squared()*100.0
		if i>=300 and i<900: energy[0]+=e
		if i>=1200: energy[1]+=e
		if i>=1500: force+=L.total(a.contact)/300.0
	check(energy[1]<energy[0]*1.15 and energy[1]>0.0,"%s 60 s rocky road at 25 m/s: energy last/first 20 s = %.2f, worst harshness %.2f g"%[n,energy[1]/energy[0],harsh])
	check(absf(force/L.total(loads)-1.0)<0.01,"%s 10 s mean contact force is %.2f %% of weight"%[n,100.0*force/L.total(loads)])
	check(same,"%s same input gives the same output"%n)

func cost() -> void:
	var params: Dictionary=S.params_for(2,T.SPECS[2],5500,0)
	var state:=S.State.new()
	var loads: Vector4=params.static_load
	var start: int=Time.get_ticks_usec()
	for i in 100000: S.step(state,Vector4(0.001*(i&7),0,0,0),loads,params,TICK)
	var step_us: float=float(Time.get_ticks_usec()-start)/100000.0
	start=Time.get_ticks_usec()
	for i in 20000: S.advance(state,i*0.5,(i+1)*0.5,0,0.05,BREAKER,loads,params,TICK)
	var advance_us: float=float(Time.get_ticks_usec()-start)/20000.0
	check(step_us<300.0 and advance_us<600.0,"cost per 30 Hz tick: step %.1f us, advance with road sampling %.1f us"%[step_us,advance_us])
