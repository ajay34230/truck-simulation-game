class_name RealModels
extends RefCounted
## Approved realistic models in place of the plain ones (steps P02.7, P07.8, P07.11), region by region. The names of
## the old models and shapes stay in places.gd and scenery.gd; this table says what stands there instead.
## Two kinds of files: Grab3D models share one shader and two stacks of 27 photo surfaces (ground/kit_c, kit_n) and
## have a far version; Mint models bring their own small pictures.
const FOLDER := "res://assets/realism/models/"
const KIT := "res://assets/realism/ground/"
## Metres from which a building shows its far version.
const FAR: float = 95.0
## Per region: old model or "shape:" of scenery.gd -> variants of [file, size, turn, height]. A file with "_far" is
## light enough to stand in hundreds.
const DESERT := {
	"nature/rock_large":[["namaqualand_boulder_04",1.1,0.0,-0.15],["boulder_01",1.7,1.0,-0.1],["namaqualand_boulder_04",0.7,2.4,-0.15]],
	"nature/bush_dry":[["wild_rooibos_bush_a",3.4,0.0,-0.02],["wild_rooibos_bush_b",3.6,0.0,-0.02],["wild_rooibos_bush_c",3.8,0.0,-0.02],["searsia_lucida_b",1.0,0.0,-0.03]],
	"nature/bush_green":[["searsia_lucida_a",1.5,0.0,-0.03],["searsia_lucida_b",1.6,1.0,-0.03]],
	"nature/palm_tree":[["date_palm_tree_far",1.25,0.0,-0.1]],"nature/coconut_palm":[["date_palm_tree_far",1.4,1.0,-0.1]],
	"nature/dead_tree":[["dead_tree_far",1.1,0.0,-0.1],["island_tree_02",1.5,0.0,-0.05]],"nature/cactus":[["island_tree_02",1.3,0.0,-0.05],["searsia_lucida_a",1.3,0.0,-0.03]],
	"nature/pine_tree":[["island_tree_02",1.6,0.0,-0.05]],"nature/broadleaf_tree":[["island_tree_02",1.7,0.0,-0.05]],"nature/broadleaf_tree_large":[["island_tree_02",2.1,0.0,-0.05]],
	"roadside/market_stall":[["market_stall",1.0,0.0,0.0],["bazaar_awning_stall",1.0,0.0,0.0]],"roadside/indian_tea_stall":[["bazaar_awning_stall",1.0,0.0,0.0]],
	"buildings/mud_house":[["mudbrick_house",1.35,0.0,-0.05],["desert_adobe_house",1.2,0.0,-0.05]],"buildings/house_flat_roof":[["adobe_house",1.0,0.0,-0.05],["pakistani_village_house",1.2,0.0,-0.05]],
	"buildings/house_roof_terrace":[["town_house",1.0,0.0,-0.05]],"buildings/indian_village_house":[["pakistani_village_house",1.2,0.0,-0.05]],"buildings/indian_house":[["indian_haveli_mansion",1.0,0.0,-0.05]],
	"buildings/houses_stacked":[["mudbrick_house",1.5,0.0,-0.05]],"buildings/small_farmhouse_blue":[["desert_adobe_house",1.4,0.0,-0.05]],"buildings/small_farmhouse":[["desert_adobe_house",1.4,0.0,-0.05]],
	"buildings/tin_shed":[["industrial_metal_warehouse",1.0,0.0,-0.05]],"buildings/fuel_station":[["petrol_pump_station",1.45,0.0,-0.05]],"buildings/flats_cream":[["indian_haveli_mansion",1.25,0.0,-0.05]],
	"buildings/row_houses":[["indian_haveli_mansion",1.1,0.0,-0.05]],"buildings/dairy_farm_yard":[["dairy_cow_shed",1.6,0.0,-0.05]],
	"buildings/power_plant":[["power_plant",0.9,0.0,-0.05]],"buildings/industrial_silos":[["grain_bin",1.6,0.0,-0.05]],"buildings/factory_small":[["factory",0.45,0.0,-0.05]],"buildings/factory_brick":[["factory",0.6,0.0,-0.05]],
	"buildings/fuel_depot_tanks":[["factory_liquid_tank_pair",4.0,0.0,-0.05]],"buildings/gas_depot":[["factory_liquid_tank_pair",4.6,1.57,-0.05]],
	"shape:fort":[["indian_haveli_mansion",1.6,0.0,-0.1]],"roadside/indian_food_cart":[["market_stall",0.8,0.0,0.0]],"buildings/indian_grocery_shop":[["roadside_dhaba_restaurant",0.7,0.0,-0.05]],
	"shape:camels":[["dromedary_camel",1.0,0.0,-0.03]],
	"shape:turbine":[["wind_turbine",2.6,0.0,-0.3]],"shape:pylon":[["power_line_tower",1.3,0.0,-0.2]],"shape:mud house":[["mudbrick_house",1.25,0.0,-0.05],["desert_adobe_house",1.2,0.0,-0.05]],
	"shape:tent":[["desert_nomad_tent",1.2,0.0,-0.05]],"shape:broken wall":[["mudbrick_courtyard_wall",1.6,0.0,-0.1]]
}
const TREES := [["card:gulmohar:4",8.5,0.0,-0.1],["card:tropical_A:1",9.0,0.5,-0.1],["card:gulmohar:7",7.5,0.9,-0.1],["card:tropical_B:2",8.0,0.3,-0.1],["card:coconut:0",10.0,0.0,-0.1]]
const VILLAGES := {
	"nature/broadleaf_tree":TREES,"nature/broadleaf_tree_large":[["card:tropical_A:1",11.0,0.0,-0.1],["card:gulmohar:8",9.5,0.5,-0.1],["card:tropical_B:2",10.0,0.0,-0.1]],"nature/tropical_tree":[["card:tropical_A:0",12.0,0.0,-0.1],["card:tropical_B:0",12.0,0.0,-0.1]],
	"nature/pine_tree":[["card:tropical_A:1",9.0,0.0,-0.1],["card:tropical_B:2",8.0,0.0,-0.1]],"nature/coconut_palm":[["card:coconut:1",10.0,0.0,-0.1],["card:coconut:7",9.0,0.0,-0.1]],"nature/palm_tree":[["card:coconut:5",10.0,0.0,-0.1],["card:coconut:3",11.0,0.0,-0.1]],
	"nature/bush_green":[["searsia_lucida_a",0.9,0.0,-0.03],["searsia_lucida_b",1.0,1.0,-0.03]],"nature/bush_dry":[["wild_rooibos_bush_c",3.0,0.0,-0.02]],"nature/rock_large":[["namaqualand_boulder_04",0.8,0.0,-0.15]],
	"roadside/market_stall":[["market_stall",1.0,0.0,0.0],["bazaar_awning_stall",1.0,0.0,0.0]],
	"buildings/mud_house":[["mudbrick_house",1.35,0.0,-0.05],["pakistani_village_house",1.1,0.0,-0.05]],"buildings/indian_village_house":[["pakistani_village_house",1.2,0.0,-0.05],["mudbrick_house",1.4,0.0,-0.05]],"buildings/house_flat_roof":[["adobe_house",1.0,0.0,-0.05],["pakistani_village_house",1.2,0.0,-0.05]],
	"buildings/small_farmhouse":[["pakistani_village_house",1.15,0.0,-0.05]],"buildings/small_farmhouse_blue":[["mudbrick_house",1.4,0.0,-0.05]],"buildings/indian_house":[["town_house",1.0,0.0,-0.05]],"buildings/houses_stacked":[["town_house",1.0,0.0,-0.05]],"buildings/house_roof_terrace":[["town_house",1.0,0.0,-0.05]],
	"buildings/row_houses":[["adobe_house",1.2,0.0,-0.05]],"buildings/tin_shed":[["industrial_metal_warehouse",0.75,0.0,-0.05]],"buildings/fuel_station":[["petrol_pump_station",1.45,0.0,-0.05]],"buildings/dairy_farm_yard":[["dairy_cow_shed",1.6,0.0,-0.05]],
	"buildings/industrial_silos":[["grain_bin",1.6,0.0,-0.05]],"buildings/old_general_store":[["roadside_dhaba_restaurant",1.35,0.0,-0.05]],"buildings/indian_grocery_shop":[["roadside_dhaba_restaurant",0.7,0.0,-0.05]],
	"roadside/power_pole_wood":[["power_pole",0.95,0.0,-0.1]],"buildings/power_line_tower":[["power_line_tower",1.3,0.0,-0.2]],"shape:pylon":[["power_line_tower",1.3,0.0,-0.2]],"shape:mud house":[["mudbrick_house",1.25,0.0,-0.05],["pakistani_village_house",1.1,0.0,-0.05]],
	"shape:crop":[["field:wheat",1.0,0.0,0.0],["field:crop",1.0,0.0,0.0]],"shape:mustard crop":[["field:mustard",1.0,0.0,0.0]],"shape:cane crop":[["field:cane",1.0,0.0,0.0]],"shape:round":TREES,"shape:tent":[["bazaar_awning_stall",1.15,0.0,0.0]],"shape:reeds":[["field:reeds",1.0,0.0,0.0]],
	"buildings/gas_depot":[["factory_liquid_tank_pair",4.6,1.57,-0.05]],"buildings/fuel_depot_tanks":[["factory_liquid_tank_pair",4.0,0.0,-0.05]],
	"roadside/bus_shelter":[["bus_stop_shelter",1.0,0.0,0.0]],"roadside/village_well_windlass":[["cast_iron_hand_pump",1.0,0.0,0.0]],"buildings/hindu_temple_striped":[["south_indian_hindu_temple",0.55,0.0,-0.05]],"buildings/hindu_temple_white":[["south_indian_hindu_temple",0.5,0.0,-0.05]]
}
## Houses, shops and roadside things that fit any green region; each region adds its plants and its own houses.
const GREEN := {
	"nature/bush_green":[["searsia_lucida_a",0.9,0.0,-0.03],["searsia_lucida_b",1.0,1.0,-0.03]],"nature/bush_dry":[["wild_rooibos_bush_c",3.0,0.0,-0.02]],"nature/rock_large":[["namaqualand_boulder_04",1.0,0.0,-0.15]],
	"roadside/market_stall":[["market_stall",1.0,0.0,0.0],["bazaar_awning_stall",1.0,0.0,0.0]],"roadside/bus_shelter":[["bus_stop_shelter",1.0,0.0,0.0]],"roadside/village_well_windlass":[["cast_iron_hand_pump",1.0,0.0,0.0]],
	"buildings/hindu_temple_striped":[["south_indian_hindu_temple",0.55,0.0,-0.05]],"buildings/hindu_temple_white":[["south_indian_hindu_temple",0.5,0.0,-0.05]],
	"buildings/tin_shed":[["industrial_metal_warehouse",0.75,0.0,-0.05]],"buildings/fuel_station":[["petrol_pump_station",1.45,0.0,-0.05]],"buildings/old_general_store":[["roadside_dhaba_restaurant",1.35,0.0,-0.05]],"buildings/indian_grocery_shop":[["indian_kirana_grocery_shop",1.0,0.0,-0.05]],
	"roadside/power_pole_wood":[["power_pole",0.95,0.0,-0.1]],"buildings/power_line_tower":[["power_line_tower",1.3,0.0,-0.2]],"shape:pylon":[["power_line_tower",1.3,0.0,-0.2]],"buildings/fuel_depot_tanks":[["factory_liquid_tank_pair",4.0,0.0,-0.05]],"buildings/gas_depot":[["factory_liquid_tank_pair",4.6,1.57,-0.05]],
	"shape:crop":[["field:crop",1.0,0.0,0.0]],"shape:reeds":[["field:reeds",1.0,0.0,0.0]],"shape:tent":[["bazaar_awning_stall",1.15,0.0,0.0]],
	"buildings/dairy_farm_yard":[["dairy_cow_shed",1.6,0.0,-0.05]],"buildings/sawmill":[["industrial_metal_warehouse",1.0,0.0,-0.05]],"nature/banana_plant":[["card:tropical_A:0",4.5,0.0,-0.1]],"nature/bamboo":[["card:tropical_B:1",7.0,0.0,-0.1]]
}
const PINES := [["pine_tree_01_b_far",0.62,0.0,-0.1],["pine_tree_01_c_far",0.55,1.0,-0.1],["fir_tree_01_a_far",0.52,0.4,-0.1],["fir_tree_01_b_far",0.60,0.0,-0.1]]
const JUNGLE := [["card:tropical_B:2",13.0,0.0,-0.1],["card:tropical_A:1",11.0,0.5,-0.1],["card:tropical_B:1",12.0,0.3,-0.1]]
const SNOWY := [["card:snowy_conifers:0",10.0,0.0,-0.1],["card:snowy_conifers:1",8.5,0.5,-0.1],["card:snowy_conifers:2",8.5,0.9,-0.1]]
const HILL_HOMES := [["bangladeshi_village_house",1.25,0.0,-0.05],["kerala_style_house",0.85,0.0,-0.05]]
const TOWERS := [["facade:14:32:14",1.0,0.0,-1.0],["facade:15:45:13",1.0,0.0,-1.0],["facade:12:26:15",1.0,0.0,-1.0],["facade:16:38:12",1.0,0.0,-1.0]]
const BLOCKS := [["facade:12:16:11",1.0,0.0,-0.6],["facade:14:13:11",1.0,0.0,-0.6],["facade:11:19:11",1.0,0.0,-0.6]]
const WORKS := [["industrial_metal_warehouse",1.0,0.0,-0.05],["industrial_metal_warehouse",0.8,0.0,-0.05]]

