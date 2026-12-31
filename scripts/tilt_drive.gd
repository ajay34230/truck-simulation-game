class_name TiltDrive
extends RefCounted
## Driving by tilting the phone: like a wheel for steering, forward for gas, towards the driver
## for the brake. The gyroscope follows the hand at once and the pull of the earth keeps it true,
## so it is quick and still steady on a shaking sensor. Works without a gyroscope too.
## The way the phone is held when a trip starts is the middle; centre() sets it again.

const STEER_FULL: float = 34.0 # degrees from the middle to full lock at strength 100%
const GAS_FULL: float = 20.0
const BRAKE_FULL: float = 18.0
const CENTRE_SECONDS: float = 0.5

var steer: float = 0.0
var gas: float = 0.0
var brake: float = 0.0

var _strength: float = 1.0
var _pedals_strength: float = 1.0
var _smooth: float = 0.4
var _still: float = 2.5
var _pedals: bool = true

var _pull: Vector3 = Vector3.ZERO # the direction of the ground as the phone feels it, length 1
var _raw: Vector3 = Vector3.ZERO
var _flipped: bool = false
var _agree: float = 0.0 # above 0: the gyroscope tells the same story as the pull
var _middle: float = 40.0
var _centre_left: float = CENTRE_SECONDS
var _centre_sum: float = 0.0
var _centre_time: float = 0.0
var turned_over: bool = false # the picture was turned in this step

func setup(settings: Dictionary) -> void:
	_strength = clampf(float(settings.get("tilt_sensitivity",1.0)),0.3,3.0)
	_pedals_strength = clampf(float(settings.get("tilt_pedal_sensitivity",1.0)),0.3,3.0)
	_smooth = clampf(float(settings.get("tilt_smooth",0.4)),0.0,1.0)
	_still = clampf(float(settings.get("tilt_still",2.5)),0.5,10.0)
	_pedals = bool(settings.get("tilt_pedals",true))

## Takes the present hold as the middle, over half a second.
func centre() -> void:
	_centre_left = CENTRE_SECONDS; _centre_sum = 0.0; _centre_time = 0.0; steer = 0.0; gas = 0.0; brake = 0.0

func let_go() -> void: steer = 0.0; gas = 0.0; brake = 0.0

func trusts_gyro() -> bool: return _agree > 0.15

## Degrees: 0 the phone stands upright, 90 it lies flat with the screen up.
func lean() -> float: return rad_to_deg(atan2(-_pull.z,-_pull.y))

## Turning a phone from one sideways position to the other does not always reach the engine's
## sensor code, so the readings can arrive upside down. "Down" must point to the bottom of the
## picture. Between the two marks the last answer stays, so a phone lying flat is steady.
func _upright(pull: Vector3) -> void:
	var down: float = -pull.y/pull.length(); var was: bool = _flipped
	if down < -0.35: _flipped = true
	elif down > 0.35: _flipped = false
	turned_over = was != _flipped
	if turned_over: _pull = Vector3.ZERO; _raw = Vector3.ZERO; let_go()

## One reading: the pull (accelerometer or gravity sensor), the turning speed in radians a
## second (zero without a gyroscope). False when the phone has no such sensor.
func step(pull: Vector3, spin: Vector3, dt: float) -> bool:
	if pull.length() < 1.0 or dt <= 0.0: let_go(); return false
	_upright(pull)
	if _flipped: pull = Vector3(-pull.x,-pull.y,pull.z); spin = Vector3(-spin.x,-spin.y,spin.z)
	var now: Vector3 = pull.normalized()
	if _pull == Vector3.ZERO: _pull = now; _raw = now
	# Does the gyroscope agree with the pull? Its signs differ between phones, so ask, don't trust.
	var turn: Vector3 = _raw.cross(spin)*dt; var seen: Vector3 = now-_raw
	if turn.length() > 0.012 and seen.length() > 0.004:
		_agree = clampf(_agree+(0.12 if turn.dot(seen) > 0.25*turn.length()*seen.length() else (-0.12 if turn.dot(seen) < 0.0 else 0.0)),-0.6,1.0)
	_raw = now
	var follow: float = lerpf(0.09,0.26,_smooth)
	if trusts_gyro() and spin != Vector3.ZERO: _pull += _pull.cross(spin)*dt; follow = 0.45
	# A bump or a jerk is not the ground's pull: count such readings less.
	var honest: float = 1.0/(1.0+absf(pull.length()-9.81)*0.6)
	_pull = _pull.lerp(now,1.0-exp(-dt*honest/follow)).normalized()
	var held: float = lean()
	if _centre_left > 0.0:
		_centre_left -= dt; _centre_sum += held*dt; _centre_time += dt
		if _centre_left <= 0.0: _middle = clampf(_centre_sum/_centre_time,5.0,78.0)
		return true
	# Held flatter, the same turn of the hands moves the pull less: put that back.
	var side: float = rad_to_deg(asin(clampf(_pull.x/maxf(0.45,cos(deg_to_rad(held))),-1.0,1.0)))
	var to_steer: float = signf(side)*_curve(absf(side),_still,STEER_FULL/_strength,1.3)
	var off: float = wrapf(held-_middle,-180.0,180.0); var pedal_still: float = _still*1.4
	var to_gas: float = _curve(off,pedal_still,GAS_FULL/_pedals_strength,1.15) if _pedals else 0.0
	var to_brake: float = _curve(-off,pedal_still,BRAKE_FULL/_pedals_strength,1.15) if _pedals else 0.0
	steer = _ease(steer,to_steer,dt); gas = _ease(gas,to_gas,dt); brake = _ease(brake,to_brake,dt)
	return true

## Nothing inside the still zone, then slowly at first and full at the end.
static func _curve(angle: float, still: float, full: float, power: float) -> float:
	return pow(clampf((angle-still)/maxf(3.0,full-still),0.0,1.0),power)

## Small moves glide, big ones go fast. It never jumps.
func _ease(now: float, goal: float, dt: float) -> float:
	var seconds: float = lerpf(0.03,0.50,_smooth)/(1.0+absf(goal-now)*7.0)
	var next: float = lerpf(now,goal,1.0-exp(-dt/seconds))
	return goal if absf(goal-next) < 0.004 else next
