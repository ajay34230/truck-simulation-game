class_name DeliveryTruck
extends Node3D
## A cheap, deterministic, road-coordinate truck simulation for the mobile trial.
## Local axes: -Z forward, +X driver's right, +Y up; origin is at road level.

const Surface = preload("res://scripts/road_surface.gd")
const Loads = preload("res://scripts/vehicle_loads.gd")
const Powertrain = preload("res://scripts/truck_powertrain.gd")
const Suspension = preload("res://scripts/truck_suspension.gd")
const Parts = preload("res://scripts/part_service.gd")
const Heat = preload("res://scripts/part_heat.gd")
const WIND_SPEED: float = 28.0 # m/s of headwind for each unit of weather_headwind
const Trailer = preload("res://scripts/trailer.gd")
const TruckModel = preload("res://scripts/truck_model.gd")
const CargoBody = preload("res://scripts/cargo_body.gd")
const Contact = preload("res://scripts/solid_contact.gd")
const Beside = preload("res://scripts/roadside.gd")
const BOUNCE: float = 0.05 # share of the speed into a wall that comes back
const Style=preload("res://scripts/trip_rules.gd")
const SCRAPE: float = 0.36 # friction of truck metal on walls and rails
const RAIL_HEIGHT: float = 0.62 # m, where a guard rail or kerb pushes on the truck
const WEAR_COMPONENTS = ["engine","transmission","suspension","tyres","brakes","chassis","steering","bodywork","fuel_system","cargo_platform"]
const Models = preload("res://scripts/fleet.gd")
const SPECS: Array[Dictionary] = Models.SPECS
const TRUCK_NAMES: Array[String] = ["Trail Pickup", "Cargo 4×2", "Summit Hauler"]

var model_id: int = 0
var frame: int = 0 # engine, gearbox and spring family: 0 pickup, 1 two-axle, 2 three-axle
var body: String = "open" # see Fleet.BODIES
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
var signal_way: int = 0 # indicator: -1 left, 1 right, 0 off; goes off by itself after the turn
var hazard: bool = false # both sides blink
const BLINK: float = 0.36 # s on, s off
var signal_lit: bool = false # the lamps are bright right now
var _blink: float = 0.0
var _signal_turned: bool = false
var _signal_materials: Array[StandardMaterial3D] = [] # left, right
var steering_assist: bool = false
var branch_id: int = 0
var bridge_status: String = ""
var traffic_status: String = ""
var speed_limit_kmh: float = 0.0
var weather_grip: float = 1.0
var weather_wind: float = 0.0 # signed lateral acceleration, m/s²
var easy: bool=false # easy driving, set at the start of a trip
var _last_grip: float=1.0
var weather_headwind: float = 0.0 # positive = against the nose
var weather_drag: float = 0.0 # extra rolling drag of snow or soaked ground, share of weight
const DIRT: Dictionary = {"gravel":Color(0.55,0.46,0.36),"dirt":Color(0.42,0.30,0.20),"mud":Color(0.24,0.17,0.11),"sand":Color(0.66,0.50,0.35),"snow":Color(0.80,0.83,0.87),"rocky":Color(0.50,0.45,0.40),"field":Color(0.40,0.30,0.20)}
var weather_wet: float = 0.0 # 0..1
var dirt: float = 0.0 # 0 clean to 1; only looks, seen on the realistic models
var _dirt_colour := Color(0.42,0.31,0.21)
var _dirt_shown: float = -1.0
var weather_dust: float = 0.0 # 0..1
var heat: Dictionary = {"brakes":20.0,"engine":82.0} # C
var component_wear: Dictionary = {}
var wear_enabled: bool = true
var road_sim_enabled: bool = true
var road_profile: Dictionary = {}
var road_warning: String = ""
var bump_g: float = 0.0
var front_axle_load: float = 0.0
var rear_axle_load: float = 0.0
var contact_loads: Vector4 = Vector4.ZERO # FL, FR, rear-group L/R (newtons)
var center_of_gravity: Vector2 = Vector2.ZERO # static front fraction, height metres
var tractive_force_limit: float = 0.0 # current driven normal load × road grip, N
var engine_tractive_force: float = 0.0 # available engine force after longitudinal grip limit, N
var lateral_force_capacity: float = 0.0 # load-sensitive lateral support limit, N
var service_brake_forces: Vector2 = Vector2.ZERO # front/rear groups, N
var brake_grip_limited: bool = false # demand reaches tyre limit; not a measured wheel lock
var applied_tyre_force: float = 0.0 # signed longitudinal tyre force, N
var combined_lateral_budget: float = 0.0 # remaining lateral force, N
var suspension: Suspension.State = Suspension.State.new() # per-wheel travel and loads
var suspension_params: Dictionary = {}
var road_contact: float = 1.0 # share of normal grip left while wheels hop, 0..1
var tip_angle: float = 0.0 # rad, whole truck about its outer wheels; sign as lateral_acceleration
var _tip_rate: float = 0.0
var _support_ay: float = 0.0
var _suspension_key: Vector3 = Vector3(-1,-1,-1)
var engine_brake_force: float = 0.0 # closed-throttle drag at the driven tyres, N
var _gear_index: int = 0 # -1 reverse, 0 neutral, 1..6
var _since_shift: float = 1.0
var _shift_left: float = 0.0 # seconds of reduced drive remaining in this gear change
var _torque_build: float = 0.0 # 0..1, smooth throttle response
var cargo_shift: Vector2 = Vector2.ZERO # m, load moved right (x) and toward the cab (y)
var cargo_rise: float = 0.0 # m, this load's centre of gravity above the usual height
var load_push: Vector2 = Vector2.ZERO # m/s2 the body gives the load, grade included: right, forward
var _cargo_look: Dictionary = {}
var _cargo_rest: Vector3 = Vector3.ZERO
var _cargo_dims: Vector3 = Vector3.ONE
var _cargo_securement: String = "straps"
var lateral_slip_mps: float = 0.0
var lateral_acceleration: float = 0.0
var longitudinal_acceleration: float = 0.0
var _traffic_limit_mps: float = -1.0
var _traffic_stop_s: float = -1.0
var _road_yaw_rate: float = 0.0
var _yaw_rate: float = 0.0
var _front_steer_angle: float = 0.0
var _curve_timer: float = 0.0
var _curve_speed_cap: float = 100.0
var _front_axle_pivots: Array[Node3D] = []
var _body_material: StandardMaterial3D

var _world: Node # the road the truck is on; the map's main road is _map
var _map: Node
var road_id: int = 0 # 0 = the region's main road, 1 to 10 = the other roads of the map
var _spec: Dictionary = SPECS[0]
var _visual: Node3D
var trailer: Trailer # only behind the highway truck
var trailer_load: float = 0.0 # N on the trailer's own wheels
## Head lamps: strength, reach in metres, half angle. Dipped beams light about 45 m of road.
const BEAM := Vector3(16.0,75.0,34.0)
var _contact_shadow: MeshInstance3D
var _cargo_visual: Node3D
var _wheel_pivots: Array[Node3D] = []
var _head_lights: Array[SpotLight3D] = []
var _lamp_share: float = 1.0 # RealSky.SPARE with a real sky, so the lamps fit its exposure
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
# Beside the road. All zero while every wheel is on the paving.
var off_road: float = 0.0 # share of wheels off the paving, 0..1
var lift: float = 0.0 # m, truck above the flat road cross-section
var ground_pitch: float = 0.0 # rad, nose up over the ground under the wheels
var ground_roll: float = 0.0 # rad, right side up
var airborne: bool = false
var sink: float = 0.0 # 0..1, wheels dug into soft ground
var water_depth: float = 0.0 # m
var wet_brakes: float = 0.0 # 0..1
var barriers: Array = [] # solid lines of a road event, see RoadEvents: [from, to, name]
var knock: float = 0.0 # damage points of the newest hit, for its sound; the game sets it back
var rubbing: float = 0.0 # m/s along something solid right now
var last_hit: Dictionary = {} # newest contact with something solid: kind, severity, broke
var hits: int = 0
var _hit_counted: float = 0.0
var _rub_left: float = 0.0 # s: still sliding along the same railing, which is one crash and not many
var _lift_v: float = 0.0
var _ground_was: float = 0.0
var _slam_wait: float = 0.0
var _under: Array = [] # ground under FL, FR, RL, RR
var _rear_brake_material: StandardMaterial3D

func setup(world: Node, p_model_id: int = 0, p_upgrades: Dictionary = {}, p_cargo_kg: float = 0.0) -> void:
	if is_instance_valid(trailer): trailer.queue_free()
	trailer = null; trailer_load = 0.0
	_world = world; _map = world; road_id = 0
	model_id = clampi(p_model_id, 0, SPECS.size() - 1)
	_spec = SPECS[model_id]
	frame = Models.frame(model_id)
	body = str(p_upgrades.get("body",Models.TRUCKS[model_id].body))
	upgrades = p_upgrades.duplicate()
	cargo_kg = maxf(0.0, p_cargo_kg)
	fuel = 100.0
	damage = 0.0
	cargo_condition = 100.0
	component_wear.clear()
	for key in WEAR_COMPONENTS: component_wear[key]=0.0
	weather_grip=1.0; weather_wind=0.0; wear_enabled=true; road_sim_enabled=true
	weather_headwind=0.0; weather_drag=0.0; weather_dust=0.0; weather_wet=0.0; heat=Heat.start(_region())
	road_profile={}; road_warning=""; bump_g=0.0; cargo_shift=Vector2.ZERO; cargo_rise=0.0; load_push=Vector2.ZERO; _cargo_look={}; _cargo_securement="straps"
	headlights_on = false; signal_way=0; hazard=false; signal_lit=false
	_build_visual()
	reset_at(0.0)

## New parts, wheels or paint without losing place, speed, load, wear or heat.
func refit(p_upgrades: Dictionary) -> void:
	var lamps: bool = headlights_on
	upgrades = p_upgrades.duplicate(); upgrades["body"] = body
	_build_visual(); _suspension_key = Vector3(-1,-1,-1); _refresh_suspension()
	set_headlights(lamps); set_cargo_shift(cargo_shift.x,cargo_shift.y); _update_visual(0.0,false,false)

func _region() -> int:
	var id: Variant=_world.get("region_id") if is_instance_valid(_world) else null
	return int(id) if id!=null else 0

func set_cargo(weight_kg: float) -> void:
	cargo_kg = maxf(0.0, weight_kg)
	if is_instance_valid(_world): _update_contact_loads(_pose(distance_m))
	_update_cargo_visual()

func wear_state(data: Dictionary) -> void:
	for key in WEAR_COMPONENTS: component_wear[key]=clampf(float(data.get(key,0.0)),0.0,100.0)

func add_wear(key: String, amount: float) -> void:
	if wear_enabled and WEAR_COMPONENTS.has(key): component_wear[key]=clampf(float(component_wear.get(key,0.0))+maxf(0.0,amount),0.0,100.0)

func _care(key: String) -> float:
	# Upgraded parts wear more slowly.
	return 1.0/(1.0+Parts.SLOWER_WEAR*_level(key))

