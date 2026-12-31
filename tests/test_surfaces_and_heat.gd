extends SceneTree
## Road surface data, wheel-by-wheel hazards, brake and engine heat (group B).
const Surface=preload("res://scripts/road_surface.gd")
const Suspension=preload("res://scripts/truck_suspension.gd")
const P=preload("res://scripts/part_service.gd")
const Heat=preload("res://scripts/part_heat.gd")
var failures:int=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1

func _initialize()->void:
	_surfaces();_hazards();_brakes();_engine();_wear()
	print("SURFACES HEAT RESULT failures=",failures);quit(1 if failures else 0)

func sample(name:String)->Dictionary:
	return Surface.sample({"surface":name,"friction":1.0},0.0,0,0)

func _surfaces()->void:
	var whole:bool=true
	for name:String in Surface.PROFILES:
		var p:=sample(name)
		for key in ["grip","rolling","roughness","speed","wet_grip","tyre_wear","dust"]:whole=whole and p.has(key) and is_finite(float(p[key]))
		whole=whole and p.rolling>=0.008 and p.rolling<=0.12 and p.wet_grip>0.3 and p.wet_grip<=1.0 and p.tyre_wear>0.0 and p.dust>=0.0 and p.dust<=1.0
	check(whole,"every surface has drag, roughness, wet grip, tyre wear and dust inside sane limits")
	var drag:Array=[]
	for name in ["asphalt","damaged_asphalt","gravel","dirt","sand","mud"]:drag.append(float(sample(name).rolling))
	var rising:bool=true
	for i in range(1,drag.size()):rising=rising and drag[i]>drag[i-1]
	check(rising,"drag rises from asphalt to mud: %s"%str(drag))
	check(sample("mud").rolling/sample("asphalt").rolling>3.5,"mud holds the truck back several times more than asphalt")
	check(sample("ice").rolling<sample("snow").rolling and sample("ice").grip<sample("snow").grip,"ice rolls easily but grips less than snow")
	check(sample("mud").wet_grip<sample("gravel").wet_grip and sample("gravel").wet_grip>sample("asphalt").wet_grip,"rain hurts mud most and drained gravel least")
	check(sample("sand").dust>0.8 and sample("wet").dust==0.0 and sample("snow").dust==0.0,"only dry loose ground makes dust")
	check(sample("rocky").tyre_wear>sample("asphalt").tyre_wear and sample("snow").tyre_wear<sample("asphalt").tyre_wear,"rock cuts tyres, snow spares them")

func _hazards()->void:
	var hole:Dictionary={"id":0,"center":100.0,"width":1.65,"height":0.095,"kind":"pothole","speed":18}
	var side:float=Suspension.pothole_lateral(hole) # right side for an even id
	var breaker:Dictionary={"id":0,"center":100.0,"width":3.2,"height":0.085,"kind":"speed breaker","speed":25}
	# Front axle first, rear axle one wheelbase later, only the wheels on that side.
	var hits:Array=[]
	var s:float=90.0
	while s<110.0:
		for hit in Surface.wheel_hits(s,s+0.5,0.0,1.9,3.7,1.0,hole):hits.append({"s":s,"wheel":hit.wheel,"cover":hit.cover})
		s+=0.5
	check(hits.size()==2 and hits[0].wheel==1 and hits[1].wheel==3,"a pothole on the right meets the front right, then the rear right wheel")
	check(absf(hits[1].s-hits[0].s-3.7)<0.6,"the rear wheel arrives one wheelbase later")
	hits.clear();s=110.0
	while s>90.0:
		for hit in Surface.wheel_hits(s,s-0.5,0.0,1.9,3.7,-1.0,hole):hits.append(hit)
		s-=0.5
	check(hits.size()==2 and hits[0].wheel==0 and hits[1].wheel==2,"driving back after a U-turn it is on the left, front wheel first")
	hits.clear();s=90.0
	while s<110.0:
		hits.append_array(Surface.wheel_hits(s,s+0.5,-side*2.4,1.9,3.7,1.0,hole));s+=0.5
	check(hits.is_empty(),"steering round the pothole misses it")
	hits.clear()
	hits.append_array(Surface.wheel_hits(90.0,110.0,0.0,1.9,3.7,1.0,breaker))
	check(hits.size()==4,"a speed breaker is met by all four wheels, also in one very long step")
	check(Surface.wheel_hits(100.0,100.0,0.0,1.9,3.7,1.0,breaker).is_empty(),"standing on a breaker does nothing")
	var last:float=-1.0;var grows:bool=true;var values:Array=[]
	for kmh in [5.0,10.0,20.0,40.0,60.0]:
		var hurt:float=0.0
		for hit in hits:hurt+=Surface.wheel_impact(kmh/3.6,breaker,hit.cover,1.0)
		values.append(snappedf(hurt,0.01))
		grows=grows and hurt>=last;last=hurt
	check(grows and values[0]<0.01 and values[1]<0.01 and values[3]>0.1 and values[4]>0.8,"breaker at 5, 10, 20, 40, 60 km/h: impact %s"%str(values))
	check(Surface.wheel_impact(16.0,hole,1.0,1.4)>Surface.wheel_impact(16.0,hole,1.0,1.0),"a heavily loaded wheel is hit harder")
	check(Surface.wheel_impact(16.0,hole,0.0,1.0)==0.0,"a wheel that only passes near feels nothing")

func descend(temp:float,seconds:float,power:float,speed:float)->float:
	# power = heat put into the brakes, W per kg of empty truck
	for i in int(seconds*10.0):temp=Heat.brake_step(temp,power,speed,20.0,0.1)
	return temp

