extends SceneTree
## Tilt driving: a pretend phone is turned by hand, with a shaky sensor, and the truck gets
## steady steering, gas and brake from it. No phone needed; the feel in the hand still is.
const Tilt = preload("res://scripts/tilt_drive.gd")
var fails: int = 0
var rng := RandomNumberGenerator.new()
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()

## The phone's own axes: x right, y up, z out of the screen. lean 0 stands upright, 90 lies flat.
func hand(lean: float, turn: float) -> Basis: return Basis(Vector3(1,0,0),-deg_to_rad(lean))*Basis(Vector3(0,0,1),-deg_to_rad(turn))
func down(b: Basis) -> Vector3: return b.inverse()*Vector3(0,-9.81,0)
func gyro(a: Basis, b: Basis, dt: float) -> Vector3:
	var q := (a.inverse()*b).get_rotation_quaternion()
	return q.get_axis()*q.get_angle()/dt if q.get_angle()>1.0e-6 else Vector3.ZERO

## Moves from one hold to another and stays there. Returns what the truck got at each step.
func move(t: RefCounted, from: Vector2, to: Vector2, seconds: float, stay: float, shake: float = 0.0, with_gyro: bool = true, sign_: float = 1.0, turned: float = 1.0) -> Array:
	var dt: float = 1.0/30.0; var out: Array = []; var was: Basis = hand(from.x,from.y)
	for n in int((seconds+stay)/dt):
		var k: float = smoothstep(0.0,seconds,(n+1)*dt); var now: Basis = hand(lerpf(from.x,to.x,k),lerpf(from.y,to.y,k))
		var pull: Vector3 = down(now)+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*shake
		var spin: Vector3 = gyro(was,now,dt)*sign_ if with_gyro else Vector3.ZERO
		t.step(pull*Vector3(turned,turned,1.0),spin*Vector3(turned,turned,1.0),dt); was = now
		out.append(Vector3(t.steer,t.gas,t.brake))
	return out
func fresh(settings: Dictionary = {}, lean: float = 40.0) -> RefCounted:
	var t := Tilt.new(); t.setup(settings); t.centre(); move(t,Vector2(lean,0),Vector2(lean,0),0.1,1.2); return t
func rough(list: Array, axis: int) -> float:
	var worst: float = 0.0
	for i in range(1,list.size()): worst = maxf(worst,absf(list[i][axis]-list[i-1][axis]))
	return worst

func _run() -> void:
	rng.seed = 4
	for lean: float in [15.0,40.0,65.0]:
		var t = fresh({},lean); var a: Array = move(t,Vector2(lean,0),Vector2(lean,0),0.1,1.0)
		check(absf(t.steer)<0.02 and t.gas<0.02 and t.brake<0.02,"however it is held at the start (%d degrees), that is the middle"%lean)
		move(t,Vector2(lean,0),Vector2(lean+20.0,0),0.4,0.6); check(t.gas>0.7 and t.brake==0.0,"leaning it forward gives gas, %.2f"%t.gas)
		move(t,Vector2(lean+20.0,0),Vector2(lean-18.0,0),0.5,0.6); check(t.brake>0.7 and t.gas==0.0,"leaning it towards the driver brakes, %.2f"%t.brake)
		move(t,Vector2(lean-18.0,0),Vector2(lean,0),0.4,0.6); check(t.gas<0.02 and t.brake<0.02,"and in the middle the truck rolls")
	var t = fresh(); move(t,Vector2(40,0),Vector2(40,25),0.4,0.6); var right: float = t.steer
	move(t,Vector2(40,25),Vector2(40,-25),0.5,0.6); check(right>0.4 and t.steer<-0.4 and absf(right+t.steer)<0.05,"left and right turn alike, %.2f and %.2f"%[right,t.steer])
	check(t.gas<0.1 and t.brake<0.1,"turning the phone like a wheel leaves gas and brake alone, %.2f %.2f"%[t.gas,t.brake])
	# Smooth: a shaking hand and road rumble in the sensor.
	for with_gyro: bool in [true,false]:
		t = fresh(); var still: Array = move(t,Vector2(52,12),Vector2(52,12),0.1,1.0,0.0,with_gyro); still = move(t,Vector2(52,12),Vector2(52,12),0.1,6.0,0.6,with_gyro)
		check(rough(still,0)<0.03 and rough(still,1)<(0.04 if with_gyro else 0.05),"a shaking sensor stays steady%s: steering jumps %.3f, gas %.3f a step at most"%[" with a gyroscope" if with_gyro else " without one",rough(still,0),rough(still,1)])
	# Quick: most of a fast turn arrives soon.
	t = fresh(); move(t,Vector2(40,0),Vector2(40,0),0.1,2.0); var fast: Array = move(t,Vector2(40,0),Vector2(40,28),0.15,1.0); var end: float = fast[-1].x; var when: float = 0.0
	for i in fast.size(): if fast[i].x>end*0.8: when = i/30.0; break
	check(when<0.4 and rough(fast,0)<0.3,"a fast turn is there after %.2f s and never jumps (%.2f)"%[when,rough(fast,0)])
	# A gyroscope that counts the other way round must not hurt.
	t = fresh(); for i in 4: move(t,Vector2(40,-20),Vector2(40,20),0.4,0.4,0.2,true,-1.0); move(t,Vector2(40,20),Vector2(40,-20),0.4,0.4,0.2,true,-1.0)
	check(t.steer<-0.2 and not t.trusts_gyro(),"a gyroscope with other signs is left out, %.2f"%t.steer)
	t = fresh(); for i in 4: move(t,Vector2(40,-20),Vector2(40,20),0.4,0.4,0.2); move(t,Vector2(40,20),Vector2(40,-20),0.4,0.4,0.2)
	check(t.trusts_gyro(),"a good gyroscope is used")
	# Settings.
	var soft = fresh({"tilt_sensitivity":0.5,"tilt_pedal_sensitivity":0.5}); var hard = fresh({"tilt_sensitivity":2.0,"tilt_pedal_sensitivity":2.0})
	for one in [soft,hard]: move(one,Vector2(40,0),Vector2(50,10),0.3,1.0)
	check(hard.steer>soft.steer*2.5 and hard.gas>soft.gas*2.5,"strength sliders: steering %.2f to %.2f, gas %.2f to %.2f"%[soft.steer,hard.steer,soft.gas,hard.gas])
	var calm = fresh({"tilt_smooth":1.0}); var sharp = fresh({"tilt_smooth":0.0}); var slow_: Array = move(calm,Vector2(40,0),Vector2(40,25),0.1,0.2); var quick: Array = move(sharp,Vector2(40,0),Vector2(40,25),0.1,0.2)
	check(slow_[5].x<quick[5].x*0.8,"smoothness slider: %.2f against %.2f after a fifth of a second"%[slow_[5].x,quick[5].x])
	var wide = fresh({"tilt_still":8.0}); move(wide,Vector2(40,0),Vector2(47,7),0.3,0.8); check(wide.steer==0.0 and wide.gas==0.0,"a wide still zone ignores small moves")
	var only = fresh({"tilt_pedals":false}); move(only,Vector2(40,0),Vector2(60,20),0.3,0.8); check(only.gas==0.0 and only.steer>0.3,"gas and brake by tilting can be switched off")
	# The screen turned the other way: the sensor's x and y change sign.
	t = fresh(); move(t,Vector2(40,0),Vector2(40,0),0.1,1.0,0.0,true,1.0,-1.0); move(t,Vector2(40,0),Vector2(60,20),0.3,0.8,0.0,true,1.0,-1.0)
	check(t.steer>0.3 and t.gas>0.5,"after flipping the phone right is still right, %.2f, and forward is gas, %.2f"%[t.steer,t.gas])
	t = Tilt.new(); t.setup({}); check(not t.step(Vector3.ZERO,Vector3.ZERO,0.03) and t.steer==0.0,"no sensor, no tilt")
	await _game()
	print("ALL PASS" if fails==0 else "%d FAIL"%fails); quit(1 if fails>0 else 0)

