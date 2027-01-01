class_name Hamlets
extends RefCounted
## Small settlements beside every road, so that a drive is never empty for long: market, spare parts, homes, dhaba, school or temple,
## goods yard. Only models that the game has anyway. Places and contents follow from region, road and metre, so they are the same on every visit.

const EVERY := Vector2(300.0,560.0) # metres from one to the next
const HALF: float = 33.0 # metres along the road that one takes up each way
const KINDS: Array = [["homes","homes","market","dhaba","dhaba","parts","civic"],["homes","dhaba","parts","market"],["market","market","parts","parts","depot","civic"],["homes","depot","dhaba","parts"],["homes","homes","dhaba","parts"],
	["homes","homes","homes","market","market","civic","parts"],["homes","market","market","dhaba","parts"],["homes","dhaba","parts","depot"],["depot","depot","parts","parts","market","dhaba"],["homes","homes","market","market","dhaba","parts"]]
const HOUSES: Array = [["house_on_slope","small_farmhouse","house_flat_roof","small_farmhouse_blue"],["mud_house"],["house_roof_terrace","houses_stacked","row_houses"],["thatched_hut","small_farmhouse","house_on_slope"],["small_farmhouse","house_on_slope","small_farmhouse_blue"],
	["mud_house","indian_village_house","house_flat_roof","small_farmhouse","indian_house"],["thatched_hut","small_farmhouse_blue","house_flat_roof"],["mud_house","house_flat_roof"],["row_houses","houses_stacked","house_flat_roof"],["thatched_hut","mud_house","small_farmhouse"]]
const TREE: Array[String] = ["pine_tree","palm_tree","broadleaf_tree","broadleaf_tree_large","pine_tree_snowy","broadleaf_tree_large","coconut_palm","dead_tree","broadleaf_tree","tropical_tree"]
const PARTS_BOARDS: Array[String] = ["shop_truck_repair","shop_tyre","shop_shakti_spares","shop_truck_repair","shop_tyre","shop_truck_repair","shop_tyre","shop_truck_repair","shop_shakti_spares","shop_sahyadri_tyres"]
const DHABA_BOARDS: Array[String] = ["shop_dhaba","shop_dhaba","shop_safar_dhaba","shop_safar_dhaba","shop_dhaba","shop_dhaba","shop_malabar_cafe","shop_safar_dhaba","shop_safar_dhaba","shop_malabar_cafe"]
## Roads that are full of houses already.
const FULL: Array[String] = ["highstreet","oldtown","towers","docks","containers","railyard","fair","skitown"]

## All settlements of a road: [{"s","left","right"}].
static func along(w: Node) -> Array:
	var out: Array = []; var length: float = w.drawn_length()
	if str(w.map.roads[w.road_id].scenery) in FULL: return out
	var rng := RandomNumberGenerator.new(); rng.seed = 90001+int(w.region_id)*7919+int(w.road_id)*104729; var s: float = rng.randf_range(150.0,330.0); var kinds: Array = KINDS[w.region_id]; var was: String = ""
	while s<length-130.0:
		var pair: Array = []
		for k in 2:
			var kind: String = was
			while kind==was or pair.has(kind): kind = kinds[rng.randi()%kinds.size()]
			pair.append(kind); was = kind
		var here: float = s
		for k in 7: # a little further on if a bridge, a junction or a stop is in the way
			if _room(w,here): out.append({"s":here,"left":pair[0],"right":pair[1]}); s = here; break
			here += 22.0
		s += rng.randf_range(EVERY.x,EVERY.y)
	return out

static func _room(w: Node, s: float) -> bool:
	if s>w.drawn_length()-110.0 or not w.mouth_near(s,78.0).is_empty(): return false
	for step: float in [-HALF,0.0,HALF]: if w._is_bridge(s+step) or w._is_tunnel(s+step): return false
	for place: Dictionary in w.map.place_on(w.road_id): if absf(float(place.s)-s)<74.0: return false
	for bay: Dictionary in w._turning_bays: if absf(float(bay.center)-s)<80.0: return false
	for bridge: Dictionary in w._bridges: if s>float(bridge.branch_start)-50.0 and s<float(bridge.branch_end)+50.0: return false
	return true