## Dust and mud settle with every kilometre, quicker off the asphalt and in wind with sand; rain on asphalt washes some off.
func _get_dirty(metres: float) -> void:
	var ground: String=str(road_profile.get("name","asphalt")); var soft: bool=DIRT.has(ground); var wet: bool=weather_wet>0.5
	var per_km: float=(0.16 if wet else 0.09) if soft else (-0.06 if wet else 0.022+0.05*weather_dust)
	dirt=clampf(dirt+metres*0.001*per_km,0.0 if per_km>0.0 else minf(dirt,0.15),1.0)
	if soft: _dirt_colour=_dirt_colour.lerp(DIRT[ground],minf(1.0,metres*0.002))
	if absf(dirt-_dirt_shown)>0.01: _show_dirt()

func set_dirt(much: float) -> void: dirt=clampf(much,0.0,1.0); _show_dirt()

func _show_dirt() -> void:
	_dirt_shown=dirt
	if is_instance_valid(_visual): TruckModel.dirty(_visual,dirt,_dirt_colour)
	if is_instance_valid(trailer): TruckModel.dirty(trailer,dirt,_dirt_colour)

func _wear_from_use(metres: float, load: float, load_ratio: float, grade: float, dt: float) -> void:
	# Ordinary use ages every part a little; crashes and potholes add to it elsewhere.
	if not wear_enabled or metres<=0.0: return
	var braking: float=(service_brake_forces.x+service_brake_forces.y)*absf(speed_mps)*dt/_empty_mass()
	var used: Dictionary=Parts.use_wear(metres,load_ratio,float(road_profile.get("roughness",0.025)),load,rpm/get_redline_rpm(),braking,lateral_acceleration/9.81,grade,float(road_profile.get("tyre_wear",1.0)),cargo_kg/maxf(1.0,get_capacity()))
	used.brakes*=Heat.brake_wear(heat.brakes); used.engine*=Heat.engine_wear(heat.engine)*(1.0+0.5*weather_dust)
	used.tyres*=1.0+Parts.UNEVEN_TYRES*float(component_wear.get("suspension",0.0))*0.01
	for key: String in used: component_wear[key]=minf(100.0,float(component_wear.get(key,0.0))+float(used[key])*_care(key)*(Style.EASY_USE if easy else 1.0))

func component_health(key: String) -> float:
	return maxf(0.25,1.0-float(component_wear.get(key,0.0))*0.0075)

func set_cargo_shift(offset: float, forward: float = 0.0) -> void:
	# Moves the load's weight as well as its picture: see _update_contact_loads.
	cargo_shift=Vector2(clampf(offset,-1.15,1.15),clampf(forward,-0.8,0.8))
	CargoBody.place(_cargo_visual,_cargo_rest,_cargo_dims,cargo_shift,bool(_cargo_look.get("tank",false)))

func set_cargo_look(look: Dictionary, rise: float = 0.0) -> void:
	cargo_rise=rise
	if look==_cargo_look: return
	_cargo_look=look.duplicate()
	_cargo_securement=str(look.get("held",_cargo_securement))
	_update_cargo_visual()

func set_cargo_securement(method: String) -> void:
	var look: Dictionary=_cargo_look.duplicate()
	look["held"]=method
	set_cargo_look(look,cargo_rise)

func animate_cargo_loading() -> void:
	if DisplayServer.get_name()=="headless" or not is_instance_valid(_cargo_visual):return
	_cargo_visual.scale=Vector3(1.0,0.15,1.0)
	var tween:=create_tween()
	tween.tween_property(_cargo_visual,"scale",Vector3.ONE,0.7).set_trans(Tween.TRANS_SINE)

func get_capacity() -> float:
	return float(_spec["capacity"]) * float(upgrades.get("body_room",1.0)) * (1.0 + Parts.CARGO_ROOM * _level("cargo_capacity", "capacity"))

## 1: the driver sits on the right, as in India; -1: on the left.
var wheel_side: float = 1.0
func get_cab_camera_offset() -> Vector3:
	# Ahead of the colored body/windscreen for the lightweight cabin placeholder.
	return Vector3(0.5*wheel_side, 2.15 + float(frame) * 0.36, -float(_spec["length"]) * 0.5 - 0.06)

func get_max_speed() -> float:
	return float(_spec["max_speed"]) * (1.0 + Parts.ENGINE_SPEED * _level("engine", "engine_power"))

func reset_at(s: float) -> void:
	if not is_instance_valid(_world):
		return
	distance_m = clampf(s, 0.0, _route_length())
	branch_id = 0; signal_way=0; _signal_turned=false; _show_signals()
	bridge_status = ""
	traffic_status = ""
	_traffic_limit_mps = -1.0
	_traffic_stop_s = -1.0
	lateral_slip_mps = 0.0
	lateral_acceleration = 0.0
	longitudinal_acceleration = 0.0
	tractive_force_limit = 0.0; engine_tractive_force = 0.0; lateral_force_capacity=0.0
	service_brake_forces=Vector2.ZERO; brake_grip_limited=false; applied_tyre_force=0.0; combined_lateral_budget=0.0
	_yaw_rate = 0.0
	_road_yaw_rate = 0.0
	_curve_timer = 0.0
	_curve_speed_cap = 100.0
	lateral_m = 0.0
	speed_mps = 0.0
	heading_error = 0.0
	rolled_over = false
	_steer = 0.0
	_spin = 0.0
	_impact_cooldown = 0.5
	lift=0.0; _lift_v=0.0; _ground_was=0.0; _slam_wait=0.0; ground_pitch=0.0; ground_roll=0.0; airborne=false; sink=0.0; water_depth=0.0; wet_brakes=0.0; off_road=0.0; _under=[]; last_hit={}; _hit_counted=0.0
	suspension.reset(); road_contact=1.0; tip_angle=0.0; _tip_rate=0.0; _support_ay=0.0; _suspension_key=Vector3(-1,-1,-1)
	_refresh_suspension()
	bump_g=0.0
	_gear_index=0; _since_shift=1.0; _shift_left=0.0; _torque_build=0.0; engine_brake_force=0.0; rpm=_idle_rpm()
	_gear_update(0.0)
	var p: Dictionary = _world.call("pose", distance_m)
	_previous_forward = Vector3(p["forward"]).normalized()
	_update_contact_loads(p)
	_place(p)
	if is_instance_valid(_visual):
		_visual.rotation = Vector3.ZERO
		_visual.position = Vector3.ZERO
	if is_instance_valid(trailer): trailer.left_behind=false; trailer.straighten(); trailer.follow(self,_pose,0.0)

func _update_contact_loads(pose_value: Dictionary) -> void:
	# Estimated CG geometry for the original three low-poly trucks, not manufacturer data.
	center_of_gravity = Loads.combined_cg(float(_spec.mass),_on_truck(),float(_spec.empty_front),float(_spec.cargo_front),float(_spec.empty_cg_y),float(_spec.cargo_cg_y)+cargo_rise)
	var own: float=float(_spec.mass)+_on_truck()
	var share: float=_on_truck()/maxf(1.0,own)
	center_of_gravity.x=clampf(center_of_gravity.x+share*cargo_shift.y/float(_spec.base),0.05,0.95)
	var grade: float=clampf(float(pose_value.get("slope",0.0)),-0.35,0.35)
	var normal_g: float=Loads.G/sqrt(1.0+grade*grade)
	# Effective contact forces include grade gravity projected into truck-local axes.
	var slope_g: float=normal_g*grade
	var ax: float=longitudinal_acceleration+slope_g*cos(heading_error)+normal_g*sin(ground_pitch)
	var ay: float=lateral_acceleration-slope_g*sin(heading_error)+normal_g*sin(ground_roll)
	load_push=Vector2(ay,ax)
	# A load that slid outward tips the truck like extra cornering.
	var aside: float=share*cargo_shift.x
	_support_ay=ay-normal_g*aside/maxf(0.1,center_of_gravity.y)
	trailer_load=maxf(0.0,get_gross_mass_kg()-own)*normal_g
	contact_loads=Loads.contacts(own,float(_spec.base),get_track_width(),center_of_gravity.x,center_of_gravity.y,ax,_support_ay,normal_g)
	front_axle_load=Loads.front(contact_loads)
	rear_axle_load=Loads.rear(contact_loads)

func _refresh_suspension() -> void:
	# Springs depend only on truck, cargo, upgrade and wear, so rebuild on change.
	var key := Vector3(_on_truck(),_level("suspension"),snappedf(component_health("suspension"),0.02))
	if key==_suspension_key: return
	var old: Dictionary=suspension_params
	suspension_params=Suspension.params_for(frame,_spec,_on_truck(),key.y,key.z)
	if suspension.primed and not old.is_empty(): Suspension.rebase(suspension,old,suspension_params)
	_suspension_key=key

func _step_suspension(prior: float, dt: float) -> void:
	# Physics only: runs the same on every graphics preset and without a screen.
	_refresh_suspension()
	var live: bool=road_sim_enabled
	Suspension.advance(suspension,prior,distance_m,lateral_m,float(road_profile.get("roughness",0.0)) if live else 0.0,road_profile.get("hazard",{}) if live else {},contact_loads,suspension_params,dt,cos(heading_error))
	# A wheel that is light for a moment cannot use its full share of grip.
	var c: Vector4=suspension.contact
	var kept: float=minf(c.x,contact_loads.x)+minf(c.y,contact_loads.y)+minf(c.z,contact_loads.z)+minf(c.w,contact_loads.w)
	var share: float=clampf(kept/maxf(1.0,Loads.total(contact_loads)),0.35,1.0)
	if airborne: share=0.08
	road_contact=lerpf(road_contact,share,minf(1.0,dt*(30.0 if airborne else 9.0)))

func _step_rollover(speed_abs: float, dt: float) -> void:
	# The inner wheels lift past the tipping limit and drop again if the driver
	# straightens in time. Assisted driving keeps the truck upright.
	if steering_assist:
		tip_angle=0.0; _tip_rate=0.0
		return
	var track: float=get_track_width()
	var drive: float=_support_ay if speed_abs>4.0 else 0.0
	var tip: Vector2=Loads.tip_step(Vector2(tip_angle,_tip_rate),drive,track,center_of_gravity.y,dt)
	tip_angle=tip.x; _tip_rate=tip.y
	if absf(tip_angle)>0.02: road_warning="Tipping • steer straight"
	elif speed_abs>4.0 and Loads.inner_fraction(contact_loads)<0.13: road_warning="Leaning hard • ease the steering"
	if absf(tip_angle)>=Loads.tip_point(track,center_of_gravity.y): _overturn(signf(tip_angle))

func _overturn(side: float) -> void:
	if rolled_over: return
	rolled_over=true; _roll_direction=side; speed_mps=0.0; tip_angle=0.0; _tip_rate=0.0
	damage=minf(100.0,damage+14.0); cargo_condition=maxf(0.0,cargo_condition-13.0)
	add_wear("chassis",12.0); add_wear("bodywork",14.0)

func _pose(s: float) -> Dictionary:
	if branch_id > 0:
		return _world.call("pose",s,branch_id)
	return _world.call("pose",s)

func is_on_detour() -> bool:
	if branch_id <= 0 or not is_instance_valid(_world): return false
	var main: Dictionary = _world.call("pose",distance_m)
	return Vector3(_pose(distance_m).position).distance_to(Vector3(main.position))>3.25

func get_gross_mass_kg() -> float:
	return _empty_mass()+cargo_kg

