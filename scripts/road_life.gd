class_name RoadLife
extends Node3D
## People and animals at the road, a few near the truck and none elsewhere: they stand and talk, walk along the road, cross it,
## animals graze beside it and now and then a herd goes over. The looks are in figures.gd, the places in hamlets.gd.
## Nobody is ever run over: people only go when there is time, run when a vehicle comes too fast, and step aside in the end.
## Animals wait at the edge for fast vehicles, run from the horn and always get away: a careless
## driver pays a small fine and gets a dent, nothing worse is shown.

const BUSY: Dictionary = {"house":3,"market":3,"school":3,"hotel":2,"camp":2,"farm":2,"dairy":2,"village_store":2,"city_store":2,"pump":1,"clinic":2}
## Who lives in each region: seven figures, so that their pictures stay small in memory.
const FOLK: Array = [["old_man","woman_village","man_turban","woman_salwar","tea_seller","farmer","sadhu"],["man_turban","woman_village","old_man","farmer","man_dhoti"],["man_young","woman_young","woman_salwar","man_driver","guard","man_kurta","woman_sari"],
	["farmer","woman_village","old_woman","man_kurta","sadhu","tea_seller","man_dhoti"],["man_turban","woman_salwar","man_young","old_man","guard","tea_seller","woman_young"],["farmer","woman_village","old_man","old_woman","man_kurta","woman_sari","tea_seller"],
	["man_dhoti","woman_sari","old_woman","man_young","tea_seller","woman_salwar","man_driver"],["man_turban","woman_village","farmer","old_man","sadhu","man_kurta","woman_salwar"],["worker_orange","worker_yellow","guard","man_driver","man_young","woman_salwar","tea_seller"],
	["man_dhoti","woman_sari","woman_village","old_woman","farmer","tea_seller","man_kurta"]]
## Which animals cross in each region, which ones graze, and which small ones sit in the settlements.
const CROSS: Array = [["cow_white","yak","sheep"],["camel","goat_spotted"],["cow_white","cow_brown"],["cow_brown","calf"],["yak","sheep"],["cow_white","cow_dairy","goat_spotted"],["cow_brown","goat_spotted"],["donkey","goat_spotted"],["cow_white","goat_spotted"],["cow_white","elephant"]]
const GRAZE: Array = [["yak","sheep"],["camel"],[],["cow_brown"],["yak","sheep"],["cow_dairy","cow_white","goat_spotted"],["cow_brown","goat_spotted"],["donkey","goat_spotted"],[],["cow_white","elephant"]]
const SMALL: Array = [["hen","monkey"],[],["dog_sitting","crow"],["hen","monkey"],["dog_sitting"],["hen","dog_sitting"],["crow","dog_sitting"],["dog_sitting"],["crow","dog_sitting"],["hen","monkey"]]
const HAMLET: int = 100000 # ids of settlements begin here, those of stops are small
const STREET: int = 200000 # footpaths of the towns, in pieces of 60 m
const FIELD: int = 300000 # grazing herds beside the road
const REACH: float = 120.0 # m, people further away are not there
const EVERY := Vector2(650.0,1300.0) # m of driving between two crossings
const WALK: float = 0.95
const RUN: float = 4.2
const PACE: float = 1.25 # people
const HURRY: float = 3.6

var events: Array[Dictionary] = [] # {"kind":"animal","fine"} or {"kind":"thanks"} for the game to tell, charge or pay
var on_road: Array = [] # people and animals on the paving, for the traffic (MountainTraffic.still)
var share: float = 1.0 # automatic graphics leaves people out first
var _world: Node
var _people: Dictionary = {} # place id -> [[node, 0, number, how it lives], ...]
var _herd: Array[Dictionary] = [] # node, s, lat, to, wait, mood, half
var _road: int = 0
var _left: float = 500.0 # m until the next crossing
var _was: Vector2 = Vector2.ZERO
var _was_s: float = 0.0
var _look: float = 0.0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()

func setup(world: Node) -> void:
	_world = world; clear()
	for file: String in files(): _scene(file)

## The next region: its people and animals are read one at a time while the truck is in the tunnel.
func move_over(world: Node) -> void: _world = world; clear(); Figures.forget(files())

