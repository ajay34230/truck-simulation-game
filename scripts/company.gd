class_name Company
extends RefCounted
## Hired drivers. A driver takes one of the player's other trucks and does jobs with it while the
## player drives: their clock runs only during the player's own driving, so nothing depends on the
## phone's date and nothing has to run in the background. Works on the career's numbers only.

const Missions = preload("res://scripts/missions.gd")
const OPEN_LEVEL: int = 3
const NAMES: Array[String] = ["Ramesh","Gurpreet","Anil","Lakshmi","Salim","Joseph","Meena","Tenzin","Kiran","Harpal","Devi","Arjun"]
## price once, share of the job's pay that comes to the player, damage points a trip
const SKILLS: Array = [
	{"name":"New driver","price":1200,"share":0.30,"wear":3.0},
	{"name":"Good driver","price":2600,"share":0.36,"wear":2.0},
	{"name":"Expert driver","price":4800,"share":0.42,"wear":1.2}
]
const WORN_OUT: float = 60.0 # damage at which a driver waits for a repair
const PACE: float = 10.5 # m/s on average, and:
const STOP_SECONDS: float = 75.0

static func open(economy: Object) -> bool: return economy.level()>=OPEN_LEVEL and economy.owned.count(true)>=2

## Why a driver cannot be hired for this truck now, or "".
static func refuse(economy: Object, truck: int, skill: int) -> String:
	if skill<0 or skill>=SKILLS.size() or truck<0 or truck>=economy.owned.size() or not economy.owned[truck]: return "Buy this truck first."
	if not open(economy): return "Drivers come from level %d, when you own two trucks."%OPEN_LEVEL
	if not economy.drivers[truck].is_empty(): return "This truck has a driver."
	if truck==economy.selected_truck: return "You drive this truck yourself."
	if economy.coins<int(SKILLS[skill].price): return "Not enough coins"
	return ""

static func hire(economy: Object, truck: int, skill: int, rng: RandomNumberGenerator) -> bool:
	if not refuse(economy,truck,skill).is_empty(): return false
	var taken: Array = economy.drivers.map(func(d: Dictionary) -> String: return str(d.get("name","")))
	var free: Array = NAMES.filter(func(n: String) -> bool: return not taken.has(n))
	economy._spend(int(SKILLS[skill].price))
	economy.drivers[truck] = {"name":str(free[rng.randi_range(0,free.size()-1)]),"skill":skill,"trips":0,"earned":0,"trip":{}}
	economy.save_progress(); return true

static func dismiss(economy: Object, truck: int) -> bool:
	if truck<0 or truck>=economy.drivers.size() or economy.drivers[truck].is_empty(): return false
	economy.drivers[truck] = {}; economy.save_progress(); return true

## A new job for the driver's truck: a real one from the same maker, only its numbers are kept.
static func _new_trip(economy: Object, truck: int, rng: RandomNumberGenerator) -> Dictionary:
	var mine: Array = economy.garage(true).filter(func(g: Dictionary) -> bool: return int(g.truck)==truck)
	for tries in 6:
		var job: Dictionary = Missions.make(rng.randi_range(0,9),{"level":economy.level(),"trucks":mine,"recent":[]},rng,false,true)
		if job.is_empty(): continue
		return {"name":str(job.name),"region":int(job.region),"kg":float(job.cargo_kg),"pay":int(job.reward),"seconds":float(job.distance)/PACE+STOP_SECONDS*float(1+job.stops.size()),"done":0.0}
	return {}

## The player drove this many seconds. Returns the jobs that were finished: {"name","coins","job"}.
static func work(economy: Object, seconds: float, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in economy.drivers.size():
		var d: Dictionary = economy.drivers[i]
		if d.is_empty() or i==economy.selected_truck or float(economy.truck_damage[i])>=WORN_OUT: continue
		if d.trip.is_empty(): d.trip = _new_trip(economy,i,rng)
		if d.trip.is_empty(): continue
		d.trip.done = float(d.trip.done)+seconds
		if float(d.trip.done)<float(d.trip.seconds): continue
		var skill: Dictionary = SKILLS[int(d.skill)]; var coins: int = roundi(float(d.trip.pay)*float(skill.share)/5.0)*5
		economy.truck_damage[i] = minf(100.0,float(economy.truck_damage[i])+float(skill.wear))
		d.trips = int(d.trips)+1; d.earned = int(d.earned)+coins
		out.append({"name":str(d.name),"coins":coins,"job":str(d.trip.name)}); d.trip = {}
		economy.give_coins(coins)
	return out

## For the page: one row per owned truck.
static func rows(economy: Object) -> Array:
	var out: Array = []
	for i in economy.owned.size():
		if not economy.owned[i]: continue
		var d: Dictionary = economy.drivers[i]
		var row: Dictionary = {"truck":i,"name":str(economy.TRUCKS[i].name),"yours":i==economy.selected_truck,"worn":float(economy.truck_damage[i])>=WORN_OUT}
		if not d.is_empty():
			row.driver = str(d.name); row.skill = str(SKILLS[int(d.skill)].name); row.trips = int(d.trips); row.earned = int(d.earned); row.job = str(d.trip.get("name","")); row.share = clampf(float(d.trip.get("done",0.0))/maxf(1.0,float(d.trip.get("seconds",1.0))),0.0,1.0)
		out.append(row)
	return out

## Checks one saved driver; {} when anything is wrong.
static func valid(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not NAMES.has(raw.get("name","")): return {}
	for key: String in ["skill","trips","earned"]: if not (raw.get(key,null) is int or raw.get(key,null) is float) or not is_finite(float(raw[key])) or float(raw[key])<0.0 or float(raw[key])>1.0e9: return {}
	if int(raw.skill)>=SKILLS.size(): return {}
	var out: Dictionary = {"name":str(raw.name),"skill":int(raw.skill),"trips":int(raw.trips),"earned":int(raw.earned),"trip":{}}
	var trip: Variant = raw.get("trip",{})
	if trip is Dictionary and trip.get("name","") is String and str(trip.get("name","")).length() in range(1,120):
		for key: String in ["region","kg","pay","seconds","done"]: if not (trip.get(key,null) is int or trip.get(key,null) is float) or not is_finite(float(trip[key])) or float(trip[key])<0.0: return out
		if float(trip.pay)<=20000.0 and float(trip.seconds)>=60.0: out.trip = {"name":str(trip.name),"region":clampi(int(trip.region),0,9),"kg":float(trip.kg),"pay":int(trip.pay),"seconds":float(trip.seconds),"done":float(trip.done)}
	return out
