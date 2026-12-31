extends RefCounted
class_name MountainEconomy
## Versioned offline career state. Existing all-component upgrade API is retained
## for v0.1 compatibility; the new garage uses independent component levels.

const SAVE_PATH := "user://mountain_progress.cfg"
const SAVE_VERSION := 2
const MAX_LEVEL := 5
const HISTORY_LIMIT := 80
const MAX_COINS := 1000000000
const WearTruck=preload("res://scripts/truck.gd")
const Parts=preload("res://scripts/part_service.gd")
const Rules=preload("res://scripts/trip_rules.gd")
const CONTAINER_SHARE := 0.08
const COMPONENTS: Array[String] = ["engine", "brakes", "suspension", "tyres", "fuel", "cargo_capacity", "durability"]
const COMPONENT_NAMES := {"engine":"Engine", "brakes":"Brakes", "suspension":"Suspension", "tyres":"Tyres", "fuel":"Fuel capacity", "cargo_capacity":"Cargo capacity", "durability":"Durability"}
const COMPONENT_BASE_PRICE := {"engine":180,"brakes":130,"suspension":140,"tyres":120,"fuel":100,"cargo_capacity":160,"durability":140}
const COLORS: Array[String] = ["#e6ab53", "#5289af", "#b86c51", "#587b63", "#d7d8d0", "#454b54", "#8d4957", "#d0a44d", "#6b79aa"]
const TRUCKS := [
	{"name":"Trail Pickup", "description":"Light • agile • ideal for local supplies", "price":0, "capacity_kg":600, "color":"#e6ab53"},
	{"name":"Cargo 4×2", "description":"Balanced • medium cargo", "price":800, "capacity_kg":2500, "color":"#5289af"},
	{"name":"Summit Hauler", "description":"Heavy 6×4 • steep mountain routes", "price":1600, "capacity_kg":5500, "color":"#b86c51"}
]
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
	{"id":"full_fleet","name":"Mountain Fleet","description":"Own all three trucks"},
	{"id":"distance_25k","name":"Long-Hauler","description":"Deliver cargo over a cumulative 25 km"},
	{"id":"deliveries_10","name":"Reliable Carrier","description":"Complete ten contracts"},
	{"id":"heavy_freight","name":"Heavy Freight","description":"Complete Heavy Summit Freight"},
	{"id":"level_5","name":"Mountain Veteran","description":"Reach career level 5"},
	{"id":"component_max","name":"Fine-Tuned","description":"Max out a truck component"},
	{"id":"coins_5000","name":"Road Entrepreneur","description":"Earn 5,000 cumulative delivery coins"}
]

var coins: int = 400
var owed: int = 0 # roadside help that the purse could not cover
var owned: Array = [true, false, false]
var upgrades: Array = [0, 0, 0] # legacy all-component baseline
var component_upgrades: Array = [{}, {}, {}] # bonus levels atop each baseline
var truck_colors: Array = ["#e6ab53", "#5289af", "#b86c51"]
var truck_damage: Array = [0.0, 0.0, 0.0]
var truck_wear: Array = [{},{},{}]
var upgrade_investments: Array = [0, 0, 0]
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

