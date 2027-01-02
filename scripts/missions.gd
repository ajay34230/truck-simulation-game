class_name Missions
extends RefCounted
## Makes, checks and prices missions on the road network. Pure data: no nodes, no saving.
## A mission ("job") is a dictionary that can be stored in a save:
##   type, name, cargo, cargo_kg, region, start {region,road,s,side,kind,name},
##   stops [{region,road,s,side,kind,name,action,items}], distance (m), reward, difficulty,
##   fast, time_limit_s, climb_kmh and stop_m (a mountain load: speed to keep on the steepest
##   part, and metres to stop from 40 km/h there), body ("" or a body it needs), back {cargo,cargo_kg} for a return load.
## action: "deliver", "collect", or "reload" (take the return load where the first one went).
## New kinds of job need only a line in TYPES; new goods a line in Places.KINDS and
## CargoManifest.PROFILES. Every job is checked before it is shown.

const Map = preload("res://scripts/road_map.gd")
const Places = preload("res://scripts/places.gd")
const Ledger = preload("res://scripts/cargo_manifest.gd")
const Trucks = preload("res://scripts/fleet.gd")
const Parts = preload("res://scripts/part_service.gd")
const Drive = preload("res://scripts/truck_powertrain.gd")
const Surface = preload("res://scripts/road_surface.gd")

## level = career level that first offers it; chance = how often; pay = share of the plain pay.
## from / to / goods left out: any place that sends goods another place takes.
const TYPES: Dictionary = {
	"supply":{"name":"Supply run","level":1,"chance":5.0,"pay":1.0},
	"two_stop":{"name":"Two deliveries","level":1,"chance":3.0,"pay":1.05,"count":[2,2]},
	"fuel_round":{"name":"Fuel round","level":1,"chance":3.0,"pay":1.2,"from":["fuel_co"],"to":["pump"],"goods":"Fuel","body":"fuel_tank","count":[2,4]},
	"milk_round":{"name":"Milk collection","level":1,"chance":2.0,"pay":1.2,"from":["dairy"],"to":["milk_plant"],"goods":"Milk","body":"milk_tank","count":[2,4],"collect":true},
	"milk_supply":{"name":"Milk supply","level":1,"chance":1.5,"pay":1.2,"from":["milk_plant"],"to":["market","hotel","school","city_store","village_store","hill_store","snow_store"],"goods":"Milk","body":"milk_tank","count":[2,3]},
	"feed_round":{"name":"Animal food round","level":1,"chance":3.0,"pay":1.2,"from":["feed_mill"],"to":["house","farm","dairy"],"goods":"Animal feed","body":"box","count":[3,4]},
	"water_round":{"name":"Water round","level":1,"chance":1.5,"pay":1.1,"from":["hotel","city_store","hill_store","desert_store","jungle_store","snow_store","village_store","harbour_store","mine_store"],"to":["clinic","school","camp","hotel","house","quarry"],"goods":"Drinking water","body":"water_tank","count":[2,4]},
	"race":{"name":"Race against 5 drivers","level":1,"chance":0.0,"pay":0.7}, # only offers() asks for it; the place at the end decides the rest, road_race.gd
	"fast":{"name":"Fast delivery","level":2,"chance":2.5,"pay":1.35},
	"fragile":{"name":"Handle with care","level":2,"chance":2.0,"pay":1.25},
	"return":{"name":"There and back","level":2,"chance":2.5,"pay":1.0},
	"hill":{"name":"Mountain load","level":3,"chance":2.0,"pay":1.35},
	"long":{"name":"Long haul","level":2,"chance":2.0,"pay":1.1}
}
const REMEMBER: int = 14 # place pairs that are not used again yet
const BASE_PAY: float = 60.0
const KM_PAY: float = 120.0
const TON_KM_PAY: float = 33.0
const STOP_PAY: float = 45.0
const QUICK_PAY: float = 0.80 # quick play is short and easy to repeat, so it pays a little less
const CAREER_REACH := Vector2(2500.0,13000.0)
const QUICK_REACH := Vector2(1300.0,5000.0)
const TUNNEL_REACH := Vector2(3000.0,16000.0) # through a tunnel to a neighbour
const QUICK_TUNNEL := Vector2(2500.0,7000.0)
const RACE_REACH := Vector2(2200.0,7000.0)
const LONG_REACH := Vector2(9000.0,30000.0)
const HILL_GRADE: float = 0.055
const FAST_SPARE: float = 1.18 # a fast job gives this much more than the plain driving time
const FAST_START: float = 80.0

