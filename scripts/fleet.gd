class_name Fleet
extends RefCounted
## Every truck and every body in one place: price, size, engine family and what fits on it.
## frame = the engine, gearbox and spring family (0 pickup, 1 two-axle, 2 three-axle), see
## truck_powertrain.gd and truck_suspension.gd. Sizes are game estimates, no real brand.
## The first three trucks keep their numbers, because old saves name trucks by place in the list.

const TRUCKS: Array[Dictionary] = [
	{"name":"Trail Pickup","description":"Light • agile • ideal for local supplies","price":0,"capacity_kg":600,"color":"#e6ab53","frame":0,"body":"open","model":"single_cab_pickup_truck"},
	{"name":"Cargo 4×2","description":"Balanced • medium cargo","price":16000,"capacity_kg":2500,"color":"#dd5f1e","frame":1,"body":"open","model":"indian_decorated_truck"},
	{"name":"Summit Hauler","description":"Heavy 6×4 • steep mountain routes","price":48000,"capacity_kg":5500,"color":"#ad3f27","frame":2,"body":"open","model":"cargo_lorry"},
	{"name":"Fuel Tanker","description":"Fuel tank • from the fuel company to the pumps","price":28000,"capacity_kg":3200,"color":"#d7d8d0","frame":1,"body":"fuel_tank","model":"fuel_tanker"},
	{"name":"Dairy Truck","description":"Cool milk tank • collects from dairies","price":25000,"capacity_kg":3000,"color":"#6b79aa","frame":1,"body":"milk_tank","model":"milk_tanker"},
	{"name":"Animal Food Truck","description":"Closed box • keeps feed and goods dry","price":22000,"capacity_kg":3000,"color":"#587b63","frame":1,"body":"box","model":"refrigerated_truck"},
	{"name":"Mini Truck","description":"Small • high sides • the first step up","price":14000,"capacity_kg":1200,"color":"#e8b430","frame":0,"body":"open","model":"mini_cargo_truck"},
	{"name":"Water Truck","description":"Drinking water tank • camps, schools and villages","price":24000,"capacity_kg":3100,"color":"#5aa0d8","frame":1,"body":"water_tank","model":"water_tanker"},
	{"name":"Highway Truck","description":"Long trailer • the heaviest loads • turn wide","price":90000,"capacity_kg":12000,"color":"#1f3f78","frame":2,"body":"trailer","model":"semi_truck_tractor"},
	# fixed = it keeps its own body. Its bed tips at unloading (REAL "tip" in truck_model.gd).
	{"name":"Quarry Tipper","description":"Tipping bed • empties itself • sand, stone and heavy goods","price":56000,"capacity_kg":6500,"color":"#e0701f","frame":2,"body":"open","model":"quarry_tipper","fixed":true},
	{"name":"Off-road 6×6","description":"All wheels driven • canvas cover • mud, sand and snow","price":42000,"capacity_kg":4000,"color":"#2e6f8e","frame":2,"body":"open","model":"canvas_truck","fixed":true}
]