func _pulls() -> bool: return is_instance_valid(trailer) and not trailer.left_behind
func _empty_mass() -> float: return float(_spec["mass"])+(float(trailer.spec.mass) if _pulls() else 0.0)
## Kilograms that rest on the truck's own wheels besides its own weight.
func _on_truck() -> float:
	if not is_instance_valid(trailer): return cargo_kg
	return 0.0 if trailer.left_behind else (float(trailer.spec.mass)+cargo_kg)*float(trailer.spec.on_truck)

## Metres from the truck's middle to the end of everything it is, in a direction of the road (1 = more metres, -1 = less).
func reach(way: float) -> float:
	var half: float=get_vehicle_length()*0.5
	return maxf(half,(float(trailer.route.tail_s)-distance_m)*way) if _pulls() and trailer.route.has("tail_s") else half

## A point behind the back doors, in the world: of the trailer, if there is one.
func behind(out: float, height: float) -> Vector3:
	return trailer.behind(out,height) if _pulls() else to_global(Vector3(0,height,get_vehicle_length()*0.5+out))

## The trailer waits outside a service centre and is there again afterwards.
func leave_trailer(wait: bool) -> void:
	if not is_instance_valid(trailer) or trailer.left_behind==wait: return
	trailer.left_behind=wait; trailer.straighten(); _suspension_key=Vector3(-1,-1,-1); _refresh_suspension(); trailer.follow(self,_pose,0.0)

func get_vehicle_width() -> float: return float(_spec["width"])
func get_vehicle_length() -> float: return float(_spec["length"])

func get_track_width() -> float:
	# Width between wheel centres used by both simulation and original model.
	return get_vehicle_width()-float(_spec.tyre_width)*0.48

func get_mechanical_spec() -> Dictionary:
	# Read-only copy for tests and future inspection UI. Rear group always driven.
	return {"wheelbase":float(_spec.base),"track":get_track_width(),"empty_front":float(_spec.empty_front),"empty_cg_y":float(_spec.empty_cg_y),"cargo_front":float(_spec.cargo_front),"cargo_cg_y":float(_spec.cargo_cg_y),"front_driven":bool(_spec.front_driven),"rear_driven":true}

func route_velocity() -> Vector2:
	var forward := Vector2(cos(heading_error),sin(heading_error))
	var side := Vector2(-forward.y,forward.x)
	return forward*speed_mps+side*lateral_slip_mps

func set_traffic_constraint(limit_mps: float, status: String = "", stop_s: float = -1.0) -> void:
	_traffic_limit_mps = limit_mps
	_traffic_stop_s = stop_s
	traffic_status = status

func can_choose_detour() -> bool:
	if branch_id != 0 or not is_instance_valid(_world) or not _world.has_method("branch_info"):
		return false
	var b: Dictionary = _world.call("branch_info",distance_m)
	if b.is_empty() or int(b.get("branch_id",0)) <= 0: return false
	return distance_m >= float(b.branch_end)-12.0 if travel_direction()<0 else distance_m <= float(b.branch_start)+12.0

func choose_detour() -> bool:
	if not can_choose_detour(): return false
	var b: Dictionary = _world.call("branch_info",distance_m)
	branch_id = int(b.branch_id)
	bridge_status = "Bypass selected • follow the detour"
	return true

func restore_branch(id: int) -> bool:
	branch_id = 0
	if id <= 0:
		_place(_pose(distance_m))
		return true
	if not _world.has_method("branch_info"): return false
	var b: Dictionary = _world.call("branch_info",distance_m)
	if b.is_empty() or int(b.get("branch_id",0)) != id: return false
	branch_id = id
	_place(_pose(distance_m))
	return true

func _stop_speed(target_mps: float, meters: float, decel: float) -> float:
	return sqrt(maxf(0.0,target_mps*target_mps+2.0*maxf(0.45,decel)*maxf(0.0,meters)))

func travel_direction() -> int:
	# Route direction is independent of the gear: after a U-turn, Drive travels backward along the route.
	var longitudinal: float = route_velocity().x
	if absf(longitudinal)>0.15: return -1 if longitudinal<0.0 else 1
	return -1 if cos(heading_error)<0.0 else 1

func _bridge_limits(current: Dictionary, brake_decel: float, steering: float) -> Dictionary:
	var limit: float = get_max_speed()
	var hard_stop: float = -1.0
	bridge_status = ""
	speed_limit_kmh = limit*3.6
	if not _world.has_method("bridge_info"):
		return {"limit":limit,"stop":hard_stop}
	var b: Dictionary = _world.call("bridge_info",distance_m)
	if b.is_empty(): return {"limit":limit,"stop":hard_stop}
	var id: int = int(b.get("branch_id",0))
	var a: float = float(b.get("start",0.0))
	var z: float = float(b.get("end",0.0))
	var branch_a: float = float(b.get("branch_start",a))
	var branch_z: float = float(b.get("branch_end",z))
	var overweight: bool = get_gross_mass_kg() > float(b.get("max_mass_kg",999999.0))+0.1
	if branch_id == id and id > 0:
		var bypass_limit: float = float(b.get("branch_speed_kmh",35.0))/3.6
		speed_limit_kmh = bypass_limit*3.6
		var direction: int = travel_direction()
		var approach: float = maxf(0.0,distance_m-branch_z-3.0) if direction<0 else maxf(0.0,branch_a-distance_m-3.0)
		limit = minf(limit,_stop_speed(bypass_limit,approach,brake_decel*0.72))
		bridge_status = "Bypass • %d km/h" % roundi(speed_limit_kmh)
		if (direction>0 and distance_m >= branch_z) or (direction<0 and distance_m <= branch_a):
			branch_id = 0
		return {"limit":limit,"stop":hard_stop}
	if steering_assist and branch_id == 0 and can_choose_detour() and absf(steering)>0.68 and signf(steering)==signf(float(b.get("detour_side",1.0)))*float(travel_direction()):
		if choose_detour():
			return {"limit":minf(limit,float(b.get("branch_speed_kmh",35.0))/3.6),"stop":hard_stop}
	if travel_direction() < 0:
		if distance_m >= a:
			var posted: float = float(b.get("speed_kmh",30.0))/3.6
			speed_limit_kmh = posted*3.6
			limit = minf(limit,_stop_speed(posted,maxf(0.0,distance_m-z-get_vehicle_length()*0.5-9.0),brake_decel*0.72))
			if overweight and distance_m > z-0.1:
				hard_stop=z+get_vehicle_length()*0.5+2.0
				limit=minf(limit,_stop_speed(0.0,distance_m-hard_stop,brake_decel*0.72))
				bridge_status="Overweight • select bypass" if can_choose_detour() else "Overweight • turn back to bypass junction"
		return {"limit":limit,"stop":hard_stop}
	if distance_m <= z:
		var bridge_limit: float = float(b.get("speed_kmh",30.0))/3.6
		speed_limit_kmh = bridge_limit*3.6
		var meters_to_entry: float = maxf(0.0,a-distance_m-get_vehicle_length()*0.5-9.0)
		limit = minf(limit,_stop_speed(bridge_limit,meters_to_entry,brake_decel*0.72))
		bridge_status = ("%s bridge • %d km/h • %.1f t max" % ["Single-lane" if bool(b.get("single_lane",true)) else "Two-lane",roundi(speed_limit_kmh),float(b.get("max_mass_kg",0.0))/1000.0])
		if overweight and distance_m < a+0.1:
			hard_stop = a-get_vehicle_length()*0.5-2.0
			limit = minf(limit,_stop_speed(0.0,hard_stop-distance_m,brake_decel*0.72))
			bridge_status = ("Overweight • select bypass" if can_choose_detour() else "Overweight • reverse to bypass junction")+" (%.1f t max)" % (float(b.get("max_mass_kg",0.0))/1000.0)
	return {"limit":limit,"stop":hard_stop}

func apply_collision_impulse(delta_v: Vector2, separation: Vector2, closing_speed: float, contact_energy: float) -> void:
	# Impulse is already divided by truck mass by the traffic solver, in m/s.
	# Contact-space separation is physical metres; progress conversion matters on detours.
	var p: Dictionary = _pose(distance_m)
	var scale_value: float = maxf(0.5,float(p.get("progress_scale",1.0)))
	distance_m = clampf(distance_m+separation.x/scale_value,-_end_room(),_route_length()+_end_room())
	lateral_m += separation.y
	var velocity: Vector2 = route_velocity()+delta_v
	var f := Vector2(cos(heading_error),sin(heading_error))
	speed_mps = clampf(velocity.dot(f),-6.0,get_max_speed())
	lateral_slip_mps = clampf(velocity.dot(Vector2(-f.y,f.x)),-5.0,5.0)
	if closing_speed > 0.8:
		# Energy absorbed per kilogram gives an equivalent crash speed; direction in the
		# truck's own axes (x forward, y right) decides which parts suffer.
		var own := Vector2(delta_v.dot(f),delta_v.dot(Vector2(-f.y,f.x)))
		var crash_speed: float = sqrt(2.0*maxf(0.0,contact_energy)/maxf(1.0,get_gross_mass_kg()))+own.length()*0.5
		_take_impact(maxf(0.8,_impact_severity(crash_speed)),own.normalized() if own.length()>0.01 else Vector2(-1,0))
		_impact_cooldown = 0.40; _hit_counted = 0.0
		if absf(own.y)>0.5 and not steering_assist:
			_tip_rate += signf(own.y)*Loads.trip_rate(absf(own.y),get_track_width(),center_of_gravity.y,RAIL_HEIGHT)
	_place(_pose(distance_m))

func _impact_severity(crash_speed: float) -> float:
	# Damage points grow with crash energy (speed squared); walking-pace bumps are light.
	# One crash never takes more than about a third of the truck.
	return clampf(0.35*crash_speed+0.42*crash_speed*crash_speed,0.0,30.0)

func _take_impact(severity: float, push: Vector2) -> void:
	# push = direction the truck is shoved, own axes. A shove backward is a hit in front.
	if severity<=0.0: return
	knock=maxf(knock,severity)
	damage=minf(100.0,damage+severity/(1.0+_level("durability","armor")*Parts.ARMOR)/lerpf(1.0,component_health("chassis"),0.5))
	cargo_condition=maxf(0.0,cargo_condition-severity*0.7/lerpf(1.0,component_health("cargo_platform"),0.5))
	var front: float=maxf(0.0,-push.x)
	var back: float=maxf(0.0,push.x)
	var side: float=absf(push.y)
	add_wear("bodywork",severity); add_wear("chassis",severity*0.62)
	add_wear("steering",severity*(0.35*front+0.42*side)); add_wear("engine",severity*0.30*front)
	add_wear("cargo_platform",severity*(0.55*back+0.30*side)); add_wear("tyres",severity*0.22*side)
	add_wear("fuel_system",severity*0.10*(side+back))

func _roadside() -> Beside:
	return _world.get("roadside")

func _end_room() -> float:
	# How far the truck centre can pass the end of the route before its bumper meets the end wall.
	return maxf(0.0,Beside.END_WALL-get_vehicle_length()*0.5+0.9) if _roadside()!=null else 0.0

