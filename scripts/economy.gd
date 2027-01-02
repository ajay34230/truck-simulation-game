extends RefCounted
class_name MountainEconomy
## Versioned offline career state. Existing all-component upgrade API is retained
## for v0.1 compatibility; the new garage uses independent component levels.

const SAVE_PATH := "user://mountain_progress.cfg"
const TEST_PATH := "user://mountain_progress_test.cfg"
const SAVE_VERSION := 2
const MAX_LEVEL := 5
const HISTORY_LIMIT := 80
const DONE_LIMIT := 12
const MAX_TRIP := 80000.0 # m, longer than any mission
const MAX_COINS := 1000000000
const WearTruck=preload("res://scripts/truck.gd")
const Parts=preload("res://scripts/part_service.gd")
const Rules=preload("res://scripts/trip_rules.gd")
const CONTAINER_SHARE := 0.08
const COMPONENTS: Array[String] = ["engine", "brakes", "suspension", "tyres", "fuel", "cargo_capacity", "durability"]
const COMPONENT_NAMES := {"engine":"Engine", "brakes":"Brakes", "suspension":"Suspension", "tyres":"Tyres", "fuel":"Fuel capacity", "cargo_capacity":"Cargo capacity", "durability":"Durability"}
const COMPONENT_BASE_PRICE := {"engine":180,"brakes":130,"suspension":140,"tyres":120,"fuel":100,"cargo_capacity":160,"durability":140}
const COLORS: Array[String] = ["#e6ab53", "#5289af", "#b86c51", "#587b63", "#d7d8d0", "#454b54", "#8d4957", "#d0a44d", "#6b79aa"]
const Fleet=preload("res://scripts/fleet.gd")
const Jobs=preload("res://scripts/missions.gd")
const TRUCKS := Fleet.TRUCKS
const CONTRACTS := [
	{"name":"Pine Village Supplies", "description":"Food supplies · local hillside delivery", "cargo":"Food supplies", "cargo_kg":350, "distance_km":2.5, "distance":2500.0, "reward":400, "difficulty":1},
	{"name":"Ridge Clinic", "description":"Medical supplies · switchback climb", "cargo":"Medical supplies", "cargo_kg":500, "distance_km":5.8, "distance":5800.0, "reward":850, "difficulty":2},
	{"name":"Summit Depot", "description":"Construction materials · complete mountain route", "cargo":"Construction materials", "cargo_kg":2200, "distance_km":10.0, "distance":10000.0, "reward":1800, "difficulty":3},
	{"name":"Heavy Summit Freight", "description":"Industrial machinery · heavy-duty delivery", "cargo":"Industrial machinery", "cargo_kg":4800, "distance_km":10.0, "distance":10000.0, "reward":2850, "difficulty":3},
	{"name":"Dune Oasis Supplies", "description":"Desert · shifting sand and exposed crossings", "cargo":"Food supplies", "cargo_kg":450, "distance_km":8.0, "distance":8000.0, "reward":1250, "difficulty":2, "region":1},
	{"name":"Metro Market Delivery", "description":"City · traffic and narrow urban turns", "cargo":"Vegetables and fruits", "cargo_kg":350, "distance_km":5.0, "distance":5000.0, "reward":750, "difficulty":2, "region":2},
	{"name":"Forest Ranger Station", "description":"Forest · muddy bends and wooden bridges", "cargo":"Medical supplies", "cargo_kg":400, "distance_km":7.0, "distance":7000.0, "reward":1150, "difficulty":3, "region":3},
	{"name":"Snow Pass Rescue Supplies", "description":"Snow mountains · poor traction and steep slopes", "cargo":"Food supplies", "cargo_kg":500, "distance_km":8.0, "distance":8000.0, "reward":1450, "difficulty":3, "region":4},
	{"name":"Village Farm Transfer", "description":"Rural · tight village streets and irrigation crossings", "cargo":"Agricultural products", "cargo_kg":450, "distance_km":6.0, "distance":6000.0, "reward":900, "difficulty":2, "region":5},
	{"name":"Coastal Harbour Shipment", "description":"Coastal · steep cliffside road and sea bridge", "cargo":"Furniture", "cargo_kg":500, "distance_km":8.0, "distance":8000.0, "reward":1300, "difficulty":3, "region":6},
	{"name":"Canyon Relief Freight", "description":"Rocky canyon · sharp rocky turns and gorge crossings", "cargo":"Medical supplies", "cargo_kg":450, "distance_km":7.0, "distance":7000.0, "reward":1250, "difficulty":3, "region":7},
	{"name":"Factory Supply Run", "description":"Industrial · warehouses, truck traffic and work zones", "cargo":"Industrial components", "cargo_kg":500, "distance_km":5.0, "distance":5000.0, "reward":800, "difficulty":2, "region":8},
	{"name":"Tropical Hill Produce", "description":"Tropical hills · slippery slopes and river bridges", "cargo":"Vegetables and fruits", "cargo_kg":500, "distance_km":9.0, "distance":9000.0, "reward":1500, "difficulty":3, "region":9}
]
const MILESTONES := [
	{"id":"first_delivery","name":"First Delivery","description":"Complete your first contract"},
	{"id":"clean_delivery","name":"Careful Driver","description":"Deliver a load in pristine condition"},
	{"id":"mountain_complete","name":"Mountain Conqueror","description":"Complete the full 10 km mountain route"},
	{"id":"second_truck","name":"Fleet Builder","description":"Own two trucks"},
	{"id":"full_fleet","name":"Mountain Fleet","description":"Own three trucks"},
	{"id":"distance_25k","name":"Long-Hauler","description":"Deliver cargo over a cumulative 25 km"},
	{"id":"deliveries_10","name":"Reliable Carrier","description":"Complete ten contracts"},
	{"id":"heavy_freight","name":"Heavy Freight","description":"Complete Heavy Summit Freight"},
	{"id":"level_5","name":"Mountain Veteran","description":"Reach career level 5"},
	{"id":"component_max","name":"Fine-Tuned","description":"Max out a truck component"},
	{"id":"coins_5000","name":"Road Entrepreneur","description":"Earn 5,000 cumulative delivery coins"}
]

