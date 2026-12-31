class_name GameAudio
extends Node
## Everything the player hears. Owns the players and the volume of: the truck's engine with its worn
## parts (TruckVoice), horn, cabin, wind and rain, the place, music, single sounds, the workshop, and
## through RoadSounds the traffic, people and animals. All sounds are real recordings, docs/SOUNDS.md.
## Never more than MOST sounds at once: the quietest wait.
const MOST: int = 12
const FEW: int = 7 # endless ones of the truck, the weather, the place and the music together
const RAIN_LEVEL := {1:0.45,2:1.0,3:1.0}
const WIND_LEVEL := {3:0.5,6:0.8,7:0.9,9:1.0,10:0.35}
const MUSIC: String = "music/road"
## Horns a player can buy in the garage; "plain" is the truck's own.
const HORNS: Dictionary = {"deep":"horns/deep","bus":"horns/bus_long","air":"horns/air","tune":"horns/tune"}
const ENGINE_FAULTS: Array[String] = ["knock","sputter","whine"] # follow the engine volume, the others the cabin volume
const CAB_CUES: Array[String] = ["gear","gear_grind","air_brake"]
const LOOPS: Array[String] = ["idle","pull","fault0","fault1","fault2","road","beep","wind","rain","place","crowd","scrape","pour","music"]
## A little louder than their loudness says when it comes to who may play.
const RANK: Dictionary = {"idle":9.0,"pull":9.0,"music":3.0,"beep":3.0,"scrape":3.0,"pour":3.0,"fault0":2.6,"fault1":2.0,"fault2":1.5,"rain":1.6}
const QUICK: Dictionary = {"idle":9.0,"pull":9.0,"scrape":7.0,"pour":7.0,"beep":20.0,"fault0":6.0,"fault1":6.0,"fault2":6.0,"road":3.0}

var bank := SoundBank.new()
var road: RoadSounds
var music: AudioStreamPlayer
var horn: AudioStreamPlayer
var idle: AudioStreamPlayer
var rubbing: float = 0.0 # 0 to 1: metal along a wall or rail right now
var pouring: bool = false
var played: Dictionary = {} # how often each single sound was asked for, for the tests
var levels: Dictionary = {}
var pitches: Dictionary = {}
var silent: bool = false
var in_cabin: bool = false
var in_tunnel: float = 0.0 # 0..1, set by tunnel() or by the road itself
var state: Dictionary = {} # the truck as heard now, see TruckVoice.faults
var heard: Dictionary = {} # fault -> level and pitch right now
var _players: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _fault_at: Array[String] = ["","",""]
var _source: int = 0
var _songs: Array[String] = []
var _song: int = -1
var _road_music: AudioStream
var _truck: Node3D
var _engine_on: bool = false
var _start_left: float = 0.0
var _gear_was: String = "N"
var _braked: float = 0.0
var _air_wait: float = 0.0
var _tunnel_asked: float = 0.0
var _near: float = 0.0 # 0 outside .. 1 in the cabin, smooth
var _echo: float = 0.0
var _turn: int = 0
var _time: float = 0.0
var _playing_now: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	silent = DisplayServer.get_name()=="headless"
	_buses()
	for key: String in LOOPS:
		var node := AudioStreamPlayer.new(); add_child(node); _players[key] = node; levels[key] = 0.0; pitches[key] = 1.0
		node.bus = {"wind":&"Weather","rain":&"Weather","place":&"Around","crowd":&"Around","music":&"Master"}.get(key,&"Truck")
	idle = _players.idle; music = _players.music
	music.stream = bank.sound(MUSIC); _road_music = music.stream
	music.finished.connect(func() -> void:
		if not _songs.is_empty(): _next_song())
	horn = AudioStreamPlayer.new(); horn.bus = &"Truck"; add_child(horn)
	for i in 2:
		var voice := AudioStreamPlayer.new(); voice.bus = &"Truck"; _voices.append(voice); add_child(voice)
	road = RoadSounds.new(); road.name = "RoadSounds"; road.silent = silent; add_child(road); road.setup(bank,&"Around")