static func _default_stats() -> Dictionary:
	return {
		"total_distance_m":0.0, "total_cargo_kg":0.0, "total_earned":0,
		"total_time_s":0.0, "deliveries_completed":0, "clean_deliveries":0,
		"total_purchased":0, "total_sold":0, "total_repairs":0, "total_spent":0,
		"max_reward":0, "best_distance":0.0, "total_fines":0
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
	if not FileAccess.file_exists(SAVE_PATH) or f.load(SAVE_PATH) != OK:
		return
	coins = int(_num(f.get_value("progress","coins",coins),400,0,MAX_COINS))
	owed = int(_num(f.get_value("progress","owed",0),0,0,MAX_COINS))
	var saved_owned: Variant = f.get_value("progress","owned",owned)
	if saved_owned is Array and saved_owned.size() == 3:
		for i in range(3): owned[i] = _bool(saved_owned[i], i == 0)
	owned[0] = true
	var saved_upgrades: Variant = f.get_value("progress","upgrades",upgrades)
	if saved_upgrades is Array and saved_upgrades.size() == 3:
		for i in range(3): upgrades[i] = int(_num(saved_upgrades[i],0,0,MAX_LEVEL))
	var extras: Variant = f.get_value("career","component_upgrades",[{}, {}, {}])
	component_upgrades = [{}, {}, {}]
	if extras is Array and extras.size() == 3:
		for i in range(3):
			if extras[i] is Dictionary:
				for c: String in COMPONENTS:
					component_upgrades[i][c] = int(_num(extras[i].get(c,0),0,0,MAX_LEVEL-int(upgrades[i])))
	var colors: Variant = f.get_value("career","truck_colors",truck_colors)
	var damages: Variant = f.get_value("career","truck_damage",truck_damage)
	var wear_saved: Variant=f.get_value("career","truck_wear",[{},{},{}])
	truck_wear=[{},{},{}]
	if wear_saved is Array and wear_saved.size()==3:
		for i in range(3):
			if wear_saved[i] is Dictionary:
				for k in WearTruck.WEAR_COMPONENTS: truck_wear[i][k]=_num(wear_saved[i].get(k,0.0),0,0,100)
	var investments: Variant = f.get_value("career","upgrade_investments",upgrade_investments)
	for i in range(3):
		if colors is Array and colors.size() == 3:
			var color: String = _normalized_color(colors[i])
			truck_colors[i] = color if not color.is_empty() else TRUCKS[i].color
		if damages is Array and damages.size() == 3:
			truck_damage[i] = _num(damages[i],0,0,100)
		if investments is Array and investments.size() == 3:
			upgrade_investments[i] = int(_num(investments[i],0,0,100000))
		if not owned[i]:
			upgrades[i] = 0
			component_upgrades[i] = {}
			truck_damage[i] = 0.0
			truck_wear[i]={}
			upgrade_investments[i] = 0
			truck_colors[i] = TRUCKS[i].color
	completed = int(_num(f.get_value("progress","completed",0),0,0,MAX_COINS))
	selected_truck = int(_num(f.get_value("progress","selected_truck",0),0,0,2))
	if not owned[selected_truck]: selected_truck = 0
	selected_contract = int(_num(f.get_value("progress","selected_contract",0),0,0,CONTRACTS.size()-1))
	best_distance = _num(f.get_value("progress","best_distance",0.0),0,0,10000)
	# Migrate previous progress without awarding old rewards a second time.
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
	var f := ConfigFile.new()
	f.set_value("meta","version",SAVE_VERSION)
	for key in ["coins","owed","owned","upgrades","completed","selected_truck","selected_contract","best_distance"]:
		f.set_value("progress",key,get(key))
	for key in ["component_upgrades","truck_colors","truck_damage","truck_wear","upgrade_investments","xp","stats","history","achievements","completed_journeys"]:
		f.set_value("career",key,get(key))
	for key in ["quality","control_size","control_opacity","steering_sensitivity","difficulty","traffic_density","fuel_sim","vehicle_damage","cargo_damage","steering_assist"]:
		f.set_value("settings",key,get(key))
	# Atomic replacement keeps the previous valid progress if the write fails.
	var temp: String = SAVE_PATH + ".tmp"
	var result: Error = f.save(temp)
	if result != OK: return result
	result = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(SAVE_PATH))
	if result != OK: DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	return result

func reset_career() -> Error:
	coins = 400
	owed = 0
	owned = [true,false,false]
	upgrades = [0,0,0]
	component_upgrades = [{},{},{}]
	truck_colors = ["#e6ab53","#5289af","#b86c51"]
	truck_damage = [0.0,0.0,0.0]
	truck_wear=[{},{},{}]
	upgrade_investments = [0,0,0]
	completed = 0
	selected_truck = 0
	selected_contract = 0
	xp = 0
	best_distance = 0.0
	history = []
	achievements = []
	completed_journeys = {}
	stats = _default_stats()
	return save_progress()

func can_start() -> bool:
	return _valid_truck(selected_truck) and _valid_contract(selected_contract) and owned[selected_truck] and float(truck_damage[selected_truck]) < 100.0 and capacity(selected_truck) >= int(CONTRACTS[selected_contract].cargo_kg)

func component_level(i: int, component: String) -> int:
	if not _valid_truck(i) or not COMPONENTS.has(component): return 0
	return clampi(int(upgrades[i]) + int(component_upgrades[i].get(component,0)),0,MAX_LEVEL)

func capacity(i: int) -> int:
	if not _valid_truck(i): return 0
	return roundi(float(TRUCKS[i].capacity_kg) * (1.0 + 0.10 * float(component_level(i,"cargo_capacity"))))

func component_price(i: int, component: String) -> int:
	if not _valid_truck(i) or not COMPONENTS.has(component): return 0
	return int(COMPONENT_BASE_PRICE[component]) + component_level(i,component)*110 + i*35