static var _ways: Dictionary = {}

# ---------------------------------------------------------------- ways and hills

## The way between two spots, through one or more tunnels when they lie in different regions:
## [{"region","way"}, ...] in driving order, or [] when there is none.
static func route(a: Dictionary, b: Dictionary) -> Array:
	var ra: int = int(a.region); var rb: int = int(b.region)
	var key: String = "%d:%d:%d>%d:%d:%d"%[ra,int(a.road),roundi(float(a.s)),rb,int(b.road),roundi(float(b.s))]
	if _ways.has(key): return _ways[key]
	var out: Array = []; var r: int = ra; var at: Dictionary = a; var turn: int = Map.direction(ra,rb)
	while true:
		var map: RoadMap = Map.of(r)
		var to: Dictionary = b if r==rb else map.gate_to(posmod(r+turn,10))
		var w: Dictionary = map.way(at,to)
		if w.is_empty(): out = []; break
		out.append({"region":r,"way":w})
		if r==rb: break
		var from: int = r; r = posmod(r+turn,10); at = Map.of(r).gate_to(from)
	if _ways.size()>600: _ways.clear()
	_ways[key] = out
	return out

static func metres(parts: Array) -> float:
	var sum: float = 0.0
	for p: Dictionary in parts: sum += float(p.way.length)
	return sum

## Every way of a job in driving order, or [] when a place can't be reached.
static func ways(job: Dictionary) -> Array:
	var out: Array = []; var at: Dictionary = job.start
	for stop: Dictionary in job.stops:
		if absf(float(stop.s)-float(at.s))>1.0 or int(stop.road)!=int(at.road) or int(stop.region)!=int(at.region):
			var part: Array = route(at,stop)
			if part.is_empty(): return []
			out.append_array(part)
		at = stop
	return out

## What the way asks of a truck: steepest climb and descent (metres per metre over 80 m)
## and the least grip on a climb.
static func hills(parts: Array) -> Dictionary:
	var up: float = 0.0; var down: float = 0.0; var grip: float = 1.0; var need: float = 0.0
	for p: Dictionary in parts:
		var map: RoadMap = Map.of(int(p.region))
		for leg: Dictionary in p.way.legs:
			var line: PackedVector3Array = map.line(int(leg.road))
			var surface: Array = Surface.PROFILES.get(str(map.roads[int(leg.road)].surface),Surface.PROFILES.asphalt)
			var a: int = clampi(roundi(minf(float(leg.from),float(leg.to))/5.0),0,line.size()-1); var b: int = clampi(roundi(maxf(float(leg.from),float(leg.to))/5.0),0,line.size()-1)
			var turn: float = 1.0 if float(leg.to)>=float(leg.from) else -1.0
			for i in range(a,b-16,8):
				var g: float = (line[i+16].y-line[i].y)/80.0*turn
				up = maxf(up,g); down = maxf(down,-g)
				if g+float(surface[1])-float(surface[0])*0.5>need-0.5 or need==0.0:
					need = maxf(need,g+float(surface[1])-float(surface[0])*0.5+0.5); grip = float(surface[0]) if need<=g+float(surface[1])-float(surface[0])*0.5+0.5 else grip
	return {"up":up,"down":down,"grip":grip}

# ---------------------------------------------------------------- what a truck can do

static func _part(levels: Dictionary, key: String) -> float: return clampf(float(levels.get(key,0.0)),0.0,5.0)

## Metres per second this truck keeps on a slope at full power, by the same engine data as driving.
static func climb_speed(truck: int, levels: Dictionary, kg: float, grade: float, rolling: float = 0.014) -> float:
	var spec: Dictionary = Trucks.SPECS[truck]; var frame: int = Trucks.frame(truck)
	var mass: float = Trucks.empty_mass(truck)+kg
	var pull: float = mass*9.81*(maxf(0.0,grade)+rolling)
	var scale: float = float(spec.get("power",1.0))*(1.0+_part(levels,"engine")*Parts.ENGINE_POWER)
	var best: float = 0.0
	for gear in range(1,7):
		var v: float = 1.0
		while v<float(spec.max_speed)*(1.0+Parts.ENGINE_SPEED*_part(levels,"engine")):
			var force: float = minf(Drive.drive_force(frame,gear,v,float(spec.wheel),1.0)*scale,Trucks.empty_mass(truck)*float(spec.engine)*1.12*scale)
			if force<pull+(1.65+float(frame)*0.9)*v*v: break
			best = maxf(best,v); v += 0.5
	return best

