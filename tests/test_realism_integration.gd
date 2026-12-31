extends SceneTree
const Help=preload("res://tests/dock_help.gd")
const Game=preload("res://scenes/main.tscn")
const Truck=preload("res://scripts/truck.gd")
const Economy=preload("res://scripts/economy.gd")
var failures:int=0
var count:int=0
func _initialize() -> void:
	call_deferred("_run")
func check(ok:bool,msg:String) -> void:
	count+=1
	print(("PASS " if ok else "FAIL ")+msg)
	if not ok:failures+=1
func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	var main=Game.instantiate();root.add_child(main)
	await process_frame
	main.set_physics_process(false);main.set_process(false)
	main.economy.reset_career()
	main._start_contract();Help.pick_up(main)
	check(main.cargo_manifest.original==14 and main.truck.cargo_kg==350.0,"pickup records 14×25 kg manifest")
	main.cargo_manifest.lose_items(3,220.0,0)
	main.truck.set_cargo(main.cargo_manifest.loaded_mass())
	main.truck.add_wear("suspension",15.0)
	main.truck.reset_at(220.0)
	var slot:int=main.journey_slot
	check(main._save_journey(slot,false),"save accepts reduced cargo mass")
	main._return_to_menu()
	main._load_journey(slot)
	check(main.cargo_manifest.lost==3 and main.truck.cargo_kg==275.0 and main.truck.component_wear.suspension>=15.0,"load restores loss, reduced weight and component wear")
	main._action()
	check(main.cargo_manifest.recovered==3 and main.cargo_manifest.partial==3 and main.truck.cargo_kg==350.0,"recover damaged items at stopped truck")
	main.cargo_manifest.lose_items(2,240.0,0)
	main.truck.set_cargo(main.cargo_manifest.loaded_mass())
	main.truck.cargo_condition=main.cargo_manifest.quality()
	main.truck.reset_at(main.destination)
	var expected: Dictionary=main.economy.reward_breakdown(0,main.truck.cargo_condition,main.truck.damage,main.truck.fuel,main.elapsed,float(main.run_rules.reward_multiplier),main.cargo_manifest.receipt())
	Help.hand_over(main)
	check(main.delivery_phase=="complete" and main.last_reward==int(expected.total),"actual shipment paid once with quantity deductions")
	check(main.last_completion.breakdown.cargo_deduction>0 and main.last_completion.breakdown.manifest.lost==2,"receipt identifies lost cargo deduction")
	check(main.economy.truck_catalog()[0].wear.suspension>=15.0,"career persisted component condition")
	main._return_to_menu("garage")
	main.economy.coins=1000
	check(main.economy.repair_component(0,"suspension") and main.economy.truck_catalog()[0].wear.suspension==0.0,"individual suspension repair")
	var t=main.truck
	var wear_slow:=0.0;var wear_fast:=0.0
	for speed: float in [3.0,16.0]:
		t.setup(main.world,0,{},500.0)
		t.reset_at(606.0);t.speed_mps=speed # both axles must cross the hole at 610 m
		t.steering_assist=false
		for i in range(120):
			if t.distance_m>614.0:break
			t.step(1.0/30,0.0,0.0,0.0,false)
		if speed<5.0:wear_slow=float(t.component_wear.suspension)
		else:wear_fast=float(t.component_wear.suspension)
	check(wear_slow<0.01 and wear_fast>1.0,"slow pothole no wear vs fast crossing %.2f / %.2f"%[wear_slow,wear_fast])
	var brake_residuals:Array[float]=[]
	for grip:float in [1.0,0.5]:
		t.setup(main.world,0,{},0.0);t.reset_at(80.0);t.speed_mps=14.0;t.weather_grip=grip
		for i in range(30):t.step(1.0/30.0,0,1,0,false)
		brake_residuals.append(t.speed_mps)
	check(brake_residuals[1]>brake_residuals[0]+0.5,"wet/low grip extends braking %.2f vs %.2f m/s"%[brake_residuals[0],brake_residuals[1]])
	var e=Economy.new()
	var receipt:Dictionary={"original":100,"good":80,"partial":10,"ruined":0,"lost":10,"value_factor":0.84}
	var b:Dictionary=e.reward_breakdown(0,40.0,0,0,9999,1.0,receipt)
	check(b.transport_fee==80 and b.cargo_base==320 and b.cargo_paid==269 and b.total==349,"84% item value + fixed transport fee, no double penalty")
	main.free()
	print("REALISM INTEGRATION ",count," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
