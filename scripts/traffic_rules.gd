class_name TrafficRules
extends RefCounted
## Speed limits, signals and the small fines for breaking them. No nodes.
const LIMIT: Dictionary = {"city":50.0,"village":50.0,"open":80.0} # km/h
const ROUGH_LIMIT: float = 60.0
const FINE: Dictionary = {"speed":30,"signal":40,"crash":50}
const TEXT: Dictionary = {"speed":"Too fast","signal":"Red light","crash":"Hit a vehicle"}
const TOLERANCE: float = 8.0 # km/h over the limit that nobody minds
const WARNED: float = 4.0 # seconds between the warning and the fine
const PAUSE: float = 25.0 # seconds until the same rule can cost again

# Signal: main road green 0-14, amber 14-17, red 17-28. The side road goes while the main road waits.
const CYCLE: float = 28.0

var _over: float = 0.0
var _wait: Dictionary = {}

static func limit(area: String, paved: bool) -> float:
	var most: float = float(LIMIT.get(area,80.0))
	return most if paved else minf(most,ROUGH_LIMIT)

## "green", "amber" or "red". Every junction has its own moment, so they don't switch together.
static func light(time: float, s: float, side_road: bool) -> String:
	var t: float = fposmod(time+s*0.13,CYCLE)
	if side_road: return "green" if t>=18.5 and t<24.0 else ("amber" if t>=24.0 and t<26.5 else "red")
	return "green" if t<14.0 else ("amber" if t<17.0 else "red")

func reset() -> void:
	_over = 0.0; _wait.clear()

func step(dt: float) -> void:
	for what: String in _wait.keys(): _wait[what] = float(_wait[what])-dt

## Returns "warn" once when the truck gets too fast, "fine" when it stays too fast.
func speed(dt: float, kmh: float, most: float) -> String:
	if absf(kmh)<=most+TOLERANCE: _over = maxf(0.0,_over-dt*2.0); return ""
	if float(_wait.get("speed",0.0))>0.0: return ""
	var before: float = _over
	_over += dt
	if before==0.0: return "warn"
	if _over<WARNED: return ""
	_over = 0.0
	return "fine" if broken("speed") else ""

## True when this counts now, false while the last one is still fresh.
func broken(what: String) -> bool:
	if float(_wait.get(what,0.0))>0.0: return false
	_wait[what] = PAUSE
	return true
