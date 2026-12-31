extends SceneTree
## Pictures of the driver's hands from the driver's eye: rest, turns both ways, lever, horn. Needs a screen:
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 640x400 --script res://tools/shoot_hands.gd -- /tmp/pictures [left]
const VIEWS := [["rest",0.0,"1",0.0,0.6],["left_25",0.44,"1",0.0,0.6],["right_25",-0.44,"1",0.0,0.6],["left_60",1.05,"1",0.0,0.9],["right_60",-1.05,"1",0.0,0.9],["left_100",1.75,"1",0.0,0.9],["right_100",-1.75,"1",0.0,0.9],["way_to_lever",0.0,"2",0.0,0.2],["lever",0.0,"3",0.0,0.5],["horn",0.0,"3",1.0,0.6]]
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var arg: PackedStringArray = OS.get_cmdline_user_args(); var folder: String = arg[0]; DirAccess.make_dir_recursive_absolute(folder)
	var view: Node = load("res://scripts/cockpit_view.gd").new(); root.add_child(view); view.wheel_side = -1.0 if arg.has("left") else 1.0
	var truck := Node3D.new(); root.add_child(truck); view._build_interior(truck); view._interior.show()
	var env := WorldEnvironment.new(); env.environment = Environment.new(); root.add_child(env); var sun := DirectionalLight3D.new(); root.add_child(sun)
	var sky := RealSky.new(); sky.show("qwantani_noon"); sky.light(env.environment,sun,0,0.0,1.0,1.0)
	var eye := Camera3D.new(); eye.fov = 67.0; root.add_child(eye); eye.position = Vector3(view.SEAT_X*view.wheel_side,0,0); eye.rotation = Vector3(-0.42,0.12*view.wheel_side,0); eye.near = 0.03; eye.make_current()
	for i in 20: await process_frame
	for v: Array in VIEWS:
		var t: float = 0.0
		while t<float(v[4]):
			view._steering_wheel.rotation.z = move_toward(view._steering_wheel.rotation.z,float(v[1]),0.12); view._hands.update(0.02,view._steering_wheel.rotation.z,v[2],float(v[3])>0.0); t += 0.02
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%02d_%s.png"%[folder,VIEWS.find(v),v[0]])
	quit()
