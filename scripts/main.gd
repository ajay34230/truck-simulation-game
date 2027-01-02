extends Node3D

const WorldScript = preload("res://scripts/mountain_world.gd")
const Regions = preload("res://scripts/region_catalog.gd")
const CockpitScript = preload("res://scripts/cockpit_view.gd")
const TruckScript = preload("res://scripts/truck.gd")
const UIScript = preload("res://scripts/game_ui.gd")
const EconomyScript = preload("res://scripts/economy.gd")
const TrafficScript = preload("res://scripts/traffic.gd")
const Smooth = preload("res://scripts/smooth_play.gd")
const FrontMenuScript = preload("res://scripts/front_menu.gd")
const SettingsManagerScript = preload("res://scripts/settings_manager.gd")
const SettingsUIScript = preload("res://scripts/settings_ui.gd")
const JourneyStoreScript = preload("res://scripts/journey_store.gd")
const CargoLedger=preload("res://scripts/cargo_manifest.gd")
const WeatherScript=preload("res://scripts/weather_manager.gd")
const PartCare = preload("res://scripts/part_service.gd")
var _damage_told: int = 0
var calm: MenuCalm # still picture and rest behind menus
var _offer_task: int = -1 # short missions being made beside the menu
var _offers_made: Array = [] # ordinary missions, short ones
var _service_states: Dictionary = {}
var _service_timer: float = 0.0
const SafeArea = preload("res://scripts/safe_area.gd")
var _turn_timer: float = 0.0
var _graphics_trial: float = 0.0 # seconds left before new graphics count as safe
const DEPOT_ACTIONS: Array[String] = ["start_contract","quick_start","select_contract","select_truck","buy_truck","sell_truck","upgrade_component","color_truck","repair_component","repair_truck"]
var trip_fines: int = 0 # taken on this trip so far
var smooth := Smooth.new() # automatic graphics
var _chosen: Dictionary = {"far":800.0,"scale":0.85,"shadows":false} # what the settings ask for
var _view_m: float = 800.0
var _picture: Array = []
var _slow_seconds: float = 0.0
var _last_frame_usec: int = 0
var _slow_told: bool = false
var cargo_manifest= CargoLedger.new()
var weather=WeatherScript.new()
var cargo_visuals: Node3D
var cargo_work: Dictionary = {} # tightening or covering in progress: kind, seconds left
var _cargo_told: Dictionary = {}
const Pedals = preload("res://scripts/drive_input.gd")
const TrafficKinds = preload("res://scripts/traffic_fleet.gd")
const AudioScript = preload("res://scripts/game_audio.gd")
const Kit = preload("res://scripts/menu_kit.gd")
const Hindi = preload("res://scripts/hindi_text.gd")

var economy = EconomyScript.new()
var settings = SettingsManagerScript.new()
var journeys = JourneyStoreScript.new()
var settings_values: Dictionary = {}
var run_rules: Dictionary = {}
var front
var settings_ui
var menu_page: String = "home"
var settings_return_page: String = "home"
var journey_id: String = ""
var journey_slot: int = 0
var quick_config: Dictionary = {}
var autosave_timer: float = 0.0
var route_full: PackedVector2Array = PackedVector2Array()
var route_branches: Array = []
var last_completion: Dictionary = {}
var last_trip_code: String = ""
var unhandled_actions: Array[String] = []
var failure_reason: String = ""
var is_settings_open: bool = false
var brightness_base: float = 1.0
var world
var truck
var traffic
var ui
var camera: Camera3D
var cockpit
var camera_yaw: float = 0.0
const GLANCE: float = 0.18 # radians, about ten degrees
var _glance: float = 0.0
var camera_pitch: float = 0.0
var last_region: int = 0
var sun: DirectionalLight3D
var engine_audio: AudioStreamPlayer
var horn_audio: AudioStreamPlayer
var sounds
var checkpoint: Node3D
const Dock = preload("res://scripts/dock.gd")
const Missions = preload("res://scripts/missions.gd")
const DockView = preload("res://scripts/dock_view.gd")
const RoadEvents = preload("res://scripts/road_events.gd")
const THANKS: int = 15 # points of the streak for stopping for people who want to cross
const RoadLife = preload("res://scripts/road_life.gd")
const Guide = preload("res://scripts/trip_guide.gd")
const TestTools = preload("res://scripts/test_tools.gd")
const ExtraCoins = preload("res://scripts/extra_coins.gd")
const Places = preload("res://scripts/places.gd")
const Trucks = preload("res://scripts/fleet.gd")
const Beside = preload("res://scripts/roadside.gd")
const RegionSwapScript = preload("res://scripts/region_swap.gd")
var tunnels: RegionSwapScript = RegionSwapScript.new() # changes the region inside a tunnel
var delivery_phase: String = "menu"
var dock: Dock = Dock.new()
var _dock_items_shown: int = -1
var _fresh_load: bool = false # loaded but not tied down for the first time yet
var _dock_goods: Array[MeshInstance3D] = []
var destination: float = 2500.0
## A job made for this trip; empty means the chosen one from the fixed list.
var created_job: Dictionary = {}
var stops: Array = [] # places of this trip, in order
var stop_index: int = 0
var guide: Guide = Guide.new()
var first_bill: Dictionary = {} # what the first load of a there-and-back mission came to
var offers: Array[Dictionary] = [] # missions on the job page
var quick_offers: Array[Dictionary] = []
var chosen_offer: int = 0 # place in offers, or -1 when a fixed job is chosen
var _guide_timer: float = 0.0
var life: RoadLife
var service := ServiceCentre.new() # the drive-in service centres
var happenings: RoadEvents
var drama: TripDrama
var drama_card: DramaCard
var race: RoadRace
var race_board: RaceBoard
var test_money: bool = false
var _garage_gift: bool = true # the garage advert is open once after every delivery
var _delivery_gift: int = 0
var filling: float = -1.0 # seconds left at a pump
var elapsed: float = 0.0
var active_time: float = 0.0
var camera_mode: int = 0
var headlights: bool = false
var paused: bool = false
var quality: int = 1
var update_timer: float = 0.0
var message: String = ""
var message_timer: float = 0.0
var last_reward: int = 0
var free_orbit: float = 0.0
var last_recovery_distance: float = 0.0
var brake_hold_time: float = 0.0
var headless: bool = false
var minimap_points: PackedVector2Array = PackedVector2Array()
var minimap_branches: Array = []

func _ready() -> void:
	Engine.max_fps = 30
	# Android back moves through the menu instead of closing the game, and long
	# phones show more of the road instead of black side bars.
	get_tree().quit_on_go_back = false
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	Hindi.install()
	var pad_accept := InputEventJoypadButton.new()
	pad_accept.button_index = JOY_BUTTON_A
	if not InputMap.event_is_action(pad_accept,"ui_accept"): InputMap.action_add_event("ui_accept",pad_accept)
	headless = DisplayServer.get_name() == "headless"
	economy.load_progress()
	if TestTools.money_wanted(): _set_test_money(true)
	settings.load_settings()
	var graphics_restored: bool = settings.recover_trial()
	settings_values = settings.values.duplicate(true)
	_build_environment()
	world = WorldScript.new()
	world.name = "MountainWorld"
	add_child(world)
	world.build_in_pieces=true
	world.follow(0,0.0,true)
	_refresh_route_map()
	traffic = TrafficScript.new()
	add_child(traffic)
	traffic.setup(world)
	life = RoadLife.new(); life.name = "RoadLife"; add_child(life); life.setup(world)
	happenings = RoadEvents.new(); happenings.name = "RoadEvents"; add_child(happenings)
	drama = TripDrama.new(); drama.name = "TripDrama"; add_child(drama)
	race = RoadRace.new(); race.name = "RoadRace"; add_child(race)
	add_child(service); service.setup(self)
	truck = TruckScript.new()
	truck.name = "Truck"
	add_child(truck)
	truck.setup(world, economy.selected_truck, economy.upgrade_stats(economy.selected_truck), 0.0)
	camera = Camera3D.new()
	camera.name = "DrivingCamera"
	camera.current = true
	camera.fov = 67.0
	camera.near = 0.15
	camera.far = 900.0
	add_child(camera)
	add_child(weather)
	weather.setup(self,world,truck,camera)
	cargo_visuals=preload("res://scripts/cargo_visuals.gd").new()
	add_child(cargo_visuals); cargo_visuals.setup(self,world,truck)
	tunnels.setup(self); add_child(tunnels)
	cockpit = CockpitScript.new()
	add_child(cockpit)
	ui = UIScript.new()
	ui.name = "Interface"
	add_child(ui)
	ui.camera_requested.connect(_switch_camera)
	ui.centre_requested.connect(func(): _notify("Hold the phone as you like. This is the middle now.",2.5))
	ui.headlights_requested.connect(_toggle_headlights); ui.signal_requested.connect(_signal)
	ui.pause_requested.connect(_toggle_pause)
	ui.recover_requested.connect(_recover)
	ui.horn_requested.connect(_horn); ui.wipers_requested.connect(_wipers)
	ui.look_home.connect(func() -> void: camera_yaw=0.0; camera_pitch=0.0)
	ui.truck_selected.connect(_select_truck)
	ui.contract_selected.connect(_select_contract)
	ui.start_requested.connect(_start_contract)
	ui.truck_buy_requested.connect(_buy_truck)
	ui.upgrade_requested.connect(_upgrade_truck)
	ui.action_requested.connect(_action)
	ui.menu_requested.connect(_return_to_menu)
	if ui.has_signal("quality_requested"):
		ui.connect("quality_requested", _set_quality)
	ui.controls_requested.connect(_set_controls)
	ui.drive_mode_requested.connect(_set_drive_mode)
	front = FrontMenuScript.new()
	front.layer = 5
	calm = MenuCalm.new(); add_child(calm); calm.setup(self)
	add_child(front)
	race_board = RaceBoard.new(); ui.add_child(race_board); race_board.setup(front.kit)
	drama_card = DramaCard.new(); ui.add_child(drama_card); drama_card.setup(front.kit); drama_card.answered.connect(func(yes: bool) -> void: drama.answer(yes))
	front.request.connect(_menu_request)
	settings_ui = SettingsUIScript.new()
	settings_ui.layer = 8
	add_child(settings_ui)
	settings_ui.request.connect(_settings_request)
	_build_audio()
	_apply_settings(settings_values)
	_update_camera(1.0, true)
	_show_menu()
	if graphics_restored: front.show_feedback("The game closed after a graphics change, so the old graphics are back.")

func _notification(what: int) -> void:
	# Leaving on purpose is not a crash: the new graphics stay.
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST] and settings != null: settings.end_trial()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: _go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(front) and delivery_phase in ["pickup","drive","quick"] and not paused:
		# A phone call or the home button: pause and keep the trip.
		_autosave_now(); _toggle_pause()

## One step back, the same for the Android button, Escape, the controller and
## the arrow on screen. The first level asks before the game closes.
func _go_back() -> void:
	if is_settings_open:
		settings_ui.go_back()
	elif front.close_dialog(): return
	elif delivery_phase == "complete": _return_to_menu()
	elif service.holds(): _menu_request("service_skip" if service.stage == "work" else "service_leave",{})
	elif delivery_phase != "menu":
		if not paused: _toggle_pause()
		elif menu_page == "help_call": return # the truck can't drive on without an answer
		elif menu_page in ["pause","load_plan"]: _resume()
		elif menu_page in ["help","credits","privacy"]: _open_settings("info")
		else: _open_page("pause")
	elif menu_page == "home": front.confirm_exit()
	elif menu_page in ["contracts","quick_missions","quick_drive"]: _open_page("play")
	elif menu_page in ["help","credits","privacy"]: _open_settings("info")
	else: _open_page("home")

func _refresh_route_map() -> void:
	route_full.clear()
	for route_s in range(0,int(world.total_length)+1,80):
		var route_pos: Vector3 = world.pose(float(route_s)).position
		route_full.append(Vector2(route_pos.x,route_pos.z))
	var finish: Vector3 = world.pose(float(world.total_length)).position
	route_full.append(Vector2(finish.x,finish.z))
	route_branches.clear()
	for bridge: Dictionary in world.bridges():
		var line := PackedVector2Array()
		for route_s in range(int(bridge.branch_start),int(bridge.branch_end)+1,10):
			var branch_pose: Vector3 = world.pose(float(route_s),int(bridge.branch_id)).position
			line.append(Vector2(branch_pose.x,branch_pose.z))
		var branch_end: Vector3 = world.pose(float(bridge.branch_end),int(bridge.branch_id)).position
		line.append(Vector2(branch_end.x,branch_end.z))
		if line.size()>1: route_branches.append(line)

## job = a mission: for a race its roads are laid out with two lanes each way, and as they were for everything after it.
func _set_region(id: int, job: Dictionary = {}) -> void:
	_wait_offers()
	id = clampi(id,0,Regions.REGIONS.size()-1)
	var wide: Dictionary = RoadRace.wide_roads(job)
	if int(world.region_id) != id or MountainWorld.wide.hash()!=wide.hash():
		MountainWorld.wide = wide; world.configure_region(id)
		_refresh_route_map()
		if is_instance_valid(traffic): traffic.setup(world)
		if is_instance_valid(life): life.setup(world)
	last_region = id
	if is_instance_valid(truck) and delivery_phase == "menu":
		truck.setup(world,economy.selected_truck,economy.upgrade_stats(economy.selected_truck),0.0)
		truck.reset_at(0.0)
	world.follow(0,0.0,true)

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("789fac")
	sm.sky_horizon_color = Color("d3ddd0")
	sm.ground_horizon_color = Color("a9b3aa")
	sm.ground_bottom_color = Color("596b66")
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cadbd9")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# One cheap directional source; low-end presets omit realtime shadows.
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffe2b5")
	sun.light_energy = 1.0
	sun.rotation_degrees = Vector3(-47, -32, 0)
	sun.shadow_enabled = false
	add_child(sun)

func _build_audio() -> void:
	sounds = AudioScript.new()
	add_child(sounds)
	engine_audio = sounds.idle; horn_audio = sounds.horn

func _show_menu(page: String = "home") -> void:
	delivery_phase = "menu"
	paused = false
	is_settings_open = false
	settings_ui.hide_settings()
	ui.hide_hud()
	if is_instance_valid(cockpit): cockpit.set_active(false)
	_set_checkpoint(-1.0, false)
	if is_instance_valid(sounds): sounds.stop_engine()
	_open_page(page)

func _open_page(page: String) -> void:
	menu_page = page
	front.set_text_size(int(settings_values.get("text_size",1)))
	front.set_high_contrast(bool(settings_values.get("high_contrast",false)))
	var data: Dictionary = _menu_data()
	if page == "home" and delivery_phase == "menu":
		front.show_home(data)
		_prepare_offers.call_deferred()
	elif page == "pause" and paused:
		front.show_pause(data)
	else:
		front.show_page(page,data)
	if delivery_phase == "menu" and page in ["garage","truck_garage"]:
		if int(truck.model_id) != economy.selected_truck: _preview_truck(economy.selected_truck)
		_garage_camera()
	elif delivery_phase == "menu" and page == "home": _home_camera()
	elif delivery_phase == "menu":
		_update_camera(1.0,true)

func _menu_data() -> Dictionary:
	var data: Dictionary = economy.career_data()
	data.merge({"cargo_manifest":cargo_manifest.receipt(),"component_wear":truck.component_wear.duplicate(),"heat":truck.heat.duplicate(),"can_secure":_can_secure(),"can_work":_can_work_on_cargo()},true)
	data.merge({"coins":economy.coins,"level":economy.level(),"xp":economy.xp,"selected_truck":int(truck.model_id) if delivery_phase in ["pickup","drive","quick"] else economy.selected_truck,"selected_contract":economy.selected_contract,"owned":economy.owned,"trucks":economy.truck_catalog(),"contracts":EconomyScript.CONTRACTS,"upgrades":economy.upgrades,"completed":economy.completed,"best_distance":economy.best_distance,"has_journey":_valid_slot() >= 0,"route_points":route_full,"in_game":delivery_phase != "menu" and delivery_phase != "complete","phase":delivery_phase,"contract_name":"Quick Drive" if delivery_phase=="quick" else _job().name,"cargo":"Free drive cargo" if delivery_phase=="quick" else _job().cargo,"distance":float(truck.distance_m),"distance_m":float(truck.distance_m),"destination":destination,"elapsed":elapsed,"fuel":float(truck.fuel),"damage":float(truck.damage),"cargo_condition":float(truck.cargo_condition),"cargo_kg":float(truck.cargo_kg),"difficulty":int(settings_values.get("difficulty",1)),"slot_info":journeys.slot_info(),"settings":settings_values,"current_slot":journey_slot,"truck_condition":economy.truck_catalog().map(func(t): return 100.0-float(t.get("damage",0))),"colors":economy.truck_catalog().map(func(t): return t.get("color","#d8ad60")),"component_levels":economy.truck_catalog().map(func(t): return t.get("component_levels",{}))},true)
	data["continue_slot"] = _valid_slot()
	if service.holds(): data["service"] = service.data(); data["service_jobs"] = service.jobs
	data["service_led"] = not service.goal.is_empty()
	if delivery_phase == "pickup": data["load_plan"] = _load_plan()
	data["graphics"] = {"quality":quality,"shadows":bool(settings_values.get("shadows",false)),"battery_saver":bool(settings_values.get("battery_saver",false)),"automatic":bool(settings_values.get("auto_optimize",true)),"lowered":smooth.level>0}
	data["extra"] = ExtraCoins.available(); data["garage_gift"] = ExtraCoins.worth("garage") if _garage_gift else 0; data["packs"] = ExtraCoins.PACKS; data["test_money"] = test_money
	data["route_stops"] = _route_stops()
	if delivery_phase == "menu" and menu_page in ["contracts","quick_missions","play"]:
		var quick: bool = menu_page == "quick_missions"
		_fill_offers(quick); data["offers"] = (quick_offers if quick else offers).map(_offer_view); data["chosen_offer"] = chosen_offer if not quick else maxi(0,chosen_offer)
	data["network_roads"] = world.map.roads.map(func(r: Dictionary) -> Dictionary: return {"name":str(r.name) if int(r.gate) < 0 else "%s · %s" % [Kit.t(str(r.name)),Kit.t(str(Regions.REGIONS[int(r.gate)].name))],"length":float(r.length)})
	data["network_length"] = world.map.roads.reduce(func(sum: float, r: Dictionary) -> float: return sum+float(r.length),0.0)
	if delivery_phase in ["pickup","drive","quick"]:
		data["truck_point"] = Vector2(truck.position.x,truck.position.z); data["map_marks"] = _map_marks()
		if _is_mission():
			_way_left(); data["way_points"] = guide.line(int(world.region_id))
			data["trip_stops"] = range(stops.size()).map(func(i: int) -> Dictionary: return {"name":str(stops[i].name),"next":i == stop_index and delivery_phase == "drive","note":"Done" if i < stop_index else ("Load" if str(stops[i].action) != "deliver" else "Deliver")})
			data["contract_name"] = str(_job().name); data["destination"] = float(_job().distance); data["distance"] = maxf(0.0,float(_job().distance)-_whole_left())
	if menu_page == "company": data["company"] = Company.rows(economy); data["company_open"] = Company.open(economy)
	data["version"] = str(ProjectSettings.get_setting("application/config/version",""))
	data["regions"] = Regions.REGIONS
	data["route_branches"] = route_branches
	data["region_id"] = int(world.region_id)
	data["region_name"] = str(Regions.REGIONS[int(world.region_id)].name)
	data["region_length"] = float(world.total_length)
	return data

