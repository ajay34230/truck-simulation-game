extends SceneTree
## Dangerous parts of the Himalaya: scripts/cliffs.gd, the edge in roadside.gd, the fall in truck.gd, the recovery in main.gd.
const Main = preload("res://scenes/main.tscn")
const DT: float = 1.0/30.0
var main; var passed: int = 0; var failed: int = 0
func check(ok: bool, what: String) -> void:
	if ok: passed += 1; print("PASS ",what)
	else: failed += 1; print("FAIL ",what)
func _init() -> void: _go.call_deferred()

func put(road: int, s: float, way: float = 1.0, lat: float = -1.3) -> void:
	var t = main.truck; t.set_road(road); t.reset_at(s); t.heading_error = 0.0 if way>0.0 else PI; t.lateral_m = lat*way; t.settle(main._road().pose(s)); t.speed_mps = 0.0

## Drives a stretch in its own lane. Returns what happened.
func drive(c: Array, way: float, top: float) -> Dictionary:
	var t = main.truck; var from: float = float(c[1])-20.0 if way>0.0 else float(c[2])+20.0; put(int(c[0]),from,way); var hits: int = t.hits; var n: int = 0; var rim: float = 0.0
	while n<6000 and t.fall.is_empty() and (float(t.distance_m)-(float(c[2])+10.0 if way>0.0 else float(c[1])-10.0))*way<0.0:
		n += 1; var base: float = 0.0 if way>0.0 else PI; var off: float = wrapf(float(t.heading_error)-base,-PI,PI); var side: float = -1.25
		var steer: float = clampf((side-float(t.lateral_m)*way)*0.5-off*3.0,-1.0,1.0)
		var bend: float = 0.0
		for look: float in [4.0,9.0]: bend += float(main._road().pose(clampf(float(t.distance_m)+look*way,0.0,main._road().total_length)).curvature)*way*0.5
		t.step(DT,1.0 if t.speed_mps<top else 0.0,0.6 if t.speed_mps>top+1.0 else 0.0,clampf(steer+bend*9.0,-1.0,1.0),false); rim = maxf(rim,t.rim)
	return {"fell":not t.fall.is_empty(),"hits":int(t.hits)-hits,"rim":rim,"seconds":n*DT,"at":t.distance_m}

