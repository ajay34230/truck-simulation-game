extends Node3D
class_name MountainTraffic
## Bounded traffic pool on the road network. Every vehicle has a road and metres along it. Vehicles
## keep left, follow, overtake, queue at narrow bridges, stop at signals, give way at junctions,
## turn off, and move over for the horn. Contact with the truck is a two-body impulse.
## docs/TRAFFIC.md describes the rules.
const Fleet = preload("res://scripts/traffic_fleet.gd")
const POOL: int = 20
const BUSY: Array[int] = [0,8,14,20] # city, by the player's traffic setting
const LIGHT: Array[int] = [0,3,6,9] # everywhere else
const LOWEST: float = 0.7 # share of these on the lowest graphics level, still more than the 5, 9, 12 and 1, 2, 4 of before
const MOODS: Array = [[0.35,0.16],[0.75,0.22],[1.1,0.27],[1.45,0.20],[1.8,0.15]] # [share of the usual number, how often]: from a nearly empty stretch to a busy one, 1.1 on average
const MOOD_LASTS := Vector2(260.0,900.0) # metres of driving
const VISIBLE: float = 420.0

var world: Node
var fleet := Fleet.new()
var rules := TrafficRules.new()
var actors: Array[Node3D] = []
var positions: Array[float] = []
var cooldown: Array[float] = []
var speeds: Array[float] = []
var directions: Array[int] = []
var lanes: Array[float] = []
var lane_rates: Array[float] = []
var roads: Array[int] = []
var kinds: Array[String] = []
var colours: Array[int] = []
var lengths: Array[float] = []
var widths: Array[float] = []
var masses: Array[float] = []
var struck: Array[Dictionary] = [] # {} or a vehicle that was hit: slides, turns, falls, and gets going again later
var _touching: Array[float] = [] # s since the truck touched it: pushing on is not a new crash
var cruise: Array[float] = []
var give_way: Array[float] = [] # seconds left of moving over for the horn
var passing: Array[bool] = []
var braking: Array[bool] = []
var corner_way: Array[int] = [] # indicator while it goes round a corner
var turning: Array[Dictionary] = [] # the mouth this vehicle will turn into, {} = straight on
var asked: Array[float] = [] # metres of the last mouth it decided about
var waiting: Array[float] = [] # > 0: not on the road, seconds until the next try
var _blend: Array[float] = [] # 1 = on its road, less = on its way round a corner
var _from: Array[Transform3D] = []
var density: int = 2
var _level: int = 2 # graphics level, as step() gets it
var status: String = ""
var upcoming_bridge_status: String = ""
var bridge_locks: Dictionary = {}
var active_count: int = 0
var events: Array[Dictionary] = [] # {"kind","fine","text"}: main.gd shows them and takes the coins
## Automatic graphics lowers this share. The chosen density and the pay stay as they are.
var share: float = 1.0
## Metres from the truck's middle to its end in a direction of the road; a trailer makes it longer behind.
static func _reach(truck: Node, way: float) -> float: return float(truck.reach(way)) if truck.has_method("reach") else float(truck.get_vehicle_length())*0.5
var turn_asked: Dictionary = {} # the player wants to turn round: road, s, dir, lane, for (seconds)
var still: Array = [] # things standing on a road: road, s, lane, length, width, wall, dir
var clock: float = 0.0
var _full: int = -1
var mood: float = 1.0 # how busy this stretch is
var _mood_left: float = 500.0
var _mood_s: float = 0.0
var _convoy: Dictionary = {} # the vehicle that others follow closely: {"i","left"}
var _area: String = "open"
var _area_road: int = -1
var _most_kg: float = 1.0e9
var _rng := RandomNumberGenerator.new()
var _bridge_wait: Dictionary = {}
var _bridge_hold: Dictionary = {}
const SIGNAL_ARM: PackedScene=preload("res://assets/roadside/traffic_light_arm.glb")
const SIGNAL_POST: PackedScene=preload("res://assets/roadside/traffic_light.glb")
const BRIDGE_ROOM: float = 22.0 # m kept free in front of a narrow bridge, so that whoever comes over can move into its lane
var _signals: Array[Node3D] = []
var _signal_at: Vector2 = Vector2(-1,-1)
var _was_s: float = 0.0
var _was_road: int = -1
var _areas: Dictionary = {} # road: [area, lowest weight limit]

func setup(w: Node) -> void:
	world=w
	for actor: Node3D in actors:
		if is_instance_valid(actor): remove_child(actor); actor.queue_free()
	for post: Node3D in _signals: remove_child(post); post.queue_free()
	_signals.clear(); _signal_at=Vector2(-1,-1)
	for list: Array in [actors,positions,cooldown,speeds,directions,lanes,lane_rates,roads,kinds,colours,lengths,widths,masses,cruise,give_way,passing,braking,corner_way,turning,asked,waiting,_blend,_from]: list.clear()
	bridge_locks.clear(); _bridge_wait.clear(); _bridge_hold.clear()
	_area_road=-1; _areas.clear()
	_rng.seed=7919+int(world.get("region_id") if "region_id" in world else 0)*131
	fleet.region=int(world.get("region_id")) if "region_id" in world else -1
	for i in range(POOL):
		var actor:=Node3D.new()
		actor.name="Traffic%d"%i
		add_child(actor)
		actors.append(actor); positions.append(0.0); cooldown.append(0.0); speeds.append(0.0)
		directions.append(-1 if i%2==0 else 1); lanes.append(0.0); lane_rates.append(0.0)
		roads.append(0); kinds.append(""); colours.append(0); lengths.append(3.8); widths.append(1.65); masses.append(1450.0); struck.append({}); _touching.append(0.0); cruise.append(12.0)
		give_way.append(0.0); passing.append(false); braking.append(false); corner_way.append(0); turning.append({}); asked.append(-1.0); waiting.append(0.0); _blend.append(1.0); _from.append(Transform3D.IDENTITY)
		actor.visible=false
	fleet.warm()
	reset(0.0)

## The region changed inside a tunnel: vehicles in it stay where they are, seen from the other end.
func move_over(new_world: Node, from: int, to: int, mouth: float, new_mouth: float, turned: bool, move: Transform3D) -> void:
	world=new_world; fleet.region=int(new_world.get("region_id")) if "region_id" in new_world else -1; bridge_locks.clear(); _bridge_wait.clear(); _bridge_hold.clear(); turn_asked={}
	_areas.clear(); _area_road=-1; _signal_at=Vector2(-1,-1); _was_road=-1
	for i in range(active_count):
		if waiting[i]>0.0: continue
		if roads[i]!=from or positions[i]<mouth: _hide(i,0.5+0.4*float(i)); continue
		roads[i]=to; turning[i]={}; asked[i]=-1.0; _blend[i]=1.0
		positions[i]=new_mouth+(TunnelShape.LENGTH-(positions[i]-mouth) if turned else positions[i]-mouth)
		if turned: directions[i]=-directions[i]; lanes[i]=-lanes[i]; lane_rates[i]=-lane_rates[i]
		actors[i].global_transform=move*actors[i].global_transform
	_look_at_road(to)

# --- The road network ----------------------------------------------------------

func _road(id: int) -> Node:
	return world.call("road",id) if world.has_method("road") else world

func _length(id: int) -> float: return float(_road(id).total_length)

func _look_at_road(id: int) -> void:
	if id==_area_road: return
	_area_road=id
	if _areas.has(id): _area=_areas[id][0]; _most_kg=_areas[id][1]; return
	var w: Node=_road(id)
	var scenery: String=str(w.info.get("scenery","")) if "info" in w and w.info is Dictionary else ""
	_area=Fleet.area(int(w.get("region_id") if "region_id" in w else 0),scenery)
	_most_kg=1.0e9
	if id==0 and w.has_method("bridges"):
		for b: Dictionary in w.call("bridges"): _most_kg=minf(_most_kg,float(b.get("max_mass_kg",1.0e9)))
	_areas[id]=[_area,_most_kg]

func area() -> String: return _area

func speed_limit(id: int) -> float:
	_look_at_road(id)
	var w: Node=_road(id)
	return TrafficRules.limit(_area,str(w._region.surface) in ["asphalt","wet","concrete"] if "_region" in w else true)

func _bridge(s: float, road: int = 0) -> Dictionary:
	# Bridges with a weight limit and one lane exist only on the main road.
	if road==0 and is_instance_valid(world) and world.has_method("bridge_info"): return world.call("bridge_info",s)
	return {}

func _inside_bridge(s: float, b: Dictionary, margin: float = 0.0) -> bool:
	return not b.is_empty() and s>=float(b.get("start",0.0))-margin and s<=float(b.get("end",0.0))+margin