## Truck, Around and Weather go to the main mix. In the cabin the world is duller, in a tunnel it echoes.
static func _buses() -> void:
	for key: String in ["Truck","Around","Weather"]:
		if AudioServer.get_bus_index(key)>=0: continue
		var at: int = AudioServer.bus_count; AudioServer.add_bus(at); AudioServer.set_bus_name(at,key); AudioServer.set_bus_send(at,&"Master")
		var dull := AudioEffectLowPassFilter.new(); dull.cutoff_hz = 20000.0; AudioServer.add_bus_effect(at,dull); AudioServer.set_bus_effect_enabled(at,0,false)
		if key=="Weather": continue
		var echo := AudioEffectReverb.new(); echo.room_size = 0.85; echo.damping = 0.35; echo.predelay_msec = 45.0; echo.hipass = 0.15; echo.wet = 0.0
		AudioServer.add_bus_effect(at,echo); AudioServer.set_bus_effect_enabled(at,1,false)
	if AudioServer.get_bus_effect_count(0)==0: AudioServer.add_bus_effect(0,AudioEffectHardLimiter.new())

const DULL: Dictionary = {"Truck":[3800.0,-2.0],"Around":[1500.0,-7.0],"Weather":[1800.0,-8.0]} # in the cabin: highest tone in Hz, dB

