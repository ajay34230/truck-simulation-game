class_name TripDrama
extends Node3D
## Keeps a trip tense. Two to four moments in every mission, spaced by the metres driven: thieves in a black car, brakes that
## fail, falling rocks, a rival who races, an ambulance behind, a customer in a hurry, a strange parcel. Beside them a streak
## that pays for close passes and clean kilometres. Rules and actors only; drama_card.gd shows it, main.gd gives the coins.
const Fleet_ = preload("res://scripts/traffic_fleet.gd")
const HILLS: Array = [0,3,4,7,9] # regions where rocks fall
const KINDS: Array[String] = ["gang","brakes","rocks","rival","ambulance","call","parcel"]
## Road that has to lie ahead for it, metres.
const ROOM: Dictionary = {"gang":700.0,"brakes":350.0,"rocks":260.0,"rival":900.0,"ambulance":500.0,"call":0.0,"parcel":0.0}
const ASK_SECONDS: float = 12.0
const RACE: float = 1100.0 # m
const GANG_SECONDS: float = 45.0
const PUMPS: float = 7.0
const PAY: Dictionary = {"gang":180,"gang_off":300,"brakes":140,"rocks":90,"rival":300,"ambulance":110,"parcel":350}
const STAKE: int = 100
## Off in tests and tools without a screen, unless they ask for it.
static var enabled: bool = DisplayServer.get_name()!="headless"

var plan: Array = [] # [metres driven, kind]
var at: int = 0 # next one of the plan
var driven: float = 0.0
var kind: String = "" # moment going on
var news: Array[Dictionary] = [] # {"text","coins","sound"} for main.gd
var steal: int = 0 # goods the thieves took, for main.gd to take off the load
var card: Dictionary = {} # {"title","text","bar","ask"} or {}
var points: int = 0
var times: int = 1
var last: String = "" # what the streak just paid for
var last_age: float = 99.0
var hurry: float = -1.0 # seconds left for a customer in a hurry
var clock: float = 0.0
var _pause: float = 12.0
var _asking: bool = false
var _actor: Node3D
var _gap: float = 0.0 # actor's middle past the truck's middle, in the direction of the trip
var _lat: float = 0.0 # to the right in that direction
var _pace: float = 0.0
var _life: int = 3
var _hold: float = 0.0
var _bump: float = 0.0
var _road_id: int = -1
var _dir: float = 1.0
var _left: float = 0.0
var _rocks: Array = []
var _number: int = 0
var _cliffs: Dictionary = {} # dangerous parts where the slope has already let go on this trip
var _side: float = 1.0 # where the thieves try
var _wait: float = 0.0
var _pressed: bool = false
var _idle: float = 0.0
var _passed: Dictionary = {}
var _clean: float = 0.0
var _hits: int = 0
var _hurt: float = 0.0
var _world: Node
var _fleet := Fleet_.new()
var _rng := RandomNumberGenerator.new()

func clear() -> void:
	_end(); plan = []; at = 0; driven = 0.0; news.clear(); steal = 0; points = 0; times = 1; last = ""; last_age = 99.0; hurry = -1.0; _pause = 12.0; _passed.clear(); _clean = 0.0; _idle = 0.0; _cliffs.clear()

## job {} = free driving: moments come as long as it lasts.
func setup(world: Node, job: Dictionary, id: String, story: String = "") -> void:
	clear(); _world = world; _number = hash(id)
	if enabled: plan = make_plan(float(job.get("distance",60000.0)),hash(id+"drama"),int(job.get("region",int(world.region_id))),story,job.is_empty())

static func make_plan(metres: float, number: int, region: int, story: String = "", free: bool = false) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = number; var out: Array = []
	var bag: Array = KINDS.filter(func(k: String) -> bool: return (k!="rocks" or region in HILLS) and k!=story and not (free and k in ["call","parcel"]))
	for i in range(bag.size()-1,0,-1): var j: int = rng.randi_range(0,i); var t: Variant = bag[i]; bag[i] = bag[j]; bag[j] = t
	var many: int = clampi(1+floori(metres/1900.0),2,4) if not free else 24; var step: float = (metres-700.0)/float(many) if not free else 2100.0
	if not story.is_empty(): bag.insert(0 if many<3 else 1,story)
	for i in many: out.append([maxf(350.0,450.0+step*(float(i)+rng.randf_range(0.0,0.55))),bag[i%bag.size()]])
	return out