func _lane_at(s: float, direction: int, i: int = -1) -> float:
	var road: int=roads[i] if i>=0 else 0
	var wide: float=widths[i] if i>=0 else 1.65
	var w: Node=_road(road)
	var p: Dictionary=w.pose(clampf(s,0.0,float(w.total_length)))
	var b: Dictionary=_bridge(s,road)
	if bool(b.get("single_lane",true)) and _inside_bridge(s,b,1.0): return 0.0 # a bridge with two lanes is driven like any road
	if w.get("race_road") and float(p.width)>10.4: return float(-direction)*minf(float(p.width),13.5)*0.375 # two lanes each way: the slow one
	return float(-direction)*clampf(float(p.get("width",7.0))*0.5-0.90-(wide-1.65)*0.5,0.45,2.30)

func _mouths(road: int) -> Array:
	var w: Node=_road(road)
	return w.mouths if "mouths" in w else []

## Where this road ends on another one: [road, metres, side], or [] for a dead end.
func _end(road: int, tail: bool) -> Array:
	var w: Node=_road(road)
	if road==0 or not "info" in w: return []
	return w.info.end if tail else w.info.start

# --- Coming and going ------------------------------------------------------------

func reset(s: float, road: int = 0) -> void:
	bridge_locks.clear(); _bridge_wait.clear(); _bridge_hold.clear()
	_full=-1; mood=1.0; _mood_left=_rng.randf_range(300.0,600.0); _mood_s=s; _convoy={}; _was_road=-1; events.clear(); rules.reset()
	status=""
	upcoming_bridge_status=""
	_look_at_road(road)
	var gap: float=34.0 if _area=="city" else 58.0
	for i in range(actors.size()):
		directions[i]=-1 if i%2==0 else 1
		var candidate: float=s+135.0+float(i)*gap
		if directions[i]==1: candidate=s+65.0+float(i)*(gap+11.0)
		_put(i,road,candidate)

func _dress(i: int, kind: String, colour: int = 0) -> void:
	if kinds[i]==kind and colours[i]==colour and actors[i].get_child_count()>0: return
	for old: Node in actors[i].get_children(): actors[i].remove_child(old); old.queue_free()
	kinds[i]=kind; colours[i]=colour
	actors[i].add_child(fleet.build(kind,colour))
	var t: Dictionary=Fleet.TYPES[kind]
	lengths[i]=float(t.length); widths[i]=float(t.width); masses[i]=float(t.mass)

## A kind and colour that nobody on the road has right now.
func _dress_new(i: int) -> void:
	if not struck[i].is_empty(): kinds[i]="" # its rider may be off: build it anew
	var kind: String=""; var colour: int=0
	for k in 12:
		kind=Fleet.pick(_area,_rng.randf(),_most_kg); colour=_rng.randi_range(0,Fleet.colours(kind)-1)
		var twin: bool=false
		for j in range(actors.size()): twin=twin or j!=i and waiting[j]<=0.0 and kinds[j]==kind and colours[j]==colour
		if not twin: break
	_dress(i,kind,colour)

func _put(i: int, road: int, candidate: float) -> void:
	_look_at_road(road)
	_dress_new(i)
	roads[i]=road
	var length: float=_length(road)
	var s: float=clampf(candidate,0.0,length)
	positions[i]=_off_bridge(s,road,directions[i])
	lanes[i]=_lane_at(positions[i],directions[i],i)
	lane_rates[i]=0.0
	cruise[i]=float(Fleet.TYPES[kinds[i]].speed)*_rng.randf_range(0.92,1.08)*(0.78 if _area=="city" else 1.0)
	speeds[i]=cruise[i]
	struck[i]={}; _touching[i]=0.0
	cooldown[i]=0.0; give_way[i]=0.0; passing[i]=false; turning[i]={}; asked[i]=-1.0; waiting[i]=0.0; _blend[i]=1.0
	actors[i].visible=false

## Nobody starts on a narrow bridge or too close in front of it to stop.
func _off_bridge(s: float, road: int, dir: int) -> float:
	var b: Dictionary=_bridge(s,road)
	if b.is_empty() or not bool(b.get("single_lane",true)): return s
	var a: float=float(b.start); var z: float=float(b.end)
	if dir<0: return minf(z+70.0,_length(road)) if s>a-12.0 and s<z+70.0 else s
	return maxf(0.0,a-70.0) if s>a-70.0 and s<z+12.0 else s

func _hide(i: int, seconds: float) -> void:
	actors[i].visible=false; waiting[i]=seconds; speeds[i]=0.0

## A place out of sight on the truck's road: most vehicles come the other way or stand far
## ahead, some come up from behind.
func _bring(i: int, road: int, tr_s: float, way: int, truck: Node) -> void:
	var toward: bool=i%2==0
	directions[i]=-way if toward else way
	var behind: bool=not toward and i%4==1
	var at: float=tr_s+float(way)*(-190.0-_rng.randf()*40.0 if behind else VISIBLE+15.0+_rng.randf()*(90.0 if _area=="city" else 260.0))
	# Some come in a line: close behind the last one that is still out of sight.
	var first: int=int(_convoy.get("i",-1))
	if first>=0 and first!=i and not behind and waiting[first]<=0.0 and roads[first]==road and (positions[first]-tr_s)*float(way)>VISIBLE-20.0:
		directions[i]=directions[first]; at=positions[first]-float(directions[first])*(lengths[first]+_rng.randf_range(24.0,40.0))
		if (at-tr_s)*float(way)<VISIBLE-10.0: at=positions[first]+float(directions[first])*(lengths[first]+_rng.randf_range(24.0,40.0))
	var length: float=_length(road)
	if at<25.0 or at>length-25.0: _hide(i,1.0+_rng.randf()*2.0); return
	# The road may bend back: 435 m along it can be close by.
	if not behind and Vector3(_road(road).pose(at).position).distance_to(Vector3(_road(road).pose(tr_s).position))<330.0: _hide(i,0.7); return
	at=_off_bridge(at,road,directions[i])
	if behind and not _far_or_behind(Vector3(_road(road).pose(at).position)-Vector3(truck.global_position),truck): _hide(i,0.7); return
	for j in range(active_count):
		if j!=i and waiting[j]<=0.0 and roads[j]==road and directions[j]==directions[i] and absf(positions[j]-at)<28.0: _hide(i,0.8); return
	_put(i,road,at)
	if behind: return
	if first>=0 and int(_convoy.left)>1: _convoy={"i":i,"left":int(_convoy.left)-1}
	else: _convoy={"i":i,"left":_rng.randi_range(1,3)} if first<0 and _rng.randf()<0.35 else {}

## Far away or behind the truck. On a hairpin a vehicle that has gone by can still be in view.
func _unseen(car: Node3D, truck: Node) -> bool:
	var to: Vector3=car.global_position-Vector3(truck.global_position)
	return not car.visible or _far_or_behind(to,truck)

func _far_or_behind(to: Vector3, truck: Node) -> bool:
	return to.length()>190.0 or to.dot(-truck.global_basis.z)<-70.0

func _out_of_sight(i: int, truck: Node, road: int, tr_s: float) -> bool:
	if waiting[i]>0.0 or not actors[i].visible: return cooldown[i]<=0.0
	for thing: Dictionary in still:
		if bool(thing.wall) and int(thing.road)==roads[i] and speeds[i]<0.5 and actors[i].global_position.distance_to(truck.global_position)>220.0: return true
	if cooldown[i]>0.0: return false
	if roads[i]!=road: return actors[i].global_position.distance_to(truck.global_position)>170.0
	return (positions[i]-tr_s)*float(int(truck.travel_direction()))<-90.0 and _unseen(actors[i],truck)

## A chosen density counts at once at the start. Later vehicles go only when nobody can see
## them, and come only from out of sight.
func _keep_count(truck: Node, road: int, tr_s: float) -> void:
	_look_at_road(road)
	var full: int=mini(actors.size(),ceili(float((BUSY if _area=="city" else LIGHT)[clampi(density,0,3)])*(LOWEST if _level==0 else 1.0)))
	if _full<0: active_count=full
	_full=full
	_mood_left-=minf(absf(tr_s-_mood_s),40.0); _mood_s=tr_s
	if _mood_left<=0.0: _change_mood()
	var wanted: int=mini(actors.size(),ceili(float(full)*mood*share))
	for i in range(active_count-1,-1,-1):
		if active_count<=wanted: break
		if not _out_of_sight(i,truck,road,tr_s): continue
		active_count-=1
		_swap(i,active_count)
		actors[active_count].visible=false
	while active_count<wanted:
		_hide(active_count,0.05+0.4*float(wanted-active_count))
		active_count+=1

func _change_mood() -> void:
	var was: float=mood
	while mood==was:
		var go: float=_rng.randf()
		for m: Array in MOODS:
			mood=float(m[0]); go-=float(m[1])
			if go<=0.0: break
	_mood_left=_rng.randf_range(MOOD_LASTS.x,MOOD_LASTS.y)

