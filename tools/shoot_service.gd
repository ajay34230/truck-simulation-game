extends SceneTree
## Pictures of the service centres: godot ... --script res://tools/shoot_service.gd -- /tmp/out [region] [which] [truck] [views]
const Game = preload("res://scenes/main.tscn")
var main; var out: String
func _initialize() -> void: call_deferred("_run")
func snap(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out,name])
func look(from: Vector3, to: Vector3) -> void:
	main.camera.global_position = from; main.camera.look_at(to)
func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args(); out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/weather_manager.gd").always = 0
	main = Game.instantiate(); root.add_child(main); await process_frame
	var region: int = int(a[1]) if a.size()>1 else 2; var which: int = int(a[2]) if a.size()>2 else 0
	main._start_quick({"region":region,"truck":int(a[3]) if a.size()>3 else 1})
	var place: Dictionary = main.world.map.places_of("service")[which]; var road: Node = main.world.road(int(place.road))
	main.truck.set_road(int(place.road)); main.truck.reset_at(float(place.s)-34.0*float(place.side))
	main.world.follow(int(place.road),float(main.truck.distance_m),true); main.traffic.reset(0.0,0)
	main.paused = true; main.ui.visible = false
	for i in 4: await process_frame
	var at: Transform3D = ServiceHall.frame(road,place)
	look(at*Vector3(-27,5.5,-7),at*Vector3(0,2.2,4)); await snap("outside")
	look(at*Vector3(24,3.0,3.96),at*Vector3(0,2.0,3.96)); await snap("door")
	look(at*Vector3(-8.0,3.3,1.6),at*Vector3(2,1.2,7.5)); await snap("inside")
	look(at*Vector3(-40,28,-32),at*Vector3(0,0,4)); await snap("above")
	quit()