var coins: int = 400
var save_path: String = SAVE_PATH
var truck_fuel: Array = _fill(100.0) # % left in the tank after the last trip
var owed: int = 0 # roadside help that the purse could not cover
# One entry per truck in Fleet.TRUCKS. Saves from before a truck existed are shorter.
var owned: Array = _fill(false,true)
var upgrades: Array = _fill(0) # legacy all-component baseline
var component_upgrades: Array = _fill({}) # bonus levels atop each baseline
var truck_colors: Array = TRUCKS.map(func(t: Dictionary) -> String: return str(t.color))
var truck_damage: Array = _fill(0.0)
var truck_wear: Array = _fill({})
var truck_dirt: Array = _fill(0.0) # 0 clean to 1, only looks
var upgrade_investments: Array = _fill(0)
var bodies: Array = _fill([]) # extra bodies bought for each truck
var extras: Array = _first_looks() # what is on each truck, by part, see Fleet.EXTRAS
var extras_owned: Array = [] # "part/id"
var drivers: Array = _fill({}) # hired driver of each truck, see Company
var fitted: Array = TRUCKS.map(func(t: Dictionary) -> String: return str(t.body))
var story: int = 0 # chapters told, see story.gd
var service_stamps: Array = _fill({}) # last order of each truck at a service centre: trip, count
var hold_saves: bool = false # several changes, one save
var recent_pairs: Array = [] # places the last missions ran between, newest first
var done_jobs: Array = [] # finished missions, newest first: quick play makes shorter ones like them
var completed: int = 0
var selected_truck: int = 0
var selected_contract: int = 0
var xp: int = 0
var best_distance: float = 0.0
var history: Array = []
var achievements: Array = []
var completed_journeys: Dictionary = {}
var stats: Dictionary = _default_stats()

var quality: int = 1
var control_size: int = 1
var control_opacity: int = 0
var steering_sensitivity: int = 1
var difficulty: int = 1
var fuel_sim: bool = true
var vehicle_damage: bool = true
var cargo_damage: bool = true
var traffic_density: int = 1
var steering_assist: bool = true

## A list with one value for every truck; first = another value for the truck everybody owns.
static func _fill(value: Variant, first: Variant = null) -> Array:
	var out: Array = []
	for i in TRUCKS.size(): out.append(value.duplicate() if value is Dictionary or value is Array else value)
	if first != null: out[0] = first
	return out

static func _default_stats() -> Dictionary:
	return {
		"total_distance_m":0.0, "total_cargo_kg":0.0, "total_earned":0,
		"total_time_s":0.0, "deliveries_completed":0, "clean_deliveries":0,
		"total_purchased":0, "total_sold":0, "total_repairs":0, "total_spent":0,
		"max_reward":0, "best_distance":0.0, "total_fines":0, "extra_coins":0
	}

static func _num(v: Variant, fallback: float, lo: float, hi: float) -> float:
	if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
		return fallback
	var n: float = float(v)
	return clampf(n, lo, hi) if is_finite(n) else fallback

static func _bool(v: Variant, fallback: bool) -> bool:
	return bool(v) if typeof(v) == TYPE_BOOL else fallback