func _strip_ground() -> Dictionary:
	# Mean ground of the wheels that are off the paving.
	var out: Dictionary={"grip":0.0,"rolling":0.0,"roughness":0.0,"soft":0.0}
	var n: float=0.0
	var kind: String=""
	for g: Dictionary in _under:
		if str(g.kind)=="": continue
		kind=str(g.kind)
		var values: Array=Beside.GROUND[str(g.kind)]
		out.grip+=float(values[0]); out.rolling+=float(values[1]); out.roughness+=float(values[2]); out.soft+=float(values[3]); n+=1.0
	if n<=0.0: return {}
	for key: String in out: out[key]=float(out[key])/n
	out["kind"]=kind
	return out

func _dig(strip: Dictionary, wanted: float, limit: float, speed_abs: float, dt: float) -> void:
	# Spinning wheels on soft ground dig in; rain makes it worse. Rolling on or easy gas frees them.
	var soft: float=float(strip.get("soft",0.0))*off_road*(1.0+1.2*(1.0-minf(1.0,weather_grip)))
	var spin: float=clampf(wanted/maxf(1.0,limit)-1.0,0.0,1.5)
	var heavy: float=0.7+0.6*cargo_kg/maxf(1.0,_empty_mass())
	if spin>0.0 and speed_abs<2.5: sink=minf(0.85,sink+soft*spin*heavy*0.16*dt)
	else: sink=maxf(0.0,sink-dt*(0.10+speed_abs*0.22))
	if off_road<=0.0: sink=maxf(0.0,sink-dt*0.6)

func _go_on(road: int) -> void:
	road_id=road; _world=_map.call("road",road)
	speed_limit_kmh=0.0; bridge_status=""

## Put the truck on a road of the map without moving it: the caller then sets the metres.
func set_road(road: int) -> void:
	if is_instance_valid(_map) and _map.has_method("road"): _go_on(road)

func road_world() -> Node: return _world

## The same truck in the same spot of a tunnel, on the map of the region at its other end. turned:
## that region counts the metres the other way. Speed, springs and wear go on as they are.
func move_over(map: Node, road: int, s: float, turned: bool) -> void:
	_map=map; branch_id=0; _go_on(road); distance_m=s
	if turned: lateral_m=-lateral_m; heading_error=wrapf(heading_error+PI,-PI,PI)
	_traffic_limit_mps=-1.0; _traffic_stop_s=-1.0
	var p: Dictionary=_pose(distance_m); _previous_forward=Vector3(p.forward).normalized()
	_place(p)
	if is_instance_valid(trailer): trailer.follow(self,_pose,0.0)

func _follow_wheels(p: Dictionary) -> Dictionary:
	# At a fork the truck is on whichever road it is driven onto.
	if not _world.has_method("change_road"): return p
	var change: Dictionary=_world.call("change_road",distance_m,lateral_m,branch_id,0.0)
	if change.is_empty(): return p
	if change.has("road"): _go_on(int(change.road))
	branch_id=int(change.branch_id); distance_m=float(change.s); lateral_m=float(change.lateral)
	heading_error=wrapf(heading_error-float(change.turn),-PI,PI)
	_road_yaw_rate=0.0
	return _pose(distance_m)

const SCRAPE_DAMAGE: float = 0.006 # % per metre along a railing

func _touch_solids(p: Dictionary, dt: float) -> Dictionary:
	# Every solid thing near the truck pushes back along its own surface. The impulse turns,
	# slows and damages the truck by weight, speed and angle; weak things fall instead.
	rubbing=move_toward(rubbing,0.0,dt*30.0)
	var half := Vector2(get_vehicle_length()*0.5,get_vehicle_width()*0.5)
	var mass: float=get_gross_mass_kg()
	var side: Beside=_roadside()
	var lines: Array=[]; var posts: Array=[]
	if side!=null:
		var reach: float=half.length()+0.6
		var junction: bool=_world.has_method("in_junction") and bool(_world.call("in_junction",distance_m))
		if barriers.is_empty() and not junction and absf(lateral_m)+half.length()<float(p.width)*0.5+Beside.EDGE and distance_m>8.0 and distance_m<_route_length()-8.0 and not (branch_id>0 or side._bridge_of.has(int(distance_m/Beside.STEP))): return p
		for i in range(floori((distance_m-reach)/Beside.STEP)-1,floori((distance_m+reach)/Beside.STEP)+2):
			var near: Dictionary=side.solids(i)
			lines.append_array(near.lines); posts.append_array(near.posts)
		if junction: lines.append_array(_world.call("mouth_lines",distance_m))
	else:
		var f: Vector3=p.forward; var r: Vector3=p.right; var c: Vector3=p.position
		for way: float in [-1.0,1.0]:
			var m: Vector3=c+r*way*(float(p.width)*0.5+Beside.EDGE)
			lines.append([Vector2(m.x-f.x*20.0,m.z-f.z*20.0),Vector2(m.x+f.x*20.0,m.z+f.z*20.0),"edge"])
	lines.append_array(barriers)
	var road_f := Vector2(p.forward.x,p.forward.z).normalized(); var road_r := Vector2(-road_f.y,road_f.x)
	var at: Vector2=Vector2(p.position.x,p.position.z)+road_r*lateral_m
	var start: Vector2=at
	var worst: float=0.0; var worst_push := Vector2.ZERO; var kind: String=""; var broke_any: bool=false
	for turn in 4:
		var fwd: Vector2=road_f*cos(heading_error)+road_r*sin(heading_error); var rgt := Vector2(-fwd.y,fwd.x)
		var best: Dictionary={}; var strength: float=-1.0; var name: String=""; var id: int=-1
		for l: Array in lines:
			var a: Vector2=l[0]-at; var b: Vector2=l[1]-at
			if a.length_squared()>625.0 and b.length_squared()>625.0: continue
			var c: Dictionary=Contact.line(Vector2(a.dot(fwd),a.dot(rgt)),Vector2(b.dot(fwd),b.dot(rgt)),half)
			if not c.is_empty() and (best.is_empty() or float(c.depth)>float(best.depth)): best=c; strength=-1.0; name=str(l[2]); id=-1
		for o: Dictionary in posts:
			if int(o.id)>=0 and side!=null and side.broken.has(int(o.id)): continue
			var q: Vector2=Vector2(o.at)-at
			var c: Dictionary=Contact.post(Vector2(q.dot(fwd),q.dot(rgt)),float(o.r),half,Vector2(speed_mps,lateral_slip_mps)*dt)
			if not c.is_empty() and (best.is_empty() or float(c.depth)>float(best.depth)): best=c; strength=float(o.strength); name=str(o.kind); id=int(o.id)
		if best.is_empty() or float(best.depth)<0.0005: break
		rubbing=maxf(rubbing,absf(Vector2(speed_mps,lateral_slip_mps).dot(Vector2(-best.n.y,best.n.x)))) # along the wall
		var hit: Dictionary=Contact.hit(best,Vector2(speed_mps,lateral_slip_mps),_yaw_rate,mass,half,BOUNCE,SCRAPE,strength)
		if not hit.is_empty():
			var before: float=absf(speed_mps)
			speed_mps=clampf(speed_mps+hit.dv.x,-6.0,get_max_speed()*1.2); lateral_slip_mps=clampf(lateral_slip_mps+hit.dv.y,-6.0,6.0)
			if absf(speed_mps)>before: speed_mps=signf(speed_mps)*before
			_yaw_rate=clampf(_yaw_rate+float(hit.spin),-1.6,1.6)
			if float(hit.worth)>0.12:
				# Knocking something over costs what it took to break it.
				var severity: float=(_impact_severity(float(hit.worth))+strength/22000.0 if bool(hit.broke) else _impact_severity(float(hit.worth)))
				if severity>worst: worst=severity; worst_push=hit.dv; kind=name
			if bool(hit.broke):
				broke_any=true
				_world.call("knock_down",id,-(fwd*hit.dv.x+rgt*hit.dv.y))
				continue
		# Move and turn the truck out of the wall; a glancing nose slides along it.
		var inertia: float=(half.x*half.x+half.y*half.y)/3.0
		var lever: float=best.at.x*best.n.y-best.at.y*best.n.x
		var share: float=float(best.depth)/(1.0+lever*lever/inertia)
		at+=(fwd*best.n.x+rgt*best.n.y)*(share+0.0005)
		heading_error=wrapf(heading_error+clampf(share*lever/inertia,-0.12,0.12),-PI,PI)
	# One crash lasts several steps: only what is worse than the part already counted adds to it.
	var counted: float=_hit_counted if _impact_cooldown>0.0 or _rub_left>0.0 else 0.0
	if at!=start:
		if _rub_left>0.0: # scraping costs paint by the metre
			damage=minf(100.0,damage+rubbing*dt*SCRAPE_DAMAGE); add_wear("bodywork",rubbing*dt*SCRAPE_DAMAGE*2.0)
		_rub_left=1.0
	if worst>counted*1.05:
		_impact_cooldown=0.40; _hit_counted=worst
		hits+=1; last_hit={"kind":kind,"severity":worst,"broke":broke_any}
		_take_impact(worst-counted,worst_push.normalized())
		if not steering_assist: _tip_rate+=signf(worst_push.y)*Loads.trip_rate(absf(worst_push.y),get_track_width(),center_of_gravity.y,RAIL_HEIGHT)
	if at!=start:
		var moved: Vector2=at-start
		var scale_value: float=maxf(0.35,float(p.get("progress_scale",1.0))*(1.0-float(p.get("curvature",0.0))*lateral_m))
		var room: float=_end_room()
		distance_m=clampf(distance_m+moved.dot(road_f)/scale_value,-room,_route_length()+room)
		lateral_m+=moved.dot(road_r)
		p=_pose(distance_m)
	if side!=null and branch_id==0:
		# Safety net only: the centre can never pass the drawn limit.
		var free: Vector2=side.limits(distance_m)
		lateral_m=clampf(lateral_m,free.x+half.y-0.3,free.y-half.y+0.3)
	return p

func _ride_ground(p: Dictionary, dt: float) -> void:
	# The four wheels stand on the drawn ground. Off an edge taken too fast the truck
	# leaves the ground, falls with gravity and lands on its springs.
	var side: Beside=_roadside()
	var c: float=cos(heading_error); var s: float=sin(heading_error)
	var bx: float=float(_spec.base)*0.5; var by: float=get_track_width()*0.5
	_under=[]
	var h: Array[float]=[]; var off: float=0.0; var deep: float=0.0
	for w: Vector2 in [Vector2(bx,-by),Vector2(bx,by),Vector2(-bx,-by),Vector2(-bx,by)]:
		var g: Dictionary=Beside.NOTHING if branch_id>0 else side.ground(distance_m+w.x*c-w.y*s,lateral_m+w.x*s+w.y*c)
		_under.append(g); h.append(float(g.h)); deep+=float(g.depth)*0.25
		if str(g.kind)!="": off+=0.25
	off_road=off
	water_depth=deep
	wet_brakes=1.0 if deep>0.15 else maxf(0.0,wet_brakes-dt/12.0)
	if off==0.0 and lift==0.0 and ground_pitch==0.0 and ground_roll==0.0 and _lift_v==0.0: return
	var target: float=(h[0]+h[1]+h[2]+h[3])*0.25
	var free_v: float=_lift_v-9.81*dt
	var want_v: float=(target-lift)/dt
	if want_v>=free_v-0.02:
		# Speed between the falling truck and the ground, or the kick of a sudden rise.
		var slam: float=((target-_ground_was)/dt if airborne else want_v)-(free_v if airborne else _lift_v)
		if slam>1.3 and _slam_wait<=0.0: _slam(slam)
		airborne=false; lift=target; _lift_v=clampf(want_v,-5.0,5.0)
		var blend: float=minf(1.0,dt*12.0)
		ground_pitch=lerpf(ground_pitch,atan((h[0]+h[1]-h[2]-h[3])*0.5/float(_spec.base)),blend)
		ground_roll=lerpf(ground_roll,atan((h[1]+h[3]-h[0]-h[2])*0.5/get_track_width()),blend)
		if off==0.0 and absf(ground_pitch)<0.0015 and absf(ground_roll)<0.0015: ground_pitch=0.0; ground_roll=0.0; lift=0.0; _lift_v=0.0
	else:
		airborne=true; _lift_v=free_v; lift+=free_v*dt
	_ground_was=target
	_place(p)

