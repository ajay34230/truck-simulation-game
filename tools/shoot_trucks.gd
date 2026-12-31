extends SceneTree
## Pictures of every truck and body on a plain floor:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x640 --script tools/shoot_trucks.gd -- /tmp/shots
const T = preload("res://scripts/truck.gd")
const Trucks = preload("res://scripts/fleet.gd")
func _init() -> void: _run()
func _run() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(folder)
	var world: Node = load("res://scripts/mountain_world.gd").new(); world.configure_region(0); await process_frame
	var stage := Node3D.new(); root.add_child(stage)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("#c9d5dc")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("#cadbd9"); env.environment.ambient_light_energy = 0.8; stage.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-47,-32,0); stage.add_child(sun)
	var camera := Camera3D.new(); stage.add_child(camera); camera.current = true
	var goods: Array[String] = ["Vegetables","Logs","Stone","Fuel","Milk","Animal feed","Grass","Drinking water"]
	for i in Trucks.count():
		var t = T.new(); stage.add_child(t); var body: String = str(Trucks.TRUCKS[i].body)
		t.setup(world,i,{"body":body},float(Trucks.TRUCKS[i].capacity_kg)*0.8)
		t.set_cargo_look({"held":"straps","cargo":goods[i],"tank":Trucks.is_tank(body)})
		t.global_transform = Transform3D(Basis(Vector3.UP,0.0),Vector3(float(i%4)*8.0,0,float(i/4)*11.0))
	camera.look_at_from_position(Vector3(-6,8.5,-14),Vector3(11,0.5,5.5)); camera.fov = 50
	for k in 6: await process_frame
	root.get_texture().get_image().save_png(folder+"/trucks_front.png")
	camera.look_at_from_position(Vector3(28,9,24),Vector3(12,0.5,5.5))
	for k in 4: await process_frame
	root.get_texture().get_image().save_png(folder+"/trucks_back.png"); quit()
