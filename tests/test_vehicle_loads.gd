extends SceneTree
const L=preload("res://scripts/vehicle_loads.gd")
var failures: int=0
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var mass:=10000.0
	var flat:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,0,0)
	var accel:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,2,0)
	var brake:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,-4,0)
	check(absf(L.total(flat)-mass*L.G)<0.02,"static mass×g conserved %.1f N"%L.total(flat))
	check(L.front(accel)<L.front(flat) and L.front(brake)>L.front(flat),"forward acceleration transfers rear; braking transfers front: %.1f / %.1f / %.1f N"%[L.front(accel),L.front(flat),L.front(brake)])
	var right:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,0,3)
	var left:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,0,-3)
	check(right.x>right.y and right.z>right.w and right.x==left.y and right.z==left.w,"cornering transfers to outside and is symmetric")
	var extreme:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,50,50)
	check(extreme.x>=0 and extreme.y>=0 and extreme.z>=0 and extreme.w>=0 and absf(L.total(extreme)-mass*L.G)<0.02,"unloading clamps without negative loads or lost weight")
	var empty:Vector2=L.combined_cg(8800,0,0.53,0.22,1.10,1.8)
	var loaded:Vector2=L.combined_cg(8800,5500,0.53,0.22,1.10,1.8)
	check(loaded.x<empty.x and loaded.y>empty.y,"cargo CG weighted by actual cargo mass: empty %.3f/%.3fm loaded %.3f/%.3fm"%[empty.x,empty.y,loaded.x,loaded.y])
	var grade:Vector4=L.contacts(mass,4.5,2.0,0.5,1.2,0,0,L.G/sqrt(1.0+0.15*0.15))
	check(L.total(grade)<L.total(flat) and absf(L.total(grade)-mass*L.G/sqrt(1.0+0.15*0.15))<0.02,"slope normal gravity decreases contact load")
	check(L.inner_fraction(extreme)==0.0 and absf(L.inner_fraction(flat)-0.5)<0.0001,"inside unload metric")
	var world=load("res://scripts/mountain_world.gd").new();root.add_child(world)
	var truck=load("res://scripts/truck.gd").new();root.add_child(truck)
	truck.setup(world,2,{},0.0)
	var bay:Dictionary=world.turning_bays()[0]
	truck.reset_at(float(bay.center))
	var original_front:float=truck.front_axle_load
	var original_cg:float=truck.center_of_gravity.y
	truck.set_cargo(5500.0)
	check(truck.center_of_gravity.y>original_cg and truck.front_axle_load>original_front and truck.rear_axle_load>truck.front_axle_load,"live loaded truck updates CG and axle loads immediately")
	var resting_front:float=truck.front_axle_load
	for i in range(30): truck.step(1.0/30.0,1.0,0.0,0.0,false)
	check(truck.front_axle_load<resting_front,"live acceleration transfers load rearward")
	for i in range(12): truck.step(1.0/30.0,0.0,1.0,0.0,false)
	check(truck.front_axle_load>resting_front,"live braking transfers load forward")
	check(absf(L.total(truck.contact_loads)-truck.get_gross_mass_kg()*L.G)<1.0,"live contact sums conserve weight on flat bay")
	var geometries:Array[Dictionary]=[]
	for model in range(3):
		truck.setup(world,model,{},0.0);truck.reset_at(float(bay.center))
		var spec:Dictionary=truck.get_mechanical_spec()
		geometries.append(spec)
		var empty_mass:float=truck.get_gross_mass_kg()
		var empty_height:float=truck.center_of_gravity.y
		var cargo:float=truck.get_capacity()
		truck.set_cargo(cargo)
		check(spec.wheelbase>0 and spec.track>0 and spec.track<truck.get_vehicle_width() and truck.center_of_gravity.x>0 and truck.center_of_gravity.x<1 and truck.center_of_gravity.y>empty_height,"model %d plausible geometry, cargo shifts CG"%model)
		check(absf(truck.get_gross_mass_kg()-empty_mass-cargo)<0.01 and absf(L.total(truck.contact_loads)-truck.get_gross_mass_kg()*L.G)<1.0,"model %d exact cargo mass and normal load"%model)
	check(geometries[0].wheelbase<geometries[1].wheelbase and geometries[1].wheelbase<geometries[2].wheelbase and geometries[0].front_driven and not geometries[1].front_driven and geometries[2].front_driven,"three distinct wheelbases and declared drive layouts")
	truck.free();world.free()
	print("VEHICLE LOAD RESULT failures=",failures)
	quit(1 if failures else 0)
