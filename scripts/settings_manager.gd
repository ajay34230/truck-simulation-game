class_name SettingsManager
extends RefCounted
## Central versioned settings registry. Values are validated independently of UI.

const SAVE_PATH := "user://mountain_settings.cfg"
const SETTINGS_VERSION := 2

var schema: Array[Dictionary] = []
var values: Dictionary = {}
var _specs: Dictionary = {}

func _init() -> void:
	_build_schema()
	for category: Dictionary in schema:
		for spec: Dictionary in category.get("options", []):
			_specs[spec.key] = spec
	values = default_values()

func _bool(key: String, label: String, detail: String, default: bool, risky: bool = false) -> Dictionary:
	return {"key":key,"label":label,"detail":detail,"kind":"bool","default":default,"risky":risky}

func _choice(key: String, label: String, detail: String, default: int, choices: Array, risky: bool = false) -> Dictionary:
	return {"key":key,"label":label,"detail":detail,"kind":"choice","default":default,"choices":choices,"risky":risky}

func _slider(key: String, label: String, detail: String, default: Variant, minimum: Variant, maximum: Variant, step: Variant, unit: String = "", risky: bool = false) -> Dictionary:
	return {"key":key,"label":label,"detail":detail,"kind":"slider","default":default,"min":minimum,"max":maximum,"step":step,"unit":unit,"risky":risky}

func _choices(labels: Array) -> Array:
	var result: Array = []
	for i in range(labels.size()): result.append({"value":i,"label":str(labels[i])})
	return result

## Shown first on each settings page. The rest waits under "Advanced".
const COMMON := [
	"steering_mode","reverse_mode","steering_sensitivity","left_handed","steering_assist",
	"preset","battery_saver","brightness","fps_limit",
	"master_volume","music_volume","mute",
	"difficulty","traffic_density","speed_units","distance_units","autosave","tutorial_hints",
	"language","text_size","default_camera","minimap_visible","hud_hide"
]

func is_common(key: String) -> bool:
	return COMMON.has(key)

