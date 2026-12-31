class_name TruckSuspension
extends RefCounted
## Four independent quarter-truck corners (sprung mass, spring, two-way damper,
## stops, unsprung mass, tyre spring). Pure functions: no nodes, no randomness.
## SI units. Every array-like value is ordered FL, FR, RL, RR; Vector2 is front, rear.
## All heights are deviations from the level static ride of the CURRENT load, so a
## truck at rest on a flat road reads zero everywhere. Parameter values are game
## estimates, not measurements of a real truck.
const Loads = preload("res://scripts/vehicle_loads.gd")
const G: float = 9.81
## Internal solver rate. Wheel hop is about 10 to 14 Hz, so 240 Hz keeps w*dt < 0.5.
const SOLVER_HZ: float = 240.0
## Road sampling rate used by advance(): 0.21 m between samples at 25 m/s.
const SAMPLE_HZ: float = 120.0
const MAX_STEP: float = 0.25
const STOP_ENGAGE: float = 0.7 # share of travel used before the rubber stop touches
const STOP_STIFFNESS: float = 6.0 # rubber stop rate / spring rate
const STOP_TIME: float = 0.02 # s, spreads a metal-to-metal contact impulse
const HARSHNESS_LIMIT: float = 12.0

## Roughness waves: wavelength m, amplitude m per unit roughness, left phase, right phase.
## The shortest wave still gets 4.4 samples per cycle at 25 m/s and 30 Hz.
const WAVE_A := [23.0, 0.100, 0.0, 0.9]
const WAVE_B := [9.1, 0.045, 1.7, 3.6]
const WAVE_C := [3.7, 0.016, 4.1, 0.6]
## Lateral band of a pothole on its own side of the road, m from the centreline.
const POTHOLE_CENTER: float = 1.05
const POTHOLE_HALF_WIDTH: float = 0.85
const POTHOLE_EDGE: float = 0.25

## Per model: ride frequency at rated load Hz, unsprung kg per wheel, tyre N/m per wheel,
## bump travel when empty m, droop travel when empty m. Vector2 = front, rear.
const MODELS: Array[Dictionary] = [
	{"hz":Vector2(1.35,1.50),"unsprung":Vector2(45,65),"tyre":Vector2(2.4e5,2.4e5),"tyre_max":0.10,"bump":Vector2(0.090,0.150),"droop":Vector2(0.090,0.110)},
	{"hz":Vector2(1.50,1.60),"unsprung":Vector2(130,230),"tyre":Vector2(5.5e5,1.0e6),"tyre_max":0.12,"bump":Vector2(0.090,0.140),"droop":Vector2(0.070,0.080)},
	{"hz":Vector2(1.45,1.55),"unsprung":Vector2(220,380),"tyre":Vector2(8.0e5,1.6e6),"tyre_max":0.14,"bump":Vector2(0.095,0.150),"droop":Vector2(0.075,0.085)},
]
const ZETA_BUMP: float = 0.28 # damping ratio at rated load, compression
const ZETA_REBOUND: float = 0.55 # damping ratio at rated load, extension

class State extends RefCounted:
	# Integrated state.
	var body: Vector4 # corner height of the sprung mass, m
	var body_v: Vector4 # m/s
	var wheel: Vector4 # wheel centre height, m
	var wheel_v: Vector4 # m/s
	var road: Vector4 # road height at the end of the last step, m
	var primed: bool = false
	# Outputs of the last step() or advance().
	var travel: Vector4 # m, positive = compressed, bounded by params bump/droop
	var travel_velocity: Vector4 # m/s
	var contact: Vector4 # N, dynamic load on the road, never negative
	var force_increment: Vector4 # N, contact minus the quasi-static load passed in
	var heave: float # m, up positive
	var pitch: float # rad, nose up positive (= Node3D rotation.x with -Z forward)
	var roll: float # rad, right side up positive (= Node3D rotation.z with +X right)
	var harshness: Vector2 # g, front and rear axle peak during the last call

	func reset() -> void:
		body=Vector4.ZERO;body_v=Vector4.ZERO;wheel=Vector4.ZERO;wheel_v=Vector4.ZERO;road=Vector4.ZERO
		travel=Vector4.ZERO;travel_velocity=Vector4.ZERO;force_increment=Vector4.ZERO;contact=Vector4.ZERO
		heave=0.0;pitch=0.0;roll=0.0;harshness=Vector2.ZERO;primed=false