func _brakes()->void:
	var stop:float=Heat.brake_step(20.0,3780.0,12.0,20.0,0.1)
	check(stop>40.0 and stop<90.0,"one loaded stop from 80 km/h warms the brakes to %.0f C"%stop)
	# Loaded 1.6 x empty mass on 9 %, 45 km/h, no engine braking: 1.6*9.81*0.09*12.5 W/kg.
	var after:Array=[]
	for s in [60,180,360]:after.append(roundi(descend(20.0,s,17.7,12.5)))
	check(after[0]<200 and after[1]>200 and after[2]>300,"riding the brakes down 9 %%: %s C after 1, 3 and 6 minutes"%str(after))
	check(descend(20.0,360.0,3.0,12.5)<Heat.BRAKE_HOT,"with a low gear holding the truck the brakes stay cool")
	var hot:float=descend(400.0,120.0,0.0,14.0);var parked:float=descend(400.0,120.0,0.0,0.0)
	check(hot<parked and parked<400.0,"moving air cools faster: %.0f C against %.0f C parked, after 2 minutes"%[hot,parked])
	check(descend(400.0,3600.0,0.0,14.0)<25.0 and descend(400.0,3600.0,0.0,14.0)>=20.0,"brakes return to the air temperature, never below")
	check(descend(20.0,3600.0,400.0,10.0)<=Heat.BRAKE_MAX,"heat stays bounded")
	check(Heat.brake_fade(20.0)==1.0 and Heat.brake_fade(Heat.BRAKE_HOT)==1.0 and Heat.brake_fade(400.0)<0.8 and Heat.brake_fade(9999.0)>=0.4,"cool brakes are full strength, very hot ones keep at least 40 %")
	check(is_equal_approx(Heat.brake_step(200.0,10.0,10.0,20.0,0.2),Heat.brake_step(Heat.brake_step(200.0,10.0,10.0,20.0,0.1),10.0,10.0,20.0,0.1)) or absf(Heat.brake_step(200.0,10.0,10.0,20.0,0.2)-Heat.brake_step(Heat.brake_step(200.0,10.0,10.0,20.0,0.1),10.0,10.0,20.0,0.1))<0.05,"result does not depend on the frame rate")
	check(Heat.brake_wear(100.0)==1.0 and Heat.brake_wear(400.0)>1.5 and Heat.brake_wear(9999.0)<=5.0,"overheated linings wear faster, within a limit")

func drive(share:float,speed:float,air:float,health:float,seconds:float,from:float=20.0)->float:
	for i in int(seconds*10.0):from=Heat.engine_step(from,share,speed,air,health,0.1)
	return from

func _engine()->void:
	var cruise:float=drive(0.30,16.0,20.0,1.0,1200.0)
	check(cruise>80.0 and cruise<98.0,"steady cruise settles at %.0f C"%cruise)
	check(drive(0.05,0.0,-8.0,1.0,1200.0)<=95.0,"idling in snow never overheats")
	var climb:float=drive(1.0,9.0,20.0,1.0,900.0)
	check(climb>cruise and climb<Heat.ENGINE_HOT,"full-power climb at 32 km/h with a healthy engine holds %.0f C"%climb)
	var desert:float=drive(1.0,5.0,42.0,1.0,900.0)
	check(desert>Heat.ENGINE_HOT and desert<=Heat.ENGINE_MAX,"crawling at full power in 42 C air overheats: %.0f C"%desert)
	check(drive(1.0,9.0,20.0,0.4,900.0)>climb,"a worn engine runs hotter")
	check(drive(0.10,12.0,42.0,1.0,300.0,desert)<Heat.ENGINE_HOT-4.0,"easing off cools it again within 5 minutes")
	check(Heat.engine_power(90.0)==1.0 and Heat.engine_power(Heat.ENGINE_HOT)==1.0 and Heat.engine_power(Heat.ENGINE_MAX)>=0.6 and Heat.engine_power(Heat.ENGINE_MAX)<0.8,"an overheated engine protects itself with less power, never stops")
	check(Heat.engine_wear(95.0)==1.0 and Heat.engine_wear(Heat.ENGINE_MAX)>3.0,"overheating ages the engine")
	check(Heat.air(1)>35.0 and Heat.air(4)<0.0 and Heat.air(99)>-50.0,"desert air is hot, snow mountain air is freezing")
	check(Heat.valid({"brakes":300.0,"engine":95.0},1)=={"brakes":300.0,"engine":95.0} and Heat.valid({},1)==Heat.start(1) and Heat.valid({"brakes":NAN,"engine":"x"},1)==Heat.start(1),"an old or broken save starts at normal temperatures")

func _wear()->void:
	var full:Dictionary=P.use_wear(1000.0,0.5,0.025,0.6,0.6,0.0,0.0,0.0)
	var over:Dictionary=P.use_wear(1000.0,0.5,0.025,0.6,0.6,0.0,0.0,0.0,1.0,1.4)
	var same:bool=true
	for key in full:same=same and is_equal_approx(full[key],P.use_wear(1000.0,0.5,0.025,0.6,0.6,0.0,0.0,0.0,1.0,1.0)[key])
	check(same,"a truck within its load limit wears as before")
	check(over.transmission>full.transmission*1.5 and over.suspension>full.suspension*1.5 and over.chassis>full.chassis*1.5 and over.bodywork==full.bodywork,"40 % overload wears gearbox, springs and frame much faster")
	check(P.use_wear(1000.0,0.5,0.025,0.6,0.6,0.0,0.0,0.0,1.8).tyres>full.tyres*1.7,"cutting ground wears tyres faster")
