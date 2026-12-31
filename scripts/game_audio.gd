class_name GameAudio
extends Node
## Music, wind and rain, hits, scrapes and loading. Engine and horn stay in main.gd. Loudness follows the
## sound settings; wind follows speed and weather, rain follows the weather.
const MUSIC = preload("res://assets/audio/music_road.wav")
const WIND = preload("res://assets/audio/wind.wav")
const RAIN = preload("res://assets/audio/rain.wav")
const CUES: Dictionary = {"hit_light":preload("res://assets/audio/hit_light.wav"),"hit_heavy":preload("res://assets/audio/hit_heavy.wav"),"hit_plastic":preload("res://assets/audio/hit_plastic.wav"),"crate":preload("res://assets/audio/crate.wav"),"paid":preload("res://assets/audio/paid.wav")}
const SCRAPE = preload("res://assets/audio/scrape.wav")
const POUR = preload("res://assets/audio/pour.wav")
const RAIN_LEVEL := {1:0.45,2:1.0,3:1.0}
const WIND_LEVEL := {3:0.5,6:0.8,7:0.9,9:1.0,10:0.35}
var music: AudioStreamPlayer
var wind: AudioStreamPlayer
var rain: AudioStreamPlayer
var scrape: AudioStreamPlayer
var pour: AudioStreamPlayer
var rubbing: float = 0.0 # 0 to 1: metal along a wall or rail right now
var pouring: bool = false
var played: Dictionary = {} # how often each single sound was asked for, for the tests
var _source: int = 0
var _songs: Array[String] = []
var _song: int = -1
var _road_music: AudioStream
var _voices: Array[AudioStreamPlayer] = []
var levels: Dictionary = {"music":0.0,"wind":0.0,"rain":0.0,"scrape":0.0,"pour":0.0}
var silent: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	silent = DisplayServer.get_name() == "headless"
	music = _player(MUSIC); _road_music = music.stream
	music.finished.connect(func() -> void:
		if not _songs.is_empty(): _next_song())
	wind = _player(WIND)
	rain = _player(RAIN)
	scrape = _player(SCRAPE); pour = _player(POUR)
	for i in 3:
		var voice := AudioStreamPlayer.new(); _voices.append(voice); add_child(voice)

func _player(source: AudioStreamWAV) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = source.duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(source.get_length()*source.mix_rate)
	var node := AudioStreamPlayer.new()
	node.stream = stream
	add_child(node)
	return node

## One short sound. loud is 0 to 1.
func cue(name_value: String, loud: float, settings: Dictionary) -> void:
	played[name_value] = int(played.get(name_value,0))+1
	var level: float = (0.0 if bool(settings.get("mute",false)) else float(settings.get("master_volume",1.0)))*float(settings.get("engine_volume",1.0))*clampf(loud,0.0,1.0)
	if silent or level<0.01: return
	var voice: AudioStreamPlayer = _voices[0]
	for v: AudioStreamPlayer in _voices: if not v.playing: voice = v
	voice.stream = CUES[name_value]; voice.volume_db = linear_to_db(level); voice.pitch_scale = randf_range(0.93,1.07); voice.play()

## A crash by its damage points: small bumps are dull, big ones are metal.
func hit(severity: float, settings: Dictionary) -> void:
	if severity<0.15: return
	cue("hit_heavy" if severity>5.0 else "hit_light",clampf(0.3+severity/14.0,0.0,1.0),settings)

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

static func targets(settings: Dictionary, driving: bool, speed_mps: float, weather: int) -> Dictionary:
	var master: float = 0.0 if bool(settings.get("mute",false)) else float(settings.get("master_volume",1.0))
	var nature: float = master*float(settings.get("ambience_volume",0.6)) if driving else 0.0
	return {
		"music":master*float(settings.get("music_volume",0.5))*(0.55 if driving else 1.0),
		"wind":nature*clampf(0.12+absf(speed_mps)/28.0+float(WIND_LEVEL.get(weather,0.0)),0.0,1.0),
		"rain":nature*float(RAIN_LEVEL.get(weather,0.0))
	}

func update(delta: float, settings: Dictionary, driving: bool, speed_mps: float, weather: int) -> void:
	var wanted := targets(settings,driving,speed_mps,weather)
	if _source==2: wanted.music = 0.0
	var effects: float = (0.0 if bool(settings.get("mute",false)) else float(settings.get("master_volume",1.0)))*float(settings.get("engine_volume",1.0)) if driving else 0.0
	wanted.scrape = effects*rubbing; wanted.pour = effects*0.7 if pouring else 0.0
	for key: String in wanted:
		levels[key] = move_toward(float(levels[key]),float(wanted[key]),delta*(7.0 if key in ["scrape","pour"] else 0.8))
		var node: AudioStreamPlayer = {"music":music,"wind":wind,"rain":rain,"scrape":scrape,"pour":pour}[key]
		node.volume_db = -8.0+linear_to_db(maxf(0.00001,float(levels[key])))
		var audible: bool = float(levels[key]) > 0.001 and not silent
		if audible and not node.playing: node.play()
		elif not audible and node.playing: node.stop()
