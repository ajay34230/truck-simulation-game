class_name RoadEvents
extends Node3D
## Something that happens on the way: a broken-down truck in the lane, a closed road with a
## detour, or a check post with a weighbridge. A mission has one of them or none. Which and
## where follows from the trip's id, so a saved trip meets the same thing again.

const Map = preload("res://scripts/road_map.gd")
const Vehicles = preload("res://scripts/traffic_fleet.gd")
const FOLDER: String = "res://assets/models/"
const SHOWN: float = 420.0 # m, things further away are not built
const HELP_PAY: int = 70
const HELP_SECONDS: float = 5.0
const CHECK_SECONDS: float = 3.0
const NO_STOP_FINE: int = 120
const LOOSE_FINE: int = 40
const TELL: float = 650.0 # m before the turn-off a closed road is announced
const DETOUR_PAY: float = 0.11 # coins for each extra metre

var event: Dictionary = {} # kind, region, road, s, dir and what the kind needs
var done: bool = false # helped, checked or fined; saved with the trip
var known: bool = false # the closed road has been announced
var news: Array[Dictionary] = [] # {"text","coins"} for the game to tell; coins may be a fine
var busy: float = 0.0 # seconds of helping or weighing so far
var helping: bool = false
var _world: Node
var _nodes: Array[Node3D] = []
var _cones: Array[Dictionary] = []
var _player: AnimationPlayer
var _fleet := Vehicles.new()
var _clock: float = 0.0
var _front: float = -1.0e9 # metres of the truck's nose past the line, last step

func clear() -> void:
	_take_down(); event = {}; done = false; known = false; news.clear(); busy = 0.0; helping = false; _front = -1.0e9

func setup(world: Node, job: Dictionary, id: String, force: String = "") -> void:
	clear(); _world = world
	if job.has("start"): event = plan(world,job,hash(id),force)

## The parts of the trip inside its first region: [from, to, way].
static func parts(job: Dictionary) -> Array:
	var out: Array = []; var from: Dictionary = job.start; var map: RoadMap = Map.of(int(job.region))
	for stop: Dictionary in job.stops:
		if int(stop.region)!=int(job.region): break
		var w: Dictionary = map.way(from,stop)
		if float(w.get("length",0.0))>1.0: out.append([from,stop,w])
		from = stop
	return out

static func plan(world: Node, job: Dictionary, number: int, force: String = "") -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = number
	var roll: float = rng.randf(); var kind: String = force
	if kind.is_empty(): kind = "" if roll<0.38 else ("breakdown" if roll<0.60 else ("check" if roll<0.75 else "closed"))
	if kind.is_empty() or kind=="closed" and bool(job.get("fast",false)): return {}
	var map: RoadMap = Map.of(int(job.region)); var list: Array = parts(job)
	for tries in (60 if kind=="closed" else 26):
		if list.is_empty(): break
		var part: Array = list[rng.randi_range(0,list.size()-1)]
		var gone: float = rng.randf_range(500.0,maxf(501.0,float(part[2].length)-250.0))
		if gone>float(part[2].length)-200.0: continue
		var spot: Dictionary = {}; var left: float = gone
		for leg: Dictionary in part[2].legs:
			var long: float = absf(float(leg.to)-float(leg.from)); var dir: float = signf(float(leg.to)-float(leg.from))
			if left<=long: spot = {"road":int(leg.road),"s":float(leg.from)+dir*left,"dir":int(dir)}; break
			left -= long
		if spot.is_empty() or not _fits(world,map,spot): continue
		var out: Dictionary = {"kind":kind,"region":int(job.region),"road":spot.road,"s":spot.s,"dir":spot.dir}
		if kind=="closed":
			var other: Dictionary = map.way(part[0],part[1],spot)
			if other.is_empty(): continue
			var extra: float = float(other.length)-float(part[2].length)
			if extra>3500.0 or extra<1.0: continue
			var turn: Dictionary = _parting(part[2],other)
			if turn.is_empty() or map.distance(part[0],turn)<350.0: continue
			out.extra = extra; out.turn = turn
		elif kind=="breakdown": out.vehicle = ["box_truck_small","indian_truck","mini_truck_yellow","tipper_truck"][rng.randi_range(0,3)]; out.colour = rng.randi_range(0,3)
		return out
	return {}