## A block of flats or offices: photographed front on all four sides, windows lit after dark. "real:facade:WIDE:HIGH:DEEP" in metres.
static var _front: ShaderMaterial
static var _bulb: StandardMaterial3D
static var _pool: StandardMaterial3D
static var _night: float = 0.0
const FRONT := "shader_type spatial;
uniform sampler2DArray day : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray lit : source_color, repeat_enable, filter_linear_mipmap;
uniform float night = 0.0;
varying flat vec3 size;
varying flat float pick;
varying vec3 here;
varying vec3 side;
void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); here = VERTEX + vec3(0.5, 0.5, 0.5); side = NORMAL;
	vec3 o = MODEL_MATRIX[3].xyz; pick = fract(sin(dot(floor(o.xz + 0.5), vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	float kind = floor(pick * 4.999); float cells = kind < 3.0 ? 6.0 : 12.0; // windows across one picture, floors up one picture
	float across = abs(side.x) > 0.5 ? here.z * size.z : here.x * size.x; float wide = abs(side.x) > 0.5 ? size.z : size.x; float cell = kind < 3.0 ? 3.0 : 2.0;
	vec2 uv = vec2(across / wide * max(2.0, floor(wide / cell + 0.5)), (1.0 - here.y) * max(2.0, floor(size.y / 3.2 + 0.5))) / cells + vec2(kind < 3.0 ? 0.0 : 0.0, floor(pick * 31.0) / cells);
	float own = fract(pick * 17.0); vec3 paint = own < 0.24 ? vec3(0.80, 0.72, 0.56) : (own < 0.42 ? vec3(0.62, 0.70, 0.72) : (own < 0.60 ? vec3(0.78, 0.60, 0.48) : (own < 0.78 ? vec3(0.66, 0.72, 0.58) : vec3(0.82, 0.80, 0.75))));
	vec3 c = texture(day, vec3(uv, kind)).rgb; float l = dot(c, vec3(0.30, 0.55, 0.15)); float warm = clamp((c.r - c.b) * 14.0, 0.0, 1.0);
	c = mix(c, paint * clamp(l * 3.1, 0.15, 1.1), 0.80 * max(warm, smoothstep(0.20, 0.34, l)));
	if (side.y > 0.5) c = vec3(0.24, 0.23, 0.21); // flat roof
	else {
		float up = here.y * size.y; c *= mix(0.72, 1.0, smoothstep(0.0, 5.0, up)); if (size.y - up < 0.9) c = paint * 0.55;
		EMISSION = texture(lit, vec3(uv, kind)).rgb * night * step(0.9, size.y - up) * 1.7;
	}
	ALBEDO = c; ROUGHNESS = 0.8; SPECULAR = 0.3;
}"
static func facade(path: String) -> Array:
	if _front==null: _front = ShaderMaterial.new(); _front.shader = Shader.new(); _front.shader.code = FRONT; _front.set_shader_parameter("day",load(KIT+("facade_small.webp" if _small else "facade_c.webp"))); _front.set_shader_parameter("lit",load(KIT+"facade_lit.webp")); _front.set_shader_parameter("night",_night)
	var of: PackedStringArray = path.split(":"); var box := BoxMesh.new(); box.material = _front
	var size := Vector3(float(of[2]),float(of[3]),float(of[4])); return [[box,Transform3D(Basis.from_scale(size),Vector3.UP*size.y*0.5)]]

## A bare lamp on its wire and the light it throws on the ground; pale and lightless by day.
static func bulb() -> Array:
	if _bulb==null:
		_bulb = StandardMaterial3D.new(); _bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var fade := GradientTexture2D.new(); fade.width = 64; fade.height = 64; fade.fill = GradientTexture2D.FILL_RADIAL; fade.fill_from = Vector2(0.5,0.5); fade.fill_to = Vector2(1.0,0.5); fade.gradient = Gradient.new(); fade.gradient.set_color(0,Color.WHITE); fade.gradient.set_color(1,Color.BLACK); fade.gradient.add_point(0.45,Color(0.28,0.28,0.28))
		_pool = StandardMaterial3D.new(); _pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; _pool.albedo_texture = fade; _pool.no_depth_test = false
	_light_bulbs(); var ball := SphereMesh.new(); ball.radius = 0.06; ball.height = 0.12; ball.radial_segments = 8; ball.rings = 4; ball.material = _bulb
	var disc := PlaneMesh.new(); disc.size = Vector2(9,9); disc.material = _pool
	return [[ball,Transform3D(Basis.IDENTITY,Vector3.UP*2.05)],[disc,Transform3D(Basis.IDENTITY,Vector3.UP*0.14)]]
static func _light_bulbs() -> void:
	if _bulb!=null: _bulb.albedo_color = Color(0.72,0.72,0.68).lerp(Color(1.0,0.86,0.60),_night); _pool.albedo_color = Color(0.95,0.66,0.32)*_night
static var dark: float = 0.0 # 0 by day, 1 when the traffic has its lamps on
static func set_night(amount: float, share: float) -> void:
	dark = clampf(amount*1.7,0.0,1.0)
	if is_equal_approx(_night,amount*share): return
	_night = amount*share; _light_bulbs()
	if _front!=null: _front.set_shader_parameter("night",_night)

static func _homes(list: Array) -> Dictionary:
	var out: Dictionary = {}
	for old: String in ["mud_house","indian_village_house","house_flat_roof","small_farmhouse","small_farmhouse_blue","thatched_hut","house_on_slope","indian_house"]: out["buildings/"+old] = list
	return out
static func _trees(list: Array, more: Array = []) -> Dictionary:
	var out: Dictionary = {}
	for old: String in ["pine_tree","pine_tree_tall","pine_tree_snowy","broadleaf_tree","broadleaf_tree_large","tropical_tree","cecropia_tree","dead_tree"]: out["nature/"+old] = list
	for old: String in ["coconut_palm","palm_tree"]: out["nature/"+old] = more if not more.is_empty() else list
	return out
static func _with(parts: Array) -> Dictionary:
	var out: Dictionary = {}
	for p: Dictionary in parts: out.merge(p,true)
	return out
static func _all() -> Dictionary:
	var palms: Array = [["card:coconut:0",10.0,0.0,-0.1],["card:coconut:1",9.0,0.4,-0.1],["card:coconut:7",10.0,0.0,-0.1]]; var stone := func(file: String, size: float) -> Dictionary: return {"nature/rock_large":[[file,size,0.0,-0.15]],"nature/rock_snowy":[[file,size*0.6,0.0,-0.1]]}
	var dry: Dictionary = DESERT.duplicate(); dry.erase("shape:camels"); dry.merge({"buildings/thatched_hut":[["desert_adobe_house",1.2,0.0,-0.05]],"roadside/bus_shelter":[["bus_stop_shelter",1.0,0.0,0.0]]})
	var all: Dictionary = {1:DESERT.duplicate(),5:VILLAGES.duplicate(),7:dry,
		0:_with([GREEN,_trees(PINES),_homes(HILL_HOMES),{"buildings/house_on_slope":[["kerala_style_house",0.85,0.0,-0.05]]}]),
		3:_with([GREEN,_trees(JUNGLE+[["tree_small_02_far",2.2,0.0,-0.1]]),_homes([["kutcha_house",1.5,0.0,-0.05],["bangladeshi_village_house",1.2,0.0,-0.05]]),{"nature/pine_tree":PINES,"nature/pine_tree_tall":PINES}]),
		4:_with([GREEN,_trees(SNOWY),_homes(HILL_HOMES),stone.call("rock_moss_set_01",0.9)]),
		6:_with([GREEN,_trees([["card:tropical_A:1",9.0,0.0,-0.1],["card:tropical_B:1",10.0,0.0,-0.1]],palms),_homes([["kerala_style_house",0.9,0.0,-0.05],["kutcha_house",1.5,0.0,-0.05]])]),
		2:_with([GREEN,_trees([["card:gulmohar:4",8.0,0.0,-0.1],["card:tropical_A:1",9.0,0.5,-0.1],["card:gulmohar:7",7.5,0.9,-0.1]],palms),{"shape:shop front":[["facade:11.3:6.4:10.3",1.0,0.0,0.0],["facade:11.3:7.4:10.3",1.0,0.0,0.0]],"shape:tower":TOWERS,"shape:flat block":BLOCKS,"buildings/flats_cream":BLOCKS,"buildings/flats_teal":BLOCKS,"buildings/houses_stacked":[["facade:9:10:9",1.0,0.0,-0.4]],"buildings/house_roof_terrace":[["facade:10:7:9",1.0,0.0,-0.4],["facade:9:10:8",1.0,0.0,-0.4]],"buildings/row_houses":[["facade:13:7:8",1.0,0.0,-0.4]],"buildings/indian_house":[["facade:10:7:9",1.0,0.0,-0.4]],"buildings/house_flat_roof":[["facade:10:7:8",1.0,0.0,-0.4]],"buildings/cargo_shed":WORKS,"buildings/store_depot":WORKS}]),
		8:_with([GREEN,_trees([["card:tropical_A:1",8.0,0.0,-0.1],["card:gulmohar:8",7.0,0.5,-0.1]],palms),{"shape:warehouse":WORKS,"shape:mill hall":WORKS,"shape:flat block":BLOCKS,"shape:tower":BLOCKS,"buildings/flats_cream":BLOCKS,"buildings/flats_teal":BLOCKS,"buildings/houses_stacked":[["facade:9:10:9",1.0,0.0,-0.4]],"buildings/house_flat_roof":[["facade:10:7:8",1.0,0.0,-0.4]],"buildings/row_houses":[["facade:13:7:8",1.0,0.0,-0.4]],"buildings/cargo_shed":WORKS,"buildings/store_depot":WORKS,"buildings/factory_small":WORKS,"buildings/industrial_silos":[["grain_bin",1.6,0.0,-0.05]],"buildings/power_plant":[["power_plant",0.9,0.0,-0.05]]}]),
		9:_with([GREEN,_trees(JUNGLE+palms.slice(0,1),palms),_homes([["kutcha_house",1.5,0.0,-0.05],["kerala_style_house",0.9,0.0,-0.05]]),stone.call("rock_moss_set_01",0.9)])}
	all[7]["shape:slab"] = [["namaqualand_boulder_04",6.0,0.0,-0.25],["namaqualand_boulder_04",4.8,1.3,-0.2]]; all[4]["shape:slab"] = [["rock_moss_set_01",4.6,0.0,-0.15],["rock_moss_set_01",3.8,1.5,-0.15]]; all[0]["shape:slab"] = [["namaqualand_boulder_04",5.0,0.0,-0.25],["namaqualand_boulder_04",3.9,1.3,-0.2]]
	for id: int in [0,9]: all[id]["shape:terrace"] = [["field:crop",1.0,0.0,0.0],["field:mustard",1.0,0.0,0.0]]
	for id: int in [0,7]: all[id]["shape:broken wall"] = [["mudbrick_courtyard_wall",1.6,0.0,-0.1]]; all[id]["shape:fort"] = [["indian_haveli_mansion",1.6,0.0,-0.1]]
	for id: int in [3,9,0]: all[id]["shape:wood cabin"] = [["kutcha_house",1.5,0.0,-0.05]]
	all[6]["shape:fish house"] = [["kutcha_house",1.5,0.0,-0.05]]
	for id: int in all: all[id]["bulb"] = [["bulb",1.0,0.0,0.0]]
	return all
static var REGIONS: Dictionary = _all()

## The owner's tree pictures as four standing sheets that cross in the trunk: nothing turns with the camera. "card:SHEET:NUMBER", one metre high.
static func card(path: String) -> Array:
	var sheet: String = path.get_slice(":",1); var file: String = "res://assets/realism/trees/"+sheet; var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file+".json"))
	var tree: Dictionary = info.trees.values()[int(path.get_slice(":",2))]; var full: float = float(info.size); var a := Vector2(float(tree.at[0])+1.0,float(tree.at[1])+1.0)/full; var b := a+Vector2(float(tree.at[2])-2.0,float(tree.at[3])-2.0)/full
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var wide: float = float(tree.shape); var left: float = -float(tree.trunk)*wide
	for k in 4:
		var way := Vector3(cos(PI*0.25*k),0,sin(PI*0.25*k)); var turned: bool = k%2==1
		for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			var p: Vector3 = way*(left+q.x*wide)*(-1.0 if turned else 1.0)+Vector3.UP*q.y
			st.set_normal((Vector3.UP*1.6+p*Vector3(0.9,0.0,0.9)).normalized()); st.set_uv(Vector2(lerpf(a.x,b.x,q.x),lerpf(b.y,a.y,q.y))); st.add_vertex(p)
	st.set_material(_sheet(sheet)); return [[st.commit(),Transform3D.IDENTITY]]