## A saved trip goes on without the moments it already had.
func snapshot() -> Dictionary: return {"driven":driven,"at":at,"points":points,"hurry":hurry}
func restore(data: Variant) -> void:
	if not data is Dictionary: return
	for k: String in ["driven","hurry"]: if data.get(k) is float or data.get(k) is int: set(k,clampf(float(data[k]),-1.0,200000.0))
	for k: String in ["at","points"]: if data.get(k) is float or data.get(k) is int: set(k,clampi(int(data[k]),0,5000))

## The outside camera stands further back while somebody is behind the truck.
func pull_back() -> float: return 1.55 if is_instance_valid(_actor) and _gap<4.0 and _gap>-60.0 else 1.0

# ---------------------------------------------------------------- each step

## ctx: "calm" nothing else asks for attention, "left" metres to the next stop, "goods" items aboard, "brake" the pedal, "event" metres to a road event.
func step(delta: float, truck: Node3D, traffic: Node, ctx: Dictionary) -> void:
	if not enabled or _world==null: return
	var speed: float = absf(float(truck.speed_mps)); driven += speed*delta; clock += delta; last_age += delta; _pause -= delta; _bump -= delta
	_streak(delta,truck,traffic,speed)
	if hurry>=0.0: hurry = maxf(0.0,hurry-delta)
	if kind.is_empty() and not bool(ctx.get("race",false)):
		# Cliff roads: in most of them stones come down the wall, whatever else the trip has planned.
		var cliff: Dictionary = Cliffs.at(int(_world.region_id),int(truck.road_id),float(truck.distance_m)+(60.0 if cos(float(truck.heading_error))>0.0 else -60.0))
		if not cliff.is_empty() and float(cliff.share)>=1.0:
			var key: int = int(truck.road_id)*100000+int(cliff.from)
			if not _cliffs.has(key) and speed>4.0:
				if hash([key,_number])%100>=65: _cliffs[key] = false
				elif _fits(truck,ctx,speed) and _room(truck)>=float(ROOM.rocks): _cliffs[key] = true; _begin("rocks",truck,speed,ctx); at -= 1
	if kind.is_empty():
		if at<plan.size() and driven>=float(plan[at][0]) and _pause<=0.0 and _fits(truck,ctx,speed):
			var next: String = str(plan[at][1]); var room: float = _room(truck)
			if room>=float(ROOM[next]) and (next!="brakes" or speed>9.0) and (next!="gang" or int(ctx.goods)>3 or not bool(ctx.mission)) and (not next in ["rival","gang","ambulance"] or float(ctx.left)>float(ROOM[next])): _begin(next,truck,speed,ctx)
			elif driven>float(plan[at][0])+900.0: # the road does not suit it: something that always fits
				plan[at][1] = "call" if bool(ctx.mission) and hurry<0.0 and next!="call" else "ambulance"; plan[at][0] = driven
		return
	if bool(truck.rolled_over) or int(truck.road_id)!=_road_id and kind in ["gang","rival","ambulance"]: _lost_sight(); return
	match kind:
		"gang": _step_gang(delta,truck,traffic,speed,ctx)
		"brakes": _step_brakes(delta,truck,speed,ctx)
		"rocks": _step_rocks(delta,truck,traffic)
		"rival": _step_rival(delta,truck,traffic,speed)
		"ambulance": _step_ambulance(delta,truck,traffic,speed)
		"call","parcel": if clock>ASK_SECONDS: answer(false)
	if _asking and clock>ASK_SECONDS: answer(false)

func _fits(truck: Node3D, ctx: Dictionary, speed: float) -> bool:
	return bool(ctx.calm) and speed>4.0 and not bool(truck.rolled_over) and int(truck.branch_id)==0 and absf(cos(float(truck.heading_error)))>0.9 and float(truck.off_road)<0.2 and not (float(ctx.event)>-60.0 and float(ctx.event)<700.0)

