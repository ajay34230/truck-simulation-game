class_name VehiclePaint
extends RefCounted
## Colours and PNG paintings for the vehicle models. Vehicles that share a painting share one material,
## and the two colours are set per vehicle, so many different ones stay cheap to draw.
const SHADER: Shader = preload("vehicle_paint.gdshader")
const CAR: Array[String] = ["#f1f1ee", "#c9ccd0", "#6f757c", "#25282c", "#a3201f", "#1f4f8f", "#7a2530", "#c9b48a", "#2f6b4f", "#d9822b"]
const TRUCK: Array[String] = ["#d9582b", "#e2a72e", "#1f5fa8", "#2f7d4a", "#b3262a", "#f0ede4", "#5b3a86", "#1b8a8f"]
const BOX: Array[String] = ["#f0ede4", "#e8c766", "#b9c4cc", "#8fb8d8", "#c96a4a", "#7fa88a"]
const BUS: Array[String] = ["#f1f1ee", "#c43a2f", "#2f7d4a", "#e2a72e", "#2a6fb5", "#d8d2bf"]
const FARM: Array[String] = ["#2b5fa3", "#b3262a", "#2f7d4a", "#d9582b", "#e2b13a"]
## [colours for area 1, colours for area 2]. On the tipper area 1 is the bed and area 2 the cab. Ambulances, police cars and fire trucks are left out on purpose.
const PALETTE: Dictionary = {
	"box_truck_small": [TRUCK, BOX], "garbage_truck": [["#f1f1ee", "#e2a72e", "#d9582b"], ["#54b448", "#2f7d4a", "#e2a72e", "#6f757c"]],
	"water_tanker_small": [TRUCK, ["#3b7fa6", "#4d8a62", "#f0ede4"]], "milk_tanker_small": [TRUCK, ["#f2f4f2", "#e6ebee"]], "fuel_tanker_small": [TRUCK, ["#d9dde0", "#f0ede4", "#e2a72e"]],
	"tanker_semi_truck": [TRUCK, ["#c9ccd0", "#f0ede4"]], "cattle_truck": [TRUCK, []],
	"cane_road_train": [TRUCK, ["#78843c", "#a3201f", "#1f5fa8"]], "grain_road_train": [TRUCK, ["#9ca8a8", "#d8b060", "#8fa8c0"]], "tow_truck": [TRUCK, []], "timber_forwarder": [["#d9582b", "#e2a72e", "#2f7d4a"], []],
	"mini_truck_yellow": [TRUCK, TRUCK], "mini_truck_orange": [TRUCK, []], "mini_truck_blue": [TRUCK, []],
	"car_suv": [["#f1f1ee", "#25282c", "#6f757c", "#7a2530", "#5d4a36", "#2f4a3c"], []], "van_small": [["#f1f1ee", "#c9ccd0", "#8fb8d8", "#c9b48a", "#a3201f", "#4f6f4a"], []], "cargo_rickshaw": [["#1b8a8f", "#1f5fa8", "#e2a72e", "#2f7d4a", "#b3262a"], []],
	"low_floor_bus": [["#2a6fb5", "#c43a2f", "#2f7d4a", "#e2a72e"], []], "sleeper_bus": [["#d8622a", "#1f5fa8", "#7a2530", "#1b8a8f", "#5b3a86"], []], "ambulance": [[], []], "mixer_truck": [["#d9742f", "#f0ede4", "#2f7d4a", "#1f5fa8"], []], "painted_truck": [[], []],
	"city_bus": [BUS, []], "bus_long": [BUS, []], "school_bus": [["#e4b43c"], []], "motorhome": [BUS, []], "small_box_trailer": [BOX, []],
	"tractor_grain_cart": [FARM, FARM], "tractor_feed_mixer": [FARM, FARM], "tractor_round_baler": [FARM, []], "tractor_cane_trailer": [FARM, ["#78843c", "#a3201f", "#d9582b", "#2b5fa3"]], "combine_harvester": [["#d8d4c4", "#2f7d4a", "#e2b13a"], ["#b3262a"]],
	"auto_rickshaw": [["#2a9d58", "#1f7d46", "#25282c", "#1f5fa8", "#2f8f8f"], []], "scooter": [CAR, []], "tipper_truck": [["#e2a72e", "#d9582b", "#b3262a", "#2f7d4a", "#8a9096"], TRUCK], "indian_truck": [["#d87840", "#c9502e", "#2f7d4a", "#1f5fa8", "#e2a72e", "#8a5a3a"], []], "indian_bus": [["#c02c40", "#2a6fb5", "#2f7d4a", "#e8e4d8", "#d9582b"], ["#f0c030", "#f0ede4", "#8fb8d8"]], "forklift": [["#e8683a", "#e2a72e", "#2f7d4a", "#b3262a"], []],
	"taxi": [["#e8b63a", "#f1f1ee", "#25282c"], []], "motorbike": [CAR, []], "pickup_yellow": [[], []], "bicycle": [CAR, []], "cargo_bicycle": [CAR, []], "ice_cream_van": [["#fc4890", "#7fc8d8", "#f1d98a"], []]
}
static var _materials: Dictionary = {}

## Random but steady colours: the same roll gives the same vehicle.
static func random_colours(kind: String, roll: int) -> Array[Color]:
	var lists: Array = PALETTE.get(kind, [CAR, []])
	var out: Array[Color] = []
	for i: int in 2:
		var list: Array = lists[i]
		out.append(Color(0, 0, 0, 0) if list.is_empty() else Color(str(list[absi(hash([kind, roll, i])) % list.size()])))
	return out

## Paints every part under node. A colour with alpha 0 keeps the model's own. painting may be null.
static func apply(node: Node, paint_1: Color, paint_2: Color = Color(0, 0, 0, 0), painting: Texture2D = null) -> void:
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n
		m.material_override = _material(m.mesh, painting)
		m.set_instance_shader_parameter("paint_1", paint_1)
		m.set_instance_shader_parameter("paint_2", paint_2)

static func _material(mesh: Mesh, painting: Texture2D) -> ShaderMaterial:
	var own := mesh.surface_get_material(0) as BaseMaterial3D
	var picture: Texture2D = own.albedo_texture if own else null
	var key: Array = [picture, painting]
	if not _materials.has(key):
		var mat := ShaderMaterial.new(); mat.shader = SHADER
		mat.set_shader_parameter("has_picture", picture != null); mat.set_shader_parameter("model_picture", picture)
		mat.set_shader_parameter("has_painting", painting != null); mat.set_shader_parameter("painting", painting)
		if painting != null and painting.resource_path.get_file().begins_with("box_truck"): mat.set_shader_parameter("back",Vector4(3.02,0.98,0.72,2.62))
		if painting != null and painting.resource_path.get_file().begins_with("city_bus"): mat.set_shader_parameter("bus",Vector3(3.83,0.51,1.65))
		_materials[key] = mat
	return _materials[key]
