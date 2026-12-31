extends SceneTree
## Missions: made at random, checked, priced, saved, and one fuel round driven from place to place.
const M = preload("res://scripts/missions.gd")
const Trucks = preload("res://scripts/fleet.gd")
const Store = preload("res://scripts/journey_store.gd")
var fails: int = 0
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()

static func garage(list: Array, levels: Dictionary = {}) -> Array:
	return list.map(func(i: int) -> Dictionary: return {"truck":i,"levels":levels,"body":str(Trucks.TRUCKS[i].body),"room":1.0,"capacity":float(Trucks.TRUCKS[i].capacity_kg)})

func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var began: int = Time.get_ticks_msec(); var made: int = 0; var types: Dictionary = {}; var goods: Dictionary = {}; var regions: Dictionary = {}
	var bad: Array = []; var locked: int = 0; var recent: Array = []; var twice: int = 0
	for round in 60:
		var own: Array = garage([0]) if round<20 else (garage([0,6,1,3]) if round<40 else garage([0,1,2,3,4,5,7],{"engine":2.0,"brakes":1.0}))
		var ctx: Dictionary = {"level":1+round/12,"trucks":own,"recent":recent,"liked":[]}
		var three: Array = M.offers(ctx,rng)
		if three.size()<3: bad.append("only %d offers in round %d"%[three.size(),round])
		var can: int = 0
		for job: Dictionary in three:
			made += 1; types[job.type] = int(types.get(job.type,0))+1; goods[job.cargo] = true; regions[job.region] = true
			if M.validate(job).is_empty(): bad.append("not valid "+str(job.type))
			if job.start.kind==job.stops[-1].kind and M.pair_of(job).split(">")[0]==M.pair_of(job).split(">")[1]: bad.append("goes nowhere")
			if M.best_truck(job,own)>=0: can += 1
			if recent.has(M.pair_of(job)): twice += 1
			recent.push_front(M.pair_of(job))
		recent = recent.slice(0,M.REMEMBER)
		if can<2: bad.append("round %d: only %d can be done now"%[round,can])
		if can<3: locked += 1
	var spent: float = float(Time.get_ticks_msec()-began)/float(made)
	check(bad.is_empty(),"%d missions, 3 at a time, at least 2 to do now %s"%[made,str(bad.slice(0,4))])
	check(twice==0,"no pair of places comes twice among the last %d"%M.REMEMBER)
	check(types.size()>=10 and goods.size()>=12 and regions.size()==10,"kinds %s, %d goods, %d regions"%[str(types),goods.size(),regions.size()])
	check(locked>0,"%d of 60 sets hold a job for a better truck"%locked)
	print("INFO %.1f ms for one mission on this computer"%spent); check(spent<200.0,"made quickly")
	prices(rng); needs(rng)
	await fuel_round(rng)
	await there_and_back(rng)
	print("%d failed"%fails); quit(1 if fails>0 else 0)

func one(type: String, region: int, trucks: Array, rng: RandomNumberGenerator, tries: int = 4000) -> Dictionary:
	for i in tries:
		var job: Dictionary = M.make(region if region>=0 else i%10,{"level":9,"trucks":trucks,"recent":[]},rng,false,true)
		if not job.is_empty() and job.type==type: return job
	return {}

func prices(rng: RandomNumberGenerator) -> void:
	var a: Dictionary = one("supply",0,garage([1]),rng); var b: Dictionary = a.duplicate(true); b.cargo_kg = a.cargo_kg*0.5
	check(M.pay(b)<M.pay(a),"less weight pays less: %d and %d"%[M.pay(b),M.pay(a)])
	b = a.duplicate(true); b.distance = a.distance*2.0; check(M.pay(b)>M.pay(a)*1.5,"a longer way pays more: %d"%M.pay(b))
	var forged: Dictionary = a.duplicate(true); forged.reward = 999999; forged.distance = 70000.0
	check(M.validate(forged).reward==a.reward,"a changed save can't invent pay")
	forged = a.duplicate(true); forged.stops[0].s = 12.0; check(M.validate(forged).is_empty(),"nor a place that is not on the map")
	# Short missions of quick play must not earn more in a minute than the career.
	var rate: Array = [0.0,0.0]; var count: Array = [0,0]
	for quick in 2:
		for i in 60:
			var job: Dictionary = M.make(i%10,{"level":4,"trucks":garage([1]),"recent":[]},rng,quick==1,true)
			if job.is_empty(): continue
			rate[quick] += float(job.reward)/(M.trip_seconds(M.ways(job),1,{},job.cargo_kg)+60.0*float(job.stops.size()))*60.0; count[quick] += 1
	check(rate[1]/count[1]<=rate[0]/count[0],"pay a minute: quick play %.0f, career %.0f"%[rate[1]/count[1],rate[0]/count[0]])

func needs(rng: RandomNumberGenerator) -> void:
	var job: Dictionary = one("hill",-1,garage([2],{"engine":5.0,"brakes":5.0}),rng)
	check(not job.is_empty(),"a mountain load is found")
	if job.is_empty(): return
	var bare: Dictionary = garage([2])[0]; var lack: Array = M.lacks(job,bare)
	check(not lack.is_empty() and lack[0].part in ["engine","brakes","cargo_capacity"],"made for strong parts, a bare truck lacks "+str(lack))
	var later: int = 0; var parts: Dictionary = {}
	for i in 1500:
		var j: Dictionary = M.make(i%10,{"level":4,"trucks":garage([0,1]),"recent":[]},rng,false,false)
		if j.is_empty() or not j.type in ["fast","hill"]: continue
		later += 1
		for l: Dictionary in M.missing(j,garage([0,1])).lacks: parts[l.part] = int(parts.get(l.part,0))+1
	check(int(parts.get("engine",0))>0 and int(parts.get("brakes",0))>0,"%d hard jobs for later ask for %s"%[later,str(parts)])
	var fuel: Dictionary = one("fuel_round",-1,garage([3]),rng)
	check(M.lacks(fuel,garage([0])[0])==[{"part":"truck"}],"a pickup can't do a fuel round")
	var flat: Dictionary = garage([1])[0]; var with_tank: Array = M.lacks(fuel,flat)
	check(not with_tank.is_empty() and with_tank[0]=={"part":"body","body":"fuel_tank"},"a flat truck needs a fuel tank: "+str(with_tank))
	check(M.lacks(fuel,garage([3])[0]).is_empty(),"the fuel tanker does it")