func _room(truck: Node3D) -> float:
	_dir = 1.0 if cos(float(truck.heading_error))>=0.0 else -1.0
	var all: float = float(_world.road(int(truck.road_id)).total_length); return all-float(truck.distance_m)-20.0 if _dir>0.0 else float(truck.distance_m)-20.0

func _begin(what: String, truck: Node3D, speed: float, ctx: Dictionary) -> void:
	kind = what; clock = 0.0; at += 1; _road_id = int(truck.road_id); _room(truck); _life = 3; _hold = 0.0; _asking = false; _hits = int(truck.hits); _hurt = float(truck.damage)
	match what:
		"gang":
			_side = 1.0; _wait = 0.0; _bring("car_suv",1,truck,-58.0,0.0); _say("Black car behind you!","Thieves want your load. Block their way and keep driving until they give up.",0.0,false); _sound("horn_car")
		"brakes": truck.brake_fault = 1.0; _say("The brakes are failing!","Let go of the gas and press the brake again and again to bring the pressure back.",0.0,false); _sound("air_brake")
		"rocks": _drop_rocks(truck,speed); _say("Falling rocks!","Slow down and steer round them.",-1.0,false); _sound("hit_heavy")
		"rival": _asking = true; _say("Vikram is behind you","First to the next marker, 1.1 km? You win 300 coins, or lose 100.",-1.0,true); _sound("horn_truck")
		"ambulance": _bring("ambulance",0,truck,-62.0,0.0); _say("Ambulance behind you!","Keep to the left and let it pass.",-1.0,false); _sound("horn_bus")
		"call": _asking = true; _left = float(ctx.left); _say("The customer calls","They need the goods in %d seconds. 40 %% more pay if you make it?" % roundi(_time_for(_left)),-1.0,true); _sound("crate")
		"parcel": _asking = true; _say("A stranger waves","He gives you a small parcel. Somebody will pay 350 coins for it. Take it?",-1.0,true); _sound("man")

static func _time_for(metres: float) -> float: return 35.0+metres/9.2

func _say(title: String, text: String, bar: float, ask: bool) -> void: card = {"title":title,"text":text,"bar":bar,"ask":ask}
func _sound(what: String) -> void: if not what.is_empty(): news.append({"text":"","coins":0,"sound":what})

## YES or NO on the card.
func answer(yes: bool) -> void:
	if not _asking: return
	_asking = false
	match kind:
		"call":
			if yes: hurry = _time_for(_left); news.append({"text":"Deal. Hurry, but do not break anything.","coins":0})
			_end(); _pause = 20.0
		"parcel":
			if yes: plan.insert(at,[driven+450.0,"gang"]); _parcel = true; news.append({"text":"The parcel lies beside you. What is in it?","coins":0})
			_end(); _pause = 8.0
		"rival":
			if yes: clock = 0.0; _ready_race = true; _left = RACE; card = {"title":"Race!","text":"","bar":0.0,"ask":false}
			else: _end(); _pause = 15.0
var _parcel: bool = false
var _ready_race: bool = false

func _win(text: String, coins: int, name: String) -> void:
	if _parcel and kind=="gang": _parcel = false; coins += int(PAY.parcel); text = "They wanted the parcel, and you kept it. %d coins."
	news.append({"text":text,"coins":coins,"sound":"paid"}); _add(20,name); _end()

func _lose(text: String, coins: int = 0) -> void: news.append({"text":text,"coins":coins}); _parcel = false; times = 1; _end()
func _lost_sight() -> void: news.append({"text":"You left that behind you.","coins":0}); _end()

func _end() -> void:
	if is_instance_valid(_truck_ref): _truck_ref.brake_fault = 0.0
	if is_instance_valid(_actor): _actor.queue_free()
	for r: Dictionary in _rocks: if is_instance_valid(r.node): r.node.queue_free()
	_actor = null; _rocks.clear(); kind = ""; card = {}; _asking = false; _ready_race = false; _pause = 25.0
var _truck_ref: Node3D

# ---------------------------------------------------------------- vehicles that play a part