static func valid_journey_id(id: String) -> bool:
	if id.length() < 8 or id.length() > 96:
		return false
	for c in id:
		var code: int = c.unicode_at(0)
		if not ((code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or c in ["-", "_", ":"]):
			return false
	return true

static func _normalized_color(v: Variant) -> String:
	var hex: String = ""
	if typeof(v) == TYPE_COLOR:
		hex = "#" + Color(v).to_html(false)
	elif typeof(v) == TYPE_STRING:
		hex = str(v).strip_edges().to_lower()
	if hex.length() != 7 or not hex.begins_with("#"):
		return ""
	for c in hex.substr(1):
		if not c in "0123456789abcdef":
			return ""
	return hex

func _valid_truck(i: int) -> bool:
	return i >= 0 and i < TRUCKS.size()

func _valid_contract(i: int) -> bool:
	return i >= 0 and i < CONTRACTS.size()

func load_progress() -> void:
	var f := ConfigFile.new()
	if not FileAccess.file_exists(save_path) or f.load(save_path) != OK:
		return
	coins = int(_num(f.get_value("progress","coins",coins),400,0,MAX_COINS))
	owed = int(_num(f.get_value("progress","owed",0),0,0,MAX_COINS))
	var lists: Dictionary = {}
	for key: String in ["owned","upgrades"]: lists[key] = f.get_value("progress",key,[])
	for key: String in ["component_upgrades","truck_colors","truck_damage","truck_wear","truck_dirt","upgrade_investments","bodies","fitted","truck_fuel","extras","drivers","service_stamps"]: lists[key] = f.get_value("career",key,[])
	_empty_garage()
	var had: Variant = f.get_value("career","extras_owned",[])
	if had is Array:
		for one: Variant in had: if one is String and one.count("/")==1 and Fleet.extra_price(one.get_slice("/",0),one.get_slice("/",1))>0 and not extras_owned.has(one): extras_owned.append(one)
	for key: String in lists:
		if not lists[key] is Array: lists[key] = []
	var at := func(key: String, i: int, fallback: Variant) -> Variant: return lists[key][i] if i < lists[key].size() else fallback
	for i in TRUCKS.size():
		owned[i] = i == 0 or _bool(at.call("owned",i,false),false)
		if not owned[i]: continue
		upgrades[i] = int(_num(at.call("upgrades",i,0),0,0,MAX_LEVEL))
		var levels: Variant = at.call("component_upgrades",i,{})
		if levels is Dictionary:
			for c: String in COMPONENTS: component_upgrades[i][c] = int(_num(levels.get(c,0),0,0,MAX_LEVEL-int(upgrades[i])))
		var worn: Variant = at.call("truck_wear",i,{})
		if worn is Dictionary:
			for k in WearTruck.WEAR_COMPONENTS: truck_wear[i][k] = _num(worn.get(k,0.0),0,0,100)
		var color: String = _normalized_color(at.call("truck_colors",i,""))
		if not color.is_empty(): truck_colors[i] = color
		truck_damage[i] = _num(at.call("truck_damage",i,0.0),0,0,100)
		truck_dirt[i] = _num(at.call("truck_dirt",i,0.0),0,0,1)
		truck_fuel[i] = _num(at.call("truck_fuel",i,100.0),100,0,100)
		upgrade_investments[i] = int(_num(at.call("upgrade_investments",i,0),0,0,MAX_COINS))
		drivers[i] = Company.valid(at.call("drivers",i,{}))
		var look: Variant = at.call("extras",i,{})
		if look is Dictionary:
			for part: String in Fleet.EXTRAS: if look.get(part,"") is String and has_extra(part,str(look.get(part,"")),i): extras[i][part] = str(look[part])
		var stamp: Variant = at.call("service_stamps",i,{})
		if stamp is Dictionary and stamp.get("trip","") is String and valid_journey_id(str(stamp.get("trip",""))): service_stamps[i] = {"trip":str(stamp.trip),"count":int(_num(stamp.get("count",0),0,0,100000))}
		var extra_bodies: Variant = at.call("bodies",i,[])
		if extra_bodies is Array and Fleet.can_change(i):
			for body: Variant in extra_bodies:
				if body is String and Fleet.bodies().has(body) and body != "open" and not bodies[i].has(body): bodies[i].append(body)
		var on: Variant = at.call("fitted",i,"")
		if on is String and has_body(i,on): fitted[i] = on
	completed = int(_num(f.get_value("progress","completed",0),0,0,MAX_COINS))
	selected_truck = int(_num(f.get_value("progress","selected_truck",0),0,0,TRUCKS.size()-1))
	if not owned[selected_truck]: selected_truck = 0
	drivers[selected_truck] = {}
	selected_contract = int(_num(f.get_value("progress","selected_contract",0),0,0,CONTRACTS.size()-1))
	best_distance = _num(f.get_value("progress","best_distance",0.0),0,0,MAX_TRIP)
	# Migrate previous progress without awarding old rewards a second time.
	story = int(_num(f.get_value("career","story",0),0,0,1000))
	xp = int(_num(f.get_value("career","xp",completed*75),completed*75,0,MAX_COINS))
	stats = _default_stats()
	var saved_stats: Variant = f.get_value("career","stats",{})
	if saved_stats is Dictionary:
		for key in stats:
			stats[key] = _num(saved_stats.get(key,stats[key]),float(stats[key]),0,1.0e15)
	stats["deliveries_completed"] = completed
	stats["best_distance"] = best_distance
	history = []
	var saved_history: Variant = f.get_value("career","history",[])
	if saved_history is Array:
		for idx in range(mini(HISTORY_LIMIT, saved_history.size())):
			var item: Variant = saved_history[idx]
			if item is Dictionary:
				var normalized: Dictionary = _validate_history(item)
				if not normalized.is_empty(): history.append(normalized)
	completed_journeys = {}
	var saved_journeys: Variant = f.get_value("career","completed_journeys",{})
	if saved_journeys is Dictionary:
		for key in saved_journeys:
			if key is String and valid_journey_id(key): completed_journeys[key] = true
	recent_pairs = []
	var pairs: Variant = f.get_value("career","recent_pairs",[])
	if pairs is Array:
		for pair: Variant in pairs.slice(0,Jobs.REMEMBER): if pair is String and pair.length() < 40: recent_pairs.append(pair)
	done_jobs = []
	var jobs_done: Variant = f.get_value("career","done_jobs",[])
	if jobs_done is Array:
		for one: Variant in jobs_done.slice(0,DONE_LIMIT):
			if one is Dictionary: done_jobs.append({"type":str(one.get("type","")).left(20),"cargo":str(one.get("cargo","")).left(40),"distance":_num(one.get("distance",0.0),0,0,MAX_TRIP),"kg":_num(one.get("kg",0.0),0,0,15000)})
	achievements = []
	var saved_achievements: Variant = f.get_value("career","achievements",[])
	if saved_achievements is Array:
		for milestone: Dictionary in MILESTONES:
			if milestone.id in saved_achievements: achievements.append(milestone.id)
	quality = int(_num(f.get_value("settings","quality",1),1,0,3))
	control_size = int(_num(f.get_value("settings","control_size",1),1,0,2))
	control_opacity = int(_num(f.get_value("settings","control_opacity",0),0,0,2))
	steering_sensitivity = int(_num(f.get_value("settings","steering_sensitivity",1),1,0,2))
	difficulty = int(_num(f.get_value("settings","difficulty",1),1,0,3))
	traffic_density = int(_num(f.get_value("settings","traffic_density",1),1,0,3))
	fuel_sim = _bool(f.get_value("settings","fuel_sim",true),true)
	vehicle_damage = _bool(f.get_value("settings","vehicle_damage",true),true)
	cargo_damage = _bool(f.get_value("settings","cargo_damage",true),true)
	steering_assist = _bool(f.get_value("settings","steering_assist",true),true)
	_check_achievements()

func save_progress() -> Error:
	if hold_saves: return OK
	var f := ConfigFile.new()
	f.set_value("meta","version",SAVE_VERSION)
	for key in ["coins","owed","owned","upgrades","completed","selected_truck","selected_contract","best_distance"]:
		f.set_value("progress",key,get(key))
	for key in ["component_upgrades","truck_colors","truck_damage","truck_wear","truck_dirt","upgrade_investments","xp","stats","history","achievements","completed_journeys","bodies","fitted","extras","extras_owned","drivers","recent_pairs","done_jobs","truck_fuel","service_stamps","story"]:
		f.set_value("career",key,get(key))
	for key in ["quality","control_size","control_opacity","steering_sensitivity","difficulty","traffic_density","fuel_sim","vehicle_damage","cargo_damage","steering_assist"]:
		f.set_value("settings",key,get(key))
	# Atomic replacement keeps the previous valid progress if the write fails.
	var temp: String = save_path + ".tmp"
	var result: Error = f.save(temp)
	if result != OK: return result
	result = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(save_path))
	if result != OK: DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	return result

