class_name RoadSounds
extends Node3D
## What the player hears around the truck, each from its own place: engines and horns of the traffic,
## people beside the road and at the loading place, and animals. The camera is the ear.
const HEAR: float = 75.0 # m, engines further away are not played
const NEAR_LOOPS: int = 2 # the two nearest engines
const SHOTS: int = 3 # short sounds at once
const TALK: float = 32.0 # m, people closer than this may be heard
## Seconds between two horns of the traffic, where it is busy and where it is quiet.
const HORN_GAP: Dictionary = {"city":Vector2(3.0,9.0),"village":Vector2(12.0,30.0),"open":Vector2(18.0,45.0)}

var bank: SoundBank
var silent: bool = false
var level: float = 0.8 # traffic and people, 0..1
var played: Dictionary = {} # name -> how often, for the tests
var most_shots: int = SHOTS # less while many other sounds run
var _loops: Array[AudioStreamPlayer3D] = []
var _on: Array[int] = [] # which vehicle each loop belongs to, -1 none
var _shots: Array[AudioStreamPlayer3D] = []
var _horn_wait: float = 6.0
var _talk_wait: float = 4.0
var _blocked: float = 0.0
var _turn: int = 0
var _rng := RandomNumberGenerator.new()

func setup(with: SoundBank, bus: StringName) -> void:
	bank = with
	for i in NEAR_LOOPS: _loops.append(_player(bus)); _on.append(-1)
	for i in SHOTS: _shots.append(_player(bus))

func _player(bus: StringName) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = bus; p.unit_size = 7.0; p.max_distance = 110.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.attenuation_filter_cutoff_hz = 9000.0
	add_child(p); return p

func stop() -> void:
	for i in _loops.size(): _loops[i].stop(); _on[i] = -1
	for p: AudioStreamPlayer3D in _shots: p.stop()

func playing() -> int:
	var n: int = 0
	for p: AudioStreamPlayer3D in _loops+_shots: if p.playing: n += 1
	return n

## One short sound at a place. Returns false when all voices are taken or it is switched off.
func call_out(cue: String, at: Vector3, loud: float = 1.0) -> bool:
	if level*loud<0.02: return false
	var free: AudioStreamPlayer3D = null; var busy: int = 0
	for p: AudioStreamPlayer3D in _shots:
		if p.playing: busy += 1
		else: free = p
	if free==null or busy>=most_shots: return false
	_turn += 1; played[cue] = int(played.get(cue,0))+1
	if silent: return true
	free.stream = bank.cue(cue,_turn+_rng.randi_range(0,1)); free.global_position = at
	free.volume_db = linear_to_db(level*clampf(loud,0.0,1.5)); free.pitch_scale = _rng.randf_range(0.95,1.05); free.play()
	return true

## traffic = MountainTraffic, life = RoadLife, where = "city", "village" or "open".
func step(delta: float, truck: Node3D, traffic: Node, life: Node, where: String) -> void:
	var near: Array = [] # [distance, index]
	if traffic!=null:
		for i in traffic.actors.size():
			var a: Node3D = traffic.actors[i]
			if not a.visible: continue
			var d: float = a.global_position.distance_to(truck.global_position)
			if d<HEAR: near.append([d,i])
		near.sort_custom(func(a: Array,b: Array) -> bool: return float(a[0])<float(b[0]))
	_engines(near,traffic)
	_horns(delta,near,truck,traffic,where)
	_talk(delta,truck,life)

func _engines(near: Array, traffic: Node) -> void:
	var want: Array[int] = []
	for n: Array in near.slice(0,NEAR_LOOPS): want.append(int(n[1]))
	# A voice stays with its vehicle as long as it is among the nearest, so nothing jumps.
	for k in _loops.size():
		if _on[k]>=0 and not want.has(_on[k]): _loops[k].stop(); _on[k] = -1
	for i: int in want:
		if _on.has(i): continue
		var k: int = _on.find(-1)
		if k<0: break
		_on[k] = i
		if silent or level<0.02: continue
		_loops[k].stream = bank.sound(str(SoundBank.VEHICLES.get(str(traffic.kinds[i]),["traffic/car",""])[0]))
		if _loops[k].stream!=null: _loops[k].play(_rng.randf()*_loops[k].stream.get_length())
	for k in _loops.size():
		if _on[k]<0: continue
		var i: int = _on[k]; var v: float = absf(float(traffic.speeds[i]))
		_loops[k].global_position = traffic.actors[i].global_position+Vector3.UP
		_loops[k].pitch_scale = clampf(0.92+v*0.028,0.85,1.6)
		_loops[k].volume_db = linear_to_db(maxf(0.0001,level*(0.55+clampf(v/14.0,0.0,1.0)*0.45)))

