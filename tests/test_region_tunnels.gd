extends SceneTree
## Tunnels between regions: the way through, the change of region inside, turning round, saves,
## a very slow phone, and jobs that lead through one or more tunnels.
const Tunnel = preload("res://scripts/tunnel_shape.gd")
const M = preload("res://scripts/missions.gd")
const DT: float = 1.0/30.0
var fails: int = 0
var main: Node
var slowest: float = 0.0
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()

func _run() -> void:
	_shape(); _land(); _jobs()
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	await _ring(); await _turn(); await _saves(); await _slow()
	print("INFO slowest step with a change of region %.1f ms"%slowest)
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	print("%d failed"%fails); quit(1 if fails>0 else 0)

# ---------------------------------------------------------------- numbers

func _shape() -> void:
	var p: PackedVector3Array = Tunnel.points(); var n: int = p.size()-1; var off: float = 0.0
	for i in n+1: off = maxf(off,(Tunnel.turned()*p[i]).distance_to(p[n-i]))
	check(p.size()==181 and off<0.01,"the tunnel is the same from both ends (%.4f m)"%off)
	# Straight lines from anywhere across the road at HIDDEN - 24 (a far camera) to the mouth hit a wall.
	var seen: bool = false; var u: float = Tunnel.HIDDEN-24.0
	for a in range(-5,6):
		for b in range(-5,6):
			var from: Vector3 = _across(u,float(a)); var to: Vector3 = _across(0.0,float(b)); var blocked: bool = false; var k: int = int(u/5.0)
			for t in range(1,200):
				var q: Vector3 = from.lerp(to,float(t)/200.0)
				while k>0 and p[k-1].distance_squared_to(q)<p[k].distance_squared_to(q): k -= 1
				if p[k].distance_to(q)>Tunnel.half_width(k*5.0)+Tunnel.WALL+0.25: blocked = true; break
			seen = seen or not blocked
	check(not seen,"nobody deeper than %d m sees the mouth"%int(Tunnel.HIDDEN))

func _across(u: float, x: float) -> Vector3:
	var p: PackedVector3Array = Tunnel.points(); var k: int = int(u/5.0)
	return Tunnel.at(p[k],p[k+1]-p[k])*Vector3(x,0.0,0.0)

func _land() -> void:
	var bad: Array = []; var count: int = 0
	for r in 10:
		var map: RoadMap = RoadMap.of(r); var land: RegionLand = RegionLand.of(r)
		for road: Dictionary in map.roads:
			if float(road.portal)<0.0: continue
			count += 1; var line: PackedVector3Array = map.line(int(road.id)); var first: int = int(float(road.portal)/5.0)
			if absf(float(line.size()-1)*5.0-map.length(int(road.id)))>0.1: bad.append("length %d %d"%[r,road.id])
			for i in range(first+1,first+56):
				var side: Vector3 = (line[i+1]-line[i]).cross(Vector3.UP).normalized()
				for x: float in [-5.0,0.0,5.0]:
					var at: Vector3 = line[i]+side*x
					if land.height(at.x,at.z)>at.y-0.4: bad.append("%d %d %d"%[r,road.id,i-first])
	check(count==20 and bad.is_empty(),"20 mouths, no land inside a tunnel %s"%str(bad.slice(0,6)))