## Real places on the current road: depot, weight-limited bridges, delivery
## points of the jobs in this region, and the end of the road.
## The short missions need the maps of other regions, half a second of work on a computer: made beside the menu, not in it.
func _prepare_offers() -> void:
	if headless or _offer_task>=0 or not (quick_offers.is_empty() or offers.is_empty()): return
	var rng := RandomNumberGenerator.new(); rng.randomize(); var ctx: Dictionary = {"level":economy.level(),"trucks":economy.garage(),"recent":economy.recent_pairs.duplicate(),"liked":economy.done_jobs.duplicate(true)}
	_offer_task = WorkerThreadPool.add_task(func() -> void: _offers_made = [Missions.offers(ctx,rng,3,-1,false),Missions.offers(ctx,rng,3,-1,true)])

## Nothing else may read the maps while they are being made ready.
func _wait_offers() -> void:
	if _offer_task<0: return
	WorkerThreadPool.wait_for_task_completion(_offer_task); _offer_task = -1
	if offers.is_empty(): offers.assign(_offers_made[0]); chosen_offer = 0
	if quick_offers.is_empty(): quick_offers.assign(_offers_made[1])

func _fill_offers(quick: bool, fresh: bool = false) -> void:
	_wait_offers()
	var list: Array[Dictionary] = quick_offers if quick else offers
	if not fresh and not list.is_empty(): return
	var rng := RandomNumberGenerator.new(); rng.randomize()
	var ctx: Dictionary = {"level":economy.level(),"trucks":economy.garage(),"recent":economy.recent_pairs+list.map(func(j: Dictionary) -> String: return Missions.pair_of(j)),"liked":economy.done_jobs}
	var made: Array[Dictionary] = Missions.offers(ctx,rng,3,-1,quick)
	if quick: quick_offers = made
	else: offers = made
	chosen_offer = 0

## A mission as the job page shows it, with the truck for it or what is still missing.
func _offer_view(job: Dictionary) -> Dictionary:
	var view: Dictionary = job.duplicate(); var trucks: Array = economy.garage()
	var with: Dictionary = Missions.best(job,trucks,economy.selected_truck)
	view.truck = int(with.get("truck",-1)); view.with_body = str(with.get("body","")); view.missing = {}
	if with.is_empty(): view.missing = Missions.missing(job,trucks)
	view.minutes = maxi(1,roundi(Missions.trip_seconds(Missions.ways(job),maxi(0,view.truck),{},Missions.heaviest(job))/60.0))
	view.place = str(Regions.REGIONS[int(job.region)].name)
	var ends: int = int(job.stops[-1 if not job.has("back") else 0].region)
	if ends != int(job.region): view.place = "%s → %s" % [Kit.t(view.place),Kit.t(str(Regions.REGIONS[ends].name))]
	return view

func _route_stops() -> Array:
	var length: float = float(world.total_length)
	var stops: Array = [{"name":"Depot","distance":0.0}]
	for bridge: Dictionary in world.bridges():
		stops.append({"name":"Bridge, limit %.1f t" % (float(bridge.max_mass_kg)/1000.0),"distance":float(bridge.start)})
	for job: Dictionary in EconomyScript.CONTRACTS:
		if int(job.get("region",0)) == int(world.region_id): stops.append({"name":str(job.name),"distance":float(job.distance)})
	stops.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.distance) < float(b.distance))
	if float(stops[-1].distance) < length-20.0: stops.append({"name":"End of the road","distance":length})
	for stop: Dictionary in stops: stop["progress"] = float(stop.distance)/maxf(1.0,length)
	return stops

func _home_camera() -> void:
	var basis: Basis = truck.global_transform.basis
	var forward: Vector3 = -basis.z.normalized()
	var right: Vector3 = basis.x.normalized()
	var reach: float = 1.0+0.28*float(truck.frame)+(0.55 if truck.trailer!=null else 0.0)
	camera.global_position = truck.global_position + (forward*5.6 + right*3.6)*reach + Vector3.UP*2.0*reach
	camera.look_at(truck.global_position+Vector3.UP*1.05*reach,Vector3.UP)

func _garage_camera() -> void:
	var origin: Vector3 = truck.global_position
	var basis: Basis = truck.global_transform.basis
	var forward: Vector3 = -basis.z.normalized()
	var right: Vector3 = basis.x.normalized()
	# Aim beside the truck so it stands in the free area left of the work panel.
	var reach: float = 1.0+0.22*float(truck.frame)+(0.55 if truck.trailer!=null else 0.0)
	camera.global_position = origin + (forward*6.4 + right*6.4)*reach + Vector3.UP*3.4*reach
	camera.look_at(origin+Vector3.UP*0.4,Vector3.UP)
	var screen_right: Vector3 = camera.global_transform.basis.x
	camera.global_position += screen_right*2.0*reach

func _preview_truck(index: int) -> void:
	truck.setup(world,index,economy.upgrade_stats(index),0.0)
	truck.reset_at(0.0)
	truck.damage = float(economy.truck_catalog()[index].get("damage",0.0))
	truck.wear_state(economy.truck_catalog()[index].get("wear",{}))
	truck.set_dirt(float(economy.truck_dirt[index]))
	world.follow(0,0.0,true)
	truck.set_realtime_shadows(sun.shadow_enabled)
	if calm!=null: calm.fit_garage()
	if menu_page in ["garage","truck_garage"]: _garage_camera()
	elif menu_page == "home": _home_camera()
	else: _update_camera(1.0,true)

func _select_truck(index: int) -> void:
	if delivery_phase != "menu" or index < 0 or index >= economy.owned.size() or not economy.owned[index]: return
	if not economy.drivers[index].is_empty(): _feedback(Kit.t("%s drives this truck now.") % str(economy.drivers[index].name)); return
	economy.selected_truck = index
	economy.save_progress()
	_preview_truck(index)
	_open_page(menu_page)

func _select_contract(index: int) -> void:
	if delivery_phase != "menu" or index < 0 or index >= EconomyScript.CONTRACTS.size(): return
	economy.selected_contract = index; chosen_offer = -1
	economy.save_progress()
	_open_page(menu_page)

func _buy_truck(index: int) -> void:
	if economy.buy(index): _preview_truck(index)
	_open_page(menu_page)

func _upgrade_truck(index: int) -> void:
	economy.upgrade(index)
	if economy.selected_truck == index: _preview_truck(index)
	_open_page(menu_page)

func _make_rules(overrides: Dictionary = {}) -> Dictionary:
	var difficulty := clampi(int(settings_values.get("difficulty",1)),0,3)
	var rules: Dictionary = {"difficulty":difficulty,"fuel_sim":bool(settings_values.get("fuel_sim",true)),"vehicle_damage":bool(settings_values.get("vehicle_damage",true)),"cargo_damage":bool(settings_values.get("cargo_damage",true)),"traffic_density":clampi(int(settings_values.get("traffic_density",2)),0,3),"steering_assist":bool(settings_values.get("steering_assist",false)),"reward_multiplier":1.0}
	for key in ["road_condition_sim","vehicle_wear","cargo_movement","weather_traction","wind_sim"]:
		rules[key]=bool(settings_values.get(key,true))
	rules.merge(overrides,true)
	if difficulty == 3 and overrides.is_empty():
		rules.fuel_sim = true; rules.vehicle_damage = true; rules.cargo_damage = true; rules.traffic_density = 3; rules.steering_assist = false
		for key in ["road_condition_sim","vehicle_wear","cargo_movement","weather_traction","wind_sim"]:rules[key]=true
	elif difficulty == 0 and overrides.is_empty(): rules.traffic_density = mini(int(rules.traffic_density),1)
	elif difficulty >= 2 and overrides.is_empty() and int(rules.traffic_density)>0: rules.traffic_density = 3
	var mult: float = [0.82,1.0,1.17,1.35][difficulty]
	if not rules.fuel_sim: mult *= 0.83
	if not rules.vehicle_damage: mult *= 0.72
	if not rules.cargo_damage: mult *= 0.79
	if int(rules.traffic_density) == 0: mult *= 0.85
	rules["assist_penalty_applied"] = bool(rules.steering_assist) and difficulty >= 2
	if rules.assist_penalty_applied: mult *= 0.9
	for key in ["road_condition_sim","vehicle_wear","cargo_movement","weather_traction","wind_sim"]:
		if not bool(rules[key]):mult*=0.94
	rules["easy_driving"] = int(settings_values.get("driving_style",1)) == 0
	if rules.easy_driving: mult *= TripRules.EASY_PAY
	rules.reward_multiplier = clampf(mult,0.25,1.5)
	return rules

func _new_id() -> String:
	return "%d-%d-%d" % [int(Time.get_unix_time_from_system()),Time.get_ticks_msec(),randi()]

func _free_slot() -> int:
	for i in range(3):
		var snapshot: Dictionary = journeys.load_snapshot(i)
		if snapshot.is_empty() or economy.has_completed_journey(str(snapshot.get("journey_id",""))): return i
	return -1

func _valid_slot() -> int:
	var selected: int = -1
	var latest: float = -1.0
	for i in range(3):
		var snapshot: Dictionary = journeys.load_snapshot(i)
		if snapshot.is_empty() or economy.has_completed_journey(str(snapshot.get("journey_id",""))): continue
		var vehicle_id: int = int(snapshot.get("truck_id",-1))
		if vehicle_id < 0 or vehicle_id >= economy.owned.size() or not economy.owned[vehicle_id]: continue
		var stamp: float = float(snapshot.get("saved_at",0))
		if stamp >= latest: selected = i; latest = stamp
	return selected

func _build_minimap() -> void:
	minimap_points.clear()
	for route_s in range(0,int(destination)+1,100):
		var route_pos: Vector3 = world.pose(float(route_s)).position
		minimap_points.append(Vector2(route_pos.x,route_pos.z))
	var end_pos: Vector3 = world.pose(destination).position
	minimap_points.append(Vector2(end_pos.x,end_pos.z))
	# Bypasses beyond the delivery point would shrink the part that matters.
	minimap_branches.clear()
	var ways: Array = world.bridges()
	for i in range(mini(ways.size(),route_branches.size())):
		if float(ways[i].branch_end) <= destination: minimap_branches.append(route_branches[i])

func _oldest_slot() -> int:
	var oldest: int = 0
	var stamp: float = INF
	for i in range(3):
		var saved_at: float = float(journeys.load_snapshot(i).get("saved_at",0))
		if saved_at < stamp: oldest = i; stamp = saved_at
	return oldest

## True when a slot is free, or was freed because the player agreed to it.
func _claim_slot(action: String, payload: Dictionary) -> bool:
	if _free_slot() < 0 and bool(payload.get("replace_oldest",false)): _delete_trip(_oldest_slot())
	journey_slot = _free_slot()
	if journey_slot >= 0: return true
	journey_slot = 0
	front.ask_replace_trip(action,payload,str(journeys.slot_info()[_oldest_slot()].name))
	return false

## The job being driven. The only place that knows where jobs come from.
func _job() -> Dictionary:
	if not created_job.is_empty(): return created_job
	return EconomyScript.CONTRACTS[economy.selected_contract]

func _is_mission() -> bool: return created_job.has("start")

func _plan_stops() -> void:
	var c: Dictionary = _job()
	if _is_mission(): stops = Missions.plan(c)
	else:
		var ledger := CargoLedger.new(); ledger.setup(str(c.cargo),float(c.cargo_kg))
		stops = Dock.stops(c,ledger.original)
	for stop: Dictionary in stops: stop.merge({"region":int(c.get("region",0)),"road":0,"side":0.0,"kind":""})
	stop_index = 0; first_bill = {}; guide.clear()

func _stop() -> Dictionary:
	return stops[clampi(stop_index,0,stops.size()-1)] if not stops.is_empty() else {"name":"","s":destination,"items":cargo_manifest.remaining(),"action":"deliver","region":int(world.region_id),"road":0,"side":0.0,"kind":""}

## Where the truck has to go now: region, road, metres along it and the side of the yard.
func _target_spot() -> Dictionary:
	if delivery_phase == "pickup": return created_job.start if _is_mission() else {"region":int(_job().get("region",0)),"road":0,"s":0.0,"side":0.0,"kind":"","name":""}
	return _stop()

func _target() -> float: return float(_target_spot().s)

## The road under the truck. world is the old main road, which owns the whole map.
func _road(): return truck.road_world()

## The truck's place for goods that fell off: every road and bypass has its own number.
func _lane() -> int: return int(truck.branch_id)+100*int(truck.road_id)+10000*posmod(int(world.region_id)-int(_job().get("region",0) if delivery_phase != "quick" else quick_config.get("region",0)),10)

func _start_contract(payload: Dictionary = {}) -> void:
	if delivery_phase != "menu": return
	if payload.has("job"): created_job = Missions.validate(payload.job)
	elif _is_mission(): created_job = {}
	if payload.has("job"):
		if created_job.is_empty(): front.show_feedback("This job is no longer there."); return
		# The right truck and body come out of the garage by themselves.
		var with: Dictionary = Missions.best(created_job,economy.garage().filter(func(g: Dictionary) -> bool: return float(economy.truck_damage[int(g.truck)]) < 100.0),economy.selected_truck)
		if not with.is_empty(): economy.selected_truck = int(with.truck); economy.fit_body(int(with.truck),str(with.body))
		else:
			created_job = {}
			front.show_feedback("Repair this truck first." if not Missions.best(Missions.validate(payload.job),economy.garage()).is_empty() else "You still need a better truck or part for this job."); return
	if not economy.can_start(created_job):
		created_job = {}
		front.show_feedback("Repair this truck first." if float(economy.truck_damage[economy.selected_truck]) >= 100.0 else "This truck cannot carry the load. Change truck.")
		return
	if not _claim_slot("start_contract",payload if payload.has("index") or payload.has("job") else {"index":economy.selected_contract}): created_job = {}; return
	journey_id = _new_id()
	quick_config.clear()
	cargo_manifest=CargoLedger.new()
	run_rules = _make_rules()
	var c: Dictionary = _job()
	_set_region(int(c.get("region",0)),c)
	destination = float(c.distance) if not _is_mission() else float(world.total_length)
	_build_minimap()
	truck.setup(world,economy.selected_truck,economy.upgrade_stats(economy.selected_truck),0.0)
	truck.damage = float(economy.truck_damage[economy.selected_truck]); truck.fuel = float(economy.truck_fuel[economy.selected_truck])
	truck.set_dirt(float(economy.truck_dirt[economy.selected_truck])); truck.wear_state(economy.truck_wear[economy.selected_truck])
	if not bool(run_rules.vehicle_damage): truck.damage = 0.0
	_plan_stops()
	offers.clear(); quick_offers.clear(); chosen_offer = 0
	if _is_mission():
		economy.recent_pairs.push_front(Missions.pair_of(c)); economy.recent_pairs = economy.recent_pairs.slice(0,Missions.REMEMBER)
		# The trip starts a few metres before the first yard, facing the way it will go on.
		var first: Dictionary = stops[0] if str(c.start.kind) != str(stops[0].kind) or absf(float(c.start.s)-float(stops[0].s)) > 1.0 or int(c.start.road) != int(stops[0].road) else stops[mini(1,stops.size()-1)]
		var parts: Array = Missions.route(c.start,first)
		var ahead: float = 1.0 if parts.is_empty() or float(parts[0].way.legs[0].to) >= float(parts[0].way.legs[0].from) else -1.0
		_begin_drive("pickup",float(c.start.s)-ahead*34.0,int(c.start.road),ahead)
	else: _begin_drive("pickup",0.0)
	if str(_stop().action) == "collect":
		# Nothing to load at the depot: the goods wait along the road.
		cargo_manifest.setup(str(c.cargo),float(c.cargo_kg)); cargo_manifest.begin_collecting()
		delivery_phase = "drive"; _show_cargo()
	_show_stop()
	_update_dashboard()
	_autosave_now()

func _start_quick(payload: Dictionary) -> void:
	if delivery_phase != "menu": return
	var ti := clampi(int(payload.get("truck",economy.selected_truck)),0,economy.owned.size()-1)
	if not economy.owned[ti]: front.show_feedback("Buy this truck first."); return
	var cargo := clampf(float(payload.get("cargo_kg",0)),0.0,float(economy.capacity(ti)))
	var region := clampi(int(payload.get("region",0)),0,Regions.REGIONS.size()-1)
	_set_region(region)
	var start := clampf(float(payload.get("start",0)),0.0,float(world.total_length)-20.0)
	if not _claim_slot("quick_start",payload): return
	journey_id = _new_id()
	quick_config = {"truck":ti,"region":region,"start":start,"cargo_kg":cargo,"cargo_type":str(payload.cargo_type) if CargoLedger.QUICK_LOADS.has(payload.get("cargo_type","")) else CargoLedger.QUICK_LOADS[0],"traffic":clampi(int(payload.get("traffic",2)),0,3),"fuel":bool(payload.get("fuel",true)),"damage":bool(payload.get("damage",true)),"weather":clampi(int(payload.get("weather",0)),0,11),"time_of_day":clampi(int(payload.get("time_of_day",0)),0,3)}
	run_rules = _make_rules({"traffic_density":quick_config.traffic,"fuel_sim":quick_config.fuel,"vehicle_damage":quick_config.damage,"cargo_damage":quick_config.damage})
	destination = float(world.total_length)
	_build_minimap()
	truck.setup(world,ti,economy.upgrade_stats(ti),cargo)
	cargo_manifest=CargoLedger.new()
	if cargo>0.0:cargo_manifest.setup(str(quick_config.cargo_type),cargo)
	_show_cargo()
	_begin_drive("quick",start)
	_set_checkpoint(-1.0,false)
	_update_dashboard()
	_autosave_now()