func files() -> Array[String]:
	var out: Array[String] = []; var id: int = int(_world.region_id)
	for list: Array in [FOLK[id],CROSS[id],GRAZE[id],SMALL[id]]: for one: String in list: if not out.has(one): out.append(one)
	return out

func clear() -> void:
	for id: int in _people.keys(): _send_home(id)
	_drop_herd(); events.clear(); on_road.clear(); _left = _rng.randf_range(350.0,800.0); _road = -1

func _scene(file: String) -> Array: return Figures.look(file)
func _make(file: String, reach: float = REACH) -> MeshInstance3D:
	var light: bool = RealismKit.detail==RealismKit.COLOUR # the lowest level
	var node: MeshInstance3D = Figures.make(file,reach*(0.75 if light else 1.0),0.32 if light else 0.7)
	if node!=null: add_child(node)
	return node

## busy_place = the stop where the truck loads now; its workers are drawn by DockView.
func step(delta: float, truck: Node3D, traffic: Node, busy_place: Dictionary = {}) -> void:
	if int(truck.road_id)!=_road:
		for id: int in _people.keys(): _send_home(id)
		_road = int(truck.road_id); _drop_herd(); _was = Vector2(truck.position.x,truck.position.z); _look = 0.0
	var here := Vector2(truck.position.x,truck.position.z); on_road.clear(); _clock += delta
	_left -= minf(30.0,here.distance_to(_was)); _was = here
	_was_s = float(truck.distance_m); _look -= delta
	if _look<=0.0: _look = 0.5; _meet_people(truck,busy_place)
	var road: Node = _world.road(_road)
	for id: int in _people: for one: Array in _people[id]: _live(one[0],one[3],delta,road,truck,traffic)
	if _herd.is_empty():
		if _left<=0.0 and absf(float(truck.speed_mps))>4.0: _start_crossing(truck)
	else: _step_herd(delta,truck,traffic)

# ---------------------------------------------------------------- who is there

func _meet_people(truck: Node3D, busy_place: Dictionary) -> void:
	var near: Dictionary = {}; var s: float = float(truck.distance_m); var road: Node = _world.road(_road)
	for p: Dictionary in _world.map.place_on(_road):
		if absf(float(p.s)-s)<REACH+20.0 and BUSY.has(p.kind) and not (not busy_place.is_empty() and int(busy_place.road)==_road and absf(float(busy_place.s)-float(p.s))<2.0): near[int(p.id)] = p
	var set_up: Array = road.hamlets()
	for n in set_up.size(): if absf(float(set_up[n].s)-s)<REACH+10.0: near[HAMLET+n] = set_up[n]
	for n in range(maxi(0,int((s-85.0)/60.0)),int((s+85.0)/60.0)+1): if _footpath(road,float(n)*60.0+30.0): near[STREET+n] = {"s":float(n)*60.0+30.0}
	for n in range(maxi(0,int((s-130.0)/210.0)),int((s+130.0)/210.0)+1): near[FIELD+n] = {"s":float(n)*210.0+40.0+float(hash([_road,n])%120)}
	for id: int in _people.keys(): if not near.has(id): _send_home(id)
	for id: int in near:
		if _people.has(id): continue
		if id<STREET and _people.keys().filter(func(k: int) -> bool: return k<STREET).size()>=2: continue
		_people[id] = []
		if id>=FIELD: _graze(id,near[id],road)
		elif id>=STREET: _street(id,near[id],road)
		elif id>=HAMLET: _hamlet(id,near[id],road)
		else: _stop(id,near[id],road)
		return # one group at a time, so that no frame has to make them all

static func _footpath(road: Node, s: float) -> bool:
	if s>float(road.total_length)-30.0: return false
	for side: float in [-1.0,1.0]: var strip: Variant = road.roadside.strip_at(int(s/5.0),side); if strip!=null and strip.walk: return true
	return false

func _who(id: int, n: int) -> String: var list: Array = FOLK[int(_world.region_id)]; return list[posmod(id*3+n*2+_road*5,list.size())]

