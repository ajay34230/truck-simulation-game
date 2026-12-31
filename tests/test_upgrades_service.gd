extends SceneTree
const Help=preload("res://tests/dock_help.gd")
## Every upgrade changes the driving, and every part wears, asks for care and recovers.
const T=preload("res://scripts/truck.gd")
const P=preload("res://scripts/part_service.gd")
const Economy=preload("res://scripts/economy.gd")
const M=preload("res://scenes/main.tscn")
const DT:float=1.0/30.0
class Road extends Node:
	var total_length:float=200000.0
	var region_id:int=0
	var grade:float=0.0
	var surface:String="bridge"
	func pose(s:float,_branch:int=0)->Dictionary:
		return {"position":Vector3(0,s*grade,-s),"forward":Vector3(0,grade,-1).normalized(),"right":Vector3.RIGHT,"slope":grade,"width":60.0,"surface":surface,"friction":1.0}
var failures:int=0
var w:Road
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func rising(a:Array)->bool:
	for i in range(1,a.size()):
		if a[i]<=a[i-1]:return false
	return true
func falling(a:Array)->bool:
	var b:=a.duplicate();b.reverse();return rising(b)
func fmt(a:Array)->String:
	var out:PackedStringArray=[]
	for v in a:out.append("%.1f"%v)
	return " ".join(out)
func fresh(t,m:int,up:Dictionary,load_part:float=1.0)->void:
	t.setup(w,m,up,float(T.SPECS[m].capacity)*load_part);t.damage=0.0;t.fuel=100.0
func accelerate(t)->float:
	var c:float=0.0
	while t.speed_mps<50.0/3.6 and c<60.0:t.step(DT,1,0,0,false);c+=DT
	return c
func stop(t)->float:
	t.reset_at(500.0);t.speed_mps=15.0;var from:float=t.distance_m
	while t.speed_mps>0.05:t.step(DT,0,1,0,false)
	return t.distance_m-from
