extends SceneTree
const Help=preload("res://tests/dock_help.gd")
## Walks the real menu with real button presses: few first choices, nothing
## lost, nothing pretended, back works everywhere, Hindi is complete.
const M = preload("res://scenes/main.tscn")
const Kit = preload("res://scripts/menu_kit.gd")
const Hindi = preload("res://scripts/hindi_text.gd")
const Sounds = preload("res://scripts/game_audio.gd")
const TAB_PATHS := {
	"play":["PLAY"], "contracts":["PLAY","Choose a job"], "quick_missions":["PLAY","Choose a job","Short jobs"], "quick_drive":["PLAY","Free drive"], "map":["Map"], "garage":["Garage"],
	"career":["Profile"], "company":["Profile","Company"], "achievements":["Profile","Awards"], "profile":["Profile","Driver"]
}
const TRIP_PATHS := {"world_map":["Map"], "delivery_details":["Trip"], "truck_status":["Truck"]}
## Every action of the old menu. new_game is now reset_career in Settings, More.
const OLD_ACTIONS := ["continue","reset_career","quick_start","map_region","start_contract","difficulty","select_truck","preview_truck","buy_truck","sell_truck","upgrade_component","color_truck","secure_cargo","repair_component","repair_truck","settings","resume","restart_delivery","save_journey","recover","abandon","main_menu","next_contract","garage","exit","navigate","load_journey","delete_journey","export_slot","import_slot","credits","apply","back"]
const NEW_ACTIONS := ["set_graphics","select_contract","help","copy_code","paste_code","select_offer","new_offers","start_offer","buy_body","fit_body"]
const LATIN_OK := ["BEYOND","ROADS","Beyond","Roads","Godot","Engine","MIT","RPM","XP","FPS","KB","Language","English","Ultra","Escape","Space","Start","min","Off","pad","Lite","kmh","mph"]
var failures: int = 0
var main
var seen: Dictionary = {}
var components: Dictionary = {}
var repairs: Dictionary = {}
var colors: Dictionary = {}