const SPECS: Array[Dictionary] = [
	{"mass":1800.0,"capacity":600.0,"engine":3.8,"max_speed":25.0,"brake":7.5,"width":1.85,"length":4.3,"wheel":0.43,"base":2.6,"empty_front":0.53,"empty_cg_y":0.78,"cargo_front":0.2,"cargo_cg_y":1.27,"tyre_width":0.25,"front_driven":true,"fuel_rate":0.049,"color":Color("#e6ab53")},
	{"mass":4700.0,"capacity":2500.0,"engine":3.4,"max_speed":22.0,"brake":7.0,"width":2.2,"length":6.0,"wheel":0.55,"base":3.7,"empty_front":0.53,"empty_cg_y":0.98,"cargo_front":0.22,"cargo_cg_y":1.55,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.059,"color":Color("#dd5f1e")},
	{"mass":8800.0,"capacity":5500.0,"engine":3.3,"max_speed":21.0,"brake":6.75,"width":2.5,"length":7.5,"wheel":0.64,"base":4.6,"empty_front":0.53,"empty_cg_y":1.14,"cargo_front":0.24,"cargo_cg_y":1.86,"tyre_width":0.36,"front_driven":true,"fuel_rate":0.067,"color":Color("#ad3f27")},
	{"mass":5200.0,"capacity":3200.0,"engine":3.4,"max_speed":22.0,"brake":7.0,"width":2.25,"length":6.6,"wheel":0.55,"base":4.1,"empty_front":0.52,"empty_cg_y":1.02,"cargo_front":0.22,"cargo_cg_y":1.62,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.060,"color":Color("#d7d8d0")},
	{"mass":5100.0,"capacity":3000.0,"engine":3.4,"max_speed":22.0,"brake":7.0,"width":2.25,"length":6.5,"wheel":0.55,"base":4.0,"empty_front":0.52,"empty_cg_y":1.02,"cargo_front":0.22,"cargo_cg_y":1.60,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.060,"color":Color("#6b79aa")},
	{"mass":5000.0,"capacity":3000.0,"engine":3.4,"max_speed":22.0,"brake":7.0,"width":2.25,"length":6.6,"wheel":0.55,"base":4.1,"empty_front":0.52,"empty_cg_y":1.05,"cargo_front":0.22,"cargo_cg_y":1.60,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.060,"color":Color("#587b63")},
	{"mass":2300.0,"capacity":1200.0,"engine":3.6,"max_speed":24.0,"brake":7.3,"width":2.0,"length":5.3,"wheel":0.44,"base":3.1,"empty_front":0.53,"empty_cg_y":0.86,"cargo_front":0.2,"cargo_cg_y":1.40,"tyre_width":0.25,"front_driven":true,"fuel_rate":0.052,"color":Color("#e8b430")},
	{"mass":5200.0,"capacity":3100.0,"engine":3.4,"max_speed":22.0,"brake":7.0,"width":2.25,"length":6.5,"wheel":0.55,"base":4.0,"empty_front":0.52,"empty_cg_y":1.02,"cargo_front":0.22,"cargo_cg_y":1.62,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.060,"color":Color("#5aa0d8")},
	# power = the same engine family, stronger. rated = kilograms its own springs are made for. trailer: hitch = metres from
	# the truck's middle back to the coupling, pin = from the trailer's front to the coupling, axle = its wheels behind its middle,
	# on_truck = share of trailer and load that rests on the truck.
	{"mass":9000.0,"capacity":12000.0,"engine":3.3,"max_speed":23.0,"brake":6.75,"width":2.55,"length":7.9,"wheel":0.52,"base":5.7,"empty_front":0.52,"empty_cg_y":1.10,"cargo_front":0.10,"cargo_cg_y":1.85,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.080,"color":Color("#1f3f78"),"power":1.7,"rated":7600.0,
		"trailer":{"model":"semi_box_trailer","mass":6000.0,"length":12.2,"width":2.55,"wheel":0.49,"hitch":3.0,"pin":0.65,"axle":3.815,"on_truck":0.42}},
	{"mass":9000.0,"capacity":6500.0,"engine":3.3,"max_speed":19.5,"brake":6.75,"width":2.5,"length":6.9,"wheel":0.64,"base":3.8,"empty_front":0.50,"empty_cg_y":1.15,"cargo_front":0.22,"cargo_cg_y":1.80,"tyre_width":0.36,"front_driven":false,"fuel_rate":0.072,"color":Color("#e0701f")},
	{"mass":7200.0,"capacity":4000.0,"engine":3.5,"max_speed":20.0,"brake":6.9,"width":2.45,"length":6.9,"wheel":0.48,"base":3.6,"empty_front":0.52,"empty_cg_y":1.10,"cargo_front":0.22,"cargo_cg_y":1.70,"tyre_width":0.36,"front_driven":true,"fuel_rate":0.066,"color":Color("#2e6f8e")}
]

## Bodies. A two-axle or three-axle open truck can take another body in the garage, cheaper than
## a whole truck. room = share of the load that is left with the heavier body on it.
## model = the free model that shows the truck with this body.
## Things to make a truck your own. Bought once, they fit every truck.
const EXTRAS: Dictionary = {
	"horn":{"name":"Horn","list":[["plain","Standard horn",0],["deep","Deep highway horn",600],["bus","Indian bus horn",700],["air","Big air horn",800],["tune","Tune horn",900]]},
	"lamp":{"name":"Headlights","list":[["plain","Standard lights",0],["fog","Yellow fog lights",500],["bright","Bright white lights",1200]]},
	"finish":{"name":"Paint finish","list":[["plain","Gloss",0],["matte","Matte",400],["metallic","Metallic",800]]},
	"stripe":{"name":"Stripe","list":[["plain","No stripe",0],["white","White stripe",250],["gold","Gold stripe",350],["marigold","Marigold and red stripes",600]]},
	"art":{"name":"Truck painting","list":[["plain","No painting",0],["peacock","Peacock and lotus",900],["sunrise","Mountain sunrise and eagles",900],["tigers","Tigers and roses",900],
		["rhino","Rhino and tea hills",900],["monsoon","Waterfalls in the rain",900],["camel","Camels at sunset",900],["snow","Snow mountains and eagles",900],["palace","Pink palace and peacocks",900],["backwaters","Houseboat and palms",900],["lotus","White lotus and fish",900],["elephants","Elephants and mirrors",900],["harbour","Harbour and sailing boats",900],["sunwheel","Sun wheel and horses",900],["phulkari","Bright flower pattern",900]]},
	"wheels":{"name":"Wheels","list":[["plain","Standard wheels",0],["star","Five spokes",700],["spoke","Chrome spokes",1300],["gold","Gold spokes",1800],["black","Black spokes",1500]]},
	"roof":{"name":"Roof lamps","list":[["plain","No roof lamps",0],["two","Two roof lamps",450],["four","Four roof lamps",800]]},
	"visor":{"name":"Sun visor","list":[["plain","No sun visor",0],["chrome","Chrome sun visor",550],["dark","Dark sun visor",400]]},
	"flaps":{"name":"Mud flaps","list":[["plain","No mud flaps",0],["black","Black mud flaps",150],["red","Red mud flaps",200]]},
	"dash":{"name":"On the dashboard","list":[["plain","Nothing",0],["milk_churn","Small milk can",200],["market_crate_fruit","Small fruit crate",300],["taxi","Toy taxi",400],["city_bus","Toy bus",400]]}
}