## Metres to stop from 40 km/h going down this slope.
static func stop_metres(truck: int, levels: Dictionary, kg: float, grade: float, grip: float) -> float:
	var spec: Dictionary = Trucks.SPECS[truck]; var mass: float = Trucks.empty_mass(truck)+kg
	var slow: float = minf(Trucks.empty_mass(truck)*float(spec.brake)*(1.0+_part(levels,"brakes")*Parts.BRAKE_FORCE)/mass,grip*0.9*(1.0+_part(levels,"tyres")*Parts.TYRE_GRIP)*9.81)-9.81*maxf(0.0,grade)
	return 999.0 if slow<=0.1 else pow(40.0/3.6,2.0)/(2.0*slow)

## Seconds for the whole way: the usual speed of each road, less where the hill is too steep for it.
static func trip_seconds(parts: Array, truck: int, levels: Dictionary, kg: float) -> float:
	var t: float = 0.0; var known: Dictionary = {}
	for p: Dictionary in parts:
		var map: RoadMap = Map.of(int(p.region))
		for leg: Dictionary in p.way.legs:
			var line: PackedVector3Array = map.line(int(leg.road)); var surface: String = str(map.roads[int(leg.road)].surface)
			# A stronger engine also pulls away from every bend sooner.
			var usual: float = float(Map.SPEEDS.get(surface,40.0))/3.6*(1.0+0.03*_part(levels,"engine")-0.02*float(Trucks.frame(truck)))
			var turn: float = 1.0 if float(leg.to)>=float(leg.from) else -1.0
			var a: float = minf(float(leg.from),float(leg.to)); var b: float = maxf(float(leg.from),float(leg.to))
			while a<b:
				var step: float = minf(100.0,b-a)
				var i: int = clampi(roundi(a/5.0),0,line.size()-1); var k: int = clampi(roundi((a+step)/5.0),0,line.size()-1)
				var grade: int = clampi(roundi((line[k].y-line[i].y)/maxf(5.0,step)*turn*100.0),0,20)
				if not known.has(grade): known[grade] = climb_speed(truck,levels,kg,float(grade)*0.01,0.03)
				t += step/clampf(minf(usual,float(known[grade])*0.9),1.0,40.0)
				a += step
	return t

## What this truck lacks for a job: [] when it can do it now. Each entry is
## {"part":"truck"} (this truck can never do it), {"part":"body","body":id} or
## {"part":component,"level":wanted}. info = {"truck","levels","body","room","capacity"}.
static func lacks(job: Dictionary, info: Dictionary) -> Array:
	var truck: int = int(info.truck); var levels: Dictionary = info.levels; var out: Array = []
	var kg: float = heaviest(job)
	var body: String = str(info.body); var wanted: String = str(job.get("body",""))
	if not _body_fits(job,body):
		var other: String = wanted if wanted!="" else "open"
		if wanted=="" or not Trucks.can_change(truck): return [{"part":"truck"}]
		out.append({"part":"body","body":other})
	var plain: float = float(Trucks.TRUCKS[truck].capacity_kg)*(float(info.room) if out.is_empty() else float(Trucks.BODIES[str(out[0].body)].room))
	var room: int = ceili((kg/plain-1.0)/Parts.CARGO_ROOM-0.0001)
	if room>5: return [{"part":"truck"}]
	if room>roundi(_part(levels,"cargo_capacity")): out.append({"part":"cargo_capacity","level":room})
	if str(job.type)=="hill" or bool(job.get("fast",false)):
		var parts: Array = ways(job); var h: Dictionary = hills(parts)
		var tests: Dictionary = {}
		if bool(job.get("fast",false)): tests["engine"] = func(l: Dictionary) -> bool: return trip_seconds(parts,truck,l,kg)+FAST_START<=float(job.time_limit_s)
		else:
			tests["engine"] = func(l: Dictionary) -> bool: return climb_speed(truck,l,kg,h.up)*3.6>=float(job.climb_kmh)-0.01
			tests["brakes"] = func(l: Dictionary) -> bool: return stop_metres(truck,l,kg,h.down,h.grip)<=float(job.stop_m)+0.001
		for part: String in tests:
			var level: int = roundi(_part(levels,part)); var trial: Dictionary = levels.duplicate()
			while level<=5:
				trial[part] = float(level)
				if tests[part].call(trial): break
				level += 1
			if level>5: return [{"part":"truck"}]
			if level>roundi(_part(levels,part)): out.append({"part":part,"level":level})
	return out

