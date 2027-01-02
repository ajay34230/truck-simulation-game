extends RefCounted
class_name JourneyStore
## Three offline journey slots with validated, checksummed snapshots.
## The exported JSON envelope is portable between local installs. The checksum
## detects corruption; it is not authentication or protection from save editing.

const PartTemperature = preload("res://scripts/part_heat.gd")
const CargoLedger=preload("res://scripts/cargo_manifest.gd")
const Economy = preload("res://scripts/economy.gd")
const Regions = preload("res://scripts/region_catalog.gd")
const Missions = preload("res://scripts/missions.gd")
const Map = preload("res://scripts/road_map.gd")
const SLOT_COUNT: int = 3
const VERSION: int = 1
const FORMAT: String = "beyond-roads-mountain-journey"
const MAX_BYTES: int = 65536
const PREFIX: String = "user://mountain_journey_slot_"
const CODE_PREFIX: String = "BR1-"
const EXCHANGE_PREFIX: String = "user://mountain_journey_exchange_"
const VALID_PHASES: Array[String] = ["pickup","drive","quick","quick_drive"]

var prefix: String = PREFIX # test money keeps its trips in files of its own

func _valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT

func slot_path(slot: int = 0) -> String:
	return prefix+str(slot+1)+".json" if _valid_slot(slot) else ""

func export_path(slot: int = 0) -> String:
	return EXCHANGE_PREFIX+str(slot+1)+".json" if _valid_slot(slot) else ""

func has_valid(slot: int = 0) -> bool:
	return not load_snapshot(slot).is_empty()

func save_snapshot(data: Dictionary, slot: int = 0) -> Error:
	if not _valid_slot(slot): return ERR_INVALID_PARAMETER
	var snapshot: Dictionary = validate_snapshot(data)
	if snapshot.is_empty(): return ERR_INVALID_DATA
	var saved_at: int = int(Time.get_unix_time_from_system())
	var payload: String = JSON.stringify(snapshot)
	var envelope: Dictionary = {"format":FORMAT,"version":VERSION,"saved_at":saved_at,"payload":payload,"checksum":_digest(payload,saved_at)}
	return _write_atomic(slot_path(slot),JSON.stringify(envelope))

func load_snapshot(slot: int = 0) -> Dictionary:
	if not _valid_slot(slot): return {}
	var read: Dictionary = _read_envelope(slot_path(slot))
	if read.is_empty(): return {}
	var data: Dictionary = read.snapshot.duplicate(true)
	data["saved_at"] = int(read.saved_at)
	data["slot"] = slot
	return data

func delete_slot(slot: int = 0) -> Error:
	if not _valid_slot(slot): return ERR_INVALID_PARAMETER
	var path: String = slot_path(slot)
	if not FileAccess.file_exists(path): return OK
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func slot_info() -> Array:
	var result: Array = []
	for i in range(SLOT_COUNT):
		var exists: bool = FileAccess.file_exists(slot_path(i))
		var data: Dictionary = load_snapshot(i) if exists else {}
		var valid: bool = not data.is_empty()
		var item: Dictionary = {
			"slot":i,"slot_number":i+1,"valid":valid,"exists":exists,
			"status":"ready" if valid else ("corrupt" if exists else "empty"),
			"phase":"","truck_id":-1,"contract_idx":-1,"distance_m":0.0,"elapsed":0.0,"saved_at":0,
			"journey_id":"","name":"Empty slot"
		}
		if valid:
			for key in ["phase","truck_id","contract_idx","distance_m","elapsed","saved_at","journey_id","destination"]:
				item[key] = data[key]
			item["name"] = "Quick Drive" if str(data.phase) in ["quick","quick_drive"] else (str(data.job.name) if data.has("job") else str(Economy.CONTRACTS[int(data.contract_idx)].name))
			item["truck_name"] = str(Economy.TRUCKS[int(data.truck_id)].name)
		elif exists:
			item["name"] = "Invalid snapshot"
		result.append(item)
	return result

func export_slot(slot: int = 0) -> Error:
	if not _valid_slot(slot): return ERR_INVALID_PARAMETER
	var path: String = slot_path(slot)
	if not FileAccess.file_exists(path): return ERR_FILE_NOT_FOUND
	var envelope: Dictionary = _read_envelope(path)
	if envelope.is_empty(): return ERR_FILE_CORRUPT
	return _write_atomic(export_path(slot),str(envelope.raw))

