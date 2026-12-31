extends SceneTree
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
const S=preload("res://scripts/settings_manager.gd")
var failures: int=0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _run() -> void:
	var w=W.new();root.add_child(w)
	var t=T.new();root.add_child(t)
	var settings=S.new()
	check(not bool(settings.default_values().steering_assist),"auto-steer defaults off")
	t.setup(w,2,{},3500.0)
	check(not t.steering_assist,"truck defaults to manual")
	t.reset_at(60.0);t.speed_mps=4.0;t.heading_error=0.14
	var forward0: Vector3=Vector3(w.pose(t.distance_m).forward)
	var yaw0: float=t.heading_error
	for i in range(30):t.step(1.0/30.0,0.0,0.0,0.0,false)
	var forward1: Vector3=Vector3(w.pose(t.distance_m).forward)
	check(absf(t.heading_error-yaw0)<0.06 and forward0.dot(forward1)>0.98,"neutral steering does not pull back toward road center")
	var bays:Array=w.turning_bays()
	check(not bays.is_empty(),"mountain has marked turning bays")
	if not bays.is_empty():
		var far:Dictionary=bays[0]
		t.reset_at(float(far.center)-8.0)
		t.lateral_m=-8.0;t.speed_mps=3.0;t.damage=0.0
		for i in range(600):
			var gas:float=0.55 if t.speed_mps<3.2 else 0.0
			t.step(1.0/30.0,gas,0.0,1.0,false)
			if absf(t.heading_error)>2.95:break
		check(absf(t.heading_error)>2.8 and t.damage<0.1 and not t.rolled_over,"loaded heavy truck completes U-turn: heading %.1f°, damage %.2f"%( [rad_to_deg(t.heading_error),t.damage] ))
		var before:float=t.distance_m
		for i in range(45):t.step(1.0/30.0,0.35,0.0,0.0,false)
		check(t.distance_m<before-0.5 and t.speed_mps>0.0,"forward gear travels back along route after turning")
	var bridge:Dictionary=w.bridges()[0]
	t.reset_at(float(bridge.branch_end)+25.0);t.heading_error=PI-0.001;t.speed_mps=2.0
	check(t.can_choose_detour() and t.choose_detour(),"return-direction truck can select bypass from far-side junction")
	t.step(1.0/30.0,0.3,0.0,0.0,false)
	check(t.branch_id==int(bridge.branch_id),"reverse-direction bypass remains selected on approach")
	t.free();w.free()
	var main=preload("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false);main.set_physics_process(false)
	await physics_frame
	await physics_frame
	var road:Vector3=main.world.pose(60.0).position
	var pivot:Vector3=road+Vector3.UP*2.0
	var target:Vector3=road-Vector3.UP*4.0
	var clipped:Vector3=main._camera_clearance(pivot,target)
	check(clipped.y>road.y and clipped.distance_to(pivot)<2.0,"camera ray footprint stops above streamed road")
	var obstacle:=StaticBody3D.new()
	obstacle.collision_layer=1024;obstacle.collision_mask=0
	var obstacle_shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(3.0,3.0,3.0);obstacle_shape.shape=box
	obstacle.add_child(obstacle_shape);main.add_child(obstacle);obstacle.global_position=pivot+Vector3.RIGHT*5.0
	await physics_frame
	await physics_frame
	clipped=main._camera_clearance(pivot,pivot+Vector3.RIGHT*10.0)
	check(clipped.distance_to(pivot)<3.5,"camera shortens before a solid 3D object")
	main.free()
	print("MANUAL DRIVING RESULT failures=",failures)
	quit(1 if failures>0 else 0)
