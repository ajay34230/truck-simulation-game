extends SceneTree
## Surfaces, heat, wear and weather inside the real driving step, all three trucks.
const T=preload("res://scripts/truck.gd")
const Heat=preload("res://scripts/part_heat.gd")
const Surface=preload("res://scripts/road_surface.gd")
const Help=preload("res://tests/dock_help.gd")
const DT:float=1.0/30.0
class Road extends Node:
	var total_length:float=400000.0
	var region_id:int=0
	var grade:float=0.0
	var surface:String="bridge"
	func pose(s:float,_branch:int=0)->Dictionary:
		return {"position":Vector3(0,s*grade,-s),"forward":Vector3(0,grade,-1).normalized(),"right":Vector3.RIGHT,"slope":grade,"width":60.0,"surface":surface,"friction":1.0}
var failures:int=0
var w:Road
var t
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func fresh(m:int,load_part:float=1.0,region:int=0,up:Dictionary={})->void:
	w.region_id=region;w.grade=0.0;w.surface="bridge"
	t.setup(w,m,up,float(T.SPECS[m].capacity)*load_part);t.reset_at(1000.0)
func descend(seconds:float,mps:float,pedal_only:bool)->void:
	for i in int(seconds/DT):
		t.heading_error=0.0;t.lateral_m=0.0;t.fuel=100.0
		t.step(DT,0.0,clampf((t.speed_mps-mps)*0.5+0.25,0.0,1.0) if pedal_only else (0.6 if t.speed_mps>mps+3.0 else 0.0),0.0,false)
func stop_from(mps:float)->float:
	w.grade=0.0;t.speed_mps=mps;var a:float=t.distance_m
	for i in 2000:
		if t.speed_mps<0.05:break
		t.step(DT,0,1,0,false)
	return t.distance_m-a
func climb(seconds:float)->void:
	for i in int(seconds/DT):t.heading_error=0.0;t.lateral_m=0.0;t.fuel=100.0;t.step(DT,1,0,0,false)