func _swap(i: int, j: int) -> void:
	if i==j: return
	if int(_convoy.get("i",-1)) in [i,j]: _convoy={}
	for list: Array in [actors,positions,cooldown,speeds,directions,lanes,lane_rates,roads,kinds,colours,lengths,widths,masses,cruise,give_way,passing,braking,corner_way,turning,asked,waiting,_blend,_from,struck,_touching]:
		var kept: Variant=list[i]; list[i]=list[j]; list[j]=kept

# --- Narrow bridges ----------------------------------------------------------------

func _collect_bridge_locks(truck: Node, count: int, truck_on_branch: bool, dt: float) -> void:
	var bridges: Dictionary={}
	var tr_s: float=float(truck.distance_m)
	var truck_here: bool=int(truck.road_id)==0 if "road_id" in truck else true
	if truck_here:
		var player_bridge: Dictionary=_bridge(tr_s)
		if not player_bridge.is_empty(): bridges[int(player_bridge.id)]=player_bridge
	for i in range(count):
		if waiting[i]>0.0 or roads[i]!=0: continue
		var b: Dictionary=_bridge(positions[i])
		if not b.is_empty(): bridges[int(b.id)]=b
	var next_locks: Dictionary={}
	for id in bridges:
		var b: Dictionary=bridges[id]
		if not bool(b.get("single_lane",true)): continue
		var a: float=float(b.start)
		var z: float=float(b.end)
		var owner: int=0
		var crossing: bool=false
		# Vehicles already crossing keep the bridge. Occupancy extends to body ends.
		var tr_dir: int=int(truck.travel_direction())
		var half_truck: float=_reach(truck,-float(tr_dir))
		var player_crossing: bool=(tr_s>=a-half_truck and tr_s<=z+12.0) if tr_dir>0 else (tr_s>=a-12.0 and tr_s<=z+half_truck)
		if truck_here and not truck_on_branch and player_crossing: owner=tr_dir; crossing=true
		# Whoever stands on the boards goes first, before one who only comes near.
		for i in range(count):
			if owner==0 and waiting[i]<=0.0 and roads[i]==0 and _inside_bridge(positions[i],b): owner=directions[i]; crossing=true
		var queue: Dictionary={1:false,-1:false}
		for i in range(count):
			if waiting[i]>0.0 or roads[i]!=0: continue
			# A wide vehicle keeps the bridge until it has moved over into its lane.
			var past: float=(positions[i]-z) if directions[i]>0 else (a-positions[i])
			var over: bool=past>0.0 and past<BRIDGE_ROOM+lengths[i] and absf(lanes[i]-_lane_at(positions[i],directions[i],i))>0.25
			if (over or _inside_bridge(positions[i],b,9.0)) and owner==0: owner=directions[i]; crossing=true
			var gap: float=(a-positions[i]) if directions[i]>0 else (positions[i]-z)
			if gap>9.0 and gap<40.0: queue[directions[i]]=true
		var player_waits: bool=truck_here and not truck_on_branch and float(truck.get_gross_mass_kg())<=float(b.max_mass_kg)+0.1
		var player_gap: float=(a-tr_s if tr_dir>0 else tr_s-z)-half_truck
		if player_waits and not player_crossing and player_gap>=0.0 and player_gap<34.0: queue[tr_dir]=true
		# Taking turns: when the other side has waited long enough, nobody new drives on.
		var held: int=int(_bridge_hold.get(id,0))
		if crossing:
			_bridge_wait[id]=float(_bridge_wait.get(id,0.0))+dt if queue[-owner] else 0.0
			if float(_bridge_wait[id])>12.0: _bridge_hold[id]=owner
		else:
			if held!=0 and queue[-held]: owner=-held
			_bridge_hold.erase(id); _bridge_wait[id]=0.0
			if owner==0:
				var nearest: float=34.0
				if queue[tr_dir] and player_waits and player_gap>=0.0 and player_gap<nearest: nearest=player_gap; owner=tr_dir
				for i in range(count):
					if waiting[i]>0.0 or roads[i]!=0: continue
					var gap: float=(a-positions[i]) if directions[i]>0 else (positions[i]-z)
					if gap>=0.0 and gap<nearest: nearest=gap; owner=directions[i]
		# A race comes: whoever is on the boards drives off them, then the bridge belongs to the race until it is over it.
		var racing: int=_race_way(b)
		if racing!=0 and not (crossing and owner==-racing): owner=racing; _bridge_hold.erase(id); _bridge_wait[id]=0.0
		next_locks[id]=owner
	bridge_locks=next_locks

func _race_way(b: Dictionary) -> int:
	for thing: Dictionary in still:
		if not thing.has("race") or int(thing.road)!=0: continue
		var left: float=(float(b.end)-float(thing.s)) if float(thing.dir)>0.0 else (float(thing.s)-float(b.start))
		if left>-12.0 and left<200.0: return 1 if float(thing.dir)>0.0 else -1
	return 0

func _may_enter(id: int, direction: int) -> bool:
	var owner: int=int(bridge_locks.get(id,0))
	return (owner==0 or owner==direction) and int(_bridge_hold.get(id,0))!=direction

# --- How each vehicle drives ----------------------------------------------------------

func _speed_to_stop(gap: float, decel: float = 3.3) -> float:
	return sqrt(maxf(0.0,2.0*decel*gap))

func _clear(road: int, s: float, direction: int, reach: float, skip: int, truck: Node, both: bool = true) -> bool:
	# Nobody on this road comes towards s within reach. Used before turning and joining.
	for j in range(active_count):
		if j==skip or waiting[j]>0.0 or roads[j]!=road: continue
		if not both and directions[j]==direction: continue
		var gap: float=(s-positions[j])*float(directions[j])
		if gap>-9.0 and gap<reach: return false
	if int(truck.get("road_id") if "road_id" in truck else 0)==road:
		var way: int=int(truck.travel_direction())
		if both or way!=direction:
			var gap: float=(s-float(truck.distance_m))*float(way)
			if gap>-12.0 and gap<reach and (absf(float(truck.speed_mps))>0.6 or absf(gap)<14.0): return false
	return true

## The truck is put back on the road here: whoever stands close by drives on somewhere else.
func make_room(road: int, s: float, reach: float) -> void:
	for j in range(active_count):
		if waiting[j]<=0.0 and roads[j]==road and absf(positions[j]-s)<reach+lengths[j]*0.5: _hide(j,3.0)

## Room for the truck to swing into the lane of this direction at s. Whoever comes and can still
## stop does so for a few seconds after the truck asked.
func room_to_turn(road: int, s: float, direction: int, lane: float) -> bool:
	if float(turn_asked.get("for",0.0))<=1.0: turn_asked={"road":road,"s":s,"dir":direction,"lane":lane,"for":6.0}
	for j in range(active_count):
		if waiting[j]>0.0 or roads[j]!=road or not _overlap(j,lane,2.4,0.0): continue
		var gap: float=(s-positions[j])*float(directions[j]); var close: float=8.0+lengths[j]*0.5
		if absf(gap)<close or gap>0.0 and gap<close+speeds[j]*speeds[j]/7.0+speeds[j]*0.5: return false
	turn_asked={}
	return true

func _overlap(i: int, lane: float, wide: float, spare: float) -> bool:
	return absf(lanes[i]-lane)<(widths[i]+wide)*0.5+spare

## The slowest thing ahead in the same direction: {"gap","speed","lane","length"} or {}.
func _leader(i: int, truck: Node, truck_here: bool) -> Dictionary:
	var best: Dictionary={}; var near: float=95.0
	for j in range(active_count):
		if i==j or waiting[j]>0.0 or roads[j]!=roads[i] or directions[j]!=directions[i]: continue
		var gap: float=(positions[j]-positions[i])*float(directions[i])-(lengths[i]+lengths[j])*0.5
		# Whoever is behind waits, also when the two touch: its middle is behind the other's middle.
		if gap>-(lengths[i]+lengths[j])*0.5 and gap<near and _overlap(i,lanes[j],widths[j],0.25): near=gap; best={"gap":gap,"speed":speeds[j],"lane":lanes[j],"length":lengths[j],"width":widths[j]}
	for thing: Dictionary in still:
		if int(thing.road)!=roads[i]: continue
		var gap: float=(float(thing.s)-positions[i])*float(directions[i])-(lengths[i]+float(thing.length))*0.5
		if gap>-0.8 and gap<near and _overlap(i,float(thing.lane),float(thing.width),0.25): near=gap; best={"gap":gap,"speed":float(thing.get("speed",0.0))*float(thing.get("dir",1.0))*float(directions[i]),"lane":thing.lane,"length":thing.length,"width":thing.width,"thing":true,"wall":thing.wall}
	if float(turn_asked.get("for",0.0))>0.0 and int(turn_asked.road)==roads[i] and int(turn_asked.dir)==directions[i] and _overlap(i,float(turn_asked.lane),2.4,0.0):
		# The first one that can still stop lets the truck turn, the rest wait behind it.
		var gap: float=(float(turn_asked.s)-positions[i])*float(directions[i])-lengths[i]*0.5-9.0
		if gap>speeds[i]*speeds[i]/7.0 and gap<near or gap>-0.8 and speeds[i]<0.6: near=minf(near,gap); best={"gap":gap,"speed":0.0,"lane":turn_asked.lane,"length":9.0,"width":2.4,"thing":true,"wall":true}
	if truck_here:
		var tr_s: float=float(truck.distance_m)
		var gap: float=(tr_s-positions[i])*float(directions[i])-lengths[i]*0.5-_reach(truck,-float(directions[i]))
		if gap>-(lengths[i]+float(truck.get_vehicle_length()))*0.5 and gap<near and _overlap(i,float(truck.lateral_m),float(truck.get_vehicle_width()),0.45):
			best={"gap":gap,"speed":maxf(0.0,Vector2(truck.route_velocity()).x*float(directions[i])),"lane":float(truck.lateral_m),"length":_reach(truck,1.0)+_reach(truck,-1.0),"width":float(truck.get_vehicle_width())}
	return best