func _bring(what: String, colour: int, truck: Node3D, gap: float, lat: float) -> void:
	if is_instance_valid(_actor): _actor.queue_free()
	_fleet.region = int(_world.region_id); _actor = _fleet.build(what,colour); add_child(_actor); _actor.set_meta("kind",what)
	_gap = gap; _lat = lat if lat!=0.0 else float(truck.lateral_m)*_dir; _pace = absf(float(truck.speed_mps))+3.0; _truck_ref = truck; _show(truck,0.0)

func _half(truck: Node3D) -> float: return float(_world.road(_road_id).pose(float(truck.distance_m)).width)*0.5
func _size() -> Vector2: var t: Dictionary = Fleet_.TYPES[str(_actor.get_meta("kind"))]; return Vector2(float(t.width),float(t.length))

func _show(truck: Node3D, delta: float) -> void:
	var road: Node = _world.road(_road_id); var s: float = float(truck.distance_m)+_gap*_dir
	_actor.visible = s>2.0 and s<float(road.total_length)-2.0
	if not _actor.visible: return
	var p: Dictionary = road.pose(s); var f: Vector3 = Vector3(p.forward)*_dir
	_actor.position = p.position+p.right*_lat*_dir; _actor.basis = Basis.looking_at(f,Vector3.UP)
	for w: Variant in _actor.get_meta("wheels",[]):
		var node: Node3D = (w[0] if w is Array else w) as Node3D
		if is_instance_valid(node): node.rotate_object_local(Vector3.RIGHT,-_pace*delta/0.34)
	Fleet_.shine(_actor,RealModels.dark,_pace<absf(float(truck.speed_mps))-1.5,2 if kind=="ambulance" else 0)

## Somebody in the lane to the right who comes towards us, near the actor.
func _oncoming(truck: Node3D, traffic: Node, reach: float) -> bool:
	if traffic==null: return false
	for i in traffic.actors.size():
		if int(traffic.roads[i])!=_road_id or float(traffic.directions[i])==_dir or not (traffic.actors[i] as Node3D).visible: continue
		var ahead: float = (float(traffic.positions[i])-float(truck.distance_m))*_dir-_gap
		if ahead>-6.0 and ahead<reach: return true
	return false

## The actor and the truck touch: pushes the lighter one aside. Returns true at most once a second.
func _touch(truck: Node3D) -> bool:
	var size: Vector2 = _size(); var long: float = (float(truck.get_vehicle_length())+size.y)*0.5; var wide: float = (float(truck.get_vehicle_width())+size.x)*0.5
	var side: float = _lat-float(truck.lateral_m)*_dir
	if absf(_gap)>=long or absf(side)>=wide: return false
	if absf(_gap)>long-1.2: _gap = signf(_gap)*long; _pace = minf(_pace,absf(float(truck.speed_mps))) if _gap<0.0 else maxf(_pace,absf(float(truck.speed_mps)))
	else: _lat += signf(side if side!=0.0 else 1.0)*(wide-absf(side)+0.12)
	if _bump>0.0: return false
	_bump = 1.0; _sound("hit_heavy"); return true

# ---------------------------------------------------------------- the moments

