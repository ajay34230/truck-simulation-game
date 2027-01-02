extends SceneTree
## Tense moments of a trip, the streak and the story: scripts/trip_drama.gd, drama_card.gd, story.gd.
const Main = preload("res://scenes/main.tscn")
const DT: float = 1.0/30.0
var main; var passed: int = 0; var failed: int = 0; var heard: Array = []
func check(ok: bool, what: String) -> void:
	if ok: passed += 1; print("PASS ",what)
	else: failed += 1; print("FAIL ",what)
func _init() -> void: _go.call_deferred()

## Starts free driving with one moment close ahead and plays it. driver(truck, drama) -> [side to hold in metres, gas, brake]
func play(kind: String, region: int, driver: Callable, seconds: float = 90.0, start: float = 700.0) -> Dictionary:
	main._return_to_menu()
	for k in 3: main.journeys.delete_slot(k)
	main.economy.truck_damage.fill(0.0); main._start_quick({"region":region,"truck":1,"traffic":0,"start":start,"cargo_kg":1500.0}); main.traffic.reset(-5000.0,0)
	var d: TripDrama = main.drama; d.plan = [[40.0,kind]]; d.at = 0; d.driven = 0.0; d._pause = 0.0
	var t = main.truck; var coins: int = main.economy.coins; var goods: int = main.cargo_manifest.remaining(); var hits: int = t.hits; var seen: bool = false; var closest: float = 99.0; var asked: bool = false; var n: int = 0
	t.speed_mps = 13.0
	while n<int(seconds/DT):
		n += 1; var want: Array = driver.call(t,d); var aim: float = clampf((float(want[0])-float(t.lateral_m))*0.10,-0.20,0.20)
		t.heading_error = move_toward(float(t.heading_error),aim,0.5*DT); main.ui.throttle = float(want[1]) if float(t.speed_mps)<float(want[3] if want.size()>3 else 13.5) else 0.0; main.ui.brake = float(want[2]); t.fuel = 90.0
		main._physics_process(DT)
		if d.kind==kind: seen = true; if d._asking and not asked: asked = true; d.answer(true)
		if is_instance_valid(d._actor): closest = minf(closest,absf(d._gap))
		if seen and d.kind.is_empty(): break
	main.ui.throttle = 0.0; main.ui.brake = 0.0
	return {"seen":seen,"over":d.kind.is_empty(),"coins":main.economy.coins-coins,"goods":goods-main.cargo_manifest.remaining(),"hits":int(t.hits)-hits,"seconds":float(n)*DT,"closest":closest,"points":d.points,"said":main.message,"fault":float(t.brake_fault),"plan":d.plan.duplicate()}

