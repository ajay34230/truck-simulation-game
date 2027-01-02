class_name RoadRace
extends Node3D
## A mission against five other drivers: all take the same way from the loading yard to the buyer, and the place at the end
## decides the pay. Rules and the five trucks only; race_board.gd shows them, main.gd gives the coins.
## u = metres along the way of the mission. The others keep to the road, slow down for bends and junctions, overtake when
## nobody comes, are a little quicker behind the player and a little slower in front, and now and then one has a flat tyre.
const Fleet_ = preload("res://scripts/traffic_fleet.gd")
const DRIVERS: Array = [["Vikram","painted_truck",0,1.03],["Raju","indian_truck",1,0.97],["Lakshmi","box_truck_small",0,0.91],["Balbir","water_tanker_small",0,0.86],["Salim","mini_truck_orange",0,0.81]]
## The roads of the way: the world builds them with two lanes each way, see MountainWorld.wide.
static func wide_roads(job: Dictionary) -> Dictionary:
	if not is_race(job) or (job.get("stops",[]) as Array).is_empty(): return {}
	var way: Dictionary = (preload("res://scripts/road_map.gd").of(int(job.region)) as RoadMap).way(job.start,job.stops[-1])
	var roads: Array = []
	for leg: Dictionary in way.get("legs",[]): if not roads.has(int(leg.road)): roads.append(int(leg.road))
	return {} if roads.is_empty() else {"region":int(job.region),"roads":roads}

## On top of the plain pay (which is low for a race, see Missions.TYPES), by place.
const PRIZE: Array[float] = [1.8,1.0,0.5,0.2,0.1,0.0]
const ORDER: Array[String] = ["1st","2nd","3rd","4th","5th","6th"]
const GRID: float = 13.0 # metres between the trucks at the start
const WIDE: float = 5.2 # half a road: from here on two lanes each way
const GOAL: float = 32.0 # metres before the yard of the buyer where the place counts
const SEEN: float = 230.0

var state: String = "" # "", "wait", "count", "go", "done"
var count: float = 3.6
var place: int = 0 # the player's, once he is there
var news: Array[Dictionary] = []
var cars: Array[Dictionary] = []
var total: float = 0.0
var mine: float = 0.0 # the player's u
var clock: float = 0.0
var _legs: Array = []
var _world: Node
var _fleet := Fleet_.new()
var _was: int = 0
var _bump: float = 0.0
var _told: float = 0.0
var _moved: float = 0.0
var _next: String = ""

static func is_race(job: Dictionary) -> bool: return str(job.get("type",""))=="race"
static func prize(reward: int, at: int) -> int: return roundi(float(reward)*PRIZE[at-1]) if at>=1 and at<=PRIZE.size() else 0
## What the job page says: the whole pay of the first places and of the last one.
static func prizes(reward: int) -> Array: return [1,2,3,6].map(func(at: int) -> int: return reward+prize(reward,at))

func clear() -> void:
	for c: Dictionary in cars: if is_instance_valid(c.node): c.node.queue_free()
	cars.clear(); news.clear(); state = ""; place = 0; _legs = []; total = 0.0; mine = 0.0; count = 3.6; clock = 0.0; _was = 0; _moved = 0.0

func setup(world: Node, job: Dictionary, id: String) -> void:
	clear(); _world = world
	if not is_race(job): return
	var way: Dictionary = (preload("res://scripts/road_map.gd").of(int(job.region)) as RoadMap).way(job.start,job.stops[-1])
	if way.is_empty(): return
	for leg: Dictionary in way.legs: _legs.append({"road":int(leg.road),"from":float(leg.from),"to":float(leg.to),"at":total,"dir":1.0 if float(leg.to)>=float(leg.from) else -1.0}); total += absf(float(leg.to)-float(leg.from))
	state = "wait"; var rng := RandomNumberGenerator.new(); rng.seed = hash(id+"race"); _fleet.region = int(world.region_id)
	for i in DRIVERS.size():
		# The quick ones do not always stand in front, and not everybody has a good day.
		var d: Array = DRIVERS[i]
		cars.append({"name":d[0],"kind":d[1],"colour":d[2],"skill":float(d[3])+rng.randf_range(-0.03,0.03),"u":0.0,"lat":0.0,"pace":0.0,"done":0,"stop":-1.0,"flat":rng.randf_range(0.25,0.8) if rng.randf()<0.3 else 9.0,"node":null,"stuck":0.0,"fast":false,"phase":rng.randf()*TAU})
	for i in range(cars.size()-1,0,-1): var j: int = rng.randi_range(0,i); var t: Dictionary = cars[i]; cars[i] = cars[j]; cars[j] = t
	for i in cars.size(): 
		cars[i].u = 20.0+GRID*float(i)
		if _half(20.0+GRID*0.6*float(i))>WIDE: cars[i].u = 20.0+GRID*0.6*float(i); cars[i].fast = i%2==1 # two lines, one a little in front of the other

