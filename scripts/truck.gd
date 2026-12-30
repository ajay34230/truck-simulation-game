class_name DeliveryTruck
extends Node3D
## A cheap, deterministic, road-coordinate truck simulation for the mobile trial.
## Local axes: -Z forward, +X driver's right, +Y up; origin is at road level.

const TRUCK_NAMES: Array[String] = ["Trail Pickup", "Cargo 4×2", "Summit Hauler"]
const SPECS: Array[Dictionary] = [
	{"mass": 1800.0, "capacity": 600.0, "engine": 3.8, "max_speed": 25.0, "brake": 7.5, "width": 1.85, "length": 4.3, "wheel": 0.43, "base": 2.6, "fuel_rate": 0.049, "color": Color("#e6ab53")},
	{"mass": 4700.0, "capacity": 2500.0, "engine": 3.4, "max_speed": 22.0, "brake": 7.0, "width": 2.2, "length": 6.0, "wheel": 0.55, "base": 3.7, "fuel_rate": 0.059, "color": Color("#5289af")},
	{"mass": 8800.0, "capacity": 5500.0, "engine": 3.3, "max_speed": 21.0, "brake": 6.75, "width": 2.5, "length": 7.5, "wheel": 0.64, "base": 4.6, "fuel_rate": 0.067, "color": Color("#b86c51")}
]

var model_id: int = 0
var cargo_kg: float = 0.0
var upgrades: Dictionary = {}
var distance_m: float = 0.0
var lateral_m: float = 0.0
var speed_mps: float = 0.0 # signed speed along vehicle's own direction
var fuel: float = 100.0 # percent
var damage: float = 0.0 # 0 is pristine, 100 is disabled
var cargo_condition: float = 100.0 # percent
var rolled_over: bool = false
var gear: String = "N"
var heading_error: float = 0.0
var rpm: float = 850.0
var engine_stress: float = 0.0
var headlights_on: bool = false
var steering_assist: bool = true
var _body_material: StandardMaterial3D

var _world: Node
var _spec: Dictionary = SPECS[0]
var _visual: Node3D
var _contact_shadow: MeshInstance3D
var _cargo_visual: Node3D
var _wheel_pivots: Array[Node3D] = []
var _head_lights: Array[SpotLight3D] = []
var _headlight_material: StandardMaterial3D
var _unit_box: BoxMesh
var _wheel_mesh: CylinderMesh
var _hub_mesh: CylinderMesh
var _mat_tire: StandardMaterial3D
var _mat_steel: StandardMaterial3D
var _mat_dark: StandardMaterial3D
var _mat_cargo: StandardMaterial3D
var _steer: float = 0.0
var _spin: float = 0.0
var _impact_cooldown: float = 0.0
var _roll_direction: float = 1.0
var _runtime: float = 0.0
var _previous_forward: Vector3 = Vector3.FORWARD
var _rear_brake_material: StandardMaterial3D

func setup(world: Node, p_model_id: int = 0, p_upgrades: Dictionary = {}, p_cargo_kg: float = 0.0) -> void:
	_world = world
	model_id = clampi(p_model_id, 0, SPECS.size() - 1)
	_spec = SPECS[model_id]
	upgrades = p_upgrades.duplicate()
	cargo_kg = maxf(0.0, p_cargo_kg)
	fuel = 100.0
	damage = 0.0
	cargo_condition = 100.0
	headlights_on = false
	_build_visual()
	reset_at(0.0)

func set_cargo(weight_kg: float) -> void:
	cargo_kg = maxf(0.0, weight_kg)
	_update_cargo_visual()

func get_capacity() -> float:
	return float(_spec["capacity"]) * (1.0 + 0.10 * _level("cargo_capacity", "capacity"))

func get_cab_camera_offset() -> Vector3:
	# Ahead of the colored body/windscreen for the lightweight cabin placeholder.
	return Vector3(0.0, 2.15 + float(model_id) * 0.36, -float(_spec["length"]) * 0.5 - 0.06)

func get_max_speed() -> float:
	return float(_spec["max_speed"]) * (1.0 + 0.035 * _level("engine", "engine_power"))

func reset_at(s: float) -> void:
	if not is_instance_valid(_world):
		return
	distance_m = clampf(s, 0.0, _route_length())
	lateral_m = 0.0
	speed_mps = 0.0
	heading_error = 0.0
	rolled_over = false
	_steer = 0.0
	_spin = 0.0
	_impact_cooldown = 0.5
	_gear_update(0.0)
	var p: Dictionary = _world.call("pose", distance_m)
	_previous_forward = Vector3(p["forward"]).normalized()
	_place(p)
	if is_instance_valid(_visual):
		_visual.rotation = Vector3.ZERO
		_visual.position = Vector3.ZERO

