class_name TripRules
extends RefCounted
## Rules of a trip that Ajay picked in his form: a time limit only on fast jobs, roadside help
## for coins, a random time of day, and easy or real driving. Pure functions, no nodes.

# --- Fast jobs. A job is fast only when it says so: {"fast":true}, with "time_limit_s" if wanted.
const FAST_SPEED: float = 10.0 # m/s on average, 36 km/h
const FAST_START: float = 90.0 # seconds to load and set off
const LATE_MOST: float = 0.40 # share of the pay that can be lost

## Seconds, or 0 when the job has no limit.
static func time_limit(job: Dictionary) -> float:
	if not bool(job.get("fast",false)): return 0.0
	var given: float = float(job.get("time_limit_s",0.0))
	return given if is_finite(given) and given > 0.0 else FAST_START+float(job.get("distance",0.0))/FAST_SPEED

## 1 in time. One percent of extra time costs one percent of the pay, up to LATE_MOST.
static func late_factor(job: Dictionary, elapsed: float) -> float:
	var limit: float = time_limit(job)
	if limit <= 0.0 or not is_finite(elapsed) or elapsed <= limit: return 1.0
	return 1.0-minf(LATE_MOST,elapsed/limit-1.0)

## For the driving screen, "" when the job has no limit.
static func time_text(job: Dictionary, elapsed: float) -> String:
	var limit: float = time_limit(job)
	if limit <= 0.0: return ""
	var left: int = ceili(limit-elapsed)
	return "Time left %d:%02d" % [left/60,left%60] if left >= 0 else "Late by %d:%02d" % [-left/60,-left%60]

# --- Roadside help. The trip goes on; the help costs coins and some minutes.
const HELP_FUEL: float = 30.0 # % in the tank afterwards
const HELP_DAMAGE: float = 70.0 # % damage left: enough to reach a garage, not a repair
const HELP_SECONDS: float = 180.0
const HELP_PRICE: Dictionary = {"fuel":90,"repair":160}

## "fuel", "repair" or "". The truck has to stand still first.
static func help_needed(fuel: float, damage: float, speed: float) -> String:
	if absf(speed) > 0.5: return ""
	if damage >= 100.0: return "repair"
	return "fuel" if fuel <= 0.0 else ""

static func help_price(kind: String, truck_price: float, paid_trip: bool) -> int:
	if not paid_trip or not HELP_PRICE.has(kind): return 0 # Quick play costs nothing and pays nothing
	return int(HELP_PRICE[kind])+roundi(truck_price*(0.05 if kind == "repair" else 0.01))

# --- Day and night: 0 day, 1 morning, 2 evening, 3 night. The trip's own id decides, so a
# saved trip comes back at the same hour.
static func time_of_day(journey_id: String) -> int:
	if journey_id.is_empty(): return 0
	var roll: int = absi(hash("hour "+journey_id))%100
	return 0 if roll < 40 else (1 if roll < 60 else (2 if roll < 80 else 3))

# --- Easy driving. Real is the plain simulation.
const EASY_PAY: float = 0.90
const EASY_ENGINE: float = 1.12
const EASY_BRAKES: float = 1.20
const EASY_USE: float = 0.5 # heat and wear

## Slippery ground is less slippery; good roads stay as they are.
static func easy_grip(grip: float) -> float:
	return grip if grip >= 0.9 else lerpf(grip,0.9,0.4)

## Most steering that still keeps the wheels down at this speed (1 = full lock, 0.52 rad).
static func easy_steer(speed: float, wheelbase: float, track: float, height: float, grip: float) -> float:
	if absf(speed) < 3.0: return 1.0
	var side: float = minf(track*0.5/maxf(0.4,height)*0.55,grip*0.75)*9.81
	return clampf(atan(side*wheelbase/(speed*speed))/0.52,0.03,1.0)