func _step_gang(delta: float, truck: Node3D, traffic: Node, speed: float, ctx: Dictionary) -> void:
	var size: Vector2 = _size(); var mine: float = float(truck.lateral_m)*_dir; var half: float = _half(truck); var wide: float = (float(truck.get_vehicle_width())+size.x)*0.5; var long: float = float(truck.get_vehicle_length())*0.5
	if _life<=0: # out of the game: rolls to the edge and stays behind
		_pace = move_toward(_pace,0.0,6.0*delta); _gap += (_pace-speed)*delta; _lat = move_toward(_lat,half-0.4,2.0*delta); _show(truck,delta)
		if _gap<-45.0: _win("You shook the thieves off. %d coins.",int(PAY.gang_off),"THIEVES GONE")
		return
	# They come on one side. Cover it and they fall back, wait a moment and try the other one.
	var room := func(side: float) -> bool: return (mine*side+wide+0.45+size.x*0.5)<half+0.10 and not (side>0.0 and _oncoming(truck,traffic,55.0))
	_wait -= delta
	if not room.call(_side):
		if _wait<=0.0 and room.call(-_side): _side = -_side; _wait = 1.3
	else: _wait = maxf(_wait,0.9)
	var free: bool = room.call(_side); var goal: float = mine+_side*(wide+0.45) if free else clampf(mine+_side*0.8,-half+1.0,half-1.0)
	_lat = move_toward(_lat,goal,2.3*delta); var clear_by: bool = absf(_lat-mine)>wide+0.1
	var want: float = -(long-1.6) if free and clear_by else -(long+size.y*0.5+2.5)
	_pace = move_toward(_pace,clampf(speed+clampf((want-_gap)*0.45,-6.0,5.5),0.0,23.5),5.0*delta); _gap += (_pace-speed)*delta
	if _touch(truck): _life -= 1; truck.damage = minf(100.0,float(truck.damage)+1.5); _hold = 0.0; _gap -= 1.5
	var near: bool = free and clear_by and absf(_gap-want)<3.5; _hold = clampf(_hold+delta/3.4,0.0,1.0) if near else maxf(0.0,_hold-delta*0.45)
	_show(truck,delta)
	var where: String = (("They come on the RIGHT. Move across!" if _side>0.0 else "They come on the LEFT. Move across!") if -_gap-long<14.0 else "They are %d m behind you." % (roundi((-_gap-long)/5.0)*5)) if not near else ("They reach for your load on the RIGHT. Push them off!" if _lat>mine else "They reach for your load on the LEFT. Push them off!")
	card.text = where; card.bar = _hold; card.time = GANG_SECONDS-clock
	if _hold>=1.0 and int(ctx.goods)<1: _lose("The thieves found nothing and got away."); return
	if _hold>=1.0: steal = maxi(1,ceili(float(ctx.goods)*0.12)); _lose("The thieves took %d items and got away." % steal); return
	if clock>GANG_SECONDS or float(ctx.left)<90.0: _win("The thieves gave up. %d coins.",int(PAY.gang),"THIEVES GONE")

func _step_brakes(delta: float, truck: Node3D, speed: float, ctx: Dictionary) -> void:
	_truck_ref = truck; var down: bool = float(ctx.brake)>0.5
	if down and not _pressed: _hold = minf(1.0,_hold+1.0/PUMPS); _sound("air_brake" if _hold>=1.0 else "")
	_pressed = down; _hold = maxf(0.0,_hold-delta*0.035); truck.brake_fault = 1.0-_hold; card.bar = _hold
	if int(truck.hits)>_hits or float(truck.damage)>_hurt+4.0: _lose("You hit something. The brakes hold again."); return
	if _hold>=0.999: _win("The pressure is back. Well done! %d coins.",int(PAY.brakes),"COOL HEAD")
	elif speed<0.6: _win("You stopped without brakes! %d coins.",int(PAY.brakes),"COOL HEAD")
	elif clock>40.0: _lose("The brakes hold again.")

func _drop_rocks(truck: Node3D, speed: float) -> void:
	_truck_ref = truck; var road: Node = _world.road(_road_id); var file: String = "rock_snowy" if int(_world.region_id)==4 else "rock_large"
	var first: float = speed*3.4+34.0; var half: float = _half(truck); var gap_right: bool = _rng.randf()<0.5; _rng.seed = hash(driven)
	for i in 5:
		var node: Node3D = (load("res://assets/models/nature/%s.glb" % file) as PackedScene).instantiate(); add_child(node); var box := AABB(); var any: bool = false
		for m: Node in node.find_children("*","MeshInstance3D",true,false): box = (m as MeshInstance3D).get_aabb() if not any else box.merge((m as MeshInstance3D).get_aabb()); any = true
		var big: float = _rng.randf_range(1.5,2.4); node.scale = Vector3.ONE*big/maxf(0.2,maxf(box.size.x,box.size.z))
		# Our own lane is hit surely; one side stays open.
		var lat: float = [-half*0.55,-half*0.15,half*0.35 if gap_right else -half*0.85,-half-1.4,half+1.2][i]; var s: float = float(truck.distance_m)+_dir*(first+float(i)*5.5)
		if gap_right and i==2: lat = -half*0.8
		var from: float = lat-10.0
		# On a cliff road they come down the wall and lie at its foot: the way round them leads along the drop.
		var cliff: Dictionary = Cliffs.at(int(_world.region_id),_road_id,s)
		if not cliff.is_empty():
			var wall: float = -float(cliff.side)*_dir; big *= 0.62; node.scale *= 0.62; lat = wall*(half+[-0.35,-1.1,-0.2,0.5,-0.9][i]); from = lat+wall*9.0
		if s<10.0 or s>float(road.total_length)-10.0: node.queue_free(); continue
		_rocks.append({"node":node,"s":s,"lat":lat,"from":from,"wait":float(i)*0.16,"big":big,"turn":Vector3(_rng.randf(),_rng.randf(),0.3).normalized()})