static var _sheets: Dictionary = {}
static var _small: bool = false
static func _leaves(sheet: String) -> Texture2D:
	var small: String = "res://assets/realism/trees/small/%s.webp"%sheet
	return load(small if _small and ResourceLoader.exists(small) else "res://assets/realism/trees/%s.webp"%sheet)
static func _sheet(sheet: String, paint: Color = Color.WHITE) -> ShaderMaterial:
	var key: String = sheet+"|"+paint.to_html()
	if not _sheets.has(key):
		var mat := ShaderMaterial.new(); mat.shader = _leaf_shader(); mat.set_shader_parameter("pic",_leaves(sheet)); mat.set_shader_parameter("paint",Vector3(paint.r,paint.g,paint.b)); _sheets[key] = mat
	return _sheets[key]
static var _leaf: Shader
static func _leaf_shader() -> Shader:
	if _leaf==null: _leaf = Shader.new(); _leaf.code = LEAF
	return _leaf
## Both faces of a sheet take the light the same way, so that the crossing sheets read as one crown.
const LEAF := "shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 paint = vec3(1.0);
uniform float up = 0.0;
varying vec3 way;
void vertex() { way = (MODELVIEW_MATRIX * vec4(mix(NORMAL, vec3(0.0, 1.0, 0.0), up), 0.0)).xyz; }
void fragment() {
	vec4 t = texture(pic, UV);
	ALBEDO = t.rgb * paint * 0.86; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.38;
	ROUGHNESS = 1.0; SPECULAR = 0.05; NORMAL = normalize(way);
}"
## The lowest graphics level has tree sheets of half the size.
static func set_small(on: bool) -> void:
	if on==_small: return
	_small = on
	if _front!=null: _front.set_shader_parameter("day",load(KIT+("facade_small.webp" if _small else "facade_c.webp")))
	for key: String in _sheets: (_sheets[key] as ShaderMaterial).set_shader_parameter("pic",_leaves(key.get_slice("|",0)))