func import_slot(slot: int = 0) -> Error:
	if not _valid_slot(slot): return ERR_INVALID_PARAMETER
	var path: String = export_path(slot)
	if not FileAccess.file_exists(path): return ERR_FILE_NOT_FOUND
	var envelope: Dictionary = _read_envelope(path)
	if envelope.is_empty(): return ERR_FILE_CORRUPT
	return _write_atomic(slot_path(slot),str(envelope.raw))

## The same checked save file as short text, so it can leave the phone through
## the clipboard. Reading it back runs every check that a file import runs.
func trip_code(slot: int = 0) -> String:
	if not _valid_slot(slot): return ""
	var envelope: Dictionary = _read_envelope(slot_path(slot))
	if envelope.is_empty(): return ""
	return CODE_PREFIX+Marshalls.raw_to_base64(str(envelope.raw).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))

func load_trip_code(code: String, slot: int = 0) -> Error:
	code = code.strip_edges()
	if not _valid_slot(slot) or not code.begins_with(CODE_PREFIX) or code.length() > MAX_BYTES: return ERR_INVALID_DATA
	var packed: PackedByteArray = Marshalls.base64_to_raw(code.trim_prefix(CODE_PREFIX))
	if packed.is_empty(): return ERR_INVALID_DATA
	var raw: PackedByteArray = packed.decompress_dynamic(MAX_BYTES,FileAccess.COMPRESSION_GZIP)
	if raw.is_empty(): return ERR_INVALID_DATA
	var check: String = slot_path(slot)+".code"
	if _write_atomic(check,raw.get_string_from_utf8()) != OK: return ERR_CANT_CREATE
	var valid: bool = not _read_envelope(check).is_empty()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(check))
	return _write_atomic(slot_path(slot),raw.get_string_from_utf8()) if valid else ERR_INVALID_DATA

func _digest(payload: String, saved_at: int) -> String:
	return (FORMAT+"|"+str(VERSION)+"|"+str(saved_at)+"|"+payload).sha256_text()

func _write_atomic(path: String, content: String) -> Error:
	if content.to_utf8_buffer().size() > MAX_BYTES: return ERR_INVALID_DATA
	var temp: String = path+".tmp"
	var f: FileAccess = FileAccess.open(temp,FileAccess.WRITE)
	if f == null: return FileAccess.get_open_error()
	f.store_string(content)
	f.flush()
	var write_error: Error = f.get_error()
	f.close()
	if write_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return write_error
	var result: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))
	if result != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	return result

