class_name ServiceCentre
extends Node3D
## A visit to a service centre: the truck rolls in, the door closes behind it, the player picks the
## work, it is done, and the far door opens. main.gd asks this node what to do each step; the
## building is service_hall.gd, the work and its price service_orders.gd, the page service_page.gd.
const Hall = preload("res://scripts/service_hall.gd")
const Orders = preload("res://scripts/service_orders.gd")
const Page = preload("res://scripts/service_page.gd")
const Guide = preload("res://scripts/trip_guide.gd")
const NEAR: float = 170.0 # m along the road where doors and people exist
const DOOR_SECONDS: float = 1.5
const TOW_PER_KM: float = 12.0
const TOW_SECONDS: float = 240.0

## "" nothing, "in" rolling to the middle, "closing", "choose", "work", "opening", "out" until the hall is empty
var stage: String = ""
var place: Dictionary = {}
var order: Dictionary = Orders.empty()
var goal: Dictionary = {} # the centre the player wants to be led to
var count: int = 0 # orders on this trip
var work_time: float = 0.0
var work_total: float = 1.0
var jobs: Array = [] # the lines of the running order
var hint: String = ""
var guide := Guide.new()
var _game: Node
var _at: Transform3D
var _doors: Array[MeshInstance3D] = []
var _open: Array[float] = [1.0,1.0] # by door of the road: 0 = lower metres, 1 = higher
var _want: Array[float] = [1.0,1.0]
var _clock: float = 0.0
var _way: float = 1.0 # +1 when the truck goes through towards higher metres
var _people: Array = []
var _light: OmniLight3D
var _spark: OmniLight3D
var _look: ServiceLook
var _mud: float = 0.0 # dirt on the truck when the wash began
var _before: Dictionary = {} # looks before the order, for the moment the parts change
var _changed: bool = false
var _tried: Dictionary = {} # what the truck shows on trial while choosing
var _line_clock: float = 0.0
var _line := PackedVector2Array()

func setup(game: Node) -> void: _game = game; name = "ServiceCentre"

## A new trip, or the menu.
func reset() -> void:
	stage = ""; order = Orders.empty(); goal = {}; count = 0; jobs.clear(); _tried = {}; guide.clear(); _line = PackedVector2Array()
	_drop()

func holds() -> bool: return stage in ["closing","choose","work","opening"]
func active() -> bool: return not stage.is_empty()

# ---------------------------------------------------------------- where

func _truck() -> Node: return _game.truck
func _on_trip() -> bool: return _game.delivery_phase in ["pickup","drive","quick"]
## The truck in the building's metres: x along it, z away from the road.
func _spot() -> Vector3: return _at.affine_inverse()*(_truck().global_position as Vector3)
func _inside(p: Vector3, room: float = 0.0) -> bool: return absf(p.x) < Hall.HALF+room and p.z > Hall.LANE.x-0.6 and p.z < Hall.KERB+0.3

func _look_for() -> void:
	var truck: Node = _truck(); var best: Dictionary = {}
	if int(truck.branch_id) == 0:
		for p: Dictionary in _game.world.map.place_on(int(truck.road_id)):
			if str(p.kind) == "service" and absf(float(p.s)-float(truck.distance_m)) < NEAR: best = p
	if best.is_empty():
		if not place.is_empty(): _drop()
	elif place.is_empty() or int(best.id) != int(place.id) or not is_same(best,place): _drop(); _build(best)

func _dress_up() -> void:
	if _look==null and not place.is_empty() and ServiceLook.loaded(): _look = ServiceLook.new(); add_child(_look); _look.setup(int(_game.world.region_id))

func _drop() -> void:
	if not place.is_empty() and is_instance_valid(_game.world): _shut(0,false); _shut(1,false)
	for n: Node in get_children(): remove_child(n); n.queue_free()
	place = {}; _doors.clear(); _people.clear(); _light = null; _spark = null; _look = null; _open = [1.0,1.0]; _want = [1.0,1.0]

func _shut(which: int, yes: bool) -> void:
	var road: Node = _game.world.road(int(place.road))
	if road.roadside != null: road.roadside.shut_door(float(place.s),which,yes)