func step(delta: float, throttle: float, brake: float, steering: float, handbrake: bool) -> void:
	if not is_instance_valid(_world):
		return
	var dt: float = clampf(delta, 0.0, 0.1)
	if dt <= 0.0:
		return
	_runtime += dt
	_impact_cooldown = maxf(0.0, _impact_cooldown - dt)
	var current: Dictionary = _world.call("pose", distance_m)
	if rolled_over:
		speed_mps = move_toward(speed_mps, 0.0, 8.0 * dt)
		if is_instance_valid(_visual):
			_visual.rotation.z = lerpf(_visual.rotation.z, _roll_direction * PI * 0.5, minf(dt * 3.8, 1.0))
			_visual.position.y = lerpf(_visual.position.y, 0.70, minf(dt * 3.5, 1.0))
		_gear_update(0.0)
		return

	throttle = clampf(throttle, 0.0, 1.0)
	brake = clampf(brake, 0.0, 1.0)
	if fuel <= 0.0 or damage >= 100.0:
		throttle = 0.0
	_steer = move_toward(_steer, clampf(steering, -1.0, 1.0), dt * 3.2)

	var speed_abs: float = absf(speed_mps)
	var engine_level: float = _level("engine", "engine_power")
	var brake_level: float = _level("brakes", "brake")
	var tyre_level: float = _level("tyres", "tires")
	var mass: float = float(_spec["mass"])
	var load_ratio: float = cargo_kg / maxf(mass, 1.0)
	var load_factor: float = 1.0 / (1.0 + 0.53 * load_ratio)
	var top_speed: float = get_max_speed()
	var speed_ratio: float = clampf(speed_abs / maxf(top_speed, 1.0), 0.0, 1.0)
	var grade: float = clampf(float(current.get("slope", 0.0)), -0.35, 0.35)
	var road_half: float = float(current.get("width", 7.0)) * 0.5
	var safe_half: float = maxf(0.8, road_half - float(_spec["width"]) * 0.5)
	var on_shoulder: bool = absf(lateral_m) > safe_half + 0.45
	var grip: float = (0.66 if on_shoulder else 1.0) * (1.0 + tyre_level * 0.035)
	var condition: float = maxf(0.35, 1.0 - damage * 0.0065)
	var pull: float = float(_spec["engine"]) * load_factor * condition * (1.0 + engine_level * 0.10) * grip
	pull *= 1.0 - 0.35 * speed_ratio
	var braking: float = float(_spec["brake"]) * (1.0 + 0.1 * brake_level) * grip / (1.0 + load_ratio * 0.18)
	# The grade is a continuous rise/run value, so its gravitational acceleration is smooth.
	var acceleration: float = -9.81 * grade * cos(heading_error) / sqrt(1.0 + grade * grade)
	if speed_abs > 0.04:
		acceleration -= signf(speed_mps) * (0.13 + 0.00175 * speed_abs * speed_abs + (0.34 if on_shoulder else 0.0))
	# Brake has priority. Holding brake after the truck stops engages reverse.
	var service_braking: bool = false
	if handbrake:
		speed_mps = move_toward(speed_mps, 0.0, braking * 1.45 * dt)
		acceleration = 0.0
		service_braking = true
	elif brake > 0.06:
		service_braking = true
		if speed_mps > 0.15:
			speed_mps = move_toward(speed_mps, 0.0, braking * brake * dt)
			# Do not let grade cross zero while service brakes are applied.
			if speed_mps < 0.12:
				acceleration = 0.0
		elif fuel > 0.0 and damage < 100.0:
			acceleration -= pull * 0.63 * brake
		else:
			speed_mps = 0.0
			acceleration = 0.0
	elif throttle > 0.025:
		if speed_mps < -0.15:
			speed_mps = move_toward(speed_mps, 0.0, braking * throttle * dt)
			service_braking = true
		else:
			acceleration += pull * throttle
	else:
		# Engine braking; at a standstill the automatic gearbox holds for mild grades.
		if speed_abs > 0.04:
			acceleration -= signf(speed_mps) * (0.12 + 0.016 * speed_abs)
		elif absf(grade) < 0.20:
			speed_mps = 0.0
			acceleration = 0.0
	var old_speed: float = speed_mps
	speed_mps = clampf(speed_mps + acceleration * dt, -6.0, top_speed)
	if service_braking and old_speed > 0.15 and speed_mps < 0.0:
		speed_mps = 0.0
	if handbrake and absf(speed_mps) < 0.07:
		speed_mps = 0.0

	# Road-coordinate steering. The road-follow assist compensates most curvature;
	# players still control lateral position, cornering speed, and braking.
	# This avoids expensive tire/rigid-body solving and is forgiving on touchscreens.
	var assist: float = 0.0
	if steering_assist and absf(_steer) < 0.07:
		assist = clampf(-lateral_m * 0.038, -0.14, 0.14)
	var steering_angle: float = 0.54 / (1.0 + speed_abs / 5.0)
	var direction: float = -1.0 if speed_mps < -0.12 else 1.0
	var target_heading: float = (_steer * steering_angle + assist) * direction
	if absf(speed_mps) > 0.13:
		var steering_response: float = (1.85 + tyre_level * 0.1) * minf(1.0, speed_abs / 2.2 + 0.25) * grip
		heading_error = lerpf(heading_error, target_heading, minf(dt * steering_response, 1.0))
	else:
		heading_error = move_toward(heading_error, 0.0, dt * 0.3)
	var advance: float = speed_mps * cos(heading_error) * dt
	lateral_m += speed_mps * sin(heading_error) * dt
	distance_m = clampf(distance_m + advance, 0.0, _route_length())
	if (distance_m <= 0.001 and speed_mps < 0.0) or (distance_m >= _route_length() - 0.001 and speed_mps > 0.0):
		speed_mps = 0.0

	var next: Dictionary = _world.call("pose", distance_m)
	var old_forward: Vector3 = Vector3(current["forward"])
	var old_right: Vector3 = Vector3(current["right"])
	var new_forward: Vector3 = Vector3(next["forward"])
	# Reduced tangent change preserves a slight drift sensation on hairpins.
	var old_forward_flat: Vector3 = Vector3(old_forward.x, 0.0, old_forward.z).normalized()
	var next_forward_flat: Vector3 = Vector3(new_forward.x, 0.0, new_forward.z).normalized()
	var turn: float = atan2(next_forward_flat.dot(old_right), next_forward_flat.dot(old_forward_flat))
	heading_error = clampf(heading_error - turn * (0.17 if steering_assist else 0.55), -0.75, 0.75)
	_previous_forward = new_forward
	var actual_half: float = float(next.get("width", road_half * 2.0)) * 0.5
	var edge_limit: float = actual_half + 0.72
	if absf(lateral_m) > edge_limit:
		var side: float = signf(lateral_m)
		var impact_speed: float = absf(speed_mps)
		lateral_m = side * edge_limit
		if _impact_cooldown <= 0.0:
			_impact_cooldown = 1.15
			var durability: float = 1.0 + _level("durability", "armor") * 0.12
			damage = clampf(damage + (1.5 + impact_speed * 0.52) / durability, 0.0, 100.0)
			cargo_condition = maxf(0.0, cargo_condition - 1.5 - impact_speed * 0.39)
			if impact_speed > 11.5 or (impact_speed > 8.5 and load_ratio > 0.7 and absf(_steer) > 0.82):
				rolled_over = true
				_roll_direction = -side
				damage = minf(100.0, damage + 19.0)
				cargo_condition = maxf(0.0, cargo_condition - 17.0)
				speed_mps = 0.0
			else:
				speed_mps *= 0.38
		heading_error = -side * 0.055 * (1.0 if speed_mps >= 0.0 else -1.0)
	# Running the engine and using throttle consume fuel proportionally to cargo,
	# even during test runs with no fuel station.
	var fuel_capacity: float = 1.0 + 0.10 * _level("fuel_capacity", "fuel")
	var reverse_power: float = brake * 0.7 if speed_mps < -0.05 else 0.0
	var load: float = maxf(throttle, reverse_power)
	engine_stress = clampf(load * (0.62 + maxf(0.0, grade) * 2.0 + load_ratio * 0.22), 0.0, 1.0)
	if fuel > 0.0:
		fuel = maxf(0.0, fuel - dt * float(_spec["fuel_rate"]) * (0.065 + load * (0.85 + load_ratio * 0.23 + maxf(grade, 0.0))) / fuel_capacity)

	_gear_update(load)
	_place(next)
	_update_visual(dt, service_braking, on_shoulder)

