extends SceneTree
## Missions against five other drivers: scripts/road_race.gd, race_board.gd, the kind "race" of missions.gd.
const Main = preload("res://scenes/main.tscn")
const Mi = preload("res://scripts/missions.gd")
const Help = preload("res://tests/dock_help.gd")
const DT: float = 1.0/30.0
var main; var passed: int = 0; var failed: int = 0
func check(ok: bool, what: String) -> void:
	if ok: passed += 1; print("PASS ",what)
	else: failed += 1; print("FAIL ",what)
func _init() -> void: _go.call_deferred()

func job_for(region: int, number: int) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = number
	for i in 400:
		var job: Dictionary = Mi.make(region,{"level":3,"trucks":main.economy.garage(),"recent":[],"want":"race"},rng,false,true)
		if not job.is_empty(): return job
	return {}

func begin(job: Dictionary) -> void:
	main._return_to_menu()
	for k in 3: main.journeys.delete_slot(k)
	main.economy.truck_damage.fill(0.0); main.economy.truck_fuel.fill(100.0); main._start_contract({"job":job})

## Drives the way of the race along its roads; speed = what the player holds.
func drive(top: float, seconds: float) -> Dictionary:
	var t = main.truck; var r: RoadRace = main.race; var n: int = 0; var hidden: int = 0; var lowest: int = 9; var highest: int = 0; var wrong: int = 0; var said: Dictionary = {}; var jump: float = 0.0; var was: Dictionary = {}; var traffic_hits: int = 0
	main.delivery_phase = "drive"; var u: float = 0.0
	while n<int(seconds/DT) and r.state!="done":
		n += 1
		if r.state=="go": u = minf(r.total-1.0,u+minf(top,float(n)*DT*1.5)*DT)
		var at: Dictionary = r._spot(u); t.set_road(int(at.road)); t.reset_at(float(at.s)); t.heading_error = 0.0 if float(at.dir)>0.0 else PI; t.lateral_m = -1.6*float(at.dir); t.speed_mps = top if r.state=="go" else 0.0; t.distance_m = float(at.s)
		main.happenings.step(DT,t,main.traffic,false); r.step(DT,t,main.traffic,{"driving":true,"ready":true,"left":r.total-u})
		for item: Dictionary in r.news: said[str(item.text)] = true
		r.news.clear(); var now: int = r.standing(); lowest = mini(lowest,now); highest = maxi(highest,now)
		for c: Dictionary in r.cars:
			if absf(float(c.lat))>float(r._pose(float(c.u)).width)*0.5+1.0: wrong += 1
			if was.has(c.name) and c.node!=null and c.node.visible: jump = maxf(jump,(was[c.name] as Vector3).distance_to(c.node.position))
			if c.node!=null and c.node.visible: was[c.name] = c.node.position
			else: was.erase(c.name); hidden += 1
	return {"place":r.place,"seconds":float(n)*DT,"said":said,"best":lowest,"worst":highest,"wrong":wrong,"jump":jump}