func snapshot() -> Dictionary:
	if state.is_empty(): return {}
	return {"state":"go" if state=="count" else state,"place":place,"clock":clock,"cars":cars.map(func(c: Dictionary) -> Dictionary: return {"name":c.name,"u":c.u,"done":c.done,"flat":c.flat})}

func restore(data: Variant) -> void:
	if state.is_empty() or not data is Dictionary or not data.get("cars") is Array or not str(data.get("state","")) in ["wait","go","done"]: return
	state = str(data.state); place = clampi(int(_num(data.get("place"))),0,6); clock = maxf(0.0,_num(data.get("clock")))
	for one: Variant in data.cars:
		if one is Dictionary:
			for c: Dictionary in cars:
				if c.name==one.get("name"): c.u = clampf(_num(one.get("u")),0.0,total+300.0); c.done = clampi(int(_num(one.get("done"))),0,6); c.flat = _num(one.get("flat"))
static func _num(v: Variant) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else 0.0

# ---------------------------------------------------------------- the way

func _leg(u: float) -> Dictionary:
	for leg: Dictionary in _legs: if u<float(leg.at)+absf(float(leg.to)-float(leg.from)): return leg
	return _legs[-1]
func _spot(u: float) -> Dictionary:
	var leg: Dictionary = _leg(u); return {"road":leg.road,"s":float(leg.from)+(u-float(leg.at))*float(leg.dir),"dir":leg.dir,"leg":leg}
func _pose(u: float) -> Dictionary:
	var at: Dictionary = _spot(u); var road: Node = _world.road(int(at.road)); var p: Dictionary = road.pose(clampf(float(at.s),0.0,float(road.total_length)))
	return {"position":p.position,"forward":Vector3(p.forward)*float(at.dir),"right":Vector3(p.right)*float(at.dir),"width":float(p.width)}

## The player's u: exact on a road of the way, else from the metres the guide still counts.
func _player(truck: Node3D, left: float) -> float:
	for leg: Dictionary in _legs:
		var s: float = float(truck.distance_m)
		if int(leg.road)==int(truck.road_id) and s>=minf(float(leg.from),float(leg.to))-60.0 and s<=maxf(float(leg.from),float(leg.to))+60.0: return float(leg.at)+(s-float(leg.from))*float(leg.dir)
	return total-left

# ---------------------------------------------------------------- each step

## ctx: "ready" the goods are aboard and nothing else is going on, "left" metres to the buyer, "driving" the trip has begun.
func step(delta: float, truck: Node3D, traffic: Node, ctx: Dictionary) -> void:
	if state.is_empty(): return
	_bump -= delta; _told -= delta; mine = _player(truck,float(ctx.left)) if bool(ctx.driving) else 0.0
	var speed: float = absf(float(truck.speed_mps))
	if state=="wait" and bool(ctx.driving):
		_moved += speed*delta
		if bool(ctx.ready): state = "count"; news.append({"text":"","sound":"horn_truck"})
		elif _moved>12.0: count = 0.0; state = "count"
	elif state=="count":
		var before: int = ceili(count); count -= delta
		if count<=0.0: state = "go"; clock = 0.0; news.append({"text":"","sound":"horn_truck"})
		elif ceili(count)!=before: news.append({"text":"","sound":"click"})
	elif state in ["go","done"]: clock += delta
	var best: float = clampf(float(truck.get_max_speed())*0.66,9.0,14.2)
	var near: Array = around(); _next = str(near[0][0]) if not near[0].is_empty() else ""
	for c: Dictionary in cars: _drive(c,delta,truck,traffic,best,speed)
	if state!="go": return
	var now: int = standing()
	if _was>0 and now!=_was and _told<=0.0 and clock>6.0:
		news.append({"text":("You are %s now!" if now<_was else "Overtaken. You are %s now.")%ORDER[now-1],"sound":""}); _told = 4.0
	_was = now
	if mine>=total-GOAL: place = 1+cars.filter(func(c: Dictionary) -> bool: return int(c.done)>0).size(); state = "done"; news.append({"text":"You are there as %s of 6!"%ORDER[place-1],"sound":"paid" if place<=3 else ""})