func settle(p: Dictionary) -> void:
	# Stand still on the ground at the present place (after a saved trip is opened).
	if _roadside()!=null:
		lift=-0.001
		_ride_ground(p,1.0)
		ground_pitch=atan((float(_under[0].h)+float(_under[1].h)-float(_under[2].h)-float(_under[3].h))*0.5/float(_spec.base))
		ground_roll=atan((float(_under[1].h)+float(_under[3].h)-float(_under[0].h)-float(_under[2].h))*0.5/get_track_width())
		_lift_v=0.0; bump_g=0.0; airborne=false
	_place(p)
	if is_instance_valid(trailer): trailer.straighten(); trailer.follow(self,_pose,0.0)

func _slam(speed_down: float) -> void:
	# Landing or hitting a bank with the wheels: springs, tyres and cargo take it.
	_slam_wait=0.25
	bump_g=maxf(bump_g,minf(10.0,speed_down*speed_down/(2.0*0.16*9.81)))
	var hard: float=maxf(0.0,speed_down-2.0)
	var amount: float=hard*hard*0.9/(1.0+Parts.SUSPENSION_SOFT*_level("suspension"))/component_health("suspension")
	if amount<=0.0: return
	damage=minf(100.0,damage+amount*0.5); cargo_condition=maxf(0.0,cargo_condition-amount*1.3)
	add_wear("suspension",amount*1.4); add_wear("tyres",amount*0.5); add_wear("chassis",amount*0.3)