func commute(t,km:float)->void:
	# Town-like use: speed up, cruise, brake to a stop, every 700 m.
	var end:float=t.distance_m+km*1000.0;var leg:float=t.distance_m
	while t.distance_m<end:
		var into:float=t.distance_m-leg
		t.heading_error=0.0;t.lateral_m=0.0;t.fuel=100.0
		if into>650.0:
			t.step(DT,0,0.55,0,false)
			if t.speed_mps<0.4:leg=t.distance_m
		else:t.step(DT,0.8 if t.speed_mps<15.0 else 0.15,0,0,false)
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	w=Road.new();root.add_child(w)
	var t:=T.new();root.add_child(t)
	for m in 3:
		var times:Array=[];var tops:Array=[];var climbs:Array=[];var stops:Array=[];var grips:Array=[];var shocks:Array=[];var crashes:Array=[];var ranges:Array=[];var loads:Array=[]
		for level in 6:
			w.grade=0.0
			fresh(t,m,{"engine":level});times.append(accelerate(t))
			for i in 1000:t.step(DT,1,0,0,false)
			tops.append(t.speed_mps*3.6)
			w.grade=0.095;t.reset_at(500.0);t.speed_mps=8.0;t.fuel=100.0
			for i in 900:t.step(DT,1,0,0,false)
			climbs.append(t.speed_mps*3.6);w.grade=0.0
			fresh(t,m,{"brakes":level});stops.append(stop(t))
			fresh(t,m,{"tyres":level});t.weather_grip=0.5;t.speed_mps=14.0
			for i in 5:t.step(DT,0,0,0,false)
			grips.append(t.lateral_force_capacity/t.get_gross_mass_kg()/9.81*100.0);t.weather_grip=1.0
			fresh(t,m,{"suspension":level});w.surface="concrete";t.reset_at(1020.0)
			while t.distance_m<1040.0:t.speed_mps=15.0;t.heading_error=0.0;t.step(DT,0,0,0,false)
			shocks.append(t.component_wear.suspension);w.surface="bridge"
			fresh(t,m,{"durability":level});t.apply_collision_impulse(Vector2(-4,0),Vector2.ZERO,6.0,0.5*t.get_gross_mass_kg()*16.0);crashes.append(t.damage)
			fresh(t,m,{"fuel_capacity":level});t.speed_mps=14.0;var from:float=t.distance_m
			for i in 900:t.step(DT,0.4 if t.speed_mps<14.0 else 0.1,0,0,false)
			ranges.append((t.distance_m-from)/1000.0/(100.0-t.fuel)*100.0)
			fresh(t,m,{"cargo_capacity":level});loads.append(t.get_capacity())
		var n:String=T.TRUCK_NAMES[m]
		check(falling(times) and rising(tops) and rising(climbs),"%s engine 0 to 5: 0-50 km/h %s s, top %s km/h, 9.5%% climb %s km/h"%[n,fmt(times),fmt(tops),fmt(climbs)])
		check(falling(stops),"%s brakes 0 to 5: loaded stop from 54 km/h %s m"%[n,fmt(stops)])
		check(rising(grips),"%s tyres 0 to 5: wet cornering grip %s %% g"%[n,fmt(grips)])
		check(falling(shocks),"%s suspension 0 to 5: wear from one pothole %s"%[n,fmt(shocks)])
		check(falling(crashes),"%s durability 0 to 5: same crash damages %s"%[n,fmt(crashes)])
		check(rising(ranges) and rising(loads),"%s fuel tank 0 to 5: range %s km; load %s kg"%[n,fmt(ranges),fmt(loads)])
	# Ordinary use wears every part, in a sensible order, with no body damage.
	for m in 3:
		fresh(t,m,{},0.6);commute(t,12.0)
		var rate:Dictionary={}
		for key in T.WEAR_COMPONENTS:rate[key]=t.component_wear[key]/12.0
		var lines:PackedStringArray=[]
		for key in rate:lines.append("%s %.0f"%[key,P.SERVICE_AT/maxf(0.0001,rate[key])])
		print("INFO %s km to first service: %s"%[T.TRUCK_NAMES[m],", ".join(lines)])
		var all_wear:bool=true
		for key in rate:all_wear=all_wear and rate[key]>0.0
		check(all_wear and t.damage==0.0 and rate.tyres>rate.engine and rate.brakes>rate.engine and rate.engine>rate.bodywork,"%s every part ages in normal use, tyres and brakes first"%T.TRUCK_NAMES[m])
		var km:float=P.SERVICE_AT/rate.tyres
		check(km>35.0 and km<200.0,"%s first tyre service after about %.0f km"%[T.TRUCK_NAMES[m],km])
		var plain:float=rate.tyres;fresh(t,m,{"tyres":5},0.6);commute(t,6.0)
		check(t.component_wear.tyres/6.0<plain*0.85,"%s upgraded tyres last longer"%T.TRUCK_NAMES[m])
	# Each worn part has its own effect on the truck.
	fresh(t,1,{});var good_time:float=accelerate(t);var good_stop:float=stop(t)
	for part in ["engine","transmission"]:
		fresh(t,1,{});t.wear_state({part:80.0});check(accelerate(t)>good_time*1.2,"worn %s is slower"%part)
	fresh(t,1,{});t.wear_state({"brakes":80.0});check(stop(t)>good_stop*1.3,"worn brakes stop later")
	fresh(t,1,{});var used:Array=[]
	for wear in [0.0,80.0]:
		fresh(t,1,{});t.wear_state({"fuel_system":wear})
		for i in 600:t.step(DT,0.6,0,0,false)
		used.append(100.0-t.fuel)
	check(used[1]>used[0]*1.2,"worn fuel system burns more: %.2f to %.2f %%"%used)
	var hurt:Array=[];var cargo:Array=[]
	for wear in [0.0,80.0]:
		fresh(t,1,{});t.wear_state({"chassis":wear,"cargo_platform":wear});t.cargo_condition=100.0
		t.apply_collision_impulse(Vector2(-3,0),Vector2.ZERO,5.0,0.5*t.get_gross_mass_kg()*9.0);hurt.append(t.damage);cargo.append(100.0-t.cargo_condition)
	check(hurt[1]>hurt[0]*1.2 and cargo[1]>cargo[0]*1.2,"worn chassis and cargo bed take crashes worse")
	t.wear_enabled=false;t.wear_state({});commute(t,2.0);check(t.component_wear.tyres==0.0,"wear switched off in settings stays off");t.free()
	# Garage: states, prices, service, replacement, saving.
	check(P.state(39.9)=="good" and P.state(40.0)=="service" and P.state(75.0)=="replace","good, service and replace points")
	check(P.price(74.9,900.0)<P.price(75.0,900.0) and P.price(0.0,900.0)==0,"replacing costs more than servicing in time")
	var main=M.instantiate();root.add_child(main);await process_frame
	main.economy.coins=5000;main.economy.record_component_wear(0,{"tyres":45.0,"engine":80.0,"brakes":10.0})
	check(main.economy.parts_due(0)==["engine","tyres"],"worst part is listed first")
	var named:bool=true
	for item in main.front.COMPONENTS:named=named and P.note(str(item[0]),1)!=""
	check(named,"every garage upgrade says what it gives")
	main._open_page("home");await process_frame
	var badge:Node=main.front.find_child("ServiceBadge",true,false)
	check(badge!=null and badge.text=="2","home shows 2 parts waiting on the Garage button")
	var price:int=main.economy.component_repair_price(0,"engine");var coins:int=main.economy.coins
	main._menu_request("repair_component",{"index":0,"component":"engine"})
	check(main.economy.coins==coins-price and main.economy.parts_due(0)==["tyres"],"replacing the engine costs %d coins and clears it"%price)
	main._menu_request("start_contract",{"index":0});Help.pick_up(main)
	main._service_timer=0.0;main._ask_for_service(0.1)
	check(str(main.message).begins_with("Tyres · Service due"),"the truck asks for tyre service while driving: "+str(main.message))
	main.message="";main._service_timer=0.0;main._ask_for_service(0.1)
	check(main.message=="","it asks once, not every second")
	main.truck.component_wear.tyres=76.0;main._service_timer=0.0;main._ask_for_service(0.1)
	check(str(main.message)=="Tyres · Worn out, replace it","then asks for replacement")
	main.free()
	print("UPGRADES SERVICE RESULT failures=",failures);quit(1 if failures else 0)