## The player's place now.
func standing() -> int:
	if place>0: return place
	return 1+cars.filter(func(c: Dictionary) -> bool: return int(c.done)>0 or float(c.u)>mine).size()

## The neighbours in the field: [name, metres in front] and [name, metres behind], [] when there is none.
func around() -> Array:
	var front: Array = []; var back: Array = []
	for c: Dictionary in cars:
		if int(c.done)>0: continue
		var gap: float = float(c.u)-mine
		if gap>0.0 and (front.is_empty() or gap<float(front[1])): front = [c.name,gap]
		if gap<=0.0 and (back.is_empty() or -gap<float(back[1])): back = [c.name,-gap]
	return [front,back]

func points() -> PackedVector2Array:
	var out := PackedVector2Array()
	if not state.is_empty(): for c: Dictionary in cars: if int(c.done)==0: var p: Vector3 = _pose(float(c.u)).position; out.append(Vector2(p.x,p.z))
	return out

func _drive(c: Dictionary, delta: float, truck: Node3D, traffic: Node, best: float, speed: float) -> void:
	var u: float = float(c.u); var here: Dictionary = _pose(u); var half: float = _half(u); var two: bool = half>WIDE; half = minf(half,6.6 if two else 4.2); var size: Vector2 = _size(c)
	var lane: float = -half*((0.25 if bool(c.fast) else 0.75) if two else 0.46); var want: float = 0.0; var blink: int = 0; var waits: bool = false
	if state in ["wait","count"]: lane = lane if two else -half*0.5
	elif int(c.done)>0: want = 9.0 if u<total+120.0 else 0.0
	else:
		want = best*float(c.skill)*clampf(1.0-(u-mine)/800.0,0.78,1.14)+sin(clock*0.5+float(c.phase))*0.5
		want *= 1.0-clampf(here.forward.y*4.0,-0.05,0.40)
		# Bends and corners ahead.
		for look: float in [14.0,34.0]:
			var turn: float = absf(Vector2(here.forward.x,here.forward.z).angle_to(_flat(_pose(minf(u+look,total)).forward)))
			if turn>0.06: want = minf(want,maxf(5.0,sqrt(3.0*look/turn)))
		var leg: Dictionary = _leg(u); var end: float = float(leg.at)+absf(float(leg.to)-float(leg.from))-u
		if leg!=_legs[-1] and end<60.0: want = minf(want,5.5+end*0.16); blink = 1
		if clock<6.0: want = minf(want,clock*2.4+1.0)
		if float(c.flat)<1.0 and u>total*float(c.flat): c.flat = 9.0; c.stop = 14.0; news.append({"text":"%s has a flat tyre!"%str(c.name),"sound":""})
		if float(c.stop)>0.0: c.stop -= delta; want = 0.0; lane = -half-0.4
		else:
			# A bridge with one lane: wait for whoever is on it, and nobody overtakes there.
			var at: Dictionary = _spot(u); var bridge: Dictionary = traffic._bridge(float(at.s),int(at.road)) if traffic!=null else {}
			if not bridge.is_empty() and bool(bridge.get("single_lane",true)):
				var entry: float = float(bridge.start)-float(at.s) if float(at.dir)>0.0 else float(at.s)-float(bridge.end)
				if entry>size.y*0.5 and not traffic._may_enter(int(bridge.id),int(at.dir)): want = minf(want,sqrt(maxf(0.0,5.0*(entry-22.0-size.y*0.5)))); waits = true
			var free: Array = _ahead(c,u,size,truck,traffic,speed)
			# Nose to nose with somebody who cannot move either: after some seconds he squeezes past along the edge.
			c.stuck = float(c.stuck)+delta if float(c.pace)<0.6 and clock>8.0 and not waits or float(c.stuck)>5.0 else 0.0
			if float(c.stuck)>9.5: c.stuck = 0.0
			if float(c.stuck)>5.0: lane = -half-0.3; want = minf(want,5.0)
			elif two:
				# Two lanes: into the other one when it has more room, never over to the side of those who come.
				if float(free[0])<14.0+float(c.pace)*2.2:
					var other: Array = _ahead(c,u,size,truck,traffic,speed,-half*(0.75 if bool(c.fast) else 0.25))
					if not bool(other[4]) and float(other[0])>float(free[0])+14.0 and absf(float(c.lat)-lane)<0.5: c.fast = not bool(c.fast); blink = 2 if bool(c.fast) else 1
					elif float(free[0])<12.0+float(c.pace)*1.9: want = minf(want,maxf(0.0,float(free[1])+clampf((float(free[0])-6.0)*0.35,-4.0,3.0)))
			elif float(free[0])<12.0+float(c.pace)*1.9:
				# Out to the right when nobody comes, or behind the one in front.
				if bool(free[2]) and end>90.0 and bridge.is_empty(): lane = half*0.48; blink = 2
				else: want = minf(want,maxf(0.0,float(free[1])+clampf((float(free[0])-6.0)*0.35,-4.0,3.0)))
			elif float(c.lat)>0.0 and not bool(free[3]) and bridge.is_empty(): lane = half*0.48
	c.lat = move_toward(float(c.lat) if c.node!=null or u>0.0 and float(c.pace)>0.0 else lane,lane,1.9*delta)
	c.pace = move_toward(float(c.pace),want,(2.2 if want>float(c.pace) else 5.0)*delta); c.u = u+float(c.pace)*delta
	if int(c.done)==0 and float(c.u)>=total-GOAL:
		c.done = 1+cars.filter(func(o: Dictionary) -> bool: return int(o.done)>0).size()+(1 if place>0 else 0)
		if place==0: news.append({"text":"%s is there as %s."%[str(c.name),ORDER[int(c.done)-1]],"sound":""})
	_touch(c,size,truck,speed); c.lat = clampf(float(c.lat),-half-0.5,half+0.3); _show(c,delta,truck,blink,want)
	var at: Dictionary = _spot(float(c.u))
	if traffic!=null and absf(float(c.u)-mine)<SEEN+60.0 and float(c.u)<total: traffic.still.append({"road":at.road,"s":at.s,"lane":float(c.lat)*float(at.dir),"length":size.y,"width":size.x,"wall":false,"dir":at.dir,"race":true,"speed":float(c.pace)})

