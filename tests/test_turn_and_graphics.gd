extends SceneTree
## The phone may be flipped to the other sideways position at any time, and
## graphics may be changed in the middle of a trip without touching the trip.
const M = preload("res://scenes/main.tscn")
const SafeArea = preload("res://scripts/safe_area.gd")
var failures: int = 0
var main

func _initialize() -> void: call_deferred("_run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func buttons(node: Node, found: Array[Button] = []) -> Array[Button]:
	if node is Button and node.is_visible_in_tree(): found.append(node)
	for child in node.get_children(): buttons(child,found)
	return found
func press(label: String) -> bool:
	for button in buttons(main.front):
		if button.text == label and not button.disabled:
			button.pressed.emit(); return true
	return false
func trees() -> int:
	var total: int = 0
	for node in main.world.find_children("*","MultiMeshInstance3D",true,false):
		if str(node.name) in ["Trees","TreeTrunks","PineImpostors"]: total += node.multimesh.instance_count if node.multimesh.visible_instance_count < 0 else node.multimesh.visible_instance_count
	return total
## Everything about the trip that a graphics change must leave alone.
func trip() -> Dictionary:
	var data: Dictionary = main._snapshot().duplicate(true)
	for key in ["saved_at","timestamp","time","settings","quality"]: data.erase(key)
	data["_speed"] = main.truck.speed_mps
	data["_phase"] = main.delivery_phase; data["_id"] = main.journey_slot
	data["_chunks"] = main.world.get_child_count(); data["_elapsed"] = main.elapsed
	return data
func steer(gravity: Vector3) -> float:
	for i in 60: main.ui.apply_tilt(gravity,0.1)
	return main.ui.steering

func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main = M.instantiate(); root.add_child(main); root.size = Vector2i(960,540); await process_frame
	main.set_process(false); main.set_physics_process(false)
	for i in 3: main.journeys.delete_slot(i)

	# Turning the phone.
	check(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == 4,"the screen follows the phone in both sideways positions")
	main._menu_request("start_contract",{"index":0})
	main.set_process(false); main.set_physics_process(false)
	SafeArea.fake = [Rect2i(120,0,2280,1080),Vector2i(2400,1080)]
	SafeArea.refresh(self)
	var screens := get_nodes_in_group(SafeArea.GROUP)
	check(screens.size() > 0,"open screens keep clear of the camera hole")
	var width: float = root.get_visible_rect().size.x
	var edge: float = 120.0*width/2400.0
	check(screens.all(func(s): return absf(s.offset_left-edge) < 0.5 and is_zero_approx(s.offset_right)),"camera hole on the left moves the left edge in")
	check(not SafeArea.refresh(self),"nothing moves while the phone stays as it is")
	main.ui._touch_holds[3] = "throttle"; main.ui._wheel_value = 0.6; main.ui.steering = 0.6
	SafeArea.fake = [Rect2i(0,0,2280,1080),Vector2i(2400,1080)]
	main._turn_timer = 0.0; main._process(0.01)
	check(screens.all(func(s): return not is_instance_valid(s) or (is_zero_approx(s.offset_left) and absf(s.offset_right+edge) < 0.5)),"after a flip the clear edge changes side")
	check(main.ui._touch_holds.is_empty() and is_zero_approx(main.ui.steering),"a flip lets go of gas, brake and wheel")
	SafeArea.fake = []
	check(steer(Vector3(4,-8,-3)) > 0.3,"right side down steers right")
	main.ui.steering = 0.0
	# The same hand movement seen by a sensor whose axes did not follow the flip.
	check(steer(Vector3(-4,8,-3)) > 0.3,"right side down still steers right after a flip")
	check(steer(Vector3(4,8,-3)) < -0.3,"left side down still steers left after a flip")
	var held: bool = main.ui.tilt._flipped
	main.ui.apply_tilt(Vector3(0.2,0.5,-9.7),0.1); main.ui.apply_tilt(Vector3(0.2,-0.5,-9.7),0.1)
	check(main.ui.tilt._flipped == held,"a phone lying flat does not flicker between the two")
	steer(Vector3(0,-9,-3)); check(absf(main.ui.steering) < 0.05,"level phone drives straight")

	# Graphics in the middle of a trip.
	main.delivery_phase = "drive"
	main.truck.distance_m = 1200.0; main.truck.speed_mps = 14.0; main.truck.fuel = 61.0; main.truck.damage = 7.0
	main.world.update_stream(1200.0)
	main._menu_request("pause",{}) if not main.paused else null
	if not main.paused: main._toggle_pause()
	check(main.paused and press("Graphics"),"pause, then Graphics opens the picture settings")
	var before := trip()
	var seen: Array = []
	for item: Array in [["High",3],["Ultra Lite",0],["Medium",2],["Low",1]]:
		check(press(item[0]),item[0]+" is one tap")
		var now := trip()
		var changed: Array = before.keys().filter(func(k): return before[k] != now.get(k))
		check(changed.is_empty(),item[0]+": trip, cargo, speed and position stay %s" % str(changed))
		check(main.paused and main.menu_page == "graphics","%s: still on the same page" % item[0])
		var want: Dictionary = main.settings.preset_values(item[1])
		check(main.quality == item[1] and is_equal_approx(main.camera.far,float(want.view_distance)) and is_equal_approx(root.scaling_3d_scale,float(want.render_scale)) and main.sun.shadow_enabled == bool(want.shadows),item[0]+": sight, sharpness and shadows change at once")
		seen.append(trees())
	print("INFO trees on loaded road High/Ultra Lite/Medium/Low: ",seen)
	check(seen[0] > seen[3] and seen[3] > seen[1] and seen[0] > 0,"trees already on the road change at once")
	main.weather.time_of_day = 3
	main._menu_request("set_graphics",{"key":"preset","value":1})
	var night: float = main.sun.light_energy
	check(night < 0.3,"a paused night trip stays night after a graphics change")
	main._menu_request("set_graphics",{"key":"shadows","value":true})
	check(main.sun.shadow_enabled and is_equal_approx(main.sun.light_energy,night*0.25),"shadows on does not turn the picture brighter")
	main.weather.time_of_day = 0
	var node_count: int = main.world.get_child_count()
	for i in 12: main._menu_request("set_graphics",{"key":"preset","value":i%4})
	check(main.world.get_child_count() == node_count,"changing many times leaves nothing behind")
	main._menu_request("set_graphics",{"key":"preset","value":1})
	main._menu_request("resume",{})
	check(not main.paused and main.quality == 1 and trip()._speed == before._speed,"resume carries on at the same speed")

	# With Automatic off the choice stays. With it on, the choice is the most the game draws.
	main._menu_request("set_graphics",{"key":"auto_optimize","value":false}); main._menu_request("resume",{})
	for i in 300: main.watch_speed(60.0)
	check(main.quality == 1 and main.smooth.level == 0 and main._slow_told,"Automatic off: a slow game asks and keeps the player's choice")
	main._menu_request("set_graphics",{"key":"auto_optimize","value":true}); main._menu_request("resume",{})
	for i in 300: main.watch_speed(60.0)
	check(main.smooth.level > 0 and main.quality == 1 and bool(main._menu_data().graphics.lowered),"Automatic on: the game draws less and says so")
	if not main.paused: main._toggle_pause()
	press("Graphics")
	check(buttons(main.front).any(func(b): return str(b.get_meta("graphics","")) == "automatic"),"Automatic can be switched from Pause")
	for i in 30: await process_frame
	check(press("Medium") and press("Low") and main.quality == 1,"a level can be picked at any time")
	for i in 30: await process_frame
	check(main.smooth.level == 0 and trees() == seen[3],"and it is shown in full at once")
	for i in 3: main.journeys.delete_slot(i)
	print("TURN AND GRAPHICS: %d failures" % failures)
	quit(1 if failures else 0)