func _read_envelope(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f: FileAccess = FileAccess.open(path,FileAccess.READ)
	if f == null: return {}
	if f.get_length() <= 0 or f.get_length() > MAX_BYTES:
		f.close()
		return {}
	var raw: String = f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK: return {}
	var obj: Variant = parser.data
	if not obj is Dictionary: return {}
	if obj.get("format","") != FORMAT or not _is_integer(obj.get("version",null),VERSION,VERSION): return {}
	if not _is_integer(obj.get("saved_at",null),1,1000000000000): return {}
	var saved_at: int = int(obj.saved_at)
	if not obj.get("payload",null) is String or not obj.get("checksum",null) is String: return {}
	var payload: String = str(obj.payload)
	if _digest(payload,saved_at) != str(obj.checksum): return {}
	if parser.parse(payload) != OK: return {}
	var decoded: Variant = parser.data
	if not decoded is Dictionary: return {}
	var normalized: Dictionary = validate_snapshot(decoded)
	if normalized.is_empty(): return {}
	return {"snapshot":normalized,"saved_at":saved_at,"raw":raw}

static func _is_number(v: Variant, lo: float, hi: float) -> bool:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT: return false
	var n: float = float(v)
	return is_finite(n) and n >= lo and n <= hi

static func _is_integer(v: Variant, lo: int, hi: int) -> bool:
	return _is_number(v,float(lo),float(hi)) and floor(float(v)) == float(v)

static func _read_field(data: Dictionary, key: String, aliases: Array, fallback: Variant) -> Variant:
	if data.has(key): return data[key]
	for alias in aliases:
		if data.has(alias): return data[alias]
	return fallback

static func _safe_primitive(value: Variant, depth: int = 0) -> bool:
	# Permit small JSON-native quick-drive config extensions but never Objects,
	# packed resources, arbitrary file paths/long values or deeply nested data.
	if depth > 3: return false
	if value == null or value is bool: return true
	if value is int or value is float: return _is_number(value,-1.0e9,1.0e9)
	if value is String: return value.length() <= 120
	if value is Array:
		if value.size() > 24: return false
		for child in value:
			if not _safe_primitive(child,depth+1): return false
		return true
	if value is Dictionary:
		if value.size() > 32: return false
		for key in value:
			if not key is String or key.length() > 48 or not _safe_primitive(value[key],depth+1): return false
		return true
	return false

static func validate_snapshot(data: Dictionary) -> Dictionary:
	var phase: Variant = _read_field(data,"phase",["delivery_phase"],null)
	if not phase is String or not VALID_PHASES.has(phase): return {}
	var quick: bool = phase in ["quick","quick_drive"]
	var truck: Variant = _read_field(data,"truck_id",["selected_truck","model_id","truck"],null)
	var contract: Variant = _read_field(data,"contract_idx",["contract_id","selected_contract","contract"],-1 if quick else null)
	var id: Variant = _read_field(data,"journey_id",["id"],null)
	if not _is_integer(truck,0,Economy.TRUCKS.size()-1): return {}
	# A made mission is stored whole and checked again; a fixed job is only its place in the list.
	var job: Dictionary = {}
	if data.has("job") and not quick:
		job = Missions.validate(data.job)
		if job.is_empty(): return {}
		contract = -1
	if not _is_integer(contract,-1 if quick or not job.is_empty() else 0,Economy.CONTRACTS.size()-1): return {}
	if not id is String or not Economy.valid_journey_id(id): return {}
	var rules: Variant = data.get("run_rules",null)
	if not rules is Dictionary or not _safe_primitive(rules): return {}
	for key in ["difficulty","fuel_sim","vehicle_damage","cargo_damage","traffic_density","steering_assist","reward_multiplier"]:
		if not rules.has(key): return {}
	var difficulty_value: Variant = rules.difficulty
	if not _is_integer(difficulty_value,0,4) and not (difficulty_value is String and not difficulty_value.is_empty() and difficulty_value.length() <= 35): return {}
	for key in ["fuel_sim","vehicle_damage","cargo_damage"]:
		if not rules[key] is bool: return {}
	for key in ["road_condition_sim","vehicle_wear","cargo_movement","weather_traction","wind_sim","assist_penalty_applied","easy_driving"]:
		if rules.has(key) and not rules[key] is bool:return {}
	if not _is_integer(rules.traffic_density,0,4): return {}
	if not rules.steering_assist is bool and not _is_number(rules.steering_assist,0,2): return {}
	if not _is_number(rules.reward_multiplier,0.25,1.5): return {}
	var quick_config: Variant = data.get("quick_config",{})
	if not quick_config is Dictionary or not _safe_primitive(quick_config): return {}
	if quick and not _is_integer(quick_config.get("region",0),0,9): return {}
	var plan: Dictionary = job if not job.is_empty() or quick else Economy.CONTRACTS[int(contract)]
	var expected_region: int = int(quick_config.get("region",0)) if quick else int(plan.get("region",0))
	var region: Variant = data.get("region_id",expected_region)
	if not _is_integer(region,0,9): return {}
	# Only a trip that knows its road can have driven into another region.
	var road: Variant = data.get("road_id",0)
	if not _is_integer(road,0,40) or not Map.of(int(region)).has_road(int(road)): return {}
	if int(region) != expected_region and not data.has("road_id"): return {}
	var region_length: float = float(Regions.REGIONS[int(region)].length)
	var road_length: float = Map.of(int(region)).length(int(road))
	var branch: Variant = data.get("branch_id",0)
	if not _is_integer(branch,0,32): return {}
	var distance: Variant = _read_field(data,"distance_m",["distance","route_distance"],null)
	if not _is_number(distance,0,road_length): return {}
	var destination_default: float = float(Regions.REGIONS[expected_region].length) if quick or not job.is_empty() else float(plan.distance)
	var destination: Variant = data.get("destination",destination_default)
	if not _is_number(destination,0,40000.0): return {}
	if job.is_empty() and absf(float(destination)-destination_default)>0.01 and not (quick and absf(float(destination)-region_length)<0.01): return {}
	var cargo_default: float = 0.0
	if phase == "drive": cargo_default = float(plan.cargo_kg)
	var numeric_fields: Dictionary = {
		"lateral_m":[["lateral"],0.0,-18.0,18.0],
		"speed_mps":[["speed"],0.0,-60.0,60.0],
		"fuel":[["fuel_pct"],100.0,0.0,100.0],
		"damage":[["vehicle_condition_damage"],0.0,0.0,100.0],
		"cargo_condition":[["condition"],100.0,0.0,100.0],
		"cargo_kg":[["cargo_weight","cargo_weight_kg"],cargo_default,0.0,15000.0],
		"elapsed":[["elapsed_s"],0.0,0.0,604800.0],
		"active_time":[["active_time_s"],0.0,0.0,604800.0],
		"heading_error":[["heading"],0.0,-PI,PI],
		"last_recovery_distance":[["recovery_distance"],0.0,0.0,40000.0],
		"free_orbit":[[],0.0,-100000.0,100000.0],
		"simulation_multiplier":[["reward_multiplier"],rules.reward_multiplier,0.25,1.5]
	}
	var output: Dictionary = {
		"phase":str(phase),"truck_id":int(truck),"contract_idx":-1 if quick else int(contract),"road_id":int(road),
		"journey_id":str(id),"run_rules":rules.duplicate(true),"quick_config":quick_config.duplicate(true),
		"distance_m":float(distance),"destination":float(destination),"region_id":int(region),"branch_id":int(branch)
	}
	var leg: Dictionary = {}
	if not job.is_empty():
		output.job = job
		if job.has("back") and phase == "drive":
			var first: Variant = data.get("first_bill",{})
			if not first is Dictionary: return {}
			if not first.is_empty():
				for key: String in ["original","good","partial","ruined","lost","delivered_kg","value_factor"]:
					if not _is_number(first.get(key,null),0.0,20000.0): return {}
					leg[key] = float(first[key]) if key in ["delivered_kg","value_factor"] else int(first[key])
				if leg.value_factor > 1.0: return {}
				plan = job.back; cargo_default = float(plan.cargo_kg)
		output.first_bill = leg
	for key in numeric_fields:
		var field: Array = numeric_fields[key]
		var value: Variant = _read_field(data,key,field[0],field[1])
		if not _is_number(value,float(field[2]),float(field[3])): return {}
		output[key] = float(value)
	if phase == "pickup" and float(output.cargo_kg) > 0.01: return {}
	var manifest: Variant=data.get("cargo_manifest",{})
	if not manifest is Dictionary:return {}
	if not manifest.is_empty():
		if phase=="pickup":return {}
		var cargo_name: String=str(quick_config.get("cargo_type","Food supplies")) if quick else str(plan.cargo)
		var mass: float=float(quick_config.get("cargo_kg",cargo_default)) if quick else cargo_default
		if not _is_number(mass,0.01,15000.0) or (quick and not CargoLedger.QUICK_LOADS.has(cargo_name)):return {}
		var validated: Dictionary=CargoLedger.validate(manifest,cargo_name,mass,40000.0)
		if validated.is_empty():return {}
		var remaining: int=int(validated.good)+int(validated.partial)+int(validated.ruined)
		if absf(float(remaining)*float(validated.unit_mass)-float(output.cargo_kg))>0.1:return {}
		output.cargo_manifest=validated
	elif phase == "drive" and absf(float(output.cargo_kg)-cargo_default)>0.1: return {}
	var wear: Variant=data.get("component_wear",{})
	if not wear is Dictionary or not _safe_primitive(wear):return {}
	output.component_wear={}
	for k in ["engine","transmission","suspension","tyres","brakes","chassis","steering","bodywork","fuel_system","cargo_platform"]:
		var v: Variant=wear.get(k,0.0)
		if not _is_number(v,0.0,100.0):return {}
		output.component_wear[k]=float(v)
	if absf(float(output.simulation_multiplier)-float(rules.reward_multiplier)) > 0.001: return {}
	for key in ["rolled_over","headlights","paused","event_done","event_known"]:
		var value: Variant = data.get(key,false)
		if not value is bool: return {}
		output[key] = value
	if data.get("race") is Dictionary and _safe_primitive(data.race) and (data.race as Dictionary).size()<=6: output["race"] = (data.race as Dictionary).duplicate(true)
	if data.get("drama") is Dictionary and _safe_primitive(data.drama) and (data.drama as Dictionary).size()<=8: output["drama"] = (data.drama as Dictionary).duplicate()
	var camera: Variant = data.get("camera_mode",0)
	if not _is_integer(camera,0,4): return {}
	output["camera_mode"] = int(camera)
	if data.get("heat",{}) is Dictionary: output["heat"] = PartTemperature.valid(data.get("heat",{}),int(region))
	var stop: Variant = data.get("stop_index",0)
	if not _is_integer(stop,0,64): return {}
	output["stop_index"] = int(stop)
	var orders: Variant = data.get("service_count",0)
	output["service_count"] = clampi(int(orders),0,100000) if (orders is int or orders is float) and is_finite(float(orders)) else 0
	output["difficulty"] = difficulty_value
	return output