func _build(p: Dictionary) -> void:
	place = p; var road: Node = _game.world.road(int(p.road)); _at = Hall.frame(road,p); global_transform = _at
	for which in 2:
		var door := MeshInstance3D.new(); door.name = "Door%d"%which; door.mesh = SceneKit.parts("workshop/shutter")[0][0]
		var look: StandardMaterial3D = door.mesh.surface_get_material(0).duplicate(); look.cull_mode = BaseMaterial3D.CULL_DISABLED; look.texture_repeat = false; door.material_override = look
		door.rotation.y = PI*0.5; door.position = Vector3(Hall.door_x(p,which)*0.985,0,(Hall.LANE.x+Hall.LANE.y)*0.5); add_child(door); _doors.append(door)
		var board := Label3D.new(); board.text = tr("SERVICE"); board.font = RoadSign._letters(); board.font_size = RoadSign.SIZE; board.pixel_size = float(RoadSign.fit_words([board.text],Vector2(3.4,0.78),0.8).pixel); board.outline_size = 14; board.modulate = Color("#ffcf4a"); board.outline_modulate = Color("#1a2328")
		var e: float = signf(Hall.door_x(p,which)); board.rotation.y = e*PI*0.5; board.position = Vector3(e*(Hall.HALF+0.16),4.95,Hall.MIDDLE+0.75); board.visibility_range_end = 150.0; add_child(board)
	for e: float in [-1.0,1.0]: # the board beside the way out, readable from both sides
		var words := Label3D.new(); var said: Dictionary = RoadSign.fit_words([tr("SERVICE"),tr("Repair")+" · "+tr("Tyres"),tr("Paint")+" · "+tr("Upgrade")],Vector2(2.6,1.2),0.40); words.text = said.text; words.font = RoadSign._letters(); words.font_size = RoadSign.SIZE; words.pixel_size = said.pixel; words.shaded = true; words.outline_size = 0; words.modulate = Color("#1f3f7a"); words.double_sided = false
		var turn := Basis(Vector3.UP,Hall.BOARD.z+(0.0 if e > 0.0 else PI)); words.transform = Transform3D(turn,Vector3(Hall.BOARD.x,1.05,Hall.BOARD.y)+turn.z*0.34+turn.x*0.30*-e); words.visibility_range_end = 70.0; add_child(words)
	_light = OmniLight3D.new(); _light.position = Vector3(0,4.3,4.6); _light.omni_range = 13.0; _light.light_energy = 1.1; _light.light_color = Color("#fff1d6"); _light.shadow_enabled = false; _light.visible = false; add_child(_light)
	_spark = OmniLight3D.new(); _spark.position = Vector3(-1.5,0.9,5.4); _spark.omni_range = 7.0; _spark.light_color = Color("#9fd0ff"); _spark.visible = false; add_child(_spark)
	for n in 2:
		var man: Node3D = (load("res://assets/models/people/%s.glb"%["mechanic_navy","worker_blue_shirt"][n]) as PackedScene).instantiate(); add_child(man)
		var players: Array = man.find_children("*","AnimationPlayer",true,false); var player: AnimationPlayer = players[0] if not players.is_empty() else null
		if player != null:
			for a: String in ["idle","walk","push","wave"]: if player.has_animation(a): player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		for m: Node in man.find_children("*","MeshInstance3D",true,false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		man.position = Vector3(-1.6+3.6*float(n),0.03,Hall.KERB+1.0); man.rotation.y = PI; _people.append([man,player])
	_show_doors()

func _show_doors() -> void:
	for i in _doors.size():
		var down: float = 1.0-_open[i]; var door: MeshInstance3D = _doors[i]
		door.visible = down > 0.02
		door.scale = Vector3(Hall.LANE.y-Hall.LANE.x,Hall.DOOR_HEIGHT*maxf(0.02,down),1.0); door.position.y = Hall.DOOR_HEIGHT*(1.0-down)
		var look: StandardMaterial3D = door.material_override; look.uv1_scale = Vector3(1,maxf(0.02,down),1); look.uv1_offset = Vector3(0,1.0-down,0)

func _move_doors(delta: float) -> void:
	var moved: bool = false
	for i in 2:
		if _open[i] == _want[i]: continue
		_open[i] = move_toward(_open[i],_want[i],delta/DOOR_SECONDS); moved = true
		_shut(i,_open[i] < 0.75)
	if moved: _show_doors()

# ---------------------------------------------------------------- each step

## Called before the truck moves. Gives back [throttle, brake, steer, handbrake]; near the middle of
## the hall the centre's own hands take over, so nobody has to park by eye.
func drive(delta: float, throttle: float, brake: float, steer: float, handbrake: bool) -> Array:
	hint = ""
	_look_for(); _dress_up()
	if place.is_empty() or not _on_trip(): stage = ""; _truck().leave_trailer(false); return [throttle,brake,steer,handbrake]
	var truck: Node = _truck(); var p: Vector3 = _spot(); var side: float = float(place.side)
	var along: float = p.x*side # metres past the middle, counted along the road
	var ahead: float = 1.0 if cos(float(truck.heading_error)) >= 0.0 else -1.0; var speed: float = float(truck.speed_mps)
	var half: float = float(truck.get_vehicle_length())*0.5
	if stage.is_empty():
		# The door towards the truck stands open, the other one is shut.
		var here: int = 0 if along < 0.0 else 1
		if not _inside(p,half): _want[here] = 1.0; _want[1-here] = 0.0
		if _inside(p) and not bool(truck.rolled_over) and absf(sin(float(truck.heading_error))) < 0.45 and speed >= -0.3 and signf(along)*ahead <= 0.0+(1.0 if absf(along) < 1.5 else 0.0): stage = "in"; _way = ahead
		elif along*ahead < 0.0 and absf(p.x) < 34.0 and p.z > -6.0 and absf(speed) < 9.0: hint = "Service centre. Drive in slowly."
	if stage.is_empty() and absf(p.x) > Hall.HALF+16.0: truck.leave_trailer(false)
	if stage == "in":
		truck.leave_trailer(true)
		if not _inside(p,1.0) or speed < -0.8: stage = ""; return [throttle,brake,steer,handbrake]
		hint = "The service centre takes over."
		var left: float = -along*_way; var stop: float = speed*speed/(2.0*3.2)
		steer = _keep_lane(p,side,truck)
		if left > 0.35 and stop < left: throttle = 0.30 if speed < 1.7 else 0.0; brake = 0.0 if speed < 2.6 else 0.35; handbrake = false
		else: throttle = 0.0; brake = 1.0
		if absf(speed) < 0.2 and left < 0.6 and absf(p.x)+half < Hall.HALF-0.2:
			truck.speed_mps = 0.0; truck.lateral_slip_mps = 0.0; _go("closing")
	elif stage == "out":
		if not _inside(p,half+0.8): stage = ""
		elif absf(speed) < 0.3 and absf(p.x) < 3.0: hint = "Drive out, or press the button for more work."
	_move_doors(delta)
	return [throttle,brake,steer,handbrake]

func _keep_lane(p: Vector3, side: float, truck: Node) -> float:
	var off: float = (p.z-Hall.MIDDLE)*side*_way; var turn: float = float(truck.heading_error) if _way > 0.0 else wrapf(float(truck.heading_error)-PI,-PI,PI)
	return clampf((clampf(-off*0.35,-0.35,0.35)-turn)*2.2,-1.0,1.0)

## True while the truck stands inside and the centre is at work; main.gd then moves nothing else.
func step(delta: float) -> void:
	_clock += delta
	match stage:
		"closing":
			_want = [0.0,0.0]
			if _open[0] <= 0.0 and _open[1] <= 0.0 and _clock > DOOR_SECONDS+0.25: _go("choose")
		"work":
			work_time += delta
			if not _changed and work_time >= work_total*0.5: _changed = true; _dress(); _game.sounds.cue("crate",0.6,_game.settings_values)
			if work_time >= work_total:
				if _washed(): _truck().set_dirt(0.0)
				_go("opening")
		"opening":
			if _clock > 0.35: _want[1 if _way > 0.0 else 0] = 1.0
			if _open[1 if _way > 0.0 else 0] >= 1.0 and _clock > DOOR_SECONDS+0.9: _go("out")
	_dress_up(); _move_doors(delta); _act()

func _go(next: String) -> void:
	stage = next; _clock = 0.0
	if is_instance_valid(_light): _light.visible = next in ["choose","work","opening"]
	match next:
		"closing":
			_game.ui.suspend_input(); _game.ui.visible = false
			if is_instance_valid(_game.cockpit): _game.cockpit.set_active(false)
			_hear("door_down")
		"choose": order = Orders.empty(); _tried = {}; _game._open_page("service")
		"work": _game._open_page("service_work")
		"opening": _game.front.hide_menu(); _game.sounds.workshop_stop(); _hear("door_up")
		"out":
			if int(goal.get("id",-1)) == int(place.id): goal = {}; guide.clear()
			_game._resume(); _game._update_camera(1.0,true)
			_game._notify("All done. Drive out carefully." if not jobs.is_empty() else "Drive out carefully.",3.5); jobs.clear()

## The workshop's own sounds. A tool runs on until its work changes.
const HEARD: Dictionary = {"weld":"lift","wheel":"air_gun","tool":"tools","paint":"spray","wash":"wash"}
var _heard: String = ""
var _heard_until: float = 0.0
func _hear(what: String) -> void: _heard_until = work_time+maxf(0.6,_game.sounds.workshop(what,_game.settings_values)); _heard = what
func _hear_work() -> void:
	var what: String = str(HEARD.get(current_kind(),""))
	if what.is_empty() or what == _heard and work_time < _heard_until: return
	if what != _heard: _game.sounds.workshop_stop()
	_hear(what)

## The mechanics: they wait beside the lane and work at the truck; a welding light flickers.
func _act() -> void:
	if _people.is_empty(): return
	var busy: bool = stage == "work"
	for n in 2:
		var man: Node3D = _people[n][0]; var player: AnimationPlayer = _people[n][1]
		var spot := Vector3(-1.4+3.0*float(n),0.03,Hall.KERB-0.15) if busy else Vector3(-1.6+3.6*float(n),0.03,Hall.KERB+1.0)
		var gap: Vector3 = spot-man.position; var far: bool = gap.length() > 0.08
		# One man sits at the wheel he changes; the other holds the tools.
		var wheel: bool = busy and n==0 and current_kind()=="wheel" and _look!=null
		if wheel: var at: Vector3 = _look.wheel_spot(_truck()); spot = Vector3(at.x+0.55,0.03,at.z+1.05); gap = spot-man.position; far = gap.length()>0.08
		if far: man.position += gap.normalized()*minf(gap.length(),1.6*get_physics_process_delta_time())
		var look: Vector3 = gap if far else Vector3(-0.35 if wheel else 0.0,0,-1); man.rotation.y = atan2(look.x,look.z)
		var what: String = "walk" if far else ("sit" if wheel else "push" if busy else "idle")
		if player != null and player.has_animation(what) and player.current_animation != what: player.play(what,0.2)
	var kind: String = current_kind()
	if busy: _hear_work()
	if _look!=null:
		if busy:
			var part: float = _now()[1]; var man: Node3D = _people[0][0]
			if kind=="wash": _truck().set_dirt(_mud*(1.0-smoothstep(0.35,0.95,part)))
			elif _washed() and float(_truck().dirt)>0.0: _truck().set_dirt(0.0)
			var coat: String = str(_game.economy.truck_colors[int(_truck().model_id)])
			_look.show_work(kind,part,man.position,_truck(),Color(coat) if not coat.is_empty() else Color("#d8d8d2"),get_physics_process_delta_time())
			_look.stool.visible = kind=="wheel"; if kind=="wheel": _look.stool.position = man.position+Vector3(0,0,0.12)
		else: _look.rest()
	_spark.visible = busy and kind == "weld" and fposmod(work_time*7.3,1.0) < 0.55
	if _spark.visible: _spark.light_energy = 2.0+2.5*fposmod(work_time*31.7,1.0)

## The kind of work going on now: "weld", "wheel", "tool", "paint" or "". For lights and sounds.
func current_kind() -> String:
	if stage != "work" or jobs.is_empty(): return ""
	return str(jobs[int(_now()[0])][2])

## The first work of each kind gets time to be seen, more of the same kind goes quickly.
func _weights() -> Array:
	var seen: Dictionary = {}; var out: Array = []
	for j: Array in jobs: out.append(0.35 if seen.has(str(j[2])) else 2.6); seen[str(j[2])] = true
	return out

## [number of the job going on, how far it is from 0 to 1]
func _now() -> Array:
	if jobs.is_empty(): return [0,0.0]
	var w: Array = _weights(); var left: float = clampf(work_time/maxf(0.01,work_total),0.0,1.0)*float(w.reduce(func(sum: float, x: float) -> float: return sum+x,0.0))
	for i in w.size():
		if left<float(w[i]) or i==w.size()-1: return [i,clampf(left/float(w[i]),0.0,1.0)]
		left -= float(w[i])
	return [0,0.0]

func _washed() -> bool: return jobs.any(func(j: Array) -> bool: return str(j[2])=="wash")

func current_job() -> String:
	return "" if jobs.is_empty() else str(jobs[int(_now()[0])][0])

# ---------------------------------------------------------------- choosing and paying

func state() -> Dictionary:
	var truck: Node = _truck()
	return {"damage":float(truck.damage),"wear":truck.component_wear.duplicate() if bool(truck.wear_enabled) else {},"dirt":float(truck.dirt),"free":_game.delivery_phase == "quick"}

## What the page shows.
func data() -> Dictionary:
	var e: MountainEconomy = _game.economy; var i: int = int(_truck().model_id); var now: Dictionary = state()
	return {"truck":i,"state":now,"order":order,"price":Orders.price(e,i,order,now),"all":Orders.price(e,i,Orders.repair_all(now),now),"lines":Orders.lines(e,i,order,now),"coins":e.coins,"empty":Orders.lines(e,i,order,now).is_empty()}

## Buttons of the page. Returns true when the page has to be drawn again.
func press(what: String, payload: Dictionary) -> bool:
	if stage == "work" and what == "service_skip": skip(); return false
	if stage != "choose": return false
	var e: MountainEconomy = _game.economy; var i: int = int(_truck().model_id)
	match what:
		"service_toggle":
			var list: String = str(payload.get("list","")); var key: String = str(payload.get("key",""))
			match list:
				"body": order.body = not bool(order.body)
				"wash": order.wash = not bool(order.get("wash",false))
				"parts","levels":
					if (order[list] as Array).has(key): order[list].erase(key)
					else: order[list].append(key)
				"color": order.color = "" if key == str(e.truck_colors[i]) or key == str(order.color) else key
				"looks":
					var id: String = str(payload.get("id","plain"))
					if id == e.extra(i,key) or str(order.looks.get(key,"")) == id: order.looks.erase(key)
					else: order.looks[key] = id
			_try_on(); return true
		"service_all":
			var all: Dictionary = Orders.repair_all(state()); var had: bool = bool(order.body) == bool(all.body) and bool(order.get("wash",false)) == bool(all.wash) and (order.parts as Array).size() == (all.parts as Array).size()
			order.wash = false if had else all.wash; order.body = false if had else all.body; order.parts = [] if had else all.parts
			return true
		"service_start": return not start()
		"service_leave": order = Orders.empty(); jobs.clear(); _try_on(); _go("opening")
	return false

## The truck wears what is ticked, before anything is paid.
func _wanted() -> Dictionary:
	var e: MountainEconomy = _game.economy; var i: int = int(_truck().model_id); var up: Dictionary = e.upgrade_stats(i)
	for c: String in order.levels: up[c] = minf(5.0,float(up.get(c,0))+1.0)
	up.look = up.look.duplicate(); up.look.merge(order.looks,true)
	if not str(order.color).is_empty(): up.color = str(order.color)
	return up

func _try_on() -> void:
	var up: Dictionary = _wanted()
	if up.hash() == _tried.hash(): return
	_tried = up; _truck().refit(up); _game._show_cargo()

func start() -> bool:
	var e: MountainEconomy = _game.economy; var truck: Node = _truck(); var i: int = int(truck.model_id); var now: Dictionary = state()
	var list: Array = Orders.lines(e,i,order,now)
	if list.is_empty(): _game._feedback("Pick some work first."); return false
	if Orders.price(e,i,order,now) > e.coins: _game._feedback("Not enough coins"); return false
	_before = e.upgrade_stats(i)
	var done: Dictionary = Orders.run(e,i,order,now,str(_game.journey_id),count+1)
	if done.is_empty(): _game._feedback("Not enough coins"); return false
	# From here on everything is paid and saved; what follows is only shown.
	count += 1; jobs = list
	truck.damage = float(done.damage)
	_mud = float(truck.dirt) # washed off while the player watches
	if bool(truck.wear_enabled): truck.wear_state(done.wear)
	truck.refit(_before); _tried = {}; _game._show_cargo(); _game._service_states.clear()
	_game._autosave_now()
	work_time = 0.0; work_total = clampf(1.15*_weights().reduce(func(sum: float, w: float) -> float: return sum+w,0.0),4.0,15.0); _changed = false
	_go("work"); return true

func _dress() -> void:
	_truck().refit(_game.economy.upgrade_stats(int(_truck().model_id))); _game._show_cargo()

func skip() -> void:
	if stage != "work": return
	if not _changed: _changed = true; _dress()
	if _washed(): _truck().set_dirt(0.0)
	_go("opening")

## Pressing the button while still standing inside opens the list again.
func again() -> bool:
	if stage != "out" or absf(float(_truck().speed_mps)) > 0.5 or not _inside(_spot()) or absf(_spot().x)+float(_truck().get_vehicle_length())*0.5 > Hall.HALF-0.2: return false
	_truck().speed_mps = 0.0; _go("closing"); return true

# ---------------------------------------------------------------- saving

## Loading a trip that was saved inside: both ways are open and nothing starts by itself.
func resume(saved: int) -> void:
	count = saved; _look_for()
	var truck: Node = _truck()
	if _game.delivery_phase != "quick":
		var late: Dictionary = Orders.missed(_game.economy,int(truck.model_id),str(_game.journey_id),saved)
		if not late.is_empty(): count = int(late.count); truck.damage = float(late.damage); if bool(truck.wear_enabled): truck.wear_state(late.wear)
	if not place.is_empty() and _inside(_spot(),float(truck.get_vehicle_length())*0.5): stage = "out"; _open = [1.0,1.0]; _want = [1.0,1.0]; _shut(0,false); _shut(1,false); _show_doors()

# ---------------------------------------------------------------- the way there

## The nearest centre by road: {"place","way"} or {}.
func nearest() -> Dictionary:
	var truck: Node = _truck(); var map: RoadMap = _game.world.map; var best: Dictionary = {}
	for p: Dictionary in map.places_of("service"):
		var w: Dictionary = map.way({"road":int(truck.road_id),"s":float(truck.distance_m)},p,_game.happenings.closed())
		if not w.is_empty() and (best.is_empty() or float(w.length) < float(best.way.length)): best = {"place":p,"way":w}
	return best

func lead(yes: bool) -> void:
	var found: Dictionary = nearest() if yes else {}
	goal = {} if found.is_empty() else (found.place as Dictionary).merged({"region":int(_game.world.region_id)}); guide.clear(); _line = PackedVector2Array(); _line_clock = 0.0

## Text for the driving screen while the player is led to a centre, else "".
func directions() -> String:
	if goal.is_empty(): return ""
	if int(goal.region) != int(_game.world.region_id): lead(true); return ""
	var truck: Node = _truck(); guide.closed = _game.happenings.closed(); guide.update(int(goal.region),int(truck.road_id),float(truck.distance_m),goal)
	_line_clock -= 1.0
	if _line_clock <= 0.0: _line_clock = 8.0; _line = guide.line(int(goal.region))
	var left: float = guide.left(); var words := func(t: String) -> String: return _game.front.Kit.t(t)
	if left < 60.0: return "Drive into the service centre beside the road."
	if guide.wrong_way(float(truck.speed_mps),float(truck.heading_error)): return "The service centre is the other way."
	var next: Dictionary = guide.turn(int(goal.region))
	if not next.is_empty() and float(next.in) < 450.0 and float(next.side) != 0.0:
		return "%s %d m · %s" % [words.call("Turn left in" if float(next.side) < 0.0 else "Turn right in"),roundi(float(next.in)/10.0)*10,words.call(str(_game.world.map.roads[int(next.road)].name))]
	var miles: bool = int(_game.settings_values.get("distance_units",0)) == 1
	return "%s · %.1f %s" % [words.call("Service centre"),left/(1609.344 if miles else 1000.0),"mi" if miles else "km"]

func line() -> PackedVector2Array: return _line if not goal.is_empty() else PackedVector2Array()

## Coins for a tow truck to the nearest centre; free in free driving, like the other help.
func tow_price() -> int:
	var found: Dictionary = nearest()
	if found.is_empty() or _game.delivery_phase == "quick": return 0
	return TripRules.help_price("repair",float(Fleet.TRUCKS[int(_truck().model_id)].price)*0.25,true)+roundi(float(found.way.length)*0.001*TOW_PER_KM)

## Sets the truck down in front of the nearest centre's door, load and all.
func tow() -> bool:
	var found: Dictionary = nearest()
	if found.is_empty(): return false
	var truck: Node = _truck(); var p: Dictionary = found.place; var road: Node = _game.world.road(int(p.road)); var dir: float = 1.0
	if not (found.way.legs as Array).is_empty() and float(found.way.legs[-1].to) < float(found.way.legs[-1].from): dir = -1.0
	truck.set_road(int(p.road)); truck.reset_at(float(p.s)-dir*(Hall.HALF+float(truck.get_vehicle_length())*0.5+6.0))
	if dir < 0.0: truck.heading_error = PI
	truck.lateral_m = float(p.side)*(road._half_at(float(p.s))+Hall.MIDDLE); truck.settle(road.pose(truck.distance_m))
	stage = ""; goal = {}; _look_for(); return true

# ---------------------------------------------------------------- camera

## Places the camera while the centre has the truck. False = the usual driving camera.
func look(camera: Camera3D) -> bool:
	if not holds() or place.is_empty(): return false
	var out: float = _way*float(place.side) # building x the truck drives towards
	var truck_x: float = _spot().x; var from: Vector3; var to: Vector3
	match stage:
		"closing": from = Vector3(-out*(Hall.HALF+11.0-_clock*0.8),2.6,Hall.MIDDLE-3.6) if out<0.0 else Vector3(-Hall.HALF-9.5+_clock*0.8,2.9,Hall.MIDDLE+1.6); to = Vector3(-out*2.0,2.0,Hall.MIDDLE+0.6)
		"opening": from = Vector3(Hall.HALF+11.5-_clock*0.5,2.0,Hall.MIDDLE-3.2) if out>0.0 else Vector3(-Hall.HALF-10.0+_clock*0.5,2.4,Hall.MIDDLE+1.6); to = Vector3(out*2.0,1.7,Hall.MIDDLE+0.5)
		"choose": from = Vector3(truck_x+out*(5.2+1.0*sin(_clock*0.25)),2.7,Hall.WALL_FAR-0.55); to = Vector3(truck_x+out*(-1.4),1.25,Hall.MIDDLE-0.2)
		_:
			var turn: float = work_time/work_total
			from = Vector3(truck_x+out*lerpf(5.6,-5.2,smoothstep(0.0,1.0,turn)),1.9+0.9*sin(turn*PI),Hall.WALL_FAR-0.7); to = Vector3(truck_x+out*lerpf(0.6,-0.8,turn),1.15,Hall.MIDDLE)
	camera.global_position = _at*from; camera.look_at(_at*to,Vector3.UP)
	if stage == "choose": camera.rotate_object_local(Vector3.UP,-0.30) # the list covers the right half
	return true