func _go() -> void:
	main = Main.instantiate(); root.add_child(main); await process_frame
	check(not TripDrama.enabled,"switched off where there is no screen, so other tests drive in peace"); TripDrama.enabled = true
	var e = main.economy; for i in e.owned.size(): e.owned[i] = true
	e.coins = 5000
	# The plan of a trip.
	var kinds: Dictionary = {}; var wrong: int = 0
	for n in 200:
		var region: int = n%10; var plan: Array = TripDrama.make_plan(2600.0+float(n)*60.0,n*77+5,region); var before: float = 0.0
		if plan.size()<2 or plan.size()>4: wrong += 1
		for one: Array in plan: kinds[one[1]] = int(kinds.get(one[1],0))+1; wrong += int(float(one[0])<before or one[1]=="rocks" and not region in TripDrama.HILLS); before = float(one[0])
		if plan!=TripDrama.make_plan(2600.0+float(n)*60.0,n*77+5,region): wrong += 1
	check(wrong==0 and kinds.size()==TripDrama.KINDS.size(),"two to four moments a trip, in order, all kinds come, the same after loading: %s"%str(kinds))
	check(TripDrama.make_plan(9000.0,3,2,"gang").map(func(a: Array) -> String: return a[1]).has("gang"),"a story trip surely has the moment of its chapter")
	# Thieves: in the middle of the road they get nothing, at the edge they do.
	var calm := func(t: Node3D, _d: TripDrama) -> Array: return [-1.7,1.0,0.0]
	var cover := func(_t: Node3D, d: TripDrama) -> Array: return [d._side*1.5 if d.kind=="gang" else -1.7,1.0,0.0]
	var r: Dictionary = play("gang",5,cover); print("   ",r); check(r.seen and r.over and r.coins>=TripDrama.PAY.gang and r.goods==0,"thieves give up when the truck covers the side they come on (%d coins)"%r.coins)
	r = play("gang",2,calm); print("   ",r); check(r.seen and r.over and r.coins==0 and r.goods>0,"who just drives on loses %d items"%r.goods)
	var push := func(t: Node3D, d: TripDrama) -> Array: return [d._lat if d.kind=="gang" and absf(d._gap)<5.0 else -1.7,1.0,0.0]
	r = play("gang",2,push); print("   ",r); check(r.over and r.coins>=TripDrama.PAY.gang_off and r.goods==0,"three pushes throw them off (%d coins)"%r.coins)
	# Brakes.
	var pump := func(t: Node3D, d: TripDrama) -> Array: return [-1.7,0.0 if d.kind=="brakes" else 1.0,1.0 if d.kind=="brakes" and fposmod(d.clock,0.5)<0.25 else 0.0]
	r = play("brakes",2,pump); print("   ",r); check(r.over and r.coins==TripDrama.PAY.brakes and r.seconds<20.0 and r.fault==0.0,"pumping brings the brakes back in %.0f s"%r.seconds)
	var t = main.truck; var way: Array = []
	for fault: float in [0.0,1.0]:
		main._return_to_menu()
		for k in 3: main.journeys.delete_slot(k)
		main._start_quick({"region":2,"truck":1,"traffic":0,"start":700.0}); t = main.truck; t.speed_mps = 14.0; t.brake_fault = fault
		for i in 60: t.step(DT,0.0,1.0,0.0,false)
		way.append(t.speed_mps)
	t.brake_fault = 0.0; check(way[0]<3.0 and way[1]>8.0,"with failing brakes two seconds on the pedal leave %.0f km/h instead of %.0f"%[way[1]*3.6,way[0]*3.6])
	# Rocks.
	var dodge := func(t2: Node3D, d: TripDrama) -> Array:
		if d.kind!="rocks": return [-1.7,1.0,0.0]
		var free: float = 2.3; var lanes: Array = d._rocks.map(func(k: Dictionary) -> float: return k.lat); if lanes.any(func(l: float) -> bool: return l>0.3 and l<3.0): free = -3.0
		return [free,0.6,0.25 if float(t2.speed_mps)>7.0 else 0.0,7.0]
	r = play("rocks",7,dodge); print("   ",r); check(r.seen and r.over and r.hits==0 and r.coins==TripDrama.PAY.rocks,"rocks leave a way round them")
	r = play("rocks",7,calm); print("   ",r); check(r.over and r.hits>0 and r.coins<=0,"who does not look hits them")
	# The race.
	var fast := func(t3: Node3D, d: TripDrama) -> Array: return [1.9 if d.kind=="rival" and d._gap>0.0 else -1.7,1.0,0.0,40.0]
	r = play("rival",5,fast,160.0); print("   ",r); check(r.over and r.coins!=0 and r.seconds>50.0,"the race has an end, and it pays or costs (%d)"%r.coins)
	var slow := func(_t: Node3D, _d: TripDrama) -> Array: return [-1.7,1.0,0.0,9.0]
	r = play("rival",5,slow,200.0); check(r.over and r.coins==-TripDrama.STAKE,"a slow driver loses it")
	# The ambulance.
	r = play("ambulance",2,func(_t: Node3D, _d: TripDrama) -> Array: return [-2.2,0.7,0.0,10.0]); print("   ",r); check(r.over and r.coins==TripDrama.PAY.ambulance,"the ambulance passes a truck that keeps left, in %.0f s"%r.seconds)
	r = play("ambulance",5,func(_t: Node3D, _d: TripDrama) -> Array: return [_d._half(_t)-2.4 if _d.kind=="ambulance" else 0.0,0.7,0.0,10.0],60.0,1900.0); check(r.over and r.coins==0,"and loses time behind one that does not")
	# Words: the customer in a hurry and the parcel.
	var d2: TripDrama = main.drama
	r = play("call",2,calm,30.0); check(d2.hurry>30.0,"a yes to the customer starts the clock (%.0f s)"%d2.hurry)
	var done: Dictionary = d2.settle(1000); check(done.hurry==400 and d2.hurry<0.0,"in time pays 40 % more"); d2.hurry = 0.0; check(d2.settle(1000).hurry==0,"too late pays nothing more")
	r = play("parcel",2,calm,30.0); check(r.plan.size()==2 and r.plan[1][1]=="gang","who takes the parcel gets visitors")
	# The streak.
	d2.clear(); d2._add(8,"CLOSE PASS"); d2._add(8,"CLOSE PASS"); d2._add(8,"CLOSE PASS"); check(d2.points==8+16+24 and d2.times==4,"each good thing makes the next one worth more")
	main.truck.damage = 5.0; main.drama._last_damage = 0.0; main.drama._streak(DT,main.truck,null,10.0); check(d2.times==1,"a knock ends the streak")
	# Saves and the story.
	d2.driven = 1234.0; d2.at = 2; var saved: Dictionary = d2.snapshot(); d2.clear(); d2.restore(saved); check(d2.driven==1234.0 and d2.at==2,"a saved trip remembers what was over"); d2.restore({"driven":"x","at":NAN}); check(d2.at>=0,"rubbish in a save does no harm")
	check(Story.CHAPTERS.all(func(c: Dictionary) -> bool: return TripDrama.KINDS.has(c.kind) and not str(c.text).is_empty() and not str(c.end).is_empty()) and Story.chapter(99).is_empty(),"every chapter has a call, a moment and an end")
	TranslationServer.set_locale("hi"); var left: Array = []
	for c: Dictionary in Story.CHAPTERS: for k: String in ["who","text","end"]: if DramaCard.Kit.t(str(c[k]))==str(c[k]): left.append(c[k])
	for s: String in ["Black car behind you!","They are 15 m behind you.","420 m to go · you lead by 12 m","The thieves took 3 items and got away.","Customer waits: 80 s","CLOSE PASS","YES"]: if DramaCard.Kit.t(s)==s: left.append(s)
	check(left.is_empty(),"and its Hindi lines %s"%str(left)); TranslationServer.set_locale("en")
	print("%d passed, %d failed"%[passed,failed]); quit(1 if failed>0 else 0)