func set_body_color(value: String) -> void:
	if is_instance_valid(_body_material): _body_material.albedo_color = Color.from_string(value,Color(_spec["color"]))

func set_realtime_shadows(enabled: bool) -> void:
	if not is_instance_valid(_visual): return
	for child in _visual.get_children():
		if child is MeshInstance3D and str(child.name) in ["Cabin","CabLower","Chassis","CargoDeck"]:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_headlights(enabled: bool) -> void:
	headlights_on = enabled
	for lamp: SpotLight3D in _head_lights:
		if is_instance_valid(lamp):
			lamp.visible = enabled
	if is_instance_valid(_headlight_material):
		_headlight_material.emission_enabled = enabled

func _route_length() -> float:
	return float(_world.get("total_length"))

func _level(key: String, alternate: String = "") -> float:
	if upgrades.has(key):
		return clampf(float(upgrades[key]), 0.0, 10.0)
	if not alternate.is_empty() and upgrades.has(alternate):
		return clampf(float(upgrades[alternate]), 0.0, 10.0)
	return 0.0

func _gear_update(load: float) -> void:
	var kph: float = absf(speed_mps) * 3.6
	if speed_mps < -0.12:
		gear = "R"
		rpm = clampf(900.0 + kph * 65.0 + load * 600.0, 800.0, 3200.0)
	elif kph < 0.4:
		gear = "N"
		rpm = 850.0 + load * 420.0
	else:
		var g: int = clampi(int(kph / 15.5) + 1, 1, 6)
		gear = str(g)
		rpm = clampf(1050.0 + fmod(kph, 15.5) * 96.0 + load * 500.0, 850.0, 3400.0)

