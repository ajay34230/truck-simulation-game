extends RefCounted
## Automatic graphics (G05). Watches the time per frame against the player's own FPS limit and
## says how much to leave out. It is a speed trick only: weather, grip, warnings and pay never see it.
## The owner's order: clouds, weather, roadside, road, truck, and the cabin last.
##   1 the moving clouds fade out   2 half the rain, snow or dust   3 shadows and small plants
##   4 far detail and sharpness   5, 6 view closes in behind fog   7, 8 fewer vehicles
const CLOUDS: int = 1
const WEATHER: int = 2
const SHADOWS: int = 3
const DETAIL: int = 4
const FOG: int = 5
const LAST: int = 8
const TRAFFIC: Array[float] = [1.0,1.0,1.0,1.0,1.0,1.0,1.0,0.6,0.3]
const WINDOW: float = 3.0 # seconds that are judged together
const SETTLE: float = 1.5 # not measured after a change, the change itself costs time
const SLOW: float = 1.15
const GOOD: float = 1.05
const FIRST_WAIT: float = 20.0
const LONGEST_WAIT: float = 160.0

var level: int = 0
var _spent: float = 0.0
var _frames: int = 0
var _hold: float = SETTLE
var _good: float = 0.0
var _wait: float = FIRST_WAIT
var _since_raise: float = 1000.0

## A new choice by the player starts again with everything that choice shows.
func reset() -> void:
	level = 0; _wait = FIRST_WAIT; _since_raise = 1000.0; pause()

## Loading, the pause menu and a fresh change are not measured.
func pause(seconds: float = SETTLE) -> void:
	_spent = 0.0; _frames = 0; _good = 0.0; _hold = seconds

## One drawn frame. Returns true when the level changed.
func frame(ms: float, fps_limit: float) -> bool:
	if ms > 1000.0: pause(); return false
	if _hold > 0.0: _hold -= ms/1000.0; return false
	var wanted: float = 1000.0/maxf(fps_limit,1.0)
	_spent += minf(ms,wanted*2.5) # one long frame counts, but cannot decide alone
	_frames += 1
	if _spent < WINDOW*1000.0: return false
	var share: float = _spent/float(_frames)/wanted
	_spent = 0.0; _frames = 0
	_since_raise += WINDOW
	if share > SLOW:
		_good = 0.0
		if level >= LAST: return false
		# The last raise was too much: wait twice as long before the next try.
		if _since_raise < 30.0: _wait = minf(_wait*2.0,LONGEST_WAIT)
		level += 1; _since_raise = 1000.0; pause()
		return true
	if share > GOOD: _good = 0.0; return false
	_good += WINDOW
	if level == 0 or _good < _wait: return false
	level -= 1; _since_raise = 0.0; pause()
	return true

## How far the player sees, in metres. At steps 5 and 6 it follows the speed: never nearer than
## the truck needs to stop with room to spare, about 200 m at 80 km/h on a dry road.
static func view(at_level: int, speed_mps: float, grip: float, chosen: float) -> float:
	if at_level < FOG: return chosen
	var v: float = absf(speed_mps)
	var need: float = maxf(110.0,60.0+v*1.5+v*v/(4.4*clampf(grip,0.3,1.0)))
	return minf(chosen,need*(1.8 if at_level == FOG else 1.0))