## Free road for overtaking: straight, wide, no bridge, tunnel or junction, nobody coming.
func _can_pass(i: int, lead: Dictionary, truck: Node, truck_here: bool) -> bool:
	if bool(lead.get("thing",false)):
		# Round a broken-down vehicle: everybody may, as soon as nobody comes.
		return not bool(lead.wall) and float(lead.gap)<14.0 and _nobody_coming(i,110.0,truck,truck_here)
	if kinds[i] in ["auto_rickshaw","scooter","tractor_cane_trailer"] or _area=="city": return false
	var quick: float=cruise[i]+3.0-float(lead.speed)
	if quick<4.0 or float(lead.gap)>16.0: return false
	var w: Node=_road(roads[i]); var dir: int=directions[i]
	var here: Dictionary=w.pose(positions[i])
	if float(here.width)<6.4 or float(here.get("friction",1.0))<0.6: return false
	var seconds: float=(float(lead.gap)+float(lead.length)+lengths[i]+12.0)/quick+3.0 # and the time to change lanes
	var road_needed: float=seconds*(cruise[i]+3.0)+25.0
	for k in range(1,6):
		var s: float=positions[i]+float(dir)*road_needed*float(k)/5.0
		if s<30.0 or s>float(w.total_length)-30.0: return false
		if not _bridge(s,roads[i]).is_empty() or w.has_method("in_junction") and bool(w.in_junction(s)) or w.has_method("_is_tunnel") and bool(w._is_tunnel(s)): return false
		var p: Dictionary=w.pose(s)
		if absf(Vector2(here.forward.x,here.forward.z).angle_to(Vector2(p.forward.x,p.forward.z)))>0.30 or float(p.width)<6.4: return false
	return _nobody_coming(i,road_needed+seconds*16.0,truck,truck_here)

func _nobody_coming(i: int, reach: float, truck: Node, truck_here: bool) -> bool:
	for j in range(active_count):
		if j==i or waiting[j]>0.0 or roads[j]!=roads[i]: continue
		var gap: float=(positions[j]-positions[i])*float(directions[i])
		if directions[j]!=directions[i] and gap>-12.0 and gap<reach: return false
		if passing[j] and absf(gap)<60.0: return false
	if truck_here and int(truck.travel_direction())!=directions[i]:
		var gap: float=(float(truck.distance_m)-positions[i])*float(directions[i])
		if gap>-12.0 and gap<reach: return false
	return true

func _step_passing(i: int, lead: Dictionary, truck: Node, truck_here: bool) -> void:
	if not passing[i]:
		if not lead.is_empty() and _can_pass(i,lead,truck,truck_here): passing[i]=true
		return
	var alongside: bool=false; var ahead: bool=false
	for j in range(active_count):
		if j==i or waiting[j]>0.0 or roads[j]!=roads[i] or directions[j]!=directions[i]: continue
		var gap: float=(positions[j]-positions[i])*float(directions[i]); var bodies: float=(lengths[i]+lengths[j])*0.5
		# Too close to brake and go back behind it: then overtaking is finished, not given up.
		var closing: float=maxf(0.0,speeds[i]-speeds[j])
		if gap>-bodies-6.0 and gap<bodies+1.0+closing*0.6+closing*closing/7.0: alongside=true
		elif gap>0.0 and gap<bodies+24.0: ahead=true
	if truck_here and int(truck.travel_direction())==directions[i]:
		var gap: float=(float(truck.distance_m)-positions[i])*float(directions[i]); var bodies: float=lengths[i]*0.5+_reach(truck,-float(directions[i]))
		if gap>-bodies-6.0 and gap<bodies+1.0: alongside=true
		elif gap>0.0 and gap<bodies+24.0: ahead=true
	for thing: Dictionary in still:
		if int(thing.road)!=roads[i] or bool(thing.wall): continue
		var gap: float=(float(thing.s)-positions[i])*float(directions[i]); var bodies: float=(lengths[i]+float(thing.length))*0.5
		if gap>-bodies-3.0 and gap<bodies+15.0: alongside=true
	if not alongside and (not ahead or not _nobody_coming(i,120.0,truck,truck_here)): passing[i]=false

## Signals, turning off and joining. Returns a place to stop at, or -1.
func _junction_stop(i: int, truck: Node, target: Dictionary) -> float:
	var dir: int=directions[i]; var road: int=roads[i]; var s: float=positions[i]
	var length: float=_length(road)
	for m: Dictionary in _mouths(road):
		var gap: float=(float(m.s)-s)*float(dir)
		if gap<-2.0 or gap>95.0: continue
		if _area=="city" and gap>13.0:
			var lamp: String=TrafficRules.light(clock,float(m.s),false)
			if lamp=="red" or lamp=="amber" and speeds[i]*speeds[i]/6.0<gap-15.0: return float(m.s)-15.0*float(dir)
		if asked[i]!=float(m.s):
			asked[i]=float(m.s)
			turning[i]=m if _rng.randf()<0.3 and masses[i]<8500.0 else {}
		if turning[i].is_empty() or float(turning[i].s)!=float(m.s): break
		target.speed=minf(float(target.speed),sqrt(4.5*4.5+2.0*1.8*maxf(0.0,gap-3.0)))
		if float(m.side)!=float(-dir) and gap<16.0 and not _clear(road,float(m.s),dir,60.0,i,truck,false): return float(m.s)-9.0*float(dir)
		if gap<1.5: _turn_into(i,int(m.other),bool(m.tail))
		return -1.0
	# The end of a side road: slow down, look, then join the other road.
	var tail: bool=dir>0
	var left: float=length-s if tail else s
	if left>90.0: return -1.0
	var on: Array=_end(road,tail)
	if on.is_empty():
		if left<3.0: _hide(i,2.0)
		return -1.0
	target.speed=minf(float(target.speed),sqrt(4.5*4.5+2.0*1.8*maxf(0.0,left-17.0)))
	var line: float=length-17.0 if tail else 17.0
	if left>14.5:
		_look_at_road(int(on[0]))
		if _area=="city" and TrafficRules.light(clock,float(on[1]),true)!="green": return line
		if left<24.0 and not _clear(int(on[0]),float(on[1]),0,62.0,i,truck): return line
	elif left<13.5: _join(i,int(on[0]),float(on[1]),float(on[2]))
	return -1.0

func _turn_into(i: int, other: int, tail: bool) -> void:
	_corner(i)
	roads[i]=other; directions[i]=-1 if tail else 1
	positions[i]=_length(other)-15.0 if tail else 15.0
	_after_corner(i)

func _join(i: int, other: int, s: float, _side: float) -> void:
	_corner(i)
	roads[i]=other; directions[i]=1 if _rng.randf()<0.5 else -1
	positions[i]=clampf(s+float(directions[i])*11.0,0.0,_length(other))
	asked[i]=s
	_after_corner(i)

func _corner(i: int) -> void:
	_from[i]=actors[i].transform; _blend[i]=0.0; turning[i]={}; passing[i]=false; give_way[i]=0.0

func _after_corner(i: int) -> void:
	lanes[i]=_lane_at(positions[i],directions[i],i); lane_rates[i]=0.0
	var onto: Vector3=Vector3(_road(roads[i]).pose(positions[i]).forward)*float(directions[i]); var turn: float=-_from[i].basis.z.cross(onto).y
	corner_way[i]=0 if absf(turn)<0.25 else -1 if turn>0.0 else 1 # positive = round to the left