var _w: Node
var _big := SceneKit.new()
var _small := SceneKit.new()
var _s: float
var _side: float
var _rng := RandomNumberGenerator.new()
var _taken: Array[Vector3] = []

static func build(w: Node, chunk: Node3D, start: float, end: float) -> void:
	var it: Hamlets = null; var places: Array = []
	for h: Dictionary in w.hamlets():
		if float(h.s)<start or float(h.s)>=end: continue
		if it==null: it = Hamlets.new(); it._w = w; it._big.real = RealModels.table(w.region_id); it._small.real = it._big.real
		for side: float in [-1.0,1.0]:
			it._s = float(h.s); it._side = side; it._rng.seed = int(float(h.s)*10.0)*17+int(w.road_id)*911+int(side)*5+int(w.region_id)*77; it._taken.clear(); it.call("_"+str(h.left if side<0.0 else h.right)); places.append_array(it._taken)
	if it==null: return
	chunk.set_meta("hamlet",places) # x, radius, z of everything, for the test
	it._big.flush(chunk,"Hamlet",300.0); it._small.flush(chunk,"Small",120.0)

## One thing `along` metres from the middle and `out` metres from the road's edge, facing the road. False where the land has no room.
func _put(model: String, along: float, out: float, room: float, yaw: float = 0.0, size: float = 1.0, small: bool = false, board: String = "", wide: float = 0.0) -> bool:
	if model.begins_with("vehicle:") and _w.region_id==1: return false # the desert's picture memory is full, and nobody parks in the sun
	var s: float = _s+along
	if out<14.5 and int(_w.region_id) not in [2,8]: out -= 2.6 # cities have a footpath and a wall in between
	if s<20.0 or s>_w.drawn_length()-20.0 or _w._near_picture(s,room-4.0) and out<17.0+room: return false
	var at: Vector3 = _w._point(s,_side*(_w._half_at(s)+out)); var level: float = at.y; var low: float = 1.0e9; var high: float = -1.0e9
	for q: Vector2 in [Vector2.ZERO,Vector2(room,0),Vector2(-room,0),Vector2(0,room),Vector2(0,-room)]:
		var y: float = _w.land.height(at.x+q.x*0.8,at.z+q.y*0.8); low = minf(low,y); high = maxf(high,y)
	if low-level<-3.4 or high-level>3.6 or high-low>(1.7 if room>3.0 else 0.9) or _w._in_water(at,room): return false
	for t: Vector3 in _taken: if Vector2(t.x-at.x,t.z-at.z).length()<(t.y+room)*0.86: return false
	var line: PackedVector3Array = _w._positions; var near: int = int(s/_w.SAMPLE_STEP)
	for i in range(maxi(0,near-40),mini(line.size(),near+40),2): if Vector2(line[i].x-at.x,line[i].z-at.z).length()<float(_w._widths[i])*0.5+5.0+room*0.6: return false
	at.y = _w.land.height(at.x,at.z)-0.06; _taken.append(Vector3(at.x,room,at.z)); var kit: SceneKit = _small if small else _big
	if room>3.0: at.y = lerpf(at.y,high,0.6)-0.04
	kit.spot(at,Vector3(_w._main_pose(s).right)*_side); kit.shade = _rng.randf_range(0.93,1.06)
	if room>3.0 and high-low>0.25: kit.box(0,-2.6,0,room*1.75,2.62,room*1.6,Color("#8d8475")) # a plinth on sloping land
	if board!="": kit.standing(board,0,0,wide)
	elif model!="": kit.model(model,0,0,0,yaw,size)
	if not kit.real.is_empty() and (model.contains("stall") or model.contains("food_cart") or model.contains("bus_shelter")): kit.model("bulb",0,0,-1.1) # a lamp under the front of its roof
	return true