## Side of the road (+1 right, -1 left) times POTHOLE_CENTER; "lateral" overrides it.
static func pothole_lateral(hazard: Dictionary) -> float:
	return float(hazard.get("lateral",POTHOLE_CENTER if posmod(int(hazard.get("id",0)),2)==0 else -POTHOLE_CENTER))

## Road height at one wheel, m. s and lateral belong to that wheel's contact point.
## 0..1 share of a pothole under the worse wheel of one side pair (1 for a breaker,
## which spans the road). lateral = truck centre, track = wheel centre distance.
static func hazard_cover(lateral: float, track: float, hazard: Dictionary) -> float:
	if hazard.is_empty(): return 0.0
	if str(hazard.kind)=="speed breaker": return 1.0
	var centre: float=pothole_lateral(hazard)
	var near: float=minf(absf(lateral-track*0.5-centre),absf(lateral+track*0.5-centre))
	return smoothstep(0.0,1.0,(POTHOLE_HALF_WIDTH-near)/POTHOLE_EDGE)

static func road_height(s: float, lateral: float, wheel_index: int, roughness: float, hazard: Dictionary) -> float:
	var phase: int=2+(wheel_index&1)
	var height: float=maxf(0.0,roughness)*(float(WAVE_A[1])*sin(TAU*s/float(WAVE_A[0])+float(WAVE_A[phase]))+float(WAVE_B[1])*sin(TAU*s/float(WAVE_B[0])+float(WAVE_B[phase]))+float(WAVE_C[1])*sin(TAU*s/float(WAVE_C[0])+float(WAVE_C[phase])))
	if hazard.is_empty(): return height
	var width: float=maxf(0.25,float(hazard.width))
	var ds: float=s-float(hazard.center)
	if absf(ds)>=width*0.5: return height
	var shape: float=0.5*float(hazard.height)*(1.0+cos(TAU*ds/width))
	if str(hazard.kind)=="speed breaker": return height+shape
	var edge: float=(POTHOLE_HALF_WIDTH-absf(lateral-pothole_lateral(hazard)))/POTHOLE_EDGE
	return height-shape*smoothstep(0.0,1.0,edge)

static func _axle_pair(v: Vector2) -> Vector4: return Vector4(v.x,v.x,v.y,v.y)