var main: Node
func open_game() -> void:
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	for slot in 3: main.journeys.delete_slot(slot)
	main.economy.reset_career(); main.settings_values.difficulty = 1

## Puts the truck into the yard of the place it has to go to, standing still.
func park(backwards: bool = false) -> void:
	var spot: Dictionary = main._target_spot()
	main.truck.set_road(int(spot.road)); main.truck.reset_at(float(spot.s))
	main.truck.lateral_m = float(spot.side)*(float(main._road().pose(float(spot.s)).width)*0.5+2.4)
	if backwards: main.truck.heading_error = PI
	main.truck.settle(main._road().pose(float(spot.s)))

func work() -> void:
	for i in 700:
		main._step_dock(0.05)
		if not main.dock.busy(): return

func fuel_round(rng: RandomNumberGenerator) -> void:
	await open_game()
	var e = main.economy; e.coins = 40000; e.buy(3); check(e.selected_truck==3 and e.body(3)=="fuel_tank","the fuel tanker is bought and used")
	var job: Dictionary = one("fuel_round",0,garage([3]),rng); var purse: int = e.coins
	main._start_contract({"job":job})
	check(main.delivery_phase=="pickup" and int(main.truck.road_id)==int(job.start.road) and absf(main.truck.distance_m-float(job.start.s))<40.0,"the trip starts at the fuel company, not at the old depot")
	check(main._dock_block()=="away","the truck still has to drive into the yard")
	park(); check(main._dock_block()=="","in the yard it can load")
	main.truck.lateral_m = 0.0; main.truck.distance_m += 8.0; check(main._dock_block()=="","also beside it, on the road's middle")
	park(true); check(main._dock_block()=="","and backed in")
	main._action(); check(main.menu_page=="load_plan","the loading plan opens"); main._start_loading(); check(main.dock.busy(),"loading starts")
	main._step_dock(0.5); main._action(); main._step_dock(0.01)
	check(not main.dock.busy() and main.delivery_phase=="drive" and main.cargo_manifest.remaining()==main.cargo_manifest.original,"SKIP finishes the loading at once")
	check(main.cargo_manifest.cargo_type=="Fuel" and main.cargo_manifest.is_tank() and main.truck.cargo_kg==float(job.cargo_kg),"the tank is full: %d kg"%int(job.cargo_kg))
	check(main._way_left()>200.0 and not main._way_line.is_empty() or main._directions("x")!="","the way to the first pump is known: %.0f m"%main._way_left())
	var given: int = 0
	for n in job.stops.size():
		check(main.stop_index==n,"pump %d of %d is next"%[n+1,job.stops.size()])
		if n==1:
			check(main._save_journey(0,false,true),"the round is saved half way"); main._return_to_menu(); main._load_journey(0)
			check(main.delivery_phase=="drive" and main.stop_index==1 and main._job().type=="fuel_round" and main.cargo_manifest.handed_good>0,"and goes on from there")
		park(); var before: int = main.cargo_manifest.remaining(); main._action(); work(); work()
		given += before-main.cargo_manifest.remaining()
	check(main.delivery_phase=="complete" and e.coins>purse and given+main.cargo_manifest.remaining()==main.cargo_manifest.original,"every litre went to a pump and the pay came: %d of %d coins"%[main.last_reward,int(job.reward)])
	check(e.history[0].type=="fuel_round" and e.done_jobs.size()==1 and e.recent_pairs.size()==1,"the round is written down")
	var again := EconomyScript.new(); again.load_progress(); check(again.done_jobs.size()==1 and again.owned[3] and again.history[0].contract=="Fuel round","and read back")
	main._return_to_menu()

const EconomyScript = preload("res://scripts/economy.gd")

func there_and_back(rng: RandomNumberGenerator) -> void:
	var e = main.economy; e.coins = 60000; e.buy(1)
	var job: Dictionary = one("return",-1,garage([1]),rng); check(not job.is_empty(),"a there-and-back job is found")
	if job.is_empty(): return
	main._start_contract({"job":job}); park(); main._action(); main._start_loading(); work(); check(main.delivery_phase=="drive","first load is on")
	park(); main._action(); work(); work(); check(main._stop().action=="reload" and main.cargo_manifest.cargo_type==job.back.cargo and main.cargo_manifest.remaining()==0,"the goods for the way back wait: "+str(job.back.cargo))
	check(main._save_journey(0,false,true),"saved between the loads"); main._return_to_menu(); main._load_journey(0); check(main._stop().action=="reload" and not main.first_bill.is_empty(),"and opened again")
	park(); main._action(); work(); check(main.cargo_manifest.remaining()==main.cargo_manifest.original and is_equal_approx(main.truck.cargo_kg,float(job.back.cargo_kg)),"second load is on")
	park(); main._action(); work(); work(); check(main.delivery_phase=="complete" and main.last_reward>=int(float(job.reward)*0.95),"both loads are paid: %d of %d"%[main.last_reward,int(job.reward)])