func _add(id: int, file: String, life: Dictionary) -> bool:
	var node: MeshInstance3D = _make(file)
	if node==null: return false
	life.step = _rng.randf()*TAU; life.walk = 0.0; _people[id].append([node,0,(_people[id] as Array).size(),life]); return true

func _stop(id: int, p: Dictionary, road: Node) -> void:
	for n in roundi(float(BUSY[p.kind])*share):
		var s: float = float(p.s)+[-6.5,7.5,3.0][n]; var pose: Dictionary = road.pose(s)
		var at: Vector3 = pose.position+pose.right*float(p.side)*(float(pose.width)*0.5+4.7-0.5*float(n%2)); var to: Vector3 = -pose.right*float(p.side)
		_add(id,_who(id,n),{"mood":"stand","at":at,"yaw":atan2(to.x,to.z)+_rng.randf_range(-0.6,0.6),"talk":false})

## Pairs that talk, somebody on the way along the road, somebody who wants to cross, and the small animals.
func _hamlet(id: int, h: Dictionary, road: Node) -> void:
	var spots: Array = Hamlets.people(road,h); var n: int = 0
	for spot: Dictionary in spots.slice(0,maxi(1,roundi(float(spots.size())*share))):
		var along: Vector3 = Vector3(spot.to).cross(Vector3.UP).normalized(); var turn: float = _rng.randf_range(-0.5,0.5); var pair: bool = n%2==0
		var a: Vector3 = spot.at; var b: Vector3 = a+(along*cos(turn)+Vector3(spot.to)*sin(turn))*0.95; b.y = _world.land.height(b.x,b.z)-0.02; var look: Vector3 = (b-a).normalized() if pair else Vector3(spot.to)
		_add(id,_who(id,n),{"mood":"stand","at":a,"yaw":atan2(look.x,look.z),"talk":pair}); n += 1
		if pair and absf(b.y-a.y)<0.4: _add(id,_who(id,n+2),{"mood":"stand","at":b,"yaw":atan2(-look.x,-look.z),"talk":true}); n += 1
	var s: float = float(h.s)
	for side: float in [-1.0,1.0]:
		if share<0.5 and side>0.0: break
		_walker(id,n,road,s,side,30.0); n += 1
	_crosser(id,n,road,s+ZEBRA,-1.0 if id%2==0 else 1.0); n += 1
	if share>0.7: _crosser(id,n,road,s+ZEBRA+1.1,1.0 if id%2==0 else -1.0)
	var small: Array = SMALL[int(_world.region_id)]
	for k in (0 if small.is_empty() else roundi(4.0*share)):
		var file: String = small[k%small.size()]; var at_s: float = s-9.0+float(k)*6.3+_rng.randf()*2.0; var side: float = -1.0 if k%3==0 else 1.0; var lat: float = side*(road._half_at(at_s)+minf(_reach(road,at_s,side)-0.5,3.2))
		if absf(lat)<road._half_at(at_s)+0.8: continue
		_add(id,file,{"mood":"small","at":_ground(road,at_s,lat),"yaw":_rng.randf()*TAU,"talk":false})

const ZEBRA: float = 2.0 # m behind the middle of a settlement: mountain_world.gd paints the stripes there

func _street(id: int, p: Dictionary, road: Node) -> void:
	for n in maxi(1,roundi(4.0*share)):
		var side: float = -1.0 if n%2==0 else 1.0
		if road.roadside.strip_at(int(float(p.s)/5.0),side)!=null: _walker(id,n,road,float(p.s)+_rng.randf_range(-20.0,20.0),side,38.0)
	# On the painted crossings of the main street, and here and there anywhere.
	var paint: float = roundf(float(p.s)/400.0)*400.0+2.5
	if _road==0 and absf(paint-float(p.s))<30.0: _crosser(id,7,road,paint-0.6,1.0); _crosser(id,8,road,paint+0.6,-1.0)
	elif id%4==0: _crosser(id,7,road,float(p.s),1.0)