static func _body_fits(job: Dictionary, body: String) -> bool:
	if not Trucks.carries(body,str(job.cargo),str(job.get("body",""))): return false
	return not job.has("back") or Trucks.carries(body,str(job.back.cargo))

static func heaviest(job: Dictionary) -> float:
	return maxf(float(job.cargo_kg),float(job.back.cargo_kg) if job.has("back") else 0.0)

# ---------------------------------------------------------------- pay

## Pay grows with distance and with weight carried over that distance; a time limit, fragile
## goods, hills, more stops and a special body add to it.
static func pay(job: Dictionary, quick: bool = false) -> int:
	var km: float = float(job.distance)/1000.0
	var tons: float = float(job.cargo_kg)/1000.0
	if job.has("back"): tons = (tons+float(job.back.cargo_kg)/1000.0)*0.5
	var type: Dictionary = TYPES.get(str(job.type),TYPES.supply)
	var fixed: float = BASE_PAY*(0.5 if quick else 1.0)+STOP_PAY*float(maxi(0,job.stops.size()-1))
	return roundi((fixed+km*(KM_PAY+TON_KM_PAY*tons))*float(type.pay)*(QUICK_PAY if quick else 1.0)/5.0)*5

static func difficulty(job: Dictionary) -> int:
	var hard: int = 1
	if float(job.distance)>6000.0 or job.stops.size()>2: hard += 1
	if str(job.type) in ["hill","fast","fragile"] or float(job.distance)>13000.0: hard += 1
	return mini(3,hard)

# ---------------------------------------------------------------- making missions