## A field of 19 by 18 m in the owner's wheat picture: rows along the road, a few across, and straw between them. "field:KIND".
const FIELDS := {"wheat":[1.15,Color(1.0,0.95,0.85),Color("#8a6a35")],"crop":[0.95,Color(0.78,1.25,0.70),Color("#5d6e2c")],"mustard":[1.15,Color(0.84,0.84,0.40),Color("#7d7a24")],"reeds":[1.9,Color(0.62,0.84,0.48),Color("#4c5628")],"cane":[2.5,Color(0.70,0.98,0.62),Color("#56672a")]}
static func field(path: String) -> Array:
	var row: Array = FIELDS[path.get_slice(":",1)]; var tall: float = row[0]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var lines: Array = []
	if path=="field:reeds":
		for i in 3: lines.append([Vector3(-1.7,0,-0.8+i*0.8),Vector3(1.5,0,-0.5+i*0.5),i*0.31])
	for i in (0 if path=="field:reeds" else 9): lines.append([Vector3(-9.5,0,-8.4+i*2.1),Vector3(9.5,0,-8.4+i*2.1+0.25*sin(i*2.3)),i*0.37])
	for i in (0 if path=="field:reeds" else 4): lines.append([Vector3(-9.4+i*6.27,0,-8.6),Vector3(-9.4+i*6.27,0,8.6),i*0.41])
	for l: Array in lines:
		var a: Vector3 = l[0]; var b: Vector3 = l[1]; var long: float = a.distance_to(b)/(tall*4.6)
		for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
			st.set_normal(Vector3.UP); st.set_uv(Vector2(float(l[2])+q.x*long,0.99-q.y*0.98)); st.add_vertex(a.lerp(b,q.x)+Vector3.UP*(q.y*tall-0.05))
	st.set_material(_sheet("wheat",row[1]))
	if path=="field:reeds": return [[st.commit(),Transform3D.IDENTITY]]
	var floor_ := BoxMesh.new(); floor_.size = Vector3(18.3,tall*0.45+0.5,16.4); var straw := StandardMaterial3D.new(); straw.albedo_color = row[2]; straw.roughness = 1.0; straw.metallic_specular = 0.0; floor_.material = straw
	return [[st.commit(),Transform3D.IDENTITY],[floor_,Transform3D(Basis.IDENTITY,Vector3.UP*(tall*0.225-0.25))]]