## Plain, wide, fairly straight road, away from bridges, junctions, bays and yards.
static func _fits(world: Node, map: RoadMap, spot: Dictionary) -> bool:
	var road: Node = world.road(int(spot.road)); var s: float = float(spot.s)
	if s<120.0 or s>float(road.total_length)-120.0: return false
	for p: Dictionary in map.place_on(int(spot.road)): if absf(float(p.s)-s)<90.0: return false
	var first: Dictionary = road.pose(s-70.0); var last: Dictionary = road.pose(s+70.0)
	if absf(Vector2(first.forward.x,first.forward.z).angle_to(Vector2(last.forward.x,last.forward.z)))>0.45: return false
	for d in range(-60,61,10):
		var at: float = s+float(d)
		if road.in_junction(at) or not road.bridge_info(at).is_empty() or not road.turning_bay_info(at).is_empty() or not road.branch_info(at).is_empty() or road._is_tunnel(at) or float(road.pose(at).width)<6.4: return false
	return true

## Where the detour leaves the old way: a place just before the turn.
static func _parting(old: Dictionary, new: Dictionary) -> Dictionary:
	for i in mini(old.legs.size(),new.legs.size()):
		var a: Dictionary = old.legs[i]; var b: Dictionary = new.legs[i]
		if int(a.road)!=int(b.road): return {"road":int(old.legs[i-1].road),"s":float(old.legs[i-1].to),"dir":int(signf(float(old.legs[i-1].to)-float(old.legs[i-1].from)))} if i>0 else {}
		if absf(float(a.to)-float(b.to))>1.0:
			var dir: float = signf(float(a.to)-float(a.from))
			if dir!=signf(float(b.to)-float(b.from)): return {}
			return {"road":int(a.road),"s":float(a.to) if (float(a.to)-float(b.to))*dir<0.0 else float(b.to),"dir":int(dir)}
	return {}

## The closed spot, for finding the way; {} as long as nobody has said it.
func closed() -> Dictionary: return event if known and event.get("kind","")=="closed" and int(event.region)==int(_world.region_id) else {}

func detour_pay() -> int: return roundi(float(event.get("extra",0.0))*DETOUR_PAY/10.0)*10 if known else 0

func here(truck: Node3D) -> bool: return not event.is_empty() and int(event.region)==int(_world.region_id) and int(truck.road_id)==int(event.road)

## Metres still to go to it, in the direction of the trip; big when it is on another road.
func ahead(truck: Node3D) -> float: return (float(event.s)-float(truck.distance_m))*float(event.dir) if here(truck) else 1.0e9

func can_help(truck: Node3D) -> bool:
	return event.get("kind","")=="breakdown" and not done and not helping and absf(ahead(truck))<26.0 and absf(float(truck.speed_mps))<1.0

func help() -> void: helping = true; busy = 0.0

## What the driver should read now, or "".
func words(truck: Node3D) -> String:
	if event.is_empty(): return ""
	var gap: float = ahead(truck)
	match str(event.kind):
		"breakdown":
			if helping: return "Helping the driver. Stay stopped."
			if gap>-26.0 and gap<26.0 and not done: return "A driver needs help. Stop here if you like."
			if gap>=26.0 and gap<300.0: return "Broken-down truck ahead. Go round it slowly."
		"check":
			if done: return ""
			if busy>0.0: return "Weighing the truck. Stay stopped."
			if gap>-8.0 and gap<350.0: return "Check post ahead. Stop at the white line."
		"closed":
			if known and gap>0.0 and gap<250.0: return "Road closed. Turn round and take the detour."
	return ""