func _initialize() -> void: call_deferred("_run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func all_buttons(node: Node, found: Array[Button] = []) -> Array[Button]:
	if node is Button and node.is_visible_in_tree(): found.append(node)
	for child in node.get_children(): all_buttons(child,found)
	return found
func texts(node: Node, found: Array[String] = []) -> Array[String]:
	if (node is Label or node is Button) and node.is_visible_in_tree() and not str(node.text).is_empty(): found.append(str(node.text))
	for child in node.get_children(): texts(child,found)
	return found
func layer() -> Node: return main.settings_ui if main.is_settings_open else main.front
func press(label: String) -> bool:
	var wanted: String = Kit.t(label)
	for button in all_buttons(layer()):
		if (button.text == wanted or str(button.get_meta("card","")) == label or (label == "Profile" and button.name == "ProfileButton")) and not button.disabled:
			button.pressed.emit(); return true
	return false
func follow(path: Array) -> bool:
	for step in path: if not press(step): return false
	return true
func note(action: String, payload: Dictionary) -> void:
	seen[action] = true
	if action == "upgrade_component": components[payload.component] = true
	if action == "repair_component": repairs[payload.component] = true
	if payload.has("color"): colors[payload.color] = true
func android_back() -> void: main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
## Leaves the random missions and picks the first job of the fixed list.
func press_main_job() -> void:
	for button in all_buttons(layer()):
		if button.has_meta("job") and int(button.get_meta("job")) == main.economy.selected_contract: button.pressed.emit(); return
func home() -> void:
	if main.is_settings_open: main.settings_ui.hide_settings(); main.is_settings_open = false
	main._return_to_menu("home")
func rich() -> void:
	main.economy.coins = 90000
	main.economy.own(2)
	main.economy.selected_truck = 0
	for i in 2:
		main.economy.record_condition(i,30.0)
		main.economy.record_component_wear(i,{"engine":40.0,"tyres":25.0})
func clear_slots() -> void:
	for i in 3: main.journeys.delete_slot(i)

## Presses every enabled button of a page once, each time from a fresh page.
func press_all(open: Callable, skip: Array = []) -> void:
	open.call()
	var count: int = all_buttons(layer()).size()
	for i in count:
		if i%6 == 0: await process_frame # so many pages at once would fill the engine's message queue
		open.call()
		var list := all_buttons(layer())
		if i >= list.size() or list[i].disabled or skip.has(list[i].text): continue
		var toggles: bool = list[i].toggle_mode
		if toggles: list[i].button_pressed = not list[i].button_pressed
		else: list[i].pressed.emit()
		var question: Node = main.settings_ui._modal if main.is_settings_open else main.front._dialog
		if is_instance_valid(question):
			var answers := all_buttons(question)
			answers[-1].pressed.emit()

func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main = M.instantiate(); root.add_child(main); root.size = Vector2i(960,540); await process_frame
	main.set_process(false); main.set_physics_process(false)
	main.front.request.connect(note); main.settings_ui.request.connect(note)
	clear_slots()

	# First level and taps to driving.
	home()
	var first := all_buttons(main.front)
	check(first.size() <= 5 and first.size() >= 2,"first level has %d choices" % first.size())
	var biggest: Button = first[0]
	for button in first: if button.size.x*button.size.y > biggest.size.x*biggest.size.y: biggest = button
	check(biggest.text == "PLAY","PLAY is the biggest button")
	check(press("PLAY") and all_buttons(main.front).filter(func(b): return b.has_meta("card")).size() == 3,"PLAY offers three cards")
	check(press("Next job") and main.delivery_phase == "pickup","new player drives after 2 taps")
	main._menu_request("main_menu",{})
	check(press("PLAY") and press("Continue") and main.delivery_phase == "pickup","saved trip drives after 2 taps")
	home(); clear_slots()

	# Every page by real buttons, and Android back from each of them.
	for page: String in TAB_PATHS:
		home()
		check(follow(TAB_PATHS[page]) and main.menu_page == page,"reach "+page)
		for i in 2: if main.menu_page != "home": android_back()
		check(main.menu_page == "home" and main.delivery_phase == "menu","back from "+page)
	for tab: Array in main.settings_ui.TABS:
		home(); press("Settings")
		check(press(str(tab[1])) and main.settings_ui._tab() == tab[0],"reach settings tab "+str(tab[1]))
		android_back()
		check(not main.is_settings_open and main.menu_page == "home","back from settings tab "+str(tab[1]))
	for item: Array in [["How to drive","help"],["About & privacy","credits"]]:
		home(); follow(["Settings","More",item[0]])
		check(main.menu_page == item[1],"reach "+str(item[1]))
		android_back()
		check(main.is_settings_open and main.settings_ui._tab() == "more","back from %s to settings" % item[1])
		android_back()
		check(main.menu_page == "home" and not main.is_settings_open,"second back from %s reaches home" % item[1])
	home(); android_back()
	check(is_instance_valid(main.front._dialog),"back on home asks before exit")
	android_back()
	check(not is_instance_valid(main.front._dialog) and main.menu_page == "home","back closes the question")
	follow(["PLAY","Choose a job"]); press_main_job(); press("START"); android_back()
	check(main.paused and main.menu_page == "pause","back while driving pauses")
	for page: String in TRIP_PATHS:
		check(follow(TRIP_PATHS[page]) and main.menu_page == page,"reach "+page+" while paused")
		android_back()
		check(main.menu_page == "pause","back from "+page)
	follow(["Settings","More","How to drive"]); android_back(); android_back()
	check(main.menu_page == "pause" and not main.is_settings_open,"help during a trip returns to pause")
	android_back()
	check(not main.paused and main.delivery_phase == "pickup","back on pause continues the trip")

	# Press everything there is. Exit is checked apart because it ends the test.
	rich(); clear_slots()
	main.front.request.disconnect(main._menu_request)
	home(); android_back(); press("Exit")
	main.front.confirm_exit(); press("Exit")
	main.front.request.connect(main._menu_request)
	check(seen.has("exit"),"exit reachable from home")
	for page: String in TAB_PATHS:
		for i in (4 if page == "garage" else 2):
			await press_all(func():
				home(); rich(); clear_slots(); main.front._more = i == 1
				follow(TAB_PATHS[page])
				if page == "garage":
					press(["Upgrade","Body","Repair","Paint"][i]))
	for truck_index in [1,2]:
		await press_all(func():
			home(); rich(); clear_slots(); press("Garage"); main.front._preview(truck_index))
	# The second truck is owned and open, so other bodies can be bought and put on.
	await press_all(func(): home(); rich(); clear_slots(); main.economy.bodies[1] = ["box"]; press("Garage"); main.front._garage_tab = "body"; main.front._preview(1))
	var start_trip := func():
		home(); rich(); clear_slots(); follow(["PLAY","Choose a job"]); press_main_job(); press("START"); Help.pick_up(main)
	var load_plan := func():
		home(); rich(); clear_slots(); follow(["PLAY","Choose a job"]); press_main_job(); press("START"); main.truck.reset_at(0.0); main._action()
	await press_all(func(): load_plan.call())
	for path: Array in [[],["Map"],["Trip"],["Truck"],["Graphics"]]:
		await press_all(func(): start_trip.call(); main._toggle_pause(); follow(path))
	await press_all(func():
		start_trip.call(); main.truck.reset_at(main.destination); Help.hand_over(main))
	home(); start_trip.call(); main._save_journey(0,false); home(); follow(["PLAY","Continue"])
	for tab: Array in main.settings_ui.TABS:
		var open_tab := func(in_trip: bool):
			start_trip.call(); main._save_journey(0,false)
			if in_trip: main._toggle_pause()
			else: home()
			press("Settings"); press(str(tab[1])); press("Advanced")
		for in_trip in ([false,true] if tab[0] == "more" else [false]): await press_all(open_tab.bind(in_trip),["Exit game"])
	home(); press("Settings"); press("Graphics"); main.settings_ui._changed("fps_limit",45)
	home(); press("Settings"); press("Graphics"); main.settings_ui._changed("fps_limit",30)
	check(main.settings.values.fps_limit == 30 and press("Undo") and main.settings.values.fps_limit == 45,"a graphics change can be undone by button")
	seen.erase("exit"); main.settings_ui.request.disconnect(main._settings_request)
	follow(["More","Exit game","Exit"])
	main.settings_ui.request.connect(main._settings_request)
	var missing: Array = (OLD_ACTIONS+NEW_ACTIONS).filter(func(a): return not seen.has(a))
	check(missing.is_empty(),"every action is reachable by pressing buttons; missing: "+str(missing))
	check(components.size() == 7 and repairs.size() >= 2 and colors.size() == main.economy.COLORS.size(),"all 7 upgrades, part repairs and %d paints reachable" % colors.size())
	check(main.unhandled_actions.is_empty(),"no action falls through: "+str(main.unhandled_actions))

	# Every setting has a control, and the control changes the saved value.
	# The tilt settings show only while tilting is chosen, so it is.
	main._settings_request("apply",{"values":main.settings.default_values().merged({"steering_mode":2},true)})
	home(); press("Settings")
	var found: Dictionary = {}
	var dead: Array = []
	for tab: Array in main.settings_ui.TABS:
		press(str(tab[1])); press("Advanced")
		var stack: Array = [main.settings_ui._content]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			stack.append_array(node.get_children())
			if node.has_meta("setting"): found[node.get_meta("setting")] = node
		for key: String in found.keys():
			if not is_instance_valid(found[key]) or key in ["language","steering_mode"]: continue
			var control: Control = found[key]
			var spec: Dictionary = main.settings.get_spec(key)
			var before: Variant = main.settings.values[key]
			if spec.kind == "bool": control.button_pressed = not control.button_pressed
			elif spec.kind == "choice": control.step(1)
			else:
				var slider: HSlider = control.get_child(0)
				slider.value = slider.min_value if slider.value > (slider.min_value+slider.max_value)*0.5 else slider.max_value
			if main.settings.values[key] == before: dead.append(key)
			main.settings_ui._rebuild_now()
			await process_frame # a page a frame, as in play: all in one frame fills the engine's message queue
			found[key] = null
			main.settings_ui._select_category(tab[2][0])
			stack = [main.settings_ui._content]
			while not stack.is_empty():
				var node: Node = stack.pop_back()
				stack.append_array(node.get_children())
				if node.has_meta("setting") and found.get(node.get_meta("setting"),node) != null: found[node.get_meta("setting")] = node
	var hidden: Array = main.settings.values.keys().filter(func(k): return not found.has(k))
	check(hidden.is_empty(),"all %d settings are on a page; hidden: %s" % [main.settings.values.size(),hidden])
	press("Controls"); main.settings_ui._changed("steering_mode",1); await process_frame; await process_frame
	check(int(main.settings.values.steering_mode)==1 and main.settings_ui._content.find_children("*","",true,false).all(func(n: Node) -> bool: return not str(n.get_meta("setting","")).begins_with("tilt_")),"with the wheel chosen the tilt settings are away")
	check(dead.is_empty(),"every setting control saves its value; dead: "+str(dead))
	main._settings_request("apply",{"values":main.settings.default_values()})

	# Built placeholders do the real thing.
	home()
	for id in 10:
		main._set_region(id)
		var stops: Array = main._route_stops()
		check(stops.size() >= 3 and float(stops[-1].distance) >= float(main.world.total_length)-20.0 and stops.any(func(s): return absf(float(s.distance)-float(main.world.bridges()[0].start)) < 0.1),"map stops of region %d come from the world" % id)
	main._set_region(0)
	start_trip.call(); main.truck.reset_at(1500.0); main._toggle_pause(); press("Map")
	var maps: Array = main.front.find_children("*","Control",true,false).filter(func(c): return c is NetMap)
	check(maps.size() == 1 and maps[0].truck.distance_to(Vector2(main.truck.position.x,main.truck.position.z)) < 0.1,"trip map shows the truck where it is")
	main._save_journey(0,false)
	main._settings_request("copy_code",{"slot":0})
	var code: String = main.last_trip_code
	main._settings_request("paste_code",{"slot":2,"code":code})
	check(code.begins_with("BR1-") and main.journeys.load_snapshot(2).get("journey_id","") == main.journey_id,"trip code moves a trip to another slot")
	main._settings_request("paste_code",{"slot":1,"code":code.left(code.length()-9)+"AAAAAAAA="})
	main._settings_request("paste_code",{"slot":1,"code":"hello"})
	check(not main.journeys.has_valid(1),"broken trip codes are refused")
	main._resume()
	main.ui.configure_settings({"steering_mode":2}); main.ui.show_hud()
	check(not main.ui.apply_tilt(Vector3.ZERO,0.03) and main.ui._wheel.visible,"without a tilt sensor the wheel stays")
	for i in 60: main.ui.apply_tilt(Vector3(4.0,-8.9,0.0),0.033)
	check(main.ui.steering > 0.6 and main.ui._wheel.turn > 0.6,"right side down steers right")
	for i in 60: main.ui.apply_tilt(Vector3(-4.0,-8.9,0.0),0.033)
	check(main.ui.steering < -0.6,"left side down steers left")
	main.ui._reset_holds()
	check(main.settings.pad_action_for(JOY_BUTTON_Y,main.settings.values) == "pad_camera","controller button map")
	var pad := InputEventJoypadButton.new(); pad.pressed = true; pad.button_index = JOY_BUTTON_Y
	var view: int = main.camera_mode
	main._unhandled_input(pad)
	check(main.camera_mode != view,"controller button changes the view")
	pad.button_index = JOY_BUTTON_START; main._unhandled_input(pad)
	check(main.paused,"controller Start pauses")
	pad.button_index = JOY_BUTTON_B; main._unhandled_input(pad)
	check(not main.paused,"controller B goes back")
	press("x")
	var loud: Dictionary = Sounds.targets({"master_volume":1.0,"music_volume":0.5,"ambience_volume":0.6},true,20.0,2)
	check(loud.music > 0.0 and loud.wind > 0.3 and loud.rain > 0.5 and Sounds.targets({"mute":true},true,20.0,2).rain == 0.0,"music, wind and rain follow settings and weather")
	check(main.sounds.music.stream.get_length() > 15.0 and main.sounds.music.stream.loop,"music loop is present")

	# Reverse with the real truck: R plus gas goes back, brake holds in D.
	start_trip.call(); main.truck.reset_at(600.0)
	main.ui._mouse_holds["brake"] = true; main.ui._refresh_holds()
	for i in 60: main._physics_process(1.0/30.0)
	check(absf(main.truck.speed_mps) < 0.05,"brake holds the truck in D")
	main.ui._reset_holds(); main._set_drive_mode("R")
	main.ui._mouse_holds["throttle"] = true; main.ui._refresh_holds()
	for i in 60: main._physics_process(1.0/30.0)
	check(main.truck.speed_mps < -0.5 and main.truck.gear == "R","R and gas drives backwards")
	main._set_drive_mode("D")
	check(main.ui.drive_mode == "R","no change to D while rolling back")
	main._update_dashboard()
	check(main.ui._hud["gear"].text == str(main.truck.gear) and absf(main.ui._hud["gauge"].rpm-float(main.truck.rpm)) < 5.0,"gauge shows the truck's own gear and RPM")
	main.ui._reset_holds()

	# Full slots: the game offers a way on instead of a dead end.
	home(); clear_slots()
	for i in 3: follow(["PLAY","Choose a job"]); press_main_job(); press("START"); main._menu_request("main_menu",{})
	follow(["PLAY","Choose a job"]); press_main_job(); press("START")
	check(main.delivery_phase == "menu" and is_instance_valid(main.front._dialog) and press("Replace") and main.delivery_phase == "pickup","full trip slots can be replaced on the spot")

	# Honest words, and complete Hindi.
	var in_service := func(): main.economy.coins = 90000; main.truck.damage = 40.0; main.truck.component_wear["tyres"] = 75.0; main.service.tow(); main.service._go("closing"); main.service._go("choose")
	var english: Array[String] = []
	var visit := func(sink: Array[String]):
		var open_pages: Array[Callable] = [func(): home()]
		for page: String in TAB_PATHS: open_pages.append(func(): home(); follow(TAB_PATHS[page]))
		for page: String in ["contracts","quick_missions","quick_drive"]: open_pages.append(func(): home(); main.front._more = true; follow(TAB_PATHS[page]))
		for tab_name in ["Body","Repair","Paint"]: open_pages.append(func(): home(); follow(["Garage",tab_name]))
		for i in 13: open_pages.append(func(): home(); follow(["PLAY","Choose a job"]); main._select_contract(i))
		for i in 10: open_pages.append(func(): home(); main._set_region(i); follow(["Map"]))
		for tab: Array in main.settings_ui.TABS: open_pages.append(func(): home(); follow(["Settings",tab[1],"Advanced"]))
		for title in ["How to drive","About & privacy","New game","Exit game"]: open_pages.append(func(): home(); follow(["Settings","More",title]))
		for path: Array in [[],["Map"],["Trip"],["Truck"],["Restart"],["Give up job"]]: open_pages.append(func(): start_trip.call(); main._toggle_pause(); follow(path))
		open_pages.append(func(): start_trip.call(); main.truck.reset_at(main.destination); Help.hand_over(main))
		open_pages.append(func(): load_plan.call())
		for tab: Array in ServicePage.TABS: open_pages.append(func(): start_trip.call(); in_service.call(); ServicePage.tab = str(tab[0]); main._open_page("service"))
		open_pages.append(func(): start_trip.call(); in_service.call(); main._menu_request("service_all",{}); main._menu_request("service_toggle",{"list":"levels","key":"engine"}); main._menu_request("service_start",{}))
		open_pages.append(func(): start_trip.call(); main._finish_delivery(false,"The truck broke down, the fuel ran out or the cargo was destroyed."))
		for open in open_pages:
			await process_frame # so many pages at once would fill the engine's message queue
			open.call(); texts(layer(),sink)
			for stepper in layer().find_children("*","HBoxContainer",true,false):
				if stepper is Kit.Stepper: for item in stepper.items: sink.append(Kit.t(str(item)))
	clear_slots()
	await visit.call(english)
	var pretend: Array = english.filter(func(t): return t.to_lower().contains("unavailable") or t.to_lower().contains("this trial") or t.contains("not available") or t.contains("%"+"s") or t.contains("%"+"d"))
	check(pretend.is_empty() and english.size() > 400,"no page says a feature is missing (%d texts read): %s" % [english.size(),pretend])
	main._settings_request("apply",{"values":{"language":1,"text_size":1}})
	check(TranslationServer.get_locale() == "hi","Hindi is a real choice")
	var hindi: Array[String] = []
	await visit.call(hindi)
	var word := RegEx.create_from_string("[A-Za-z]{3,}")
	var address := RegEx.create_from_string("(freesound|creativecommons)\\.org[A-Za-z0-9./-]*")
	var untranslated: Dictionary = {}
	for text in hindi:
		# Makers' names and web addresses stay as their owners write them.
		for hit in word.search_all(address.sub(text.replace(SoundBank.MAKERS,""),"",true)):
			if not LATIN_OK.has(hit.get_string()): untranslated[text.left(70)] = true
		if text.contains("#"): untranslated[text.left(70)] = true
	var literal := RegEx.create_from_string("(?:_notify|_feedback|show_feedback)\\(\"([^\"]+)\"|(?:objective|status_text|action_override)\\s*:?=\\s*\"([^\"]+)\"|\"([A-Z][^\"]{3,})\" if hints")
	for hit in RegEx.create_from_string("(?:hint = |_notify\\(|_feedback\\(|return )\"([A-Z][^\"%]{5,})\"").search_all(FileAccess.get_file_as_string("res://scripts/service_centre.gd")):
		if Kit.t(hit.get_string(1)) == hit.get_string(1): untranslated[hit.get_string(1)] = true
	for hit in literal.search_all(FileAccess.get_file_as_string("res://scripts/main.gd")):
		var text: String = (hit.get_string(1)+hit.get_string(2)+hit.get_string(3)).replace("%d","5").replace("%.1f","5.0").replace("%.2f","5.0").replace("%s · ","")
		if not text.contains("%s") and Kit.t(text) == text: untranslated[text] = true
	for text in ["Pothole ahead • slow to 18 km/h","Speed Breaker ahead • slow to 25 km/h","Overweight • reverse to bypass junction (8.0 t max)","Overweight • select bypass (7.6 t max)","Single-lane bridge • 22 km/h • 8.0 t max","Low grip • reduce speed","Yield • oncoming traffic crossing the bridge","3 cargo items fell — stop nearby to recover","Bypass • 40 km/h","Stuck in soft ground • go back or press Recover","Wheels digging in • easy on the gas","Water • go slowly","Slower vehicle ahead • maintain a safe gap","Fog • keep under 45 km/h","Heavy rain • keep under 45 km/h","Dust storm • keep under 45 km/h","Snow • keep under 45 km/h","Strong gusts • hold the wheel","Brakes fading • stop and let them cool","Brakes hot • go slower, let the engine hold","Engine too hot • ease off the pedal","Stop the truck fully first.","Park nearer the middle of the zone.","Park straight along the road.","The truck moved, so unloading stopped.","TIE DOWN"]:
		var out: String = Kit.t(text)
		for hit in word.search_all(out.replace("km/h","")): untranslated[text] = true
	check(untranslated.is_empty(),"Hindi covers every menu text and driving message; left: "+str(untranslated.keys().slice(0,40)))
	home()
	check(press("PLAY"),"menu works in Hindi")
	main._settings_request("apply",{"values":main.settings.default_values()})
	check(TranslationServer.get_locale() == "en","English comes back")

	# Touch size on every menu page, and keyboard or controller focus.
	home(); clear_slots(); await process_frame
	var small: Dictionary = {}
	for path: Array in [[]]+TAB_PATHS.values()+[["Settings"],["Settings","Graphics"],["Settings","More"]]:
		home(); follow(path); await process_frame; await process_frame
		for button in all_buttons(layer()):
			if button.size.y < 63.9 or button.size.x < 63.9: small["%s %s" % [path,button.text]] = button.size
			if button.focus_mode != Control.FOCUS_ALL: small["no focus %s" % button.text] = 0
	check(small.is_empty(),"all menu buttons are at least 48 dp and can take focus: "+str(small))
	var outside: Dictionary = {}
	for language in [0,1]:
		main._settings_request("apply",{"values":{"text_size":2,"language":language}})
		var screens: Array[Callable] = []
		for path: Array in [[]]+TAB_PATHS.values()+[["Garage","Repair"],["Garage","Paint"],["Settings"],["Settings","More"]]: screens.append(func(): home(); follow(path))
		for path: Array in [[],["Map"],["Trip"],["Truck"],["Graphics"]]: screens.append(func(): start_trip.call(); main._toggle_pause(); follow(path))
		screens.append(func(): load_plan.call())
		screens.append(func(): start_trip.call(); main.truck.reset_at(main.destination); Help.hand_over(main))
		for i in screens.size():
			screens[i].call(); await process_frame; await process_frame
			for button in all_buttons(layer()):
				var parent: Node = button.get_parent()
				while parent and not parent is ScrollContainer: parent = parent.get_parent()
				if parent == null and not root.get_visible_rect().grow(0.5).encloses(button.get_global_rect()): outside["%d/%d %s" % [language,i,button.text]] = button.get_global_rect()
	check(root.get_visible_rect().size == Vector2(960,540) and outside.is_empty(),"large text in both languages stays on the 960x540 screen: "+str(outside))
	main._settings_request("apply",{"values":main.settings.default_values()})
	print("RESULT failures=%d" % failures)
	main.free(); quit(1 if failures else 0)
