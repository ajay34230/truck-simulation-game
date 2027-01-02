extends SceneTree
## People stand, walk and cross near the places of the map and nobody is run over; animals graze and cross, get away, and a
## careless driver pays a small fine.
const DT: float = 1.0/30.0
var fails: int = 0
var main
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func start(region: int, road: int) -> void:
	main._return_to_menu()
	for i in 3: main.journeys.delete_slot(i)
	main._start_quick({"region":region,"truck":0,"traffic":0}); main.traffic.density = 0; main.set_physics_process(false); main.truck.set_road(road)
func cross(speed: float, brake: bool, horn: bool) -> Dictionary:
	var life: RoadLife = main.life; life.clear(); life._road = int(main.truck.road_id)
	var out: Dictionary = {"met":false,"fine":0,"slow":99.0,"left":0}
	for tries in 40:
		main.truck.reset_at(200.0+float(tries)*130.0); main.truck.speed_mps = speed; life._start_crossing(main.truck)
		if not life._herd.is_empty(): break
	if life._herd.is_empty(): return out
	out.met = true; var v: float = speed
	for i in 1500:
		var near: float = 1.0e9; var on: bool = false
		for a: Dictionary in life._herd:
			var g: float = float(a.s)-main.truck.distance_m
			if g>-3.0: near = minf(near,g)
			if a.mood in ["walk","run"] and g>0.0: on = true
		if brake: v = move_toward(v,0.0 if on and near<v*v/6.0+14.0 else speed,(4.0 if on else 2.0)*DT)
		if horn and i%60==0: life.horn(main.truck)
		main.truck.speed_mps = v; main.truck.distance_m += v*DT; main.truck._place(main.truck._pose(main.truck.distance_m))
		life.step(DT,main.truck,null)
		for e: Dictionary in life.events: out.fine += int(e.get("fine",0))
		life.events.clear(); out.slow = minf(out.slow,v); out.left = i
		if life._herd.is_empty(): break
	return out
func all_people() -> Array:
	var out: Array = []
	for list: Array in main.life._people.values(): out.append_array(list)
	return out
