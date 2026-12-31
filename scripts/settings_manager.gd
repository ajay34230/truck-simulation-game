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

func _build_schema() -> void:
	schema = [
		{"id":"graphics","title":"Graphics","description":"Balance visual quality, frame rate and battery life.","note":"Ultra Lite and Low are recommended for budget phones. Realistic assets are planned later. Shadow and render-scale behavior depend on renderer/device support.","options":[
			_choice("weather_quality","Weather particles","Camera-local rain, snow or dust; does not change driving physics.",1,_choices(["Off","Low","High"])),
			_bool("cloud_layer","Animated cloud layer","Show a lightweight moving layer of procedural clouds.",true),
			_bool("auto_optimize","Auto optimize","Allow adaptive quality to protect the selected frame-rate target.",true),
			_choice("preset","Quality preset","Sets render scale, view distance, vegetation and shadows.",1,_choices(["Ultra Lite","Low","Medium","High"]),true),
			_choice("fps_limit","Frame-rate limit","Caps rendering speed without reducing driving physics ticks.",30,[{"value":20,"label":"20 FPS"},{"value":30,"label":"30 FPS"},{"value":45,"label":"45 FPS"},{"value":60,"label":"60 FPS"}],true),
			_slider("render_scale","Render resolution","Lower scaling reduces 3D rendering work.",0.85,0.5,1.0,0.05,"percent",true),
			_slider("view_distance","View distance","Far camera visibility limit.",800,300,1500,100,"m",true),
			_choice("vegetation_density","Vegetation density","Control nearby trees and decorative rocks.",1,_choices(["Off","Sparse","Full"]),true),
			_bool("shadows","Realtime shadows","Turn on higher-cost directional shadows.",false,true),
			_slider("brightness","Brightness","Adjust scene lighting intensity.",1.0,0.65,1.45,0.05,"percent",true),
			_bool("battery_saver","Battery saver","Use a lower rendering load when battery life matters.",false,true),
			_bool("fps_counter","FPS counter","Show the observed rendering frame rate on the HUD.",false)
		]},
		{"id":"controls","title":"Controls","description":"Customize acceleration, steering and touch buttons.","note":"The control preview below tests input scaling only. Gyroscope steering and controller remapping are planned features.","options":[
			_choice("steering_mode","Steering control","Choose a draggable wheel or classic left/right buttons.",1,_choices(["Buttons","Steering wheel"])),
			_slider("steering_sensitivity","Steering sensitivity","Fine-adjust left and right steering response.",1.0,0.5,1.5,0.05,"percent"),
			_slider("brake_sensitivity","Brake sensitivity","Fine-adjust brake and reverse response.",1.0,0.5,1.5,0.05,"percent"),
			_slider("accelerator_sensitivity","Accelerator sensitivity","Fine-adjust acceleration response.",1.0,0.5,1.5,0.05,"percent"),
			_bool("invert_steering","Invert steering","Swap left and right driving inputs.",false),
			_choice("button_size","Button size","Choose the size of mobile driving controls.",1,_choices(["Small","Normal","Large"])),
			_choice("button_opacity","Button opacity","Adjust transparency of on-screen controls.",1,_choices(["45%","70%","100%"])),
			_bool("left_handed","Left-handed controls","Swap the main touch-control groups.",false),
			_bool("steering_assist","Auto-steer (optional)","Off: you steer the truck. On: automatic road-following and lane correction.",false)
		]},
		{"id":"audio","title":"Audio","description":"Adjust engine audio, horn and overall sound.","note":"The lightweight trial uses engine and horn sounds only. Music and environmental sound layers may be added later.","options":[
			_slider("master_volume","Master volume","Overall game output volume.",1.0,0.0,1.0,0.05,"percent"),
			_slider("engine_volume","Engine volume","Truck motor and RPM sounds.",0.8,0.0,1.0,0.05,"percent"),
			_slider("horn_volume","Horn volume","Truck horn sound level.",0.8,0.0,1.0,0.05,"percent"),
			_bool("mute","Mute all audio","Silence the game's audio output.",false)
		]},
		{"id":"gameplay","title":"Gameplay","description":"Choose simulation difficulty, traffic and local saving.","note":"Beyond Roads is offline. Difficulty and simulation rules take effect on the next journey and are locked for a running delivery. Simulation uses mandatory fuel, damage and traffic; weather is selected in Quick Drive; trailers remain planned.","options":[
			_choice("difficulty","Difficulty","Choose driving and damage challenge.",1,_choices(["Easy","Normal","Hard","Simulation"])),
			_bool("fuel_sim","Fuel simulation","Use fuel while driving and manage the fuel reserve.",true),
			_bool("vehicle_damage","Vehicle damage","Allow handling and condition penalties after crashes.",true),
			_bool("cargo_damage","Cargo damage","Allow cargo-condition penalties after harsh driving.",true),
			_bool("road_condition_sim","Road condition simulation","Apply pothole/speed-breaker impacts and surface rolling resistance.",true),
			_bool("vehicle_wear","Component wear","Enable wear that changes engine, tyres, brakes and handling.",true),
			_bool("cargo_movement","Cargo movement","Allow cargo movement, shifting and loss under high loads.",true),
			_bool("weather_traction","Weather traction","Rain, snow and storms affect road grip.",true),
			_bool("wind_sim","Crosswind simulation","Strong wind applies lateral forces to the truck.",true),
			_bool("driving_warnings","Driving warnings","Show grip, cargo and road hazard warning messages.",true),
			_choice("traffic_density","Traffic density","Set the amount of nearby AI traffic.",1,_choices(["None","Low","Medium","High"])),
			_bool("tutorial_hints","Tutorial hints","Display guidance for controls and deliveries.",true),
			_choice("speed_units","Speed units","Display speed in kilometres or miles per hour.",0,_choices(["km/h","mph"])),
			_choice("distance_units","Distance units","Display delivery distance in kilometres or miles.",0,_choices(["Kilometres","Miles"])),
			_bool("autosave","Autosave","Save active journey progress automatically.",true),
			_choice("autosave_interval","Autosave frequency","Time between automatic journey snapshots.",60,[{"value":30,"label":"30 seconds"},{"value":60,"label":"60 seconds"},{"value":120,"label":"120 seconds"}])
		]},
		{"id":"camera","title":"Camera","description":"Choose a driving view and tune framing.","note":"Camera distance and height adjust external views; cabin and bumper views retain their fixed mounting position.","options":[
			_choice("default_camera","Default camera","View selected when starting a journey.",0,_choices(["Chase","Cabin","Bumper","Wide"])),
			_slider("fov","Field of view","Camera angle in degrees.",67.0,50.0,85.0,1.0,"deg"),
			_slider("distance","External distance","Multiplier for chase and wide camera distance.",1.0,0.7,1.5,0.05,"percent"),
			_slider("height","External height","Multiplier for external camera height.",1.0,0.75,1.4,0.05,"percent"),
			_slider("smoothing","Camera smoothing","Smooth external camera movement and tracking.",0.7,0.0,1.0,0.05,"percent")
		]},
		{"id":"hud","title":"HUD & display","description":"Choose which driving information appears on-screen.","note":"Essential driving controls and the pause menu remain usable even when the optional dashboard is hidden.","options":[
			_slider("hud_opacity","Display opacity","Adjust the dashboard's opacity.",1.0,0.35,1.0,0.05,"percent"),
			_bool("minimap_visible","Minimap","Show route overview and current position.",true),
			_bool("fuel_visible","Fuel gauge","Show the truck's remaining fuel.",true),
			_bool("cargo_visible","Cargo condition","Show cargo condition while delivering.",true),
			_bool("damage_visible","Vehicle condition","Show truck damage.",true),
			_bool("progress_visible","Route progress","Display journey percentage and route indicator.",true),
			_bool("notifications","Notifications","Show status notifications during driving.",true),
			_bool("hud_hide","Hide optional dashboard","Hide the optional display for immersive driving.",false)
		]},
		{"id":"accessibility","title":"Accessibility","description":"Make the interface more comfortable to use.","note":"English is the available language in this prototype. Full localization and additional assistive features are planned.","options":[
			_bool("reduced_motion","Reduced motion","Avoid optional camera movement and effects.",false),
			_choice("text_size","Interface text size","Choose more compact or larger interface text.",1,_choices(["Compact","Normal","Large"]))
		]},
		{"id":"language","title":"Language & region","description":"English · available language","note":"English is the only completed translation. Hindi, Spanish, French, German, Portuguese, Arabic, Russian, Japanese and Chinese are not available in this trial. Distance and speed units are controlled in Gameplay.","options":[]},
		{"id":"storage","title":"Save & storage","description":"Manage journey snapshots and career data.","note":"Settings and save files are stored locally by the game. Export/import use local save slots, not cloud sync.","options":[]},
		{"id":"info","title":"About & privacy","description":"Mountain Edition · Beyond Roads","note":"This lightweight mountain prototype is designed to work offline. It uses generated low-poly world geometry and local progress files; realistic graphics are a future milestone.","options":[]}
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