func _house(along: float, out: float) -> void:
	var list: Array = HOUSES[_w.region_id]; _put("buildings/"+list[_rng.randi()%list.size()],along,out,5.4)
func _tree(along: float, out: float) -> void: _put("nature/"+TREE[_w.region_id],along,out,1.6,_rng.randf()*6.0,_rng.randf_range(0.7,1.0))
func _bits(model: String, along: float, out: float, count: int, gap: float, size: float = 1.0) -> void:
	for i in count: _put(model,along+(float(i)-float(count-1)*0.5)*gap+_rng.randf_range(-0.15,0.15),out+_rng.randf_range(-0.3,0.3),0.35,_rng.randf()*1.2-0.6,size,true)

func _market() -> void:
	for i in 5:
		var x: float = -15.0+float(i)*6.2+_rng.randf_range(-0.5,0.5)
		_put("roadside/market_stall" if i!=2 else "roadside/indian_food_cart",x,11.5+_rng.randf_range(0.0,0.9),1.7)
		_bits("cargo/market_crate_fruit",x+_rng.randf_range(-0.5,0.5),9.8,2,0.75)
	_put("roadside/indian_tea_stall",19.0,12.2,2.2); _put("cargo/hand_cart",15.0,10.4,1.3,1.3,1.0,true); _bits("cargo/sandbag",-20.0,10.6,3,0.7); _put("roadside/solar_lamp",-1.0,15.2,0.8)
	_house(-14.0,22.5); _house(3.0,23.5); _house(18.0,22.0); _tree(-23.0,14.5); _tree(25.0,15.5)

func _parts() -> void:
	var desert: bool = _w.region_id==1 # its picture memory is nearly full: only things whose pictures are there already
	_put("buildings/"+("mud_house" if desert else "tin_shed" if _rng.randf()<0.5 else "roadside_shop"),0.0,20.5,6.2); _put("",-11.0,11.0,2.2,0.0,1.0,false,PARTS_BOARDS[_w.region_id],5.0)
	_bits("workshop/tyre_pile",-6.5,13.0,3,1.05); _bits("workshop/tyre_pile",6.4,12.4,2,1.05); _bits("cargo/metal_drum_blue" if desert else "workshop/oil_drum",9.8,13.6,3,0.72)
	if not desert: _put("workshop/engine_hoist",2.6,12.2,1.1,0.5,1.0,true); _put("workshop/workbench",-2.2,12.9,1.2,0.0,1.0,true); _bits("workshop/gas_cylinder",-13.8,13.8,2,0.5)
	_put("vehicle:tipper_truck" if not desert and _rng.randf()<0.5 else "vehicle:indian_bus",17.5,14.0,3.6,1.35); _put("vehicle:scooter",-16.5,12.2,1.0,0.7,1.0,true)
	_house(-19.0,22.5); _tree(-26.0,15.0); _tree(26.0,18.0); _bits("cargo/wooden_crate_large",12.6,18.0,2,1.2)

func _homes() -> void:
	_house(-20.0,15.5+_rng.randf()*5.0); _house(-3.5,16.5+_rng.randf()*6.0); _house(13.5,15.5+_rng.randf()*5.0); _house(27.0,20.0)
	_put("roadside/village_well_windlass",5.2,11.6,1.3); _bits("cargo/round_hay_bale",-11.8,12.2,2,1.5); _put("cargo/hand_cart",21.0,11.2,1.3,1.1,1.0,true); _bits("cargo/milk_churn",-1.0,10.6,3,0.5); _put("vehicle:scooter",9.4,11.0,1.0,0.9,1.0,true)
	_tree(-28.0,12.5); _tree(-11.5,23.5); _tree(20.5,24.0); _bits("nature/bush_green" if _w.region_id not in [1,7] else "nature/bush_dry",-16.0,10.8,2,2.4,0.8)