func _begin_drive(phase: String, start: float, road: int = 0, ahead: float = 1.0) -> void:
	world.stand_up_all()
	truck.set_road(road); truck.reset_at(start)
	if ahead < 0.0:
		truck.heading_error = PI; truck.settle(_road().pose(truck.distance_m))
	cargo_work.clear(); _cargo_told.clear(); dock.cancel(); filling = -1.0; _fresh_load=false
	traffic.reset(start,road); life.clear(); service.reset()
	traffic.density = int(run_rules.get("traffic_density",2))
	truck.steering_assist = bool(run_rules.get("steering_assist",false))
	truck.easy = bool(run_rules.get("easy_driving",false))
	truck.wear_enabled=bool(run_rules.get("vehicle_damage",true)) and bool(run_rules.get("vehicle_wear",true))
	if not truck.wear_enabled:truck.wear_state({})
	# A truck that sets off with worn parts says so once at the start.
	_service_states.clear(); _service_timer = 6.0
	_slow_told = false; _slow_seconds = 0.0; smooth.pause(5.0)
	truck.road_sim_enabled=bool(run_rules.get("road_condition_sim",true))
	weather.reset(int(world.region_id),int(quick_config.get("weather",0)) if phase=="quick" else _trip_weather(int(world.region_id)))
	if phase != "quick": weather.set_time(TripRules.time_of_day(journey_id))
	truck.weather_grip=1.0;truck.weather_wind=0.0
	truck.set_realtime_shadows(sun.shadow_enabled)
	world.follow(int(truck.road_id),start,true); tunnels.reset()
	camera_mode = int(settings_values.get("default_camera",0))
	camera_yaw=0.0; camera_pitch=0.0
	headlights = int(weather.time_of_day) == 3
	truck.set_headlights(headlights)
	delivery_phase = phase
	happenings.setup(world,created_job if _is_mission() else {},journey_id)
	truck.brake_fault = 0.0; var chapter: Dictionary = Story.chapter(economy.story) if _is_mission() and not RoadRace.is_race(created_job) else {}
	drama.setup(world,created_job if _is_mission() else {},journey_id,str(chapter.get("kind","")))
	# In a race the other drivers are the suspense: no thieves, no closed roads.
	race.setup(world,created_job if _is_mission() else {},journey_id)
	if not race.state.is_empty(): drama.plan.clear(); happenings.clear()
	if not chapter.is_empty() and phase=="pickup" and TripDrama.enabled: drama_card.phone(str(chapter.who),str(chapter.text))
	trip_fines = 0; front.trip_fines = 0; front.trip_gifts = 0; elapsed = 0.0; active_time = 0.0; last_reward = 0; last_recovery_distance = 0.0; autosave_timer = 0.0
	paused = false; message = ""; message_timer = 0.0; truck.knock = 0.0; truck.rubbing = 0.0; last_completion = {}; failure_reason = ""
	menu_page = "driving"
	front.hide_menu(); settings_ui.hide_settings(); is_settings_open = false
	ui.visible = true
	ui.set_drive_mode("D"); brake_hold_time = 0.0; ui.tilt.centre()
	ui.configure_settings(settings_values); ui.show_hud()
	_update_camera(1.0,true)
	sounds.stop_engine(); sounds.prepare(int(truck.model_id),int(world.region_id)); _hear_truck(); sounds.start_engine(settings_values)

## Goods count for a save only when loading is finished, and until unloading is.
func _owned_cargo_kg() -> float:
	if delivery_phase == "pickup": return 0.0
	return cargo_manifest.loaded_mass() if cargo_manifest.original > 0 else float(truck.cargo_kg)

func _trip_weather(region: int) -> int:
	return WeatherScript.mission_weather(journey_id,region,int(run_rules.get("difficulty",1)),TripRules.time_of_day(journey_id),bool(_job().get("fast",false)))

func _snapshot() -> Dictionary:
	if not delivery_phase in ["pickup","drive","quick"]: return {}
	var snap: Dictionary={"journey_id":journey_id,"region_id":int(world.region_id),"branch_id":int(truck.get("branch_id")),"phase":delivery_phase,"truck_id":truck.model_id,"contract_idx":-1 if delivery_phase=="quick" else economy.selected_contract,"distance_m":clampf(truck.distance_m,0.0,float(_road().total_length)),"lateral_m":truck.lateral_m,"speed_mps":truck.speed_mps,"fuel":truck.fuel,"damage":truck.damage,"cargo_condition":truck.cargo_condition,"cargo_kg":_owned_cargo_kg(),"elapsed":elapsed,"destination":destination,"active_time":active_time,"heading_error":truck.heading_error,"rolled_over":truck.rolled_over,"headlights":headlights,"camera_mode":camera_mode,"difficulty":int(run_rules.get("difficulty",1)),"simulation_multiplier":float(run_rules.get("reward_multiplier",1)),"last_recovery_distance":last_recovery_distance,"stop_index":stop_index,"run_rules":run_rules,"quick_config":quick_config}
	snap.component_wear=truck.component_wear.duplicate()
	snap.road_id=int(truck.road_id); snap.service_count=service.count
	if _is_mission(): snap.job=created_job.duplicate(true); snap.contract_idx=-1; snap.first_bill=first_bill.duplicate(true)
	snap.heat=truck.heat.duplicate(); snap.event_done=happenings.done; snap.event_known=happenings.known; snap.drama=drama.snapshot(); snap.race=race.snapshot()
	if cargo_manifest.original>0:snap.cargo_manifest=cargo_manifest.snapshot()
	return snap

func _save_journey(slot: int = -1, notify: bool = true, overwrite: bool = false) -> bool:
	var snap: Dictionary = _snapshot()
	if snap.is_empty():
		if notify: _feedback("No trip to save")
		return false
	if slot < 0: slot = journey_slot
	var existing: Dictionary = journeys.load_snapshot(slot)
	# A manual save must not silently overwrite another active journey.
	if not overwrite and not existing.is_empty() and str(existing.get("journey_id","")) != journey_id and not economy.has_completed_journey(str(existing.get("journey_id",""))):
		if notify: _feedback("Slot is not empty")
		return false
	var ok: bool = journeys.save_snapshot(snap,slot) == OK
	if ok: journey_slot = slot; autosave_timer = 0.0
	if notify:
		if is_settings_open and settings_ui.has_method("update_context"):
			settings_ui.update_context({"in_game":true,"slots":journeys.slot_info(),"current_slot":journey_slot,"storage_bytes":_storage_bytes()})
		_feedback("Saved in slot %d" % (slot+1) if ok else "Could not save")
	return ok

func _autosave_now() -> void:
	if bool(settings_values.get("autosave",true)): _save_journey(journey_slot,false)

func _load_journey(slot: int = -1) -> void:
	if slot < 0: slot = _valid_slot()
	if slot < 0: _feedback("No saved trip"); return
	var snap: Dictionary = journeys.load_snapshot(slot)
	if snap.is_empty() or economy.has_completed_journey(str(snap.get("journey_id",""))): _feedback("This trip cannot be loaded"); return
	var ti := int(snap.truck_id)
	if snap.has("job") or _is_mission(): created_job = snap.get("job",{}).duplicate(true)
	if ti < 0 or ti >= economy.owned.size() or not economy.owned[ti] or float(snap.cargo_kg)>float(economy.capacity(ti)): _feedback("You no longer own this truck"); return
	journey_slot = slot; journey_id = str(snap.journey_id)
	run_rules = snap.run_rules.duplicate(true)
	# Never silently restore legacy auto-steering. The current explicit setting wins.
	var resume_assist: bool = bool(settings_values.get("steering_assist",false)) and int(run_rules.get("difficulty",1)) != 3
	_set_journey_assist(resume_assist)
	quick_config = snap.get("quick_config",{}).duplicate(true)
	var phase: String = str(snap.phase)
	if phase == "quick_drive": phase = "quick"
	if phase != "quick": economy.selected_truck = ti; economy.selected_contract = maxi(0,int(snap.contract_idx)) if int(snap.contract_idx) >= 0 else economy.selected_contract
	_set_region(int(snap.get("region_id",0)),created_job if snap.has("job") else {})
	destination = float(snap.get("destination",world.total_length))
	_build_minimap()
	truck.setup(world,ti,economy.upgrade_stats(ti),float(snap.cargo_kg))
	_begin_drive(phase,float(snap.distance_m),int(snap.get("road_id",0)))
	truck.fuel = float(snap.fuel); truck.damage = float(snap.damage); truck.cargo_condition = float(snap.cargo_condition)
	truck.wear_state(snap.get("component_wear",{}) if truck.wear_enabled else {})
	truck.heat=truck.Heat.valid(snap.get("heat",{}),int(world.region_id))
	if phase!="quick" and truck.wear_enabled:
		var persistent: Dictionary=economy.truck_catalog()[ti].get("wear",{})
		for key in persistent:truck.component_wear[key]=maxf(float(truck.component_wear.get(key,0.0)),float(persistent[key]))
	cargo_manifest=CargoLedger.new()
	var saved_manifest: Dictionary=snap.get("cargo_manifest",{})
	if not saved_manifest.is_empty():
		cargo_manifest.restore(saved_manifest)
	elif float(snap.cargo_kg)>0.0:
		var cargo_name: String=str(quick_config.get("cargo_type","Food supplies")) if phase=="quick" else str(_job().cargo)
		cargo_manifest.setup(cargo_name,float(snap.cargo_kg),float(snap.cargo_condition))
	if cargo_manifest.original>0:
		_show_cargo()
	if phase != "quick" and bool(run_rules.get("vehicle_damage",true)): truck.damage = maxf(truck.damage,float(economy.truck_catalog()[ti].get("damage",0.0)))
	last_recovery_distance = float(snap.get("last_recovery_distance",0.0))
	# Resume stationary at the saved station: avoids spawning with stale motion/contact state.
	truck.lateral_m = float(snap.get("lateral_m",0))
	var saved_branch: int = int(snap.get("branch_id",0))
	var branch: Dictionary = world.branch_info(float(snap.distance_m)) if int(truck.road_id)==0 else {}
	if saved_branch>0 and int(branch.get("branch_id",0))==saved_branch: truck.restore_branch(saved_branch)
	var saved_pose: Dictionary = _road().pose(float(snap.distance_m),int(truck.branch_id))
	# A trip saved on a strip beside the road goes on there; nothing starts inside a wall.
	var free: Vector2 = _road().edge_limits(float(snap.distance_m)) if int(truck.branch_id)==0 else Vector2(-0.5,0.5)*(float(saved_pose.width)+1.0)
	truck.lateral_m = clampf(truck.lateral_m,free.x+truck.get_vehicle_width()*0.5+0.1,free.y-truck.get_vehicle_width()*0.5-0.1)
	truck.heading_error = wrapf(float(snap.get("heading_error",0.0)),-PI,PI)
	truck.settle(saved_pose)
	truck.rolled_over = bool(snap.get("rolled_over",false))
	happenings.done = bool(snap.get("event_done",false)); happenings.known = bool(snap.get("event_known",false)); drama.restore(snap.get("drama")); race.restore(snap.get("race"))
	elapsed = float(snap.elapsed); active_time = float(snap.get("active_time",elapsed))
	camera_mode = clampi(int(snap.get("camera_mode",0)),0,4)
	headlights = bool(snap.get("headlights",false)); truck.set_headlights(headlights)
	if phase != "quick":
		_plan_stops(); stop_index = clampi(int(snap.get("stop_index",0)),0,stops.size()-1)
		first_bill = snap.get("first_bill",{}).duplicate(true)
		_show_stop()
	else: _set_checkpoint(-1.0,false)
	service.resume(int(snap.get("service_count",0)))
	_update_camera(1.0,true); _update_dashboard()

func _remove_journey_copies(id: String) -> void:
	if id.is_empty(): return
	for slot in range(3):
		var snap: Dictionary = journeys.load_snapshot(slot)
		if str(snap.get("journey_id","")) == id: journeys.delete_slot(slot)

func _feedback(value: String) -> void:
	if is_settings_open and settings_ui.has_method("show_feedback"): settings_ui.call("show_feedback",value)
	elif front.has_method("show_feedback"): front.show_feedback(value)
	else: _notify(value)

func _menu_request(action: String, payload: Dictionary) -> void:
	var index := int(payload.get("index",economy.selected_truck))
	# The garage and the job list belong to the depot. They can't change a trip that is running.
	if action in DEPOT_ACTIONS and delivery_phase in ["pickup","drive","quick"]: _feedback("Finish or leave this trip first."); return
	match action:
		"back": _go_back()
		"set_graphics": _set_graphics(str(payload.get("key","")),payload.get("value",0))
		"navigate": _open_page(str(payload.get("page","home")))
		"continue": _load_journey(int(payload.get("slot",-1)))
		"new_game":
			if bool(payload.get("confirmed",false)): _reset_career()
		"quick_start": _start_quick(payload)
		"start_loading": _start_loading()
		"map_region":
			if delivery_phase == "menu": _set_region(index); _open_page("map")
		"start_contract":
			economy.selected_contract = clampi(int(payload.get("index",economy.selected_contract)),0,EconomyScript.CONTRACTS.size()-1)
			_start_contract(payload)
		"select_contract": _select_contract(index)
		"select_offer":
			if delivery_phase == "menu": chosen_offer = clampi(int(payload.get("index",0)),0,2); _open_page(menu_page)
		"new_offers":
			if delivery_phase == "menu": _fill_offers(menu_page == "quick_missions",true); _open_page(menu_page)
		"start_offer":
			var list: Array[Dictionary] = quick_offers if bool(payload.get("quick",false)) else offers
			var at: int = int(payload.get("index",chosen_offer))
			if delivery_phase == "menu" and at >= 0 and at < list.size(): _start_contract({"job":list[at],"replace_oldest":payload.get("replace_oldest",false)})
		"buy_body":
			if delivery_phase == "menu" and economy.buy_body(index,str(payload.get("body",""))): _preview_truck(index); _open_page(menu_page)
			else: _feedback("Not enough coins")
		"hire_driver":
			var no: String = Company.refuse(economy,index,int(payload.get("skill",0)))
			if no.is_empty() and journeys.slot_info().any(func(s: Dictionary) -> bool: return bool(s.valid) and int(s.truck_id) == index): no = "This truck is on a saved trip. Finish that trip first."
			if not no.is_empty(): _feedback(no)
			elif delivery_phase == "menu" and Company.hire(economy,index,int(payload.get("skill",0)),_driver_rng): _feedback(Kit.t("%s starts work.") % str(economy.drivers[index].name)); _open_page(menu_page)
		"dismiss_driver":
			if delivery_phase == "menu" and Company.dismiss(economy,index): _open_page(menu_page)
		"extra":
			if economy.fit_extra(index,str(payload.get("part","")),str(payload.get("id",""))):
				if delivery_phase == "menu": _preview_truck(index)
				if str(payload.part) == "horn": sounds.blow(index,economy.extra(index,"horn"),settings_values)
				_open_page(menu_page)
			else: _feedback("Not enough coins")
		"fit_body":
			if delivery_phase == "menu" and economy.fit_body(index,str(payload.get("body",""))): _preview_truck(index); _open_page(menu_page)
		"difficulty":
			if delivery_phase == "menu":
				settings.set_values({"difficulty":clampi(int(payload.get("index",1)),0,3)}); settings.save_settings(); _apply_settings(settings.values); _open_page(menu_page)
		"select_truck": _select_truck(index)
		"preview_truck":
			if delivery_phase == "menu" and index>=0 and index<economy.owned.size(): _preview_truck(index)
		"buy_truck": _buy_truck(index)
		"sell_truck":
			if _truck_has_saved_journey(index): _feedback("A saved trip uses this truck. Finish or delete it first.")
			elif economy.sell(index): _preview_truck(economy.selected_truck); _open_page(menu_page)
			else: _feedback("This truck cannot be sold.")
		"upgrade_component":
			if economy.upgrade_component(index,str(payload.get("component","engine"))): _preview_truck(index); _open_page(menu_page)
			else: _feedback("Not enough coins")
		"color_truck":
			if economy.set_color(index,str(payload.get("color",""))): _preview_truck(index); _open_page(menu_page)
		"secure_cargo":
			if _can_secure() and CargoLedger.SECURING.has(str(payload.get("method",""))):
				cargo_work.clear()
				cargo_manifest.secure_with(str(payload.method))
				_show_cargo()
				_autosave_now();_open_page(menu_page);_feedback("Cargo held with: "+cargo_manifest.securement.capitalize())
			else:_feedback("Stop at the pickup first.")
		"cargo_work":
			if _cargo_work_allowed(str(payload.get("kind",""))):
				_resume(); _start_cargo_work(str(payload.kind))
			else:_feedback("Stop the truck to work on the load.")
		"repair_component":
			if delivery_phase=="menu" and economy.repair_component(index,str(payload.get("component",""))): _preview_truck(index);_open_page(menu_page)
			else:_feedback("Not enough coins")
		"repair_truck":
			if economy.repair(index): _preview_truck(index); _open_page(menu_page)
			else: _feedback("Not enough coins")
		"settings": _open_settings()
		"resume": _resume()
		"restart_delivery": _restart()
		"save_journey": _save_journey(int(payload.get("slot",-1)))
		"recover": _recover(); _resume()
		"call_help": _call_help()
		"tow": _tow()
		"service_guide":
			service.lead(service.goal.is_empty()); _resume()
			_notify("The way to the service centre is on the small map." if not service.goal.is_empty() else "Back to your own way.",3.5)
		"service_toggle","service_all","service_start","service_skip","service_leave":
			if service.press(action,payload): _open_page("service")
		"extra_done": _extra_done(str(payload.get("place","")))
		"fill_tank":
			if delivery_phase == "menu" and economy.owned[index]: economy.buy_fuel(index,float(economy.truck_fuel[index])); _open_page(menu_page)
		"abandon": _record_abandoned_condition(); _remove_journey_copies(journey_id); _return_to_menu()
		"main_menu":
			if delivery_phase in ["pickup","drive","quick"]: _save_journey(journey_slot,false)
			_return_to_menu()
		"next_contract": _return_to_menu("contracts")
		"garage": _return_to_menu("garage")
		"exit":
			_autosave_now()
			get_tree().quit()
		_: unhandled_actions.append(action); push_error("Menu action has no handler: "+action)

