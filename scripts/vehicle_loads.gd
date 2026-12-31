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
