class_name Places
extends RefCounted
## The kinds of stop on the maps: what each is called, what it sends and takes, how it looks.
## gives / takes hold cargo names of cargo_manifest.gd; missions.gd pairs them up.

const KINDS: Dictionary = {
	"camp":{"name":"Camp","gives":["Firewood"],"takes":["Food supplies","Drinking water","Medical supplies","Tents and blankets"]},
	"city_store":{"name":"City warehouse","gives":["Household goods","Electronics","Food supplies","Furniture"],"takes":["Furniture","Fresh fruit","Food supplies","Electronics","Vegetables"]},
	"clinic":{"name":"Clinic","gives":[],"takes":["Medical supplies","Drinking water"]},
	"dairy":{"name":"Dairy","gives":["Milk"],"takes":["Animal feed","Grass"]},
	"desert_store":{"name":"Desert warehouse","gives":["Household goods","Drinking water","Food supplies"],"takes":["Drinking water","Food supplies","Vegetables"]},
	"factory":{"name":"Factory","gives":["Machinery","Household goods","Fertiliser","Bricks"],"takes":["Steel","Machinery","Sand","Wood"]},
	"farm":{"name":"Farm","gives":["Vegetables","Fresh fruit","Grass","Grain"],"takes":["Fertiliser","Animal feed","Seeds"]},
	"feed_mill":{"name":"Animal food company","gives":["Animal feed"],"takes":["Grain","Grass"]},
	"fuel_co":{"name":"Fuel company","gives":["Fuel"],"takes":["Machinery"]},
	"harbour_store":{"name":"Harbour warehouse","gives":["Fish","Electronics","Machinery"],"takes":["Grain","Household goods","Fresh fruit"]},
	"hill_store":{"name":"Hill warehouse","gives":["Food supplies","Household goods","Fresh fruit"],"takes":["Food supplies","Vegetables","Household goods"]},
	"hotel":{"name":"Hotel","gives":[],"takes":["Food supplies","Furniture","Drinking water","Vegetables"]},
	"house":{"name":"Village house","gives":["Vegetables"],"takes":["Animal feed","Furniture","Household goods","Firewood"]},
	"jungle_store":{"name":"Jungle warehouse","gives":["Fresh fruit","Food supplies","Wood"],"takes":["Food supplies","Medical supplies","Household goods"]},
	"market":{"name":"Market","gives":["Vegetables","Household goods"],"takes":["Vegetables","Fresh fruit","Fish","Food supplies"]},
	"milk_plant":{"name":"Milk plant","gives":["Milk"],"takes":["Milk"]},
	"mine":{"name":"Mine","gives":["Stone","Coal"],"takes":["Machinery","Wood","Steel"]},
	"mine_store":{"name":"Canyon warehouse","gives":["Machinery","Food supplies"],"takes":["Food supplies","Steel","Household goods"]},
	"power":{"name":"Power station","gives":[],"takes":["Coal","Machinery","Steel"]},
	"pump":{"name":"Fuel pump","gives":[],"takes":["Fuel"]},
	"quarry":{"name":"Quarry","gives":["Stone","Sand"],"takes":["Machinery","Drinking water"]},
	"sawmill":{"name":"Sawmill","gives":["Wood","Furniture"],"takes":["Logs","Machinery"]},
	"school":{"name":"School","gives":[],"takes":["Books","Food supplies","Furniture","Drinking water"]},
	"site":{"name":"Building site","gives":[],"takes":["Bricks","Cement","Sand","Steel","Wood","Stone"]},
	"snow_store":{"name":"Snow warehouse","gives":["Food supplies","Household goods"],"takes":["Food supplies","Firewood","Medical supplies"]},
	"village_store":{"name":"Village warehouse","gives":["Grain","Fertiliser","Household goods","Seeds"],"takes":["Grain","Vegetables","Fertiliser","Household goods"]},
	"service":{"name":"Service centre","gives":[],"takes":[]},
	"gate":{"name":"Region tunnel","gives":[],"takes":[]}
}

const FUEL_BOARD := Vector4(-9.5,4.0,Roadside.YARD_DEPTH+0.4-0.985,2.8) # middle x, y, z and size of the price board of a pump

static func title(kind: String) -> String: return str(KINDS.get(kind,{"name":"Stop"}).name)

## Looks. front = metres from the back of the yard to the middle of the building.
const LOOK: Dictionary = {
	"camp":["",7.0],"city_store":["buildings/port_warehouse_blue",5.5],"clinic":["buildings/house_flat_roof",5.0],"dairy":["buildings/dairy_farm_yard",15.0],
	"desert_store":["buildings/tin_shed",7.0],"factory":["buildings/factory_small",7.0],"farm":["",6.0],"feed_mill":["buildings/industrial_silos",7.5],
	"fuel_co":["buildings/fuel_depot_tanks",7.5],"harbour_store":["buildings/port_warehouse_blue",5.5],"hill_store":["buildings/cargo_shed",6.5],"hotel":["buildings/flats_cream",7.0],
	"house":["buildings/house_roof_terrace",5.5],"jungle_store":["buildings/tin_shed",7.0],"market":["buildings/row_houses",8.5],"milk_plant":["buildings/factory_brick",15.0],
	"mine":["buildings/quarry",32.0],"mine_store":["buildings/store_depot",5.0],"power":["buildings/power_plant",19.5],"pump":["buildings/fuel_station",9.0],"quarry":["buildings/quarry",32.0],
	"sawmill":["buildings/sawmill",12.0],"school":["buildings/rural_school",7.0],"site":["buildings/building_site",6.0],"snow_store":["buildings/cargo_shed",6.5],"village_store":["buildings/store_depot",5.0]
}