## A few animals in the grass, well away from the road.
func _graze(id: int, p: Dictionary, road: Node) -> void:
	var list: Array = GRAZE[int(_world.region_id)]; var s: float = float(p.s); var side: float = -1.0 if hash([id,_road])%2==0 else 1.0
	if list.is_empty() or share<0.3 or s<30.0 or s>road.drawn_length()-40.0 or road.near_hamlet(s) or road.near_cliff(s) or road._is_bridge(s) or road._is_tunnel(s) or not road.mouth_near(s,60.0).is_empty(): return
	for place: Dictionary in _world.map.place_on(_road): if absf(float(place.s)-s)<55.0: return
	var file: String = list[posmod(hash([id,_road,3]),list.size())]; var big: bool = file in ["elephant","camel"]
	for n in (1+hash([id,1])%2 if big else 2+hash([id,1])%3):
		var at: Vector3 = road._point(s+float(n)*4.5-5.0,side*(road._half_at(s)+15.0+float(hash([id,n,2])%9))); var level: float = at.y; at.y = _world.land.height(at.x,at.z)
		var slope: float = maxf(absf(_world.land.height(at.x+1.5,at.z)-at.y),absf(_world.land.height(at.x,at.z+1.5)-at.y))
		if slope>0.75 or absf(at.y-level)>9.0 or road._in_water(at,1.5) or not _off_roads(at): continue
		_add(id,file,{"mood":"graze","at":at-Vector3.UP*(0.03+slope*0.25),"yaw":_rng.randf()*TAU,"talk":false})

## Not on another road or right beside it.
func _off_roads(at: Vector3) -> bool:
	var land: RegionLand = _world.land; var road: Node = _world.road(_road); var own: int = 0
	if not land.is_road_cell(int((at.x-land.x0)/RegionLand.CELL),int((at.z-land.z0)/RegionLand.CELL)): return true
	var line: PackedVector3Array = road._positions; var near: int = int(float(_was_s)/5.0)
	for i in range(maxi(0,near-40),mini(line.size(),near+40),3): if Vector2(line[i].x-at.x,line[i].z-at.z).length()<32.0: own += 1
	return own>0 # the cell belongs to this road's own strip

func _reach(road: Node, s: float, side: float) -> float: return road.roadside.reach_at(clampi(int(s/5.0),0,road._positions.size()-2),side)
func _ground(road: Node, s: float, lat: float) -> Vector3: return road._point(s,lat,float(road.roadside.ground(s,lat).h))

func _walker(id: int, n: int, road: Node, s: float, side: float, far: float) -> void:
	if _reach(road,s,side)<1.3: return
	var out: float = minf(_reach(road,s,side)-0.55,2.5)-_rng.randf()*0.5
	_add(id,_who(id,n),{"mood":"along","s":s+_rng.randf_range(-far,far)*0.7,"side":side,"out":out,"dir":1.0 if _rng.randf()<0.5 else -1.0,"from":s-far,"to":s+far,"pace":PACE*_rng.randf_range(0.8,1.1),"talk":false,"off":0.0})

func _crosser(id: int, n: int, road: Node, s: float, side: float) -> void:
	if road.near_cliff(s) or road.in_junction(s): return
	_add(id,_who(id,n),{"mood":"wait","s":s,"side":side,"lat":side*_kerb(road,s,side),"wait":_rng.randf_range(0.5,4.0),"pace":PACE*_rng.randf_range(0.95,1.15),"talk":false,"thanks":false,"late":0.0})
func _kerb(road: Node, s: float, side: float) -> float: return road._half_at(s)+minf(_reach(road,s,side)-0.3,1.1)

func _send_home(id: int) -> void:
	for one: Array in _people[id]: if is_instance_valid(one[0]): one[0].queue_free()
	_people.erase(id)

# ---------------------------------------------------------------- how they live