func step(delta: float, throttle: float, brake: float, steering: float, handbrake: bool) -> void:
	if not is_instance_valid(_world): return
	var dt: float = clampf(delta,0.0,0.075)
	if dt <= 0.0: return
	_runtime += dt
	_impact_cooldown = maxf(0.0,_impact_cooldown-dt)
	_slam_wait = maxf(0.0,_slam_wait-dt)
	_step_signals(dt)
	_rub_left=maxf(0.0,_rub_left-dt)
	if _impact_cooldown<=0.0 and _rub_left<=0.0: _hit_counted=0.0
	var current: Dictionary = _pose(distance_m)
	if rolled_over:
		speed_mps = move_toward(speed_mps,0.0,8.0*dt)
		lateral_slip_mps=0.0
		if is_instance_valid(_visual):
			_visual.rotation.z = lerpf(_visual.rotation.z,_roll_direction*PI*0.5,minf(dt*3.8,1.0))
			_visual.position.y = lerpf(_visual.position.y,0.70,minf(dt*3.5,1.0))
		_gear_update(0.0,dt)
		if is_instance_valid(trailer): trailer.follow(self,_pose,dt)
		return

	throttle=clampf(throttle,0.0,1.0)
	brake=clampf(brake,0.0,1.0)
	if fuel <= 0.0 or damage>=100.0: throttle=0.0
	_steer=move_toward(_steer,clampf(steering,-1.0,1.0),dt*3.1)
	var old_speed: float = speed_mps
	var speed_abs: float=absf(speed_mps)
	if easy:
		var lock: float=Style.easy_steer(speed_mps,float(_spec.base),get_track_width(),center_of_gravity.y,_last_grip)
		_steer=clampf(_steer,-lock,lock)
	var mass_empty: float=_empty_mass()
	var carried: float=float(_spec["mass"])+_on_truck()
	var mass: float=get_gross_mass_kg()
	var load_ratio: float=cargo_kg/mass_empty
	var engine_level: float=_level("engine","engine_power")
	var brake_level: float=_level("brakes","brake")
	var tyre_level: float=_level("tyres","tires")
	var top_speed: float=get_max_speed()
	var grade: float=clampf(float(current.get("slope",0.0)),-0.35,0.35)
	var road_half: float=float(current.get("width",7.0))*0.5
	var safe_half: float=maxf(0.30,road_half-get_vehicle_width()*0.5)
	var real_ground: bool=_roadside()!=null
	var shoulder: bool=off_road>0.0 if real_ground else absf(lateral_m)>safe_half+0.22
	var region: int=_region()
	road_profile=Surface.sample(current,distance_m,region,branch_id)
	if road_id>0:
		var bump: Dictionary=_world.call("hazard_at",distance_m)
		road_profile.hazard=bump if not bump.is_empty() and absf(float(bump.center)-distance_m)<=42.0 else {}
	var free_steer: bool=real_ground and absf(_steer)>0.12 and bool(_world.call("in_junction",distance_m))
	var surface_grip: float=clampf((float(road_profile.grip) if road_sim_enabled else float(current.get("friction",1.0)))*weather_grip,0.12,1.15)
	# Each wheel has its own ground: grip, drag and bumps are the mean of the four.
	var strip: Dictionary=_strip_ground() if real_ground and off_road>0.0 else {}
	if not strip.is_empty():
		surface_grip=clampf(lerpf(surface_grip,float(strip.grip)*weather_grip,off_road),0.12,1.15)
		road_profile.rolling=lerpf(float(road_profile.rolling),float(strip.rolling)*(1.0+sink*5.0),off_road)
		road_profile.roughness=lerpf(float(road_profile.roughness),float(strip.roughness),off_road)
		if off_road>0.99: road_profile.hazard={}
		# Rain, dust and tyre wear follow the ground that carries most wheels.
		if off_road>0.5: road_profile.merge(Surface.beside(str(strip.kind)),true)
	if easy: surface_grip=Style.easy_grip(surface_grip)
	_last_grip=surface_grip
	var mu: float=surface_grip*(0.58 if shoulder and not real_ground else 0.90)*(1.0+tyre_level*Parts.TYRE_GRIP)*Parts.worn_grip(component_health("tyres"),(0.95-surface_grip)/0.25)*road_contact
	_update_contact_loads(current)
	var wb: float=float(_spec["base"])
	road_warning=""; bump_g=move_toward(bump_g,0.0,dt*14.0)
	# Until it breaks down for good and help can be called, a truck still pulls its load uphill.
	var condition: float=maxf(0.5,1.0-damage*0.0065)
	# Longitudinal forces are in N: powertrain rated traction, tire-limited brakes,
	# grade, rolling resistance and quadratic air resistance / gross vehicle mass.
	# Engine torque goes through the selected gear and final drive to the tyres.
	var wheel_radius: float=float(_spec["wheel"])
	var engine_scale: float=float(_spec.get("power",1.0))*(1.0+engine_level*Parts.ENGINE_POWER)*condition*component_health("engine")*component_health("transmission")*(Heat.engine_power(heat.engine) if wear_enabled else 1.0)*(Style.EASY_ENGINE if easy else 1.0)
	var pedal: float=throttle if speed_mps>=-0.12 else brake
	_torque_build=move_toward(_torque_build,1.0 if pedal>0.025 else 0.35,dt*(3.2 if pedal>0.025 else 2.0))
	var drive_gear: int=_gear_index
	if drive_gear==0: drive_gear=-1 if brake>0.055 and speed_mps<=0.12 else 1
	var engine_force: float=Powertrain.drive_force(frame,drive_gear,speed_abs,wheel_radius,pedal)*engine_scale*_torque_build
	# Driveline limiter: a launch in low gear stays as smooth as the rated pull.
	engine_force=minf(engine_force,mass_empty*float(_spec["engine"])*1.12*engine_scale)
	if _shift_left>0.0: engine_force*=0.18 # drive drops out while the gear changes
	# Rear-driven 4×2 uses only rear group support; AWD uses both groups.
	# Existing rated demand remains the engine limit on high-grip surfaces.
	var driven_normal: float=rear_axle_load+(front_axle_load if bool(_spec.front_driven) else 0.0)
	tractive_force_limit=maxf(0.0,mu*driven_normal)
	if off_road>0.0 or sink>0.0: _dig(strip,engine_force*maxf(throttle,brake*0.8 if speed_mps<=0.12 else 0.0),tractive_force_limit,speed_abs,dt)
	engine_force=minf(maxf(0.0,engine_force),tractive_force_limit)
	engine_tractive_force=engine_force
	var rated_brake: float=mass_empty*float(_spec["brake"])*(1.0+brake_level*Parts.BRAKE_FORCE)*component_health("brakes")*(1.0-0.35*wet_brakes)*(Heat.brake_fade(heat.brakes) if wear_enabled else 1.0)*(Style.EASY_BRAKES if easy else 1.0)
	var max_brake_split: Vector2=_brake_split(rated_brake,mu)
	var brake_force: float=max_brake_split.x+max_brake_split.y
	var longitudinal_capacity: float=mu*(Loads.total(contact_loads)+trailer_load)
	service_brake_forces=Vector2.ZERO; brake_grip_limited=false
	var brake_decel: float=brake_force/maxf(1.0,mass)
	var gravity_force: float=-mass*9.81*grade*cos(heading_error)/sqrt(1.0+grade*grade)
	if off_road>0.0: gravity_force-=mass*9.81*sin(ground_pitch)
	var rolling_force: float=mass*9.81*((float(road_profile.rolling) if road_sim_enabled or not strip.is_empty() else 0.012)+(0.042 if shoulder and not real_ground else 0.0)+weather_drag)
	# Air drag by speed through the air: wind against the nose adds, from behind it helps.
	var air_speed: float=speed_mps+weather_headwind*WIND_SPEED
	var drag_force: float=(1.65+float(frame)*0.9)*air_speed*absf(air_speed)*lerpf(1.2,1.0,component_health("bodywork"))*signf(speed_mps)
	if water_depth>0.0: drag_force+=500.0*get_vehicle_width()*water_depth*speed_abs*speed_abs
	var force: float=gravity_force
	if speed_abs>0.075: force-=signf(speed_mps)*(rolling_force+drag_force)
	var external_force: float=force # grade, rolling resistance and aerodynamic drag are not tyre demand
	# Gearbox: choose from wheel speed, pedal, load and what is resisting the truck.
	var chosen: int=Powertrain.choose_gear(frame,_gear_index,speed_mps,wheel_radius,throttle,cargo_kg/maxf(1.0,get_capacity()),_since_shift,-external_force,engine_scale)
	_set_gear(chosen,dt)
	engine_brake_force=minf(tractive_force_limit,Powertrain.engine_brake_force(frame,_gear_index,speed_abs,wheel_radius))
	var service_braking: bool=false
	var bridge: Dictionary=_bridge_limits(current,brake_decel,steering)
	# Choosing a bypass may change the sampler.
	current=_pose(distance_m)
	var cap: float=minf(top_speed,float(bridge.limit))
	var gate: float=float(bridge.stop)
	var gate_direction: int = travel_direction()
	if _traffic_limit_mps>=0.0 and not is_on_detour():
		cap=minf(cap,_traffic_limit_mps)
		if _traffic_stop_s>=0.0: gate=_traffic_stop_s if gate<0.0 else (minf(gate,_traffic_stop_s) if gate_direction>0 else maxf(gate,_traffic_stop_s))
	# Assisted mode previews upcoming curvature and brakes to a sustainable
	# lateral-acceleration target. Unassisted driving leaves braking to the player.
	_curve_timer-=dt
	if steering_assist and speed_mps>=0.0:
		if _curve_timer<=0.0:
			_curve_timer=0.14
			_curve_speed_cap=top_speed
			var previous_pose: Dictionary=current
			var previous_s: float=distance_m
			for ahead: float in [12.0,28.0,48.0,72.0]:
				var sample_s: float=minf(_route_length(),distance_m+ahead)
				if sample_s-previous_s<1.0: break
				var sample: Dictionary=_pose(sample_s)
				var f0: Vector3=previous_pose.forward
				var f1: Vector3=sample.forward
				var t0:=Vector3(f0.x,0,f0.z).normalized()
				var t1:=Vector3(f1.x,0,f1.z).normalized()
				var segment: float=maxf(1.0,Vector3(previous_pose.position).distance_to(Vector3(sample.position)))
				var curvature: float=absf(t0.signed_angle_to(t1,Vector3.UP))/segment
				if curvature>0.0002:
					var safe_turn: float=sqrt(mu*9.81*0.49/curvature)
					var approach: float=maxf(0.0,previous_s-distance_m-4.0)
					_curve_speed_cap=minf(_curve_speed_cap,_stop_speed(safe_turn,approach,brake_decel*0.72))
				previous_s=sample_s
				previous_pose=sample
		cap=minf(cap,_curve_speed_cap)
	if handbrake:
		speed_mps=move_toward(speed_mps,0.0,maxf(2.0,brake_decel*1.3)*dt)
		force=0.0
		service_braking=true
	elif brake>0.055:
		service_braking=true
		if speed_mps>0.12:
			force-=brake_force*brake
		elif fuel>0.0 and damage<100.0:
			force-=engine_force*0.80*brake
		else:
			force=0.0
			speed_mps=0.0
	elif throttle>0.025:
		if speed_mps<-0.12:
			force+=brake_force*throttle
			service_braking=true
		elif speed_mps<cap:
			force+=engine_force*throttle*clampf((cap-speed_mps)*0.8+0.20,0.0,1.0)
	else:
		if speed_abs>0.075:
			# Closed throttle: engine drag through the gear, plus a small driveline drag.
			force-=signf(speed_mps)*(engine_brake_force+mass*0.10)
		elif absf(grade)<0.20 and absf(ground_pitch)<maxf(0.05,float(road_profile.rolling)*1.6):
			speed_mps=0.0
			force=0.0
	# Limiter acts as a controlled brake governor; never instantly snaps speed.
	if speed_mps>cap+0.025 and not handbrake:
		force=maxf(external_force-brake_force,minf(force,-mass*minf(brake_decel,maxf(0.55,(speed_mps-cap)*4.2))))
		service_braking=true
	# The idealized proportioner is telemetry and an actual service brake force cap.
	applied_tyre_force=clampf(force-external_force,-longitudinal_capacity,longitudinal_capacity)
	if handbrake: applied_tyre_force=0.0 # existing distinct parking-brake model
	elif service_braking and absf(old_speed)>0.12 and applied_tyre_force*old_speed<0.0:
		service_brake_forces=_brake_split(absf(applied_tyre_force),mu)
		applied_tyre_force=-signf(old_speed)*(service_brake_forces.x+service_brake_forces.y)
		brake_grip_limited=(brake>0.055 and rated_brake*brake>=longitudinal_capacity-1.0) or absf(applied_tyre_force)>=longitudinal_capacity-1.0
		force=external_force+applied_tyre_force
	speed_mps=clampf(speed_mps+force/mass*dt,-6.0,top_speed)
	if _pulls() and speed_mps<0.0:
		speed_mps=maxf(speed_mps,-2.6) # nobody backs a trailer faster
		if trailer.folded(true) or trailer.blocked: speed_mps=0.0
	if service_braking and old_speed>0.12 and speed_mps<0.0: speed_mps=0.0
	if service_braking and throttle>0.025 and old_speed<-0.12 and speed_mps>0.0: speed_mps=0.0
	if handbrake and absf(speed_mps)<0.06: speed_mps=0.0
	longitudinal_acceleration=(speed_mps-old_speed)/dt

	# Single-track (bicycle) steering and lateral slip; automatic route-heading
	# assist is optional. A tire grip limit shrinks steering at speed.
	speed_abs=absf(speed_mps)
	lateral_force_capacity=Loads.lateral_capacity(contact_loads,mu)
	var max_lateral_ax: float=lateral_force_capacity/maxf(1.0,carried)
	var max_angle: float=minf(0.52,atan(max_lateral_ax*wb*0.74/maxf(3.0,speed_abs*speed_abs)))
	var command_angle: float=_steer*max_angle
	var direction: float=-1.0 if speed_mps<-0.12 else 1.0
	var slip_damping: float=clampf(mu*4.5,0.8,5.0)
	# On a strip beside the road the driver steers freely, assisted or not.
	# At a junction the assist only holds the road while the wheel is left alone.
	var guided: bool=steering_assist and not (real_ground and absf(lateral_m)>road_half+0.2) and not free_steer
	if guided and speed_abs>0.24:
		# Light lane bias; narrow bridges and bypasses use the centerline.
		var lane_target: float=-minf(0.72,maxf(0.0,safe_half-0.60)*0.42) if road_half>2.6 and branch_id==0 else 0.0
		var target_angle: float=_steer*(0.38/(1.0+speed_abs/7.5))
		# The assist follows the road the way the truck faces, also on the way back.
		var way: float=-1.0 if cos(heading_error)<0.0 else 1.0
		if absf(_steer)<0.08:
			target_angle+=clampf((lane_target*way-lateral_m)*way*0.10-lateral_slip_mps*0.03,-0.22,0.22)
		target_angle*=direction
		var target_yaw: float=angle_difference(heading_error,target_angle+(PI if way<0.0 else 0.0))*2.5+_road_yaw_rate
		command_angle=clampf(atan(target_yaw*wb/maxf(0.45,speed_abs))*direction,-max_angle,max_angle)
	var wanted_yaw: float=speed_mps*tan(command_angle)/wb
	# Friction ellipse: braking and steering share tyre traction.
	combined_lateral_budget=Loads.combined_lateral_limit(lateral_force_capacity,longitudinal_capacity,applied_tyre_force)
	var lateral_budget: float=combined_lateral_budget/maxf(1.0,carried)
	var yaw_bound: float=lateral_budget/maxf(0.7,speed_abs)*component_health("steering")
	_yaw_rate=lerpf(_yaw_rate,clampf(wanted_yaw,-yaw_bound,yaw_bound),minf(1.0,dt*(3.5+mu*4.0)/(1.0+0.20*load_ratio)))
	heading_error=wrapf(heading_error+_yaw_rate*dt,-PI,PI)
	var wind_ax: float=weather_wind*(1.0+float(frame)*0.28)/(1.0+load_ratio)
	lateral_acceleration=speed_mps*_yaw_rate+wind_ax
	# At parking speed use the geometry directly; no invented low-speed skid.
	# Above jogging speed a manual driver may demand more turning than available
	# grip. Estimate outward slip from additional unsatisfied lateral demand.
	var requested_ax: float=speed_mps*wanted_yaw
	if not steering_assist and speed_abs>2.0:
		var nominal_angle: float=minf(0.52,atan(Loads.G*wb*0.74/maxf(3.0,speed_abs*speed_abs)))
		requested_ax=speed_mps*speed_mps*tan(_steer*nominal_angle)/wb
	var overload: float=maxf(0.0,absf(requested_ax)-lateral_budget)
	var slip_target: float=-signf(requested_ax)*minf(1.5,overload*0.18)*smoothstep(2.0,6.0,speed_abs)
	lateral_slip_mps=lerpf(lateral_slip_mps,slip_target,minf(1.0,dt*slip_damping))+wind_ax*dt
	if ground_roll!=0.0:
		# A side slope pulls the truck down once it asks for more than the tyres can hold.
		var pull: float=-9.81*sin(ground_roll)
		lateral_slip_mps+=signf(pull)*maxf(0.0,absf(pull)-maxf(0.0,lateral_budget-absf(speed_mps*_yaw_rate)))*dt
	_front_steer_angle=command_angle
	var velocity: Vector2=route_velocity()
	# Metres along the route per metre driven: a bend is shorter on its inside.
	var progress_scale: float=maxf(0.35 if real_ground else 0.65,float(current.get("progress_scale",1.0))*(1.0-float(current.get("curvature",0.0))*lateral_m))
	var prior: float=distance_m
	var room: float=_end_room()
	distance_m=clampf(distance_m+velocity.x*dt/progress_scale,-room,_route_length()+room)
	lateral_m+=velocity.y*dt
	if gate>=0.0 and ((gate_direction>0 and prior<=gate+0.02 and distance_m>gate and velocity.x>0.0) or (gate_direction<0 and prior>=gate-0.02 and distance_m<gate and velocity.x<0.0)):
		distance_m=maxf(-room,gate)
		speed_mps=0.0
		lateral_slip_mps=0.0
	if (distance_m<=0.001-room and velocity.x<0.0) or (distance_m>=_route_length()+room-0.001 and velocity.x>0.0): speed_mps=0.0
	var hazard: Dictionary=road_profile.hazard
	if not hazard.is_empty() and road_sim_enabled:
		var center: float=float(hazard.center)
		if absf(distance_m-center)<36.0 and speed_abs*3.6>float(hazard.speed):
			var where: String="Speed Breaker ahead"
			if str(hazard.kind)!="speed breaker":
				where="Pothole on the right" if Suspension.pothole_lateral(hazard)*cos(heading_error)>0.0 else "Pothole on the left"
			road_warning="%s • slow to %d km/h"%[where,int(hazard.speed)]
		# Each wheel meets the hazard by itself: front axle first, only the wheels that touch it.
		var impact: float=0.0
		var softer: float=1.0/(1.0+Parts.SUSPENSION_SOFT*_level("suspension"))
		for hit: Dictionary in Surface.wheel_hits(prior,distance_m,lateral_m,get_track_width(),float(_spec.base),cos(heading_error),hazard):
			var cover: float=float(hit.cover)*softer
			var pressed: float=contact_loads[int(hit.wheel)]*4.0/maxf(1.0,Loads.total(contact_loads))
			bump_g=maxf(bump_g,Surface.impact_g(speed_abs,float(hazard.height),float(hazard.width))*cover)
			impact+=Surface.wheel_impact(speed_abs,hazard,cover,pressed)
		impact*=(0.8+load_ratio*0.45)/component_health("suspension")
		if impact>0.0:
			damage=minf(100.0,damage+impact*0.52)
			cargo_condition=maxf(0.0,cargo_condition-impact*1.65)
			add_wear("suspension",impact*1.6);add_wear("tyres",impact*0.60);add_wear("cargo_platform",impact*0.25)
			road_warning="Harsh road impact • suspension + cargo"
	_step_suspension(prior,dt)
	var next: Dictionary=_pose(distance_m)
	var f0: Vector3=Vector3(current["forward"])
	var f1: Vector3=Vector3(next["forward"])
	var r0: Vector3=Vector3(current["right"])
	var flat0 := Vector3(f0.x,0,f0.z).normalized()
	var flat1 := Vector3(f1.x,0,f1.z).normalized()
	var turn: float=atan2(flat1.dot(r0),flat1.dot(flat0))
	heading_error=wrapf(heading_error-turn,-PI,PI)
	_road_yaw_rate=lerpf(_road_yaw_rate,turn/dt,minf(dt*16.0,1.0))
	_previous_forward=f1
	if branch_id>0 and _world.has_method("branch_info"):
		var b: Dictionary=_world.call("branch_info",distance_m)
		if b.is_empty() or (travel_direction()>0 and distance_m>=float(b.get("branch_end",_route_length()))) or (travel_direction()<0 and distance_m<=float(b.get("branch_start",0.0))):
			branch_id=0
			next=_pose(distance_m)
	if real_ground: next=_follow_wheels(next)
	next=_touch_solids(next,dt)
	if real_ground: _ride_ground(next,dt)
	var load: float=maxf(throttle,brake*0.7 if speed_mps<-0.05 else 0.0)
	engine_stress=clampf(load*(0.58+maxf(0.0,grade)*2.2+load_ratio*0.27),0.0,1.0)
	add_wear("engine",maxf(0.0,engine_stress-0.9)*dt*0.08)
	add_wear("transmission",maxf(0.0,engine_stress-0.9)*dt*0.04)
	_get_dirty(absf(distance_m-prior)*progress_scale)
	_wear_from_use(absf(distance_m-prior)*progress_scale,load,load_ratio,grade,dt)
	_step_heat(old_speed,load,handbrake,region,dt)
	_step_rollover(speed_abs,dt)
	if sink>0.6: road_warning="Stuck in soft ground • go back or press Recover"
	elif road_warning.is_empty() and sink>0.2: road_warning="Wheels digging in • easy on the gas"
	elif road_warning.is_empty() and water_depth>0.12: road_warning="Water • go slowly"
	if road_warning.is_empty() and wear_enabled: road_warning=Heat.warning(heat)
	if road_warning.is_empty() and surface_grip<0.50:road_warning="Low grip • reduce speed"
	if fuel>0.0:
		fuel=maxf(0.0,fuel-dt*float(_spec["fuel_rate"])*(0.065+load*(0.85+load_ratio*0.24+maxf(grade,0.0)))/(1.0+Parts.FUEL_RANGE*_level("fuel_capacity","fuel"))/lerpf(1.0,component_health("fuel_system"),0.6))
	_gear_update(load,dt)
	_update_contact_loads(next)
	_place(next)
	_update_visual(dt,service_braking,shoulder)
	if is_instance_valid(trailer): _step_trailer(next,dt)