## trucks = [{"truck","levels","body","room","capacity"}], one for every body the player owns.
## ctx = {"level","trucks","recent":[pair keys],"liked":[finished jobs]}. region -1 = any.
static func offers(ctx: Dictionary, rng: RandomNumberGenerator, count: int = 3, region: int = -1, quick: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var regions: Array = []
	for i in 10: regions.append(i)
	for i in range(9,0,-1):
		var k: int = rng.randi_range(0,i); var hold: int = regions[i]; regions[i] = regions[k]; regions[k] = hold
	var used: Array = (ctx.get("recent",[]) as Array).duplicate(); var types: Array = []
	# One offer of three leads through a tunnel into the next region; for quick play every other time.
	var over: int = rng.randi_range(0,count-1) if count>1 and (not quick or rng.randf()<0.5) else -1
	# One of three is a race against other drivers.
	var race: int = posmod(over+1,count) if over>=0 else rng.randi_range(0,count-1)
	if count<2: race = -1
	var racing: Dictionary = ctx.duplicate(); racing.want = "race"
	for slot in count:
		# One of three may ask for a truck, body or part the player does not have yet.
		var open: bool = quick or slot<count-1 or rng.randf()<0.35
		for attempt in (60 if slot!=over else 140):
			var r: int = region if region>=0 else int(regions[(slot*3+attempt)%10])
			var job: Dictionary = make(r,racing if slot==race and attempt<45 else ctx,rng,quick,open or slot==race,used,types if attempt<40 else [],slot==over)
			if job.is_empty(): continue
			out.append(job); used.append(pair_of(job)); types.append(str(job.type))
			break
	return out

## One mission, checked, or {} when this try found none. over = it must end in a neighbouring region.
static func make(region: int, ctx: Dictionary, rng: RandomNumberGenerator, quick: bool, doable: bool, recent: Array = [], not_types: Array = [], over: bool = false) -> Dictionary:
	var type: String = _pick_type(ctx,rng,quick,doable,not_types,region)
	if type=="": return {}
	var rule: Dictionary = TYPES[type]; var map: RoadMap = Map.of(region)
	var froms: Array = map.places.filter(func(p: Dictionary) -> bool: return (rule.from.has(p.kind) if rule.has("from") else not Places.KINDS[p.kind].gives.is_empty()))
	if froms.is_empty(): return {}
	var from: Dictionary = froms[rng.randi_range(0,froms.size()-1)]
	var goods: Array = [rule.goods] if rule.has("goods") else Places.KINDS[from.kind].gives
	var cargo: String = str(goods[rng.randi_range(0,goods.size()-1)])
	if type=="fragile" and not fragile(cargo): return {}
	var who: Dictionary = _carrier(ctx,rng,cargo,str(rule.get("body","")),doable or type in ["fast","hill"])
	if who.is_empty(): return {}
	var there: int = region; over = over or type=="long"
	if type=="race" and over: return {}
	if over:
		if bool(rule.get("collect",false)): return {}
		var side: int = 1 if rng.randf()<0.5 else -1
		there = posmod(region+side,10)
		# Now and then a long haul goes on through a second tunnel.
		if type=="long" and int(ctx.get("level",1))>=4 and rng.randf()<0.2: there = posmod(there+side,10)
		if map.gate_to(posmod(region+side,10)).is_empty(): return {}
	var reach: Vector2 = LONG_REACH if type=="long" else ((QUICK_TUNNEL if over else QUICK_REACH) if quick else (TUNNEL_REACH if over else CAREER_REACH))
	if quick:
		# Like the missions already finished, only shorter.
		var liked: Array = ctx.get("liked",[])
		if not liked.is_empty() and not over: reach.y = clampf(float(liked[rng.randi_range(0,liked.size()-1)].distance)*0.7,2600.0,QUICK_REACH.y)
	elif not over: reach.y = minf(reach.y,6500.0+1500.0*float(ctx.get("level",1)))
	if type=="race": reach = Vector2(1800.0,QUICK_REACH.y) if quick else RACE_REACH
	var takers: Array = Map.of(there).places.filter(func(p: Dictionary) -> bool: return (rule.to.has(p.kind) if rule.has("to") else Places.KINDS[p.kind].takes.has(cargo)) and (there!=region or int(p.id)!=int(from.id)))
	if takers.is_empty(): return {}
	var many: Array = rule.get("count",[1,1]); var wanted: int = rng.randi_range(int(many[0]),mini(int(many[1]),3 if quick else 4))
	var start: Dictionary = spot(region,from); var stops: Array[Dictionary] = []
	if bool(rule.get("collect",false)):
		stops = _collect_round(map,region,froms,takers,rng,wanted)
		if not stops.is_empty(): start = stops[0].duplicate()
	else: stops = _round(start,there,takers,rng,wanted,(CAREER_REACH.y if over else reach.y)/float(wanted),recent)
	if stops.size()<(wanted if not rule.has("count") else int(many[0]))+(1 if bool(rule.get("collect",false)) else 0): return {}
	var kg: float = clampf(float(who.capacity)*rng.randf_range(0.55,0.95 if type!="hill" else 1.0),80.0,15000.0)
	if type=="hill": kg = float(who.capacity)*rng.randf_range(0.85,1.0)
	var job: Dictionary = {"type":type,"cargo":cargo,"cargo_kg":snappedf(kg,10.0) if kg<1000.0 else snappedf(kg,50.0),"region":region,"start":start,"stops":stops,"fast":type=="fast","body":str(rule.get("body",Trucks.body_for(cargo)))}
	if job.cargo_kg>float(who.capacity): job.cargo_kg = floorf(float(who.capacity)/10.0)*10.0
	if type=="return":
		var home: Array = Places.KINDS[str(stops[0].kind)].gives.filter(func(g: String) -> bool: return Places.KINDS[from.kind].takes.has(g) and Trucks.carries(str(who.body),g))
		if home.is_empty(): return {}
		job.back = {"cargo":str(home[rng.randi_range(0,home.size()-1)]),"cargo_kg":snappedf(maxf(80.0,float(job.cargo_kg)*rng.randf_range(0.6,1.0)),10.0)}
		var again: Dictionary = stops[0].duplicate(); again.action = "reload"; stops.append(again)
		var end: Dictionary = start.duplicate(); end.action = "deliver"; stops.append(end)
	job.distance = 0.0
	var parts: Array = ways(job)
	if parts.is_empty(): return {}
	job.distance = roundf(metres(parts))
	if float(job.distance)<reach.x or float(job.distance)>reach.y*(2.0 if type in ["return"] else 1.35): return {}
	if type=="hill" and maxf(hills(parts).up,hills(parts).down)<HILL_GRADE: return {}
	# Hard jobs are set by the same numbers as driving: what a truck with these upgrades can do.
	# A job for later asks for one or two levels more than the truck has now.
	var tuned: Dictionary = who.levels.duplicate()
	if not doable:
		for part: String in ["engine","brakes"]: tuned[part] = minf(5.0,_part(tuned,part)+float(rng.randi_range(1,2)))
	if type=="hill":
		var h: Dictionary = hills(parts)
		job.climb_kmh = floorf(climb_speed(int(who.truck),tuned,float(job.cargo_kg),h.up)*3.6); job.stop_m = ceilf(stop_metres(int(who.truck),tuned,float(job.cargo_kg),h.down,h.grip)*10.0)/10.0
	if type=="fast":
		job.time_limit_s = ceilf((trip_seconds(parts,int(who.truck),tuned,float(job.cargo_kg))+FAST_START)*(FAST_SPARE if doable else 1.0)/5.0)*5.0
	job.name = title(job); job.reward = pay(job,quick); job.difficulty = difficulty(job); job.quick = quick
	if recent.has(pair_of(job)): return {}
	job = validate(job)
	if job.is_empty() or (doable and best_truck(job,ctx.trucks)<0): return {}
	return job

static func fragile(cargo: String) -> bool: return Ledger.PROFILES.has(cargo) and float(Ledger.PROFILES[cargo][1])>=0.55

## The truck and body in the garage that can do a job as it stands, or {}: the wished truck
## first, otherwise the smallest one. trucks holds one entry for every body of every truck.
static func best(job: Dictionary, trucks: Array, prefer: int = -1) -> Dictionary:
	var found: Dictionary = {}; var size: float = 1.0e9
	for info: Dictionary in trucks:
		var big: float = float(info.capacity)-(1.0e6 if int(info.truck)==prefer else 0.0)
		if big<size and lacks(job,info).is_empty(): found = info; size = big
	return found

static func best_truck(job: Dictionary, trucks: Array, prefer: int = -1) -> int:
	return int(best(job,trucks,prefer).get("truck",-1))

## What the player is told when no truck of the garage can do the job: the shortest list of
## missing things, or the cheapest truck to buy. [{"part",...}] as in lacks().
static func missing(job: Dictionary, trucks: Array) -> Dictionary:
	var least: Array = []; var whose: int = -1
	for info: Dictionary in trucks:
		var l: Array = lacks(job,info)
		if l.is_empty(): return {"truck":int(info.truck),"lacks":[]}
		if l[0].part!="truck" and (whose<0 or l.size()<least.size()): least = l; whose = int(info.truck)
	var buy: int = -1
	for i in Trucks.count():
		var plain: Dictionary = {"truck":i,"levels":{},"body":str(Trucks.TRUCKS[i].body),"room":1.0,"capacity":float(Trucks.TRUCKS[i].capacity_kg)}
		var l: Array = lacks(job,plain)
		if (l.is_empty() or l[0].part!="truck") and (buy<0 or int(Trucks.TRUCKS[i].price)<int(Trucks.TRUCKS[buy].price)) and not trucks.any(func(t: Dictionary) -> bool: return int(t.truck)==i): buy = i
	return {"truck":whose,"lacks":least,"buy":buy}

static func spot(region: int, place: Dictionary) -> Dictionary:
	return {"region":region,"road":int(place.road),"s":float(place.s),"side":float(place.side),"kind":str(place.kind),"name":Places.title(place.kind),"action":"deliver"}

static func pair_of(job: Dictionary) -> String:
	var a: Dictionary = job.start; var b: Dictionary = job.stops[-1 if not job.has("back") else 0]
	return "%d:%d:%d>%d:%d:%d"%[int(a.region),int(a.road),roundi(float(a.s)),int(b.region),int(b.road),roundi(float(b.s))]

static func title(job: Dictionary) -> String:
	return str(TYPES[str(job.type)].name)

static func _pick_type(ctx: Dictionary, rng: RandomNumberGenerator, quick: bool, doable: bool, not_types: Array, _region: int) -> String:
	if str(ctx.get("want",""))=="race" and not not_types.has("race"): return "race"
	var sum: float = 0.0; var chances: Dictionary = {}
	for id: String in TYPES:
		var t: Dictionary = TYPES[id]
		if int(t.level)>int(ctx.get("level",1)) or not_types.has(id) or (quick and id=="long"): continue
		var body: String = str(t.get("body",""))
		var has: bool = body=="" or ctx.trucks.any(func(i: Dictionary) -> bool: return i.body==body)
		if doable and not has: continue
		# A special truck the player bought gets work often.
		chances[id] = float(t.chance)*(2.0 if body!="" and has else 1.0); sum += float(chances[id])
	var roll: float = rng.randf()*sum
	for id: String in chances:
		roll -= float(chances[id])
		if roll<=0.0: return id
	return ""

## Whose truck the load is made for: one the player owns, or for a tempting job the next one up.
static func _carrier(ctx: Dictionary, rng: RandomNumberGenerator, cargo: String, body: String, doable: bool) -> Dictionary:
	var fit: Array = ctx.trucks.filter(func(info: Dictionary) -> bool: return Trucks.carries(str(info.body),cargo,body))
	if doable: return fit[rng.randi_range(0,fit.size()-1)] if not fit.is_empty() else {}
	var next: Array = []
	for i in Trucks.count():
		if ctx.trucks.any(func(t: Dictionary) -> bool: return int(t.truck)==i) or not Trucks.carries(str(Trucks.TRUCKS[i].body),cargo,body): continue
		next.append({"truck":i,"levels":{},"body":str(Trucks.TRUCKS[i].body),"room":1.0,"capacity":float(Trucks.TRUCKS[i].capacity_kg)})
	next.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(Trucks.TRUCKS[a.truck].price)<int(Trucks.TRUCKS[b.truck].price))
	return next[rng.randi_range(0,mini(1,next.size()-1))] if not next.is_empty() else (fit[0] if not fit.is_empty() else {})