static func horn_of(kind: String) -> String: return str(SoundBank.VEHICLES.get(kind,["","horn_car"])[1])

func _horns(delta: float, near: Array, truck: Node3D, traffic: Node, where: String) -> void:
	if near.is_empty(): return
	_horn_wait -= delta
	# Whoever stands behind a truck that blocks the road loses patience.
	var behind: int = -1
	if absf(float(truck.speed_mps))<0.8:
		for n: Array in near:
			var i: int = int(n[1]); var to: Vector3 = truck.global_transform.affine_inverse()*traffic.actors[i].global_position
			if to.z>0.0 and to.z<22.0 and absf(to.x)<3.0 and absf(float(traffic.speeds[i]))<0.8: behind = i; break
	_blocked = _blocked+delta if behind>=0 else 0.0
	if _blocked>3.0: _blocked = -4.0; _beep(traffic,behind,1.0); return
	if _horn_wait<=0.0:
		var gap: Vector2 = HORN_GAP.get(where,HORN_GAP.open); _horn_wait = _rng.randf_range(gap.x,gap.y)
		_beep(traffic,int(near[_rng.randi_range(0,mini(3,near.size()-1))][1]),0.8)

func _beep(traffic: Node, i: int, loud: float) -> void:
	call_out(horn_of(str(traffic.kinds[i])),traffic.actors[i].global_position+Vector3.UP,loud)

## The player's horn: somebody ahead answers now and then, animals complain.
func answer(truck: Node3D, traffic: Node, life: Node) -> void:
	if life!=null:
		for a: Dictionary in life._herd:
			if a.node.global_position.distance_to(truck.global_position)<45.0: call_out(animal_of(str(a.node.get_meta("figure",""))),a.node.global_position); break
	if traffic!=null and _rng.randf()<0.35:
		for i in traffic.actors.size():
			if traffic.actors[i].visible and traffic.actors[i].global_position.distance_to(truck.global_position)<40.0: _beep(traffic,i,0.8); return

static func animal_of(file: String) -> String:
	if file.contains("goat") or file.contains("deer") or file.contains("sheep"): return "goat"
	if file.contains("dog"): return "dog"
	return "cow"

## Which voice a person has, from the name of the figure.
static func voice_of(figure: String) -> String:
	if figure.contains("woman"): return "woman"
	if figure.contains("child") or figure.contains("boy") or figure.contains("girl"): return "child"
	if figure.contains("worker") or figure.contains("mechanic"): return "worker"
	return "man"

func _talk(delta: float, truck: Node3D, life: Node) -> void:
	_talk_wait -= delta
	if _talk_wait>0.0 or life==null: return
	_talk_wait = _rng.randf_range(4.0,10.0)
	for list: Variant in life._people.values():
		for one: Variant in list:
			var node: Node3D = one[0] if one is Array else one as Node3D
			if node==null or not is_instance_valid(node) or node.global_position.distance_to(truck.global_position)>TALK: continue
			if _rng.randf()<0.4: continue
			if Figures.ANIMALS.has(str(node.get_meta("figure",""))):
				var beast: String = str(node.get_meta("figure"))
				if beast in ["hen","crow","monkey","elephant","camel","donkey"]: continue # no recording of their voice yet
				call_out(animal_of(beast),node.global_position+Vector3.UP,0.7); return
			call_out(voice_of(str(node.get_meta("figure",node.name)).to_lower()),node.global_position+Vector3.UP*1.5,0.8); return
