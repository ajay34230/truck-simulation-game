extends SceneTree
## Deterministic weather logic checks, independent of viewport/GPU.
const W=preload("res://scripts/weather_manager.gd")
const World=preload("res://scripts/mountain_world.gd")
const Truck=preload("res://scripts/truck.gd")
var failures: int=0
var checks: int=0

class StubGame extends Node3D:
	var settings_values: Dictionary={"weather_quality":0,"cloud_layer":false,"brightness":1.0,"reduced_motion":true}
	var sun: DirectionalLight3D
	var paused: bool=false
	var delivery_phase: String="quick"
	var quick_config:Dictionary={}

class StubGround extends Node3D:
	var wet: float=0.0
	func set_wetness(value: float) -> void:
		wet=value

class StubTruck extends Node3D:
	var weather_grip: float=1.0
	var weather_wind: float=0.0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok: failures+=1
	print(("PASS " if ok else "FAIL ")+label)

func simulate(w: Node, seconds: float) -> void:
	for i in range(int(seconds*30.0)):
		w.tick(1.0/30.0)

func _run() -> void:
	var game:=StubGame.new()
	root.add_child(game)
	game.sun=DirectionalLight3D.new(); game.add_child(game.sun)
	var env_node:=WorldEnvironment.new()
	env_node.environment=Environment.new()
	game.add_child(env_node)
	var ground:=StubGround.new(); game.add_child(ground)
	var truck:=StubTruck.new(); game.add_child(truck)
	var cam:=Camera3D.new(); game.add_child(cam)
	var weather:=W.new(); game.add_child(weather); weather.setup(game,ground,truck,cam)
	weather.reset(0,0)
	check(is_equal_approx(weather.grip,1.0) and is_zero_approx(weather.wetness),"clear starts dry and baseline traction")
	weather.set_weather(2)
	weather.tick(1.0/30.0)
	check(weather.grip<1 and weather.grip>W.GRIP[2] and weather.wetness>0 and weather.wetness<0.05,"heavy rain transitions gradually")
	simulate(weather,30.0)
	check(absf(weather.grip-float(W.GRIP[2]))<0.002 and weather.wetness>0.997 and ground.wet>0.997,"rain wetness and grip converge; ground receives wetness")
	check(is_equal_approx(truck.weather_grip,weather.grip),"truck receives transitioned weather grip")
	check(weather.visibility_m<400 and env_node.environment.fog_enabled,"rain reduces visibility and enables fog")
	var low:=Vector3(weather.grip,weather.wind,weather.visibility_m)
	weather.reset(0,2)
	game.settings_values["weather_quality"]=2; game.settings_values["cloud_layer"]=true
	weather.tick(1.0/30.0); simulate(weather,30.0)
	check(low.is_equal_approx(Vector3(weather.grip,weather.wind,weather.visibility_m)),"visual setting changes do not alter physical weather")
	weather.set_weather(0); weather.tick(1.0/30.0)
	check(weather.grip<0.8 and weather.wetness>0.98,"clear transition doesn't instantly dry road")
	simulate(weather,30.0)
	check(weather.wetness>0.4 and weather.wetness<0.65 and weather.soaking<0.01,"half a minute after the rain the road still shines (%.2f)"%weather.wetness)
	simulate(weather,270.0)
	check(weather.grip>0.99 and ground.wet<0.003 and weather.visibility_m>1500,"road gradually returns to dry clear state")
	weather.reset(3,9); simulate(weather,25.0)
	check(weather.wind>0.49 and absf(truck.weather_wind)>0.05 and weather.grip>0.99,"wind affects truck independently of wet grip")
	weather.reset(4,7); simulate(weather,30.0)
	check(weather.grip<0.43 and weather.visibility_m<125,"snowstorm grip and visibility converge")
	weather.reset(0,3); simulate(weather,16.5)
	check(weather._thunder_due>weather.time_s,"thunder scheduled after distant lightning")
	simulate(weather,6.5)
	check(weather._thunder_due<0.0,"delayed thunder event clears even headlessly")
	for id in range(W.NAMES.size()):
		weather.reset(0,id); simulate(weather,0.3)
		check(is_finite(weather.grip) and weather.grip>0 and weather.grip<=1 and is_finite(weather.wind),"weather profile %d finite and bounded"%id)
	weather.set_weather(-100); check(weather.target==0,"negative weather index clamps")
	weather.set_weather(1000); check(weather.target==W.NAMES.size()-1,"high weather index clamps")
	# Real driving integration: same pickup, starting point, initial speed and road.
	var road:=World.new(); game.add_child(road)
	var actual_truck:=Truck.new(); game.add_child(actual_truck)
	actual_truck.setup(road,0,{},0.0)
	var distances: Array[float]=[]
	for profile: int in [0,2]:
		weather.reset(0,profile); simulate(weather,30.0)
		actual_truck.reset_at(100.0)
		actual_truck.speed_mps=12.0
		actual_truck.weather_grip=weather.grip
		for i in range(180):
			actual_truck.step(1.0/30.0,0.0,1.0,0.0,false)
			if actual_truck.speed_mps<=0.12: break
		distances.append(actual_truck.distance_m-100.0)
	check(distances[0]>0.0 and distances[1]>distances[0]*1.05,"real pickup rain brake distance: %.2fm dry vs %.2fm wet"%[distances[0],distances[1]])
	game.quick_config={"time_of_day":3}
	weather.reset(0,0)
	check(weather.time_of_day==3 and game.sun.light_energy<0.25,"night selection lowers sunlight")
	game.quick_config={"time_of_day":1}
	weather.reset(0,0)
	check(weather.time_of_day==1 and game.sun.rotation_degrees.x>-20.0,"sunrise uses low sun")
	game.quick_config.clear();weather.reset(0,0)
	check(weather.time_of_day==0 and game.sun.light_energy>0.9,"return to daylight")
	check(WheelDust.raised(1.0,16.0,0.0)>0.95 and WheelDust.raised(0.0,16.0,0.0)==0.0,"sand raises dust, clean asphalt none")
	check(WheelDust.raised(1.0,0.5,0.0)==0.0 and WheelDust.raised(1.0,16.0,0.6)==0.0,"no dust while standing or on wet ground")
	_mission_weather()
	print("RESULT weather checks=",checks," failures=",failures)
	game.queue_free()
	quit(1 if failures>0 else 0)