## Only in the tester's build. The own career and its trips are not touched.
func _set_test_money(yes: bool) -> void:
	if yes and not TestTools.on(): return
	if yes == test_money: return
	test_money = yes; TestTools.want_money(yes)
	economy.use_test_career(yes,TestTools.MONEY)
	journeys.prefix = journeys.PREFIX+"test_" if yes else journeys.PREFIX
	offers.clear(); quick_offers.clear()

func _may_have_extra() -> bool:
	# Never while driving: only in the menu, after a delivery, or stopped with the help page open.
	return ExtraCoins.available() and (delivery_phase in ["menu","complete"] or (paused and menu_page == "help_call"))

## The player watched to the end (or a pack was bought). place: delivery, garage, fuel or a pack.
func _extra_done(place: String) -> void:
	if not _may_have_extra(): return
	match place:
		"delivery":
			if delivery_phase == "complete" and _delivery_gift > 0:
				var gift: int = _delivery_gift; _delivery_gift = 0; economy.add_extra(gift); front.extra_paid(gift,economy.coins)
		"garage":
			if delivery_phase == "menu" and _garage_gift: _garage_gift = false; economy.add_extra(ExtraCoins.worth("garage")); _open_page(menu_page)
		"fuel":
			if menu_page == "help_call": _call_help(true)
		_:
			if delivery_phase == "menu" and ExtraCoins.pack(place) > 0: economy.add_extra(ExtraCoins.pack(place)); _open_page(menu_page)

func _truck_has_saved_journey(index: int) -> bool:
	for slot in range(3):
		var snap: Dictionary = journeys.load_snapshot(slot)
		if int(snap.get("truck_id",-1))==index and not economy.has_completed_journey(str(snap.get("journey_id",""))): return true
	return false

func _reset_career() -> void:
	for slot in range(3): journeys.delete_slot(slot)
	economy.reset_career()
	_return_to_menu("contracts")

func _ask_for_service(delta: float) -> void:
	# Each part speaks up once when it reaches its service or replacement point.
	_service_timer -= delta
	if _service_timer > 0.0 or not truck.wear_enabled: return
	_service_timer = 1.0
	# The whole truck speaks up well before it stops: at 50, 75 and 90 % damage.
	var worn: int = 0
	for step: float in [50.0,75.0,90.0]: worn += int(float(truck.damage)>=step)
	if worn>_damage_told and bool(settings_values.get("driving_warnings",true)):
		_notify("Truck damaged %d%% • %s" % [roundi(float(truck.damage)),["repair it after this trip","drive to a service centre","it stops soon, repair now"][worn-1]],5.0); _damage_told = worn; return
	_damage_told = worn
	for key: String in truck.WEAR_COMPONENTS:
		var now: String = PartCare.state(float(truck.component_wear.get(key,0.0)))
		if now == str(_service_states.get(key,"good")): continue
		_service_states[key] = now
		if now == "good" or not bool(settings_values.get("driving_warnings",true)): continue
		_notify("%s · %s" % [PartCare.part_name(key),"Service due" if now == "service" else "Worn out, replace it"],4.5)
		return # one message at a time; the next part waits a second

## A deleted trip leaves its dents and worn parts on the truck, like a trip given up on the road.
func _delete_trip(slot: int) -> void:
	var snap: Dictionary = journeys.load_snapshot(slot)
	if str(snap.get("phase","")) in ["pickup","drive"] and not economy.has_completed_journey(str(snap.get("journey_id",""))) and bool(snap.get("run_rules",{}).get("vehicle_damage",true)):
		economy.record_condition(int(snap.get("truck_id",-1)),float(snap.get("damage",0.0)))
		economy.record_component_wear(int(snap.get("truck_id",-1)),snap.get("component_wear",{}))
	journeys.delete_slot(slot)

func _record_abandoned_condition() -> void:
	if delivery_phase in ["pickup","drive"] and bool(run_rules.get("fuel_sim",true)): economy.record_fuel(truck.model_id,truck.fuel); economy.save_progress()
	if delivery_phase in ["pickup","drive"] and bool(run_rules.get("vehicle_damage",true)):
		economy.record_condition(truck.model_id,truck.damage)
		economy.record_component_wear(truck.model_id,truck.component_wear,truck.dirt)
	# Given up because it stood still: it is brought home able to start again, not mended.
	if delivery_phase in ["pickup","drive"]:
		var i: int = truck.model_id
		economy.truck_damage[i] = minf(float(economy.truck_damage[i]),90.0); economy.truck_fuel[i] = maxf(float(economy.truck_fuel[i]),TripRules.HELP_FUEL if float(truck.fuel)<=0.0 else 0.0); economy.save_progress()

func _restart() -> void:
	_record_abandoned_condition()
	var was_quick: bool = delivery_phase == "quick"
	var config: Dictionary = quick_config.duplicate(true)
	_remove_journey_copies(journey_id)
	_return_to_menu()
	if was_quick: _start_quick(config)
	else: _start_contract()

func _open_settings(category: String = "") -> void:
	# Help and About open from settings, so they are never the way out of it.
	if not menu_page in ["help","credits","privacy"]: settings_return_page = menu_page
	is_settings_open = true
	ui.suspend_input()
	front.hide_menu()
	_show_settings_screen()
	if not category.is_empty(): settings_ui._select_category(category)

func _show_settings_screen() -> void:
	settings_ui.show_settings(settings,{"in_game":delivery_phase in ["pickup","drive","quick"],"slots":journeys.slot_info(),"current_slot":journey_slot,"storage_bytes":_storage_bytes()})

func _refresh_storage() -> void:
	settings_ui.update_context({"in_game":delivery_phase in ["pickup","drive","quick"],"slots":journeys.slot_info(),"current_slot":journey_slot,"storage_bytes":_storage_bytes()})

func _storage_bytes() -> int:
	var total: int = 0
	var dir := DirAccess.open("user://")
	if dir:
		for filename in dir.get_files():
			if filename.begins_with("mountain_"):
				var f := FileAccess.open("user://"+filename,FileAccess.READ)
				if f: total += f.get_length()
	return total

## Saves valid settings and uses them at once, also in the middle of a trip.
func _save_and_apply(changes: Dictionary) -> bool:
	var old: Dictionary = settings.values.duplicate(true)
	if not settings.set_values(changes): return false
	if settings.risky_changed(settings.values,old):
		settings.begin_trial(old)
		_graphics_trial = 12.0
	settings.save_settings()
	_apply_settings(settings.values)
	return true

func _set_graphics(key: String, value: Variant) -> void:
	if key not in ["preset","shadows","battery_saver","auto_optimize"]: return
	_save_and_apply(settings.preset_values(int(value)) if key == "preset" else {key:bool(value)})
	_open_page("graphics")

func _settings_request(action: String,payload: Dictionary) -> void:
	var slot: int = clampi(int(payload.get("slot",journey_slot)),0,2)
	match action:
		"apply":
			if not _save_and_apply(payload.get("values",{})): _feedback("Could not save")
		"back":
			settings_ui.hide_settings(); is_settings_open = false
			_apply_settings(settings.values)
			_open_page(settings_return_page)
		"save_journey": _save_journey(slot,true,bool(payload.get("overwrite",false)))
		"load_journey": _load_journey(slot)
		"delete_journey": _delete_trip(slot); _refresh_storage(); _feedback("Trip deleted")
		"export_slot": _feedback("Backup made" if journeys.export_slot(slot)==OK else "No trip here")
		"import_slot":
			if journeys.has_valid(slot) and not bool(payload.get("overwrite",false)): _feedback("Slot is not empty")
			else:
				var imported: bool = journeys.import_slot(slot)==OK
				_refresh_storage(); _feedback("Backup restored" if imported else "No backup for this slot")
		"copy_code":
			var code: String = journeys.trip_code(slot)
			if not code.is_empty(): DisplayServer.clipboard_set(code)
			last_trip_code = code
			_feedback("Code copied" if not code.is_empty() else "No trip here")
		"paste_code":
			var pasted: String = str(payload.get("code",DisplayServer.clipboard_get()))
			if journeys.has_valid(slot) and not bool(payload.get("overwrite",false)): _feedback("Slot is not empty")
			else:
				var fits: bool = journeys.load_trip_code(pasted,slot) == OK
				_refresh_storage()
				_feedback("Trip added" if fits else "Not a trip code")
		"reset_career": _reset_career()
		"test_money":
			if delivery_phase == "menu": _set_test_money(bool(payload.get("on",false))); _preview_truck(economy.selected_truck)
			_feedback("Test money is on." if test_money else "Your own career is back.") if delivery_phase == "menu" else _feedback("Finish or leave this trip first.")
		"choose_songs": _choose_songs()
		"remove_songs": OwnMusic.remove_all(); sounds.choose_music(int(settings_values.get("music_source",0))); settings_ui.refresh(); _feedback("Your songs were removed from the game.")
		"help","credits","privacy":
			settings_ui.hide_settings(); is_settings_open=false; _open_page(action)
		"exit": _menu_request("exit",{})
		_: unhandled_actions.append(action); push_error("Settings action has no handler: "+action)

## The phone's own file window; the songs are copied into the game.
func _choose_songs() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		_feedback("This device cannot open a file window. Use the music app instead."); return
	DisplayServer.file_dialog_show("Choose songs","","",false,DisplayServer.FILE_DIALOG_MODE_OPEN_FILES,PackedStringArray(["*.mp3,*.ogg,*.wav;Songs;audio/*"]),_songs_chosen)

func _songs_chosen(chosen: bool, paths: PackedStringArray, _filter: int = 0) -> void:
	if not chosen: return
	var added: int = OwnMusic.add(paths)
	sounds.choose_music(int(settings_values.get("music_source",0))); settings_ui.refresh()
	_feedback("%d songs added." % added if added > 0 else "These files cannot be played.")

func _set_checkpoint(s: float, pickup: bool) -> void:
	_dock_goods.clear()
	if is_instance_valid(checkpoint):
		checkpoint.queue_free()
		checkpoint = null
	if s < 0.0: return
	var spot: Dictionary = _target_spot()
	if _is_mission():
		if int(spot.region) != int(world.region_id): return
		var goods: String = str(_job().back.cargo) if _job().has("back") and stop_index > 0 else str(_job().cargo)
		checkpoint = DockView.new(); add_child(checkpoint)
		checkpoint.setup(world.road(int(spot.road)),spot,pickup,goods,CargoLedger.TANKS.has(goods) and Trucks.is_tank(str(truck.body)))
		return
	checkpoint = Node3D.new()
	checkpoint.name = "DeliveryCheckpoint"
	add_child(checkpoint)
	var p: Dictionary = world.pose(clampf(s,0.0,float(world.total_length)))
	var pos: Vector3 = p.position
	var forward: Vector3 = p.forward
	var right: Vector3 = p.right
	checkpoint.position = pos + Vector3.UP * 0.1
	var flat := Vector3(forward.x,0.0,forward.z).normalized()
	if flat.length() > 0.1: checkpoint.look_at(checkpoint.position+forward,Vector3.UP)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20,0.86,0.53,0.62) if pickup else Color(0.97,0.69,0.20,0.70)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pad := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(p.width)*0.85,11.0)
	pad.mesh = plane
	pad.material_override = material
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.position.y = 0.04
	checkpoint.add_child(pad)
	var label := Label3D.new()
	label.text = Kit.t("CARGO PICKUP" if pickup else "DELIVERY ZONE")
	label.position = Vector3(0,4,0)
	label.pixel_size = 0.02
	label.font_size = 42
	label.outline_size = 8
	label.modulate = Color("b2ffcf") if pickup else Color("ffdf8d")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	checkpoint.add_child(label)
	# Small original low-poly service stations and worker at each active endpoint.
	var shelter_mat:=StandardMaterial3D.new();shelter_mat.albedo_color=Color("#786c52")
	var roof_mat:=StandardMaterial3D.new();roof_mat.albedo_color=Color("#404a42")
	var worker_mat:=StandardMaterial3D.new();worker_mat.albedo_color=Color("#d2a456")
	var head_mat:=StandardMaterial3D.new();head_mat.albedo_color=Color("#a67c5a")
	var side: float=float(p.width)*0.5+2.2
	_checkpoint_box(Vector3(side,1.1,0),Vector3(3.8,2.2,4.5),shelter_mat)
	_checkpoint_box(Vector3(side,2.5,0),Vector3(4.1,0.5,4.9),roof_mat)
	_checkpoint_box(Vector3(side-1.9,0.7,1.0),Vector3(0.5,1.25,0.45),worker_mat)
	_checkpoint_box(Vector3(side-1.9,1.52,1.0),Vector3(0.32,0.36,0.31),head_mat)
	var agent:=Label3D.new();agent.text=Kit.t("LOADING AGENT" if pickup else "RECEIVING AGENT")
	agent.position=Vector3(side-1.9,2.05,1.0);agent.font_size=28;agent.pixel_size=0.012;agent.billboard=BaseMaterial3D.BILLBOARD_ENABLED;checkpoint.add_child(agent)

	var goods_mat:=StandardMaterial3D.new();goods_mat.albedo_color=Color("#9a7447")
	for i in 8:
		_checkpoint_box(Vector3(side-1.75,0.35+float(i/4)*0.62,-0.9-float(i%4)*0.72),Vector3(0.66,0.58,0.62),goods_mat)
		_dock_goods.append(checkpoint.get_child(checkpoint.get_child_count()-1))
	_show_dock_goods(0.0 if pickup else 1.0)

func _checkpoint_box(pos: Vector3,size: Vector3,mat: Material) -> void:
	var mesh:=BoxMesh.new();mesh.size=size
	var obj:=MeshInstance3D.new();obj.mesh=mesh;obj.position=pos;obj.material_override=mat
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;checkpoint.add_child(obj)

func _can_secure() -> bool:
	return delivery_phase=="drive" and cargo_manifest.original>0 and _at_loading() and absf(float(truck.speed_mps))<1.0

func _at_loading() -> bool:
	if not _is_mission(): return float(truck.distance_m)<15.0
	return int(truck.road_id)==int(created_job.start.road) and int(world.region_id)==int(created_job.start.region) and absf(float(truck.distance_m)-float(created_job.start.s))<30.0

## The load's look and its pull on the truck follow the ledger.
func _show_cargo() -> void:
	cargo_manifest.tank_kg=float(truck.get_capacity())
	var tension: float=cargo_manifest.tension if CargoLedger.STRETCH.has(cargo_manifest.securement) else 1.0
	truck.set_cargo_look({"held":cargo_manifest.securement,"covered":cargo_manifest.covered,"tank":cargo_manifest.is_tank(),"cargo":cargo_manifest.cargo_type,"tension":snappedf(tension,0.1)},cargo_manifest.height_offset())
	truck.set_cargo_shift(cargo_manifest.shift,cargo_manifest.shift_long)

func _can_work_on_cargo() -> bool:
	return delivery_phase in ["drive","quick"] and cargo_manifest.remaining()>0 and absf(float(truck.speed_mps))<0.5 and not bool(truck.rolled_over) and bool(run_rules.get("cargo_damage",true))

func _cargo_work_allowed(kind: String) -> bool:
	if not cargo_work.is_empty() or not _can_work_on_cargo(): return false
	match kind:
		"tighten": return cargo_manifest.can_tighten()
		"cover": return cargo_manifest.can_cover() and not cargo_manifest.covered
		"uncover": return cargo_manifest.can_cover() and cargo_manifest.covered
	return false

## The one thing the load needs now, for the action button. Empty when it is fine.
func _cargo_need() -> String:
	if not cargo_work.is_empty() or not _can_work_on_cargo(): return ""
	if delivery_phase=="drive" and _dock_block() in ["","side","crooked"]: return ""
	if float(WeatherScript.SOAK[int(weather.target)])>0.0 and cargo_manifest.rain_harm()>0.0 and _cargo_work_allowed("cover"): return "cover"
	return "tighten" if cargo_manifest.needs_tightening() else ""

func _start_cargo_work(kind: String) -> void:
	var seconds: float=4.0
	if kind=="tighten": seconds=5.0 if cargo_manifest.offset().length()>0.05 else 3.0
	cargo_work={"kind":kind,"left":seconds}
	_notify("Tightening the load. Stay stopped." if kind=="tighten" else ("Covering the load. Stay stopped." if kind=="cover" else "Taking the cover off. Stay stopped."),seconds)
	_update_dashboard()

func _step_cargo_work(delta: float) -> void:
	if cargo_work.is_empty(): return
	if not _can_work_on_cargo():
		cargo_work.clear(); _notify("The truck moved, so the work stopped."); return
	cargo_work.left=float(cargo_work.left)-delta
	if float(cargo_work.left)>0.0: return
	var kind: String=str(cargo_work.kind)
	cargo_work.clear()
	if kind=="tighten":
		cargo_manifest.tighten(); _cargo_told.erase("loose")
		if _fresh_load: cargo_manifest.tightened=0
		_notify("The load is tied down. Drive safely." if _fresh_load else "The load is tight again."); _fresh_load=false
	else:
		cargo_manifest.covered=kind=="cover"; _cargo_told.erase("wet")
		_notify("The load is covered." if cargo_manifest.covered else "The cover is off.")
	_show_cargo(); _autosave_now(); _update_dashboard()

## Says each problem once, until it is fixed.
func _cargo_advice() -> void:
	if _fresh_load and absf(float(truck.speed_mps))>2.0: _fresh_load=false; _cargo_told.erase("loose")
	if message_timer>0.0 or bool(truck.rolled_over) or not cargo_work.is_empty() or not bool(settings_values.get("driving_warnings",true)) or not bool(run_rules.get("cargo_damage",true)): return
	if CargoLedger.STRETCH.has(cargo_manifest.securement) and cargo_manifest.tension<CargoLedger.LOOSE and not _cargo_told.has("loose"):
		_cargo_told.loose=true; _notify("The load is loose. Stop and tighten it.",4.0)
	elif cargo_manifest.soak>0.03 and not cargo_manifest.covered and float(weather.soaking)>0.05 and cargo_manifest.can_cover() and not _cargo_told.has("wet"):
		_cargo_told.wet=true; _notify("Rain is wetting the load. Stop and cover it.",4.0)

