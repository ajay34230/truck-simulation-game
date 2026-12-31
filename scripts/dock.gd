class_name DeliveryDock
extends RefCounted
## Loading, inspection and unloading as one timed job. Pure rules, no nodes: main.gd asks
## where the truck stands, moves the weight and pays. Nothing counts until a job is finished.
const HALF_LENGTH: float = 16.0
const HALF_WIDTH: float = 2.0
const STILL: float = 0.6 # m/s
const INSPECT_SECONDS: float = 2.5
var kind: String = "" # "", "load", "inspect" or "unload"
var items: int = 0
var total: float = 0.0
var done: float = 0.0

## Why the truck cannot be served here, or "". Backing in is as good as driving in.
static func blocked(s: float, spot: float, lateral: float, speed: float, heading: float, branch: int, rolled: bool) -> String:
	if rolled: return "rolled"
	if branch != 0 or absf(s-spot) > HALF_LENGTH: return "away"
	if absf(speed) > STILL: return "moving"
	if absf(lateral) > HALF_WIDTH: return "side"
	return "crooked" if absf(cos(heading)) < 0.80 else ""

static func seconds(what: String, count: int, kg: float) -> float:
	if what == "inspect": return INSPECT_SECONDS
	return clampf(4.0+float(count)*0.03+kg/1000.0,4.0,14.0)*(0.8 if what == "unload" else 1.0)

func begin(what: String, count: int, kg: float) -> void:
	kind = what; items = maxi(0,count); done = 0.0; total = seconds(what,items,kg)

func busy() -> bool: return kind != ""
func share() -> float: return clampf(done/maxf(0.01,total),0.0,1.0) if busy() or done > 0.0 else 0.0
func moved() -> int: return int(floorf(share()*float(items)+0.0001))

## Returns the job that has just finished, or "".
func step(dt: float) -> String:
	if not busy(): return ""
	done += maxf(0.0,dt)
	if done < total: return ""
	var finished: String = kind
	done = total; kind = ""
	return finished

func cancel() -> void:
	kind = ""; done = 0.0; items = 0