func _place(p: Dictionary) -> void:
	var fwd: Vector3 = Vector3(p["forward"]).normalized()
	var road_right: Vector3 = Vector3(p["right"]).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD
	if road_right.length_squared() < 0.01:
		road_right = fwd.cross(Vector3.UP).normalized()
	var up: Vector3 = road_right.cross(fwd).normalized()
	var truck_forward: Vector3 = (fwd * cos(heading_error) + road_right * sin(heading_error)).normalized()
	var truck_right: Vector3 = truck_forward.cross(up).normalized()
	up = truck_right.cross(truck_forward).normalized()
	global_transform = Transform3D(Basis(truck_right, up, -truck_forward).orthonormalized(), Vector3(p["position"]) + road_right * lateral_m)

func _update_visual(dt: float, braking: bool, shoulder: bool) -> void:
	if not is_instance_valid(_visual):
		return
	var radius: float = float(_spec["wheel"])
	_spin = fposmod(_spin - speed_mps / radius * dt, TAU)
	for pivot: Node3D in _wheel_pivots:
		if is_instance_valid(pivot):
			pivot.rotation.x = _spin
	var suspension_level: float = _level("suspension")
	var ride: float = 0.012 + (0.017 if shoulder else 0.0)
	var bob: float = sin(_runtime * (6.0 + absf(speed_mps) * 0.3)) * ride * minf(absf(speed_mps) * 0.25, 1.0) / (1.0 + suspension_level * 0.1)
	var lean: float = -_steer * absf(speed_mps) * 0.0032 / (1.0 + suspension_level * 0.08)
	if rolled_over:
		return
	_visual.position.y = lerpf(_visual.position.y, bob, minf(1.0, dt * 5.0))
	_visual.rotation.z = lerpf(_visual.rotation.z, lean, minf(1.0, dt * 4.5))
	_visual.rotation.x = lerpf(_visual.rotation.x, -0.018 if braking else 0.0, minf(1.0, dt * 5.0))
	if is_instance_valid(_rear_brake_material):
		_rear_brake_material.emission_enabled = braking

