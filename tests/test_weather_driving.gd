extends SceneTree
## F04 to F09: rain, thunder, fog, wind, dust and snow change the driving, whatever is drawn.
const W=preload("res://scripts/weather_manager.gd")
const Surface=preload("res://scripts/road_surface.gd")
var failures:int=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
class Game extends Node3D:
	var settings_values:Dictionary={"weather_quality":0,"cloud_layer":false,"brightness":1.0,"reduced_motion":false}
	var sun:DirectionalLight3D
	var paused:bool=false
	var delivery_phase:String="quick"
	var quick_config:Dictionary={}
class Ground extends Node3D:
	var wet:float=0.0
	var tunnel:bool=false
	func set_wetness(v:float)->void:wet=v
	func _is_tunnel(_s:float)->bool:return tunnel
	func _is_bridge(_s:float)->bool:return false
class Truck extends Node3D:
	var weather_grip:float=1.0
	var weather_wind:float=0.0
	var weather_headwind:float=0.0
	var weather_drag:float=0.0
	var weather_dust:float=0.0
	var road_profile:Dictionary={}
	var speed_mps:float=0.0
	var distance_m:float=0.0
var game:Game
var ground:Ground
var truck:Truck
var w
func _initialize()->void:call_deferred("_run")
func on(surface:String)->void:truck.road_profile=Surface.sample({"surface":surface,"friction":1.0},0.0,0,0)
func settle(region:int,kind:int,surface:String,speed:float=0.0,seconds:float=40.0)->float:
	on(surface);truck.speed_mps=speed;w.reset(region,kind)
	for i in int(seconds*30.0):w.tick(1.0/30.0)
	return truck.weather_grip
func _run()->void:
	game=Game.new();root.add_child(game);game.sun=DirectionalLight3D.new();game.add_child(game.sun)
	var env:=WorldEnvironment.new();env.environment=Environment.new();game.add_child(env)
	ground=Ground.new();game.add_child(ground);truck=Truck.new();game.add_child(truck)
	var cam:=Camera3D.new();game.add_child(cam)
	w=W.new();game.add_child(w);w.setup(game,ground,truck,cam)
	# F04 rain
	var road:float=settle(0,2,"asphalt");var mud:float=settle(3,2,"mud");var gravel:float=settle(0,2,"gravel")
	check(mud<road and road<gravel,"heavy rain grip kept: gravel %.2f, asphalt %.2f, mud %.2f"%[gravel,road,mud])
	check(settle(0,1,"asphalt")>road+0.08,"light rain takes less grip than heavy rain")
	check(settle(0,2,"asphalt",24.0)<road-0.05 and absf(settle(0,2,"asphalt",10.0)-road)<0.01,"standing water floats the tyres only at high speed")
	settle(3,2,"mud");var wet_drag:float=truck.weather_drag;settle(3,0,"mud")
	check(wet_drag>0.004 and truck.weather_drag==0.0,"soaked mud also drags more")
	# F05 thunder
	game.settings_values.reduced_motion=false;w.reset(0,3)
	var delays:Array=[];var flashes:int=0;var due:float=-1.0
	for i in 30*180:
		w.tick(1.0/30.0)
		if w._thunder_due>=0.0 and due<0.0:due=w._thunder_due;delays.append(due-w.time_s);flashes+=1
		elif w._thunder_due<0.0:due=-1.0
	check(flashes>=5 and flashes<=12,"%d strikes in 3 minutes"%flashes)
	check(delays.min()>0.8 and delays.max()<7.0 and delays.max()-delays.min()>1.5,"thunder comes later when the strike is further away: %.1f to %.1f s"%[delays.min(),delays.max()])
	check(w.flash_light(0.37,{})>0.5 and w.flash_light(0.37,{"reduced_motion":true})==0.0 and w.flash_light(0.37,{"lightning_flash":false})==0.0,"flashes can be switched off, by themselves or with Less motion")
	# F06 fog
	settle(0,4,"asphalt",22.0)
	check(w.sight_m<130.0 and w.warning(22.0).begins_with("Fog") and w.warning(5.0)=="","fog warns a fast driver and leaves a slow one alone: "+w.warning(22.0))
	var fog:float=W.safe_speed(100.0,0.95);var storm:float=W.safe_speed(100.0,0.42)
	check(fog>9.0 and fog<20.0 and storm<fog and W.safe_speed(1600.0,1.0)>30.0,"speed that can still stop in sight: fog %d, fog on snow %d km/h"%[roundi(fog*3.6),roundi(storm*3.6)])
	# F07 wind
	w.reset(0,9);var side:Array=[]
	for i in 30*60:
		w.tick(1.0/30.0)
		if i>900:side.append(truck.weather_wind)
	check(side.max()-side.min()>0.25,"wind comes in gusts: %.2f to %.2f m/s2"%[side.min(),side.max()])
	var before:float=truck.weather_wind;truck.rotation.y=PI;w.tick(0.0001)
	check(before*truck.weather_wind<0.0,"after a U-turn the same wind pushes the other side");truck.rotation.y=0.0
	ground.tunnel=true;w.tick(0.0001);check(truck.weather_wind==0.0 and truck.weather_headwind==0.0,"no wind inside a tunnel");ground.tunnel=false
	var a:Array=[];var b:Array=[]
	for quality in 2:
		game.settings_values.weather_quality=quality*2;w.reset(6,9)
		for i in 300:
			w.tick(1.0/30.0);(a if quality==0 else b).append([truck.weather_wind,truck.weather_grip,w.sight_m])
	check(a==b,"weather detail in the settings never changes wind, grip or sight");game.settings_values.weather_quality=0
	# F08 dust
	var film:float=settle(1,6,"asphalt");var loose:float=settle(1,6,"sand")
	check(film<0.85 and loose>film+0.08,"blown sand makes asphalt slippery (%.2f), a sand road hardly changes (%.2f)"%[film,loose])
	check(truck.weather_dust>0.8 and w.sight_m<190.0,"a dust storm chokes the engine air and hides the road");settle(1,0,"sand");check(truck.weather_dust==0.0,"clear desert air is clean")
	# F09 snow
	var flakes:float=settle(4,5,"asphalt");var blizzard:float=settle(4,7,"asphalt");var on_snow:float=settle(4,7,"snow")
	check(blizzard<flakes and flakes<0.7,"snow on asphalt: snowfall %.2f, snowstorm %.2f"%[flakes,blizzard])
	check(on_snow>blizzard and on_snow<0.9,"fresh snow changes a road that is already white less (%.2f)"%on_snow)
	settle(4,7,"snow");check(truck.weather_drag>0.01,"deep fresh snow holds the truck back")
	var early:float=settle(4,7,"asphalt",0.0,3.0);check(early>blizzard+0.1,"snow builds up instead of appearing at once")
	settle(4,7,"snow");w.apply_rules({"weather_traction":false,"wind_sim":false})
	check(truck.weather_grip==1.0 and truck.weather_drag==0.0 and truck.weather_wind==0.0 and truck.weather_headwind==0.0,"rules switched off in the settings take the effect away")
	for id in W.NAMES.size():
		for name in Surface.PROFILES:
			var g:float=settle(id%10,id,name,20.0,2.0)
			if not (is_finite(g) and g>0.2 and g<=1.0):check(false,"bounded grip %s %d"%[name,id])
	check(true,"grip stays bounded for all %d weathers on all %d surfaces"%[W.NAMES.size(),Surface.PROFILES.size()])
	print("WEATHER DRIVING RESULT failures=",failures);game.queue_free();quit(1 if failures else 0)