static func _flat(v: Vector3) -> Vector2: return Vector2(v.x,v.z)
static func _size(c: Dictionary) -> Vector2: var t: Dictionary = Fleet_.TYPES[str(c.kind)]; return Vector2(float(t.width),float(t.length))

func _half(u: float) -> float: return minf(float(_pose(maxf(u,0.0)).width),minf(float(_pose(minf(u+14.0,total)).width),float(_pose(minf(u+30.0,total)).width)))*0.5

## [free metres in front in this lane (or in the one asked for), speed of the one there, room to overtake, the left lane is free again, somebody beside]
func _ahead(c: Dictionary, u: float, size: Vector2, truck: Node3D, traffic: Node, speed: float, asked: float = INF) -> Array:
	var gap: float = 999.0; var pace: float = 0.0; var room: bool = true; var back: bool = true; var at: Dictionary = _spot(u); var lat: float = float(c.lat) if asked==INF else asked; var beside: bool = false
	var others: Array = []
	if absf(mine-u)<140.0 and state!="done" and not c.has("me"): others.append([mine-u,_player_lat(truck,at),speed*(1.0 if cos(float(truck.heading_error))*float(at.dir)>0.0 else -1.0),float(truck.get_vehicle_length()),float(truck.get_vehicle_width())])
	for o: Dictionary in cars: if o!=c and absf(float(o.u)-u)<140.0 and float(o.u)<total: others.append([float(o.u)-u,float(o.lat),float(o.pace),_size(o).y,_size(o).x])
	if traffic!=null and absf(u-mine)<400.0:
		for i in traffic.actors.size():
			if int(traffic.roads[i])!=int(at.road) or not (traffic.actors[i] as Node3D).visible: continue
			var d: float = (float(traffic.positions[i])-float(at.s))*float(at.dir)
			if absf(d)<140.0: var same: bool = float(traffic.directions[i])==float(at.dir); others.append([d,_lat_of(traffic.actors[i],u+d),float(traffic.speeds[i])*(1.0 if same else -1.0),float(traffic.lengths[i]),float(traffic.widths[i])])
		for thing: Dictionary in traffic.still:
			if thing.has("race") or int(thing.road)!=int(at.road): continue
			others.append([(float(thing.s)-float(at.s))*float(at.dir),float(thing.lane)*float(at.dir),0.0,float(thing.length),float(thing.width)])
	for o: Array in others:
		var long: float = (float(o[3])+size.y)*0.5; var ahead: float = float(o[0])-long
		if float(o[0])>0.0 and absf(float(o[1])-lat)<(float(o[4])+size.x)*0.5+0.25 and ahead<gap: gap = ahead; pace = float(o[2])
		if absf(float(o[1])-lat)<(float(o[4])+size.x)*0.5+0.25 and absf(float(o[0]))<long+5.0: beside = true
		if float(o[1])>-0.6 and float(o[0])>-long-3.0 and float(o[0])<(120.0 if float(o[2])<-0.5 else 26.0): room = false
		if float(o[1])<0.6 and float(o[0])>-long-4.0 and float(o[0])<long+12.0: back = false
	return [gap,pace,room,back,beside]