func top(headwind:float,drag:float)->float:
	fresh(1,0.5);t.weather_headwind=headwind;t.weather_drag=drag;climb(70.0);return t.speed_mps*3.6
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	w=Road.new();root.add_child(w);t=T.new();root.add_child(t)
	for m in 3:
		var n:String=T.TRUCK_NAMES[m]
		fresh(m);var cold:float=stop_from(14.0)
		fresh(m);w.grade=-0.09;t.speed_mps=12.0;descend(300.0,12.0,true);var hot:float=t.heat.brakes;var said:String=t.road_warning;var worn:float=t.component_wear.brakes;t.component_wear.brakes=0.0
		var weak:float=stop_from(14.0)
		check(hot>Heat.BRAKE_HOT and weak>cold*1.1 and said.begins_with("Brakes"),"%s 5 minutes on the brakes down 9 %%: %d C, stop from 50 km/h %.0f instead of %.0f m, \"%s\""%[n,roundi(hot),weak,cold,said])
		fresh(m);w.grade=-0.09;t.speed_mps=5.0;descend(300.0,6.0,false)
		check(t.heat.brakes<Heat.BRAKE_HOT and t.speed_mps<16.0 and t.component_wear.brakes<worn*0.7,"%s slowly with the engine holding: brakes %d C, less wear"%[n,roundi(t.heat.brakes)])
	fresh(1);w.grade=-0.09;t.speed_mps=12.0;descend(300.0,12.0,true);var was:float=t.heat.brakes;t.speed_mps=0.0;w.grade=0.0
	for i in 9000:t.step(DT,0,0,0,true)
	check(t.heat.brakes<was*0.75,"parked for 5 minutes the brakes cool from %d to %d C"%[roundi(was),roundi(t.heat.brakes)])
	# Engine.
	# The steepest road climbs 9.5 %. Even an overheated engine must get a full truck up it.
	var crawl:Array=[]
	for m in 3:
		fresh(m,1.0,9);w.grade=0.095;t.speed_mps=3.0
		for i in 900:t.heat.engine=Heat.ENGINE_MAX;t.heading_error=0.0;t.fuel=100.0;t.step(DT,1,0,0,false)
		crawl.append(snappedf(t.speed_mps*3.6,0.1))
	check(crawl.min()>8.0,"fully loaded with an overheated engine, 9.5 %% climb: %s km/h"%str(crawl))
	var steady:Array=[]
	for m in 3:
		fresh(m,1.0,9);w.grade=0.095;t.speed_mps=6.0;climb(180.0);steady.append(roundi(t.heat.engine))
	check(steady.max()<Heat.ENGINE_HOT+3.0,"3 minutes of full-throttle 9.5 %% climb in tropical air: %s C"%str(steady))
	fresh(2,1.0,1);w.grade=0.12;t.speed_mps=4.0;climb(300.0);var slow:float=t.speed_mps;var temp:float=t.heat.engine
	check(temp>Heat.ENGINE_HOT and t.road_warning.begins_with("Engine"),"heavy truck crawling up 12 %% in the desert: %d C, \"%s\""%[roundi(temp),t.road_warning])
	fresh(2,1.0,1);w.grade=0.12;t.speed_mps=4.0;climb(25.0);check(t.speed_mps>slow+0.1,"the hot engine pulls slower: %.1f against %.1f km/h cool"%[slow*3.6,t.speed_mps*3.6])
	fresh(2,1.0,1);t.wear_enabled=false;w.grade=0.12;t.speed_mps=4.0;climb(300.0);check(t.heat==Heat.start(1),"with part wear off nothing heats up")
	# Ordinary town and country driving in the warmest regions never overheats.
	var worst:Dictionary={"engine":0.0,"brakes":0.0}
	for m in 3:
		fresh(m,1.0,[1,9,3][m]);var leg:float=t.distance_m
		for i in 12000:
			t.heading_error=0.0;t.lateral_m=0.0;t.fuel=100.0;w.grade=0.045*sin(t.distance_m/300.0)
			var into:float=t.distance_m-leg
			if into>650.0:
				t.step(DT,0,0.55,0,false)
				if t.speed_mps<0.4:leg=t.distance_m
			else:t.step(DT,0.8 if t.speed_mps<15.0 else 0.2,0,0,false)
			for key in worst:worst[key]=maxf(worst[key],t.heat[key])
	check(worst.engine<Heat.ENGINE_HOT+2.0 and worst.brakes<Heat.BRAKE_HOT,"normal hilly driving, fully loaded, 7 minutes: engine up to %d C, brakes up to %d C, no warning"%[roundi(worst.engine),roundi(worst.brakes)])
	# Overload and ground under the tyres.
	var wear:Array=[]
	for part in [1.0,1.4]:
		fresh(1,part)
		for i in 2400:t.heading_error=0.0;t.fuel=100.0;t.speed_mps=10.0;t.step(DT,0.3,0,0,false)
		wear.append(t.component_wear.duplicate())
	check(wear[1].transmission>wear[0].transmission*1.5 and wear[1].suspension>wear[0].suspension*1.5,"40 % overload wears gearbox and springs much faster")
	wear.clear()
	for name in ["concrete","rocky"]:
		fresh(1,0.5);w.surface=name;t.road_sim_enabled=true
		for i in 900:t.heading_error=0.0;t.fuel=100.0;t.speed_mps=4.0;t.distance_m=1060.0+fmod(i*0.1,50.0);t.step(DT,0.3,0,0,false)
		wear.append(t.component_wear.tyres)
	check(wear[1]>wear[0]*1.5,"sharp rock wears tyres faster than concrete")
	# Hazards, wheel by wheel, through the step. Pothole at 1030 m on this road.
	var harm:Array=[]
	for kmh in [8.0,18.0,45.0,65.0]:
		fresh(1);w.surface="concrete";t.reset_at(1015.0)
		while t.distance_m<1045.0:t.speed_mps=kmh/3.6;t.heading_error=0.0;t.step(DT,0,0,0,false)
		harm.append(snappedf(t.component_wear.suspension,0.01))
	check(harm[0]<0.05 and harm[1]<0.05 and harm[2]>harm[1] and harm[3]>harm[2]*1.5,"pothole at 8, 18, 45, 65 km/h: suspension wear %s"%str(harm))
	fresh(1);w.surface="concrete";t.reset_at(1015.0);t.lateral_m=-2.6
	while t.distance_m<1045.0:t.speed_mps=18.0;t.heading_error=0.0;t.lateral_m=-2.6*signf(preload("res://scripts/truck_suspension.gd").pothole_lateral(Surface.hazard(1030.0,0)));t.step(DT,0,0,0,false)
	check(t.component_wear.suspension<0.1 and t.damage==0.0,"steering round it costs nothing")
	fresh(1);w.region_id=2;w.surface="asphalt";t.reset_at(1015.0)
	var first:Dictionary=Surface.hazard(1030.0,2);var breaker:Array=[]
	for kmh in [15.0,55.0]:
		fresh(1);w.region_id=2;w.surface="concrete";var at:float=190.0;t.reset_at(at-15.0)
		while t.distance_m<at+15.0:t.speed_mps=kmh/3.6;t.heading_error=0.0;t.step(DT,0,0,0,false)
		breaker.append(snappedf(t.component_wear.suspension,0.01))
	check(breaker[0]<0.05 and breaker[1]>0.3,"speed breaker at 15 and 55 km/h: %s"%str(breaker))
	# Weather through the step.
	var calm:float=top(0.0,0.0);var head:float=top(0.5,0.0);var tail:float=top(-0.3,0.0);var snow:float=top(0.0,0.02)
	check(head<calm-1.5 and tail>=calm-0.1 and snow<calm-0.5,"top speed after 70 s: calm %.1f, headwind %.1f, tailwind %.1f, deep snow %.1f km/h"%[calm,head,tail,snow])
	wear.clear()
	for dust in [0.0,1.0]:
		fresh(1);t.weather_dust=dust
		for i in 1800:t.heading_error=0.0;t.fuel=100.0;t.speed_mps=10.0;t.step(DT,0.4,0,0,false)
		wear.append(t.component_wear.engine)
	check(wear[1]>wear[0]*1.3,"dusty air ages the engine faster")
	# Off the road the profile follows the ground under the wheels.
	var kinds:bool=true
	for kind:String in preload("res://scripts/roadside.gd").GROUND:
		var p:Dictionary=Surface.beside(kind);kinds=kinds and p.name==kind and p.wet_grip>0.4 and p.wet_grip<=1.0 and p.tyre_wear>0.0 and p.dust>=0.0
	check(kinds and Surface.beside("sand").dust>0.8 and Surface.beside("grass").wet_grip<Surface.beside("paving").wet_grip,"all ground kinds beside the road know rain, dust and tyre wear")
	t.free();w.free()
	# Temperatures are part of the saved trip.
	var main=preload("res://scenes/main.tscn").instantiate();root.add_child(main);await process_frame
	main.set_physics_process(false);main.set_process(false);main.economy.reset_career();for i in 3:main.journeys.delete_slot(i)
	main._start_contract({"index":0});Help.pick_up(main);main.truck.heat={"brakes":310.0,"engine":104.0};var slot:int=main.journey_slot;main._save_journey(slot,false)
	main._recover();check(main.truck.heat.brakes==310.0,"Recover does not cool the brakes")
	main._return_to_menu();check(main.truck.heat.brakes<60.0,"back in the menu the truck is cool");main._load_journey(slot)
	check(main.truck.heat=={"brakes":310.0,"engine":104.0},"a saved trip keeps the hot brakes")
	var snap:Dictionary=main._snapshot();snap.erase("heat");main.journeys.save_snapshot(snap,slot);main._load_journey(slot);check(main.truck.heat==Heat.start(0),"an older save starts at normal temperatures")
	main._toggle_pause();main._open_page("truck_status");var words:Array=main.front.find_children("*","Label",true,false).map(func(l):return l.text)
	check(words.has("Brakes now") and words.has("Engine now"),"Pause, Truck shows both temperatures")
	print("TRUCK HEAT WEATHER RESULT failures=",failures);main.free();quit(1 if failures else 0)