func _live(node: MeshInstance3D, p: Dictionary, delta: float, road: Node, truck: Node3D, traffic: Node) -> void:
	var far: float = node.position.distance_to(truck.global_position) if node.position!=Vector3.ZERO else 0.0
	match str(p.mood):
		"stand","small","graze":
			if node.position==Vector3.ZERO: node.position = p.at; node.rotation.y = p.yaw
			if far>70.0: return
			p.step += delta*(1.6 if p.talk else 0.8)
			if p.mood=="stand": Figures.pose(node,p.step,0.0,1.0 if p.talk else 0.0)
			elif p.mood=="graze": Figures.pose(node,0.0,0.0,0.0,clampf(0.5+0.9*sin(float(p.step)*0.22+float(p.yaw)),0.0,1.0))
			else: Figures.pose(node,p.step,0.0,0.0,maxf(0.0,sin(float(p.step)*2.6+float(p.yaw))))
			# Nobody stays where a truck comes across the yard.
			if p.mood!="graze" and _touches(truck,node.position,0.9): node.position = _aside(truck,node.position,delta); p.at = node.position
		"along":
			var near_truck: bool = far<16.0 and int(truck.road_id)==_road
			p.s += float(p.dir)*float(p.pace)*delta
			if p.s>float(p.to) or p.s<float(p.from) or _reach(road,float(p.s)+float(p.dir)*4.0,p.side)<1.2 or float(p.s)<12.0 or float(p.s)>float(road.total_length)-12.0: p.dir = -float(p.dir); p.s += float(p.dir)*float(p.pace)*delta*2.0
			p.off = move_toward(float(p.off),1.0 if near_truck and _touches(truck,node.position,1.6) else 0.0,(5.0 if near_truck else 1.0)*delta)
			var s: float = clampf(float(p.s),0.0,float(road.total_length)); var reach: float = maxf(0.9,_reach(road,s,p.side)); var lat: float = float(p.side)*(road._half_at(s)+minf(float(p.out),reach-0.4)+float(p.off)*2.2)
			var at: Vector3 = _ground(road,s,lat)
			if near_truck and _touches(truck,at,0.25): at = _aside(truck,node.position,delta); at.y = node.position.y
			node.position = at; _face(node,Vector3(road.pose(s).forward)*float(p.dir),delta); p.step += float(p.pace)*delta*4.4; Figures.pose(node,p.step,1.0)
		_: _cross(node,p,delta,road,truck,traffic)

func _cross(node: MeshInstance3D, p: Dictionary, delta: float, road: Node, truck: Node3D, traffic: Node) -> void:
	var s: float = float(p.s); var half: float = road._half_at(s); var goal: float = -float(p.side)*_kerb(road,s,-float(p.side)); var right: Vector3 = road.pose(s).right
	var gap: float = s-float(truck.distance_m); var v: float = float(truck.speed_mps)*cos(float(truck.heading_error)); var here: bool = int(truck.road_id)==_road
	var comes: float = gap/v if absf(v)>0.5 and gap*v>0.0 else 1.0e9 # seconds until the truck is there
	match str(p.mood):
		"wait":
			p.wait -= delta; var need: float = (absf(goal)+absf(float(p.lat)))/float(p.pace)+1.5
			# Somebody who stops for them is thanked; otherwise they want to be over before anything comes.
			var stands: bool = here and absf(v)<=0.5 and absf(gap)<30.0
			var free: bool = (not here or comes>need or stands and absf(gap)>float(truck.get_vehicle_length())*0.5+1.2) and _quiet(traffic,s,need)
			if float(p.wait)<=0.0 and free: p.mood = "go"; p.thanks = stands and gap*cos(float(truck.heading_error))>0.0
			p.step += delta; Figures.pose(node,p.step,0.0); node.position = _ground(road,s,p.lat); _face(node,-right*float(p.side),delta)
		"go","run":
			if p.mood=="go" and here and comes<(absf(goal-float(p.lat)))/float(p.pace)+0.6: p.mood = "run"
			var pace: float = HURRY if p.mood=="run" else float(p.pace); p.lat = move_toward(float(p.lat),goal,pace*delta); p.step += pace*delta*(4.4 if p.mood=="go" else 3.0)
			var at: Vector3 = _ground(road,s,p.lat)
			if here and absf(gap)<30.0 and _touches(truck,at,0.35):
				# The last way out: back or forward, whichever is nearer, out of the truck's way at once.
				var mine: float = float(truck.lateral_m); var away: float = signf(float(p.lat)-mine) if float(p.lat)!=mine else signf(goal)
				for k in 12:
					p.lat = float(p.lat)+away*0.35; at = _ground(road,s,p.lat)
					if not _touches(truck,at,0.35): break
				if away!=signf(goal): p.side = -float(p.side); goal = -goal
			node.position = at; _face(node,right*signf(goal-float(p.lat)) if absf(goal-float(p.lat))>0.05 else right*signf(goal),delta); Figures.pose(node,p.step,1.0)
			if absf(float(p.lat))<half+0.2: on_road.append({"road":_road,"s":s,"lane":float(p.lat),"length":1.2,"width":0.9,"wall":false,"dir":0})
			if absf(float(p.lat)-goal)<0.05:
				p.side = -float(p.side); p.mood = "wait"; p.wait = _rng.randf_range(6.0,16.0)
				if bool(p.thanks): p.thanks = false; events.append({"kind":"thanks"})