## More or less sand on a model than the usual 0.35, how high up it lies, and its colour there.
const SANDY := {"bridge":[0.75,11.0],"dead_tree":[0.25,2.0],"date_palm_tree":[0.3,1.0]}
const DUST := Vector3(0.70,0.50,0.35)
static var _shader: Shader
static var region: int = 1 # stones take the colour of its land

static func table(id: int) -> Dictionary: region = id; return REGIONS.get(id,{})

## The variant that stands at a place: the same one every time.
static func pick(list: Array, at: Vector3) -> Array: return list[posmod(roundi(at.x*1.7)+roundi(at.z*2.3),list.size())]

## Gives the meshes of a model their surfaces. Files that bring their own pictures stay as they are.
static func dress(file: String, parts: Array) -> void:
	var base: String = file.trim_suffix("_far").trim_suffix("_small")
	if file.contains("tree_") and file.ends_with("_far") and not ResourceLoader.exists(FOLDER+base+".glb"): # photo trees on crossing sheets: lit from above on both faces
		for part: Array in parts:
			for k in (part[0] as Mesh).get_surface_count():
				var old: Material = (part[0] as Mesh).surface_get_material(k)
				if not old is StandardMaterial3D: continue
				var skin := ShaderMaterial.new(); skin.shader = _leaf_shader(); skin.set_shader_parameter("pic",(old as StandardMaterial3D).albedo_texture); skin.set_shader_parameter("paint",Vector3(1.25,1.30,1.15)); skin.set_shader_parameter("up",1.0); (part[0] as Mesh).surface_set_material(k,skin)
		return
	if base!=file and not ResourceLoader.exists(FOLDER+base+"_shade.png"): # a light version without pictures wears those of the full model
		var full: Array = []; var root: Node = load(FOLDER+base+".glb").instantiate()
		for node: Node in [root]+root.find_children("*","MeshInstance3D",true,false): if node is MeshInstance3D: full.append([node.mesh,Transform3D.IDENTITY])
		dress(base,full)
		for i in parts.size(): (parts[i][0] as Mesh).surface_set_material(0,(full[mini(i,full.size()-1)][0] as Mesh).surface_get_material(0))
		root.free(); return
	var shade: String = FOLDER+file.trim_suffix("_far")+"_shade.png"
	if not ResourceLoader.exists(shade):
		if file=="town_house":
			for part: Array in parts: for k in (part[0] as Mesh).get_surface_count(): if (part[0] as Mesh).surface_get_material(k) is StandardMaterial3D: ((part[0] as Mesh).surface_get_material(k) as StandardMaterial3D).albedo_color = Color(0.86,0.76,0.60) # old cream paint instead of new white
		if file.contains("boulder"): # dry stone: no shine, and as bright as the land round it
			for part: Array in parts:
				for k in (part[0] as Mesh).get_surface_count():
					var skin: StandardMaterial3D = (part[0] as Mesh).surface_get_material(k)
					skin.metallic_specular = 0.12; skin.roughness = 1.0; skin.albedo_color = Color(1.9,1.55,1.25) if region==1 else Color(1.65,1.12,0.84) if region==7 else (Color(1.25,1.75,2.7) if region==4 else Color(1.25,1.32,1.40))
		return
	if _shader==null: _shader = Shader.new(); _shader.code = CODE
	var mat := ShaderMaterial.new(); mat.shader = _shader; mat.set_shader_parameter("surface_albedo",load(KIT+"kit_c.webp")); mat.set_shader_parameter("surface_normal_rough",load(KIT+"kit_n.webp")); mat.set_shader_parameter("shade",load(shade))
	var sand: Array = SANDY.get(file.trim_suffix("_far"),[0.35,1.4]); mat.set_shader_parameter("dust",sand[0]); mat.set_shader_parameter("dust_height",sand[1]); mat.set_shader_parameter("dust_colour",DUST)
	for part: Array in parts:
		var mesh: Mesh = part[0]
		for k in mesh.get_surface_count():
			var own: Material = mesh.surface_get_material(k)
			if own==null or own.resource_name!="world_glass": mesh.surface_set_material(k,mat)