func _material(c: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = roughness
	return mat

func _box(parent: Node3D, label: String, pos: Vector3, dims: Vector3, mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = _unit_box
	item.position = pos
	item.scale = dims
	item.material_override = mat
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func _build_visual() -> void:
	if is_instance_valid(_contact_shadow):
		remove_child(_contact_shadow)
		_contact_shadow.queue_free()
	if is_instance_valid(_visual):
		remove_child(_visual)
		_visual.queue_free()
	_wheel_pivots.clear()
	_head_lights.clear()
	_visual = Node3D.new()
	_visual.name = "TruckVisual"
	add_child(_visual)
	_unit_box = BoxMesh.new()
	_unit_box.size = Vector3.ONE
	var width: float = float(_spec["width"])
	var length: float = float(_spec["length"])
	var radius: float = float(_spec["wheel"])
	_build_contact_shadow(width, length)
	var wheel_width: float = 0.25 if model_id == 0 else 0.36
	var source_color: Color = Color.from_string(str(upgrades.get("color",_spec["color"])),Color(_spec["color"])) if upgrades.has("color") else Color(_spec["color"])
	var body_material: StandardMaterial3D = _material(source_color)
	_body_material = body_material
	var glass_material: StandardMaterial3D = _material(Color("#203f50"), 0.42)
	var panel_material: StandardMaterial3D = _material(Color("#2d3237"))
	_mat_tire = _material(Color("#202326"))
	_mat_steel = _material(Color("#949c9c"), 0.7)
	_mat_dark = panel_material
	_mat_cargo = _material(Color("#b28b64"))
	_headlight_material = _material(Color("#f0e6b1"))
	_headlight_material.emission = Color("#fff0c2")
	_headlight_material.emission_energy_multiplier = 1.3
	_rear_brake_material = _material(Color("#ab3525"))
	_rear_brake_material.emission = Color("#ff4638")
	_rear_brake_material.emission_energy_multiplier = 1.25
	var base_y: float = radius * 1.45
	var body_height: float = 0.54 if model_id == 0 else 0.47
	var cab_z: float = -length * 0.5 + (0.91 if model_id == 0 else 0.97)
	var cab_len: float = 1.65 if model_id == 0 else 1.7
	var cabin_h: float = 1.25 if model_id == 0 else 1.65
	var cab_y: float = base_y + body_height + cabin_h * 0.5
	# Shared primitive meshes; each item is only a box or a low-sided cylinder.
	_box(_visual, "Chassis", Vector3(0, base_y, 0), Vector3(width * 0.68, 0.26, length * 0.91), panel_material)
	_box(_visual, "CabLower", Vector3(0, base_y + body_height * 0.35, cab_z), Vector3(width, body_height, cab_len), body_material)
	_box(_visual, "Cabin", Vector3(0, cab_y, cab_z + 0.12), Vector3(width * 0.93, cabin_h, cab_len * 0.90), body_material)
	var front_z: float = cab_z + 0.12 - cab_len * 0.45
	_box(_visual, "Windshield", Vector3(0, cab_y + cabin_h * 0.12, front_z - 0.012), Vector3(width * 0.80, cabin_h * 0.50, 0.045), glass_material)
	_box(_visual, "WindshieldDivider", Vector3(0, cab_y + cabin_h * 0.12, front_z - 0.035), Vector3(0.055, cabin_h * 0.52, 0.022), body_material)
	for side: float in [-1.0, 1.0]:
		_box(_visual, "SideWindow", Vector3(side * width * 0.474, cab_y + cabin_h * 0.10, cab_z + 0.08), Vector3(0.035, cabin_h * 0.52, cab_len * 0.59), glass_material)
		_box(_visual, "Mirror", Vector3(side * (width * 0.57), cab_y + 0.08, front_z + 0.13), Vector3(0.15, 0.28, 0.13), panel_material)
		_box(_visual, "Headlamp", Vector3(side * width * 0.34, base_y + 0.19, -length * 0.5 - 0.015), Vector3(width * 0.17, 0.20, 0.07), _headlight_material)
		_box(_visual, "TailLamp", Vector3(side * width * 0.36, base_y + 0.12, length * 0.5 + 0.025), Vector3(0.25, 0.18, 0.06), _rear_brake_material)
		# Only two cheap, shadowless spotlights, and disabled by default.
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side * width * 0.34, base_y + 0.19, -length * 0.5 - 0.06)
		lamp.rotation.x = -0.105
		lamp.light_color = Color("#fff3cc")
		lamp.light_energy = 1.7
		lamp.spot_range = 18.0
		lamp.spot_angle = 31.0
		lamp.shadow_enabled = false
		lamp.visible = headlights_on
		_visual.add_child(lamp)
		_head_lights.append(lamp)
	_box(_visual, "FrontBumper", Vector3(0, base_y - 0.06, -length * 0.5 - 0.045), Vector3(width * 1.06, 0.20, 0.22), _mat_steel)
	_box(_visual, "Grille", Vector3(0, base_y + 0.19, -length * 0.5 - 0.06), Vector3(width * 0.40, 0.33, 0.045), panel_material)
	_box(_visual, "RearBumper", Vector3(0, base_y - 0.04, length * 0.5), Vector3(width, 0.19, 0.21), panel_material)
	var cargo_front: float = cab_z + cab_len * 0.57
	var deck_len: float = length * 0.5 - cargo_front - 0.15
	var deck_z: float = cargo_front + deck_len * 0.5
	var deck_y: float = base_y + body_height * 0.5
	_box(_visual, "CargoDeck", Vector3(0, deck_y, deck_z), Vector3(width * 0.98, 0.25, deck_len), panel_material)
	var side_h: float = 0.32 if model_id == 0 else 0.53
	for side: float in [-1.0, 1.0]:
		_box(_visual, "BedRail", Vector3(side * width * 0.46, deck_y + side_h * 0.5 + 0.12, deck_z), Vector3(0.13, side_h, deck_len), body_material)
	_box(_visual, "Tailgate", Vector3(0, deck_y + side_h * 0.5 + 0.12, length * 0.5 - 0.15), Vector3(width * 0.92, side_h, 0.13), body_material)
	_box(_visual, "Headboard", Vector3(0, deck_y + 0.42, cargo_front + 0.08), Vector3(width * 0.96, 0.62, 0.16), body_material)
	_cargo_visual = Node3D.new()
	_cargo_visual.name = "Cargo"
	_cargo_visual.position = Vector3(0, deck_y + 0.125, deck_z)
	_visual.add_child(_cargo_visual)
	# Geometry is shared by all wheels/hubs; 12 sides is enough for distant/mobile.
	_wheel_mesh = CylinderMesh.new()
	_wheel_mesh.top_radius = radius
	_wheel_mesh.bottom_radius = radius
	_wheel_mesh.height = wheel_width
	_wheel_mesh.radial_segments = 12
	_wheel_mesh.rings = 1
	_hub_mesh = CylinderMesh.new()
	_hub_mesh.top_radius = radius * 0.50
	_hub_mesh.bottom_radius = radius * 0.50
	_hub_mesh.height = wheel_width + 0.02
	_hub_mesh.radial_segments = 10
	_hub_mesh.rings = 1
	var axles: Array[float] = [-length * 0.5 + radius + 0.33, length * 0.5 - radius - 0.35]
	if model_id == 2:
		axles.append(length * 0.5 - radius * 3.15 - 0.35)
	for axle_z: float in axles:
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * (width * 0.5 - wheel_width * 0.24), radius, axle_z)
			_visual.add_child(pivot)
			_wheel_pivots.append(pivot)
			_wheel_piece(pivot, _wheel_mesh, _mat_tire)
			_wheel_piece(pivot, _hub_mesh, _mat_steel)
	_update_cargo_visual()
	set_headlights(headlights_on)

