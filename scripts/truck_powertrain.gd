class_name TruckPowertrain
extends RefCounted
## Pure estimated drivetrain data, NOT OEM calibration. A07 only: no engine
## force or UI integration until separate A08 test gate.
## Gears: -1 reverse, 0 neutral, 1..6 forward, speed signed along truck nose.
const PROFILES: Array[Dictionary] = [
	{"forward": [3.8,2.2,1.5,1.0,0.78,0.62], "reverse":3.55,"final":4.1,"idle":850.0,"redline":3900.0,"peak":2350.0},
	{"forward": [6.2,3.8,2.5,1.65,1.16,0.85], "reverse":5.7,"final":4.55,"idle":750.0,"redline":3000.0,"peak":1550.0},
	{"forward": [8.0,5.0,3.25,2.1,1.4,1.0], "reverse":7.1,"final":4.3,"idle":720.0,"redline":2700.0,"peak":1400.0},
]
const MIN_SHIFT_SECONDS: float=0.60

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