## The first few trucks and no others, for tests and pictures.
func own(first: int) -> void:
	for i in TRUCKS.size(): owned[i] = i < maxi(1,first)

func _empty_garage() -> void:
	story = 0; service_stamps = _fill({}); truck_fuel = _fill(100.0); extras = _first_looks(); extras_owned = []; drivers = _fill({})
	owned = _fill(false,true); upgrades = _fill(0); component_upgrades = _fill({}); truck_damage = _fill(0.0); truck_wear = _fill({}); truck_dirt = _fill(0.0); upgrade_investments = _fill(0); bodies = _fill([])
	truck_colors = TRUCKS.map(func(t: Dictionary) -> String: return str(t.color)); fitted = TRUCKS.map(func(t: Dictionary) -> String: return str(t.body))

func reset_career() -> Error:
	_clear_career()
	return save_progress()

func _clear_career() -> void:
	coins = 400
	owed = 0
	_empty_garage(); recent_pairs = []; done_jobs = []
	completed = 0
	selected_truck = 0
	selected_contract = 0
	xp = 0
	best_distance = 0.0
	history = []
	achievements = []
	completed_journeys = {}
	stats = _default_stats()

func can_start(job: Dictionary = {}) -> bool:
	if not _valid_truck(selected_truck) or not owned[selected_truck] or float(truck_damage[selected_truck]) >= 100.0: return false
	if job.is_empty() and not _valid_contract(selected_contract): return false
	var c: Dictionary = CONTRACTS[selected_contract] if job.is_empty() else job
	return capacity(selected_truck) >= int(c.cargo_kg) and Fleet.carries(body(selected_truck),str(c.cargo),str(c.get("body","")))

## The body on the truck now. It decides which goods fit.
func body(i: int) -> String: return str(fitted[i]) if _valid_truck(i) else "open"

func has_body(i: int, name: String) -> bool:
	return _valid_truck(i) and (name == str(TRUCKS[i].body) or bodies[i].has(name))

## The garage as missions.gd reads it: one entry for every truck with every body it has.
func garage(all: bool = false) -> Array:
	var out: Array = []
	for i in TRUCKS.size():
		if not owned[i] or not all and not drivers[i].is_empty(): continue
		var levels: Dictionary = {}
		for c: String in COMPONENTS: levels[c] = float(component_level(i,c))
		for b: String in [str(TRUCKS[i].body)]+bodies[i]:
			var room: float = 1.0 if b == str(TRUCKS[i].body) else float(Fleet.BODIES[b].room)
			out.append({"truck":i,"levels":levels,"body":b,"room":room,"capacity":float(TRUCKS[i].capacity_kg)*room*(1.0+0.10*levels.cargo_capacity)})
	return out

func buy_body(i: int, name: String) -> bool:
	if not _valid_truck(i) or not owned[i] or not Fleet.bodies().has(name) or not Fleet.can_change(i) or has_body(i,name): return false
	var price: int = Fleet.body_price(i,name)
	if coins < price: return false
	_spend(price); bodies[i].append(name); fitted[i] = name
	save_progress()
	return true

static func _first_looks() -> Array:
	var out: Array = []
	for i in TRUCKS.size(): out.append(Fleet.first_look(i))
	return out

## Bought, free, or the painting that this truck came with.
func has_extra(part: String, id: String, truck: int = -1) -> bool: return Fleet.extra_price(part,id)==0 or extras_owned.has(part+"/"+id) or (id!="" and str(Fleet.first_look(truck).get(part,""))==id)

func extra(i: int, part: String) -> String: return str(extras[i].get(part,"plain")) if _valid_truck(i) else "plain"

## Puts a horn, lights, a stripe or a cabin item on a truck and buys it first when it is new.
func fit_extra(i: int, part: String, id: String) -> bool:
	var price: int = Fleet.extra_price(part,id)
	if not _valid_truck(i) or not owned[i] or price < 0: return false
	if not has_extra(part,id,i):
		if coins < price: return false
		_spend(price); extras_owned.append(part+"/"+id)
	extras[i][part] = id; save_progress()
	return true

func fit_body(i: int, name: String) -> bool:
	if not _valid_truck(i) or not owned[i] or not has_body(i,name): return false
	fitted[i] = name; save_progress()
	return true

func component_level(i: int, component: String) -> int:
	if not _valid_truck(i) or not COMPONENTS.has(component): return 0
	return clampi(int(upgrades[i]) + int(component_upgrades[i].get(component,0)),0,MAX_LEVEL)

func capacity(i: int) -> int:
	if not _valid_truck(i): return 0
	return roundi(float(TRUCKS[i].capacity_kg)*body_room(i)*(1.0+0.10*float(component_level(i,"cargo_capacity"))))

## A heavier body than the one the truck was sold with leaves less room for goods.
func body_room(i: int) -> float: return 1.0 if body(i) == str(TRUCKS[i].body) else float(Fleet.BODIES[body(i)].room)

func component_price(i: int, component: String) -> int:
	if not _valid_truck(i) or not COMPONENTS.has(component): return 0
	return roundi(float(int(COMPONENT_BASE_PRICE[component])+component_level(i,component)*110)*[1.0,1.7,2.6][Fleet.frame(i)]/5.0)*5