func _game() -> void:
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); root.size = Vector2i(960,540); await process_frame
	main.set_process(false); main.set_physics_process(false)
	for i in 3: main.journeys.delete_slot(i)
	main._save_and_apply({"steering_mode":2}); check(bool(main.settings_values.tilt_pedals),"tilt driving starts with gas and brake")
	main._menu_request("quick_start",{"truck":0,"start":1200.0,"cargo_kg":0,"traffic":0}); main.set_physics_process(false); var ui = main.ui
	check(main.ui._tap_controls.has("centre") and ui._tap_controls.centre.visible,"a button sets the middle again")
	for n in 60: ui.apply_tilt(down(hand(40,0)),1.0/30.0)
	fake = down(hand(40,0)); main.tilt_source = func() -> Array: return [fake,Vector3.ZERO]
	for n in 60: main._physics_process(1.0/30.0)
	check(absf(main.truck.speed_mps)<0.5,"held still the truck stays"); fake = down(hand(62,0))
	for n in 240: main._physics_process(1.0/30.0)
	var v: float = main.truck.speed_mps; check(v>4.0,"leaning forward drives off, %.0f km/h"%(v*3.6)); check(ui._hold_controls.throttle.level>0.5,"the gas pedal on the screen shows it")
	fake = down(hand(20,0)); for n in 150: main._physics_process(1.0/30.0)
	check(main.truck.speed_mps<1.0 and main.truck.speed_mps>-0.3,"leaning back stops it and does not go back, %.1f"%main.truck.speed_mps)
	main._save_and_apply({"reverse_mode":1}); for n in 150: main._physics_process(1.0/30.0)
	check(main.truck.speed_mps>-0.3,"also when holding the brake pedal means going back, %.1f"%main.truck.speed_mps)
	ui._touch_holds[4] = "throttle"; ui._refresh_holds(); check(ui.gas_wanted()==1.0 and ui.brake_wanted()==0.0,"a finger on a pedal counts more than the tilt"); ui._reset_holds()
	main._save_and_apply({"steering_mode":1}); main._resume(); main._physics_process(1.0/30.0); check(ui.gas_wanted()==0.0 and ui.brake_wanted()==0.0 and not ui._tap_controls.has("centre"),"with the wheel chosen the phone's tilt does nothing")
	main._menu_request("abandon",{}); for i in 3: main.journeys.delete_slot(i)
	main._save_and_apply({"reverse_mode":0})
	main.queue_free()
var fake: Vector3 = Vector3.ZERO