func _jobs() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var garage: Array = [{"truck":0,"levels":{},"body":"open","room":1.0,"capacity":float(M.Trucks.TRUCKS[0].capacity_kg)}]
	var over: int = 0; var wood: int = 0; var far: Array = []
	for n in 40:
		var set_of: Array[Dictionary] = M.offers({"level":1,"trucks":garage,"recent":[],"liked":[]},rng)
		for job: Dictionary in set_of:
			if int(job.stops[-1].region)!=int(job.region): over += 1; far.append(job)
	check(over>=36 and over<=80,"about one offer of three leads through a tunnel (%d in 40 sets)"%over)
	var fair: bool = true
	for job: Dictionary in far:
		var per_km: float = float(job.reward)/float(job.distance_km); fair = fair and per_km>90.0 and per_km<400.0 and not M.validate(job).is_empty()
	check(fair,"their pay follows weight and distance like any other job")
	for t in 6000:
		var job: Dictionary = M.make(3,{"level":3,"trucks":garage,"recent":[]},rng,false,true,[],[],true)
		if not job.is_empty() and job.cargo=="Wood" and int(job.stops[-1].region)==2: wood += 1; break
	check(wood>0,"wood goes from the jungle to the city")
	# Three regions on: the guide counts every tunnel.
	var g := TripGuide.new(); var target: Dictionary = {"region":3,"road":1,"s":500.0}
	g.update(0,0,1000.0,target)
	var whole: float = M.metres(M.route({"region":0,"road":0,"s":1000.0},target))
	check(g.gate==1 and absf(g.left()-whole)<5.0 and M.route({"region":0,"road":0,"s":1000.0},target).size()==4,"a way through three tunnels is %.1f km, the same for guide and pay"%(whole/1000.0))

# ---------------------------------------------------------------- driving

func start(region: int, to: int, before: float) -> void:
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	main._start_quick({"region":region,"truck":0,"traffic":2})
	var road: int = int(main.world.map.gate_to(to).road); var t: Node = main.truck
	t.set_road(road); t.reset_at(main.world.map.portal(road)-before); t.lateral_m = -2.0; t.settle(t.road_world().pose(t.distance_m)); t.speed_mps = 14.0
	Engine.max_fps = 0; main.world.follow(road,t.distance_m,true); main.tunnels.reset(); main.traffic.reset(t.distance_m,road)

## Drives on until done says so. Watches that nothing jumps, seen from the truck.
var worst: Dictionary = {}
func drive(done: Callable, top: float = 17.0, most: int = 4000) -> bool:
	var t: Node = main.truck; worst = {"behind":-1000,"now":0,"jump":0.0,"turn":0.0,"speed":0.0,"car":0.0,"chunks":0}
	for n in most:
		worst.now = n
		if done.call(): return true
		var dir: float = 1.0 if cos(t.heading_error)>0.0 else -1.0; var bend: float = wrapf(t.heading_error-(0.0 if dir>0.0 else PI),-PI,PI)
		var way: Vector3 = t.road_world().pose(t.distance_m).forward; var on: Vector3 = t.road_world().pose(t.distance_m+dir*12.0).forward
		bend -= Vector2(way.x,way.z).angle_to(Vector2(on.x,on.z)) # looks 12 m ahead, like any driver
		main.ui.steering = clampf((-dir*2.0-t.lateral_m)*dir*0.12-bend*2.2,-1.0,1.0); main.ui.throttle = 0.9 if t.speed_mps<top else 0.0; main.ui.brake = 0.0
		for i in main.traffic.active_count: # keeps its distance
			var gap: float = (main.traffic.positions[i]-t.distance_m)*dir
			if main.traffic.waiting[i]<=0.0 and main.traffic.roads[i]==t.road_id and gap>0.0 and gap<14.0+t.speed_mps*1.2 and absf(main.traffic.lanes[i]-t.lateral_m)<2.4: worst.behind = n; main.ui.throttle = 0.0; main.ui.brake = 0.7 if t.speed_mps>main.traffic.speeds[i] else 0.0
		main._update_camera(DT,true)
		var from: Transform3D = t.global_transform; var cam: Vector3 = from.affine_inverse()*main.camera.global_position; var v: float = t.speed_mps; var region: int = main.world.region_id
		var old_world: Node = main.world; var tube_was: Vector3 = Vector3.ZERO if main.tunnels.tube==null else from.affine_inverse()*main.tunnels.tube.global_position
		var car: int = -1
		for i in main.traffic.active_count: if main.traffic.waiting[i]<=0.0 and main.traffic.actors[i].visible: car = i
		var car_was: Vector3 = from.affine_inverse()*main.traffic.actors[car].global_position if car>=0 else Vector3.ZERO
		var began: int = Time.get_ticks_usec()
		var knocks: int = t.hits; main._physics_process(DT)
		if t.hits>knocks: print("INFO touched the ",t.last_hit.kind," in region ",main.world.region_id,", ",int(main.tunnels.depth())," m in, at ",int(v*3.6)," km/h, lateral ",snappedf(t.lateral_m,0.1))
		if main.world!=old_world:
			# The step moved the truck by a stride; everything else keeps its place round it.
			slowest = maxf(slowest,float(Time.get_ticks_usec()-began)/1000.0)
			var now: Transform3D = t.global_transform.affine_inverse(); var stride: float = maxf(v,1.0)*DT*1.5+0.05
			worst.jump = maxf(worst.jump,maxf((now*main.camera.global_position).distance_to(cam)-stride,(now*main.tunnels.tube.global_position).distance_to(tube_was)-stride-6.0))
			worst.speed = maxf(worst.speed,absf(t.speed_mps-v))
			if car>=0 and main.traffic.waiting[car]<=0.0: worst.car = maxf(worst.car,(now*main.traffic.actors[car].global_position).distance_to(car_was)-stride-25.0*DT)
			var line: PackedVector3Array = main.world.map.line(int(t.road_id)); worst["off"] = absf(t.global_position.y-line[int(t.distance_m/5.0)].y)
		if main.world.region_id!=region: worst["region"] = main.world.region_id
		if main.tunnels._task>=0: OS.delay_msec(25) # the other core works in real time
		if n%40==39: await process_frame
	return false

