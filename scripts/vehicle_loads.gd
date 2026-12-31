class_name VehicleLoads
extends RefCounted
## Quasi-static four-contact load estimate. No rigid bodies or per-wheel queries.
## Axes: positive longitudinal acceleration forward, positive lateral acceleration right.
## Vector4 = front-left, front-right, rear-left, rear-right, in newtons.
const G: float = 9.81

static func combined_cg(empty_mass: float, cargo_mass: float, empty_front_fraction: float, cargo_front_fraction: float, empty_height: float, cargo_height: float) -> Vector2:
	var empty: float=maxf(0.0,empty_mass)
	var cargo: float=maxf(0.0,cargo_mass)
	var total: float=maxf(0.001,empty+cargo)
	return Vector2(clampf((empty*empty_front_fraction+cargo*cargo_front_fraction)/total,0.0,1.0),maxf(0.0,(empty*empty_height+cargo*cargo_height)/total))

static func contacts(mass: float, wheelbase: float, track: float, front_fraction: float, cg_height: float, ax: float, ay: float, normal_gravity: float = G) -> Vector4:
	var weight: float=maxf(0.0,mass)*maxf(0.0,normal_gravity)
	if weight<=0.0: return Vector4.ZERO
	var front: float=clampf(weight*clampf(front_fraction,0.0,1.0)-mass*ax*maxf(0.0,cg_height)/maxf(0.1,wheelbase),0.0,weight)
	var rear: float=weight-front
	# Transfer from inside to outside. Split proportionally by current axle load.
	var lateral_fraction: float=clampf(mass*ay*maxf(0.0,cg_height)/(maxf(0.1,track)*weight),-0.5,0.5)
	return Vector4(front*(0.5+lateral_fraction),front*(0.5-lateral_fraction),rear*(0.5+lateral_fraction),rear*(0.5-lateral_fraction))

static func total(loads: Vector4) -> float:
	return loads.x+loads.y+loads.z+loads.w

static func front(loads: Vector4) -> float:
	return loads.x+loads.y

static func rear(loads: Vector4) -> float:
	return loads.z+loads.w

static func inner_fraction(loads: Vector4) -> float:
	return minf(loads.x+loads.z,loads.y+loads.w)/maxf(0.001,total(loads))

## Body roll on the springs and tyre squash move the load outward, so a truck tips
## before the ideal rigid value g*track/(2h). Estimated share that is left.
const TIP_COMPLIANCE: float = 0.68

static func rollover_limit(track: float, cg_height: float) -> float:
	# Sustained sideways acceleration (m/s2) at which the inner wheels leave the road.
	return G*maxf(0.1,track)/(2.0*maxf(0.1,cg_height))*TIP_COMPLIANCE

static func _tip_inertia(track: float, cg_height: float) -> float:
	# Roll inertia per kilogram about the outer wheels, m2.
	return (cg_height*cg_height+track*track*0.25)*1.15

static func tip_step(state: Vector2, side_accel: float, track: float, cg_height: float, dt: float) -> Vector2:
	# state = (angle rad, rate rad/s) of the whole truck about its outer wheels. The
	# sign follows side_accel: positive in a right turn, when the truck tips left.
	var limit: float=rollover_limit(track,cg_height)
	var side: float=signf(state.x) if absf(state.x)>0.0001 else (signf(state.y) if absf(state.y)>0.0001 else signf(side_accel))
	if side==0.0:return Vector2.ZERO
	var angle: float=state.x*side
	var rate: float=state.y*side
	var inertia: float=_tip_inertia(track,cg_height)
	# Tipping torque, minus gravity pulling the wheels back down, which weakens as
	# the centre of gravity moves over the outer wheels.
	var accel: float=cg_height*(side_accel*side-limit+G*angle)/inertia
	if angle<=0.0 and rate<=0.0 and accel<=0.0:return Vector2.ZERO
	rate+=accel*dt-rate*minf(1.0,0.9*dt)
	angle+=rate*dt
	if angle<=0.0:return Vector2.ZERO
	return Vector2(angle,rate)*side

static func tip_point(track: float, cg_height: float) -> float:
	# Past this angle gravity finishes the roll even with no sideways force.
	return rollover_limit(track,cg_height)/G

static func trip_rate(side_speed: float, track: float, cg_height: float, contact_height: float) -> float:
	# Roll rate (rad/s) given by a sudden sideways stop against something low.
	return side_speed*maxf(0.0,cg_height-contact_height)/_tip_inertia(track,cg_height)

static func lateral_capacity(loads: Vector4, mu: float) -> float:
	# A mild load-sensitivity approximation: an uneven axle makes less lateral
	# force than two evenly loaded contacts with the same combined normal load.
	# Rear group may represent tandem wheels; normalize within each axle/group.
	var f: float=front(loads)
	var r: float=rear(loads)
	var f_imbalance: float=absf(loads.x-loads.y)/maxf(0.001,f)
	var r_imbalance: float=absf(loads.z-loads.w)/maxf(0.001,r)
	return maxf(0.0,mu)*(f*(1.0-0.12*f_imbalance*f_imbalance)+r*(1.0-0.12*r_imbalance*r_imbalance))

static func brake_split(demand: float, loads: Vector4, mu: float) -> Vector2:
	# Front bias by a few percentage points, load-dependent and bounded.
	var fcap: float=maxf(0.0,mu)*front(loads)
	var rcap: float=maxf(0.0,mu)*rear(loads)
	var capacity: float=fcap+rcap
	if capacity<=0.0 or demand<=0.0:return Vector2.ZERO
	var target: float=minf(demand,capacity)
	var f: float=minf(fcap,target*clampf(fcap/capacity+0.04,0.0,1.0))
	var r: float=minf(rcap,target-f)
	# Redistribute unmet demand only into spare capacity (idealized brake proportioning).
	f+=minf(fcap-f,maxf(0.0,target-f-r))
	r+=minf(rcap-r,maxf(0.0,target-f-r))
	return Vector2(f,r)

static func combined_lateral_limit(lateral_capacity_n: float, longitudinal_capacity_n: float, applied_longitudinal_n: float) -> float:
	if longitudinal_capacity_n<=0.0:return 0.0
	var use: float=clampf(absf(applied_longitudinal_n)/longitudinal_capacity_n,0.0,1.0)
	return maxf(0.0,lateral_capacity_n)*sqrt(maxf(0.0,1.0-use*use))
