extends SceneTree
## How long the career takes by driving alone: plays the job choice over and over with good but not
## perfect trips and buys the cheapest useful thing. No driving is simulated, only pay, fuel and wear.
##   godot --headless --path . --script tools/measure_economy.gd
const M = preload("res://scripts/missions.gd")
const E = preload("res://scripts/economy.gd")
const T = preload("res://scripts/fleet.gd")
const ORDER: Array[int] = [6,1,3,5,4,7,2] # trucks as most players would buy them
func _init() -> void:
	var sums: Dictionary = {}; var runs: int = 4
	for run in runs:
		var rng := RandomNumberGenerator.new(); rng.seed = 100+run
		var e := E.new(); e.save_path = "user://measure.cfg"; e._clear_career()
		var trips: int = 0; var minutes: float = 0.0; var next: int = 0; var earned: float = 0.0
		while next<ORDER.size() and trips<900:
			var jobs: Array = M.offers({"level":e.level(),"trucks":e.garage(),"recent":[],"liked":[]},rng,3)
			var best: Dictionary = {}; var rate: float = 0.0; var with: Dictionary = {}; var time: float = 0.0
			for job: Dictionary in jobs:
				var g: Dictionary = M.best(job,e.garage())
				if g.is_empty(): continue
				var s: float = M.trip_seconds(M.ways(job),int(g.truck),g.levels,job.cargo_kg)+50.0*float(job.stops.size()+1)
				if float(job.reward)/s>rate: rate = float(job.reward)/s; best = job; with = g; time = s
			if best.is_empty(): continue
			e.selected_truck = int(with.truck)
			var before: int = e.coins
			var good: float = rng.randf_range(0.86,1.0)
			e.complete_detailed(-1,good*100.0,1.0,60.0,time,1.0,best.distance,"measure-%d-%d"%[run,trips],{"original":100,"good":int(good*100),"partial":0,"value_factor":good,"delivered_kg":best.cargo_kg},best)
			e.buy_fuel(int(with.truck),maxf(5.0,100.0-time*0.036)); e.coins = maxi(0,e.coins-roundi(T.care_value(int(with.truck))*0.02+12.0*time/600.0))
			trips += 1; minutes += time/60.0; earned += e.coins-before
			var truck: int = ORDER[next]
			if e.buy(truck):
				var key: String = str(T.TRUCKS[truck].name)
				if not sums.has(key): sums[key] = [0.0,0.0]
				sums[key][0] += float(trips)/runs; sums[key][1] += minutes/60.0/runs; next += 1
		print("run %d: %d trips, %.0f coins a trip, %.0f min a trip"%[run,trips,earned/trips,minutes/trips])
	for i in ORDER: print("%s (%d coins): after %.0f trips, %.1f hours"%[T.TRUCKS[i].name,T.TRUCKS[i].price,sums.get(str(T.TRUCKS[i].name),[0,0])[0],sums.get(str(T.TRUCKS[i].name),[0,0])[1]])
	for i in [0,1,2]:
		var e := E.new(); e.save_path = "user://measure.cfg"; e.owned[i] = true; e.coins = 900000; var was: int = e.coins
		for c: String in E.COMPONENTS: while e.upgrade_component(i,c): pass
		print("all upgrades of %s: %d coins"%[T.TRUCKS[i].name,was-e.coins])
	quit()
