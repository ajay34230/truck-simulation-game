extends "res://tools/play_through.gd"
## Plays a young career through the menus: first offer, a hard job refused and then possible after
## upgrades, a new truck and body for a round, a hired driver, roadside help twice.
##   godot --headless --path . --script res://tools/play_career.gd
func say(ok: bool, what: String) -> void: print(("OK   " if ok else "BAD  ")+what); bad += 0 if ok else 1
func told() -> String: return str(main.front._feedback.text) if is_instance_valid(main.front._feedback) else ""
func garage() -> Array: return main.economy.garage()
func _run() -> void:
	main = Main.instantiate(); root.add_child(main); for i in 3: await process_frame
	main.set_physics_process(false); Engine.max_fps = 0
	for i in 3: main.journeys.delete_slot(i)
	main.economy.reset_career(); var e = main.economy
	main._save_and_apply({"steering_assist":true,"auto_optimize":false,"driving_style":1})
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	print("a new career: %d coins, level %d, trucks %s"%[e.coins,e.level(),str(e.owned)])
	# 1. The first offers of the board.
	main._open_page("contracts"); say(main.offers.size()==3 and main.offers.all(func(o: Dictionary) -> bool: return M.best_truck(o,garage())>=0) or main.offers.size()==3,"three offers on the board: %s"%str(main.offers.map(func(o: Dictionary) -> String: return "%s %d kg %.1f km %d coins"%[o.type,o.cargo_kg,o.distance/1000.0,o.reward])))
	var easy: Dictionary = main.offers.filter(func(o: Dictionary) -> bool: return M.best_truck(o,garage())>=0)[0]
	await play(easy)
	# 2. A hard job that asks for a stronger truck.
	main.economy.coins = 60000
	var hard: Dictionary = {}; var need: Dictionary = {}
	for i in 60000:
		var job: Dictionary = M.make(rng.randi_range(0,9),{"level":6,"trucks":garage(),"recent":[]},rng,false,false)
		if job.is_empty() or not job.type in ["hill","fast"]: continue
		need = M.missing(job,garage())
		if not need.lacks.is_empty() and need.lacks.all(func(l: Dictionary) -> bool: return l.has("level")): hard = job; break
	say(not hard.is_empty(),"a hard job: %s region %d, %d kg, needs %s"%[hard.get("type",""),int(hard.get("region",-1)),int(hard.get("cargo_kg",0)),str(need.get("lacks",[]))])
	main._menu_request("start_contract",{"job":hard}); await process_frame
	say(main.delivery_phase=="menu","without the upgrade it does not start: '%s'"%told())
	for l: Dictionary in need.lacks:
		while e.component_level(int(need.truck),str(l.part))<int(l.level):
			var had: int = e.coins; var level: int = e.component_level(int(need.truck),str(l.part)); main._menu_request("upgrade_component",{"index":int(need.truck),"component":str(l.part)})
			say(e.component_level(int(need.truck),str(l.part))==level+1 and e.coins<had,"bought %s level %d for %d coins"%[l.part,level+1,had-e.coins])
			if e.component_level(int(need.truck),str(l.part))==level: break
	await play(hard)
	# 3. A round with a tank: the truck first, or a body for one that takes it.
	var round: Dictionary = {}
	while round.is_empty() or not round.type in ["water_round","milk_round"] or M.best_truck(round,garage())>=0: round = M.make(rng.randi_range(0,9),{"level":6,"trucks":garage(),"recent":[]},rng,false,false)
	need = M.missing(round,garage()); print("round: ",round.type," wants body ",round.get("body","")," missing ",need)
	main._menu_request("start_contract",{"job":round}); say(main.delivery_phase=="menu","no truck for it, no start: '%s'"%told())
	var purse: int = e.coins
	if not e.owned[1]: main._menu_request("buy_truck",{"index":1}); say(e.owned[1] and e.coins==purse-int(e.TRUCKS[1].price),"bought the %s for %d coins"%[e.TRUCKS[1].name,purse-e.coins])
	purse = e.coins; main._menu_request("buy_body",{"index":1,"body":str(round.body)}); say(e.coins<purse and garage().any(func(g: Dictionary) -> bool: return int(g.truck)==1 and str(g.body)==str(round.body)),"bought the body %s for %d coins"%[round.body,purse-e.coins])
	for tries in 8:
		need = M.missing(round,garage())
		if need.lacks.is_empty() and int(need.get("buy",-1))<0: break
		print("   still missing: ",need); purse = e.coins
		if need.lacks.is_empty(): main._menu_request("buy_truck",{"index":int(need.buy)})
		elif need.lacks[0].part=="body": main._menu_request("buy_body",{"index":int(need.truck),"body":str(need.lacks[0].body)})
		else: main._menu_request("upgrade_component",{"index":int(need.truck),"component":str(need.lacks[0].part)})
		say(e.coins<purse,"bought it for %d coins"%(purse-e.coins))
	await play(round)
	# 4. A driver for the truck that stands still.
	main._open_page("company"); var idle: int = 0 if e.selected_truck!=0 else 1; purse = e.coins
	main._menu_request("hire_driver",{"index":idle,"skill":0}); print("driver, level ",e.level(),": ",told())
	if e.level()<3:
		say(e.drivers[idle].is_empty(),"no driver before level 3"); e.xp = 1000
		print("level now ",e.level()); main._menu_request("hire_driver",{"index":idle,"skill":0})
	say(not e.drivers[idle].is_empty() and e.coins<purse,"hired %s for %d coins"%[str(e.drivers[idle].get("name","")),purse-e.coins])
	var next: Dictionary = {}
	while next.is_empty() or next.type!="supply" or next.distance<6000.0 or M.best_truck(next,garage())!=e.selected_truck and M.best_truck(next,garage())==idle: next = M.make(rng.randi_range(0,9),{"level":3,"trucks":garage().filter(func(g: Dictionary) -> bool: return int(g.truck)==e.selected_truck),"recent":[]},rng,false,true)
	await play(next); await play(next)
	say(int(e.drivers[idle].get("trips",0))>0,"the driver worked meanwhile: %d trips, %d coins"%[int(e.drivers[idle].get("trips",0)),int(e.drivers[idle].get("earned",0))])
	# 5. Roadside help: an empty tank and a broken truck on the way.
	trouble = ["fuel","repair"]; expected = 2; await play(next)
	say(trouble.is_empty(),"help came for the empty tank and the broken truck")
	print("CAREER, %d bad"%bad); quit(1 if bad>0 else 0)
