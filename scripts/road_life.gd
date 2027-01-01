class_name RoadLife
extends Node3D
## People beside the road and animals that cross it, a few near the truck and none elsewhere.
## Animals wait at the edge for fast vehicles, run from the horn and always get away: a careless
## driver pays a small fine and gets a dent, nothing worse is shown.
## Goats and buffalo are part of the project. The other animals stay out of the public files
## (tools/get_private_models.sh); without them only goats and buffalo cross.

const FOLDER: String = "res://assets/models/"
const MEN: Array[String] = ["farmer","man_white_polo","old_man_straw_hat","old_woman","woman_purple","worker_blue_shirt","driver_white_shirt","mechanic_navy"]
const BUSY: Dictionary = {"house":3,"market":3,"school":3,"hotel":2,"camp":2,"farm":2,"dairy":2,"village_store":2,"city_store":2,"pump":1,"clinic":2}
## Which animals live in each region.
const ANIMALS: Array = [["cow_brown","goat"],["donkey","goat"],["cow_brown","dog_brown"],["cow_brown","deer"],["horse","dog_husky"],["cow_brown","buffalo","goat"],["buffalo","dog_brown"],["donkey","goat"],["dog_brown","goat"],["cow_brown","buffalo"]]
const GOATS: Array[String] = ["goat_white","goat_black","goat_brown_kid"]
const HAMLET: int = 100000 # ids of settlements begin here, those of stops are small
const REACH: float = 120.0 # m, people further away are not there
const EVERY := Vector2(650.0,1300.0) # m of driving between two crossings
const WALK: float = 0.95
const RUN: float = 4.2

var events: Array[Dictionary] = [] # {"kind":"animal","fine"} for the game to tell and charge
var share: float = 1.0 # automatic graphics leaves people out first
var _world: Node
var _people: Dictionary = {} # place id -> nodes
var _herd: Array[Dictionary] = [] # node, player, s, lat, to, wait, mood, half
var _road: int = 0
var _left: float = 500.0 # m until the next crossing
var _was: Vector2 = Vector2.ZERO
var _look: float = 0.0
var _scenes: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func setup(world: Node) -> void:
	_world = world; clear()
	for file: String in MEN: _scene("people/"+file)
	for file: String in ANIMALS[int(world.region_id)]:
		for one: String in (GOATS if file=="goat" else [file] as Array[String]): _scene(_path(one))

## The next region: its people and animals are read one at a time while the truck is in the tunnel.
func move_over(world: Node) -> void:
	_world = world; clear()
	for file: String in _scenes.keys():
		if not file.begins_with("people/"): _scenes.erase(file)

func files() -> Array[String]:
	var out: Array[String] = []
	for file: String in ANIMALS[int(_world.region_id)]:
		for one: String in (GOATS if file=="goat" else [file] as Array[String]): out.append(_path(one))
	return out

func clear() -> void:
	for id: int in _people.keys(): _send_home(id)
	_drop_herd(); events.clear(); _left = _rng.randf_range(350.0,800.0); _road = -1

func _scene(path: String) -> PackedScene:
	if not _scenes.has(path): _scenes[path] = load(FOLDER+path+".glb") if ResourceLoader.exists(FOLDER+path+".glb") else null
	return _scenes[path]

## Free to publish ones in herd/, the others in the ignored folder.
static func _path(file: String) -> String: return ("herd/" if file.begins_with("goat") or file=="buffalo" else "animals/")+(file if file!="goat" else GOATS[0])

