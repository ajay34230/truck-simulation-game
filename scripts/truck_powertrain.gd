class_name TruckPowertrain
extends RefCounted
## Pure estimated drivetrain data, NOT OEM calibration. truck.gd owns the state
## (gear, time since shift, engine rpm); everything here is a pure function.
## Gears: -1 reverse, 0 neutral, 1..6 forward, speed signed along truck nose.
const PROFILES: Array[Dictionary] = [
	{"forward": [3.8,2.2,1.5,1.0,0.78,0.62], "reverse":3.55,"final":4.1,"idle":850.0,"redline":3900.0,"peak":2350.0,"torque":275.0,"drag":0.16,"shift":0.28,"stall":2100.0},
	{"forward": [6.2,3.8,2.5,1.65,1.16,0.85], "reverse":5.7,"final":4.55,"idle":750.0,"redline":3000.0,"peak":1550.0,"torque":580.0,"drag":0.26,"shift":0.40,"stall":1450.0},
	{"forward": [8.0,5.0,3.25,2.1,1.4,1.0], "reverse":7.1,"final":4.3,"idle":720.0,"redline":2700.0,"peak":1400.0,"torque":1050.0,"drag":0.32,"shift":0.48,"stall":1300.0},
]
## torque N m at peak; drag = closed-throttle engine/exhaust brake torque as a share of
## peak torque; shift = seconds of reduced drive per gear change; stall = clutch/converter
## launch rpm at full throttle.
const MIN_SHIFT_SECONDS: float=0.60
const EFFICIENCY: float=0.88

static func profile(model: int) -> Dictionary:
	return PROFILES[clampi(model,0,PROFILES.size()-1)]

static func ratio(model: int, gear: int) -> float:
	var p:Dictionary=profile(model)
	if gear==-1:return float(p.reverse)
	if gear<=0 or gear>p.forward.size():return 0.0
	return float(p.forward[gear-1])

static func shaft_rpm(model: int, gear: int, speed_mps: float, wheel_radius: float) -> float:
	# Rolling wheel rpm × gearbox × final drive; no converter slip in this calculation.
	if ratio(model,gear)<=0.0 or wheel_radius<=0.0:return 0.0
	return absf(speed_mps)*60.0/(TAU*wheel_radius)*ratio(model,gear)*float(profile(model).final)

static func engine_rpm(model: int, gear: int, speed_mps: float, wheel_radius: float) -> float:
	var p:Dictionary=profile(model)
	return clampf(shaft_rpm(model,gear,speed_mps,wheel_radius),float(p.idle),float(p.redline))

static func torque_factor(model: int, rpm: float) -> float:
	# Normalized provisional torque envelope; zero outside running range.
	var p:Dictionary=profile(model)
	var idle:float=p.idle;var peak:float=p.peak;var redline:float=p.redline
	if rpm<idle*0.5 or rpm>redline or not is_finite(rpm):return 0.0
	if rpm<idle:return lerpf(0.0,0.62,smoothstep(idle*0.5,idle,rpm))
	if rpm<=peak:return lerpf(0.62,1.0,smoothstep(idle,peak,rpm))
	return lerpf(1.0,0.52,smoothstep(peak,redline,rpm))

static func select_gear(model: int, current: int, speed_mps: float, wheel_radius: float, throttle: float, cargo_fraction: float, since_shift: float) -> int:
	# Direction never overlaps. Existing gameplay owns stop/reverse input semantics.
	if speed_mps< -0.12:return -1
	if speed_mps<=0.12:return 0
	if current<1 or current>6:return 1
	if since_shift<MIN_SHIFT_SECONDS:return current
	var p:Dictionary=profile(model)
	var demand:float=clampf(maxf(throttle,cargo_fraction*0.65),0.0,1.0)
	var upper:float=lerpf(0.69,0.88,demand)*float(p.redline)
	var lower:float=lerpf(0.37,0.45,demand)*float(p.redline)
	var rpm:float=shaft_rpm(model,current,speed_mps,wheel_radius)
	if current<6 and rpm>=upper and shaft_rpm(model,current+1,speed_mps,wheel_radius)>lower+70.0:return current+1
	if current>1 and rpm<=lower and shaft_rpm(model,current-1,speed_mps,wheel_radius)<upper-70.0:return current-1
	return current

static func wheel_leverage(model: int, gear: int, wheel_radius: float) -> float:
	# Newtons at the tyre per newton metre at the crankshaft, before losses.
	return ratio(model,gear)*float(profile(model).final)/maxf(0.05,wheel_radius)