## Brake force of the front wheels and of all wheels behind them. The trailer's wheels take their share by weight.
func _brake_split(demand: float, mu: float) -> Vector2:
	if trailer_load<=0.0: return Loads.brake_split(demand,contact_loads,mu)
	var back: float=minf(mu*trailer_load,demand*trailer_load/maxf(1.0,trailer_load+Loads.total(contact_loads)))
	return Loads.brake_split(demand-back,contact_loads,mu)+Vector2(0.0,back)

func _step_trailer(p: Dictionary, dt: float) -> void:
	trailer.follow(self,_pose,dt)
	if trailer.left_behind: return
	trailer.blocked=false
	if trailer.folded(speed_mps<=0.0 or _gear_index<0) and road_warning.is_empty(): road_warning="The trailer is folded • drive forward"
	var side: Beside=_roadside()
	if side==null or trailer.route.is_empty() or branch_id>0: return
	var at: float=float(trailer.route.s); var room: float=float(trailer.spec.length)*0.5+2.0
	if absf(float(trailer.route.lat))+absf(sin(float(trailer.route.heading)))*room+float(trailer.spec.width)*0.5<float(_pose(at).width)*0.5+Beside.EDGE and barriers.is_empty(): return
	if _world.has_method("in_junction") and (bool(_world.call("in_junction",at)) or bool(_world.call("in_junction",distance_m))): return
	var lines: Array=barriers.duplicate(); var posts: Array=[]
	for i in range(floori((at-room)/Beside.STEP)-1,floori((at+room)/Beside.STEP)+2):
		var near: Dictionary=side.solids(i); lines.append_array(near.lines); posts.append_array(near.posts)
	var felt: Dictionary=trailer.touch(lines,posts,side.broken,speed_mps)
	for id: int in felt.broke: _world.call("knock_down",id,Vector2(trailer._dir.x,trailer._dir.z)*speed_mps)
	if bool(felt.stop): trailer.blocked=true; if speed_mps<0.0: speed_mps=0.0
	if float(felt.rub)>0.0 and absf(speed_mps)>0.2:
		rubbing=maxf(rubbing,absf(speed_mps)); speed_mps=move_toward(speed_mps,0.0,0.9*dt)
		add_wear("bodywork",absf(speed_mps)*dt*0.05)
		if road_warning.is_empty(): road_warning="The trailer scrapes • swing out wider"

func _step_heat(old_speed: float, load: float, handbrake: bool, region: int, dt: float) -> void:
	# Brakes turn the truck's motion into heat; the engine warms with the power it gives.
	if not wear_enabled: return
	var into_brakes: float=(service_brake_forces.x+service_brake_forces.y)*absf(old_speed)
	if handbrake: into_brakes=maxf(0.0,old_speed*old_speed-speed_mps*speed_mps)*0.5*get_gross_mass_kg()/dt
	heat.brakes=Heat.brake_step(heat.brakes,(Style.EASY_USE if easy else 1.0)*into_brakes/_empty_mass(),speed_mps,Heat.air(region),dt)
	heat.engine=Heat.engine_step(heat.engine,Powertrain.power_share(frame,rpm,load),speed_mps,Heat.air(region),component_health("engine"),dt)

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

## way: -1 left, 1 right. A second press on the same side turns it off.
func set_signal(way: int) -> void:
	signal_way=0 if way==signal_way else clampi(way,-1,1); _signal_turned=false; _blink=0.0; _show_signals()

func set_hazard(on: bool) -> void: hazard=on; _blink=0.0; _show_signals()

func signals(side: int) -> bool: return hazard or signal_way==side

func _step_signals(dt: float) -> void:
	if signal_way==0 and not hazard:
		if signal_lit: _show_signals()
		return
	_blink=fposmod(_blink+dt,BLINK*2.0)
	if signal_way!=0:
		# Like the lever beside a real wheel: once the wheel has been turned that way and comes back, it goes off.
		if _steer*float(signal_way)>0.32: _signal_turned=true
		elif _signal_turned and _steer*float(signal_way)<0.06: signal_way=0; _signal_turned=false
	_show_signals()

func _show_signals() -> void:
	signal_lit=(signal_way!=0 or hazard) and _blink<BLINK
	for i in _signal_materials.size(): _signal_materials[i].emission_enabled=signal_lit and signals(-1 if i==0 else 1)

func _build_signals(width: float, length: float, height: float) -> void:
	_signal_materials.clear()
	for side: float in [-1.0,1.0]:
		var amber: StandardMaterial3D=_material(Color("#c4701a"),0.35); amber.emission=Color("#ff7a08"); amber.emission_energy_multiplier=1.1; _signal_materials.append(amber)
		for end: float in [-1.0,1.0]: _box(_visual,"Indicator",Vector3(side*(width*0.5-0.045),height,end*(length*0.5+0.01)),Vector3(0.10,0.13,0.10),amber)
	_show_signals()

func _route_length() -> float:
	return float(_world.get("total_length"))

func _level(key: String, alternate: String = "") -> float:
	if upgrades.has(key):
		return clampf(float(upgrades[key]), 0.0, 10.0)
	if not alternate.is_empty() and upgrades.has(alternate):
		return clampf(float(upgrades[alternate]), 0.0, 10.0)
	return 0.0

func get_redline_rpm() -> float:
	return float(Powertrain.profile(frame).redline)

func _idle_rpm() -> float:
	return float(Powertrain.profile(frame).idle)

func _set_gear(value: int, dt: float) -> void:
	_since_shift+=dt
	_shift_left=maxf(0.0,_shift_left-dt)
	if value==_gear_index: return
	# Only a change between two forward gears interrupts drive.
	if _gear_index>0 and value>0: add_wear("transmission",Parts.SHIFT_WEAR*_care("transmission"))
	if _gear_index>0 and value>0: _shift_left=float(Powertrain.profile(frame).shift)
	_gear_index=value
	_since_shift=0.0

func _gear_update(load: float, dt: float = 0.0) -> void:
	# Gear label and tachometer read the same gearbox state that makes the force.
	if absf(speed_mps)<=0.12: _gear_index=0
	elif speed_mps<0.0: _gear_index=-1
	elif _gear_index<1: _gear_index=1
	gear="R" if _gear_index<0 else ("N" if _gear_index==0 else str(_gear_index))
	var target: float=_idle_rpm()+load*(get_redline_rpm()-_idle_rpm())*0.30
	if _gear_index!=0: target=Powertrain.running_rpm(frame,_gear_index,absf(speed_mps),float(_spec["wheel"]),load)
	rpm=target if dt<=0.0 else lerpf(rpm,target,minf(1.0,dt*11.0))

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
	if ground_pitch!=0.0 or ground_roll!=0.0:
		truck_forward = (truck_forward*cos(ground_pitch)+up*sin(ground_pitch)).normalized()
		truck_right = (truck_right*cos(ground_roll)+up*sin(ground_roll)).normalized()
		up = truck_right.cross(truck_forward).normalized()
	global_transform = Transform3D(Basis(truck_right, up, -truck_forward).orthonormalized(), Vector3(p["position"]) + road_right * lateral_m + Vector3.UP*lift)

func _update_visual(dt: float, braking: bool, shoulder: bool) -> void:
	if not is_instance_valid(_visual): return
	var radius: float = float(_spec["wheel"])
	_spin = fposmod(_spin - speed_mps / radius * dt, TAU)
	for pivot: Node3D in _wheel_pivots:
		if is_instance_valid(pivot): pivot.rotation.x = _spin
	for pivot: Node3D in _front_axle_pivots:
		if is_instance_valid(pivot): pivot.rotation.y = -_front_steer_angle
	if rolled_over: return
	# The body and every wheel show the simulated springs; nothing here feeds back.
	var side: float=signf(tip_angle)
	_visual.rotation=Vector3(suspension.pitch+float(suspension_params.ride_pitch),0.0,suspension.roll+tip_angle)
	_visual.position=Vector3(0.0,suspension.heave-float(suspension_params.ride_drop)+absf(sin(tip_angle))*get_track_width()*0.5,0.0)
	var sag: Vector4=suspension_params.sag
	for i: int in _wheel_pivots.size():
		var corner: int=mini(i,2+(i&1))
		var node: Node3D=_front_axle_pivots[i] if i<_front_axle_pivots.size() else _wheel_pivots[i]
		if not is_instance_valid(node): continue
		# On the lifted side the spring pushes its wheel to full droop.
		var lifted: bool=absf(tip_angle)>0.01 and (corner&1)==(1 if side>0.0 else 0)
		node.position.y=radius+sag[corner]+(-float(suspension_params.droop[corner]) if lifted else suspension.travel[corner])
	if is_instance_valid(_rear_brake_material): _rear_brake_material.emission_enabled=braking