## Build once per truck, cargo or upgrade change. spec = truck.gd SPECS[model].
static func params_for(model: int, spec: Dictionary, cargo_kg: float, suspension_level: float, damper_health: float=1.0) -> Dictionary:
	var m: Dictionary=MODELS[clampi(model,0,MODELS.size()-1)]
	var level: float=clampf(suspension_level,0.0,10.0)
	var mass: float=float(spec.mass)
	var cargo: float=maxf(0.0,cargo_kg)
	var rated: float=float(spec.get("rated",spec.capacity))
	var unsprung: Vector2=m.unsprung
	var front_empty: float=mass*float(spec.empty_front)
	var cargo_front: float=float(spec.cargo_front)
	# Kilograms carried by ONE wheel of each axle.
	var empty_kg: Vector2=Vector2(front_empty,mass-front_empty)*0.5
	var added: Vector2=Vector2(cargo_front,1.0-cargo_front)*0.5
	var sprung_rated: Vector2=empty_kg+added*rated-unsprung
	var static_kg: Vector2=empty_kg+added*cargo
	var sprung: Vector2=(static_kg-unsprung).max(Vector2(20,20))
	# k = m*(2*pi*f)^2 at rated load; frequency then follows sqrt(k/m) at any other load.
	var omega: Vector2=Vector2(m.hz)*TAU
	var spring: Vector2=sprung_rated*omega*omega*(1.0+0.01*level)
	var critical: Vector2=Vector2(2.0*sqrt(spring.x*sprung_rated.x),2.0*sqrt(spring.y*sprung_rated.y))
	critical*=clampf(damper_health,0.25,1.0) # worn dampers control the body less
	var sag: Vector2=added*cargo*G/spring
	var reach: float=1.0+0.05*level
	var bump_empty: Vector2=Vector2(m.bump)*reach
	var bump: Vector2=(bump_empty-sag).max(bump_empty*0.25)
	var droop: Vector2=Vector2(m.droop)*reach+sag
	return {
		"static_load":_axle_pair(static_kg*G),"sprung":_axle_pair(sprung),"unsprung":_axle_pair(unsprung),
		"spring":_axle_pair(spring),"tyre":_axle_pair(m.tyre),"tyre_max":float(m.tyre_max),
		"damp_bump":_axle_pair(critical*ZETA_BUMP*(1.0-0.03*level)),"damp_rebound":_axle_pair(critical*ZETA_REBOUND*(1.0+0.02*level)),
		"bump":_axle_pair(bump),"droop":_axle_pair(droop),
		"base":float(spec.base),"track":float(spec.width)-float(spec.tyre_width)*0.48,
		"frequency":Vector2(sqrt(spring.x/sprung.x),sqrt(spring.y/sprung.y))/TAU,
		# Multiply harshness by this for damage: an empty axle is shaken harder but the
		# absolute force on springs and mounts is smaller. 1.0 at rated load.
		"damage_scale":static_kg/(empty_kg+added*rated),
		# Static drop against the empty truck: subtract ride_drop from the body height
		# and add ride_pitch (nose up, the rear sinks more) for the visual body.
		"sag":_axle_pair(sag),"ride_drop":(sag.x+sag.y)*0.5,"ride_pitch":(sag.y-sag.x)/maxf(0.5,float(spec.base)),
	}

## Call when params change under a live state (cargo loaded or lost): keeps the body
## at the same real height, so it then settles smoothly to the new ride height.
static func rebase(state: State, old_params: Dictionary, new_params: Dictionary) -> void:
	var shift: Vector4=Vector4(new_params.sag)-Vector4(old_params.sag)
	state.body+=shift
	_body_pose(state,new_params)

