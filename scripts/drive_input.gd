class_name DriveInput
extends RefCounted
## Turns the two pedals plus the D / N / R choice into the throttle, brake and
## handbrake values that truck.step() already understands. The truck itself
## treats "brake at a standstill" as reverse, so that is what R sends.
const STOPPED: float = 0.12
const MAX_CHANGE_SPEED: float = 1.0

static func pedals(mode: String, gas: float, brake: float, speed_mps: float, handbrake: bool) -> Dictionary:
	if brake > 0.055:
		# The brake pedal only ever slows the truck, then holds it.
		if speed_mps > STOPPED: return {"throttle":0.0,"brake":brake,"handbrake":handbrake}
		if speed_mps < -STOPPED: return {"throttle":brake,"brake":0.0,"handbrake":handbrake}
		return {"throttle":0.0,"brake":0.0,"handbrake":true}
	match mode:
		"R": return {"throttle":0.0,"brake":gas,"handbrake":handbrake}
		"N": return {"throttle":0.0,"brake":0.0,"handbrake":handbrake}
	return {"throttle":gas,"brake":0.0,"handbrake":handbrake}

## A real gearbox does not go from D to R while the truck is rolling.
static func can_change(target: String, speed_mps: float) -> bool:
	if target == "R": return speed_mps < MAX_CHANGE_SPEED
	if target == "D": return speed_mps > -MAX_CHANGE_SPEED
	return true