## What grows and lies in loose groups beside the side roads (side_road.gd `_fill_land`), on top of their own scenery: batch -> [file, its part
## (1: only the leaves, the stems are not seen from the road), smallest and largest size, height of its foot, how often].
const FILL := {1:{"FillBush":["wild_rooibos_bush_c",1,1.6,3.8,-0.03,0.30],"FillBushWide":["wild_rooibos_bush_a",1,1.4,3.2,-0.03,0.20],"FillShrub":["searsia_lucida_b",1,0.35,0.95,-0.05,0.07],"FillStone":["namaqualand_boulder_04_small",0,0.12,0.52,-0.12,0.43]},
	5:{"FillBush":["searsia_lucida_b",1,0.35,0.9,-0.05,0.16],"FillLow":["wild_rooibos_bush_c",1,1.2,2.6,-0.03,0.62],"FillStone":["namaqualand_boulder_04_small",0,0.10,0.30,-0.10,0.22]},
	0:{"FillBush":["searsia_lucida_b",1,0.35,0.9,-0.05,0.22],"FillLow":["wild_rooibos_bush_c",1,1.2,2.6,-0.03,0.60],"FillStone":["namaqualand_boulder_04_small",0,0.10,0.34,-0.10,0.18]},
	3:{"FillBush":["searsia_lucida_b",1,0.35,0.9,-0.05,0.22],"FillLow":["wild_rooibos_bush_c",1,1.2,2.6,-0.03,0.60],"FillStone":["namaqualand_boulder_04_small",0,0.10,0.34,-0.10,0.18]},
	6:{"FillBush":["searsia_lucida_b",1,0.35,0.9,-0.05,0.22],"FillLow":["wild_rooibos_bush_c",1,1.2,2.6,-0.03,0.60],"FillStone":["namaqualand_boulder_04_small",0,0.10,0.34,-0.10,0.18]},
	9:{"FillBush":["searsia_lucida_b",1,0.35,0.9,-0.05,0.22],"FillLow":["wild_rooibos_bush_c",1,1.2,2.6,-0.03,0.60],"FillStone":["namaqualand_boulder_04_small",0,0.10,0.34,-0.10,0.18]},
	4:{"FillLow":["wild_rooibos_bush_c",1,1.0,2.0,-0.03,0.4],"FillStone":["namaqualand_boulder_04_small",0,0.12,0.5,-0.10,0.6]},
	2:{"FillLow":["wild_rooibos_bush_c",1,1.0,2.2,-0.03,0.5],"FillStone":["namaqualand_boulder_04_small",0,0.08,0.26,-0.08,0.5]},
	8:{"FillLow":["wild_rooibos_bush_c",1,1.0,2.2,-0.03,0.5],"FillStone":["namaqualand_boulder_04_small",0,0.08,0.26,-0.08,0.5]},
	7:{"FillBush":["wild_rooibos_bush_c",1,1.6,3.8,-0.03,0.3],"FillShrub":["searsia_lucida_b",1,0.35,0.95,-0.05,0.1],"FillStone":["namaqualand_boulder_04_small",0,0.14,0.7,-0.12,0.6]}}
## Models that the lowest graphics level always shows in their light version, also near by; every other level keeps the full one.
const LEAN: Array[String] = ["wind_turbine"]
## Share of the small plants at the road's edge that is drawn: photo bushes cost more than the plain tufts they replace.
const TUFTS: float = 0.35