func _lat_of(node: Node3D, u: float) -> float: var p: Dictionary = _pose(u); return (node.global_position-Vector3(p.position)).dot(p.right)
func _player_lat(truck: Node3D, at: Dictionary) -> float: return float(truck.lateral_m)*float(at.dir) if int(truck.road_id)==int(at.road) else _lat_of(truck,mine)

## Bumping into each other: the lighter one is pushed aside, both lose a little.
func _touch(c: Dictionary, size: Vector2, truck: Node3D, speed: float) -> void:
	var gap: float = float(c.u)-mine; var long: float = (float(truck.get_vehicle_length())+size.y)*0.5
	if absf(gap)>long+0.6 or state in ["wait","done"]: return
	var at: Dictionary = _spot(float(c.u)); var wide: float = (float(truck.get_vehicle_width())+size.x)*0.5; var side: float = float(c.lat)-_player_lat(truck,at)
	if int(at.road)!=int(truck.road_id) or absf(side)>=wide: return
	if absf(gap)>long-1.3:
		if gap>0.0: truck.speed_mps = signf(float(truck.speed_mps))*minf(speed,float(c.pace)); c.u = maxf(float(c.u),mine+long)
		else: c.pace = minf(float(c.pace),speed); c.u = minf(float(c.u),mine-long)
	else: c.lat = float(c.lat)+signf(side if side!=0.0 else 1.0)*(wide-absf(side)+0.1)
	if _bump<=0.0 and absf(speed-float(c.pace))>1.2 or _bump<=0.0 and absf(gap)<long-1.3: _bump = 1.2; truck.damage = minf(100.0,float(truck.damage)+0.5); news.append({"text":"","sound":"hit_heavy"})

func _show(c: Dictionary, delta: float, truck: Node3D, blink: int, want: float) -> void:
	var u: float = float(c.u); var near: bool = absf(u-mine)<SEEN and u<total+150.0 and (int(c.done)==0 or float(c.pace)>0.5)
	if near:
		var p: Dictionary = _pose(u); var spot: Vector3 = Vector3(p.position)+Vector3(p.right)*float(c.lat); var face: Vector3 = p.forward
		# Round a corner from one road into the next on a bow, not with a jump.
		for leg: Dictionary in _legs:
			if float(leg.at)<1.0 or absf(u-float(leg.at))>11.0: continue
			var a: Dictionary = _pose(float(leg.at)-11.0); var b: Dictionary = _pose(float(leg.at)+11.0); var t: float = (u-float(leg.at)+11.0)/22.0
			var p0: Vector3 = Vector3(a.position)+Vector3(a.right)*float(c.lat); var p2: Vector3 = Vector3(b.position)+Vector3(b.right)*float(c.lat); var p1: Vector3 = (p0+Vector3(a.forward)*11.0+p2-Vector3(b.forward)*11.0)*0.5
			spot = p0.lerp(p1,t).lerp(p1.lerp(p2,t),t); var go: Vector3 = p1.lerp(p2,t)-p0.lerp(p1,t); face = go.normalized() if go.length()>0.1 else face
		near = spot.distance_to(truck.global_position)<SEEN+40.0
		if near:
			if c.node==null: c.node = _build(c)
			var node: Node3D = c.node; node.position = spot; node.basis = Basis.looking_at(face,Vector3.UP)
			for w: Variant in node.get_meta("wheels",[]):
				var wheel: Node3D = (w[0] if w is Array else w) as Node3D
				if is_instance_valid(wheel): wheel.rotate_object_local(Vector3.RIGHT,-float(c.pace)*delta/0.42)
			Fleet_.shine(node,RealModels.dark,want<float(c.pace)-1.0 or float(c.pace)<0.2,blink)
	if c.node!=null:
		c.node.visible = near
		# Only the next one in front wears its name, else the names lie on each other.
		(c.node.get_node("Name") as Label3D).visible = str(c.name)==_next

func _build(c: Dictionary) -> Node3D:
	var node: Node3D = _fleet.build(str(c.kind),int(c.colour)); add_child(node)
	var tag := Label3D.new(); tag.name = "Name"; tag.text = MenuKit.t(str(c.name)); tag.font_size = 56; tag.outline_size = 14; tag.pixel_size = 0.011; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.modulate = Color("#ffd27a"); tag.position = Vector3.UP*4.1; tag.visibility_range_end = 120.0; node.add_child(tag)
	return node