func set_lamp_share(share: float) -> void:
	if is_equal_approx(share,_lamp_share): return
	for lamp: SpotLight3D in _head_lights: lamp.light_energy *= share/_lamp_share
	_lamp_share = share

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
	_front_axle_pivots.clear()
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
	var wheel_width: float = float(_spec.tyre_width)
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
	var file: String = Models.model(model_id,body)
	if file!="": _build_from_model(file,source_color,width,length,radius); _add_extras(width,length,radius); TruckParts.fit(self,_visual,_wheel_pivots); return
	var base_y: float = radius * 1.45
	var body_height: float = 0.54 if frame == 0 else 0.47
	var cab_z: float = -length * 0.5 + (0.91 if frame == 0 else 0.97)
	var cab_len: float = 1.65 if frame == 0 else 1.7
	var cabin_h: float = 1.25 if frame == 0 else 1.65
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
		lamp.light_energy = BEAM.x*_lamp_share
		lamp.spot_range = BEAM.y
		lamp.spot_angle = BEAM.z; lamp.spot_attenuation = 0.7; lamp.spot_angle_attenuation = 1.6
		lamp.shadow_enabled = false
		lamp.visible = headlights_on
		_visual.add_child(lamp)
		lamp.light_cull_mask &= ~(1<<19); _head_lights.append(lamp) # not into its own cabin (CockpitView.CABIN_LAYER)
	_build_signals(width,length,base_y+0.17)
	_box(_visual, "FrontBumper", Vector3(0, base_y - 0.06, -length * 0.5 - 0.045), Vector3(width * 1.06, 0.20, 0.22), _mat_steel)
	_box(_visual, "Grille", Vector3(0, base_y + 0.19, -length * 0.5 - 0.06), Vector3(width * 0.40, 0.33, 0.045), panel_material)
	_box(_visual, "RearBumper", Vector3(0, base_y - 0.04, length * 0.5), Vector3(width, 0.19, 0.21), panel_material)
	var cargo_front: float = cab_z + cab_len * 0.57
	var deck_len: float = length * 0.5 - cargo_front - 0.15
	var deck_z: float = cargo_front + deck_len * 0.5
	var deck_y: float = base_y + body_height * 0.5
	_box(_visual, "CargoDeck", Vector3(0, deck_y, deck_z), Vector3(width * 0.98, 0.25, deck_len), panel_material)
	var side_h: float = 0.32 if frame == 0 else 0.53
	for side: float in [-1.0, 1.0]:
		_box(_visual, "BedRail", Vector3(side * width * 0.46, deck_y + side_h * 0.5 + 0.12, deck_z), Vector3(0.13, side_h, deck_len), body_material)
	_box(_visual, "Tailgate", Vector3(0, deck_y + side_h * 0.5 + 0.12, length * 0.5 - 0.15), Vector3(width * 0.92, side_h, 0.13), body_material)
	_box(_visual, "Headboard", Vector3(0, deck_y + 0.42, cargo_front + 0.08), Vector3(width * 0.96, 0.62, 0.16), body_material)
	_cargo_visual = Node3D.new()
	_cargo_visual.name = "Cargo"
	_cargo_visual.position = Vector3(0, deck_y + 0.125, deck_z)
	_cargo_rest=_cargo_visual.position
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
	if frame == 2:
		axles.append(length * 0.5 - radius * 3.15 - 0.35)
	for axle_z: float in axles:
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			var wheel_pos := Vector3(side * (width * 0.5 - wheel_width * 0.24), radius, axle_z)
			if axle_z == axles[0]:
				var steer_pivot := Node3D.new()
				steer_pivot.position=wheel_pos
				_visual.add_child(steer_pivot)
				steer_pivot.add_child(pivot)
				_front_axle_pivots.append(steer_pivot)
			else:
				pivot.position=wheel_pos
				_visual.add_child(pivot)
			_wheel_pivots.append(pivot)
			_wheel_piece(pivot, _wheel_mesh, _mat_tire)
			_wheel_piece(pivot, _hub_mesh, _mat_steel)
	_update_cargo_visual()
	set_headlights(headlights_on)
	_add_extras(width,length,radius); TruckParts.fit(self,_visual,_wheel_pivots)

## What the player bought for the look: stripes painted along both sides, other headlights.
func _add_extras(width: float, length: float, radius: float) -> void:
	var look: Dictionary = upgrades.get("look",{}) if upgrades.get("look",{}) is Dictionary else {}
	var lamp: String = str(look.get("lamp","plain"))
	if lamp!="plain":
		var tone: Color = Color("#ffd45e") if lamp=="fog" else Color("#eef5ff")
		_headlight_material.albedo_color = tone; _headlight_material.emission = tone
		for light: SpotLight3D in _head_lights:
			light.light_color = tone; light.spot_range = 22.0 if lamp=="fog" else 34.0; light.spot_angle = 42.0 if lamp=="fog" else 33.0; light.light_energy = (1.9 if lamp=="fog" else 2.6)*_lamp_share
	var stripes: Array = {"white":["#f3f1ea"],"gold":["#d9a63a"],"marigold":["#ee8a1d","#b3262b"]}.get(str(look.get("stripe","plain")),[])
	for i in stripes.size():
		var paint: StandardMaterial3D = _material(Color(str(stripes[i])))
		for side: float in [-1.0,1.0]: _box(_visual,"Stripe",Vector3(side*(width*0.5+0.012),radius*(2.05 if frame>0 else 1.95)+0.12*float(i),0.0),Vector3(0.012,0.09,length*0.94),paint)

## The trucks and bodies that come from the free models.
func _build_from_model(file: String, color: Color, width: float, length: float, radius: float) -> void:
	var made: Dictionary = TruckModel.build(file,color,length,width,radius,_art() if body=="box" else null)
	_visual.add_child(made.root); var real: bool = bool(made.get("real",false))
	for steer: Node3D in made.front: _front_axle_pivots.append(steer)
	for wheel: Node3D in made.wheels: _wheel_pivots.append(wheel)
	_unit_box = BoxMesh.new(); _unit_box.size = Vector3.ONE
	for side: float in [-1.0,1.0]:
		if real:
			_box(_visual,"TailLamp",Vector3(side*0.42,0.80,length*0.5+0.01),Vector3(0.20,0.12,0.03),_rear_brake_material)
			for at: Vector3 in TruckModel.REAL[file].lamps:
				var lens := MeshInstance3D.new(); var round_glass := SphereMesh.new(); round_glass.radius=0.062; round_glass.height=0.124; round_glass.radial_segments=12; round_glass.rings=6
				lens.name="Headlamp"; lens.mesh=round_glass; lens.material_override=_headlight_material; lens.position=at*Vector3(side,1,1); lens.scale.z=0.35; lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _visual.add_child(lens)
		else:
			_box(_visual,"TailLamp",Vector3(side*width*0.38,radius*1.75,length*0.5+0.02),Vector3(0.24,0.16,0.05),_rear_brake_material)
			_box(_visual,"Headlamp",Vector3(side*width*0.36,radius*1.75,-length*0.5-0.02),Vector3(0.26,0.17,0.05),_headlight_material)
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side*width*0.34,radius*1.8,-length*0.5-0.08); lamp.rotation.x = -0.105
		lamp.light_color = Color("#fff3cc"); lamp.light_energy = BEAM.x*_lamp_share; lamp.spot_range = BEAM.y; lamp.spot_angle = BEAM.z; lamp.spot_attenuation = 0.7; lamp.spot_angle_attenuation = 1.6; lamp.shadow_enabled = false; lamp.visible = headlights_on
		_visual.add_child(lamp); lamp.light_cull_mask &= ~(1<<19); _head_lights.append(lamp) # not into its own cabin (CockpitView.CABIN_LAYER)
	_build_signals(width,length,radius*1.75) if not real else _build_signals(TruckModel.REAL[file].signal.x*2.0+0.09,-TruckModel.REAL[file].signal.z*2.0,TruckModel.REAL[file].signal.y)
	if _spec.has("trailer"): _hang_trailer(color)
	_show_dirt()
	# Goods stand inside the tank or box; only the open mini truck shows them on its bed.
	_cargo_visual = Node3D.new(); _cargo_visual.name = "Cargo"; _cargo_visual.position = Vector3(0,radius*1.9,length*0.20); _cargo_rest = _cargo_visual.position
	_cargo_visual.visible = body=="open"
	_visual.add_child(_cargo_visual)
	_update_cargo_visual(); set_headlights(headlights_on)

## The painting the player bought for the flat sides of a box or trailer.
func _art() -> Texture2D: return Fleet.art(str((upgrades.get("look",{}) as Dictionary).get("art","plain"))) if upgrades.get("look",{}) is Dictionary else null

func _hang_trailer(color: Color) -> void:
	var was: bool = false; var angle: float = 0.0
	if is_instance_valid(trailer): was = trailer.left_behind; angle = trailer.fold; trailer.queue_free()
	trailer = Trailer.new(); add_child(trailer); trailer.setup(_spec.trailer,Color("#e9e7e1"),_rear_brake_material,_signal_materials,_art()); trailer.fold = angle; trailer.left_behind = was

func _build_contact_shadow(width: float, length: float) -> void:
	# A single unshaded oval supplies inexpensive contact grounding on Ultra Lite.
	# Dark under the middle and soft at the edge, so it also sits right under a real sun shadow.
	var mesh := PlaneMesh.new(); mesh.size = Vector2(2.0,2.0)
	var mat := ShaderMaterial.new(); mat.shader = Shader.new(); mat.render_priority = -1
	mat.shader.code = "shader_type spatial; render_mode unshaded, depth_draw_never, shadows_disabled;
void fragment() { vec2 p = abs(UV * 2.0 - 1.0); float d = length(max(p - vec2(0.55), 0.0)) / 0.45; ALBEDO = vec3(0.0); ALPHA = 0.62 * (1.0 - smoothstep(0.0, 1.0, d)); }"
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	_contact_shadow.mesh = mesh
	_contact_shadow.material_override = mat
	_contact_shadow.scale = Vector3(width * 0.66, 1.0, length * 0.55)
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
	if cargo_kg <= 0.001:
		for child: Node in _cargo_visual.get_children(): child.queue_free()
		return
	var width: float = float(_spec["width"])
	var length: float = float(_spec["length"])
	var fraction: float = clampf(cargo_kg / maxf(get_capacity(), 1.0), 0.10, 1.25)
	var cargo_dims := Vector3(width * 0.80, (0.48 + fraction * 0.75) * (0.78 if frame == 0 else 1.0), minf(length * 0.40, length - 2.30))
	_cargo_dims=cargo_dims
	CargoBody.build(_cargo_visual,cargo_dims,3 if fraction>0.50 else 2,_cargo_look,_mat_cargo,_mat_dark)
	CargoBody.place(_cargo_visual,_cargo_rest,_cargo_dims,cargo_shift,bool(_cargo_look.get("tank",false)))