func _step_rocks(delta: float, truck: Node3D, traffic: Node) -> void:
	var road: Node = _world.road(_road_id); var behind: bool = true; var here: bool = int(truck.road_id)==_road_id
	for r: Dictionary in _rocks:
		var t: float = clampf((clock-float(r.wait))/1.25,0.0,1.0); var p: Dictionary = road.pose(float(r.s)); var lat: float = lerpf(float(r.from),float(r.lat),t)
		var hop: float = absf(cos(t*PI*2.5))*(1.0-t)*7.0 # bounces down the slope
		(r.node as Node3D).position = p.position+p.right*lat*_dir+Vector3.UP*(hop+float(r.big)*0.16)
		if t<1.0: (r.node as Node3D).rotate(r.turn,delta*7.0)
		var gap: float = (float(r.s)-float(truck.distance_m))*_dir; behind = behind and gap<-float(truck.get_vehicle_length())*0.5-4.0
		if t>=1.0 and absf(lat)<float(p.width)*0.5+0.5:
			if here: truck.barriers.append_array(_lines(p,lat,float(r.big)*0.42))
			if traffic!=null: traffic.still.append({"road":_road_id,"s":r.s,"lane":lat*_dir,"length":r.big,"width":r.big,"wall":false,"dir":_dir})
	if int(truck.hits)>_hits:
		_hold += delta
		if _hold>4.0: _lose("The rocks caught you. Watch the slopes.")
	elif behind: _win("Well steered! %d coins.",int(PAY.rocks),"ROCK DODGER")
	elif clock>75.0 or not here: _end()

func _lines(p: Dictionary, lat: float, r: float) -> Array:
	var c := Vector2(p.position.x+p.right.x*lat*_dir,p.position.z+p.right.z*lat*_dir)
	var q: Array = [c+Vector2(-r,-r),c+Vector2(r,-r),c+Vector2(r,r),c+Vector2(-r,r)]; return [[q[0],q[1],"rock"],[q[1],q[2],"rock"],[q[2],q[3],"rock"],[q[3],q[0],"rock"]]

func _step_rival(delta: float, truck: Node3D, traffic: Node, speed: float) -> void:
	if _asking: return
	if _actor==null: _bring("painted_truck",0,truck,-34.0,_half(truck)*0.45); _pace = speed+4.0
	_left -= speed*delta; var half: float = _half(truck); var mine: float = float(truck.lateral_m)*_dir; var long: float = (float(truck.get_vehicle_length())+_size().y)*0.5
	# He drives as fast as this truck can, a little slower when he leads and quicker when he trails.
	var best: float = clampf(float(truck.get_max_speed())*0.80,8.0,18.5); var want: float = best+clampf(-_gap*0.05,-2.6,3.0)+sin(clock*0.7)*0.7
	var beside: bool = absf(_gap)<long+9.0; var lane: float = half*0.48 if (_gap<long+6.0 and mine<0.3) else -half*0.48
	if _gap<0.0 and beside and _oncoming(truck,traffic,70.0): lane = -half*0.48; want = minf(want,speed-1.5)
	if _gap<-long and absf(_lat-mine)<2.3 and _gap>-long-4.0: want = minf(want,speed)
	_lat = move_toward(_lat,lane,1.9*delta); _pace = move_toward(_pace,maxf(3.0,want),2.6*delta); _gap += (_pace-speed)*delta
	if _gap>0.0 and _gap<long+0.6 and absf(_lat-mine)<(_size().x+float(truck.get_vehicle_width()))*0.5: truck.speed_mps = signf(float(truck.speed_mps))*minf(speed,_pace)
	if _touch(truck): truck.damage = minf(100.0,float(truck.damage)+1.0)
	_show(truck,delta)
	card.text = ("%d m to go · you lead by %d m" if _gap<0.0 else "%d m to go · he leads by %d m") % [maxi(0,roundi(_left)),roundi(absf(_gap))]; card.bar = clampf(1.0-_left/RACE,0.0,1.0)
	if _left<=0.0:
		if _gap<0.0: _win("You beat Vikram! %d coins.",int(PAY.rival),"RACE WON")
		else: _lose("Vikram was faster. You pay him %d coins.",-STAKE)

