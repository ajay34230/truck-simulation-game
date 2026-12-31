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

## yard = how far the yard of a mission's place reaches from the middle of the road, with the
## sign of its side; the whole yard counts. 0 = the zone lies on the road itself.
## Why the truck cannot be served here, or "". Backing in is as good as driving in.
static func blocked(s: float, spot: float, lateral: float, speed: float, heading: float, branch: int, rolled: bool, yard: float = 0.0) -> String:
	if rolled: return "rolled"
	if branch != 0 or absf(s-spot) > HALF_LENGTH: return "away"
	if absf(speed) > STILL: return "moving"
	if (absf(lateral) > HALF_WIDTH if yard == 0.0 else (lateral*signf(yard) < -HALF_WIDTH or lateral*signf(yard) > absf(yard))): return "side"
	return "crooked" if absf(cos(heading)) < 0.80 else ""

## A job's places in driving order, each with its share of the goods. A job without
## "stops" is one delivery at its distance. A stop is {name, s, action, items}: action
## "deliver" (default) or "collect"; items left out share what is left evenly.
static func stops(job: Dictionary, count: int) -> Array:
	var raw: Array = job.get("stops",[])
	if raw.is_empty(): return [{"name":str(job.get("name","")),"s":float(job.get("distance",0.0)),"items":count,"action":"deliver"}]
	var out: Array = []
	for place: Dictionary in raw: out.append({"name":str(place.get("name","")),"s":float(place.s),"items":int(place.get("items",-1)),"action":"collect" if str(place.get("action","")) == "collect" else "deliver"})
	for what: String in ["collect","deliver"]:
		var left: int = count
		var open: Array = []
		for place: Dictionary in out:
			if place.action != what: continue
			if int(place.items) >= 0: place.items = mini(int(place.items),left); left -= int(place.items)
			else: open.append(place)
		for i in open.size():
			open[i].items = ceili(float(left)/float(open.size()-i)); left -= int(open[i].items)
	return out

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

## The player does not want to watch: the job is finished with the next step.
func skip() -> void:
	if busy(): done = total

func cancel() -> void:
	kind = ""; done = 0.0; items = 0