static func _face(node: Node3D, to: Vector3, delta: float) -> void: node.rotation.y = lerp_angle(node.rotation.y,atan2(to.x,to.z),1.0-exp(-6.0*delta))

## No vehicle of the traffic is there within these seconds.
func _quiet(traffic: Node, s: float, need: float) -> bool:
	if traffic==null: return true
	for i in traffic.actors.size():
		if int(traffic.roads[i])!=_road or not traffic.actors[i].visible: continue
		var gap: float = (s-float(traffic.positions[i]))*float(traffic.directions[i]); var v: float = float(traffic.speeds[i])
		if absf(gap)<float(traffic.lengths[i])*0.5+1.2 or gap>0.0 and v>0.4 and gap<v*need+5.0 or gap>0.0 and v<=0.4 and gap<7.0: return false
	return true

func _aside(truck: Node3D, at: Vector3, _delta: float) -> Vector3:
	var own: Vector3 = truck.global_transform.affine_inverse()*at; var side: float = 1.0 if own.x>=0.0 else -1.0
	var out: Vector3 = truck.global_transform*Vector3(side*(float(truck.get_vehicle_width())*0.5+1.3),own.y,own.z); return Vector3(out.x,at.y,out.z)

func _drop_herd() -> void:
	for a: Dictionary in _herd: if is_instance_valid(a.node): a.node.queue_free()
	_herd.clear()

## Looks ahead for a place where one side of the road is open; animals come from there.
func _start_crossing(truck: Node3D) -> void:
	_left = 60.0 # looks again a little later when nothing fits here
	var road: Node = _world.road(_road); var way: float = signf(float(truck.speed_mps)*cos(float(truck.heading_error))); var names: Array = CROSS[int(_world.region_id)]
	for ahead in range(100,215,8):
		var s: float = float(truck.distance_m)+way*float(ahead)
		if s<60.0 or s>float(road.total_length)-60.0 or road.in_junction(s) or not road.bridge_info(s).is_empty() or not road.turning_bay_info(s).is_empty() or road.near_cliff(s): continue
		var half: float = float(road.pose(s).width)*0.5; var free: Vector2 = road.edge_limits(s)
		var side: float = 1.0 if free.y>half+1.6 else (-1.0 if -free.x>half+1.6 else 0.0)
		if side==0.0: continue
		var file: String = names[_rng.randi_range(0,names.size()-1)]; var large: bool = file in ["elephant","camel"]
		for n in (_rng.randi_range(1,2) if large else _rng.randi_range(3,5) if file in ["goat_spotted","sheep"] else _rng.randi_range(1,3)):
			var node: MeshInstance3D = _make(file,200.0)
			if node==null: return
			var long: float = float(Figures.ANIMALS[file][2])
			_herd.append({"node":node,"file":file,"s":s+float(n)*(1.3+long*1.6)*way,"lat":side*(half+1.1+minf(0.6,long*0.4)+0.3*float(n%2)),"to":-side*(half-0.5),"wait":float(n)*1.3,"mood":"wait","half":half,"told":false,"step":_rng.randf()*TAU,"way":1.0 if n%2==0 else -1.0})
		_left = _rng.randf_range(EVERY.x,EVERY.y); return