func step(delta: float, truck: Node3D, traffic: Node, loose: bool) -> void:
	truck.barriers = []; if traffic!=null: traffic.still = []
	if event.is_empty() or _world==null: return
	if int(event.region)!=int(_world.region_id): _take_down(); return
	_clock -= delta
	if _clock<=0.0:
		_clock = 0.5
		if event.kind=="closed" and not known: _watch_turn(truck)
		var road: Node = _world.road(int(event.road))
		if Vector3(road.pose(float(event.s)).position).distance_to(truck.position)<SHOWN:
			if _nodes.is_empty(): _build()
		elif not _nodes.is_empty(): _take_down()
	if _nodes.is_empty(): return
	_touch_cones(truck)
	var gap: float = ahead(truck); var speed: float = absf(float(truck.speed_mps))
	match str(event.kind):
		"breakdown":
			var size: Dictionary = Vehicles.TYPES[event.vehicle]; var lane: float = float(event.lane)
			if here(truck): truck.barriers = _box(float(event.s),lane,float(size.length)*0.5,float(size.width)*0.5)
			if traffic!=null: traffic.still = [{"road":event.road,"s":event.s,"lane":lane,"length":size.length,"width":size.width,"wall":false,"dir":event.dir}]
			if helping:
				if speed>1.2 or absf(gap)>30.0: helping = false; news.append({"text":"You drove off before the work was done.","coins":0})
				else:
					busy += delta
					if busy>=HELP_SECONDS: helping = false; done = true; news.append({"text":"The driver thanks you and gives you %d coins.","coins":HELP_PAY})
			if _player!=null and not helping: _play("wave" if gap>-10.0 and gap<90.0 else "idle")
			elif _player!=null: _play("point")
		"closed":
			if here(truck): truck.barriers = _box(float(event.s),0.0,2.6,float(event.half)+0.8)
			if traffic!=null: traffic.still = [{"road":event.road,"s":event.s,"lane":0.0,"length":5.2,"width":12.0,"wall":true,"dir":0}]
		"check":
			if done or not here(truck): return
			var nose: float = float(truck.get_vehicle_length())*0.5-gap
			var way: float = float(truck.speed_mps)*cos(float(truck.heading_error))*float(event.dir)
			if nose>-9.0 and nose<2.5 and speed<0.6:
				busy += delta
				if busy>=CHECK_SECONDS:
					done = true
					if loose: news.append({"text":"Check post: the load is loose. Fine %d coins.","coins":-LOOSE_FINE})
					else: news.append({"text":"Check post: %.1f t. All in order, drive on.","tons":float(truck.get_gross_mass_kg())/1000.0,"coins":0})
			else: busy = 0.0
			if not done and _front<=4.0 and nose>4.0 and way>0.5: done = true; news.append({"text":"You passed the check post without stopping. Fine %d coins.","coins":-NO_STOP_FINE})
			_front = nose

## Says that the road is closed when the truck comes near the turn-off.
func _watch_turn(truck: Node3D) -> void:
	var turn: Dictionary = event.turn; var near: bool = false
	if int(truck.road_id)==int(turn.road):
		var gap: float = (float(turn.s)-float(truck.distance_m))*float(turn.dir); near = gap<TELL and gap>-60.0
	if near or absf(ahead(truck))<320.0:
		known = true; news.append({"text":"The road ahead is closed. Follow the detour on the map.","coins":0})

## A solid box on the road as four lines in map metres, for the truck.
func _box(s: float, lane: float, half_long: float, half_wide: float) -> Array:
	var pose: Dictionary = _world.road(int(event.road)).pose(s)
	var c := Vector2(pose.position.x,pose.position.z); var f := Vector2(pose.forward.x,pose.forward.z).normalized(); var r := Vector2(-f.y,f.x)
	c += r*lane
	var a: Vector2 = c-f*half_long-r*half_wide; var b: Vector2 = c+f*half_long-r*half_wide; var d: Vector2 = c+f*half_long+r*half_wide; var e: Vector2 = c-f*half_long+r*half_wide
	return [[a,b,str(event.kind)],[b,d,str(event.kind)],[d,e,str(event.kind)],[e,a,str(event.kind)]]

func _take_down() -> void:
	for n: Node3D in _nodes: if is_instance_valid(n): n.queue_free()
	_nodes.clear(); _cones.clear(); _player = null

## Puts a free model beside or on the road: along in the trip's direction, lat to its right.
func _stand(path: String, along: float, lat: float, turn: float = 0.0) -> Node3D:
	if not ResourceLoader.exists(FOLDER+path+".glb"): return null
	var node: Node3D = (load(FOLDER+path+".glb") as PackedScene).instantiate()
	_place(node,along,lat,turn); return node

func _place(node: Node3D, along: float, lat: float, turn: float) -> void:
	var dir: float = float(event.dir); var pose: Dictionary = _world.road(int(event.road)).pose(float(event.s)+along*dir)
	add_child(node); _nodes.append(node)
	node.position = pose.position+pose.right*lat*dir
	var f: Vector3 = pose.forward*dir; node.basis = Basis.looking_at(Vector3(f.x,0.0,f.z).normalized().rotated(Vector3.UP,turn))
	for m: Node in node.find_children("*","MeshInstance3D",true,false): (m as MeshInstance3D).visibility_range_end = SHOWN

func _cone(along: float, lat: float) -> void:
	var node: Node3D = _stand("roadside/traffic_cone",along,lat)
	if node!=null: _cones.append({"node":node,"down":false})