static func running_rpm(model: int, gear: int, speed_mps: float, wheel_radius: float, throttle: float) -> float:
	# Clutch or converter slip lets the engine pull from rest: it never drops below
	# its launch speed, and locks to the wheels once they are faster than that.
	var p:Dictionary=profile(model)
	var floor_rpm:float=lerpf(float(p.idle),float(p.stall),clampf(throttle,0.0,1.0))
	return minf(maxf(shaft_rpm(model,gear,speed_mps,wheel_radius),floor_rpm),float(p.redline)*1.04)

static func drive_force(model: int, gear: int, speed_mps: float, wheel_radius: float, throttle: float=1.0) -> float:
	# Full-throttle force at the driven tyres (N) in this gear, before tyre grip.
	# Above redline the limiter cuts fuel, so force is zero.
	var p:Dictionary=profile(model)
	if shaft_rpm(model,gear,speed_mps,wheel_radius)>float(p.redline):return 0.0
	return float(p.torque)*torque_factor(model,minf(running_rpm(model,gear,speed_mps,wheel_radius,throttle),float(p.redline)))*wheel_leverage(model,gear,wheel_radius)*EFFICIENCY

static func engine_brake_force(model: int, gear: int, speed_mps: float, wheel_radius: float) -> float:
	# Closed-throttle drag at the driven tyres (N). Grows with rpm and with a lower
	# gear; fades out below idle because the clutch opens.
	var p:Dictionary=profile(model)
	var shaft:float=shaft_rpm(model,gear,speed_mps,wheel_radius)
	if shaft<=0.0:return 0.0
	var rev:float=clampf(shaft/float(p.redline),0.0,1.1)
	return float(p.torque)*float(p.drag)*(0.30+0.70*rev)*wheel_leverage(model,gear,wheel_radius)/EFFICIENCY*smoothstep(0.45,1.0,shaft/float(p.idle))

static func choose_gear(model: int, current: int, speed_mps: float, wheel_radius: float, throttle: float, cargo_fraction: float, since_shift: float, resist_n: float, force_scale: float=1.0) -> int:
	# Load-aware automatic on top of select_gear(). resist_n is the sum of grade,
	# rolling and air resistance against travel (negative when a descent pushes).
	if speed_mps>0.12 and current>=1 and current<6 and shaft_rpm(model,current,speed_mps,wheel_radius)>float(profile(model).redline):
		return current+1 # protects the engine, so it ignores the shift dwell
	var wanted:int=select_gear(model,current,speed_mps,wheel_radius,throttle,cargo_fraction,since_shift)
	if current<1 or wanted<1 or since_shift<MIN_SHIFT_SECONDS:return wanted
	var redline:float=profile(model).redline
	var pull:float=maxf(0.0,force_scale)*clampf(throttle,0.0,1.0)
	var lower_ok:bool=current>1 and shaft_rpm(model,current-1,speed_mps,wheel_radius)<redline*0.86
	if throttle<=0.03:
		if resist_n<0.0:
			# Descent, foot off: let the revs rise in this gear first, because engine
			# drag grows with them. Take a lower gear only when that is not enough, and
			# a higher one when the drag clearly overpowers the slope.
			var hold:float=engine_brake_force(model,current,speed_mps,wheel_radius)
			var shaft:float=shaft_rpm(model,current,speed_mps,wheel_radius)
			if hold<-resist_n*0.9:return current-1 if lower_ok and shaft>redline*0.60 else current
			if hold>-resist_n*1.2 and current<6 and shaft_rpm(model,current+1,speed_mps,wheel_radius)>float(profile(model).idle)*1.1:return current+1
			return current
		return wanted
	var here:float=drive_force(model,current,speed_mps,wheel_radius)*pull
	if wanted>current and drive_force(model,current+1,speed_mps,wheel_radius)*pull<resist_n*1.05:
		return current # the next gear could not hold this hill: do not hunt
	if wanted<=current and lower_ok and here<resist_n*1.02:
		if drive_force(model,current-1,speed_mps,wheel_radius)*pull>here*1.05:return current-1
	return wanted

static func power_share(model: int, rpm: float, throttle: float) -> float:
	# Power now against the best this engine can give, 0..1. Used for engine heat.
	var p:Dictionary=profile(model)
	var best:float=0.0
	for step: int in 9:
		var at:float=lerpf(float(p.peak),float(p.redline),float(step)/8.0)
		best=maxf(best,torque_factor(model,at)*at)
	return clampf(throttle*torque_factor(model,minf(rpm,float(p.redline)))*rpm/maxf(1.0,best),0.0,1.0)