func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	var life: RoadLife = main.life; var t
	# The figures.
	var gone: Array = []; var big: Array = []
	for region in 10: for file: String in RoadLife.FOLK[region]+RoadLife.CROSS[region]+RoadLife.GRAZE[region]+RoadLife.SMALL[region]: if Figures.look(file).is_empty() and not gone.has(file): gone.append(file)
	for file: String in Figures.PEOPLE.keys()+Figures.ANIMALS.keys():
		var mesh: Mesh = Figures.look(file)[0]; var tall: float = float((Figures.PEOPLE if Figures.PEOPLE.has(file) else Figures.ANIMALS)[file][0])
		if absf(mesh.get_aabb().size.y-tall)>0.03 or mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV2==0: big.append(file)
	check(gone.is_empty(),"every region has its people and animals: %s missing"%str(gone)); check(big.is_empty(),"real sizes, and every figure can move: %s"%str(big))
	start(5,0); t = main.truck
	var place: Dictionary = main.world.map.places_of("house")[0]
	t.set_road(int(place.road)); t.reset_at(float(place.s)-40.0); t.speed_mps = 0.0
	for i in 120: life.step(0.1,t,null)
	var folk: Array = life._people.get(int(place.id),[]); check(folk.size()==3,"three people stand at a village house")
	var road: Node = main.world.road(int(place.road)); var pose: Dictionary = road.pose(float(place.s)); var clear: bool = true
	for one: Array in folk: if absf((one[0].position-pose.position).dot(pose.right))<float(pose.width)*0.5+3.0: clear = false
	check(clear,"beside the paving, not on it")
	for i in 20: life.step(0.1,t,null,{"road":place.road,"s":place.s})
	check(not life._people.has(int(place.id)),"where the truck loads, only the workers are there")
	t.reset_at(float(place.s)-400.0); for i in 10: life.step(0.1,t,null)
	check(not life._people.has(int(place.id)),"nobody is kept far away")
	# A settlement: talking, walking, crossing.
	t.set_road(0); road = main.world.road(0); var h: Dictionary = road.hamlets()[0]; t.reset_at(float(h.s)-45.0); t.speed_mps = 0.0; var moods: Dictionary = {}; var low: float = 9.0; var over: int = 0; var jump: float = 0.0; var was: Dictionary = {}
	for i in 1800:
		life.step(DT,t,null)
		for one: Array in all_people():
			moods[one[3].mood] = int(moods.get(one[3].mood,0))+1; var n: Node3D = one[0]
			if was.has(n): jump = maxf(jump,(was[n] as Vector3).distance_to(n.position))
			was[n] = n.position
			if one[3].mood in ["along","wait","go"]: var q: Vector3 = road._point(float(one[3].s),(n.position-Vector3(road.pose(float(one[3].s)).position)).dot(road.pose(float(one[3].s)).right)); low = minf(low,n.position.y-q.y+0.5)
		over += life.on_road.size()
	check(moods.has("stand") and moods.has("along") and moods.has("wait") and moods.has("go"),"people stand, walk along and cross: %s"%str(moods.keys())); check(over>0,"the traffic sees who is on the road"); check(jump<0.3,"nobody jumps (%.2f m in a step at most)"%jump); check(low>0.0,"and nobody sinks into the ground")
	# Nobody is run over, whatever the driver does.
	var touched: int = 0; var met: int = 0; var ran: int = 0
	for region: int in [5,2,9,6]:
		start(region,0); road = main.world.road(0)
		for speed: float in [6.0,13.0,22.0]:
			for lane: float in [-1.6,0.0,1.6]:
				life.clear(); t.reset_at(60.0); t.lateral_m = lane
				while t.distance_m<1500.0:
					t.speed_mps = speed; t.distance_m += speed*DT; t._place(t._pose(t.distance_m)); life.step(DT,t,null)
					for one: Array in all_people():
						if one[0].position.distance_squared_to(t.position)<400.0:
							met += 1; ran += 1 if one[3].mood=="run" else 0
							if one[3].mood in ["go","run","wait","along"] and life._touches(t,one[0].position,-0.05): touched += 1
	check(met>500 and touched==0,"36 drives through four regions at 22 to 79 km/h: %d meetings, %d touched, %d ran"%[met,touched,ran])
	# Stopping for them is thanked.
	start(5,0); road = main.world.road(0); h = road.hamlets()[0]; t.reset_at(float(h.s)-10.0); t.speed_mps = 0.0; var thanks: int = 0
	for i in 1500:
		life.step(DT,t,null)
		for e: Dictionary in life.events: thanks += 1 if e.kind=="thanks" else 0
		life.events.clear()
	check(thanks>=1,"who stops is thanked (%d times in 50 s)"%thanks)
	# Herds beside the road, never on it.
	var grazing: int = 0; var wrong: int = 0
	for region: int in [5,0,1,4]:
		start(region,0); road = main.world.road(0); life.clear(); t.speed_mps = 0.0
		for s in range(100,3100,100):
			t.reset_at(float(s)); for i in 12: life.step(0.5,t,null)
			for one: Array in all_people():
				if one[3].mood!="graze": continue
				grazing += 1; var near: float = 1.0e9
				for p: Vector3 in road._positions: near = minf(near,Vector2(p.x-one[0].position.x,p.z-one[0].position.z).length())
				if near<9.0: wrong += 1
	check(grazing>30 and wrong==0,"animals graze beside the road (%d seen), none of them on it (%d)"%[grazing,wrong])
	# Crossings of animals.
	start(5,0)
	var careful: Dictionary = cross(12.0,true,false); check(careful.met and careful.fine==0,"animals cross, a driver who brakes has no trouble (down to %.1f m/s)"%careful.slow)
	var horn: Dictionary = cross(8.0,true,true); check(horn.met and horn.fine==0,"with the horn they hurry")
	var fines: int = 0; met = 0
	for i in 8:
		var rash: Dictionary = cross(17.0,false,false); met += 1 if rash.met else 0; fines += rash.fine
	check(met==8 and fines<=60*8*3,"eight rash passes: %d coins of fines, truck damage %.0f"%[fines,main.truck.damage])
	# What it costs.
	start(2,0); t.reset_at(760.0); for i in 30: life.step(0.5,t,null)
	var began: int = Time.get_ticks_usec(); for i in 300: life.step(DT,t,main.traffic)
	var each: float = float(Time.get_ticks_usec()-began)/300.0; check(all_people().size()>=8 and each<2500.0,"%d figures take %d microseconds a step on this computer"%[all_people().size(),roundi(each)])
	main._return_to_menu(); check(life._people.is_empty() and life._herd.is_empty(),"nobody is left in the menu")
	print("%d failed"%fails); quit(1 if fails>0 else 0)