func _action() -> void:
	if paused: return
	if service.again(): return
	if delivery_phase in ["drive","quick"] and absf(float(truck.speed_mps))<1.0 and not bool(truck.rolled_over) and cargo_manifest.can_recover(float(truck.distance_m),_lane()):
		var count: int=cargo_manifest.recover(float(truck.distance_m),_lane())
		truck.set_cargo(cargo_manifest.loaded_mass());truck.cargo_condition=cargo_manifest.quality()
		_notify("Picked up %d damaged items"%count);_autosave_now();_update_dashboard();return
	if delivery_phase in ["drive","quick"] and truck.has_method("choose_detour") and bool(truck.call("choose_detour")):
		_notify("Bypass chosen. Drive slowly through the junction."); return
	if not cargo_work.is_empty(): return
	var need: String=_cargo_need()
	if not need.is_empty():
		_start_cargo_work(need); return
	if dock.busy(): dock.skip(); return
	if happenings.can_help(truck): happenings.help(); _notify("Helping the driver. Stay stopped.",3.0); return
	if _at_pump() and _dock_block() in ["away","moving"]:
		filling = 4.0; _notify("Filling up. Stay stopped.",4.0); return
	if _can_turn_round(): _turn_round(); return
	if delivery_phase == "pickup":
		var block: String = _dock_block()
		if not block.is_empty(): _notify(_dock_reason(block)); return
		paused = true
		if is_instance_valid(cockpit): cockpit.set_active(false)
		ui.suspend_input(); ui.visible = false
		_open_page("load_plan")
		return
	elif delivery_phase == "drive":
		var block: String = _dock_block()
		if not block.is_empty(): _notify(_dock_reason(block))
		else:
			if str(_stop().action) != "deliver":
				dock.begin("load",mini(int(_stop().items),cargo_manifest.pending),float(_stop().items)*cargo_manifest.unit_mass); _dock_items_shown = -1
				_notify("Loading. Stay stopped.",3.0)
			else:
				dock.begin("inspect",cargo_manifest.remaining(),cargo_manifest.loaded_mass())
				_notify("The receiver checks the load. Stay stopped.",Dock.INSPECT_SECONDS)
	elif delivery_phase == "quick":
		_toggle_pause()
	elif delivery_phase == "complete":
		_return_to_menu()
	_update_dashboard()

# --- Loading and unloading ---------------------------------------------------

func _dock_block() -> String:
	var spot: Dictionary = _target_spot()
	if int(spot.road) != int(truck.road_id) or int(spot.region) != int(world.region_id): return "rolled" if bool(truck.rolled_over) else "away"
	# A mission's yard lies beside the road: anywhere in it is fine.
	var yard: float = float(spot.side)*(float(_road().pose(float(spot.s)).width)*0.5+Beside.YARD_DEPTH) if float(spot.side) != 0.0 else 0.0
	return Dock.blocked(float(truck.distance_m),float(spot.s),float(truck.lateral_m),float(truck.speed_mps),float(truck.heading_error),int(truck.branch_id),bool(truck.rolled_over),yard)

func _dock_reason(block: String) -> String:
	match block:
		"moving": return "Stop the truck fully first."
		"side": return "Park nearer the middle of the zone." if not _is_mission() else "Drive into the yard beside the road."
		"crooked": return "Park straight along the road."
		"rolled": return "The truck rolled over! Press Recover."
	return "Stop at the green pickup zone." if delivery_phase == "pickup" else ("Reach the next stop first." if stops.size()>1 else "Reach the delivery zone first.")

## What the driver sees before loading: goods, weight and what the road allows.
func _load_plan() -> Dictionary:
	var c: Dictionary = _job()
	var ledger := CargoLedger.new()
	ledger.setup(str(c.cargo),float(c.cargo_kg))
	var gross: float = Fleet.empty_mass(int(truck.model_id))+ledger.loaded_mass()
	var weak: int = 0
	for bridge: Dictionary in world.bridges():
		if (float(bridge.start) < destination if not _is_mission() else _way_meets(bridge)) and float(bridge.max_mass_kg) < gross: weak += 1
	return {"name":str(c.name),"cargo":str(c.cargo),"items":ledger.original,"kg":roundi(ledger.loaded_mass()),"capacity":roundi(float(truck.get_capacity())),"gross":roundi(gross),"held":ledger.securement,"fragile":ledger.is_fragile(),"keep_dry":ledger.rain_harm() > 0.3 and ledger.can_cover(),"distance":destination if not _is_mission() else float(c.distance),"tank":ledger.is_tank(),"limit":TripRules.time_limit(c),"pay":int(c.reward),"weak_bridges":weak,"stops":Dock.stops(c,ledger.original).size() if not _is_mission() else stops.size()}

## True when this mission drives over a weight-limited bridge of the main road.
func _way_meets(bridge: Dictionary) -> bool:
	for part: Dictionary in Missions.ways(created_job):
		if int(part.region) != int(world.region_id): continue
		for leg: Dictionary in part.way.legs:
			if int(leg.road) == 0 and minf(float(leg.from),float(leg.to)) < float(bridge.end) and maxf(float(leg.from),float(leg.to)) > float(bridge.start): return true
	return false

func _start_loading() -> void:
	if delivery_phase != "pickup" or dock.busy(): return
	if paused: _resume()
	var block: String = _dock_block()
	if not block.is_empty(): _notify(_dock_reason(block)); return
	var plan: Dictionary = _load_plan()
	dock.begin("load",int(plan.items),float(plan.kg)); _dock_items_shown = -1
	_notify("Loading. Stay stopped.",3.0)
	_update_dashboard()

func _step_dock(delta: float) -> void:
	if not dock.busy(): return
	if not delivery_phase in ["pickup","drive"]: dock.cancel(); return
	if not _dock_block().is_empty():
		var loading: bool = dock.kind == "load"
		dock.cancel()
		truck.set_cargo(_owned_cargo_kg()); _show_dock_goods(0.0 if loading else 1.0)
		_notify("The truck moved, so loading stopped." if loading else "The truck moved, so unloading stopped.")
		return
	var kind: String = dock.kind
	var aboard: float = _owned_cargo_kg()
	var unit: float = float(_load_plan().kg)/float(maxi(1,dock.items)) if delivery_phase == "pickup" else cargo_manifest.unit_mass
	var finished: String = dock.step(delta)
	if kind in ["load","unload"] and dock.moved()*8/maxi(1,dock.items) != _dock_items_shown:
		# The load on the truck and the pile beside it change in eight steps.
		_dock_items_shown = dock.moved()*8/maxi(1,dock.items)
		truck.set_cargo(aboard+unit*float(dock.moved())*(1.0 if kind == "load" else -1.0))
		_show_dock_goods(dock.share() if kind == "load" else 1.0-dock.share())
	match finished:
		"load":
			if delivery_phase == "pickup": _loading_done()
			else: _collected()
		"inspect":
			var count: int = _hand_over_count()
			dock.begin("unload",count,float(count)*cargo_manifest.unit_mass); _dock_items_shown = -1
			_notify("Receiver: %d good, %d damaged, %d missing or ruined. Unloading." % [cargo_manifest.good,cargo_manifest.partial,cargo_manifest.lost+cargo_manifest.ruined],dock.total)
		"unload": _hand_over()

func _loading_done() -> void:
	var c: Dictionary = _job()
	cargo_manifest.setup(str(c.cargo),float(c.cargo_kg))
	truck.set_cargo(cargo_manifest.loaded_mass())
	delivery_phase = "drive"
	_show_stop()
	# Goods come aboard untied. Whoever drives off like that has a loose load.
	if bool(run_rules.get("cargo_damage",true)) and CargoLedger.STRETCH.has(cargo_manifest.securement):
		cargo_manifest.tension = 0.4; _fresh_load = true; _cargo_told.loose = true
	_show_cargo()
	var loaded: Array = [cargo_manifest.original,roundi(cargo_manifest.loaded_mass())]
	if _fresh_load: _notify("Loaded %d items, %d kg. Tie the load down before you leave." % loaded,5.0)
	else: _notify("Loaded %d items, %d kg. Now follow the road." % loaded,5.0)
	if _fresh_load and bool(settings_values.get("auto_tie",false)): _start_cargo_work("tighten")
	_autosave_now(); _update_dashboard()

## Everything that is left goes to the last receiver.
func _hand_over_count() -> int:
	return cargo_manifest.remaining() if stop_index >= stops.size()-1 or str(stops[stop_index+1].action) == "reload" else mini(int(_stop().items),cargo_manifest.remaining())

func _collected() -> void:
	var count: int = cargo_manifest.collect(int(_stop().items))
	truck.set_cargo(cargo_manifest.loaded_mass())
	_fresh_load = bool(run_rules.get("cargo_damage",true)) and cargo_manifest.needs_tightening()
	if not bool(run_rules.get("cargo_damage",true)): cargo_manifest.tension = 1.0
	if _fresh_load: _cargo_told.loose = true
	_next_stop("Loaded %d items, %d kg aboard." % [count,roundi(cargo_manifest.loaded_mass())])
	if _fresh_load and bool(settings_values.get("auto_tie",false)): _start_cargo_work("tighten")

func _next_stop(said: String) -> void:
	stop_index = mini(stop_index+1,stops.size()-1)
	_show_cargo(); _show_stop()
	_notify(said,5.0)
	_autosave_now(); _update_dashboard()

func _show_stop() -> void:
	if delivery_phase == "pickup": _set_checkpoint(0.0,true)
	else: _set_checkpoint(_target(),str(_stop().action) != "deliver")

func _hand_over() -> void:
	if stop_index < stops.size()-1:
		var gave: Dictionary = cargo_manifest.hand_over(_hand_over_count())
		if str(stops[stop_index+1].action) == "reload":
			# There and back: the first load is counted, the second one waits here.
			first_bill = cargo_manifest.totals(); first_bill.erase("packets")
			cargo_manifest = CargoLedger.new(); cargo_manifest.setup(str(_job().back.cargo),float(_job().back.cargo_kg)); cargo_manifest.begin_collecting()
			truck.set_cargo(0.0)
			_next_stop("Handed over %d items. Now load the goods for the way back." % [int(gave.good)+int(gave.partial)+int(gave.ruined)])
			return
		truck.set_cargo(cargo_manifest.loaded_mass())
		_next_stop("Handed over %d items here. %d left aboard." % [int(gave.good)+int(gave.partial)+int(gave.ruined),cargo_manifest.remaining()])
		return
	if cargo_manifest.original > 0: truck.cargo_condition = cargo_manifest.total_quality()
	last_completion = economy.complete_detailed(economy.selected_contract,truck.cargo_condition,truck.damage,truck.fuel,elapsed,float(run_rules.get("reward_multiplier",1.0)),float(_job().distance) if _is_mission() else float(truck.distance_m),journey_id,_final_bill(),created_job)
	last_reward = int(last_completion.get("reward",0))
	if happenings.detour_pay()>0: economy.give_coins(happenings.detour_pay()); front.trip_gifts += happenings.detour_pay()
	var bonus: Dictionary = drama.settle(last_reward)
	for key: String in ["streak","hurry"]: if int(bonus[key])>0: economy.give_coins(int(bonus[key])); front.trip_gifts += int(bonus[key])
	var won: int = RoadRace.prize(last_reward,race.place)
	if won>0: economy.give_coins(won); front.trip_gifts += won
	var agent_line: String="Everything is here in excellent condition. Great work!"
	var bill: Dictionary = _final_bill() if cargo_manifest.original>0 else cargo_manifest.totals()
	if int(bill.good)+int(bill.partial)<=0:agent_line="Nothing usable arrived, so there is no pay."
	elif int(bill.lost)>0:agent_line="Some items are missing, so the pay is lower."
	elif cargo_manifest.rain_damaged>0:agent_line="Rain got into the load, so the pay is lower. Cover it next time."
	elif int(bill.ruined)>0:agent_line="Several items are ruined. Drive more gently next time."
	elif int(bill.partial)>0:agent_line="Some items are damaged, so the pay is lower."
	# The story goes on with every mission that brought something.
	var chapter: Dictionary = Story.chapter(economy.story) if _is_mission() and race.state.is_empty() and int(bill.good)+int(bill.partial)>0 else {}
	if not chapter.is_empty(): agent_line = str(chapter.end); economy.story += 1; economy.save_progress()
	if race.place>0 and last_reward>0: agent_line = "You finished %s of 6." % RoadRace.ORDER[race.place-1]
	last_completion.agent_dialogue=agent_line
	if bool(run_rules.get("vehicle_damage",true)):
		economy.record_condition(truck.model_id,truck.damage)
		economy.record_component_wear(truck.model_id,truck.component_wear,truck.dirt)
	if bool(run_rules.get("fuel_sim",true)): economy.record_fuel(truck.model_id,truck.fuel); economy.save_progress()
	_garage_gift = true; _delivery_gift = ExtraCoins.worth("delivery",last_reward)
	_finish_delivery(bool(last_completion.get("ok",true)))

## Both loads of a there-and-back mission make one bill, each with half of the pay.
func _final_bill() -> Dictionary:
	if cargo_manifest.original <= 0: return {}
	var bill: Dictionary = cargo_manifest.totals()
	if first_bill.is_empty(): return bill
	for key: String in ["original","good","partial","ruined","lost","delivered_kg"]: bill[key] = bill.get(key,0)+first_bill.get(key,0)
	bill.value_factor = (float(bill.value_factor)+float(first_bill.value_factor))*0.5
	return bill

## The pile at the depot or the receiver: plain boxes until the realism phase.
func _show_dock_goods(aboard: float) -> void:
	for i in _dock_goods.size():
		if is_instance_valid(_dock_goods[i]): _dock_goods[i].visible = float(i) >= roundf(aboard*float(_dock_goods.size()))

func _notify(text: String, duration: float = 3.5) -> void:
	message = text
	message_timer = duration

func _finish_delivery(success: bool, reason: String = "") -> void:
	delivery_phase = "complete"; paused = false
	failure_reason = reason
	_remove_journey_copies(journey_id)
	_set_checkpoint(-1.0,false)
	if is_instance_valid(sounds): sounds.stop_engine()
	ui.suspend_input()
	ui.visible = false
	if is_instance_valid(cockpit): cockpit.set_active(false)
	var result: Dictionary = last_completion.duplicate(true)
	var career_info: Dictionary = economy.career_data()
	for key in ["xp_progress","next_level_xp","current_level_xp"]:
		if career_info.has(key): result[key] = career_info[key]
	result.merge({"success":success,"reason":reason,"distance":float(truck.distance_m),"distance_m":float(truck.distance_m),"time":elapsed,"elapsed":elapsed,"cargo_condition":float(truck.cargo_condition),"fuel_used":100.0-float(truck.fuel),"fuel_consumed":100.0-float(truck.fuel),"damage":float(truck.damage),"coins":economy.coins,"total_coins":economy.coins,"level":economy.level(),"xp":economy.xp,"contract":_job().name,"contract_name":_job().name,"fuel":float(truck.fuel),"reward":last_reward},true)
	result["extra"] = _delivery_gift if success and ExtraCoins.available() else 0
	if success: sounds.cue("paid",0.7,settings_values)
	front.show_completion(result)

func _return_to_menu(page: String = "home") -> void:
	life.clear(); happenings.clear(); drama.clear(); race.clear(); service.reset()
	quick_config.clear(); created_job = {}; stops.clear(); stop_index = 0
	weather.reset(int(world.region_id),0)
	cargo_manifest=CargoLedger.new()
	paused = false
	journey_id = ""
	truck.setup(world,economy.selected_truck,economy.upgrade_stats(economy.selected_truck),0.0)
	truck.reset_at(0.0)
	traffic.reset(0.0)
	world.follow(0,0.0,true); tunnels.reset()
	guide.clear(); first_bill = {}
	camera_mode = 0
	_show_menu(page)

func _toggle_pause() -> void:
	if delivery_phase in ["menu","complete"] or service.holds(): return
	if paused: _resume(); return
	paused = true
	if is_instance_valid(cockpit): cockpit.set_active(false)
	ui.suspend_input()
	ui.visible = false
	_open_page("pause")

func _resume() -> void:
	if not delivery_phase in ["pickup","drive","quick"]: return
	paused = false; is_settings_open = false; menu_page = "driving"
	front.hide_menu(); settings_ui.hide_settings()
	ui.visible = true
	ui.configure_settings(settings_values); ui.show_hud(); ui.tilt.centre()
	_update_dashboard()

func _switch_camera() -> void:
	var modes := 5 if absf(float(truck.speed_mps)) < 0.2 else 4
	camera_mode = (camera_mode + 1) % modes
	camera_yaw=0.0; camera_pitch=0.0
	if camera_mode != 1 and is_instance_valid(cockpit): cockpit.set_active(false)
	_notify(["View from behind","View from the cabin","View from the bumper","Wide view","View around the truck"][camera_mode],1.5)

func _set_drive_mode(mode: String) -> void:
	if paused or not delivery_phase in ["pickup","drive","quick"] or mode == ui.drive_mode: return
	if not Pedals.can_change(mode,float(truck.speed_mps)):
		_notify("Stop the truck first, then change direction.",2.0); return
	ui.set_drive_mode(mode)
	brake_hold_time = 0.0
	_notify({"D":"Drive: go forward","N":"Neutral","R":"Reverse: go back"}[mode],1.5)

func _toggle_headlights() -> void:
	headlights = not headlights
	truck.set_headlights(headlights)
	_notify("Lights on" if headlights else "Lights off",1.5)

## way: -1 left, 1 right, 0 = both sides (hazard lights).
func _signal(way: int) -> void:
	if not delivery_phase in ["pickup","drive","quick"] or paused: return
	if way == 0: truck.set_hazard(not bool(truck.hazard))
	else: truck.set_signal(way)
	_update_dashboard()

## Slow at a junction with the right indicator on: the first one who comes and can still stop lets the truck turn.
func _step_indicator() -> void:
	if int(truck.signal_way) != 1 or bool(truck.hazard) or absf(float(truck.speed_mps)) > 7.0 or int(truck.branch_id) != 0: return
	var road: Node = _road(); var s: float = float(truck.distance_m); var dir: int = 1 if cos(float(truck.heading_error)) >= 0.0 else -1
	if not road.has_method("in_junction") or not bool(road.in_junction(s)): return
	traffic.room_to_turn(int(truck.road_id),s+8.0*float(dir),-dir,float(dir)*minf(float(road.pose(s).width)*0.25,2.2))

## Standing with the next stop behind the truck: one press turns it round on the spot, free.
func _can_turn_round() -> bool:
	if not delivery_phase in ["pickup","drive"] or not _is_mission() or absf(float(truck.speed_mps)) > 0.6 or int(truck.branch_id) != 0 or bool(truck.rolled_over): return false
	if dock.busy() or not cargo_work.is_empty() or filling >= 0.0 or _dock_block() == "": return false
	_way_left(); return guide.behind(float(truck.heading_error))

var _turn_wait: float = 0.0 # seconds the truck still waits for a gap to turn in