func _build_contact_shadow(width: float, length: float) -> void:
	# A single unshaded oval supplies inexpensive contact grounding on Ultra Lite.
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.008
	mesh.radial_segments = 20
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.05, 0.06, 0.05, 0.28)
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	_contact_shadow.mesh = mesh
	_contact_shadow.material_override = mat
	_contact_shadow.scale = Vector3(width * 0.55, 1.0, length * 0.49)
	_contact_shadow.position.y = 0.055
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)

func _wheel_piece(parent: Node3D, mesh: Mesh, mat: Material) -> void:
	var wheel := MeshInstance3D.new()
	wheel.mesh = mesh
	wheel.material_override = mat
	wheel.rotation.z = PI * 0.5
	wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wheel)

func _update_cargo_visual() -> void:
	if not is_instance_valid(_cargo_visual):
		return
	for child: Node in _cargo_visual.get_children():
		_cargo_visual.remove_child(child)
		child.queue_free()
	if cargo_kg <= 0.001:
		return
	var width: float = float(_spec["width"])
	var length: float = float(_spec["length"])
	var fraction: float = clampf(cargo_kg / maxf(get_capacity(), 1.0), 0.10, 1.25)
	var cargo_dims := Vector3(width * 0.80, (0.48 + fraction * 0.75) * (0.78 if model_id == 0 else 1.0), minf(length * 0.40, length - 2.30))
	_box(_cargo_visual, "Load", Vector3(0, cargo_dims.y * 0.5, 0), cargo_dims, _mat_cargo)
	# Dark tie-down bars read clearly without detailed textures or per-cargo meshes.
	for z: float in [-cargo_dims.z * 0.33, cargo_dims.z * 0.33]:
		_box(_cargo_visual, "TieDown", Vector3(0.0, cargo_dims.y + 0.012, z), Vector3(cargo_dims.x + 0.035, 0.025, 0.065), _mat_dark)