func _dhaba() -> void:
	_put("buildings/old_general_store" if _w.region_id!=1 else "buildings/mud_house",0.0,21.0,6.0); _put("",11.5,11.2,2.2,0.0,1.0,false,DHABA_BOARDS[_w.region_id],5.0); _put("roadside/indian_tea_stall",-10.5,12.4,2.2)
	for i in 3: # string beds and tables in front
		if _put("",-3.2+float(i)*3.1,12.6+0.4*float(i%2),1.1,0.0,1.0,true): _small.box(0,0.42,0,1.9,0.08,0.95,Color("#b58a55")); _small.box(-0.85,0,-0.38,0.08,0.45,0.08,Color("#6b4a2e")); _small.box(0.85,0,-0.38,0.08,0.45,0.08,Color("#6b4a2e")); _small.box(-0.85,0,0.38,0.08,0.45,0.08,Color("#6b4a2e")); _small.box(0.85,0,0.38,0.08,0.45,0.08,Color("#6b4a2e"))
	_bits("cargo/plastic_drum",-14.2,13.0,2,0.8); _bits("cargo/milk_churn" if _w.region_id==1 else "workshop/gas_cylinder",6.0,15.0,2,0.5); _put("vehicle:auto_rickshaw",17.5,11.8,1.6,0.8); _put("vehicle:scooter",-17.0,11.4,1.0,-0.5,1.0,true)
	_house(-18.0,22.0); _house(17.0,23.0); _tree(-24.0,13.5); _tree(8.0,26.0); _tree(25.5,13.0)

func _civic() -> void:
	if _rng.randf()<0.5: _put("buildings/rural_school",0.0,22.0,8.0)
	else: _put("buildings/"+("hindu_temple_striped" if _rng.randf()<0.5 else "hindu_temple_white"),0.0,20.0,6.0); _bits("cargo/market_crate_fruit",-5.5,11.2,3,0.8)
	_put("roadside/bus_shelter",12.0,10.4,1.8); _put("roadside/market_stall",-12.5,11.8,1.7); _put("roadside/solar_lamp",7.0,11.5,0.8)
	_tree(-9.5,14.5); _tree(17.5,15.0); _tree(-20.0,13.0); _house(-20.0,22.0); _house(20.0,22.5)

func _depot() -> void:
	_put("buildings/"+("cargo_shed" if _rng.randf()<0.5 else "store_depot"),0.0,20.5,6.2); _bits("cargo/pallet_with_boxes",-7.5,13.0,3,1.6); _bits("cargo/wooden_crate_large",7.2,12.6,3,1.3); _bits("cargo/metal_drum_blue",11.8,13.4,4,0.75)
	_put("cargo/timber_stack",-12.4,13.4,1.4); _put("buildings/container_orange",16.5,15.5,3.2,1.5); _put("vehicle:forklift",2.0,12.6,1.6,1.1); _put("vehicle:tipper_truck",-19.0,14.5,3.6,1.5); _tree(25.0,14.0); _house(-22.0,24.0)

## Where people stand: a few steps apart in front of both sides, {"at","to"}.
static func people(w: Node, h: Dictionary) -> Array:
	var out: Array = []
	for q: Array in [[-7.5,-1.0],[5.0,1.0],[-13.0,1.0],[9.0,-1.0]]:
		var s: float = float(h.s)+float(q[0]); var at: Vector3 = w._point(s,float(q[1])*(w._half_at(s)+(9.6 if int(w.region_id) in [2,8] else 7.4))); var y: float = w.land.height(at.x,at.z)
		if absf(y-at.y)<2.5 and not w._in_water(at,1.0): out.append({"at":Vector3(at.x,y-0.02,at.z),"to":-Vector3(w._main_pose(s).right)*float(q[1])})
	return out