## Draws the building behind the yard. The kit stands on the road's paved edge, z away from it.
static func build(k: SceneKit, place: Dictionary) -> void:
	if str(place.kind)=="service": ServiceHall.build(k); return
	var kind: String = place.kind; var back: float = Roadside.YARD_DEPTH+0.4
	var look: Array = LOOK.get(kind,["",6.0]); var pick: int = int(place.id)
	if str(look[0])!="":
		var file: String = look[0]
		if kind=="house": file = "buildings/"+["house_roof_terrace","indian_village_house","house_flat_roof","indian_house","mud_house","houses_stacked","small_farmhouse_blue"][pick%7]
		k.slab(0,-3.2,back+float(look[1]),22,3.15,minf(20.0,float(look[1])*2.0),Color("#8d8b84")) # level ground under it
		k.model(file,0,-0.05,back+float(look[1]))
	match kind:
		"camp":
			for q: float in [-7.0,0.0,7.0]:
				if k.real.has("shape:tent"): k.model("shape:tent",q,0,back+4.0+absf(q)*0.2,q*0.05); continue
				k.roof(q,0,back+4.0+absf(q)*0.2,4.6,2.8,5.4,Color(["#c46a3a","#6d8a5a","#d9c48a"][int(q/7.0)+1]))
			k.model("cargo/timber_stack",4.0,0,back+1.0); k.model("cargo/plastic_drum",-3.6,0,back+1.0); k.slab(0,-3.2,back+6,24,3.15,12,Color("#7f8a5c"))
		"farm":
			k.slab(0,-3.2,back+8,26,3.15,16,Color("#8a7a55")); k.box(-6,0,back+7,9,4.2,8,Color("#a5402f")); k.roof(-6,4.2,back+7,10,2.8,8.8,Color("#5b5f62")); k.model("buildings/small_farmhouse",6.5,0,back+6)
			for i in 3: k.model("cargo/round_hay_bale",0.0,0,back+3.0+i*1.6)
		"pump":
			for q: float in [-0.9,0.9]: k.box(-9.5+q,-0.6,back-0.88,0.2,3.2,0.2,Color("#54595c"))
			k.box(-9.5,FUEL_BOARD.y-FUEL_BOARD.w*0.5,back-0.85,FUEL_BOARD.w,FUEL_BOARD.w,0.24,Color("#7d1d1a")); k.picture("fuel_station_sign",-9.5,FUEL_BOARD.y,FUEL_BOARD.z,FUEL_BOARD.w,FUEL_BOARD.w)
		"fuel_co": k.model("buildings/gas_depot",22,-0.05,back+12.0); k.slab(22,-3.2,back+12,24,3.15,24,Color("#8d8b84"))
		"clinic": k.box(0,5.4,back+1.4,2.2,2.2,0.3,Color.WHITE); k.box(0,5.7,back+1.2,1.5,0.5,0.2,Color("#c43c33")); k.box(0,5.2,back+1.2,0.5,1.5,0.2,Color("#c43c33"))
		"market":
			for q: float in [-2.0,2.0]: k.model("roadside/market_stall",q,0,back+1.0)
			k.model("roadside/indian_tea_stall",-6.0,0,back+1.2); k.model("roadside/indian_food_cart",6.0,0,back+0.9)
	match kind:
		"hotel": k.standing("shop_dhaba",-7.2,back-0.2,4.8)
		"clinic": k.standing("shop_medical",-7.2,back-0.2,4.4)
		"market": k.standing("shop_sweets",-10.2,back-0.2,4.4); k.standing("shop_mobile",10.6,back+0.6,4.4)
		"village_store": k.standing("shop_general_store",-7.2,back-0.2,4.4)
	# Goods waiting at the edge of the yard.
	var give: Array = KINDS[kind].gives if KINDS.has(kind) else []
	if not give.is_empty():
		var item: String = {"Milk":"cargo/milk_churn","Animal feed":"cargo/sandbag","Vegetables":"cargo/market_crate_fruit","Fresh fruit":"cargo/market_crate_fruit","Fuel":"cargo/metal_drum_blue","Wood":"cargo/timber_stack","Grain":"cargo/sandbag","Sand":"cargo/sand_heap","Stone":"cargo/rubble_heap"}.get(give[0],"cargo/pallet_with_boxes")
		for i in 4: k.model(item,8.0+float(i%2)*1.4,0,back-0.2+float(i/2)*1.2)