## Stops in driving order: each next one is among the nearest that are left.
static func _round(start: Dictionary, region: int, takers: Array, rng: RandomNumberGenerator, wanted: int, step: float, recent: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var left: Array = takers.duplicate(); var at: Dictionary = start
	for n in wanted:
		var near: Array = []
		for p: Dictionary in left:
			var to: Dictionary = spot(region,p); var parts: Array = route(at,to)
			if parts.is_empty(): continue
			var far: float = metres(parts)
			if wanted>1 and int(at.region)!=region:
				# The first stop behind a tunnel: whatever lies nearest to it, more or less.
				near.append([far*rng.randf_range(0.8,1.5),to,p]); continue
			if wanted==1:
				if far<=step*1.2 or int(at.region)!=region: near.append([rng.randf(),to,p])
			elif far>250.0 and far<=maxf(step*1.8,3500.0): near.append([far*rng.randf_range(0.6,1.4),to,p])
		if near.is_empty(): break
		near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0])<float(b[0]))
		var pick: Array = near[0]
		for one: Array in near:
			if not recent.has(pair_of({"start":start,"stops":[one[1]]})): pick = one; break
		out.append(pick[1]); left.erase(pick[2]); at = pick[1]
	return out

static func _collect_round(map: RoadMap, region: int, froms: Array, takers: Array, rng: RandomNumberGenerator, wanted: int) -> Array[Dictionary]:
	var end: Dictionary = spot(region,takers[rng.randi_range(0,takers.size()-1)])
	var first: Dictionary = froms[rng.randi_range(0,froms.size()-1)]
	var left: Array = froms.filter(func(p: Dictionary) -> bool: return p!=first)
	var at: Dictionary = spot(region,first); var out: Array[Dictionary] = [at]
	while out.size()<mini(wanted,froms.size()):
		left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return map.distance(at,a)<map.distance(at,b))
		at = spot(region,left.pop_front()); out.append(at)
	for s: Dictionary in out: s.action = "collect"
	out.append(end)
	return out