## Every trip has weather of its own that fits the place and the hour, and a saved trip keeps it.
func _mission_weather() -> void:
	var kinds: Array = []; var wrong: Array = []; var heavy_fast: int = 0; var again: bool = true
	for region in 10:
		var seen: Dictionary = {}
		for n in 400:
			var id: String = "trip %d %d"%[region,n]; var hour: int = n%4; var w: int = W.mission_weather(id,region,1,hour)
			seen[w] = int(seen.get(w,0))+1; again = again and w==W.mission_weather(id,region,1,hour)
			if w in [6,11] and (region!=1 or hour==3) or w==7 and region!=4 or w==5 and not region in [0,4] or region==1 and w in [2,3,4,5,7,10]: wrong.append([region,w,hour])
			if W.mission_weather(id,region,2,hour,true) in W.SEVERE: heavy_fast += 1
		kinds.append(seen.size())
		check(seen.size()>=3 and seen.values().max()<260,"region %d has changing weather: %s"%[region,str(seen)])
	check(wrong.is_empty(),"no snow outside the mountains, no sand storm outside the desert or at night %s"%str(wrong.slice(0,4)))
	check(again,"the same trip always has the same weather"); check(heavy_fast==0,"a job against the clock never gets the worst weather")
	var bad_easy: int = 0; var bad_hard: Array = [0,0]
	for n in 1000:
		if not W.mission_weather("e%d"%n,n%10,0,n%4) in [0,1,8,11,5]: bad_easy += 1
		for d in 2: bad_hard[d] += int(W.mission_weather("e%d"%n,n%10,d+1,n%4) in W.SEVERE)
	check(bad_easy==0,"easy difficulty has only mild weather"); check(bad_hard[1]>bad_hard[0]*1.4,"hard difficulty has more bad weather, %d against %d in 1000"%[bad_hard[1],bad_hard[0]])