func truck_catalog() -> Array:
	var result: Array = []
	for i in range(TRUCKS.size()):
		var t: Dictionary = TRUCKS[i].duplicate()
		t.base_capacity_kg = int(TRUCKS[i].capacity_kg)
		t.capacity_kg = capacity(i)
		t.upgrade_price = upgrade_price(i)
		t.owned = bool(owned[i])
		t.body = body(i); t.can_change_body = Fleet.can_change(i); t.body_name = str(Fleet.BODIES[body(i)].name)
		t.bodies = Fleet.bodies().map(func(b: String) -> Dictionary: return {"id":b,"name":str(Fleet.BODIES[b].name),"owned":has_body(i,b),"on":b==body(i),"price":Fleet.body_price(i,b),"kg":roundi(float(TRUCKS[i].capacity_kg)*(1.0 if b==str(TRUCKS[i].body) else float(Fleet.BODIES[b].room)))})
		t.extras = extras[i].duplicate(); t.extras_owned = extras_owned.duplicate()
		for part: String in Fleet.first_look(i): t.extras_owned.append(part+"/"+str(Fleet.first_look(i)[part]))
		t.color = str(truck_colors[i])
		t.colors = COLORS.duplicate()
		t.damage = float(truck_damage[i])
		t.fuel = float(truck_fuel[i]); t.fuel_price = fuel_price(i,float(truck_fuel[i]))
		t.condition = 100.0 - float(truck_damage[i])
		t.wear={}
		t.repair_costs={}
		for key in WearTruck.WEAR_COMPONENTS:
			t.wear[key]=float(truck_wear[i].get(key,0.0))
			t.repair_costs[key]=component_repair_price(i,key)
		t.repair_price = repair_price(i)
		t.resale_price = resale_price(i)
		t.can_sell = i != 0 and bool(owned[i])
		t.components = {}
		t.component_levels = {}
		t.component_prices = {}
		for c: String in COMPONENTS:
			var n: int = component_level(i,c)
			var p: int = component_price(i,c)
			t.components[c] = {"name":COMPONENT_NAMES[c],"level":n,"max_level":MAX_LEVEL,"price":p}
			t.component_levels[c] = n
			t.component_prices[c] = p
		result.append(t)
	return result

## Roadside help is never refused: what the purse can't pay comes off the next pay.
const TANK_LITRES: Array[float] = [60.0,140.0,280.0] # by frame
const LITRE_PRICE: float = 1.1

## Coins to fill the tank from this level.
func fuel_price(i: int, percent: float) -> int:
	return ceili(clampf(100.0-percent,0.0,100.0)/100.0*TANK_LITRES[Fleet.frame(i)]*(1.0+0.10*float(component_level(i,"fuel")))*LITRE_PRICE) if _valid_truck(i) else 0

func record_fuel(i: int, percent: float) -> void:
	if _valid_truck(i) and is_finite(percent): truck_fuel[i] = clampf(percent,0.0,100.0)

## Fills the tank as far as the coins go. Returns the new level.
func buy_fuel(i: int, percent: float) -> float:
	var price: int = fuel_price(i,percent)
	if price <= 0: return percent
	var paid: int = mini(coins,price)
	_spend(paid); record_fuel(i,percent+(100.0-percent)*float(paid)/float(price)); save_progress()
	return truck_fuel[i]

## Coins that were not earned by driving.
## Thanks from a driver, pay for a detour: coins earned on the way.
func give_coins(amount: int) -> void:
	coins = mini(MAX_COINS,coins+maxi(0,amount)); stats["total_earned"] = int(stats.get("total_earned",0))+maxi(0,amount)
	save_progress()

func add_extra(amount: int) -> void:
	coins = mini(MAX_COINS,coins+maxi(0,amount)); stats["extra_coins"] = int(stats.get("extra_coins",0))+maxi(0,amount)
	save_progress()

## Test money is a career of its own in another file. The player's career stays as it was.
func use_test_career(yes: bool, money: int) -> void:
	save_progress()
	save_path = TEST_PATH if yes else SAVE_PATH
	if yes and not FileAccess.file_exists(TEST_PATH): save_progress()
	_clear_career(); load_progress()
	if yes: coins = money; owed = 0; save_progress()

func pay_help(price: int) -> void:
	var now: int = mini(coins,maxi(0,price))
	_spend(now); owed = mini(MAX_COINS,owed+maxi(0,price)-now)
	save_progress()

## A small fine for a broken traffic rule. An empty purse pays later, like roadside help.
func pay_fine(amount: int) -> void:
	stats["total_fines"] = int(stats.get("total_fines",0))+maxi(0,amount)
	pay_help(amount)

func _spend(amount: int) -> void:
	coins -= amount
	stats["total_spent"] = int(stats.get("total_spent",0)) + amount

func buy(i: int) -> bool:
	if not _valid_truck(i) or owned[i]: return false
	var price := int(TRUCKS[i].price)
	if coins < price: return false
	_spend(price)
	owned[i] = true
	selected_truck = i
	stats["total_purchased"] = int(stats["total_purchased"]) + 1
	_check_achievements()
	save_progress()
	return true

func resale_price(i: int) -> int:
	if not _valid_truck(i) or i == 0 or not owned[i]: return 0
	var value: float = float(TRUCKS[i].price)*0.62+float(upgrade_investments[i])*0.25
	value*=1.0-clampf(float(truck_damage[i]),0.0,100.0)*0.006
	value-=float(repair_price(i))
	# Never cheaper to sell a tired truck and buy it again than to repair it.
	value=minf(value,float(TRUCKS[i].price)-float(repair_price(i)))
	return maxi(1,roundi(maxf(value,float(TRUCKS[i].price)*0.05)))

