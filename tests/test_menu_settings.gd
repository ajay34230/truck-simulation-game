extends SceneTree
const Help=preload("res://tests/dock_help.gd")
const M = preload("res://scenes/main.tscn")
const S = preload("res://scripts/settings_manager.gd")
const J = preload("res://scripts/journey_store.gd")
var failures: int = 0
var main
func _initialize() -> void: call_deferred("_run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func buttons(node: Node, label: String) -> Array:
	var found: Array = []
	if node is Button and str(node.text).strip_edges().to_lower() == label.to_lower(): found.append(node)
	for child in node.get_children(): found.append_array(buttons(child,label))
	return found
func click(label: String, layer: Node = null) -> bool:
	var list: Array = buttons(layer if layer else main.front,label)
	for b in list:
		if not b.disabled and b.is_visible_in_tree():
			b.pressed.emit(); return true
	return false
func card(title: String) -> bool:
	var there: Array = main.front.find_children("Card*","Button",true,false).filter(func(b: Node) -> bool: return str(b.get_meta("card",""))==title and b.is_visible_in_tree())
	if not there.is_empty(): there[0].pressed.emit()
	return not there.is_empty()
func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main = M.instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	check(click("PLAY") and main.delivery_phase=="menu" and main.menu_page=="play","PLAY offers the three ways to drive")
	main._open_page("home")
	for page: String in ["play","career","contracts","map","garage","quick_drive","achievements","profile","help","credits","privacy"]:
		main._menu_request("navigate",{"page":page}); await process_frame
		check(main.menu_page == page,"page navigation: "+page)
	main._open_page("home")
	check(click("Settings"),"Settings navigation button emits")
	await process_frame
	check(main.is_settings_open and main.settings_ui.is_open(),"categorized settings overlay opens")
	for category in main.settings.schema:
		main.settings_ui._select_category(str(category.id)); await process_frame
		check(main.settings_ui.is_open() and main.settings_ui._category==str(category.id),"settings category: "+str(category.id))
	var old: Dictionary = main.settings.values.duplicate(true)
	var schema_check = S.new()
	var total_settings: int = 0
	for category in schema_check.schema:
		for spec in category.options:
			total_settings += 1
			check(schema_check.is_valid(str(spec.key),spec.default),"valid default: "+str(spec.key))
	print("Settings validated: %d" % total_settings)
	check(main.settings_ui.set_draft_value("fps_limit",45),"FPS draft accepts valid supported value")
	main.settings_ui._changed("fps_limit",45)
	check(Engine.max_fps == 45 and main.settings.values.fps_limit==45,"a graphics change is used and saved at once")
	check(main.settings_ui.can_undo_graphics() and FileAccess.file_exists(S.TRIAL_PATH),"the old picture is one tap away and kept safe")
	var crashed = S.new(); crashed.load_settings()
	check(crashed.recover_trial() and crashed.values.fps_limit==old.fps_limit,"after a crash the next start brings the old picture back")
	main.settings_ui.undo_graphics()
	check(Engine.max_fps == old.fps_limit and not main.settings_ui.can_undo_graphics(),"Undo restores the picture")
	main.settings_ui._changed("fps_limit",45); main._process(13.0)
	check(not FileAccess.file_exists(S.TRIAL_PATH) and not S.new().recover_trial(),"after some seconds the new picture counts as safe")
	var reload = S.new(); reload.load_settings()
	check(reload.values.fps_limit==45 and Engine.max_fps==45,"chosen FPS persists across manager reload")
	check(not main.settings.set_values({"fps_limit":1234}),"reject invalid setting")
	main._settings_request("apply",{"values":{"button_size":2,"left_handed":true,"button_opacity":0,"speed_units":1,"distance_units":1,"hud_opacity":0.7,"minimap_visible":false,"fps_counter":true,"fuel_visible":false,"text_size":2,"fov":75.0,"master_volume":0.0,"difficulty":2,"fuel_sim":false,"vehicle_damage":false,"cargo_damage":false,"traffic_density":0,"steering_assist":false}})
	check(absf(main.camera.fov-75.0)<0.01 and main.engine_audio.volume_db < -80.0,"camera and audio runtime bindings")
	main._settings_request("back",{})
	main._menu_request("navigate",{"page":"contracts"})
	main._menu_request("start_contract",{"index":0})
	check(main.delivery_phase=="pickup" and main.run_rules.fuel_sim==false and main.run_rules.reward_multiplier<1.0,"career settings frozen with reduced reward multiplier")
	Help.pick_up(main)
	check(main.delivery_phase=="drive" and main.journeys.has_valid(main.journey_slot),"pickup auto-saved journey")
	main.truck.reset_at(1000.0); main.truck.fuel=77.0; main.elapsed=63.0
	var identifier: String = main.journey_id
	check(main._save_journey(1,false),"manual save second slot")
	main._toggle_pause()
	check(main.paused,"pause active")
	main._menu_request("navigate",{"page":"truck_status"}); main._menu_request("navigate",{"page":"pause"}); main._menu_request("resume",{})
	check(not main.paused,"pause submenu and resume")
	main._menu_request("main_menu",{})
	check(click("PLAY") and card("Continue") and main.delivery_phase=="drive" and main.journey_id==identifier,"PLAY, Continue continues the valid snapshot")
	main._menu_request("main_menu",{})
	main._load_journey(1)
	check(main.delivery_phase=="drive" and absf(main.truck.distance_m-1000.0)<0.01 and absf(main.elapsed-63.0)<0.01 and main.journey_id==identifier,"load restores saved route distance, elapsed and ID")
	check(main.ui._hud["speed_unit"].text=="mph" and not main.ui._hud["minimap"].visible and not main.ui._hud["fuel_row"].visible,"HUD live settings applied")
	main._settings_request("apply",{"values":{"difficulty":0,"fuel_sim":true}})
	check(main.run_rules.difficulty==2 and main.run_rules.fuel_sim==false,"mid-run gameplay setting cannot alter locked reward rules")
	main.truck.reset_at(main.destination); main.truck.fuel=100.0; main.truck.damage=0.0; main.truck.cargo_condition=100.0
	var prior: int = main.economy.coins
	Help.hand_over(main)
	check(main.delivery_phase=="complete" and main.economy.coins>prior and main.economy.xp>0 and main.economy.has_completed_journey(identifier),"delivery completion rewards XP/coins and records ID")
	check(not main.journeys.has_valid(0) and not main.journeys.has_valid(1),"completion removes duplicate slot copies")
	var duplicate: Dictionary = main.economy.complete_detailed(0,100,0,100,63,1.0,2500,identifier)
	check(not duplicate.ok and duplicate.reward==0,"duplicate reward blocked")
	main._menu_request("garage",{})
	main.economy.coins=4000
	main._menu_request("upgrade_component",{"index":0,"component":"engine"})
	check(main.economy.component_level(0,"engine")==1 and main.economy.component_level(0,"brakes")==0,"independent garage component upgrade")
	var color: String = main.economy.COLORS[2]
	main._menu_request("color_truck",{"index":0,"color":color})
	check(main.economy.truck_catalog()[0].color==color,"garage color persistence")
	main.economy.record_condition(0,25.0); main._menu_request("repair_truck",{"index":0})
	check(main.economy.truck_catalog()[0].damage==0.0,"garage repair")
	prior=main.economy.coins
	main._menu_request("quick_start",{"truck":0,"start":2500.0,"cargo_kg":200,"traffic":0,"fuel":false,"damage":false})
	check(main.delivery_phase=="quick" and main.truck.distance_m==2500.0 and main.truck.cargo_kg==200.0 and main.traffic.density==0,"Quick Drive configuration applied")
	main._physics_process(1.0/30.0)
	check(main.economy.coins==prior and main.truck.fuel==100.0 and main.truck.damage==0.0,"Quick Drive cannot earn career coins")
	main._menu_request("abandon",{})
	check(main.delivery_phase=="menu","abandon returns to main menu")
	for own in [3,7]:
		main.economy.owned[own]=true; main._menu_request("quick_start",{"truck":own,"start":0.0,"cargo_kg":500,"traffic":0,"fuel":false,"damage":false})
		check(main.delivery_phase=="quick" and int(main.truck.model_id)==own and int(main.quick_config.truck)==own,"every owned truck can drive freely, truck %d"%own)
		check(main._save_journey(main.journey_slot,false),"and be saved"); main._menu_request("main_menu",{}); main._menu_request("continue",{"slot":main.journey_slot})
		check(main.delivery_phase=="quick" and int(main.truck.model_id)==own,"and be opened again")
		main._menu_request("abandon",{}); main.economy.owned[own]=false
	main._open_page("home")
	var before_reset: int = main.economy.coins
	check(click("Settings"),"settings open for new game")
	main.settings_ui._select_category("storage")
	check(click("New game",main.settings_ui) and main.economy.coins==before_reset,"new-game confirmation prevents immediate deletion")
	check(click("Delete all and start",main.settings_ui),"confirm reset button")
	check(main.economy.coins==400 and main.economy.xp==0 and main.economy.completed==0,"confirmed career reset resets progress")
	print("RESULT failures=%d" % failures)
	main.free(); quit(1 if failures else 0)