## The horn: everybody on the road hurries, and who waits steps back.
func horn(truck: Node3D) -> void:
	for a: Dictionary in _herd:
		if a.mood=="walk" and absf(float(a.s)-float(truck.distance_m))<60.0: a.mood = "run"
	for id: int in _people:
		for one: Array in _people[id]:
			var p: Dictionary = one[3]
			if not p.has("lat") or absf(float(p.s)-float(truck.distance_m))>50.0: continue
			if p.mood=="go": p.mood = "run"; p.thanks = false
			elif p.mood=="wait": p.wait = maxf(float(p.wait),5.0)

func _step_herd(delta: float, truck: Node3D, traffic: Node) -> void:
	var road: Node = _world.road(_road); var gone: int = 0
	for a: Dictionary in _herd:
		var gap: float = absf(float(a.s)-float(truck.distance_m)); var speed: float = absf(float(truck.speed_mps)); var pace: float = 0.0
		if gap>240.0: gone += 1
		match str(a.mood):
			"wait":
				# Sets off when the truck can still stop comfortably, and not in front of others.
				if gap<95.0 and gap>speed*speed/5.0+speed*1.2+6.0 and _clear(traffic,a): a.wait -= delta
				elif gap<20.0 and speed<1.0: a.wait -= delta
				if float(a.wait)<=0.0: a.mood = "walk"
			"walk","run":
				pace = RUN if a.mood=="run" else WALK
				a.lat = move_toward(float(a.lat),float(a.to),pace*delta)
				if absf(float(a.lat)-float(a.to))<0.02: a.mood = "away"
				elif gap<speed*0.9+3.5 and speed>2.0: a.mood = "run"
			"away": pace = 0.5; a.s = float(a.s)+0.5*delta*float(a.way)
		var pose: Dictionary = road.pose(clampf(float(a.s),0.0,float(road.total_length)))
		var node: MeshInstance3D = a.node; node.position = _ground(road,clampf(float(a.s),0.0,float(road.total_length)),float(a.lat))
		var look: Vector3 = pose.right*signf(float(a.to)-float(a.lat)) if a.mood in ["walk","run"] else pose.forward*float(a.way)
		node.rotation.y = lerp_angle(node.rotation.y,atan2(look.x,look.z),1.0-exp(-5.0*delta))
		a.step = float(a.step)+pace*delta*TAU/float(Figures.ANIMALS[a.file][3])
		Figures.pose(node,a.step,0.0 if pace==0.0 else (1.25 if a.mood=="run" else 0.8),0.0,clampf(0.5+sin(_clock*0.4+float(a.s)),0.0,1.0)*float(Figures.ANIMALS[a.file][4]) if pace==0.0 else 0.0)
		if a.mood in ["walk","run"] and absf(float(a.lat))<float(a.half): on_road.append({"road":_road,"s":a.s,"lane":a.lat,"length":1.6,"width":2.0,"wall":false,"dir":0})
		if a.mood!="wait" and not a.told and _touches(truck,node.position): _hit(a,truck)
	if gone==_herd.size(): _drop_herd()

func _clear(traffic: Node, a: Dictionary) -> bool:
	if traffic==null: return true
	for i in traffic.actors.size():
		if traffic.actors[i].visible and traffic.actors[i].position.distance_to(a.node.position)<38.0 and absf(float(traffic.speeds[i]))>2.0: return false
	return true

func _touches(truck: Node3D, at: Vector3, more: float = 0.35) -> bool:
	var own: Vector3 = truck.global_transform.affine_inverse()*at
	return absf(own.x)<float(truck.get_vehicle_width())*0.5+more and absf(own.z)<float(truck.get_vehicle_length())*0.5+more+0.35 and absf(own.y)<2.5

func _hit(a: Dictionary, truck: Node3D) -> void:
	a.told = true; a.mood = "run"
	var speed: float = absf(float(truck.speed_mps))
	if speed<1.2: return
	truck.apply_collision_impulse(Vector2(-signf(float(truck.speed_mps)*cos(float(truck.heading_error)))*minf(speed*0.35,2.5),0.0),Vector2.ZERO,speed,0.02*float(truck.get_gross_mass_kg())*speed)
	events.append({"kind":"animal","fine":60})