## The parts that a truck with this body can wear. A painting covers box or trailer, roof and cab, with a board over the windscreen.
static func extras_for(_body: String) -> Array: return EXTRAS.keys()

## The painting a truck comes with. The Cargo 4×2 (1) wears its own paint.
const FIRST_ART: Dictionary = {0:"elephants",2:"tigers",3:"camel",4:"lotus",5:"rhino",6:"phulkari",7:"backwaters",8:"sunrise"}
static func first_look(truck: int) -> Dictionary: return {"art":FIRST_ART[truck]} if FIRST_ART.has(truck) else {}

## The sheet of a bought painting, sides above and back below; none: null.
static func art(id: String) -> Texture2D:
	var at: int = EXTRAS.art.list.map(func(one: Array) -> String: return one[0]).find(id); return load("res://assets/paintings/box_truck_small_%d.webp" % at) if at>0 else null

static func extra_name(part: String, id: String) -> String:
	for one: Array in EXTRAS.get(part,{}).get("list",[]): if one[0]==id: return str(one[1])
	return ""

static func extra_price(part: String, id: String) -> int:
	for one: Array in EXTRAS.get(part,{}).get("list",[]): if one[0]==id: return int(one[2])
	return -1

const BODIES: Dictionary = {
	"open":{"name":"Open bed","room":1.0,"price":0,"model":""},
	"fuel_tank":{"name":"Fuel tank","room":0.88,"price":9500,"model":"fuel_tanker"},
	"milk_tank":{"name":"Milk tank","room":0.88,"price":8500,"model":"milk_tanker"},
	"box":{"name":"Closed box","room":0.90,"price":7000,"model":"refrigerated_truck"},
	"water_tank":{"name":"Water tank","room":0.88,"price":8000,"model":"water_tanker"},
	"trailer":{"name":"Trailer","room":1.0,"price":0,"model":"","fixed":true}
}

const BODY_PRICE: Array[float] = [0.45,1.0,1.8] # by frame

## The bodies a truck with an open bed can wear.
static func bodies() -> Array: return BODIES.keys().filter(func(b: String) -> bool: return not BODIES[b].has("fixed"))

## Truck and empty trailer together.
static func empty_mass(truck: int) -> float: return float(SPECS[truck].mass)+float(SPECS[truck].get("trailer",{}).get("mass",0.0))

static func count() -> int: return TRUCKS.size()

## What repairs, service and roadside help are reckoned from: less than the price of a big truck.
static func care_value(truck: int) -> float: return 900.0+float(TRUCKS[truck].price)*0.25

static func frame(truck: int) -> int: return int(TRUCKS[clampi(truck,0,TRUCKS.size()-1)].frame)

## Trucks sold with an open bed can change bodies, except the smallest ones.
static func can_change(truck: int) -> bool: return str(TRUCKS[truck].body)=="open" and frame(truck)>0 and not TRUCKS[truck].has("fixed")

## The model file that shows this truck.
static func model(truck: int, body: String) -> String:
	return str(TRUCKS[truck].get("model","")) if body==str(TRUCKS[truck].body) else str(BODIES[body].model)

static func body_price(truck: int, body: String) -> int:
	return roundi(float(BODIES[body].price)*BODY_PRICE[frame(truck)]/50.0)*50 if BODIES.has(body) else 0

## The body a load asks for, or "" when several will do.
static func body_for(cargo: String) -> String:
	return {"Fuel":"fuel_tank","Milk":"milk_tank"}.get(cargo,"")

static func carries(body: String, cargo: String, wanted: String = "") -> bool:
	if wanted!="" and body!=wanted and not (body=="trailer" and wanted=="box"): return false
	match body:
		"fuel_tank": return cargo=="Fuel"
		"milk_tank": return cargo=="Milk"
		"water_tank": return cargo=="Drinking water"
	return body_for(cargo)==""

static func is_tank(body: String) -> bool: return body.ends_with("_tank")