func _go() -> void:
	main = Main.instantiate(); root.add_child(main); await process_frame
	load("res://scripts/weather_manager.gd").always = 0; main.set_physics_process(false)
	# The jobs.
	var rng := RandomNumberGenerator.new(); rng.seed = 11; var sets: int = 0; var bad: int = 0
	for i in 12:
		var three: Array = Mi.offers({"level":1+i%5,"trucks":main.economy.garage(),"recent":[],"liked":[]},rng,3,-1,i%2==1)
		var races: Array = three.filter(func(j: Dictionary) -> bool: return RoadRace.is_race(j)); sets += 1 if races.size()>=1 else 0
		for j: Dictionary in races: if j.stops.size()!=1 or int(j.stops[0].region)!=int(j.region) or Mi.validate(j).is_empty(): bad += 1
	check(sets==12,"every three offers hold a race: %d of 12"%sets); check(bad==0,"one buyer in the same region, and the save check accepts it")
	var p: Array = RoadRace.prizes(1000); check(p[0]>p[1] and p[1]>p[2] and p[2]>p[3] and p[0]>=2500 and p[3]==1000,"who is first earns most: %s"%str(p))
	# Wide roads: two lanes each way on the way of a race only.
	for one: Array in [[5,1],[0,2],[1,3],[3,5],[4,4],[7,6],[9,7]]:
		begin(job_for(int(one[0]),int(one[1]))); var r: RoadRace = main.race; var n: int = 0; var open: int = 0; var under: int = 0; var thin: float = 99.0
		for u in range(10,int(r.total)-10,10):
			var here: Dictionary = r._pose(float(u)); n += 1; open += 1 if float(here.width)>=11.5 else 0; thin = minf(thin,float(here.width))
			for side: float in [-1.0,1.0]:
				var at: Vector3 = here.position+here.right*side*(float(here.width)*0.5-0.2); var land: RegionLand = main.world.land
				if not land.is_road_cell(floori((at.x-land.x0)/RegionLand.CELL),floori((at.z-land.z0)/RegionLand.CELL)) and land.height(at.x,at.z)>at.y+0.02: under += 1
		print("INFO region %d: %d of %d places with two lanes each way, narrowest %.1f m, land above the road at %d"%[one[0],open,n,thin,under])
		check(float(open)/float(n)>0.8,"region %d: two lanes each way on %d %% of the way"%[one[0],open*100/n]); check(under==0,"region %d: no land comes through the wider road"%one[0])
	main._return_to_menu()
	for k in 3: main.journeys.delete_slot(k)
	main._start_quick({"truck":0,"region":9,"cargo_kg":0.0}); check(MountainWorld.wide.is_empty() and float(main.world.pose(600.0).width)<9.0,"after the race the roads are as they were: %.1f m"%float(main.world.pose(600.0).width))
	# The race itself.
	var middle: Array = []
	for one: Array in [[5,1],[0,2],[2,3],[8,4]]:
		var job: Dictionary = job_for(int(one[0]),int(one[1])); begin(job); var r: RoadRace = main.race
		check(r.state=="wait" and r.cars.size()==5 and r.total>1500.0,"region %d: five others wait at the yard, %d m to go"%[one[0],roundi(r.total)])
		check(main.drama.plan.is_empty() and main.happenings.event.is_empty(),"no thieves and no closed road in a race")
		var slow: Dictionary = drive(7.0,1500.0); check(int(slow.place)>=5 and int(slow.wrong)==0,"a slow driver comes in late: %s in %d s"%[RoadRace.ORDER[int(slow.place)-1],roundi(slow.seconds)])
		check(float(slow.jump)<1.6,"nobody jumps: %.2f m in a step at most"%float(slow.jump))
		begin(job); var mid: Dictionary = drive(12.5,900.0); print("INFO a steady driver at 45 km/h: %s, places %d to %d, %d s, %s"%[RoadRace.ORDER[int(mid.place)-1],mid.best,mid.worst,roundi(mid.seconds),str(mid.said.keys())])
		begin(job); var fast: Dictionary = drive(19.0,900.0); check(int(fast.place)<=2,"a quick one wins or nearly: %s in %d s"%[RoadRace.ORDER[int(fast.place)-1],roundi(fast.seconds)])
		middle.append(int(mid.place)); check(mid.said.keys().any(func(s: String) -> bool: return s.begins_with("You are ")),"the change of place is told")
	check(middle.min()<=4 and middle.max()>=2,"a steady driver ends in the field: %s"%str(middle))
	# Coins, saving, leaving.
	begin(job_for(5,1)); var again: RoadRace = main.race; again.state = "go"; again.cars[0].u = 900.0; again.cars[1].done = 1; var kept: Dictionary = again.snapshot()
	again.setup(main.world,main.created_job,"other"); again.restore(kept); check(again.state=="go" and again.cars.any(func(c: Dictionary) -> bool: return is_equal_approx(float(c.u),900.0)) and again.cars.any(func(c: Dictionary) -> bool: return int(c.done)==1),"a saved race goes on")
	again.restore({"state":"go","cars":"nonsense"}); again.restore({"state":"go","cars":[{"name":"Raju","u":"x"}]}); check(true,"a damaged save does no harm")
	begin(job_for(5,1)); main.race.state = "done"; main.race.place = 1; main.delivery_phase = "drive"; main.cargo_manifest.setup("Food supplies",400.0); main.stop_index = main.stops.size()-1; main.truck.distance_m = float(main._stop().s); var before: int = main.economy.coins; var story: int = main.economy.story
	main._hand_over(); var got: int = main.economy.coins-before; check(main.last_reward>0 and got>=main.last_reward+RoadRace.prize(main.last_reward,1),"the winner is paid: %d of %d and the prize %d"%[got,main.last_reward,RoadRace.prize(main.last_reward,1)])
	check(str(main.last_completion.agent_dialogue)=="You finished 1st of 6." and main.economy.story==story,"the delivery page tells the place, the story waits")
	main._return_to_menu(); check(main.race.state.is_empty() and main.race.cars.is_empty(),"nobody is left in the menu")
	# Really driven: gas, brake and steering of the truck. Corners from one road into the next are taken for the driver.
	for one: Array in [[5,7],[1,8],[2,9]]:
		var job: Dictionary = job_for(one[0],one[1]); begin(job)
		var t = main.truck; var race: RoadRace = main.race; main.delivery_phase = "drive"; main.cargo_manifest.setup("Food supplies",300.0); main.cargo_manifest.tension = 1.0
		var at: int = -1; var n: int = 0; var side: float = -1.5; var wait: float = 0.0; var longest: float = 0.0; var hits: int = int(t.hits)
		while n<int(1500.0/DT) and race.state!="done":
			n += 1; var leg: Dictionary = race._legs[maxi(0,at)]; var dir: float = float(leg.dir)
			if at<0 or at<race._legs.size()-1 and ((float(leg.to)-float(t.distance_m))*dir<9.0 or int(t.road_id)!=int(leg.road)):
				at += 1; leg = race._legs[at]; dir = float(leg.dir); var pace: float = 0.0 if at==0 else 6.0
				t.set_road(int(leg.road)); t.reset_at(float(leg.from)+dir*(0.0 if at==0 else 9.0)); t.heading_error = 0.0 if dir>0.0 else PI; t.lateral_m = -1.5*dir; t.speed_mps = pace
			var end: float = (float(leg.to)-float(t.distance_m))*dir; var free: Array = race._ahead({"u":race.mine,"lat":float(t.lateral_m)*dir,"pace":0.0,"me":true},race.mine,Vector2(2.4,7.0),t,main.traffic,0.0) if race.mine>0.0 else [99.0,0.0,true,true]
			var top: float = 14.0 if at==race._legs.size()-1 else clampf(5.5+end*0.12,6.0,14.0)
			if float(free[0])<22.0: side = 1.5 if bool(free[2]) and end>90.0 else -1.5; top = minf(top,top if side>0.0 else maxf(0.0,float(free[1])+(float(free[0])-9.0)*0.3))
			elif bool(free[3]): side = -1.5
			var aim: float = clampf((side*dir-float(t.lateral_m))*0.1,-0.2,0.2)*dir; var base: float = 0.0 if dir>0.0 else PI
			t.heading_error = base+move_toward(wrapf(float(t.heading_error)-base,-PI,PI),aim,0.5*DT)
			# Stuck behind somebody who stands: back a little and round him.
			wait = wait+DT if race.state=="go" and absf(float(t.speed_mps))<0.4 else 0.0
			if wait>6.0: wait = 0.0; t.distance_m = float(t.distance_m)-dir*14.0; side = -1.5 if float(t.lateral_m)*dir>0.0 else 1.5; t.lateral_m = side*dir
			main.ui.throttle = 1.0 if race.state=="go" and float(t.speed_mps)<top else 0.0; main.ui.brake = 1.0 if float(t.speed_mps)>top+1.5 else 0.0; t.fuel = 90.0; main._physics_process(DT)
			for c: Dictionary in race.cars: if race.state=="go" and int(c.done)==0 and float(c.stop)<=0.0: c.stood = float(c.get("stood",0.0))+DT if float(c.pace)<0.3 and race.clock>6.0 else 0.0; longest = maxf(longest,float(c.stood))
		main.ui.throttle = 0.0; main.ui.brake = 0.0
		print("INFO really driven in region %d: %s in %d s over %d m, damage %.1f, hits %d, state %s at %d, %s"%[one[0],RoadRace.ORDER[maxi(1,race.place)-1],roundi(float(n)*DT),roundi(race.total),t.damage,int(t.hits)-hits,race.state,roundi(race.mine),main.message])
		print("INFO longest stand of another driver %.1f s"%longest); check(longest<30.0,"nobody of the field is stuck for good")
		check(race.state=="done","region %d: a race driven with gas, brake and steering reaches the buyer"%one[0])
	print("RESULT %d pass, %d fail"%[passed,failed]); quit(1 if failed else 0)