## Advance by dt with the wheel road heights reached at the END of the step (they are
## interpolated from the previous ones). loads = quasi-static VehicleLoads.contacts().
static func step(state: State, heights: Vector4, loads: Vector4, params: Dictionary, dt: float) -> State:
	state.harshness=Vector2.ZERO
	if not dt>0.0: return state
	if not heights.is_finite(): heights=state.road
	var rest: Vector4=params.static_load
	if not loads.is_finite(): loads=rest
	if not state.primed:
		state.body=heights;state.wheel=heights;state.road=heights
		state.body_v=Vector4.ZERO;state.wheel_v=Vector4.ZERO;state.primed=true
	dt=minf(dt,MAX_STEP)
	var steps: int=maxi(1,ceili(dt*SOLVER_HZ-0.001))
	var h: float=dt/float(steps)
	var tyre_max: float=params.tyre_max
	var springs: Vector4=params.spring
	var tyres: Vector4=params.tyre
	var soft: Vector4=params.damp_bump
	var firm: Vector4=params.damp_rebound
	var bumps: Vector4=params.bump
	var droops: Vector4=params.droop
	var sprungs: Vector4=params.sprung
	var unsprungs: Vector4=params.unsprung
	for i: int in 4:
		var k: float=springs[i]
		var kt: float=tyres[i]
		var c_bump: float=soft[i]
		var c_rebound: float=firm[i]
		var bump: float=bumps[i]
		var droop: float=droops[i]
		var ms: float=sprungs[i]
		var mu: float=unsprungs[i]
		var static_n: float=rest[i]
		var transfer: float=maxf(0.0,loads[i])-static_n # quasi-static change pressing on the body
		var zs: float=state.body[i]
		var vs: float=state.body_v[i]
		var zu: float=state.wheel[i]
		var vu: float=state.wheel_v[i]
		var road: float=state.road[i]
		var road_step: float=(heights[i]-road)/float(steps)
		var share: float=ms/(ms+mu)
		var tyre_n: float=0.0
		var peak: float=0.0
		for n: int in steps:
			road+=road_step
			if road-zu>tyre_max: # tyre squashed to the rim: the wheel must follow the road
				zu=road-tyre_max
				vu=maxf(vu,0.0)
			tyre_n=maxf(-static_n,kt*(road-zu)) # no tension: a wheel in the air carries nothing
			var x: float=zu-zs
			var dx: float=vu-vs
			var stop_n: float=0.0
			if x>bump*STOP_ENGAGE: stop_n=STOP_STIFFNESS*k*(x-bump*STOP_ENGAGE)
			elif x<-droop*STOP_ENGAGE: stop_n=STOP_STIFFNESS*k*(x+droop*STOP_ENGAGE)
			var spring_n: float=k*x+(c_bump if dx>0.0 else c_rebound)*dx+stop_n
			vs+=(spring_n-transfer)/ms*h
			vu+=(tyre_n-spring_n)/mu*h
			zs+=vs*h
			zu+=vu*h
			x=zu-zs
			var over: float=x-clampf(x,-droop,bump)
			if over!=0.0: # metal stop: momentum-conserving position and velocity merge
				zu-=over*share
				zs+=over*(1.0-share)
				dx=vu-vs
				if dx*over>0.0:
					stop_n+=dx*mu*share/STOP_TIME
					vu-=dx*share
					vs+=dx*(1.0-share)
			peak=maxf(peak,maxf((tyre_n-transfer)/static_n,stop_n/(ms*G)))
		state.body[i]=zs
		state.body_v[i]=vs
		state.wheel[i]=zu
		state.wheel_v[i]=vu
		state.travel[i]=clampf(zu-zs,-droop,bump)
		state.travel_velocity[i]=vu-vs
		tyre_n=maxf(-static_n,kt*minf(heights[i]-zu,tyre_max))
		state.contact[i]=maxf(0.0,static_n+tyre_n)
		if i<2: state.harshness.x=maxf(state.harshness.x,peak)
		else: state.harshness.y=maxf(state.harshness.y,peak)
	state.force_increment=state.contact-loads.max(Vector4.ZERO)
	state.road=heights
	state.harshness=state.harshness.min(Vector2(HARSHNESS_LIMIT,HARSHNESS_LIMIT))
	_body_pose(state,params)
	return state

static func _body_pose(state: State, params: Dictionary) -> void:
	var b: Vector4=state.body
	state.heave=(b.x+b.y+b.z+b.w)*0.25
	state.pitch=(b.x+b.y-b.z-b.w)*0.5/maxf(0.5,float(params.base))
	state.roll=(b.y+b.w-b.x-b.z)*0.5/maxf(0.5,float(params.track))

## Main entry for the road-coordinate truck: moves the centre from s0 to s1 (m) in dt,
## sampling the road often enough that no hazard falls between two ticks.
static func advance(state: State, s0: float, s1: float, lateral: float, roughness: float, hazard: Dictionary, loads: Vector4, params: Dictionary, dt: float, facing: float=1.0) -> State:
	# facing = -1 when the truck points back along the route after a U-turn.
	if not dt>0.0: return state
	var count: int=clampi(ceili(dt*SAMPLE_HZ-0.001),1,30)
	var half_base: float=float(params.base)*0.5*signf(facing)
	var half_track: float=float(params.track)*0.5*signf(facing)
	var peak: Vector2=Vector2.ZERO
	for n: int in count:
		var s: float=lerpf(s0,s1,float(n+1)/float(count))
		var heights: Vector4=Vector4(
			road_height(s+half_base,lateral-half_track,0,roughness,hazard),
			road_height(s+half_base,lateral+half_track,1,roughness,hazard),
			road_height(s-half_base,lateral-half_track,2,roughness,hazard),
			road_height(s-half_base,lateral+half_track,3,roughness,hazard))
		step(state,heights,loads,params,dt/float(count))
		peak=peak.max(state.harshness)
	state.harshness=peak
	return state