func _actor_target(i: int, truck: Node, truck_road: int, truck_on_branch: bool) -> Dictionary:
	var s: float=positions[i]
	var dir: int=directions[i]
	var w: Node=_road(roads[i])
	var p: Dictionary=w.pose(s)
	var grip: float=clampf(float(p.get("friction",1.0))*float(truck.get("weather_grip") if "weather_grip" in truck else 1.0),0.3,1.0)
	var target: Dictionary={"speed":cruise[i]*sqrt(grip),"lane":_lane_at(s,dir,i),"stop":-1.0}
	var bend: float=absf(float(p.get("curvature",0.0)))
	if bend>0.004: target.speed=minf(float(target.speed),sqrt(2.6*grip/bend))
	var truck_here: bool=truck_road==roads[i] and not truck_on_branch
	var b: Dictionary=_bridge(s,roads[i])
	if not b.is_empty():
		var a: float=float(b.start)
		var z: float=float(b.end)
		var gap_to_entry: float=(a-s) if dir>0 else (s-z)
		var crossing: bool=_inside_bridge(s,b,2.0)
		if crossing or gap_to_entry>=0.0 and gap_to_entry<65.0:
			var allowed: float=float(b.get("speed_kmh",30.0))/3.6
			var remain: float=maxf(0.0,gap_to_entry-2.0)
			target.speed=minf(float(target.speed),sqrt(allowed*allowed+2.0*2.0*remain))
			# Blend toward a shared centerline before reaching the deck.
			if bool(b.get("single_lane",true)): target.lane=float(target.lane)*clampf(gap_to_entry/13.0,0.0,1.0) if not crossing else 0.0
			var closing: bool=int(_bridge_hold.get(int(b.id),0))==dir and speeds[i]*speeds[i]/7.0>gap_to_entry-BRIDGE_ROOM-lengths[i]*0.5 # too late to stop
			if not crossing and gap_to_entry>=0.0 and bool(b.get("single_lane",true)) and not _may_enter(int(b.id),dir) and not (closing and int(bridge_locks.get(int(b.id),0))==dir):
				target.stop=a-BRIDGE_ROOM-lengths[i]*0.5 if dir>0 else z+BRIDGE_ROOM+lengths[i]*0.5
				target.lane=_lane_at(s,dir,i)
	else:
		var hold: float=_junction_stop(i,truck,target)
		_look_at_road(truck_road)
		if hold>=0.0: target.stop=hold
	var lead: Dictionary=_leader(i,truck,truck_here)
	_step_passing(i,lead,truck,truck_here)
	if passing[i]:
		target.lane=float(-dir)*minf(float(p.width),13.5)*0.125 if w.get("race_road") and float(p.width)>10.4 else -float(target.lane); target.speed=float(target.speed)+3.0
	elif give_way[i]>0.0 and b.is_empty():
		# Over to the edge of the paving, a little slower, so the truck can go by.
		target.lane=float(-dir)*(float(p.get("width",7.0))*0.5-widths[i]*0.5+0.35) if float(p.width)<12.0 else target.lane
		target.speed=float(target.speed)*0.55
	# Safe gap includes reaction time plus braking distance relative to the slower lead.
	if not lead.is_empty():
		var safe_gap: float=maxf(0.0,float(lead.gap)-3.2-speeds[i]*0.52)
		target.speed=minf(float(target.speed),sqrt(maxf(0.0,float(lead.speed)*float(lead.speed)+2.0*2.0*safe_gap)))
		if float(lead.gap)<2.6: target.speed=minf(float(target.speed),maxf(0.0,float(lead.speed)-2.0))
	# Somebody coming towards us in our lane: slow down.
	for j in range(active_count):
		if j==i or waiting[j]>0.0 or roads[j]!=roads[i] or directions[j]==dir: continue
		var gap: float=(positions[j]-s)*float(dir)-(lengths[i]+lengths[j])*0.5
		if gap>-1.0 and gap<70.0 and _overlap(i,lanes[j],widths[j],0.1): target.speed=minf(float(target.speed),_speed_to_stop(maxf(0.0,gap*0.5-4.0)))
	# The truck near a junction, seen from another road.
	if not truck_here and not truck_on_branch:
		var to: Vector3=actors[i].global_transform.affine_inverse()*truck.global_position
		if actors[i].visible and -to.z>0.0 and -to.z<32.0 and absf(to.x)<(widths[i]+float(truck.get_vehicle_width()))*0.5+0.9:
			target.speed=minf(float(target.speed),_speed_to_stop(maxf(0.0,-to.z-lengths[i]*0.5-float(truck.get_vehicle_length())*0.5-1.5)))
	if float(target.stop)>=0.0: target.speed=minf(float(target.speed),_speed_to_stop((float(target.stop)-s)*float(dir)))
	return target

## The horn asks vehicles ahead to move over where the road has room. Returns how many do.
func horn(truck: Node) -> int:
	var road: int=int(truck.get("road_id") if "road_id" in truck else 0)
	var way: int=int(truck.travel_direction()); var moved: int=0
	for i in range(active_count):
		if waiting[i]>0.0 or roads[i]!=road or directions[i]!=way: continue
		var gap: float=(positions[i]-float(truck.distance_m))*float(way)
		if gap<2.0 or gap>70.0 or not _bridge(positions[i],road).is_empty(): continue
		give_way[i]=8.0; passing[i]=false; moved+=1
	return moved

# --- The player ----------------------------------------------------------------------

func _player_constraint(truck: Node, road: int, on_branch: bool) -> void:
	status=""
	upcoming_bridge_status=""
	var limit: float=-1.0
	var hard_stop: float=-1.0
	var tr_s: float=float(truck.distance_m)
	var direction: int = int(truck.travel_direction())
	if not on_branch:
		var b: Dictionary=_bridge(tr_s,road)
		if not b.is_empty() and bool(b.get("single_lane",true)):
			var a: float=float(b.start)
			var free: bool=_may_enter(int(b.id),direction)
			if tr_s<a and not free and direction>0:
				hard_stop=a-float(truck.get_vehicle_length())*0.5-BRIDGE_ROOM
				limit=_speed_to_stop(hard_stop-tr_s,2.3)
			elif tr_s>float(b.end) and not free and direction<0:
				hard_stop=float(b.end)+float(truck.get_vehicle_length())*0.5+BRIDGE_ROOM
				limit=_speed_to_stop(tr_s-hard_stop,2.3)
			if hard_stop>=0.0:
				upcoming_bridge_status="Yield • oncoming traffic crossing the bridge"
				status=upcoming_bridge_status
			elif int(bridge_locks.get(int(b.id),0))==direction:
				upcoming_bridge_status="Bridge clear in your direction • proceed cautiously"
		for i in range(active_count):
			if waiting[i]>0.0 or roads[i]!=road or directions[i]!=direction: continue
			var gap: float=(positions[i]-tr_s)*float(direction)-(lengths[i]+float(truck.get_vehicle_length()))*0.5
			if gap>=-0.5 and gap<65.0 and _overlap(i,float(truck.lateral_m),float(truck.get_vehicle_width()),0.42):
				var safe_gap: float=maxf(0.0,gap-4.0-absf(float(truck.route_velocity().x))*0.60)
				var safe_speed: float=sqrt(maxf(0.0,speeds[i]*speeds[i]+2.0*2.2*safe_gap))
				if gap<3.0: safe_speed=minf(safe_speed,maxf(0.0,speeds[i]-2.0))
				if bool(truck.steering_assist):
					limit=safe_speed if limit<0.0 else minf(limit,safe_speed)
				if status.is_empty(): status="Slower vehicle ahead • maintain a safe gap" if give_way[i]<=0.0 else "It lets you pass • go by carefully"
		var lamp: Dictionary=_next_light(road,tr_s,direction)
		if not lamp.is_empty() and str(lamp.light)!="green" and float(lamp.gap)<70.0 and float(lamp.gap)>0.0:
			if status.is_empty(): status="Red light • stop at the line" if str(lamp.light)=="red" else "Amber light • get ready to stop"
			if bool(truck.steering_assist) and str(lamp.light)=="red":
				hard_stop=float(lamp.line)
				var slow: float=_speed_to_stop(float(lamp.gap),2.3)
				limit=slow if limit<0.0 else minf(limit,slow)
	truck.set_traffic_constraint(limit,status,hard_stop)

## The next signal on this road in this direction: {"light","line","gap"}; the gap is from the nose.
func _next_light(road: int, s: float, direction: int) -> Dictionary:
	_look_at_road(road)
	var found: Dictionary={}
	if _area=="city":
		for m: Dictionary in _mouths(road):
			var line: float=float(m.s)-15.0*float(direction)
			var gap: float=(line-s)*float(direction)
			if gap>-6.0 and gap<140.0 and (found.is_empty() or gap<float(found.gap)): found={"light":TrafficRules.light(clock,float(m.s),false),"line":line,"gap":gap}
	var on: Array=_end(road,direction>0)
	if not on.is_empty():
		var length: float=_length(road); var line: float=length-17.0 if direction>0 else 17.0; var gap: float=(line-s)*float(direction)
		if gap>-6.0 and gap<140.0:
			_look_at_road(int(on[0]))
			if _area=="city" and (found.is_empty() or gap<float(found.gap)): found={"light":TrafficRules.light(clock,float(on[1]),true),"line":line,"gap":gap}
			_look_at_road(road)
	return found