func _step_ambulance(delta: float, truck: Node3D, traffic: Node, speed: float) -> void:
	var half: float = _half(truck); var mine: float = float(truck.lateral_m)*_dir; var long: float = (float(truck.get_vehicle_length())+_size().y)*0.5
	var edge: float = mine+float(truck.get_vehicle_width())*0.5; var open: bool = edge<half-_size().x-0.35 and not _oncoming(truck,traffic,80.0) or _gap>-long and _lat>mine+2.0
	var lane: float = maxf(edge+_size().x*0.5+0.5,half*0.45) if open or _gap>-long and _gap<long+5.0 else -half*0.45
	_lat = move_toward(_lat,minf(lane,half-0.3),2.2*delta); var want: float = speed+6.5 if open or _gap>-long else speed+clampf((-long-7.0-_gap)*0.4,-5.0,6.0)
	_pace = move_toward(_pace,clampf(want,0.0,25.0),4.5*delta); _gap += (_pace-speed)*delta; _touch(truck); _show(truck,delta)
	card.text = "It is passing. Hold your line." if _gap>-long else "Keep to the left and let it pass."
	if fposmod(clock,4.0)<delta and _gap<0.0: _sound("horn_bus")
	if _gap>long+28.0: _win("The ambulance got through. %d coins.",int(PAY.ambulance),"MADE WAY")
	elif clock>45.0: _lose("The ambulance lost time behind you.")

# ---------------------------------------------------------------- the streak

func _add(worth: int, name: String) -> void:
	points += worth*times; last = name; last_age = 0.0; times = mini(5,times+1); _idle = 0.0

func _streak(delta: float, truck: Node3D, traffic: Node, speed: float) -> void:
	_idle += delta
	if _idle>40.0 and times>1: times -= 1; _idle = 20.0
	if int(truck.hits)>_last_hits or float(truck.damage)>_last_damage+0.8:
		if times>1: last = "STREAK LOST"; last_age = 0.0
		times = 1; _clean = 0.0
	_last_hits = int(truck.hits); _last_damage = float(truck.damage)
	_clean += speed*delta
	if _clean>1000.0: _clean = 0.0; _add(10,"CLEAN KILOMETRE")
	if traffic==null or speed<8.0: return
	# A vehicle that goes by less than a metre away without touching.
	var back: Transform3D = truck.global_transform.affine_inverse()
	for i in traffic.actors.size():
		var car: Node3D = traffic.actors[i]
		if not car.visible or int(traffic.roads[i])!=int(truck.road_id): _passed.erase(i); continue
		var p: Vector3 = back*car.global_position; var long: float = (float(truck.get_vehicle_length())+float(traffic.lengths[i]))*0.5
		if absf(p.z)>long+25.0: _passed.erase(i); continue
		if absf(p.z)>long or _passed.get(i,"")=="paid": continue
		var gap: float = absf(p.x)-(float(truck.get_vehicle_width())+float(traffic.widths[i]))*0.5
		var fast: float = speed if float(traffic.directions[i])*cos(float(truck.heading_error))<0.0 else speed-float(traffic.speeds[i])
		if gap>0.05 and gap<0.95 and fast>4.0 and float(traffic.speeds[i])>1.0: _passed[i] = "paid"; _add(8,"CLOSE PASS")
var _last_hits: int = 0
var _last_damage: float = 0.0

## At the end of a trip: [coins of the streak, coins of the hurry, text].
func settle(reward: int) -> Dictionary:
	var out: Dictionary = {"streak":points,"hurry":roundi(float(reward)*0.4) if hurry>0.0 else 0,"late":hurry==0.0}
	points = 0; hurry = -1.0; _end(); return out