func _step_turn(delta: float) -> void:
	if _turn_wait <= 0.0: return
	_turn_wait -= delta
	if not _can_turn_round(): _turn_wait = 0.0
	elif _turn_wait > 0.0: _turn_round()

func _turn_round() -> void:
	var s: float = float(truck.distance_m); var dir: int = -1 if cos(float(truck.heading_error)) > 0.0 else 1
	var pose: Dictionary = _road().pose(s); var lane: float = -float(dir)*minf(float(pose.width)*0.25,2.2)
	if not traffic.room_to_turn(int(truck.road_id),s,dir,lane):
		if _turn_wait <= 0.0: _notify("The others let you turn. Stay stopped.",3.0)
		_turn_wait = maxf(_turn_wait,12.0); return
	_turn_wait = 0.0
	truck.speed_mps = 0.0; truck.heading_error = 0.0 if dir > 0 else PI
	truck.lateral_m = lane
	truck.settle(pose); _update_camera(1.0,true)
	_notify("Turned round. The next stop is ahead."); _update_dashboard()

func _recover() -> void:
	if not delivery_phase in ["drive","pickup","quick"] or not truck.fall.is_empty(): return
	var facing: bool = cos(float(truck.heading_error)) < 0.0
	if _is_mission() and int(truck.branch_id) == 0:
		_way_left()
		if guide.behind(float(truck.heading_error)): facing = not facing
	var safe := clampf(truck.distance_m - (12.0 if not facing else -12.0),0.0,float(_road().total_length) if int(truck.road_id) > 0 or _is_mission() else destination)
	var safe_branch: int = int(truck.branch_id)
	var dmg := float(truck.damage)
	var cargo := float(truck.cargo_condition)
	var fuel := float(truck.fuel)
	truck.reset_at(safe)
	if facing: truck.heading_error = PI
	if safe_branch>0:
		if facing: truck.settle(_road().pose(truck.distance_m))
		truck.restore_branch(safe_branch)
	else:
		# In its own lane, with nobody standing nose to nose.
		var pose: Dictionary = _road().pose(truck.distance_m)
		truck.lateral_m = (1.0 if facing else -1.0)*minf(float(pose.width)*0.25,2.2); truck.settle(pose)
		traffic.make_room(int(truck.road_id),float(truck.distance_m),26.0)
	truck.damage = clampf(maxf(float(truck.damage),dmg) + (3.0 if run_rules.get("vehicle_damage",true) else 0.0),0.0,100.0)
	truck.cargo_condition = clampf(minf(float(truck.cargo_condition),cargo) - (2.0 if run_rules.get("cargo_damage",true) else 0.0),0.0,100.0)
	if cargo_manifest.original>0 and bool(run_rules.get("cargo_damage",true)):
		cargo_manifest.apply_damage(3.0); cargo_manifest.recentre()
		truck.cargo_condition=cargo_manifest.quality();_show_cargo()
	cargo_work.clear()
	if dock.busy(): dock.cancel(); truck.set_cargo(_owned_cargo_kg()); _show_dock_goods(0.0 if delivery_phase == "pickup" else 1.0)
	truck.fuel = clampf(minf(float(truck.fuel),fuel),0.0,100.0)
	if tunnels.outside: world.follow(int(truck.road_id),float(truck.distance_m))
	_update_camera(1.0,true)
	_notify("Back on the road. The cargo got a little damage.")

## A narrow road between rock and drop: said once at its beginning; over the edge, the truck is pulled up again for money.
const FALL_PRICE: int = 220
const FALL_DAMAGE: float = 28.0
const FALL_GOODS: float = 0.25 # share of the goods that stays below
var _cliff_told: float = -1.0
var _rim_sound: float = 0.0
func _step_cliff(delta: float) -> void:
	if not truck.fall.is_empty():
		if bool(truck.fall.done): _fallen()
		return
	_rim_sound -= delta
	if float(truck.rim)>0.05 and _rim_sound<=0.0: _rim_sound = 0.7; sounds.cue("crate",0.7,settings_values)
	var s: float = float(truck.distance_m)+(45.0 if cos(float(truck.heading_error))>0.0 else -45.0)
	var c: Dictionary = Cliffs.at(int(world.region_id),int(truck.road_id),s) if int(truck.branch_id)==0 else {}
	if c.is_empty(): return
	var key: float = float(c.from)+float(truck.road_id)*100000.0
	if key!=_cliff_told and not Cliffs.at(int(world.region_id),int(truck.road_id),float(truck.distance_m)).has("side"):
		_cliff_told = key; _notify("Cliff road! Drop on the %s. Go slowly." % ("right" if float(c.side)*(1.0 if s>float(truck.distance_m) else -1.0)>0.0 else "left"),4.5)

func _fallen() -> void:
	var at: float = float(truck.fall.s); var hurt: float = float(truck.damage); var facing: bool = cos(float(truck.heading_error))<0.0; var wear_on: bool = bool(run_rules.get("vehicle_damage",true)); var goods: int = 0
	truck.reset_at(clampf(at+(14.0 if facing else -14.0),0.0,float(_road().total_length)))
	if facing: truck.heading_error = PI
	var pose: Dictionary = _road().pose(truck.distance_m); truck.lateral_m = (1.0 if facing else -1.0)*minf(float(pose.width)*0.25,2.2); truck.settle(pose); traffic.make_room(int(truck.road_id),float(truck.distance_m),26.0)
	truck.damage = clampf(hurt+(FALL_DAMAGE if wear_on else 0.0),0.0,maxf(hurt,95.0))
	if cargo_manifest.original>0 and cargo_manifest.remaining()>0 and bool(run_rules.get("cargo_damage",true)):
		goods = maxi(1,ceili(float(cargo_manifest.remaining())*FALL_GOODS)); cargo_manifest.lose_items(goods,float(truck.distance_m),_lane(),false); cargo_manifest.recentre(); truck.set_cargo(cargo_manifest.loaded_mass()); truck.cargo_condition = cargo_manifest.quality(); _show_cargo()
	cargo_work.clear(); elapsed += 60.0
	if delivery_phase!="quick": economy.pay_help(FALL_PRICE)
	world.follow(int(truck.road_id),float(truck.distance_m),true); _update_camera(1.0,true); _autosave_now()
	_notify("You fell off the cliff! Pulled up for %d coins." % FALL_PRICE if delivery_phase!="quick" else "You fell off the cliff! Pulled up again.",6.0)

func _wipers() -> void:
	cockpit.wipers = (cockpit.wipers+1)%3
	_notify(["Wipers work by themselves in rain.","Wipers on.","Wipers off."][cockpit.wipers],1.8)

func _horn() -> void:
	cockpit.horn_s = 0.55
	sounds.blow(int(truck.model_id),economy.extra(truck.model_id,"horn"),settings_values)
	if delivery_phase in ["drive","quick","pickup"] and not paused: traffic.horn(truck); life.horn(truck); sounds.road.answer(truck,traffic,life)

var _driver_clock: float = 0.0
var _driver_rng := RandomNumberGenerator.new()

## Hired drivers get on with their jobs while the player drives.
func _drivers_work(delta: float) -> void:
	_driver_clock += delta
	if _driver_clock < 10.0 or absf(float(truck.speed_mps)) < 1.0 and _driver_clock < 60.0: return
	for item: Dictionary in Company.work(economy,10.0,_driver_rng):
		if message_timer <= 0.0: _notify("%s · %s +%d" % [item.name,Kit.t(str(item.job)),int(item.coins)],3.0)
	_driver_clock = 0.0

## A broken-down truck, a closed road or a check post: said at once, coins given or taken.
func _road_news() -> void:
	for item: Dictionary in happenings.news:
		var amount: int = int(item.coins)
		if amount>0: economy.give_coins(amount); front.trip_gifts += amount
		elif amount<0: economy.pay_fine(-amount); trip_fines -= amount; front.trip_fines = trip_fines
		if item.has("tons"): _notify(tr(str(item.text)) % float(item.tons),4.0)
		elif amount!=0: _notify(tr(str(item.text)) % absi(amount),5.0)
		elif not str(item.text).is_empty(): _notify(str(item.text),5.0)
		if item.has("sound"): sounds.cue("hit_plastic",0.7,settings_values)
		if happenings.known and guide.closed.is_empty(): guide.closed = happenings.closed(); _guide_timer = 0.0
	happenings.news.clear()

## Thieves, failing brakes, rocks, a race: trip_drama.gd decides, here it gets what it needs and gives the coins.
func _step_drama(delta: float, brake: float) -> void:
	var calm: bool = delivery_phase in ["drive","quick"] and not dock.busy() and cargo_work.is_empty() and filling<0.0 and service.stage.is_empty() and tunnels.cover<0.1 and not _fresh_load
	drama.step(delta,truck,traffic,{"calm":calm,"mission":_is_mission(),"race":not race.state.is_empty(),"left":guide.left() if _is_mission() else 1.0e9,"goods":cargo_manifest.remaining() if cargo_manifest.original>0 else 0,"brake":brake,"event":happenings.ahead(truck) if not happenings.done else 1.0e9})
	for item: Dictionary in drama.news:
		var amount: int = int(item.coins); var text: String = str(item.text)
		if amount>0: economy.give_coins(amount); front.trip_gifts += amount
		elif amount<0: economy.pay_fine(-amount); trip_fines -= amount; front.trip_fines = trip_fines
		if not text.is_empty(): _notify(text % absi(amount) if text.contains("%d") else text,5.0)
		if item.has("sound"): sounds.cue(str(item.sound),0.8,settings_values)
	drama.news.clear()
	if drama.steal>0: cargo_manifest.lose_items(drama.steal,float(truck.distance_m),_lane(),false); truck.set_cargo(cargo_manifest.loaded_mass()); _show_cargo(); drama.steal = 0; _autosave_now()
	drama_card.show_state(drama,delta)
	if not race.state.is_empty():
		race.step(delta,truck,traffic,{"driving":delivery_phase=="drive","ready":calm and _cargo_need().is_empty(),"left":_way_left()})
		for item: Dictionary in race.news:
			if not str(item.text).is_empty(): _notify(str(item.text),4.0)
			if not str(item.sound).is_empty(): sounds.cue(str(item.sound),0.8,settings_values)
		race.news.clear()
	race_board.show_state(race,delta)

## Speed limit, red light, a hit: said at once, and a small fine on a paid trip.
func _traffic_events() -> void:
	for event: Dictionary in traffic.events:
		var fine: int = int(event.fine)
		if not race.state in ["","wait"]: continue # the road belongs to the race: no fines for speed or a red light
		if fine <= 0:
			if bool(settings_values.get("driving_warnings",true)): _notify(tr(str(event.text)) % int(event.limit),3.0)
		elif delivery_phase == "drive":
			economy.pay_fine(fine); trip_fines += fine; front.trip_fines = trip_fines
			_notify("%s · %s" % [tr("Fine %d coins") % fine,tr(str(event.text))],4.0)
	traffic.events.clear()
	for event: Dictionary in life.events:
		if str(event.kind)=="thanks": drama.points += THANKS*drama.times if drama_card.visible or TripDrama.enabled else 0; _notify("They thank you for waiting.",3.0); continue
		if delivery_phase == "drive": economy.pay_fine(int(event.fine)); trip_fines += int(event.fine); front.trip_fines = trip_fines
		_notify("Animals go first. Slow down and use the horn.",4.0)
	life.events.clear()

func _set_controls(size_index: int, opacity_index: int, sensitivity_index: int) -> void:
	# Legacy v0.1 integration API; preferences are now managed centrally.
	economy.control_size=size_index; economy.control_opacity=opacity_index; economy.steering_sensitivity=sensitivity_index
	settings.set_values({"button_size":size_index,"button_opacity":2-opacity_index,"steering_sensitivity":float([0.62,1.0,1.35][sensitivity_index])})
	settings.save_settings(); _apply_settings(settings.values)

func _set_quality(index: int) -> void:
	if index<0 or index>3: return
	settings.set_values(settings.preset_values(index)); settings.save_settings(); _apply_settings(settings.values)

## Draws what the player chose, less what automatic graphics leaves out right now.
func _apply_smooth() -> void:
	var at: int = smooth.level
	var shadows: bool = bool(_chosen.shadows) and at < Smooth.SHADOWS
	if shadows != sun.shadow_enabled:
		sun.shadow_enabled = shadows
		if delivery_phase in ["pickup","drive","quick"]: weather._apply_visuals() # the sun is as bright either way
	# Shadows stand near the truck, where they are seen; further away the haze and the sky's light take over.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality >= 3 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0 if quality >= 3 else 45.0; sun.directional_shadow_fade_start = 0.7; sun.shadow_blur = 1.4
	truck.set_realtime_shadows(sun.shadow_enabled)
	weather.lighten(at >= Smooth.CLOUDS,at >= Smooth.WEATHER)
	world.set_thinning(clampi(at-Smooth.SHADOWS+1,0,2))
	get_viewport().scaling_3d_scale = maxf(0.5,float(_chosen.scale)*0.82) if at >= Smooth.DETAIL else float(_chosen.scale)
	# Smooth edges go together with the sharpness.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if at >= Smooth.DETAIL or bool(settings_values.get("battery_saver",false)) else [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][clampi(int(settings_values.get("smooth_edges",0)),0,2)]
	traffic.share = Smooth.TRAFFIC[at]; life.share = Smooth.TRAFFIC[at]
	if at < Smooth.FOG: camera.far = float(_chosen.far); _view_m = float(_chosen.far); weather.set_view_limit(0.0)

## The far edge moves with the speed, a little at a time, and fog hides it.
func _follow_view(delta: float) -> void:
	if smooth.level < Smooth.FOG: return
	var wanted: float = Smooth.view(smooth.level,float(truck.speed_mps),float(truck.weather_grip),float(_chosen.far))
	_view_m = move_toward(_view_m,wanted,(60.0 if wanted > _view_m else 200.0)*delta)
	camera.far = minf(float(_chosen.far),_view_m*WeatherScript.VIEW_EDGE)
	weather.set_view_limit(_view_m)

func watch_speed(ms: float) -> void:
	if paused or delivery_phase not in ["drive","quick"]: smooth.pause(); return
	if not bool(settings_values.get("auto_optimize",true)):
		_tell_slow(ms)
		return
	if not smooth.frame(ms,float(Engine.max_fps)): return
	_apply_smooth()
	if smooth.level > 0 and not _slow_told:
		_slow_told = true
		_notify("Graphics lowered to keep the game smooth.")

## Automatic is off: the picture stays, and the game says once how to change it.
func _tell_slow(ms: float) -> void:
	if _slow_told: return
	_slow_seconds = maxf(0.0,_slow_seconds+(ms if ms > 1250.0/maxf(1.0,float(Engine.max_fps)) else -ms)/1000.0) if ms < 1000.0 else 0.0
	if _slow_seconds < 6.0: return
	_slow_told = true; _slow_seconds = 0.0
	_notify("The game is slow. Lower graphics: Pause, then Graphics.",5.0)

var _chosen_fps: int = 30
func apply_fps() -> void: Engine.max_fps = calm.fps(_chosen_fps) if calm!=null else _chosen_fps

func _apply_settings(values: Dictionary) -> void:
	settings_values = values.duplicate(true)
	TranslationServer.set_locale("hi" if int(values.get("language",0)) == 1 else "en")
	quality = clampi(int(values.get("preset",1)),0,3)
	var fps: int = int(values.get("fps_limit",30))
	if bool(values.get("battery_saver",false)): fps = mini(fps,20)
	_chosen_fps = fps; apply_fps()
	var saver: bool = bool(values.get("battery_saver",false))
	var chosen: Dictionary = {"far":float(values.get("view_distance",800)),"scale":float(values.get("render_scale",0.85)),"shadows":bool(values.get("shadows",false)) and not saver}
	if saver: chosen.far = minf(650.0,chosen.far); chosen.scale = minf(0.70,chosen.scale)
	# Only a new graphics choice starts again from the full picture; other settings leave it alone.
	var picture: Array = [chosen,quality,fps,saver,values.get("vegetation_density",1),values.get("auto_optimize",true)]
	if picture != _picture: smooth.reset(); _slow_told = false; _picture = picture
	_chosen = chosen
	camera.fov = float(values.get("fov",67.0))
	var fine: int = int(values.get("surface_detail",1)); GroundLook.set_detail(fine); WaterLook.set_plain(int(values.get("reflections",1))==0); RealismKit.set_detail(fine)
	_apply_smooth()
	sun.light_energy = float(values.get("brightness",1.0))*(WeatherScript.SHADOW_LIGHT if sun.shadow_enabled else 1.0)
	world.set_quality(quality); world.set_vegetation_density(mini(1,int(values.get("vegetation_density",1))) if bool(values.get("battery_saver",false)) else int(values.get("vegetation_density",1)))
	if delivery_phase in ["pickup","drive","quick"]:
		weather._apply_visuals() # keeps the hour and weather right while paused
		var assist: bool = bool(settings.get_value("steering_assist")) and int(run_rules.get("difficulty",1)) != 3
		_set_journey_assist(assist)
		truck.steering_assist = assist
	ui.configure_settings(settings_values)
	_apply_audio()

func _set_journey_assist(enabled: bool) -> void:
	# A committed assist choice can reduce Hard career rewards once, never repeatedly
	# or via an unapplied settings preview. Legacy snapshots already discounted are retained.
	var discounted: bool = bool(run_rules.get("assist_penalty_applied",bool(run_rules.get("steering_assist",false)) and int(run_rules.get("difficulty",1))>=2))
	if enabled and not discounted and int(run_rules.get("difficulty",1))>=2:
		run_rules.reward_multiplier = maxf(0.25,float(run_rules.get("reward_multiplier",1.0))*0.9)
		discounted=true
	run_rules["assist_penalty_applied"]=discounted
	run_rules.steering_assist=enabled

func _apply_audio() -> void:
	if not is_instance_valid(sounds): return
	sounds.choose_music(int(settings_values.get("music_source",0)))
	sounds.set_horn_volume(settings_values)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.physical_keycode == KEY_ESCAPE:
		_go_back()
	elif event.physical_keycode == KEY_C and not paused and delivery_phase != "menu": _switch_camera()
	elif event.physical_keycode == KEY_L and not paused and delivery_phase != "menu": _toggle_headlights()
	elif event.physical_keycode == KEY_COMMA: _signal(-1)
	elif event.physical_keycode == KEY_PERIOD: _signal(1)
	elif event.physical_keycode == KEY_SLASH: _signal(0)
	elif event.physical_keycode == KEY_R and not paused and delivery_phase != "menu": _recover()
	elif event.physical_keycode == KEY_H and not paused and delivery_phase != "menu": _horn()
	elif event.physical_keycode == KEY_X and not paused and delivery_phase != "menu": _set_drive_mode("D" if ui.drive_mode == "R" else "R")
	elif event.physical_keycode == KEY_E and delivery_phase != "menu": _action()