func _make(path: String, anim: String) -> Array:
	var scene: PackedScene = _scene(path)
	if scene==null: return []
	var node: Node3D = scene.instantiate(); add_child(node); node.set_meta("figure",path.get_file()) # its voice, see RoadSounds
	for m: Node in node.find_children("*","MeshInstance3D",true,false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (m as MeshInstance3D).visibility_range_end = REACH
	var players: Array = node.find_children("*","AnimationPlayer",true,false)
	var player: AnimationPlayer = players[0] if not players.is_empty() else null
	if player!=null:
		for a: String in ["idle","idle_2","eat","walk","run"]: if player.has_animation(a): player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		_play(player,anim); player.advance(_rng.randf()*2.0)
	return [node,player]

func _play(player: AnimationPlayer, what: String) -> void:
	if player!=null and player.has_animation(what) and player.current_animation!=what: player.play(what,0.25)

## busy_place = the stop where the truck loads now; its workers are drawn by DockView.
func step(delta: float, truck: Node3D, traffic: Node, busy_place: Dictionary = {}) -> void:
	if int(truck.road_id)!=_road:
		_road = int(truck.road_id); _drop_herd(); _was = Vector2(truck.position.x,truck.position.z); _look = 0.0
	var here := Vector2(truck.position.x,truck.position.z)
	_left -= minf(30.0,here.distance_to(_was)); _was = here
	_look -= delta
	if _look<=0.0: _look = 0.5; _meet_people(truck,busy_place)
	for id: int in _people:
		for one: Array in _people[id]:
			if one[0].position.distance_squared_to(truck.position)<700.0 and int(one[2])==0: _play(one[1],"wave")
			else: _play(one[1],"idle")
	if _herd.is_empty():
		if _left<=0.0 and absf(float(truck.speed_mps))>4.0: _start_crossing(truck)
	else: _step_herd(delta,truck,traffic)

func _meet_people(truck: Node3D, busy_place: Dictionary) -> void:
	var near: Dictionary = {}
	for p: Dictionary in _world.map.place_on(_road):
		var gap: float = absf(float(p.s)-float(truck.distance_m))
		if gap<REACH+20.0 and BUSY.has(p.kind) and not (not busy_place.is_empty() and int(busy_place.road)==_road and absf(float(busy_place.s)-float(p.s))<2.0): near[int(p.id)] = p
	var road: Node = _world.road(_road); var set_up: Array = road.hamlets()
	for n in set_up.size(): if absf(float(set_up[n].s)-float(truck.distance_m))<REACH+10.0: near[HAMLET+n] = set_up[n]
	for id: int in _people.keys(): if not near.has(id): _send_home(id)
	for id: int in near:
		if _people.has(id) or _people.size()>=2: continue
		var p: Dictionary = near[id]; var list: Array = []; var pose: Dictionary
		if id>=HAMLET:
			var spots: Array = Hamlets.people(road,p)
			for n in roundi(float(spots.size())*share):
				var figure: Array = _make("people/"+MEN[(id*3+n*5+_road)%MEN.size()],"idle")
				if figure.is_empty(): continue
				figure[0].position = spots[n].at; figure[0].rotation.y = atan2(spots[n].to.x,spots[n].to.z)+_rng.randf_range(-1.2,1.2); figure.append(n); list.append(figure)
			_people[id] = list; continue
		for n in roundi(float(BUSY[p.kind])*share):
			var s: float = float(p.s)+[-6.5,7.5,3.0][n]; pose = road.pose(s)
			var made: Array = _make("people/"+MEN[(id*3+n*5)%MEN.size()],"idle")
			if made.is_empty(): continue
			made[0].position = pose.position+pose.right*float(p.side)*(float(pose.width)*0.5+4.7-0.5*float(n%2))
			var to: Vector3 = -pose.right*float(p.side); made[0].rotation.y = atan2(to.x,to.z)+_rng.randf_range(-0.6,0.6)
			made.append(n); list.append(made)
		_people[id] = list

func _send_home(id: int) -> void:
	for one: Array in _people[id]: if is_instance_valid(one[0]): one[0].queue_free()
	_people.erase(id)

func _drop_herd() -> void:
	for a: Dictionary in _herd: if is_instance_valid(a.node): a.node.queue_free()
	_herd.clear()

## Looks ahead for a place where one side of the road is open; animals come from there.
func _start_crossing(truck: Node3D) -> void:
	_left = 60.0 # looks again a little later when nothing fits here
	var road: Node = _world.road(_road); var way: float = signf(float(truck.speed_mps)*cos(float(truck.heading_error)))
	var names: Array = (ANIMALS[int(_world.region_id)] as Array).filter(func(f: String) -> bool: return _scene(_path(f))!=null)
	if names.is_empty(): _left = 5000.0; return
	for ahead in range(100,215,8):
		var s: float = float(truck.distance_m)+way*float(ahead)
		if s<60.0 or s>float(road.total_length)-60.0 or road.in_junction(s) or not road.bridge_info(s).is_empty() or not road.turning_bay_info(s).is_empty(): continue
		var half: float = float(road.pose(s).width)*0.5; var free: Vector2 = road.edge_limits(s)
		var side: float = 1.0 if free.y>half+1.6 else (-1.0 if -free.x>half+1.6 else 0.0)
		if side==0.0: continue
		var file: String = names[_rng.randi_range(0,names.size()-1)]
		for n in (1 if file.begins_with("dog") else (_rng.randi_range(2,4) if file=="goat" else _rng.randi_range(1,3))):
			var made: Array = _make(_path(GOATS[n%3] if file=="goat" else file),"eat")
			if made.is_empty(): return
			var start: float = side*(half+1.5+0.4*float(n%2))
			_herd.append({"node":made[0],"player":made[1],"s":s+float(n)*2.6*way,"lat":start,"to":-side*(half-0.7),"wait":float(n)*1.3,"mood":"wait","half":half,"told":false})
		_left = _rng.randf_range(EVERY.x,EVERY.y); return

## The horn: everybody on the road hurries.
func horn(truck: Node3D) -> void:
	for a: Dictionary in _herd:
		if a.mood=="walk" and absf(float(a.s)-float(truck.distance_m))<60.0: a.mood = "run"

func _step_herd(delta: float, truck: Node3D, traffic: Node) -> void:
	var road: Node = _world.road(_road); var gone: int = 0
	for a: Dictionary in _herd:
		var gap: float = absf(float(a.s)-float(truck.distance_m)); var speed: float = absf(float(truck.speed_mps))
		if gap>240.0: gone += 1
		match str(a.mood):
			"wait":
				# Sets off when the truck can still stop comfortably, and not in front of others.
				if gap<95.0 and gap>speed*speed/5.0+speed*1.2+6.0 and _clear(traffic,a): a.wait -= delta
				elif gap<20.0 and speed<1.0: a.wait -= delta
				if float(a.wait)<=0.0: a.mood = "walk"
			"walk","run":
				var step: float = (RUN if a.mood=="run" else WALK)*delta
				a.lat = move_toward(float(a.lat),float(a.to),step)
				if absf(float(a.lat)-float(a.to))<0.02: a.mood = "away"
				elif gap<speed*0.9+3.5 and speed>2.0: a.mood = "run"
			"away": a.s = float(a.s)+0.5*delta*(1.0 if int(a.node.get_index())%2==0 else -1.0)
		var pose: Dictionary = road.pose(clampf(float(a.s),0.0,float(road.total_length)))
		var node: Node3D = a.node; node.position = pose.position+pose.right*float(a.lat)
		var look: Vector3 = pose.right*signf(float(a.to)-float(a.lat)) if a.mood in ["walk","run"] else pose.forward*(1.0 if int(node.get_index())%2==0 else -1.0)
		node.rotation.y = lerp_angle(node.rotation.y,atan2(look.x,look.z),1.0-exp(-5.0*delta))
		_play(a.player,{"wait":"eat","walk":"walk","run":"run","away":"walk"}[a.mood])
		if a.mood!="wait" and not a.told and _touches(truck,node.position): _hit(a,truck)
	if gone==_herd.size(): _drop_herd()

func _clear(traffic: Node, a: Dictionary) -> bool:
	if traffic==null: return true
	for i in traffic.actors.size():
		if traffic.actors[i].visible and traffic.actors[i].position.distance_to(a.node.position)<38.0 and absf(float(traffic.speeds[i]))>2.0: return false
	return true

func _touches(truck: Node3D, at: Vector3) -> bool:
	var own: Vector3 = truck.global_transform.affine_inverse()*at
	return absf(own.x)<float(truck.get_vehicle_width())*0.5+0.35 and absf(own.z)<float(truck.get_vehicle_length())*0.5+0.7 and absf(own.y)<2.5

func _hit(a: Dictionary, truck: Node3D) -> void:
	a.told = true; a.mood = "run"
	var speed: float = absf(float(truck.speed_mps))
	if speed<1.2: return
	truck.apply_collision_impulse(Vector2(-signf(float(truck.speed_mps)*cos(float(truck.heading_error)))*minf(speed*0.35,2.5),0.0),Vector2.ZERO,speed,0.02*float(truck.get_gross_mass_kg())*speed)
	events.append({"kind":"animal","fine":60})