func sell(i: int) -> bool:
	if not _valid_truck(i) or i == 0 or not owned[i]: return false
	coins = mini(MAX_COINS,coins + resale_price(i))
	owned[i] = false
	upgrades[i] = 0
	component_upgrades[i] = {}
	truck_damage[i] = 0.0
	truck_wear[i]={}; truck_dirt[i]=0.0
	upgrade_investments[i] = 0
	service_stamps[i] = {}; extras[i] = Fleet.first_look(i); drivers[i] = {}; bodies[i] = []; fitted[i] = str(TRUCKS[i].body)
	truck_colors[i] = TRUCKS[i].color
	if selected_truck == i: selected_truck = 0
	drivers[selected_truck] = {} # the player always has a truck to drive
	stats["total_sold"] = int(stats["total_sold"])+1
	save_progress()
	return true

func upgrade_price(i: int) -> int:
	if not _valid_truck(i): return 0
	return roundi(float(200+int(upgrades[i])*150)*[1.0,1.7,2.6][Fleet.frame(i)])

func upgrade(i: int) -> bool:
	# Legacy bulk upgrade for callers and tests predating the component GUI.
	if not _valid_truck(i) or not owned[i] or int(upgrades[i]) >= MAX_LEVEL: return false
	var price := upgrade_price(i)
	if coins < price: return false
	_spend(price)
	upgrades[i] += 1
	upgrade_investments[i] = int(upgrade_investments[i])+price
	for c: String in COMPONENTS:
		component_upgrades[i][c] = mini(int(component_upgrades[i].get(c,0)),MAX_LEVEL-int(upgrades[i]))
	_check_achievements()
	save_progress()
	return true

func upgrade_component(i: int, component: String) -> bool:
	if not _valid_truck(i) or not owned[i] or not COMPONENTS.has(component) or component_level(i,component) >= MAX_LEVEL:
		return false
	var price: int = component_price(i,component)
	if coins < price: return false
	_spend(price)
	component_upgrades[i][component] = int(component_upgrades[i].get(component,0))+1
	upgrade_investments[i] = int(upgrade_investments[i])+price
	_check_achievements()
	save_progress()
	return true

func upgrade_stats(i: int) -> Dictionary:
	if not _valid_truck(i): return {}
	var result: Dictionary = {"level":int(upgrades[i]),"color":str(truck_colors[i]),"body":body(i),"body_room":body_room(i),"look":extras[i].duplicate()}
	for c: String in COMPONENTS:
		result[c] = float(component_level(i,c))
	return result

func set_color(i: int, color: Variant) -> bool:
	if not _valid_truck(i) or not owned[i]: return false
	var value: String = _normalized_color(color)
	if value.is_empty(): return false
	truck_colors[i] = value
	save_progress()
	return true

func record_component_wear(i: int, state: Dictionary, dirt: float = -1.0) -> bool:
	if not _valid_truck(i) or not owned[i]:return false
	var changed: bool=dirt>=0.0 and absf(dirt-float(truck_dirt[i]))>0.01
	if changed: truck_dirt[i]=clampf(dirt,0.0,1.0)
	for key in WearTruck.WEAR_COMPONENTS:
		var before: float=float(truck_wear[i].get(key,0.0))
		var after: float=maxf(before,_num(state.get(key,0.0),0,0,100))
		truck_wear[i][key]=after
		if after>before:changed=true
	if changed:save_progress()
	return true

func component_repair_price(i: int,key: String) -> int:
	if not _valid_truck(i) or not WearTruck.WEAR_COMPONENTS.has(key):return 0
	return Parts.price(float(truck_wear[i].get(key,0.0)),Fleet.care_value(i))

func repair_component(i: int,key: String) -> bool:
	if not _valid_truck(i) or not owned[i]:return false
	var price:=component_repair_price(i,key)
	if price<=0 or coins<price:return false
	_spend(price);truck_wear[i][key]=0.0
	stats["total_repairs"]=int(stats["total_repairs"])+1
	save_progress()
	return true

func record_condition(i: int, damage: float) -> bool:
	if not _valid_truck(i) or not owned[i] or not is_finite(damage): return false
	var new_damage: float = maxf(float(truck_damage[i]),clampf(damage,0.0,100.0))
	if new_damage <= float(truck_damage[i]): return true
	truck_damage[i] = new_damage
	save_progress()
	return true

func repair_price(i: int) -> int:
	if not _valid_truck(i): return 0
	var wear_cost:=0
	for key in WearTruck.WEAR_COMPONENTS: wear_cost+=component_repair_price(i,key)
	if float(truck_damage[i])<=0.01:return wear_cost
	var body_value: float = Fleet.care_value(i)
	return maxi(10,ceili(body_value*0.28*clampf(float(truck_damage[i]),0.0,100.0)/100.0))+wear_cost

func repair(i: int) -> bool:
	if not _valid_truck(i) or not owned[i]: return false
	var price: int = repair_price(i)
	if price <= 0 or coins < price: return false
	_spend(price)
	truck_damage[i] = 0.0
	truck_wear[i]={}; truck_dirt[i]=0.0
	stats["total_repairs"] = int(stats["total_repairs"])+1
	save_progress()
	return true

func level() -> int:
	# Threshold for level L is 125*(L-1)*L; first promotion at 250 XP.
	return maxi(1,int(floor((1.0+sqrt(1.0+float(xp)/31.25))*0.5)))

func _threshold(l: int) -> int:
	return 125*maxi(0,l-1)*maxi(1,l)

func has_completed_journey(id: String) -> bool:
	return not id.is_empty() and completed_journeys.has(id)

