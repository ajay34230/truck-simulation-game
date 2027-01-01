extends SceneTree
## P05.3 to P05.7, P05.11, P05.11a: the closed cabin, rear camera on its dashboard, side views in the door mirrors.
var failed: int = 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else: failed += 1; print("FAIL ",label)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); for i in 3: await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; root.size = Vector2i(1280,720)
	main._start_quick({"truck":1,"region":1,"start":300.0,"traffic":0,"weather":0,"time_of_day":0}); main.set_physics_process(false); main.set_process(false)
	for i in 3: await process_frame
	check(CockpitView.has_real(),"the approved closed cabin is there")
	var view: CockpitView = main.cockpit; var truck: Node3D = main.truck; main.camera_mode = 1; main.camera_yaw = 0.0; main.camera_pitch = 0.0
	for side: float in [1.0,-1.0]:
		var word: String = "wheel on the %s: "%("right" if side>0.0 else "left")
		view.wheel_side = side; truck.wheel_side = side
		view.update_view(true,truck,main.camera,false,2,60.0,"2",80.0,0.0); view.update_view(true,truck,main.camera,false,2,60.0,"2",80.0,0.0); main._update_camera(0.1,true); await process_frame
		var cab: Node3D = view._real; var eye: Vector3 = main.camera.global_position
		check(eye.distance_to(cab.global_transform*Vector3(0.5*side,CockpitView.EYE.y,CockpitView.EYE.z))<0.01,word+"the eye is over the driver's seat")
		var feeds: Array = []
		for i in 3:
			var glass: MeshInstance3D = cab.find_child(["mirror_glass_left","rear_screen","mirror_glass_right"][i],true,false)
			feeds.append(glass!=null and glass.material_override is ShaderMaterial and (glass.material_override as ShaderMaterial).get_shader_parameter("picture")==view._views[i].get_texture())
		check(feeds==[true,true,true],word+"left view, rear camera and right view are on mirror, screen and mirror")
		check(not (view._canvas.get_child(0) as Control).visible and not view._reverse_panel.visible,word+"no floating panels")
		view.update_view(true,truck,main.camera,true,2,-5.0,"R",80.0,0.0); check(not view._reverse_panel.visible,word+"in reverse the screen shows the back, no panel opens")
		var screen: Vector3 = (cab.find_child("rear_screen",true,false) as MeshInstance3D).global_transform*(cab.find_child("rear_screen",true,false) as MeshInstance3D).get_aabb().get_center()
		var near_glass: MeshInstance3D = cab.find_child("mirror_glass_right" if side>0.0 else "mirror_glass_left",true,false); var far_glass: MeshInstance3D = cab.find_child("mirror_glass_left" if side>0.0 else "mirror_glass_right",true,false)
		var spot: Vector3 = near_glass.global_transform*near_glass.get_aabb().get_center(); check(main.camera.is_position_in_frustum(screen) and main.camera.is_position_in_frustum(spot),word+"screen and near mirror are in view %s"%[[main.camera.unproject_position(screen),main.camera.unproject_position(spot),root.size,main.camera.fov]])
		main.camera_yaw = 0.45*side; main._update_camera(0.1,true); check(main.camera.is_position_in_frustum(far_glass.global_transform*far_glass.get_aabb().get_center()),word+"a small look aside shows the far mirror")
		main.camera_yaw = 0.0; main._update_camera(0.1,true)
		for i in 12: view._hands.update(0.02,0.0,"2",false)
		for i in 26: view._hands.update(0.02,0.0,"3",false)
		var arm: Dictionary = view._hands._arms[view._hands.inner()]; var bones: Skeleton3D = arm.bones
		check(view._hands._arms[view._hands.inner()].at==CabinHands.LEVER and main.camera.is_position_in_frustum(bones.global_transform*bones.get_bone_global_pose(arm.index.Middle_Proximal).origin),word+"the hand on the gear lever can be seen")
		# Needles agree with the truck.
		truck.rpm = 1600.0
		for i in 200: view._last_ms = Time.get_ticks_msec()-50; view.update_view(true,truck,main.camera,false,2,60.0,"2",80.0,0.0)
		check(absf(view._needles[0].rotation.z)<0.03 and absf(view._needles[1].rotation.z)<0.03,word+"60 km/h and 1600 rpm stand in the middle of their dials"); check(view._number.text=="60","the number says 60")
		view.update_view(true,truck,main.camera,false,2,60.0,"2",80.0,0.5); check(view._steering_wheel.rotation.z<-0.5,word+"the wheel turns with the steering")
	var before: float = truck.damage; truck.heat = {"brakes":20.0,"engine":82.0}; check(CockpitView.warning(80.0,truck)=="" and CockpitView.warning(9.0,truck)=="LOW FUEL","no lamp when all is well, a lamp for low fuel")
	truck.heat = {"brakes":340.0,"engine":82.0}; check(CockpitView.warning(9.0,truck)=="HOT BRAKES","hot brakes come first"); truck.heat = {"brakes":20.0,"engine":82.0}; truck.damage = 80.0; check(CockpitView.warning(80.0,truck)=="SERVICE","a damaged truck asks for service"); truck.damage = before
	var at: Vector3 = main.camera.global_position; main.settings_values["seat_height"] = 8.0; main._update_camera(0.1,true); check(absf(main.camera.global_position.y-at.y-0.08)<0.01,"the seat can be set higher"); main.settings_values["seat_height"] = 0.0
	# Mirrors only from the seat; one is live only while the indicator of its side is on; reversing shows all.
	main.camera_mode = 0; view.update_view(false,truck,main.camera,false,2); check(not view._active and view.find_child("OutsideMirrors",true,false)==null and view._views.all(func(v: SubViewport) -> bool: return v.render_target_update_mode==SubViewport.UPDATE_DISABLED),"no mirrors and no mirror drawing in the outside views")
	view.update_view(true,truck,main.camera,false,2,0.0,"1",80.0,0.0); check(view._views[0].size.x<view._views[0].size.y,"back in the cabin: upright mirror pictures")
	var pace := func(back: bool, way: int) -> Array: view._live_until = [0,0,0] as Array[int]; truck.signal_way = way; var got: Array = view._pace(truck,back,5000); truck.signal_way = 0; return got.map(func(ms: int) -> bool: return ms>0 and ms<100)
	check(pace.call(false,0)==[false,false,false],"without an indicator nothing is drawn all the time"); check(pace.call(false,-1)==[true,false,false] and pace.call(false,1)==[false,false,true],"the indicator wakes the mirror of its side alone"); check(pace.call(true,0)==[true,true,true],"reversing shows mirrors and screen")
	view._live_until = [0,0,0] as Array[int]; truck.signal_way = -1; view._pace(truck,false,5000); truck.signal_way = 0; check(view._pace(truck,false,5900)[0]<100 and view._pace(truck,false,5900)[1]==0 and view._pace(truck,false,6100)[0]==0,"it stays a second longer, the screen stays dark")
	view._live_until = [0,0,0] as Array[int]; check(view._pace(truck,false,5000)==[0,0,0],"driving on: neither mirrors nor rear screen cost anything")
	# Seats are left out only while they cannot be seen; the head turns a little to the far mirror.
	var seats := func(yaw: float, pitch: float) -> bool: main.camera_mode = 1; main.camera_yaw = yaw; main.camera_pitch = pitch; main._update_camera(0.1,true); view.update_view(true,truck,main.camera,false,2); return view._seats.size()==2 and view._seats[0].visible
	check(not seats.call(0.0,0.0) and seats.call(1.0,0.0) and seats.call(0.0,-0.3) and seats.call(-1.2,-0.3),"the seats are drawn when the driver looks round or down, not while he looks ahead")
	seats.call(0.0,0.0); var straight: Vector3 = -main.camera.global_basis.z; truck.signal_way = -int(truck.wheel_side); main._update_camera(0.1,true); check(absf(straight.angle_to(-main.camera.global_basis.z)-0.18)<0.02,"with the indicator to the far side the driver glances at that mirror"); truck.signal_way = int(truck.wheel_side); main._update_camera(0.1,true); check(straight.angle_to(-main.camera.global_basis.z)<0.01,"the near mirror needs no glance"); truck.signal_way = 0; main._update_camera(0.1,true)
	# Indicators: lamps, arrows between the dials, off by themselves after the turn, hazard lights on both sides.
	var lamps := func() -> Array: return truck._signal_materials.map(func(m: StandardMaterial3D) -> bool: return m.emission_enabled)
	truck.set_signal(1); check(lamps.call()==[false,true],"right indicator: only the right lamps shine"); view.update_view(true,truck,main.camera,false,2,0.0,"1",80.0,0.0); check(view._arrows[1].visible and not view._arrows[0].visible,"and only the right arrow between the dials")
	for i in 14: truck.step(0.03,0.0,0.0,0.0,false)
	check(lamps.call()==[false,false] and truck.signal_way==1,"it blinks")
	for i in 30: truck.step(0.03,0.0,0.0,1.0,false)
	check(truck.signal_way==1,"it stays on while the wheel is turned")
	for i in 30: truck.step(0.03,0.0,0.0,0.0,false)
	check(truck.signal_way==0 and lamps.call()==[false,false],"and goes off when the wheel comes back")
	truck.set_hazard(true); check(lamps.call()==[true,true],"hazard lights: both sides"); truck.set_hazard(false); check(lamps.call()==[false,false],"a second press ends them")
	# Wipers: by themselves in rain, quicker in a storm, and a swing that began is finished.
	var pane := ShaderMaterial.new(); pane.shader = Shader.new(); pane.shader.code = view.GLASS; view.wipers = 0; view.rain = 0.0; view._step_glass(pane,0.1); check(view._wipe<0.0 and pane.get_shader_parameter("drops_heavy")==null,"dry: the wipers rest and the drop pictures are not in memory")
	view.rain = 0.45; var slow: float = view.wipe_round(); view._step_glass(pane,0.1); check(view._wipe>=0.0 and pane.get_shader_parameter("drops_heavy")!=null,"rain: they start by themselves")
	view.rain = 1.0; check(view.wipe_round()<slow and view.wipe_round()>=1.1,"quicker in a storm (%.1f s, %.1f s)"%[slow,view.wipe_round()])
	view.wipers = 2; view._step_glass(pane,0.3); check(view._wipe>0.0,"switched off in the middle: the swing goes on")
	for i in 12: view._step_glass(pane,0.1)
	check(view._wipe<0.0,"and ends at rest"); view.wipers = 1; view.rain = 0.0; view._step_glass(pane,0.1); check(view.wiping() and view._wipe>=0.0,"switched on they work in the dry too")
	print("RESULT %d failed"%failed); quit(1 if failed>0 else 0)