func _build_schema() -> void:
	schema = [
		{"id":"graphics","title":"Graphics","description":"Picture quality, speed and battery.","note":"Slow phone? Choose Ultra Lite. Realistic graphics are planned for later and are not in this version.","options":[
			_choice("preset","Quality","Sets resolution, view distance, plants and shadows.",1,_choices(["Ultra Lite","Low","Medium","High"]),true),
			_bool("battery_saver","Battery saver","Less drawing work, longer play time.",false,true),
			_slider("brightness","Brightness","How bright the world looks.",1.0,0.65,1.45,0.05,"percent",true),
			_choice("fps_limit","Frame rate limit","Higher is smoother and uses more battery.",30,[{"value":20,"label":"20 FPS"},{"value":30,"label":"30 FPS"},{"value":45,"label":"45 FPS"},{"value":60,"label":"60 FPS"}],true),
			_bool("auto_optimize","Lower quality when slow","Drops one quality step if the game slows down.",true),
			_slider("render_scale","3D resolution","Lower is faster and less sharp.",0.85,0.5,1.0,0.05,"percent",true),
			_slider("view_distance","View distance","How far you can see.",800,300,1500,100,"m",true),
			_choice("vegetation_density","Trees and rocks","How many stand beside the road.",1,_choices(["Off","Sparse","Full"]),true),
			_bool("shadows","Shadows","Live sun shadows. Heavy for small phones.",false,true),
			_choice("weather_quality","Rain and snow","How much rain, snow or dust is drawn. Driving does not change.",1,_choices(["Off","Low","High"])),
			_bool("cloud_layer","Moving clouds","Light clouds in the sky.",true),
			_bool("fps_counter","Show frame rate","Shows FPS while driving.",false)
		]},
		{"id":"controls","title":"Controls","description":"Steering, pedals and buttons.","note":"","options":[
			_choice("steering_mode","Steering","How you turn the truck.",1,_choices(["Buttons","Steering wheel"])),
			_choice("reverse_mode","Going back","D / N / R buttons, or hold the brake pedal.",0,_choices(["D / N / R","Hold brake"])),
			_slider("steering_sensitivity","Steering strength","Higher turns faster.",1.0,0.5,1.5,0.05,"percent"),
			_bool("left_handed","Left-handed layout","Pedals on the left, steering on the right.",false),
			_bool("steering_assist","Auto-steer","The truck follows the road by itself. Hard jobs pay less with it.",false),
			_slider("brake_sensitivity","Brake strength","How hard the brake pedal works.",1.0,0.5,1.5,0.05,"percent"),
			_slider("accelerator_sensitivity","Gas strength","How hard the gas pedal works.",1.0,0.5,1.5,0.05,"percent"),
			_bool("invert_steering","Reverse left and right","Swaps the steering direction.",false),
			_choice("button_size","Button size","Size of the driving controls.",1,_choices(["Small","Normal","Large"])),
			_choice("button_opacity","Button visibility","How solid the driving controls look.",1,_choices(["45%","70%","100%"]))
		]},
		{"id":"audio","title":"Sound","description":"Volume of the game.","note":"","options":[
			_slider("master_volume","Main volume","All game sound.",1.0,0.0,1.0,0.05,"percent"),
			_bool("mute","Mute","Turns all sound off.",false),
			_slider("engine_volume","Engine","Truck motor sound.",0.8,0.0,1.0,0.05,"percent"),
			_slider("horn_volume","Horn","Truck horn sound.",0.8,0.0,1.0,0.05,"percent")
		]},
		{"id":"gameplay","title":"Game","description":"Difficulty, units and saving.","note":"Difficulty and simulation rules start with your next trip. Turning a rule off lowers the pay. Simulation difficulty keeps every rule on.","options":[
			_choice("difficulty","Difficulty","Harder jobs pay more.",1,_choices(["Easy","Normal","Hard","Simulation"])),
			_choice("traffic_density","Traffic","How many other vehicles you meet.",1,_choices(["None","Low","Medium","High"])),
			_choice("speed_units","Speed","Unit on the speed gauge.",0,_choices(["km/h","mph"])),
			_choice("distance_units","Distance","Unit for road length.",0,_choices(["Kilometres","Miles"])),
			_bool("autosave","Save by itself","Saves your trip while you drive.",true),
			_bool("tutorial_hints","Driving tips","Shows what to do next.",true),
			_bool("fuel_sim","Fuel use","The tank empties while you drive.",true),
			_bool("vehicle_damage","Truck damage","Crashes hurt the truck.",true),
			_bool("cargo_damage","Cargo damage","Rough driving hurts the cargo.",true),
			_bool("road_condition_sim","Rough roads","Potholes, bumps and soft ground matter.",true),
			_bool("vehicle_wear","Part wear","Parts wear down and need repair.",true),
			_bool("cargo_movement","Moving cargo","Cargo can slide and fall off.",true),
			_bool("weather_traction","Slippery weather","Rain and snow reduce grip.",true),
			_bool("wind_sim","Side wind","Strong wind pushes the truck.",true),
			_bool("driving_warnings","Driving warnings","Tells you about grip, cargo and road dangers.",true),
			_choice("autosave_interval","Save every","Time between saves.",60,[{"value":30,"label":"30 seconds"},{"value":60,"label":"60 seconds"},{"value":120,"label":"120 seconds"}])
		]},
		{"id":"language","title":"Language","description":"Language of the game.","note":"","options":[]},
		{"id":"hud","title":"Driving screen","description":"What you see while driving.","note":"","options":[
			_bool("minimap_visible","Small map","Shows the road and your truck.",true),
			_bool("hud_hide","Hide the gauges","Clean view. Buttons and pause stay.",false),
			_slider("hud_opacity","Gauge visibility","How solid the gauges look.",1.0,0.35,1.0,0.05,"percent"),
			_bool("fuel_visible","Fuel","Shows the fuel bar.",true),
			_bool("cargo_visible","Cargo","Shows the cargo bar.",true),
			_bool("damage_visible","Truck health","Shows the health bar.",true),
			_bool("progress_visible","Trip line","Shows how much of the trip is done.",true),
			_bool("notifications","Messages","Shows short messages while driving.",true)
		]},
		{"id":"camera","title":"Camera","description":"Your view of the truck.","note":"","options":[
			_choice("default_camera","First view","Camera at the start of a trip.",0,_choices(["Behind","Cabin","Bumper","Wide"])),
			_slider("fov","View angle","Wider shows more.",67.0,50.0,85.0,1.0,"deg"),
			_slider("distance","Camera distance","For the behind and wide views.",1.0,0.7,1.5,0.05,"percent"),
			_slider("height","Camera height","For the behind and wide views.",1.0,0.75,1.4,0.05,"percent"),
			_slider("smoothing","Camera smoothness","Higher follows the truck more softly.",0.7,0.0,1.0,0.05,"percent")
		]},
		{"id":"accessibility","title":"Easier to see","description":"Text and motion.","note":"","options":[
			_choice("text_size","Text size","Size of the words in the game.",1,_choices(["Small","Normal","Large"])),
			_bool("reduced_motion","Less motion","Stops camera drift and moving effects.",false)
		]},
		{"id":"info","title":"Help and about","description":"","note":"","options":[]},
		{"id":"storage","title":"Saved trips","description":"Three slots on this phone.","note":"","options":[]}
	]