func _build() -> void:
	var half: float = float(_world.road(int(event.road)).pose(float(event.s)).width)*0.5; event.half = half
	match str(event.kind):
		"breakdown":
			# In the trip's own lane, as far to the edge as it could roll. Traffic keeps left.
			var wide: float = float(Vehicles.TYPES[event.vehicle].width)
			event.lane = -(half-wide*0.5+0.35)*float(event.dir)
			_fleet.region = int(event.region); var truck: Node3D = _fleet.build(str(event.vehicle),int(event.colour)); _place(truck,0.0,-(half-wide*0.5+0.35),0.03)
			for i in 5: _cone(-11.0-float(i)*5.0,-half+wide*0.95-float(i)*0.5)
			_stand("roadside/warning_sign",-48.0,-half-1.2)
			_person("driver_white_shirt",-5.5,-half-0.6,PI)
		"closed":
			for way: float in [-1.0,1.0]:
				var lat: float = -half+0.8
				while lat<half-0.3: _stand("roadside/roadworks_sawhorse",2.2*way,lat,0.0 if way<0.0 else PI); lat += 1.5
				for i in 3: _cone(way*(6.0+float(i)*3.0),(-half+0.6+float(i)*half*0.6)*-way)
				_stand("roadside/warning_sign",way*70.0,half*way+1.2*way,0.0 if way<0.0 else PI)
			_person("road_marshal",-1.0,-half-0.5,PI)
			var turn: Dictionary = event.turn; var road: Node = _world.road(int(turn.road)); var pose: Dictionary = road.pose(clampf(float(turn.s)-34.0*float(turn.dir),0.0,float(road.total_length)))
			var sign: Node3D = _stand("roadside/roadworks_detour_sign",0.0,0.0)
			if sign!=null:
				sign.position = pose.position-pose.right*float(turn.dir)*(float(pose.width)*0.5+1.0)
				sign.basis = Basis.looking_at(Vector3(pose.forward.x,0.0,pose.forward.z).normalized()*float(turn.dir))
		"check":
			# A narrowed lane, a white line on the paving and an officer beside it.
			for i in 4: _cone(-16.0+float(i)*4.0,0.15)
			for i in 3: _cone(3.0+float(i)*4.0,0.15)
			_stand("roadside/roadworks_sawhorse",0.5,-half-0.9)
			_stand("roadside/warning_sign",-60.0,-half-1.2)
			_stand("roadside/street_lamp",4.0,-half-2.6,-PI*0.5)
			_person("road_marshal",-1.5,-half-0.7,PI)
			var line := MeshInstance3D.new(); var flat := BoxMesh.new(); flat.size = Vector3(half-0.3,0.02,0.45)
			var white := StandardMaterial3D.new(); white.albedo_color = Color(0.93,0.93,0.9); flat.material = white; line.mesh = flat
			_place(line,0.0,-half*0.5,0.0); line.position.y += 0.03
			var plate := MeshInstance3D.new(); var deck := BoxMesh.new(); deck.size = Vector3(half-0.5,0.02,9.0)
			var grey := StandardMaterial3D.new(); grey.albedo_color = Color(0.42,0.44,0.46); deck.material = grey; plate.mesh = deck
			_place(plate,-5.0,-half*0.5,0.0); plate.position.y += 0.02

func _person(file: String, along: float, lat: float, turn: float) -> void:
	var node: Node3D = _stand("people/"+file,along,lat,turn+PI) # people look the other way in their files
	if node==null: return
	for p: Node in node.find_children("*","AnimationPlayer",true,false): _player = p
	if _player!=null:
		for a: String in ["idle","wave","point"]: if _player.has_animation(a): _player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		_play("idle")

func _play(what: String) -> void:
	if _player.has_animation(what) and _player.current_animation!=what: _player.play(what,0.25)

## A cone falls over when the truck runs into it.
func _touch_cones(truck: Node3D) -> void:
	for c: Dictionary in _cones:
		if c.down: continue
		var own: Vector3 = truck.global_transform.affine_inverse()*Vector3(c.node.position)
		if absf(own.x)<float(truck.get_vehicle_width())*0.5+0.1 and absf(own.z)<float(truck.get_vehicle_length())*0.5+0.1 and absf(own.y)<2.0:
			c.down = true
			var push: Vector3 = truck.global_transform.basis*Vector3(signf(own.x)*1.6,0.0,-signf(float(truck.speed_mps))*0.8)
			if is_inside_tree():
				var move: Tween = create_tween().set_parallel(true)
				move.tween_property(c.node,"position",c.node.position+push+Vector3.UP*0.16,0.35); move.tween_property(c.node,"rotation:x",PI*0.5,0.3)
			news.append({"text":"","sound":"hit","coins":0})