func _ring() -> void:
	for r in 10:
		var to: int = (r+1)%10
		start(r,to,60.0); var t: Node = main.truck; var fuel: float = t.fuel
		var before: Array = [t.damage,main.world.region_id]
		var inside: bool = await drive(func() -> bool: return main.world.region_id==to)
		var u: float = main.tunnels.depth()
		check(inside and u>Tunnel.HIDDEN and Tunnel.LENGTH-u>Tunnel.HIDDEN-1.0 and worst.jump<0.1 and worst.car<0.1 and worst.speed<0.3 and float(worst.off)<0.3,"region %d changes into %d out of sight, %d m in, and nothing jumps %s"%[r,to,int(Tunnel.LENGTH-u),str(worst)])
		var one: bool = (not RoadMap._made.has(r) or RoadMap._made[r]._lines.is_empty()) and not RegionLand._made.has(r) and main.get_children().filter(func(c: Node) -> bool: return c is MountainWorld and not c.is_queued_for_deletion()).size()==1
		var out: bool = await drive(func() -> bool: return main.tunnels.depth()<-30.0)
		# Slower than 5 m/s only behind a slow vehicle, never because something shut it in.
		var flows: bool = t.speed_mps>5.0 or int(worst.now)-int(worst.behind)<60
		check(one and out and flows and t.damage<=float(before[0])+0.5 and t.fuel<=fuel and not main.world._others[int(t.road_id)]._active_chunks.is_empty() and main.tunnels.outside,"it drives out into region %d at %.0f km/h, and region %d is gone from memory %s"%[to,t.speed_mps*3.6,r,"" if one and t.speed_mps>8.0 and t.damage<0.6 else str([one,flows,worst.now-worst.behind,t.damage,t.last_hit,t.hits,RoadMap._made.keys(),RegionLand._made.keys()])])
		if not main.journeys.validate_snapshot(main._snapshot()).size()>0: check(false,"a trip in region %d can be saved"%to)

func about_turn() -> void:
	var t: Node = main.truck; t.heading_error = wrapf(t.heading_error+PI,-PI,PI); t.lateral_m = -t.lateral_m; t.speed_mps = 3.0; t.settle(t.road_world().pose(t.distance_m))