func default_values() -> Dictionary:
	var result: Dictionary = {}
	for key: String in _specs: result[key] = _specs[key].default
	return result

func defaults_for(category: String) -> Dictionary:
	var result: Dictionary = {}
	for entry: Dictionary in schema:
		if entry.id == category:
			for spec: Dictionary in entry.options: result[spec.key] = spec.default
	return result

func get_spec(key: String) -> Dictionary:
	return _specs.get(key, {})

func get_value(key: String) -> Variant:
	return values.get(key)

func preset_values(index: int) -> Dictionary:
	var i: int = clampi(index,0,3)
	return {"preset":i,"render_scale":[0.65,0.85,1.0,1.0][i],"view_distance":[500,800,1000,1500][i],"vegetation_density":[0,1,2,2][i],"shadows":i == 3}

func is_valid(key: String, value: Variant) -> bool:
	if not _specs.has(key): return false
	var spec: Dictionary = _specs[key]
	match str(spec.kind):
		"bool": return typeof(value) == TYPE_BOOL
		"choice":
			if typeof(value) != TYPE_INT: return false
			for choice: Dictionary in spec.choices:
				if choice.value == value: return true
			return false
		"slider":
			if typeof(spec.default) == TYPE_INT and typeof(value) != TYPE_INT: return false
			if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT: return false
			var n: float = float(value)
			return is_finite(n) and n >= float(spec.min) - 0.000001 and n <= float(spec.max) + 0.000001
	return false

func _canonical(key: String, value: Variant) -> Variant:
	if typeof(_specs[key].default) == TYPE_FLOAT: return snappedf(float(value),0.00001)
	return value

func validated(candidate: Dictionary) -> Dictionary:
	var result: Dictionary = default_values()
	for raw_key: Variant in candidate:
		if raw_key is String and is_valid(raw_key,candidate[raw_key]):
			result[raw_key] = _canonical(raw_key,candidate[raw_key])
	return result

func set_values(candidate: Dictionary) -> bool:
	# Reject atomically if any provided key/value is invalid. Partial updates are
	# allowed for resets, while UI normally submits a complete draft snapshot.
	for raw_key: Variant in candidate:
		if not raw_key is String or not is_valid(raw_key,candidate[raw_key]): return false
	for key: String in candidate:
		values[key] = _canonical(key,candidate[key])
	return true

func risky_changed(candidate: Dictionary, baseline: Dictionary) -> bool:
	for key: String in _specs:
		if bool(_specs[key].get("risky",false)) and candidate.get(key) != baseline.get(key): return true
	return false

func load_settings() -> bool:
	values = default_values()
	var file := ConfigFile.new()
	var error: Error = file.load(SAVE_PATH)
	if error == ERR_FILE_NOT_FOUND: return true
	if error != OK: return false
	for category: Dictionary in schema:
		for spec: Dictionary in category.options:
			if spec.key == "steering_assist" and int(file.get_value("meta","version",1)) < 2: continue
			if file.has_section_key(category.id,spec.key):
				var value: Variant = file.get_value(category.id,spec.key)
				if is_valid(spec.key,value): values[spec.key] = _canonical(spec.key,value)
	return true

func save_settings() -> bool:
	var file := ConfigFile.new()
	file.set_value("meta","version",SETTINGS_VERSION)
	var safe: Dictionary = validated(values)
	for category: Dictionary in schema:
		for spec: Dictionary in category.options:
			file.set_value(category.id,spec.key,safe[spec.key])
	# Save a temporary configuration first. A failed serialization leaves the
	# existing file untouched. Godot's rename replaces an existing destination.
	var temporary: String = SAVE_PATH + ".tmp"
	if file.save(temporary) != OK: return false
	var error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(SAVE_PATH))
	return error == OK