func truck_catalog() -> Array:
	var result: Array = []
	for i in range(TRUCKS.size()):
		var t: Dictionary = TRUCKS[i].duplicate()
		t.base_capacity_kg = int(TRUCKS[i].capacity_kg)
		t.capacity_kg = capacity(i)
		t.upgrade_price = upgrade_price(i)
		t.owned = bool(owned[i])
		t.color = str(truck_colors[i])
		t.colors = COLORS.duplicate()
		t.damage = float(truck_damage[i])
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
	truck_wear[i]={}
	upgrade_investments[i] = 0
	truck_colors[i] = TRUCKS[i].color
	if selected_truck == i: selected_truck = 0
	stats["total_sold"] = int(stats["total_sold"])+1
	save_progress()
	return true

func upgrade_price(i: int) -> int:
	if not _valid_truck(i): return 0
	return 200 + int(upgrades[i]) * 150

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
	var result: Dictionary = {"level":int(upgrades[i]),"color":str(truck_colors[i])}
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

func record_component_wear(i: int, state: Dictionary) -> bool:
	if not _valid_truck(i) or not owned[i]:return false
	var changed:=false
	for key in WearTruck.WEAR_COMPONENTS:
		var before: float=float(truck_wear[i].get(key,0.0))
		var after: float=maxf(before,_num(state.get(key,0.0),0,0,100))
		truck_wear[i][key]=after
		if after>before:changed=true
	if changed:save_progress()
	return true

func component_repair_price(i: int,key: String) -> int:
	if not _valid_truck(i) or not WearTruck.WEAR_COMPONENTS.has(key):return 0
	return Parts.price(float(truck_wear[i].get(key,0.0)),float(TRUCKS[i].price))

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
	var body_value: float = maxf(900.0,float(TRUCKS[i].price))
	return maxi(10,ceili(body_value*0.28*clampf(float(truck_damage[i]),0.0,100.0)/100.0))+wear_cost

func repair(i: int) -> bool:
	if not _valid_truck(i) or not owned[i]: return false
	var price: int = repair_price(i)
	if price <= 0 or coins < price: return false
	_spend(price)
	truck_damage[i] = 0.0
	truck_wear[i]={}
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
	if not _valid_contract(contract_idx): return {"total":0}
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

func complete_detailed(contract_idx: int, condition: float, damage: float, fuel: float, elapsed: float, multiplier: float = 1.0, distance: float = 0.0, journey_id: String = "", manifest: Dictionary = {}) -> Dictionary:
	if not _valid_contract(contract_idx):
		return {"ok":false,"reward":0,"reason":"invalid_contract"}
	if not journey_id.is_empty() and not valid_journey_id(journey_id):
		return {"ok":false,"reward":0,"reason":"invalid_journey_id"}
	if has_completed_journey(journey_id):
		return {"ok":false,"reward":0,"reason":"already_completed"}
	if not is_finite(distance) or distance < 0.0:
		return {"ok":false,"reward":0,"reason":"invalid_distance"}
	var c: Dictionary = CONTRACTS[contract_idx]
	var planned: float = float(c.distance)
	if (not journey_id.is_empty() or distance > 0.0) and distance < planned - 35.0:
		return {"ok":false,"reward":0,"reason":"route_incomplete"}
	var driven: float = planned if distance <= 0.0 else minf(distance,planned)
	var breakdown: Dictionary = reward_breakdown(contract_idx,condition,damage,fuel,elapsed,multiplier,manifest)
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
		"contract_idx":contract_idx,"contract":str(c.name),"truck_id":selected_truck,"truck":str(TRUCKS[clampi(selected_truck,0,2)].name),
		"distance_m":driven,"cargo_kg":float(manifest.get("delivered_kg",c.cargo_kg)),"cargo_condition":_num(condition,0,0,100),"damage":_num(damage,100,0,100),
		"fuel":_num(fuel,0,0,100),"elapsed":_num(elapsed,0,0,604800),"reward":reward,"xp_earned":xp_earned,
		"completed_at":int(Time.get_unix_time_from_system()),"journey_id":journey_id,"breakdown":breakdown.duplicate(true)
	}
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
	var idx: int = int(_num(item.get("contract_idx",-1),-1,-1,CONTRACTS.size()-1))
	if not _valid_contract(idx): return {}
	var c: Dictionary = CONTRACTS[idx]
	var truck_idx: int = int(_num(item.get("truck_id",0),0,0,2))
	return {
		"contract_idx":idx,"contract":str(c.name),"truck_id":truck_idx,"truck":str(TRUCKS[truck_idx].name),
		"distance_m":_num(item.get("distance_m",0),0,0,10000),"cargo_kg":_num(item.get("cargo_kg",c.cargo_kg),float(c.cargo_kg),0,float(c.cargo_kg)),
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
	for i in range(3):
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