func _go() -> void:
	main = Main.instantiate(); root.add_child(main); await process_frame
	load("res://scripts/weather_manager.gd").always = 0; main._return_to_menu()
	for i in 3: main.journeys.delete_slot(i)
	main._start_quick({"region":0}); main.set_physics_process(false); var t = main.truck; var all: Array = Cliffs.LIST[0]; var world = main.world
	# The land.
	var metres: float = 0.0; var shallow: Array = []; var low_wall: Array = []; var bare: Array = []; var bad: Array = []
	for c: Array in all:
		metres += float(c[2])-float(c[1]); var road = world.road(int(c[0])); var side: float = float(c[3]); var mid: float = float(c[1]+c[2])*0.5; var y: float = road._point(mid,0.0).y
		var down: Vector3 = road._point(mid,side*60.0); var up: Vector3 = road._point(mid,-side*36.0)
		if y-world.land.height(down.x,down.z)<28.0: shallow.append([c,roundi(y-world.land.height(down.x,down.z))])
		if world.land.height(up.x,up.z)-y<9.0: low_wall.append([c,roundi(world.land.height(up.x,up.z)-y)])
		var open: int = 0; var rails: int = 0; var solid: int = 0; var bites: int = 0
		for i in range(int(c[1])/5+9,int(c[2])/5-9):
			if road.roadside.is_drop(i,side): open += 1
			else: rails += 1
			if road.roadside.solids(i).lines.any(func(l: Array) -> bool: return str(l[2])=="rock"): solid += 1
			if road.roadside.bite(i,side)>0.9: bites += 1
		if rails<3 or rails>8 or open<rails*3 or solid<open+rails-1 or bites<1: bare.append([c,open,rails,solid,bites])
		if absf(float(road.pose(mid).width)-Cliffs.NARROW)>0.3: bad.append(c)
		for m: Dictionary in road.mouths: if float(m.s)>float(c[1])-60.0 and float(m.s)<float(c[2])+60.0: bad.append(c)
		for p: Dictionary in world.map.place_on(int(c[0])): if float(p.s)>float(c[1])-45.0 and float(p.s)<float(c[2])+45.0: bad.append(c)
	check(all.size()>=20 and metres>6000.0 and metres<10000.0,"%d dangerous parts, %.1f km"%[all.size(),metres/1000.0])
	check(shallow.is_empty(),"the drop is deep at every one: %s"%str(shallow)); check(low_wall.is_empty(),"the wall is high at every one: %s"%str(low_wall))
	check(bare.is_empty(),"open edge, a few pieces of barrier, rock that is solid, a broken edge: %s"%str(bare)); check(bad.is_empty(),"narrow, and no junction or stop in one: %s"%str(bad))
	# All roads lie on their own land still.
	var hung: int = 0
	for r in world.map.roads.size():
		var road = world.road(r)
		for i in range(4,road._positions.size()-4,6):
			if road.near_cliff(i*5.0) or road._is_bridge(i*5.0) or road._is_tunnel(i*5.0) or road.drawn_length()<i*5.0 or road.near_cliff(i*5.0-60.0) or road.near_cliff(i*5.0+60.0): continue
			var at: Vector3 = road._positions[i]; if absf(world.land.height(at.x,at.z)-at.y)>9.0 and road._branch_at(i*5.0).is_empty(): hung += 1
	check(hung<6,"the other roads keep their ground: %d places off"%hung)
	# Driving them in lane, both ways.
	var fell: Array = []; var knocked: Array = []; var times: float = 0.0
	for c: Array in all:
		for way: float in [1.0,-1.0]:
			var got: Dictionary = drive(c,way,8.5); times += float(got.seconds)
			if bool(got.fell) or float(got.seconds)>195.0: fell.append([c,way,got])
			if int(got.hits)>0: knocked.append([c,way,got.hits])
	check(fell.is_empty(),"a careful driver passes all of them both ways: %s"%str(fell)); check(knocked.size()<=3,"and hardly touches anything: %s"%str(knocked))
	# The widest trucks, one of them with its trailer.
	var tight: Array = []
	for id: int in [4,8,9]:
		t.setup(world,id,{},500.0)
		for c: Array in [all[0],all[6],all[17],all[20]]:
			var got: Dictionary = drive(c,1.0,7.0)
			if bool(got.fell) or float(got.seconds)>195.0 or int(got.hits)>1: tight.append([id,c,got])
	print("INFO widths ",[4,8,9].map(func(id: int) -> float: t.setup(world,id,{},500.0); return t.get_vehicle_width()))
	check(tight.is_empty(),"the heavy trucks pass too: %s"%str(tight)); t.setup(world,0,{},0.0)
	# Over the edge, into the barrier, along the wall.
	var c0: Array = all[0]; var road0 = world.road(0); var side0: float = float(c0[3]); var free_s: float = 0.0; var rail_s: float = 0.0
	for i in range(int(c0[1])/5+12,int(c0[2])/5-14):
		if free_s==0.0 and range(i,i+5).all(func(k: int) -> bool: return road0.roadside.is_drop(k,side0) and road0.roadside.bite(k,side0)==0.0): free_s = i*5.0
		if road0.roadside._rail.has(i) and road0.roadside._rail.has(i+1): rail_s = i*5.0
	put(0,free_s,1.0,side0*1.2); t.heading_error = side0*0.3; t.speed_mps = 10.0; var n: int = 0; var warned: bool = false
	while n<200 and t.fall.is_empty(): n += 1; t.step(DT,0.0,0.0,0.0,false); warned = warned or t.rim>0.1
	check(not t.fall.is_empty() and warned,"who steers over the open edge hangs, then falls"); var top: float = t.global_position.y; n = 0
	while n<200 and not bool(t.fall.done): n += 1; t.step(DT,0.0,0.0,0.0,false)
	check(top-t.global_position.y>20.0 and int(t.fall.get("hits",0))>=1,"it goes down %d m and knocks against the rock %d times"%[roundi(top-t.global_position.y),int(t.fall.get("hits",0))])
	put(0,free_s,1.0,side0*(road0.roadside.firm(free_s,side0)-float(t.get_track_width())*0.5+0.35)); t.speed_mps = 4.0; var hung_on: bool = false
	for i in 20: t.step(DT,0.0,0.0,-side0*1.0,false); hung_on = hung_on or t.rim>0.1
	for i in 60: t.step(DT,0.3,0.0,-side0*0.6,false)
	check(hung_on and t.fall.is_empty() and t.rim<0.05,"one wheel over the rim can still be saved")
	put(0,rail_s+4.0,1.0,side0*1.2); t.heading_error = side0*0.3; t.speed_mps = 7.0
	for i in 25: t.step(DT,0.0,0.3,0.0,false)
	check(t.fall.is_empty() and int(t.hits)>0,"a barrier holds the truck")
	put(0,free_s,1.0,-side0*1.2); t.heading_error = -side0*0.35; t.speed_mps = 9.0; var was: int = t.hits
	for i in 60: t.step(DT,0.0,0.0,0.0,false)
	check(t.fall.is_empty() and t.hits>was and absf(t.lateral_m)<3.6,"the rock wall is solid")
	# The ice.
	var ice: float = 0.0
	for i in range(int(c0[1]),int(c0[2])): if road0.ice_at(float(i))>=1.0: ice = float(i); break
	check(ice>0.0 and str(road0.pose(ice).surface)=="ice" and float(road0.pose(ice).friction)<0.6 and str(world.road(8).pose(367.0).surface)=="ice","ice lies in the shade of the wall")
	# What a fall costs.
	main._return_to_menu()
	for k in 3: main.journeys.delete_slot(k)
	var job: Dictionary = {}; var rng := RandomNumberGenerator.new(); rng.seed = 4
	while job.is_empty(): job = load("res://scripts/missions.gd").make(0,{"level":3,"trucks":main.economy.garage(),"recent":[]},rng,false,true)
	main._start_contract({"job":job}); main.set_physics_process(false); main.delivery_phase = "drive"; main.cargo_manifest.setup("Food supplies",400.0); t = main.truck; main.economy.coins = 1000
	put(0,free_s,1.0,side0*2.4); t.heading_error = side0*0.3; t.speed_mps = 9.0; n = 0; var goods: int = main.cargo_manifest.remaining(); var hurt: float = t.damage
	var over: bool = false
	while n<400 and not (over and t.fall.is_empty()): n += 1; over = over or not t.fall.is_empty(); t.step(DT,0.0,0.0,0.0,false); main._step_cliff(DT); main._update_camera(DT,false)
	check(t.fall.is_empty() and absf(t.lateral_m)<2.5 and absf(float(t.distance_m)-free_s)<45.0 and t.lift>-0.3,"the truck is back on the road after %.1f s"%(n*DT))
	check(main.economy.coins==1000-main.FALL_PRICE and main.cargo_manifest.remaining()<goods and main.cargo_manifest.remaining()>0 and t.damage>=hurt+20.0 and t.damage<100.0,"it costs %d coins, %d of %d goods and %d %% damage"%[1000-main.economy.coins,goods-main.cargo_manifest.remaining(),goods,roundi(t.damage-hurt)])
	# Stones come down the wall and leave a way.
	TripDrama.enabled = true; var dr: TripDrama = main.drama; var fell_stones: int = 0; var ways: int = 0
	for k in 12:
		dr.setup(world,job,"stones%d"%k); dr.plan.clear(); dr._pause = 0.0; var c: Array = all[k%4+(3 if k%2==0 else 0)]; put(int(c[0]),float(c[1])+60.0); t.speed_mps = 9.0
		for i in 60: dr.step(DT,t,null,{"calm":true,"left":9000.0,"goods":5,"brake":0.0,"event":-1.0e9,"mission":true,"race":false})
		if dr.kind=="rocks" and not dr._rocks.is_empty():
			fell_stones += 1; var drop: float = float(c[3]); var near: float = 9.0
			for r: Dictionary in dr._rocks: near = minf(near,-float(r.lat)*drop+float(world.road(int(c[0])).pose(float(r.s)).width)*0.0-float(r.big)*0.42)
			if near+2.95>3.0: ways += 1
			else: print("INFO way ",near+2.95)
	TripDrama.enabled = false; dr.clear()
	check(fell_stones>=4 and fell_stones<=11,"stones fall on %d of 12 trips"%fell_stones); check(ways==fell_stones,"there is always 3 m left to pass, along the drop")
	check(Cliffs.at(3,1,400.0).is_empty() and world.road(0).roadside.drop_side(40)==0.0,"other regions and the rest of the road are as before")
	print("RESULT %d pass, %d fail"%[passed,failed]); quit(1 if failed else 0)