func _turn() -> void:
	start(3,2,60.0)
	await drive(func() -> bool: return main.world.region_id==2)
	await drive(func() -> bool: return main.tunnels.depth()<430.0)
	about_turn(); var there: bool = await drive(func() -> bool: return main.world.region_id==3)
	check(there and worst.jump<0.1,"turned round in the middle, the first region comes back %s"%str(worst))
	about_turn(); there = await drive(func() -> bool: return main.world.region_id==2)
	check(there and worst.jump<0.1,"turned round once more, the second one is loaded again")
	about_turn(); await drive(func() -> bool: return main.world.region_id==3)
	var home: bool = await drive(func() -> bool: return main.tunnels.depth()<-30.0)
	check(home and main.truck.speed_mps>8.0 and main.world.region_id==3,"and the truck drives out where it came in")
	# Turned round just after the land behind was taken away: the same region is made again.
	start(3,2,60.0); RegionSwap.slow_ms = 700
	await drive(func() -> bool: return not main.tunnels.outside)
	about_turn(); home = await drive(func() -> bool: return main.tunnels.depth()<-30.0)
	RegionSwap.slow_ms = 0
	check(home and main.world.region_id==3 and main.tunnels.outside and not main.world._others[int(main.truck.road_id)]._active_chunks.is_empty(),"turned round while loading, nothing is missing outside")

func _saves() -> void:
	start(3,2,60.0)
	await drive(func() -> bool: return main.world.region_id==2)
	var u: float = main.tunnels.depth(); check(main._save_journey(0,false,true),"a trip can be saved inside a tunnel")
	main._return_to_menu(); main._load_journey(0)
	check(main.world.region_id==2 and absf(main.tunnels.depth()-u)<1.0 and is_instance_valid(main.tunnels.tube) and main.tunnels.tube.complete(),"and goes on there, %d m from the mouth"%int(u))
	var out: bool = await drive(func() -> bool: return main.tunnels.depth()<-30.0)
	check(out and main.world.region_id==2,"and drives out")
	# A trip of v0.7 that stood at the old end of the road, over at its edge.
	start(5,6,50.0); var snap: Dictionary = main._snapshot(); snap.lateral_m = 10.0; snap.speed_mps = 0.0
	snap.distance_m = main.world.map.portal(int(main.truck.road_id))-20.0
	check(main.journeys.save_snapshot(snap,1)==OK,"a save from the old end of the road is valid")
	main._return_to_menu(); main._load_journey(1); var t: Node = main.truck
	var free: Vector2 = main._road().edge_limits(t.distance_m)
	check(main.delivery_phase=="quick" and t.lateral_m+t.get_vehicle_width()*0.5<=free.y+0.01,"and the truck stands on the road in front of the tunnel")

func _slow() -> void:
	RegionSwap.slow_ms = 2600; start(8,9,20.0); var t: Node = main.truck; t.speed_mps = 25.0
	# Three seconds of loading while the steps run about as fast as real time.
	var least: float = 1.0e9; var passed: bool = true; var shut: bool = false
	for n in 7000:
		main.truck.speed_mps = maxf(main.truck.speed_mps,0.0)
		await drive(func() -> bool: return false,25.0,1)
		least = minf(least,t.speed_mps) if main.tunnels.depth()>400.0 else least
		var d: float = main.tunnels.depth()
		if main.world.region_id==8 and d>Tunnel.LENGTH-12.0: passed = false
		if main.world.region_id==9 and d<8.0 and main.tunnels.tube!=null and main.tunnels.tube.open[main.tunnels._end]<0.95 and d>0.0: passed = false
		shut = shut or main.tunnels.tube!=null and main.world.region_id==9 and d<Tunnel.HIDDEN and main.tunnels.tube.open[main.tunnels._end]<0.95
		if n%40==0: await process_frame
		if d<-20.0 and main.world.region_id==9: break
	RegionSwap.slow_ms = 0
	check(passed and main.world.region_id==9 and main.tunnels.depth()<-10.0,"a very slow phone never lets the truck out into nothing (slowest %.1f m/s, gate seen %s)"%[least,shut])