func _tell(kind: String) -> void:
	events.append({"kind":kind,"fine":int(TrafficRules.FINE[kind]),"text":str(TrafficRules.TEXT[kind])})

func _watch_player(dt: float, truck: Node, road: int) -> void:
	rules.step(dt)
	var s: float=float(truck.distance_m); var way: int=int(truck.travel_direction())
	match rules.speed(dt,float(truck.speed_mps)*3.6,speed_limit(road)):
		"warn": events.append({"kind":"warn","fine":0,"limit":int(speed_limit(road)),"text":"Speed limit %d km/h • slow down"})
		"fine": _tell("speed")
	if road==_was_road and absf(float(truck.speed_mps))>1.0:
		var lamp: Dictionary=_next_light(road,_was_s,way)
		# The nose crosses the line while it is red.
		if not lamp.is_empty() and str(lamp.light)=="red":
			var nose: float=float(truck.get_vehicle_length())*0.5
			if float(lamp.gap)-nose>0.0 and (float(lamp.line)-s)*float(way)-nose<=0.0 and rules.broken("signal"): _tell("signal")
	_was_road=road; _was_s=s

## A vehicle that runs into the side or back of the trailer: it is pushed off and stops; the long truck feels a knock.
func _trailer_contact(i: int, truck: Node) -> void:
	var t: Node3D=truck.get("trailer") if "trailer" in truck else null
	if t==null or t.route.is_empty() or not actors[i].visible: return
	var half := Vector2(float(t.spec.width)*0.5,float(t.spec.length)*0.5); var car: Node3D=actors[i]
	var own: Vector3=t.to_local(car.global_position); own.z-=t.middle_back()
	if absf(own.y)>3.0 or absf(own.z)>half.y+lengths[i] or absf(own.x)>half.x+lengths[i]: return
	var nose: Vector3=t.global_basis.inverse()*-car.global_basis.z; var along: float=absf(nose.z); var across: float=absf(nose.x)
	var over := Vector2(half.x+(widths[i]*along+lengths[i]*across)*0.5-absf(own.x),half.y+(lengths[i]*along+widths[i]*across)*0.5-absf(own.z))
	if over.x<=0.0 or over.y<=0.0: return
	var closing: float=speeds[i]*(absf(nose.x) if over.x<over.y else absf(nose.z))+absf(float(truck.speed_mps))*(absf(sin(t.fold)) if over.x<over.y else 1.0)
	var n: Vector3=t.global_basis*(Vector3(signf(own.x),0,0) if over.x<over.y else Vector3(0,0,signf(own.z))); var push: float=minf(over.x,over.y)+0.03
	var p: Dictionary=_road(roads[i]).pose(positions[i]); var f: Vector3=p.forward; var r: Vector3=p.right
	positions[i]+=n.dot(f)*push; lanes[i]+=n.dot(r)*push
	speeds[i]=0.0 if over.x>=over.y or across>0.5 else speeds[i]*0.7
	passing[i]=false; turning[i]={}
	if closing>1.5 and cooldown[i]<=0.0:
		cooldown[i]=4.0; status="Vehicle contact • slow down"
		if absf(float(truck.speed_mps))>1.5 and rules.broken("crash"): _tell("crash")
		truck.apply_collision_impulse(Vector2.ZERO,Vector2.ZERO,closing,0.5*masses[i]*closing*closing*0.5)

func _vehicle_contact(i: int, truck: Node) -> void:
	var truck_length: float=float(truck.get_vehicle_length())
	var truck_width: float=float(truck.get_vehicle_width())
	var same: bool=roads[i]==int(truck.get("road_id") if "road_id" in truck else 0) and _blend[i]>=1.0
	var ds: float=float(truck.distance_m)-positions[i]
	var dl: float=float(truck.lateral_m)-lanes[i]
	var car_v:=Vector2(float(directions[i])*speeds[i],lane_rates[i])
	var car_long: float=lengths[i]; var car_wide: float=widths[i]
	if not struck[i].is_empty():
		var turned: float=float(struck[i].yaw); car_v=struck[i].v
		if absf(float(struck[i].roll))>0.8: car_wide=maxf(car_wide,1.1)
		var l: float=car_long; car_long=l*absf(cos(turned))+car_wide*absf(sin(turned)); car_wide=car_wide*absf(cos(turned))+l*absf(sin(turned))
	if not same:
		# On another road or in a corner: the same sum in the frame of the truck's road.
		var w: Node=truck.road_world() if truck.has_method("road_world") else world
		var p: Dictionary=w.pose(float(truck.distance_m)); var f:=Vector2(p.forward.x,p.forward.z).normalized(); var r:=Vector2(-f.y,f.x)
		var apart: Vector3=truck.global_position-actors[i].global_position; var flat:=Vector2(apart.x,apart.z)
		if flat.length()>16.0 or absf(apart.y)>3.5: return
		ds=flat.dot(f); dl=flat.dot(r)
		var ahead: Vector3=-actors[i].global_basis.z; var nose:=Vector2(ahead.x,ahead.z).normalized()
		car_v=Vector2(nose.dot(f),nose.dot(r))*speeds[i]
		car_long=lengths[i]*absf(nose.dot(f))+widths[i]*absf(nose.dot(r)); car_wide=widths[i]*absf(nose.dot(f))+lengths[i]*absf(nose.dot(r))
	var heading: float=float(truck.heading_error)
	var projected_length: float=truck_length*absf(cos(heading))+truck_width*absf(sin(heading))
	var projected_width: float=truck_width*absf(cos(heading))+truck_length*absf(sin(heading))
	var long_overlap: float=(projected_length+car_long)*0.5-absf(ds)
	var side_overlap: float=(projected_width+car_wide)*0.5-absf(dl)
	if long_overlap<=0.0 or side_overlap<=0.0: return
	var truck_v: Vector2=truck.route_velocity()
	var relative: Vector2=truck_v-car_v
	var normal: Vector2
	var penetration: float
	# Longitudinal closing dominates a nose/tail impact; otherwise use the
	# minimum penetration axis for a side scrape. Prevents the two shapes tunneling.
	var long_closing: float=-relative.x*signf(ds) if absf(ds)>0.01 else absf(relative.x)
	# Only the corners touch and the first hit is over: slide past instead of hooking on.
	var graze: bool=side_overlap<minf(truck_width,car_wide)*0.5 and absf(relative.x)<3.5 and absf(sin(heading))<0.5
	if not graze and ((long_closing>0.8 and absf(relative.x)>absf(relative.y)*1.35) or long_overlap<=side_overlap):
		normal=Vector2(signf(ds) if absf(ds)>0.01 else -signf(relative.x),0.0)
		if normal.x==0.0: normal.x=1.0
		penetration=long_overlap
	else:
		normal=Vector2(0.0,signf(dl) if absf(dl)>0.01 else -signf(relative.y))
		if normal.y==0.0: normal.y=1.0
		penetration=side_overlap
	var mass_truck: float=float(truck.get_gross_mass_kg())
	var inv_sum: float=1.0/mass_truck+1.0/masses[i]
	var closing: float=maxf(0.0,-relative.dot(normal))
	var impulse: float=(1.0+0.12)*closing/inv_sum
	var correction: Vector2=normal*(minf(0.08,penetration+0.03) if graze else penetration+0.03)
	var truck_share: float=(1.0/mass_truck)/inv_sum if same else 1.0
	var truck_dv: Vector2=normal*(impulse/mass_truck)
	var car_dv: Vector2=-normal*(impulse/masses[i])
	var energy: float=0.5*(1.0/inv_sum)*closing*closing
	var impact_speed: float=closing if cooldown[i]<=0.0 and (_touching[i]<=0.0 or closing>4.0) else 0.0
	_touching[i]=1.2
	# Whoever drives into the other pays: the truck, if its own speed closes the gap most.
	if closing>1.5 and cooldown[i]<=0.0 and -truck_v.dot(normal)>1.5 and -truck_v.dot(normal)>car_v.dot(normal) and rules.broken("crash"): _tell("crash")
	truck.apply_collision_impulse(truck_dv,correction*truck_share,impact_speed,energy)
	passing[i]=false; turning[i]={}
	if same:
		var w: Node=_road(roads[i])
		positions[i]=clampf(positions[i]-correction.x*(1.0-truck_share),0.0,float(w.total_length))
		lanes[i]-=correction.y*(1.0-truck_share)
		if w.has_method("edge_limits"):
			# A pushed car stops at the same road edges as the truck.
			var free: Vector2=w.edge_limits(positions[i])
			lanes[i]=clampf(lanes[i],free.x+widths[i]*0.5,free.y-widths[i]*0.5)
		speeds[i]=clampf((car_v.x+car_dv.x)*float(directions[i]),0.0,15.0)
	else: speeds[i]=0.0
	if not struck[i].is_empty(): struck[i].v=car_v+car_dv if same else struck[i].v; struck[i].rest=0.0
	elif closing>(1.0 if masses[i]<FALLS_UNDER else 2.6):
		var f3: Vector3; var r3: Vector3; var home: Node=truck.road_world() if truck.has_method("road_world") else world
		var tp: Dictionary=home.pose(float(truck.distance_m)); f3=tp.forward; r3=tp.right
		# A hit beside its middle throws it that way and turns it.
		var beside: float=clampf(-dl/maxf(0.3,(truck_width+widths[i])*0.5),-1.0,1.0)
		var flung: Vector2=car_v+car_dv+(Vector2(0.0,(beside if absf(beside)>0.12 else 0.12)*closing*0.32) if absf(normal.x)>0.5 else Vector2.ZERO)
		_strike(i,f3*flung.x+r3*flung.y,closing,beside)
	if closing>0.8 and cooldown[i]<=0.0:
		cooldown[i]=0.55
		status="Vehicle contact • slow down"