## Controller buttons. Start always pauses; B goes back in menus.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventJoypadButton or not event.pressed: return
	var driving: bool = delivery_phase in ["pickup","drive","quick"] and not paused
	if event.button_index == JOY_BUTTON_START:
		if driving or paused: _go_back()
	elif not driving:
		if event.button_index == JOY_BUTTON_B: _go_back()
	else:
		match settings.pad_action_for(event.button_index,settings_values):
			"pad_action": _action()
			"pad_horn": _horn()
			"pad_camera": _switch_camera()
			"pad_reverse": _set_drive_mode("D" if ui.drive_mode == "R" else "R")
			"pad_lights": _toggle_headlights()
			"pad_recover": _recover()

func _read_controller() -> void:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		ui.apply_pad(0.0,0.0,0.0,false); return
	var id: int = pads[0]
	var held: int = settings.PAD_CODES[clampi(int(settings_values.get("pad_handbrake",2)),0,settings.PAD_CODES.size()-1)]
	ui.apply_pad(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_TRIGGER_RIGHT),Input.get_joy_axis(id,JOY_AXIS_TRIGGER_LEFT),held >= 0 and Input.is_joy_button_pressed(id,held))
	var look := Vector2(Input.get_joy_axis(id,JOY_AXIS_RIGHT_X),Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y))
	if look.length() > 0.2: ui.add_camera_drag(look*7.0)

## What the phone feels: the pull of the earth and how fast it is turned. Tests put their own here.
var tilt_source: Callable = func() -> Array:
	var pull: Vector3 = Input.get_gravity()
	return [pull if pull.length() > 1.0 else Input.get_accelerometer(),Input.get_gyroscope()]

func _physics_process(delta: float) -> void:
	if not is_instance_valid(truck) or paused or delivery_phase == "menu" or delivery_phase == "complete": return
	if service.holds(): service.step(delta); traffic.step(delta,truck,quality); return # the trip clock waits
	_read_controller()
	if ui.tilting():
		var felt: Array = tilt_source.call()
		ui.apply_tilt(felt[0],delta,felt[1])
	var throttle := maxf(maxf(float(ui.gas_wanted()),float(ui.pad.gas)),1.0 if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) else 0.0)
	var brake := maxf(maxf(float(ui.brake_wanted()),float(ui.pad.brake)),1.0 if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
	var steer := clampf(float(ui.steering) + float(ui.pad.steer) + (-1.0 if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) else 0.0) + (1.0 if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) else 0.0),-1.0,1.0)
	var hb := bool(ui.handbrake) or bool(ui.pad.handbrake) or Input.is_physical_key_pressed(KEY_SPACE)
	steer = clampf(steer * float(settings_values.get("steering_sensitivity",1.0)) * (-1.0 if settings_values.get("invert_steering",false) else 1.0),-1.0,1.0)
	# Leaning back holds a standing truck. Only a thumb on the pedal makes it go back.
	if ui.tilting() and float(ui.brake) <= 0.0 and float(ui.brake_wanted()) > 0.0 and int(settings_values.get("reverse_mode",0)) == 1 and float(truck.speed_mps) < 0.3:
		brake = maxf(float(ui.pad.brake),0.0); hb = true
	throttle = clampf(throttle*float(settings_values.get("accelerator_sensitivity",1.0)),0.0,1.0)
	brake = clampf(brake*float(settings_values.get("brake_sensitivity",1.0)),0.0,1.0)
	if int(settings_values.get("reverse_mode",0)) == 0:
		if brake > 0.055 and absf(float(truck.speed_mps)) < 0.12:
			brake_hold_time += delta
			if brake_hold_time >= 2.0 and brake_hold_time-delta < 2.0 and ui.drive_mode == "D" and bool(settings_values.get("tutorial_hints",true)): _notify("To go back, press R and then the gas.",4.0)
		else: brake_hold_time = 0.0
		var mapped: Dictionary = Pedals.pedals(ui.drive_mode,throttle,brake,float(truck.speed_mps),hb)
		throttle = mapped.throttle; brake = mapped.brake; hb = mapped.handbrake
	var hands: Array = service.drive(delta,throttle,brake,steer,hb)
	throttle = hands[0]; brake = hands[1]; steer = hands[2]; hb = hands[3]
	var previous_fuel: float = float(truck.fuel)
	var previous_damage: float = float(truck.damage)
	var previous_cargo: float = float(truck.cargo_condition)
	weather.tick(delta)
	weather.apply_rules(run_rules); tunnels.shelter()
	truck.step(delta,throttle,brake,steer,hb)
	traffic.step(delta,truck,quality)
	life.step(delta,truck,traffic,_target_spot() if _is_mission() else {})
	happenings.step(delta,truck,traffic,delivery_phase=="drive" and cargo_manifest.needs_tightening()); traffic.still.append_array(life.on_road); _road_news(); _step_drama(delta,brake); _step_cliff(delta)
	_traffic_events()
	var d: int = clampi(int(run_rules.get("difficulty",1)),0,3)
	var impact_factor: float = [0.72,1.0,1.25,1.5][d]
	var fuel_factor: float = [0.85,1.0,1.12,1.25][d]
	truck.damage = clampf(previous_damage + maxf(0.0,float(truck.damage)-previous_damage)*impact_factor,0.0,100.0)
	truck.cargo_condition = clampf(previous_cargo-maxf(0.0,previous_cargo-float(truck.cargo_condition))*impact_factor,0.0,100.0)
	truck.fuel = clampf(previous_fuel-maxf(0.0,previous_fuel-float(truck.fuel))*fuel_factor,0.0,100.0)
	if not bool(run_rules.get("fuel_sim",true)): truck.fuel=100.0
	if not bool(run_rules.get("vehicle_damage",true)): truck.damage=0.0
	if not bool(run_rules.get("cargo_damage",true)): truck.cargo_condition=100.0
	_step_dock(delta)
	_step_pump(delta)
	_step_turn(delta)
	if delivery_phase == "complete": return
	if cargo_manifest.original>0 and not dock.busy():
		var before_count: int=cargo_manifest.remaining()
		var damage_delta: float=maxf(0.0,previous_cargo-float(truck.cargo_condition))
		var cargo_enabled: bool=bool(run_rules.get("cargo_damage",true))
		var move_enabled: bool=bool(run_rules.get("cargo_movement",true))
		var push: Vector2=truck.load_push if move_enabled else Vector2.ZERO
		cargo_manifest.step(delta,push.y,push.x,float(truck.bump_g) if move_enabled else 0.0,damage_delta,float(truck.distance_m),_lane(),bool(truck.rolled_over) and move_enabled,cargo_enabled,1.0,absf(float(truck.speed_mps))*delta if move_enabled else 0.0,float(truck.road_profile.get("roughness",0.025)),float(weather.soaking)*(1.0-tunnels.cover))
		_step_cargo_work(delta)
		if before_count!=cargo_manifest.remaining():
			truck.set_cargo(cargo_manifest.loaded_mass())
			if not cargo_manifest.warning.is_empty() and not bool(truck.rolled_over):_notify(cargo_manifest.warning,4.0)
			# A leak runs item by item; it is saved with the next ordinary save.
			if not (cargo_manifest.is_tank() and bool(truck.rolled_over)):_autosave_now()
		elif not cargo_manifest.warning.is_empty() and not bool(truck.rolled_over) and message_timer<=0.0 and bool(settings_values.get("driving_warnings",true)):_notify(cargo_manifest.warning,2.5)
		_cargo_advice()
		_show_cargo()
		truck.cargo_condition=cargo_manifest.quality() if cargo_enabled else 100.0
	if delivery_phase in ["drive","quick"]: elapsed += delta
	_ask_for_service(delta)
	active_time += delta
	_drivers_work(delta)
	tunnels.step(delta)
	if truck.rolled_over and message_timer <= 0.0:
		_notify("The truck rolled over! Press Recover.", 4.0)
	if not TripRules.help_needed(float(truck.fuel),float(truck.damage),float(truck.speed_mps)).is_empty(): _ask_for_help(); return
	if delivery_phase == "drive" and truck.cargo_condition<=0.0 and cargo_manifest.original==0:
		last_reward=0
		last_completion={"reward":0,"xp_earned":0,"breakdown":{"base_reward":0,"bonus":0,"penalties":0,"total":0}}
		if bool(run_rules.get("vehicle_damage",true)):
			economy.record_condition(truck.model_id,truck.damage);economy.record_component_wear(truck.model_id,truck.component_wear,truck.dirt)
		_finish_delivery(false,"The cargo was destroyed.")

## Out of fuel or broken down: the trip waits until help is called or the player gives up.
func _ask_for_help() -> void:
	if paused: return
	_toggle_pause()
	var kind: String = TripRules.help_needed(float(truck.fuel),float(truck.damage),float(truck.speed_mps))
	menu_page = "help_call"
	front.show_help_call({"kind":kind,"price":_help_price(kind),"coins":economy.coins,"extra":ExtraCoins.available(),"tow":service.tow_price() if not service.nearest().is_empty() else -1})

func _help_price(kind: String) -> int:
	return TripRules.help_price(kind,float(Trucks.TRUCKS[truck.model_id].price)*0.25,delivery_phase != "quick")

## A tow truck takes the truck and its load to the nearest service centre.
func _tow() -> void:
	var kind: String = TripRules.help_needed(float(truck.fuel),float(truck.damage),float(truck.speed_mps))
	if kind.is_empty() or not delivery_phase in ["pickup","drive","quick"] or service.nearest().is_empty(): return
	var price: int = service.tow_price()
	if delivery_phase != "quick":
		economy.pay_help(price)
		if bool(run_rules.get("vehicle_damage",true)): economy.record_condition(truck.model_id,truck.damage); economy.record_component_wear(truck.model_id,truck.component_wear,truck.dirt)
	truck.fuel = maxf(float(truck.fuel),TripRules.HELP_FUEL); truck.damage = minf(float(truck.damage),90.0); _patched()
	service.tow(); elapsed += ServiceCentre.TOW_SECONDS; traffic.make_room(int(truck.road_id),float(truck.distance_m),26.0)
	world.follow(int(truck.road_id),float(truck.distance_m),true); guide.clear()
	_resume(); _update_camera(1.0,true); _autosave_now()
	_notify("The tow truck left you at the service centre. Drive in.",5.0)

## What the helper mended is mended in the garage's books too, or the next trip could not start.
func _patched() -> void:
	if delivery_phase != "quick": economy.truck_damage[truck.model_id] = float(truck.damage); economy.save_progress()

func _call_help(free: bool = false) -> void:
	var kind: String = TripRules.help_needed(float(truck.fuel),float(truck.damage),float(truck.speed_mps))
	if kind.is_empty() or not delivery_phase in ["pickup","drive","quick"]: return
	if delivery_phase != "quick":
		if not free: economy.pay_help(_help_price(kind))
		if bool(run_rules.get("vehicle_damage",true)): economy.record_condition(truck.model_id,truck.damage); economy.record_component_wear(truck.model_id,truck.component_wear,truck.dirt)
	if float(truck.fuel) <= 0.0: truck.fuel = TripRules.HELP_FUEL
	if float(truck.damage) >= 100.0: truck.damage = TripRules.HELP_DAMAGE
	_patched()
	elapsed += TripRules.HELP_SECONDS
	_resume(); _autosave_now()
	_notify("Help came. Drive on carefully.",4.0)

## Hits, scraping along a rail, crates put down and milk or fuel running through the hose.
func _step_sounds() -> void:
	var live: bool = not paused and delivery_phase in ["pickup","drive","quick"]
	if live and float(truck.knock)>0.0: sounds.hit(float(truck.knock),settings_values)
	truck.knock = 0.0
	sounds.rubbing = clampf((float(truck.rubbing)-0.6)/9.0,0.0,1.0) if live else 0.0
	var working: bool = live and dock.busy() and dock.kind in ["load","unload"]
	var tank: bool = working and CargoLedger.TANKS.has(str(_job().cargo))
	sounds.pouring = tank or live and filling >= 0.0
	_tip_bed(working and dock.kind=="unload")
	if working and not tank and dock.moved() != _crates_heard: sounds.cue("crate",0.55,settings_values); sounds.road.call_out("worker",truck.behind(0.0,0.0),0.7)
	_crates_heard = dock.moved() if working else 0

var _crates_heard: int = 0

## The tipper empties itself: the bed goes up while it unloads and comes down afterwards, or as soon as it drives on.
func _tip_bed(unloading: bool) -> void:
	if not truck.can_tip(): return
	truck.tip(move_toward(float(truck.tipped),smoothstep(0.05,0.55,dock.share()) if unloading else 0.0,get_process_delta_time()*(0.5 if unloading else 0.35)),1.0-smoothstep(0.35,0.95,dock.share()) if unloading else 1.0)

const LOOSE: Array[String] = ["gravel","dirt","mud","sand","snow","rocky"]
## Tells the sounds what the truck does and where it is.
func _hear_truck() -> void:
	var loose: float = maxf(float(truck.off_road),1.0 if str(truck.road_profile.get("name","")) in LOOSE else 0.0)
	sounds.listen(truck,float(ui.gas_wanted()),camera_mode == 1,int(world.region_id),_heard_area(),loose,int(weather.time_of_day)==3)

func _heard_area() -> String:
	return TrafficKinds.area(int(world.region_id),str(world.map.roads[int(truck.road_id)].scenery))

func _process(delta: float) -> void:
	if not is_instance_valid(camera): return
	if calm!=null: calm.step()
	if checkpoint is DockView and not paused:
		checkpoint.step(dock if dock.busy() else null,delta,truck)
		_watch_dock(delta)
	if _graphics_trial > 0.0:
		_graphics_trial -= delta
		if _graphics_trial <= 0.0: settings.end_trial()
	_turn_timer -= delta
	if _turn_timer <= 0.0:
		_turn_timer = 0.4
		if not paused and delivery_phase in ["pickup","drive","quick"]: _step_indicator()
		if SafeArea.refresh(get_tree()): ui.screen_turned()
	_step_sounds(); _hear_truck()
	if not paused and delivery_phase in ["pickup","drive","quick"]: sounds.road.step(delta,truck,traffic,life,_heard_area())
	sounds.tunnel(tunnels.cover)
	sounds.update(delta,settings_values,not paused and delivery_phase in ["pickup","drive","quick"],float(truck.speed_mps),int(weather.target) if tunnels.cover < 0.4 else 0)
	if not paused and delivery_phase not in ["menu","complete"]:
		var drag: Vector2 = ui.consume_camera_drag()+ui.look_push()*minf(delta,0.1)*300.0
		if drag.length_squared()>0.0:
			camera_yaw=clampf(camera_yaw-drag.x*0.006,-1.50 if camera_mode==1 else -PI,1.50 if camera_mode==1 else PI)
			camera_pitch=clampf(camera_pitch-drag.y*0.004,-0.55,0.65)
		if not service.look(camera): _update_camera(delta,false)
		cockpit.show_dash_text = bool(settings_values.get("hud_hide",false))
		cockpit.sway = 0.0 if bool(settings_values.get("reduced_motion",false)) else 1.0; cockpit.glass = int(settings_values.get("reflections",1))>0 and quality>0 and smooth.level < Smooth.DETAIL; cockpit.dust = (0.55 if int(world.region_id) in [1,4] else 0.25)*(1.0-clampf(float(weather.wetness),0.0,1.0))
		cockpit.rain = clampf(float(weather.soaking)*(1.0-float(weather.snow_cover)),0.0,1.0)
		cockpit.wheel_side = 1.0 if int(settings_values.get("wheel_side",0))==0 else -1.0; truck.wheel_side = cockpit.wheel_side; cockpit.show_hands = bool(settings_values.get("driver_hands",true)) and smooth.level < Smooth.DETAIL
		if not headless: cockpit.update_view(camera_mode==1 and not service.holds(),truck,camera,float(truck.speed_mps)<-0.1 or str(truck.gear)=="R",quality,absf(float(truck.speed_mps))*3.6,str(truck.gear),float(truck.fuel),float(ui.steering))
	if delivery_phase in ["pickup","drive","quick"] and not paused:
		autosave_timer += delta
		if bool(settings_values.get("autosave",true)) and autosave_timer >= float(settings_values.get("autosave_interval",60)): _save_journey(journey_slot,false)
	if message_timer > 0.0: message_timer -= delta
	update_timer += delta
	if update_timer >= 0.12:
		update_timer = 0.0
		if delivery_phase != "menu": _update_dashboard()
	if not headless and (calm==null or calm.state!=""): _last_frame_usec = Time.get_ticks_usec()
	elif not headless:
		var now: int = Time.get_ticks_usec()
		watch_speed(float(now-_last_frame_usec)/1000.0)
		_last_frame_usec = now
	_follow_view(delta)
	tunnels.light()