func reward_breakdown(contract_idx: int, condition: float, damage: float, fuel: float, elapsed: float, multiplier: float = 1.0, manifest: Dictionary = {}, job: Dictionary = {}) -> Dictionary:
	if job.is_empty() and not _valid_contract(contract_idx): return {"total":0}
	var c: Dictionary = CONTRACTS[contract_idx] if job.is_empty() else job
	var base: float = float(c.reward)
	var cargo_factor: float = clampf(_num(condition,0.0,0,100)/100.0,0.15,1.0)
	var damage_factor: float = 1.0 - _num(damage,100,0,100)/100.0*0.25
	var fuel_rate: float = _num(fuel,0,0,100)/100.0*0.06
	var expected: float = float(c.distance)/7.5
	var safe_elapsed: float = _num(elapsed,expected,0,604800)
	var time_rate: float = 0.04 if safe_elapsed < expected else 0.0
	var transport_fee: float=0.0
	var cargo_base: float=base
	var cargo_paid: float=base*cargo_factor
	if not manifest.is_empty():
		transport_fee=base*0.20
		cargo_base=base-transport_fee
		cargo_factor=clampf(float(manifest.get("value_factor",0.0)),0.0,1.0)
		cargo_paid=cargo_base*cargo_factor
		# The fee is for goods that arrive usable. An empty or ruined load earns nothing.
		if cargo_factor<=0.0: transport_fee=0.0
	var clean_rate: float = 0.10 if damage < 2.0 and condition > 98.0 and cargo_factor>0.98 else 0.0
	var adjusted: float = (transport_fee+cargo_paid)*damage_factor
	var factor: float = _num(multiplier,1.0,0.25,1.5)
	var raw: float = adjusted*(1.0+fuel_rate+time_rate+clean_rate)
	var base_after_penalty: int = roundi(adjusted)
	var raw_int: int = roundi(raw)
	# A closed container needs no care on the way, so hiring one for other goods costs a share.
	var container_fee: int = roundi(base*CONTAINER_SHARE) if bool(manifest.get("hired_container",false)) and cargo_factor>0.0 else 0
	var total: int = maxi(0 if not manifest.is_empty() and cargo_factor<=0.0 else 1,roundi(raw*factor)-container_fee)
	# Only a fast job has a time limit.
	var late: int = total-roundi(float(total)*Rules.late_factor(c,safe_elapsed))
	total -= late
	var good_paid: int = roundi(cargo_base*float(manifest.get("good",0))/maxf(1.0,float(manifest.get("original",1))))
	return {"base_reward":int(base),"penalties":int(base)-base_after_penalty,"bonus":raw_int-base_after_penalty,
		"fuel_bonus":roundi(adjusted*fuel_rate),"time_bonus":roundi(adjusted*time_rate),"clean_bonus":roundi(adjusted*clean_rate),
		"cargo_factor":cargo_factor,"damage_factor":damage_factor,"driving_performance":roundi((cargo_factor*0.60+damage_factor*0.25+_num(fuel,0,0,100)/100.0*0.15)*100),
		"multiplier":factor,"multiplier_adjustment":total+late-raw_int+container_fee,"container_fee":container_fee,"late_deduction":late,"pre_multiplier":raw_int,"total":total,
		"manifest":manifest.duplicate(true),"transport_fee":roundi(transport_fee),"cargo_base":roundi(cargo_base),"cargo_paid":roundi(cargo_paid),"good_paid":good_paid,"partial_paid":roundi(cargo_paid)-good_paid,
		"cargo_deduction":roundi(cargo_base)-roundi(cargo_paid),"vehicle_deduction":roundi(transport_fee+cargo_paid)-base_after_penalty}

func calculate_reward(contract_idx: int, condition: float, damage: float, fuel: float, elapsed: float) -> int:
	return int(reward_breakdown(contract_idx,condition,damage,fuel,elapsed).get("total",0))

func complete_detailed(contract_idx: int, condition: float, damage: float, fuel: float, elapsed: float, multiplier: float = 1.0, distance: float = 0.0, journey_id: String = "", manifest: Dictionary = {}, job: Dictionary = {}) -> Dictionary:
	if job.is_empty() and not _valid_contract(contract_idx):
		return {"ok":false,"reward":0,"reason":"invalid_contract"}
	if not journey_id.is_empty() and not valid_journey_id(journey_id):
		return {"ok":false,"reward":0,"reason":"invalid_journey_id"}
	if has_completed_journey(journey_id):
		return {"ok":false,"reward":0,"reason":"already_completed"}
	if not is_finite(distance) or distance < 0.0:
		return {"ok":false,"reward":0,"reason":"invalid_distance"}
	var c: Dictionary = CONTRACTS[contract_idx] if job.is_empty() else job
	var planned: float = float(c.distance)
	if (not journey_id.is_empty() or distance > 0.0) and distance < planned - 35.0:
		return {"ok":false,"reward":0,"reason":"route_incomplete"}
	var driven: float = planned if distance <= 0.0 else minf(distance,planned)
	var breakdown: Dictionary = reward_breakdown(contract_idx,condition,damage,fuel,elapsed,multiplier,manifest,job)
	var reward: int = int(breakdown.total)
	var xp_earned: int = maxi(10,roundi((35.0+driven/70.0+float(c.difficulty)*20.0) * float(breakdown.multiplier) * float(breakdown.cargo_factor)))
	var previous_level: int = level()
	var help: int = mini(owed,reward/2)
	owed -= help
	coins = mini(MAX_COINS,coins+reward-help)
	completed += 1
	xp = mini(MAX_COINS,xp+xp_earned)
	best_distance = maxf(best_distance,driven)
	stats["deliveries_completed"] = completed
	stats["total_distance_m"] = float(stats["total_distance_m"])+driven
	stats["total_cargo_kg"] = float(stats["total_cargo_kg"])+float(manifest.get("delivered_kg",c.cargo_kg))
	stats["total_earned"] = int(stats["total_earned"])+reward
	stats["total_time_s"] = float(stats["total_time_s"])+_num(elapsed,0,0,604800)
	stats["max_reward"] = maxi(int(stats["max_reward"]),reward)
	stats["best_distance"] = best_distance
	if damage < 2.0 and condition > 98.0: stats["clean_deliveries"] = int(stats["clean_deliveries"])+1
	if not journey_id.is_empty(): completed_journeys[journey_id] = true
	if _valid_truck(selected_truck) and owned[selected_truck]:
		truck_damage[selected_truck] = maxf(float(truck_damage[selected_truck]),_num(damage,0,0,100))
	var result: Dictionary = {
		"contract_idx":contract_idx,"contract":str(c.name),"truck_id":selected_truck,"truck":str(TRUCKS[clampi(selected_truck,0,TRUCKS.size()-1)].name),
		"distance_m":driven,"cargo_kg":float(manifest.get("delivered_kg",c.cargo_kg)),"cargo_condition":_num(condition,0,0,100),"damage":_num(damage,100,0,100),
		"fuel":_num(fuel,0,0,100),"elapsed":_num(elapsed,0,0,604800),"reward":reward,"xp_earned":xp_earned,
		"completed_at":int(Time.get_unix_time_from_system()),"journey_id":journey_id,"breakdown":breakdown.duplicate(true)
	}
	if not job.is_empty():
		result.contract_idx = -1; result.region = int(job.get("region",0)); result.type = str(job.get("type",""))
		done_jobs.push_front({"type":str(job.get("type","")),"cargo":str(job.cargo),"distance":planned,"kg":float(job.cargo_kg)})
		while done_jobs.size() > DONE_LIMIT: done_jobs.pop_back()
	history.push_front(result)
	while history.size() > HISTORY_LIMIT: history.pop_back()
	var newly: Array = _check_achievements()
	var saved: Error = save_progress()
	result = result.duplicate(true)
	result["ok"] = true
	result["help_paid"] = help
	result["level_before"] = previous_level
	result["level_after"] = level()
	result["total_coins"] = coins
	result["new_achievements"] = newly
	result["save_error"] = saved
	for key in ["base_reward","bonus","penalties","total","driving_performance"]:
		result[key] = breakdown[key]
	return result