# ---------------------------------------------------------------- checking

## A clean copy of a job made here or read from a save, or {} when anything in it is wrong.
## Distance and pay are worked out again, so an edited save can't invent money.
static func validate(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var type: Variant = raw.get("type"); var cargo: Variant = raw.get("cargo")
	if not type is String or not TYPES.has(type) or not cargo is String or not Ledger.PROFILES.has(cargo): return {}
	var kg: float = _num(raw.get("cargo_kg"),1.0,15000.0)
	if is_nan(kg): return {}
	var start: Dictionary = _spot(raw.get("start")); var stops: Variant = raw.get("stops")
	if start.is_empty() or not stops is Array or stops.is_empty() or stops.size()>8: return {}
	var out: Dictionary = {"type":type,"name":str(TYPES[type].name),"cargo":cargo,"cargo_kg":kg,"region":int(start.region),"start":start,"fast":raw.get("fast")==true,"quick":raw.get("quick")==true,"body":str(TYPES[type].get("body",Trucks.body_for(cargo)))}
	var clean: Array[Dictionary] = []
	for one: Variant in stops:
		var s: Dictionary = _spot(one)
		if s.is_empty(): return {}
		clean.append(s)
	out.stops = clean
	if raw.has("back"):
		var back: Variant = raw.back
		if not back is Dictionary or not back.get("cargo") is String or not Ledger.PROFILES.has(back.cargo) or is_nan(_num(back.get("cargo_kg"),1.0,15000.0)): return {}
		if clean.size()!=3 or clean[1].action!="reload": return {}
		out.back = {"cargo":str(back.cargo),"cargo_kg":float(back.cargo_kg)}
	elif clean.any(func(s: Dictionary) -> bool: return s.action=="reload"): return {}
	if clean[-1].action!="deliver": return {}
	var parts: Array = ways(out)
	if parts.is_empty(): return {}
	out.distance = roundf(metres(parts))
	if float(out.distance)<200.0 or float(out.distance)>80000.0: return {}
	if out.fast:
		var limit: float = _num(raw.get("time_limit_s"),60.0,20000.0)
		if is_nan(limit): return {}
		out.time_limit_s = limit
	if type=="hill":
		var climb: float = _num(raw.get("climb_kmh"),5.0,150.0); var stop: float = _num(raw.get("stop_m"),4.0,200.0)
		if is_nan(climb) or is_nan(stop): return {}
		out.climb_kmh = climb; out.stop_m = stop
	out.distance_km = float(out.distance)/1000.0
	out.reward = pay(out,out.quick); out.difficulty = difficulty(out)
	return out

static func _num(v: Variant, lo: float, hi: float) -> float:
	if not (v is float or v is int) or not is_finite(float(v)) or float(v)<lo or float(v)>hi: return NAN
	return float(v)

static func _spot(v: Variant) -> Dictionary:
	if not v is Dictionary: return {}
	var region: float = _num(v.get("region"),0,9); var road: float = _num(v.get("road"),0,40); var side: float = _num(v.get("side"),-1,1)
	if is_nan(region) or is_nan(road) or is_nan(side) or not v.get("kind") is String or not Places.KINDS.has(v.kind): return {}
	var map: RoadMap = Map.of(int(region))
	if not map.has_road(int(road)) or is_nan(_num(v.get("s"),0.0,map.length(int(road)))): return {}
	var action: String = str(v.get("action","deliver"))
	if not action in ["deliver","collect","reload"]: return {}
	# Only real places of the map count.
	for p: Dictionary in map.place_on(int(road)):
		if p.kind==v.kind and absf(float(p.s)-float(v.s))<1.0 and float(p.side)==signf(side): return {"region":int(region),"road":int(road),"s":float(p.s),"side":float(p.side),"kind":str(p.kind),"name":Places.title(p.kind),"action":action}
	return {}

# ---------------------------------------------------------------- stops while driving

## The stops with their share of the goods, for the trip. first = items of the first load.
static func plan(job: Dictionary) -> Array:
	var out: Array = []
	var first: int = items_of(str(job.cargo),float(job.cargo_kg))
	for s: Dictionary in job.stops: out.append(s.duplicate())
	if job.has("back"):
		var second: int = items_of(str(job.back.cargo),float(job.back.cargo_kg))
		out[0].items = first; out[1].items = second; out[2].items = second
		return out
	for what: String in ["collect","deliver"]:
		var some: Array = out.filter(func(s: Dictionary) -> bool: return s.action==what)
		var left: int = first
		for i in some.size(): some[i].items = ceili(float(left)/float(some.size()-i)); left -= int(some[i].items)
	return out

static func items_of(cargo: String, kg: float) -> int:
	var ledger := Ledger.new(); ledger.setup(cargo,kg)
	return ledger.original