## Small things of the road strip (mountain_world.gd): what -> [file, size, height of its foot, part of the file: first if left out, -1 all].
const STRIP := {1:{"rock":["namaqualand_boulder_04",0.62,-0.40],"rock_light":["namaqualand_boulder_04_far",0.62,-0.40],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["island_tree_02",1.35,-2.45,-1]},
	5:{"rock":["namaqualand_boulder_04",0.5,-0.36],"rock_light":["namaqualand_boulder_04_far",0.5,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:tropical_A:1",6.6,-2.55]},
	0:{"rock":["namaqualand_boulder_04",0.55,-0.36],"rock_light":["namaqualand_boulder_04_far",0.55,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["pine_tree_01_b_far",0.50,-2.55]},
	3:{"rock":["namaqualand_boulder_04",0.55,-0.36],"rock_light":["namaqualand_boulder_04_far",0.55,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:tropical_B:2",8.5,-2.55]},
	4:{"rock":["namaqualand_boulder_04",0.55,-0.36],"rock_light":["namaqualand_boulder_04_far",0.55,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:snowy_conifers:1",7.0,-2.55]},
	2:{"rock":["namaqualand_boulder_04",0.45,-0.36],"rock_light":["namaqualand_boulder_04_far",0.45,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:gulmohar:4",6.6,-2.55]},
	8:{"rock":["namaqualand_boulder_04",0.45,-0.36],"rock_light":["namaqualand_boulder_04_far",0.45,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:tropical_A:1",6.6,-2.55]},
	6:{"rock":["namaqualand_boulder_04",0.55,-0.36],"rock_light":["namaqualand_boulder_04_far",0.55,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:coconut:0",8.0,-2.55]},
	7:{"rock":["namaqualand_boulder_04",0.55,-0.36],"rock_light":["namaqualand_boulder_04_far",0.55,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["island_tree_02",1.35,-2.45,-1]},
	9:{"rock":["namaqualand_boulder_04",0.55,-0.36],"rock_light":["namaqualand_boulder_04_far",0.55,-0.36],"tuft":["wild_rooibos_bush_c",1.9,-0.02,1],"tree":["card:tropical_A:0",8.5,-2.55]}}

## Bridges of the main roads: region -> [file, how many in a row, height scale, top of its wall in the file, share of its length without the slanted ends]. Only
## the look: the road on it, its solid edges and its width stay the game's own.
const BRIDGES := {1:["bridge",2,2.0,8.1,0.80]}

static func bridge(region: int, from: Vector3, to: Vector3) -> Node3D:
	if not BRIDGES.has(region): return null
	var row: Array = BRIDGES[region]; var all := Node3D.new(); all.name = "BridgeLook"; var n: int = row[1]; var body: float = float(row[4]); var along: Vector3 = (to-from)/(float(n)*body) # slanted ends lie inside the neighbour or in the bank
	var x: Vector3 = along.normalized(); var z: Vector3 = x.cross(Vector3.UP).normalized(); var box: AABB = AABB()
	for part: Array in SceneKit.parts("real:"+str(row[0])): box = box.merge(Transform3D(part[1])*(part[0] as Mesh).get_aabb())
	for i in n:
		for far: bool in [false,true]:
			for part: Array in SceneKit.parts("real:"+str(row[0])+("_far" if far else "")):
				var it := MeshInstance3D.new(); it.mesh = part[0]; it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				it.transform = Transform3D(Basis(along/box.size.x,Vector3.UP*float(row[2]),z),from+along*(float(i)+0.5)*body+Vector3.UP*(1.0-float(row[2])*float(row[3])))*Transform3D(part[1])
				if far: it.visibility_range_begin = FAR+30.0
				else: it.visibility_range_end = FAR+30.0
				all.add_child(it)
	return all

## One mesh at the size of the plain thing it replaces, so that all places and sizes stay. Null: no real one yet.
static func strip(id: int, what: String) -> Mesh:
	if not STRIP.has(id): return null
	region = id; var v: Array = STRIP[id][what]; var all: Array = SceneKit.parts("real:"+str(v[0])); var which: int = int(v[3]) if v.size()>3 else 0
	var made: ArrayMesh = _joined(all if which<0 else [all[which]],Transform3D(Basis.from_scale(Vector3.ONE*float(v[1])),Vector3(0,float(v[2]),0)))
	if what=="tuft": made.surface_set_material(0,_dry(made.surface_get_material(0)))
	return made

## Parts of a model as one mesh, each part with its own surface.
static func _joined(list: Array, place: Transform3D) -> ArrayMesh:
	var made := ArrayMesh.new()
	for part: Array in list:
		var source: Mesh = part[0]; var arrays: Array = source.surface_get_arrays(0); var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]; arrays[Mesh.ARRAY_VERTEX] = place*Transform3D(part[1])*points
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); made.surface_set_material(made.get_surface_count()-1,source.surface_get_material(0))
	return made

static var _fills: Dictionary = {}
static func fill_mesh(file: String, part: int) -> Mesh:
	var key: String = "%s|%d"%[file,part]
	SceneKit.hold(true)
	if not _fills.has(key):
		var made: ArrayMesh = _joined([SceneKit.parts("real:"+file)[part]],Transform3D.IDENTITY); var skin: Material = made.surface_get_material(0)
		if file.begins_with("wild_rooibos"): made.surface_set_material(0,_dry(skin))
		_fills[key] = made
	var found: Mesh = _fills[key]; SceneKit.hold(false); return found
## Dry leaves, grey-green instead of nearly black.
static func _dry(skin: Material) -> Material:
	if not skin is StandardMaterial3D: return skin
	var own: StandardMaterial3D = skin.duplicate(); own.albedo_color = Color(1.75,1.72,1.45) if region in [1,7] else (Color(1.9,2.0,2.1) if region==4 else Color(1.15,1.75,0.85)); own.metallic_specular = 0.15; return own
static func forget() -> void: _front = null; _bulb = null; _pool = null; _fills.clear(); _sheets.clear()

## Surfaces of the photo kit that the road itself uses.
const STEEL: int = 1
const PAINT: int = 0
const CONCRETE: int = 7
const WOOD: int = 11
const STONE: int = 18
static var _road_stuff: ShaderMaterial
static var _made: Dictionary = {}

## Vertex colour that tells the shader the surface and how worn its edges are (0 to 7).
static func coat(c: Color, layer: int, wear: int = 0) -> Color: return Color(c.r,c.g,c.b,float(layer*8+wear)/255.0)

## One material for rails, posts and boards: no sand from below, because their heights count from the sea.
static func road_stuff() -> ShaderMaterial:
	if _road_stuff==null:
		if _shader==null: _shader = Shader.new(); _shader.code = CODE
		_road_stuff = ShaderMaterial.new(); _road_stuff.shader = _shader; _road_stuff.set_shader_parameter("dust",0.0); _road_stuff.set_shader_parameter("metal",0.25)
		_road_stuff.set_shader_parameter("surface_albedo",load(KIT+"kit_c.webp")); _road_stuff.set_shader_parameter("surface_normal_rough",load(KIT+"kit_n.webp"))
	return _road_stuff

## Boxes in one mesh, each [size, middle, colour, surface, wear].
static func blocks(key: String, list: Array) -> ArrayMesh:
	if _made.has(key): return _made[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n: int = 0
	for b: Array in list:
		var half: Vector3 = Vector3(b[0])*0.5; var mid: Vector3 = b[1]
		for axis in 3:
			for way: float in [-1.0,1.0]:
				var out := Vector3.ZERO; out[axis] = way
				var up: Vector3 = Vector3.BACK if axis==1 else Vector3.UP; var right: Vector3 = up.cross(out)
				for q: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
					var p: Vector3 = (out+right*q.x+up*q.y)*half
					st.set_color(coat(b[2],b[3],b[4])); st.set_normal(out); st.set_tangent(Plane(right,1.0)); st.set_uv(Vector2(p.dot(right)+mid.x,-p.dot(up)+mid.y)); st.set_uv2(-Vector2.ONE); st.add_vertex(p+mid)
				for i: int in [0,1,2,0,2,3]: st.add_index(n+i)
				n += 4
	st.set_material(road_stuff()); _made[key] = st.commit(); return _made[key]

## A road sign: a painted board with an edge on steel posts. The middle of the board is the zero point. Written on both sides, its posts stand at the ends.
static func sign_board(size: Vector2, legs: Array, foot: float, plate: Color = Color("#14573a"), edge: Color = Color("#e6e6df"), both: bool = false) -> ArrayMesh:
	var inner := size-Vector2.ONE*0.12
	var list: Array = [[Vector3(size.x,size.y,0.06),Vector3.ZERO,plate,PAINT,2],[Vector3(size.x-0.05,size.y-0.05,0.08),Vector3.ZERO,edge,PAINT,1],[Vector3(inner.x,inner.y,0.10),Vector3.ZERO,plate,PAINT,1]]
	if not both: list.append([Vector3(size.x-0.02,size.y-0.02,0.02),Vector3(0,0,-0.045),Color("#8f9493"),STEEL,3]) # bare metal behind
	for x: float in legs: list.append([Vector3(0.10,foot+size.y*0.42,0.10),Vector3(x,-(foot+size.y*0.42)*0.5+size.y*0.42,0.0 if both else -0.10),Color("#a9adab"),STEEL,2])
	return blocks("sign%s%s%.1f%s%s%s"%[size,legs,foot,plate,edge,both],list)

## Made by the texture work (surface_kit/world_surface.gdshader on branch v0.8-model-textures); here its colours are
## turned into light, as the sky and the land have it.
const CODE := "shader_type spatial;
// One material for every model: colour comes from the mesh, detail from one shared picture stack.
// UV = metres / tile size, UV2 = the model's own shade picture (below 0: none), COLOR.rgb = paint, COLOR.a = surface * 8 + wear.
render_mode cull_disabled;
uniform sampler2DArray surface_albedo : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray surface_normal_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shade : repeat_disable, filter_linear_mipmap;
uniform float dust : hint_range(0.0, 1.0) = 0.35;
uniform float dust_height = 1.4;
uniform float metal = 1.0; // less for zinc on rails: grey, not a mirror of the blue sky
uniform vec3 dust_colour = vec3(0.60, 0.51, 0.40);
const float METAL[27] = float[](0.000, 1.000, 0.350, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.250, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 1.000, 0.000, 0.000, 0.000);
varying flat float layer;
varying flat float wear;
varying float height;
void vertex() {
	float a = floor(COLOR.a * 255.0 + 0.5);
	layer = floor(a / 8.0);
	wear = (a - layer * 8.0) / 7.0;
	height = VERTEX.y;
}
void fragment() {
	// all colours are handled as screen (sRGB) values, the way the Compatibility renderer lights them
	vec3 tint = COLOR.rgb;
	vec3 d = texture(surface_albedo, vec3(UV, layer)).rgb * 1.648;
	vec3 nr = texture(surface_normal_rough, vec3(UV, layer)).rgb;
	vec3 own = UV2.x < 0.0 ? vec3(1.0) : texture(shade, UV2).rgb * 1.878;
	// slow, soft pattern against repeats; the sharp one places chips and rust on edges
	float soft = clamp(texture(surface_albedo, vec3(UV * 0.23 + 0.17, 2.0), 4.0).b * 1.648, 0.5, 1.3);
	float r = nr.b;
	float m = METAL[int(layer)];
	vec3 c = tint * d * own * mix(1.0, soft, 0.16 * (1.0 - m));
	if (wear > 0.0) {
		float chip = texture(surface_albedo, vec3(UV * 1.9 + 0.31, 2.0)).b * 1.648;
		float bare = 1.0 - smoothstep(wear * 0.55 - 0.05, wear * 0.55 + 0.05, chip);
		c = mix(c, mix(vec3(0.34, 0.21, 0.14), vec3(0.52, 0.51, 0.50), step(0.5, wear) * soft * 0.6), bare * 0.9);
		r = mix(r, 0.72, bare);
		m = mix(m, 0.35, bare);
	}
	float dusty = dust * clamp(1.0 - height / dust_height, 0.0, 1.0) * clamp(soft, 0.35, 1.0);
	c = mix(c, dust_colour, dusty);
	r = mix(r, 0.95, dusty);
	m *= 1.0 - dusty;
	c = clamp(c, vec3(0.0), vec3(1.0));
	ALBEDO = pow(c, vec3(1.4)); // between screen and light values: as bright as on the sheets the owner approved
	ROUGHNESS = r;
	METALLIC = m * metal;
	SPECULAR = 0.5;
	NORMAL_MAP = vec3(nr.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.9;
}"