# --- Hit vehicles ------------------------------------------------------------------------

const FALLS_UNDER: float = 500.0 # kg: two and three wheels fall over, heavier ones are shoved and turned
const LIES: float = 12.0 # s before a rider or driver goes on

## Takes a vehicle out of the traffic's hands and gives it to its own weight. velocity: world, m/s.
func _strike(i: int, velocity: Vector3, closing: float, beside: float) -> void:
	var w: Node=_road(roads[i]); var car: Node3D=actors[i]
	if _blend[i]<1.0: # still on the curve of a corner: carry on from where it really is
		var q: Dictionary=w.pose(positions[i]); var off: Vector3=car.global_position-Vector3(q.position)
		positions[i]=clampf(positions[i]+off.dot(q.forward),0.0,_length(roads[i])); lanes[i]=off.dot(q.right); _blend[i]=1.0
	var p: Dictionary=w.pose(positions[i]); var light: bool=masses[i]<FALLS_UNDER
	var way: float=1.0 if absf(beside)<0.05 else signf(beside)
	struck[i]={"v":Vector2(velocity.dot(p.forward),velocity.dot(p.right)),"yaw":0.0,"spin":clampf(way*closing*(0.42 if light else 0.16*minf(1.0,1500.0/masses[i])),-5.0,5.0),"roll":0.0,"falls":light,"side":way,"up":0.0,"rise":minf(2.4,closing*0.16) if light else 0.0,"rest":0.0}
	passing[i]=false; turning[i]={}; lane_rates[i]=0.0
	if light:
		var rider: Node3D=car.find_child("Rider",true,false)
		if rider!=null: # unhurt: sits down at the side of the road until it goes on
			var free: Vector2=_free(w,positions[i]); var rim: float=float(p.get("width",7.0))*0.5+0.25; var to: float=-1.0 if lanes[i]<0.0 else 1.0
			var spot: Vector3=Vector3(p.position)+Vector3(p.right)*clampf(to*rim,free.x+0.35,free.y-0.35); struck[i]["seat"]=rider.transform
			rider.top_level=true; rider.global_transform=Transform3D(Basis.looking_at(Vector3(p.right)*to,Vector3.UP).scaled(Vector3.ONE*0.95),spot+Vector3.UP*0.02-Vector3.UP*0.30)
		status="You knocked over a %s • stop" % ("scooter" if kinds[i]=="scooter" else "rickshaw")

func _slide(i: int, dt: float, truck: Node) -> void:
	var h: Dictionary=struck[i]; var w: Node=_road(roads[i]); var v: Vector2=h.v
	h.up=maxf(0.0,float(h.up)+float(h.rise)*dt); h.rise=float(h.rise)-9.81*dt if float(h.up)>0.0 else 0.0
	if float(h.up)<=0.02: v=v.move_toward(Vector2.ZERO,(5.2 if bool(h.falls) else 6.4)*dt); h.spin=move_toward(float(h.spin),0.0,(4.0 if bool(h.falls) else 1.6)*dt)
	if v.length()<0.05: h.spin=move_toward(float(h.spin),0.0,8.0*dt)
	h.yaw=wrapf(float(h.yaw)+float(h.spin)*dt,-PI,PI)
	positions[i]=clampf(positions[i]+v.x*dt,1.0,_length(roads[i])-1.0); lanes[i]+=v.y*dt
	# Railings, walls and the edge of the free ground hold it, with its real reach to the side.
	var out: float=widths[i]*0.5*absf(cos(h.yaw))+lengths[i]*0.5*absf(sin(h.yaw)); var free: Vector2=_free(w,positions[i]); var held: float=clampf(lanes[i],free.x+out,free.y-out) if free.y-free.x>out*2.0 else lanes[i]
	if absf(held-lanes[i])>0.001:
		lanes[i]=held
		if absf(v.y)>0.4: h.spin=-float(h.spin)*0.5
		v=Vector2(v.x*(1.0-minf(0.5,absf(v.y)*0.04)),-v.y*0.22)
	h.v=v; speeds[i]=maxf(0.0,v.x*float(directions[i]))
	var gone: float=Vector3(actors[i].global_position).distance_to(truck.global_position)
	h.rest=float(h.rest)+dt if v.length()<0.1 else 0.0
	var going_on: bool=float(h.rest)>(LIES if bool(h.falls) else LIES*0.5) and gone>7.0
	if bool(h.falls) and not going_on: h.roll=move_toward(float(h.roll),1.42*float(h.side),dt*4.6)
	elif going_on:
		h.roll=move_toward(float(h.roll),0.0,dt*1.6); h.yaw=move_toward(float(h.yaw),0.0,dt*0.8)
		if absf(float(h.roll))<0.01 and absf(float(h.yaw))<0.02:
			var rider: Node3D=actors[i].find_child("Rider",true,false)
			if rider!=null and h.has("seat"): rider.top_level=false; rider.transform=h.seat
			struck[i]={}; speeds[i]=0.0

## How far a vehicle can get to each side here.
func _free(w: Node, s: float) -> Vector2:
	if w.has_method("edge_limits"): return w.edge_limits(s)
	var half: float=float(w.pose(s).get("width",7.0))*0.5+0.6; return Vector2(-half,half)

func _show_struck(i: int, sight: float, truck: Node) -> void:
	var car: Node3D=actors[i]; var h: Dictionary=struck[i]; var p: Dictionary=_road(roads[i]).pose(positions[i])
	var at: Vector3=Vector3(p.position)+Vector3(p.right)*lanes[i]
	car.visible=at.distance_to(truck.global_position)<=sight
	if car.get_child_count()>0: Fleet.shine(car.get_child(0),RealModels.dark,false,2) # hazard lights after a crash
	var nose: Vector3=(Vector3(p.forward)*float(directions[i])).normalized(); var up: Vector3=Vector3(p.right).cross(Vector3(p.forward)).normalized()
	nose=nose.rotated(up,-float(h.yaw)); var right: Vector3=nose.cross(up).normalized()
	car.global_transform=Transform3D(Basis(right,up,-nose),at).rotated_local(Vector3.BACK,-float(h.roll))
	# Lying on its side it rests on its flank, not half in the road.
	car.global_position+=up*(float(h.up)+widths[i]*0.42*absf(sin(float(h.roll))))

# --- Every step -------------------------------------------------------------------------