func _room(delta: float) -> void:
	_near = move_toward(_near,1.0 if in_cabin else 0.0,delta*4.0); _echo = move_toward(_echo,in_tunnel,delta*1.5)
	for key: String in DULL:
		var at: int = AudioServer.get_bus_index(key)
		if at<0: continue
		AudioServer.set_bus_effect_enabled(at,0,_near>0.01); AudioServer.set_bus_volume_db(at,float(DULL[key][1])*_near)
		(AudioServer.get_bus_effect(at,0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(18000.0,float(DULL[key][0]),sqrt(_near))
		if key=="Weather": continue
		AudioServer.set_bus_effect_enabled(at,1,_echo>0.01); (AudioServer.get_bus_effect(at,1) as AudioEffectReverb).wet = 0.38*_echo

## For tunnels that are not part of the road's own: 0 outside, 1 inside. Call it when that changes.
func tunnel(amount: float) -> void: _tunnel_asked = clampf(amount,0.0,1.0)

static func _master(settings: Dictionary) -> float: return 0.0 if bool(settings.get("mute",false)) else float(settings.get("master_volume",1.0))

# --- Single sounds ----------------------------------------------------------------------

func playing() -> int:
	var n: int = road.playing()+(1 if horn.playing else 0)
	for v: AudioStreamPlayer in _voices: if v.playing: n += 1
	for p: AudioStreamPlayer in _players.values(): if p.playing: n += 1
	return n

## One short sound. loud is 0 to 1.
func cue(name_value: String, loud: float, settings: Dictionary, bus: StringName = &"Truck") -> void:
	played[name_value] = int(played.get(name_value,0))+1
	var level: float = _master(settings)*float(settings.get("cabin_volume" if name_value in CAB_CUES else "engine_volume",0.8))*clampf(loud,0.0,1.0)
	if silent or level<0.01: return
	var voice: AudioStreamPlayer = _voices[0]
	for v: AudioStreamPlayer in _voices: if not v.playing: voice = v
	if not voice.playing and playing()>=MOST: return
	_turn += 1; voice.bus = bus; voice.stream = bank.cue(name_value,_turn)
	voice.volume_db = linear_to_db(level); voice.pitch_scale = randf_range(0.95,1.05); voice.play()

## A crash by its damage points: small bumps are dull, big ones are metal.
func hit(severity: float, settings: Dictionary) -> void:
	if severity<0.15: return
	cue("hit_heavy" if severity>5.0 else "hit_light",clampf(0.3+severity/14.0,0.0,1.0),settings)

## Workshop: "door_down", "door_up", "tools", "air_gun", "spray", "lift". Returns how long it lasts in seconds.
func workshop(what: String, settings: Dictionary, loud: float = 0.8) -> float:
	var key: String = "shop_"+what
	if not SoundBank.CUES.has(key): return 0.0
	cue(key,loud,settings)
	var s: AudioStream = bank.cue(key,_turn)
	return 0.0 if s==null else s.get_length()

func workshop_stop() -> void: for v: AudioStreamPlayer in _voices: v.stop()

## The horn of this truck, or the one bought for it.
func horn_stream(truck: int, extra: String) -> AudioStream: return bank.sound(str(HORNS.get(extra,TruckVoice.engine(truck).horn)))

func blow(truck: int, extra: String, settings: Dictionary) -> void:
	horn.stream = horn_stream(truck,extra); set_horn_volume(settings)
	if not silent: horn.play()

func set_horn_volume(settings: Dictionary) -> void: horn.volume_db = linear_to_db(maxf(0.00001,_master(settings)*float(settings.get("horn_volume",0.8))))

# --- Music ------------------------------------------------------------------------------

## 0 the game's music, 1 the player's songs, 2 nothing: the phone's own music app plays.
func choose_music(source: int) -> void:
	var songs: Array[String] = OwnMusic.list() if source==1 else ([] as Array[String])
	if source==_source and songs==_songs: return
	_source = source; _songs = songs; _song = -1
	music.stop(); music.stream = _road_music
	if not _songs.is_empty(): _next_song()

func _next_song() -> void:
	if _songs.is_empty(): return
	_song = (_song+1)%_songs.size()
	var stream: AudioStream = OwnMusic.load_song(_songs[_song])
	if stream!=null: music.stream = stream

func song_count() -> int: return _songs.size()

# --- The truck --------------------------------------------------------------------------

## Loads what this trip needs, so nothing waits while driving.
func prepare(truck: int, region: int) -> void:
	bank.prepare(truck,region); var e: Dictionary = TruckVoice.engine(truck)
	_players.idle.stream = bank.sound(str(e.idle)); _players.pull.stream = bank.sound(str(e.pull))
	_players.beep.stream = bank.sound("cab/reverse_beep"); _players.wind.stream = bank.sound("places/wind")
	_players.scrape.stream = bank.sound("hits/scrape"); _players.pour.stream = bank.sound("work/pour")
	_place(region,"")

## Key turned. A sick engine needs the starter for longer.
func start_engine(settings: Dictionary) -> void:
	if _engine_on: return
	_engine_on = true; _gear_was = "N"
	var hard: bool = TruckVoice.hard_start(state.get("wear",{}),float(state.get("damage",0.0)))
	var stream: AudioStream = bank.cue("start_hard") if hard else bank.sound(str(TruckVoice.engine(int(state.get("truck",0))).start))
	played["start_hard" if hard else "start"] = int(played.get("start_hard" if hard else "start",0))+1
	_start_left = 0.0 if stream==null else maxf(0.0,stream.get_length()-0.7)
	if silent or stream==null: return
	_voices[0].bus = &"Truck"; _voices[0].stream = stream; _voices[0].pitch_scale = 1.0
	_voices[0].volume_db = linear_to_db(maxf(0.00001,_master(settings)*float(settings.get("engine_volume",0.8)))); _voices[0].play()

func stop_engine() -> void:
	_engine_on = false; _start_left = 0.0; road.stop()

## Reads the truck once a frame. gas 0..1; where = "city", "village" or "open".
func listen(truck: Node3D, gas: float, cabin: bool, region: int, where: String, gravel: float, night: bool) -> void:
	_truck = truck; in_cabin = cabin
	var p: Dictionary = TruckPowertrain.profile(int(truck.frame)); var force: Vector2 = truck.service_brake_forces
	state = {"truck":int(truck.model_id),"rpm":float(truck.rpm),"idle":float(p.idle),"redline":float(p.redline),"throttle":gas,"speed":float(truck.speed_mps),
		"brake":clampf((force.x+force.y)/maxf(1.0,float(truck.get_gross_mass_kg())*3.0),0.0,1.0),"wear":truck.component_wear,"damage":float(truck.damage),"bump":float(truck.bump_g),
		"heavy":int(truck.frame)>0,"running":_engine_on and float(truck.fuel)>0.0 and float(truck.damage)<100.0 and not bool(truck.rolled_over),"gear":str(truck.gear),"gravel":gravel}
	in_tunnel = maxf(_tunnel_asked,1.0 if truck._world!=null and truck._world.has_method("_is_tunnel") and truck._world._is_tunnel(float(truck.distance_m)) else 0.0)
	_place(region,where,night)

var _place_now: String = "-"
func _place(region: int, where: String, night: bool = false) -> void:
	var own: String = SoundBank.PLACES[clampi(region,0,SoundBank.PLACES.size()-1)]
	var want: String = where if where in ["city","village"] and not own in ["sea","works"] else own
	if night and want!="city": want = "night"
	if want==_place_now: return
	if float(levels.place)>0.02 and _place_now!="-": _leaving = true; _place_next = want; return
	_leaving = false; _place_now = want; _players.place.stop(); _players.place.stream = bank.sound(str(SoundBank.BEDS.get(want,"")))
var _leaving: bool = false
var _place_next: String = ""

## Gear lever, air brakes and the workers' calls belong to things that happen once.
func _happenings(delta: float, settings: Dictionary) -> void:
	var gear: String = str(state.get("gear","N"))
	if gear!=_gear_was:
		if gear!="N" and _gear_was!="N" or gear=="R": cue(TruckVoice.gear_cue(state.get("wear",{})),0.55,settings)
		_gear_was = gear
	_air_wait -= delta
	var brake: float = float(state.get("brake",0.0))
	if brake>0.25: _braked += delta
	else:
		if _braked>0.5 and _air_wait<=0.0 and bool(state.get("heavy",false)): _air_wait = 5.0; cue("air_brake",0.6,settings)
		_braked = 0.0

static func targets(settings: Dictionary, driving: bool, speed_mps: float, weather: int) -> Dictionary:
	var master: float = _master(settings)
	var nature: float = master*float(settings.get("ambience_volume",0.6)) if driving else 0.0
	return {
		"music":master*float(settings.get("music_volume",0.5))*(0.55 if driving else 1.0),
		"wind":nature*clampf(0.12+absf(speed_mps)/28.0+float(WIND_LEVEL.get(weather,0.0)),0.0,1.0),
		"rain":nature*float(RAIN_LEVEL.get(weather,0.0))
	}

func update(delta: float, settings: Dictionary, driving: bool, speed_mps: float, weather: int) -> void:
	_time += delta
	var wanted := targets(settings,driving,speed_mps,weather)
	if _source==2: wanted.music = 0.0
	var master: float = _master(settings) if driving else 0.0
	var motor: float = master*float(settings.get("engine_volume",0.8)); var cabin: float = master*float(settings.get("cabin_volume",0.8)); var around: float = master*float(settings.get("traffic_volume",0.8))
	var running: bool = bool(state.get("running",false))
	if driving and running: _happenings(delta,settings)
	if _start_left>0.0 and driving: _start_left -= delta
	wanted.scrape = motor*rubbing; wanted.pour = motor*0.7 if pouring else 0.0
	var tone: Dictionary = TruckVoice.motor(int(state.get("truck",0)),state,_time)
	var trim: float = db_to_linear(float(TruckVoice.engine(int(state.get("truck",0))).loud)) if running and _start_left<=0.0 else 0.0
	for key: String in ["idle","pull"]: wanted[key] = motor*trim*float(tone[key].level); pitches[key] = float(tone[key].pitch)
	heard = TruckVoice.faults(state) if driving else {}
	_seat_faults()
	for i in 3:
		var f: String = _fault_at[i]
		wanted["fault%d"%i] = 0.0 if not heard.has(f) else float(heard[f].level)*(motor if f in ENGINE_FAULTS else cabin)
		if heard.has(f): pitches["fault%d"%i] = float(heard[f].pitch)
	var v: float = clampf(absf(speed_mps)/20.0,0.0,1.2); var loose: bool = float(state.get("gravel",0.0))>0.4
	wanted.road = cabin*(0.5 if loose else 0.32)*v; pitches.road = 0.75+0.35*v
	_give("road","cab/gravel" if loose else "cab/road"); _give("rain","places/rain_roof" if in_cabin else "places/rain")
	wanted.beep = cabin*0.4 if str(state.get("gear","N"))=="R" and bool(state.get("heavy",false)) and running else 0.0
	wanted.place = 0.0 if _leaving else around*0.42*(1.0-0.6*in_tunnel); wanted.crowd = 0.0
	wanted.wind = float(wanted.wind)*(1.0-0.8*in_tunnel); wanted.rain = float(wanted.rain)*(1.0-0.9*in_tunnel)
	if _leaving and float(levels.place)<=0.02: _place_now = "-"; _leaving = false; levels.place = 0.0
	road.level = around
	_room(delta)
	_mix(delta,wanted)
	road.most_shots = clampi(MOST-_playing_now,0,RoadSounds.SHOTS)

## Each fault keeps its player while it is heard.
func _seat_faults() -> void:
	for i in 3: if not heard.has(_fault_at[i]) and float(levels["fault%d"%i])<=0.005: _fault_at[i] = ""
	for f: String in heard:
		if _fault_at.has(f): continue
		var at: int = _fault_at.find("")
		if at<0: return
		_fault_at[at] = f; _players["fault%d"%at].stop(); _players["fault%d"%at].stream = bank.sound(str(TruckVoice.FAULTS[f].file))

## Another recording for the same place in the mix; it goes on from there.
func _give(key: String, path: String) -> void:
	var node: AudioStreamPlayer = _players[key]; var s: AudioStream = bank.sound(path)
	if node.stream==s: return
	var on: bool = node.playing; node.stop(); node.stream = s
	if on and s!=null: node.play()

func _mix(delta: float, wanted: Dictionary) -> void:
	var order: Array = LOOPS.duplicate(); var worth: Dictionary = {}
	for key: String in LOOPS: worth[key] = float(wanted[key])*float(RANK.get(key,1.0))*(1.25 if float(levels[key])>0.01 else 1.0)
	order.sort_custom(func(a: String,b: String) -> bool: return float(worth[a])>float(worth[b]))
	_playing_now = 0
	for n in order.size():
		var key: String = order[n]; var node: AudioStreamPlayer = _players[key]
		var goal: float = float(wanted[key]) if n<FEW and node.stream!=null and float(wanted[key])>0.006 else 0.0
		levels[key] = move_toward(float(levels[key]),goal,delta*float(QUICK.get(key,0.8)))
		node.volume_db = linear_to_db(maxf(0.00001,float(levels[key]))); node.pitch_scale = maxf(0.05,float(pitches[key]))
		var audible: bool = float(levels[key])>0.004
		if audible: _playing_now += 1
		if audible and not silent and not node.playing and (goal>0.0 or key=="music"): node.play(0.0 if key in ["music","beep"] else randf()*maxf(0.0,node.stream.get_length()-0.1))
		elif (not audible or silent) and node.playing: node.stop()
	_playing_now += road.playing()+(1 if horn.playing else 0)
	for voice: AudioStreamPlayer in _voices: if voice.playing: _playing_now += 1