func _update_camera(delta: float, snap: bool) -> void:
	if not truck.fall.is_empty() and not snap:
		# The camera stays up at the edge and looks after the truck.
		var on: Node = _road(); var spot: Dictionary = on.pose(float(truck.fall.s)); var out: float = float(truck.fall.side)
		var eye: Vector3 = Vector3(spot.position)+Vector3(spot.right)*out*(float(spot.width)*0.5-0.6)-Vector3(spot.forward)*9.0*(1.0 if cos(float(truck.heading_error))>0.0 else -1.0)+Vector3.UP*5.2
		camera.global_position = camera.global_position.lerp(eye,1.0-exp(-5.0*delta)); camera.look_at(truck.global_position+Vector3.UP*0.6,Vector3.UP); return
	var xform: Transform3D = truck.global_transform
	var ahead := -xform.basis.z.normalized()
	var side := xform.basis.x.normalized()
	var center: Vector3 = xform.origin
	var wanted: Vector3
	var target: Vector3
	if camera_mode == 4 and absf(float(truck.speed_mps)) > 0.5: camera_mode = 0
	match camera_mode:
		4:
			if not bool(settings_values.get("reduced_motion",false)): free_orbit += delta * 0.35
			var ring: float = 16.0 if truck.trailer != null else 9.0
			wanted = center + Vector3(sin(free_orbit)*ring,4.8,cos(free_orbit)*ring)
			target = center + Vector3.UP * 1.2
		1:
			wanted = xform * (truck.get_cab_camera_offset()+Vector3(0.0,float(settings_values.get("seat_height",0.0)),float(settings_values.get("seat_back",0.0)))*0.01)
			# In the real cabin the driver looks a little down and to the middle, so dials, screen and mirror are in view.
			var real_cab: bool = CockpitView.has_real()
			# The mirror of the far side is beyond the edge of the picture: the driver glances at it while its indicator is on.
			var glance: float = GLANCE*float(truck.wheel_side) if real_cab and int(truck.signal_way)==-int(truck.wheel_side) and not bool(settings_values.get("reduced_motion",false)) else 0.0
			_glance = glance if snap else lerpf(_glance,glance,1.0-exp(-4.0*delta))
			var look: Vector3 = ahead.rotated(Vector3.UP,camera_yaw+_glance+(deg_to_rad(5.0)*float(truck.wheel_side) if real_cab else 0.0))
			look = look.rotated(look.cross(Vector3.UP).normalized(),camera_pitch-(deg_to_rad(11.0) if real_cab else 0.0))
			target = wanted + look * 22.0
		2:
			wanted = center + Vector3.UP * 1.0 + ahead * (2.5 + float(truck.frame) * 0.9)
			target = wanted + ahead * 30.0 + Vector3.UP * 0.2
		3:
			wanted = center + (Vector3.UP * 8.5 - ahead * 16.0 + side * 5.0) * (1.6 if truck.trailer!=null else 1.0)*drama.pull_back()
			target = center + ahead * 5.0 + Vector3.UP * 0.7
		_:
			wanted = center + (Vector3.UP * 5.0 - ahead * 10.0) * drama.pull_back()
			target = center + ahead * 6.0 + Vector3.UP * 0.8
			if truck.trailer != null and not bool(truck.trailer.left_behind):
				# Behind and above the trailer, so that the road ahead of the cab stays in view.
				wanted = center + Vector3.UP * 9.0 - ahead.rotated(Vector3.UP,-float(truck.trailer.fold)*0.45) * 21.0
				target = center + ahead * 3.0 + Vector3.UP * 1.0
	if camera_mode in [0,3,4]:
		var offset: Vector3 = (wanted-center).rotated(Vector3.UP,camera_yaw)
		if absf(camera_pitch)>0.001: offset=offset.rotated(side,camera_pitch)
		offset.y *= float(settings_values.get("height",1.0))
		offset.x *= float(settings_values.get("distance",1.0)); offset.z *= float(settings_values.get("distance",1.0))
		wanted = center+offset
	var smooth: float = float(settings_values.get("smoothing",0.55))
	var blend := 1.0 if snap or camera_mode in [1,2] or smooth<=0.01 or bool(settings_values.get("reduced_motion",false)) else 1.0 - exp(-(16.0-13.0*smooth)*delta)
	var pivot: Vector3 = center + Vector3.UP * 1.75
	if camera_mode in [0,3,4]:
		# Keep orbit above the road and resolve both the desired and smoothed positions.
		wanted.y = maxf(wanted.y,center.y+0.65)
		wanted = _camera_clearance(pivot,wanted)
		camera.global_position = _camera_clearance(pivot,camera.global_position.lerp(wanted,blend))
	else:
		camera.global_position = wanted
	if camera.global_position.distance_to(target) > 0.1:
		camera.look_at(target,Vector3.UP)

# Camera-only colliders stream with road chunks; they never interfere with truck dynamics.
func _camera_clearance(pivot: Vector3, desired: Vector3) -> Vector3:
	var ray: Vector3 = desired - pivot
	var length: float = ray.length()
	if length < 0.05 or not is_inside_tree(): return desired
	var axis: Vector3 = ray / length
	var right: Vector3 = axis.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01: right = Vector3.RIGHT
	var up: Vector3 = right.cross(axis).normalized()
	var clear_distance: float = length
	var space := get_world_3d().direct_space_state
	# A five-ray near-plane footprint keeps camera edges from slipping through rocks.
	for offset: Vector3 in [Vector3.ZERO,right*0.26,-right*0.26,up*0.26,-up*0.26]:
		var query := PhysicsRayQueryParameters3D.create(pivot + offset,desired + offset,1024)
		query.hit_back_faces = true
		query.hit_from_inside = true
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			clear_distance = minf(clear_distance,maxf(0.0,(Vector3(hit.position)-pivot-offset).dot(axis)-0.32))
	return pivot + axis * clear_distance

func _update_dashboard() -> void:
	var hints: bool = bool(settings_values.get("tutorial_hints",true))
	var objective := "Stop in the green zone, then press COLLECT CARGO." if hints else "Cargo pickup"
	var status_text := "PICKUP"
	if delivery_phase == "drive":
		var remaining := _way_left()
		var miles: bool = int(settings_values.get("distance_units",0)) == 1
		objective = "%s · %.2f %s" % [_job().name if stops.size()<2 else "%d/%d · %s" % [stop_index+1,stops.size(),_stop().name],remaining/(1609.344 if miles else 1000.0),"mi" if miles else "km"]
		if remaining < 45.0:
			objective = "Stop inside the yellow zone, then press DELIVER CARGO." if hints else "Delivery zone"
			if str(_stop().action) != "deliver": objective = "Stop in the green zone, then press LOAD HERE." if hints else "Cargo pickup"
		status_text = "DELIVERY"
		if bool(_job().get("fast",false)): status_text = TripRules.time_text(_job(),elapsed)
	elif delivery_phase == "quick":
		objective = "%s · Drive where you like" % str(Regions.REGIONS[int(world.region_id)].name)
		status_text = "FREE DRIVE"
	elif delivery_phase == "complete":
		objective = "Delivery complete"
		status_text = "DELIVERED"
	if delivery_phase in ["pickup","drive"] and _is_mission():
		objective = _directions(objective)
		var said: String = happenings.words(truck)
		if not said.is_empty(): objective = said
	var bridge: Dictionary = _road().bridge_info(float(truck.distance_m))
	var action_override := ""
	var need: String = _cargo_need()
	if delivery_phase in ["drive","quick"] and cargo_manifest.original>0:
		if cargo_manifest.can_recover(float(truck.distance_m),_lane()) and absf(float(truck.speed_mps))<1.0 and not bool(truck.rolled_over):
			action_override="PICK UP CARGO";objective="Fallen cargo is near. Pick it up."
		elif not need.is_empty():
			action_override="COVER LOAD" if need=="cover" else ("TIE DOWN" if _fresh_load else "TIGHTEN LOAD")
			objective="Rain is coming in. Cover the load." if need=="cover" else ("Tie the load down before you leave." if _fresh_load else "The load is loose. Tighten it.")
		elif delivery_phase=="drive":
			objective+=" · %d/%d items"%[cargo_manifest.remaining(),cargo_manifest.original]
	if delivery_phase in ["pickup","drive","quick"] and action_override.is_empty() and not str(truck.road_warning).is_empty() and bool(settings_values.get("driving_warnings",true)):
		objective=str(truck.road_warning)
	elif delivery_phase in ["pickup","drive","quick"] and action_override.is_empty() and bool(settings_values.get("driving_warnings",true)):
		var caution: String=weather.warning(float(truck.speed_mps)) if tunnels.cover < 0.4 else ""
		if not caution.is_empty(): objective=caution
	if not bridge.is_empty() and delivery_phase in ["drive","quick"]:
		var active_branch: int = int(truck.get("branch_id"))
		if active_branch > 0:
			status_text = "BYPASS · %d KM/H" % int(bridge.get("branch_speed_kmh",25))
		else:
			status_text = "BRIDGE · %d KM/H · %.1f T" % [int(bridge.get("speed_kmh",25)),float(bridge.get("max_mass_kg",0))/1000.0]
			if truck.has_method("can_choose_detour") and bool(truck.call("can_choose_detour")):
				action_override="TAKE BYPASS"
				objective="A bypass is near. Slow down and press TAKE BYPASS."
		var warning: String = str(truck.bridge_status)
		if not str(traffic.upcoming_bridge_status).is_empty(): warning=str(traffic.upcoming_bridge_status)
		if not warning.is_empty(): objective=warning
	if not str(truck.traffic_status).is_empty() and bridge.is_empty() and delivery_phase in ["drive","quick"]: objective=str(truck.traffic_status)
	if delivery_phase in ["drive","quick"] and bridge.is_empty() and int(truck.branch_id)==0 and int(truck.road_id)==0 and not world.turning_bay_info(float(truck.distance_m)).is_empty():
		status_text = "TURNING BAY · LOW SPEED"
	if message_timer > 0.0 and bool(settings_values.get("notifications",true)): objective = message
	# The action button appears only where it does something.
	var can_act: bool = not action_override.is_empty()
	if delivery_phase == "pickup": can_act = _dock_block() in ["","moving","side","crooked"]
	elif delivery_phase == "drive" and not can_act: can_act = _dock_block() in ["","moving","side","crooked"]
	if action_override.is_empty() and _can_turn_round(): can_act = true; action_override = "TURN ROUND"
	if happenings.can_help(truck): can_act = true; action_override = "HELP THE DRIVER"
	if message_timer <= 0.0 and delivery_phase in ["pickup","drive","quick"]:
		var lead: String = service.directions()
		if not service.hint.is_empty(): objective = service.hint
		elif not lead.is_empty(): objective = lead
	if service.stage == "out" and absf(float(truck.speed_mps)) < 0.5: can_act = true; action_override = "SERVICE"
	if filling >= 0.0: can_act = false; objective = "Filling up. Stay stopped."
	elif not can_act and _at_pump():
		can_act = true; action_override = Kit.t("FILL UP")+" · %d" % _pump_price()
		if message_timer <= 0.0: objective = "Fuel pump. Fill up here."
	if dock.busy():
		can_act = dock.kind != "inspect"; action_override = "SKIP"
		if CargoLedger.TANKS.has(str(_job().cargo)): objective = "%s %d%%" % [Kit.t("Filling the tank" if dock.kind == "load" else ("Emptying the tank" if dock.kind == "unload" else "Checking the load")),roundi(dock.share()*100.0)]
		elif dock.kind == "load": objective = "Loading %d of %d. Stay stopped." % [dock.moved(),dock.items]
		elif dock.kind == "unload" and dock.share() > 0.45: objective = "Unloading %d of %d. Stay stopped." % [dock.moved(),dock.items]
	ui.update_hud({"minimap_rivals":race.points(),"wipers":cockpit.wiping(),"wiper_button":camera_mode==1 and cockpit.glass and (float(weather.soaking)>0.06 or cockpit.wipers>0),"signal":int(truck.signal_way),"hazard":bool(truck.hazard),"signal_lit":bool(truck.signal_lit),"action_available":can_act,"rpm":float(truck.rpm),"redline":float(truck.get_redline_rpm()) if truck.has_method("get_redline_rpm") else 3000.0,"speed_kmh":absf(float(truck.speed_mps))*3.6,"fuel":float(truck.fuel),"cargo_condition":float(truck.cargo_condition),"damage":float(truck.damage),"coins":economy.coins,"distance":float(truck.distance_m) if not _is_mission() else maxf(0.0,float(_job().distance)-_whole_left()),"total":destination if not _is_mission() else float(_job().distance),"status":status_text,"gear":str(truck.gear),"objective":objective,"route_progress":clampf(float(truck.distance_m)/destination,0.0,1.0) if not _is_mission() else clampf(1.0-_whole_left()/maxf(1.0,float(_job().distance)),0.0,1.0),"frame_rate":Engine.get_frames_per_second(),"camera":camera_mode,"headlights":headlights,"quality":quality,"phase":delivery_phase,"minimap_points":minimap_points,"minimap_branches":minimap_branches,"minimap_roads":Guide.roads(int(world.region_id)),"minimap_way":_way_line if service.goal.is_empty() else service.line(),"minimap_heading":atan2(-truck.global_transform.basis.z.x,truck.global_transform.basis.z.z),"minimap_places":_map_marks(),"minimap_position":Vector2(truck.position.x,truck.position.z),"action_label":action_override if not action_override.is_empty() else ("COLLECT CARGO" if delivery_phase == "pickup" else ("GARAGE" if delivery_phase == "complete" else ("LOAD HERE" if delivery_phase == "drive" and str(_stop().action) != "deliver" else "DELIVER CARGO"))),"cargo":_job().cargo})

# --- Fuel pumps ---------------------------------------------------------------

## Standing at one of the pumps of the map with room in the tank.
func _at_pump() -> bool:
	if filling >= 0.0 or float(truck.fuel) > 97.0 or absf(float(truck.speed_mps)) > 0.6 or not bool(run_rules.get("fuel_sim",true)) or bool(truck.rolled_over): return false
	for p: Dictionary in world.map.place_on(int(truck.road_id)):
		if str(p.kind) == "pump" and absf(float(p.s)-float(truck.distance_m)) < Dock.HALF_LENGTH and float(truck.lateral_m)*float(p.side) > -2.0: return true
	return false

## Free driving pays nothing and costs nothing.
func _pump_price() -> int: return 0 if delivery_phase == "quick" else economy.fuel_price(truck.model_id,float(truck.fuel))

func _step_pump(delta: float) -> void:
	if filling < 0.0: return
	if absf(float(truck.speed_mps)) > 0.6: filling = -1.0; _notify("The truck moved, so the filling stopped."); return
	filling -= delta
	if filling > 0.0: return
	filling = -1.0
	truck.fuel = 100.0 if delivery_phase == "quick" else economy.buy_fuel(truck.model_id,float(truck.fuel))
	_notify("The tank is full." if float(truck.fuel) > 99.0 else "That is all your coins could buy.")
	_autosave_now(); _update_dashboard()

# --- The way over the road network ---------------------------------------------

var _way_line: PackedVector2Array = PackedVector2Array()
var _legs_after: Array = [] # metres between the later stops of a mission

func _way_left() -> float:
	if not _is_mission(): return absf(_target()-float(truck.distance_m))
	guide.closed = happenings.closed()
	guide.update(int(world.region_id),int(truck.road_id),float(truck.distance_m),_target_spot())
	return guide.left()

## Metres to the end of the mission, with every stop that is still to come.
func _whole_left() -> float:
	var sum: float = _way_left() if delivery_phase != "pickup" else 0.0
	for i in range(stop_index if delivery_phase == "pickup" else stop_index+1,stops.size()):
		var from: Dictionary = created_job.start if i == 0 else stops[i-1]
		if int(from.road) != int(stops[i].road) or absf(float(from.s)-float(stops[i].s)) > 1.0 or int(from.region) != int(stops[i].region): sum += Missions.metres(Missions.route(from,stops[i]))
	return sum

## What the driver reads: the next turn when it is near, otherwise the next place.
func _directions(otherwise: String) -> String:
	var metres: float = _way_left()
	_guide_timer -= 1.0
	if _guide_timer <= 0.0: _guide_timer = 8.0; _way_line = guide.line(int(world.region_id))
	if metres < 45.0 and guide.gate < 0: return otherwise
	if guide.wrong_way(float(truck.speed_mps),float(truck.heading_error)): return "Wrong way. Stop, then press TURN ROUND."
	if _can_turn_round(): return "The next stop is behind you. Press TURN ROUND."
	if guide.gate >= 0 and int(world.map.roads[int(truck.road_id)].gate) == guide.gate:
		var there: String = Kit.t(str(Regions.REGIONS[guide.gate].name)); var mouth: float = -tunnels.depth()
		if mouth <= 0.0: return "%s %s" % [Kit.t("Tunnel to"),there]
		if mouth < 900.0: return "%s %d m · %s" % [Kit.t("Tunnel in"),roundi(mouth/10.0)*10,there]
	var next: Dictionary = guide.turn(int(world.region_id))
	if not next.is_empty() and float(next.in) < 450.0 and float(next.side) != 0.0:
		return "%s %d m · %s" % [Kit.t("Turn left in" if float(next.side) < 0.0 else "Turn right in"),roundi(float(next.in)/10.0)*10,Kit.t(str(world.map.roads[int(next.road)].name))]
	return otherwise

func _map_marks() -> Array:
	var out: Array = []
	if _is_mission():
		for i in stops.size():
			if int(stops[i].region) != int(world.region_id): continue
			var at: Vector3 = world.map.line(int(stops[i].road))[clampi(roundi(float(stops[i].s)/5.0),0,world.map.line(int(stops[i].road)).size()-1)]
			out.append([Vector2(at.x,at.z),2 if i == stop_index and delivery_phase == "drive" else (0 if i < stop_index else 1)])
	if not service.goal.is_empty() and int(service.goal.region) == int(world.region_id):
		var at: Vector3 = world.map.line(int(service.goal.road))[roundi(float(service.goal.s)/5.0)]; out.append([Vector2(at.x,at.z),2])
	return out

## The truck is in another region now, still inside the tunnel. region_swap.gd has moved everything.
func arrived_in(to: int, _from: int) -> void:
	last_region = to
	var kind: int = _trip_weather(to)
	# Free driving keeps the weather that was chosen, where such weather exists.
	if delivery_phase == "quick" and WeatherScript.SKIES[to].any(func(part: Dictionary) -> bool: return part.has(int(quick_config.get("weather",0)))): kind = int(quick_config.get("weather",0))
	weather.reset(to,kind)
	if delivery_phase != "quick": weather.set_time(TripRules.time_of_day(journey_id))
	guide.clear(); _guide_timer = 0.0; smooth.pause(3.0)
	if delivery_phase == "drive": _set_checkpoint(-1.0,false)
	var jobs: Array[Callable] = [_refresh_route_map,_build_minimap,_show_cargo]
	for file: String in life.files(): jobs.append(life._scene.bind(file))
	if delivery_phase == "drive": jobs.append(_show_stop)
	jobs.append(func() -> void: _notify("%s %s" % [Kit.t("Welcome to"),Kit.t(str(Regions.REGIONS[to].name))],4.0))
	jobs.append(_autosave_now)
	tunnels.soon(jobs)
	tunnels.region_changed.emit(to,kind,int(weather.time_of_day))

## While goods go on or off, the outside camera turns to the workers and back again afterwards.
var _watching: bool = false
func _watch_dock(delta: float) -> void:
	if camera_mode != 0: _watching = false; return
	if dock.busy() == _watching and not _watching: return
	if dock.busy() and not _watching: _watching = true
	var turned: float = 0.0
	if dock.busy():
		var spot: Dictionary = _target_spot()
		turned = -2.35*float(spot.side)*(1.0 if cos(float(truck.heading_error)) >= 0.0 else -1.0)
	camera_yaw = lerpf(camera_yaw,turned,1.0-exp(-2.2*delta))
	if not dock.busy() and absf(camera_yaw) < 0.03: camera_yaw = 0.0; _watching = false