func step(dt: float, truck: Node, quality: int) -> void:
	if not is_instance_valid(world) or not is_instance_valid(truck): return
	var delta: float=clampf(dt,0.0,0.075)
	clock+=delta
	if float(turn_asked.get("for",0.0))>0.0: turn_asked.for-=delta
	var long: bool="trailer" in truck and truck.trailer!=null and not truck.trailer.left_behind
	var tr_s: float=float(truck.distance_m)
	var road: int=int(truck.get("road_id") if "road_id" in truck else 0)
	var way: int=int(truck.travel_direction())
	_level=quality; Fleet.near_real=13.0 if quality==0 else Fleet.NEAR_REAL
	_keep_count(truck,road,tr_s)
	var on_branch: bool=bool(truck.is_on_detour())
	_collect_bridge_locks(truck,active_count,on_branch,delta)
	var sight: float=260.0 if quality==0 else VISIBLE
	for i in range(actors.size()):
		var car: Node3D=actors[i]
		if i>=active_count: car.visible=false; continue
		if waiting[i]>0.0:
			waiting[i]-=delta
			if waiting[i]<=0.0: _bring(i,road,tr_s,way,truck)
			if waiting[i]>0.0: car.visible=false; continue
		# Reused only where nobody looks.
		if roads[i]!=road:
			if car.global_position.distance_to(truck.global_position)>190.0: _bring(i,road,tr_s,way,truck)
		else:
			var rel: float=(positions[i]-tr_s)*float(way)
			if (directions[i]!=way and rel<-110.0 or rel<-280.0 or rel>VISIBLE+380.0) and _unseen(car,truck): _bring(i,road,tr_s,way,truck)
		if waiting[i]>0.0: car.visible=false; continue
		cooldown[i]=maxf(0.0,cooldown[i]-delta); give_way[i]=maxf(0.0,give_way[i]-delta); _touching[i]=maxf(0.0,_touching[i]-delta)
		if not struck[i].is_empty():
			_slide(i,delta,truck)
			if not on_branch and car.global_position.distance_to(truck.global_position)<24.0:
				_vehicle_contact(i,truck)
				if long: _trailer_contact(i,truck)
			if not struck[i].is_empty(): _show_struck(i,sight,truck)
			continue
		var target: Dictionary=_actor_target(i,truck,road,on_branch)
		if waiting[i]>0.0: car.visible=false; continue
		var dir: int=directions[i]
		var w: Node=_road(roads[i])
		var length: float=float(w.total_length)
		braking[i]=float(target.speed)<speeds[i]-0.25 or speeds[i]<0.3
		speeds[i]=move_toward(speeds[i],float(target.speed),(2.0 if float(target.speed)>speeds[i] else 4.2)*delta)
		var old_lane: float=lanes[i]
		lanes[i]=move_toward(lanes[i],float(target.lane),(2.4 if passing[i] else 1.6)*delta*clampf(speeds[i]/4.0,0.0,1.0))
		lane_rates[i]=(lanes[i]-old_lane)/maxf(delta,0.001)
		var prior: float=positions[i]
		if _blend[i]>=1.0: positions[i]=clampf(prior+float(dir)*speeds[i]*delta,0.0,length) # in a corner it waits for the body
		var stop_s: float=float(target.stop)
		if stop_s>=0.0 and ((dir>0 and prior<=stop_s and positions[i]>stop_s) or (dir<0 and prior>=stop_s and positions[i]<stop_s)):
			positions[i]=stop_s
			speeds[i]=0.0
		if not on_branch and (roads[i]==road and absf(positions[i]-tr_s)<16.0 or roads[i]!=road and car.visible): _vehicle_contact(i,truck)
		if not on_branch and long: _trailer_contact(i,truck)
		_place(i,w,sight,truck,delta)
	_player_constraint(truck,road,on_branch)
	_watch_player(delta,truck,road)
	_show_signals(truck,road,tr_s)

## Which indicator a vehicle shows: before and in a corner, and to the right while it overtakes, to the left when it comes back.
func _signal_of(i: int) -> int:
	if not turning[i].is_empty(): return 1 if float(turning[i].side)*float(directions[i])>0.0 else -1
	if _blend[i]<1.0: return corner_way[i]
	if passing[i]: return 1
	return -1 if lane_rates[i]*float(directions[i])<-0.5 and speeds[i]>4.0 else 0

func _place(i: int, w: Node, sight: float, truck: Node, delta: float) -> void:
	var car: Node3D=actors[i]
	var p: Dictionary=w.pose(positions[i])
	var at: Vector3=Vector3(p.position)+Vector3(p.right)*lanes[i]
	var far: float=at.distance_to(truck.global_position)
	if far>sight: car.visible=false; _blend[i]=1.0; return
	var fwd: Vector3=(Vector3(p.forward)*float(directions[i])+Vector3(p.right)*lane_rates[i]/maxf(4.0,speeds[i])).normalized()
	if _blend[i]<1.0:
		# Round the corner on a curve from the old lane into the new one.
		var a: Vector3=_from[i].origin
		var b: Vector3=a-_from[i].basis.z*a.distance_to(at)*0.55
		_blend[i]=minf(1.0,_blend[i]+speeds[i]*delta/maxf(4.0,a.distance_to(b)+b.distance_to(at)))
		var t: float=_blend[i]
		var curve: Vector3=a.lerp(b,t).lerp(b.lerp(at,t),t)
		var along: Vector3=(b-a).lerp(at-b,t)
		at=curve
		if along.length()>0.05: fwd=along.normalized()
	car.position=at
	car.look_at(at+fwd,Vector3.UP)
	car.visible=true
	if car.get_child_count()>0: Fleet.shine(car.get_child(0),RealModels.dark,braking[i],_signal_of(i))
	if far<Fleet.NEAR and car.get_child_count()>0:
		for wheel: Array in car.get_child(0).get_meta("wheels",[]): (wheel[0] as Node3D).rotate_object_local(Vector3.RIGHT,-speeds[i]*delta/float(wheel[1]))

# --- Signals -----------------------------------------------------------------------------

func _show_signals(truck: Node, road: int, tr_s: float) -> void:
	# One junction at a time has posts: the nearest one within sight.
	var best: Dictionary={}; var near: float=300.0
	_look_at_road(road)
	if _area=="city":
		for m: Dictionary in _mouths(road):
			if absf(float(m.s)-tr_s)<near: near=absf(float(m.s)-tr_s); best={"road":road,"s":float(m.s),"side":float(m.side),"other":int(m.other),"tail":bool(m.tail)}
	for tail: bool in [false,true]:
		var on: Array=_end(road,tail)
		if on.is_empty(): continue
		var gap: float=_length(road)-tr_s if tail else tr_s
		_look_at_road(int(on[0]))
		if _area=="city" and gap<near: near=gap; best={"road":int(on[0]),"s":float(on[1]),"side":float(on[2]),"other":road,"tail":tail}
	_look_at_road(road)
	if best.is_empty():
		for post: Node3D in _signals: post.visible=false
		return
	if _signals.is_empty():
		for k in 3: _signals.append(_make_post(k<2))
	var key:=Vector2(float(best.road),float(best.s))
	if key!=_signal_at:
		_signal_at=key
		var on: Node=_road(int(best.road)); var side_road: Node=_road(int(best.other))
		for k in 3:
			var w: Node=on; var s: float; var dir: int
			if k<2: dir=1 if k==0 else -1; s=float(best.s)-15.0*float(dir)
			else: w=side_road; dir=1 if bool(best.tail) else -1; s=float(w.total_length)-17.0 if bool(best.tail) else 17.0
			var p: Dictionary=w.pose(s)
			_signals[k].position=Vector3(p.position)+Vector3(p.right)*float(-dir)*(minf(float(p.width),9.0)*0.5+1.1)
			_signals[k].look_at(_signals[k].position+Vector3(p.forward.x,0,p.forward.z)*float(dir),Vector3.UP)
	for k in 3:
		_signals[k].visible=true
		var lamp: String=TrafficRules.light(clock,float(best.s),k==2)
		for colour: String in ["red","amber","green"]: (_signals[k].get_node("lit_"+colour) as Node3D).visible=colour==lamp

## Free models: an arm over the road for the main road, a small post for the side road.
func _make_post(arm: bool) -> Node3D:
	var post:=Node3D.new(); post.name="Signal"; add_child(post)
	var model: Node3D=(SIGNAL_ARM if arm else SIGNAL_POST).instantiate(); model.name="Model"; post.add_child(model)
	if arm: model.scale=Vector3(-1,1,1) # we keep left, so the arm reaches to the right
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		m.mesh=_dark_lamps(m.mesh); m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The heads: middle of the amber lamp, distance between lamps, size.
	var heads: Array=[[Vector3(0,2.60,0.47),0.36,0.15],[Vector3(3.0,4.40,0.47),0.36,0.15]] if arm else [[Vector3(0,3.20,0.15),0.27,0.10]]
	for lamp: Array in [["red",Color("#ff3b2e"),1.0],["amber",Color("#ffb52e"),0.0],["green",Color("#3fe07a"),-1.0]]:
		var lit:=Node3D.new(); lit.name="lit_"+str(lamp[0]); lit.visible=false; post.add_child(lit)
		var glow:=StandardMaterial3D.new(); glow.albedo_color=lamp[1]; glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		for head: Array in heads:
			var m:=MeshInstance3D.new(); var ball:=SphereMesh.new(); ball.radius=head[2]; ball.height=float(head[2])*0.8; ball.radial_segments=10; ball.rings=4; m.mesh=ball
			m.material_override=glow; m.rotation.x=PI*0.5; m.position=Vector3(head[0])+Vector3(0,float(lamp[2])*float(head[1]),0); m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lit.add_child(m)
	# The line to stop at, painted across our half of the road.
	var line:=MeshInstance3D.new(); var stripe:=BoxMesh.new(); stripe.size=Vector3(3.4,0.02,0.40); line.mesh=stripe; line.position=Vector3(2.9,0.045,0)
	var white:=StandardMaterial3D.new(); white.albedo_color=Color("#e8e6dc"); line.material_override=white; line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; post.add_child(line)
	return post

## The lamps of the models always shine; here they are dark glass, and only the lit one glows.
func _dark_lamps(mesh: Mesh) -> Mesh:
	var arrays: Array=mesh.surface_get_arrays(0); var list: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	for n in list.size():
		if list[n].s>0.5 and list[n].v>0.4: list[n]=Color(list[n].r*0.3,list[n].g*0.3,list[n].b*0.3)
	arrays[Mesh.ARRAY_COLOR]=list
	var made:=ArrayMesh.new(); made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); made.surface_set_material(0,mesh.surface_get_material(0))
	return made