func complete(contract_idx: int, condition: float, damage: float, fuel: float, elapsed: float) -> int:
	return int(complete_detailed(contract_idx,condition,damage,fuel,elapsed).get("reward",0))

func _validate_history(item: Dictionary) -> Dictionary:
	# A mission keeps its own name; a fixed job takes the name in the list.
	var idx: int = int(_num(item.get("contract_idx",-2),-2,-2,CONTRACTS.size()-1))
	if idx == -2 or (idx == -1 and not item.get("contract","") is String): return {}
	var c: Dictionary = CONTRACTS[idx] if idx >= 0 else {"name":str(item.get("contract","")).left(80),"cargo_kg":_num(item.get("cargo_kg",0),0,0,15000)}
	var truck_idx: int = int(_num(item.get("truck_id",0),0,0,TRUCKS.size()-1))
	return {
		"contract_idx":idx,"contract":str(c.name),"truck_id":truck_idx,"truck":str(TRUCKS[truck_idx].name),
		"region":int(_num(item.get("region",0),0,0,9)),"distance_m":_num(item.get("distance_m",0),0,0,MAX_TRIP),"cargo_kg":_num(item.get("cargo_kg",c.cargo_kg),float(c.cargo_kg),0,float(c.cargo_kg)),
		"cargo_condition":_num(item.get("cargo_condition",0),0,0,100),"damage":_num(item.get("damage",0),0,0,100),
		"fuel":_num(item.get("fuel",0),0,0,100),"elapsed":_num(item.get("elapsed",0),0,0,604800),
		"reward":int(_num(item.get("reward",0),0,0,100000)),"xp_earned":int(_num(item.get("xp_earned",0),0,0,100000)),
		"completed_at":int(_num(item.get("completed_at",0),0,0,1.0e12)),
		"journey_id":str(item.get("journey_id","")) if item.get("journey_id","") is String and valid_journey_id(item.get("journey_id","")) else "",
		"breakdown":(item.get("breakdown",{}) as Dictionary).duplicate(true) if item.get("breakdown",{}) is Dictionary else {}
	}

func _check_achievements() -> Array:
	var unlocked: Array = []
	var owned_count: int = 0
	var maxed: bool = false
	for i in TRUCKS.size():
		if owned[i]:
			owned_count += 1
			for c: String in COMPONENTS:
				if component_level(i,c) >= MAX_LEVEL: maxed = true
	var has_heavy: bool = false
	for h: Dictionary in history:
		if int(h.get("contract_idx",-1)) == 3: has_heavy = true
	var passes: Dictionary = {
		"first_delivery":completed >= 1,"clean_delivery":int(stats["clean_deliveries"]) > 0,"mountain_complete":best_distance >= 9965.0,
		"second_truck":owned_count >= 2,"full_fleet":owned_count >= 3,"distance_25k":float(stats["total_distance_m"]) >= 25000.0,
		"deliveries_10":completed >= 10,"heavy_freight":has_heavy,"level_5":level() >= 5,"component_max":maxed,"coins_5000":int(stats["total_earned"]) >= 5000
	}
	for milestone: Dictionary in MILESTONES:
		if bool(passes.get(milestone.id,false)) and not milestone.id in achievements:
			achievements.append(milestone.id)
			unlocked.append(milestone.duplicate())
	return unlocked

func career_data() -> Dictionary:
	var current_level: int = level()
	var milestone_view: Array = []
	for milestone: Dictionary in MILESTONES:
		var item: Dictionary = milestone.duplicate()
		item.unlocked = milestone.id in achievements
		milestone_view.append(item)
	var current_threshold: int = _threshold(current_level)
	var next_threshold: int = _threshold(current_level+1)
	return {
		"coins":coins,"xp":xp,"level":current_level,"current_level_xp":current_threshold,"next_level_xp":next_threshold,
		"xp_progress":clampf(float(xp-current_threshold)/float(maxi(1,next_threshold-current_threshold)),0.0,1.0),
		"completed":completed,"best_distance":best_distance,"stats":stats.duplicate(true),"history":history.duplicate(true),
		"achievements":milestone_view,"achievement_ids":achievements.duplicate(),"achievements_unlocked":achievements.size(),"achievement_total":MILESTONES.size()
	}

func parts_due(i: int) -> Array[String]:
	# Worn parts of an owned truck, worst first.
	if not _valid_truck(i) or not owned[i]: return []
	return Parts.due(truck_wear[i])
