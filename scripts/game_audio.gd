class_name GameAudio
extends Node
## Music, wind and rain. Engine and horn stay in main.gd. Loudness follows the
## sound settings; wind follows speed and weather, rain follows the weather.
const MUSIC = preload("res://assets/audio/music_road.wav")
const WIND = preload("res://assets/audio/wind.wav")
const RAIN = preload("res://assets/audio/rain.wav")
const RAIN_LEVEL := {1:0.45,2:1.0,3:1.0}
const WIND_LEVEL := {3:0.5,6:0.8,7:0.9,9:1.0,10:0.35}
var music: AudioStreamPlayer
var wind: AudioStreamPlayer
var rain: AudioStreamPlayer
var levels: Dictionary = {"music":0.0,"wind":0.0,"rain":0.0}
var silent: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	silent = DisplayServer.get_name() == "headless"
	music = _player(MUSIC)
	wind = _player(WIND)
	rain = _player(RAIN)

func _player(source: AudioStreamWAV) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = source.duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(source.get_length()*source.mix_rate)
	var node := AudioStreamPlayer.new()
	node.stream = stream
	add_child(node)
	return node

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
	for key: String in wanted:
		levels[key] = move_toward(float(levels[key]),float(wanted[key]),delta*0.8)
		var node: AudioStreamPlayer = {"music":music,"wind":wind,"rain":rain}[key]
		node.volume_db = -8.0+linear_to_db(maxf(0.00001,float(levels[key])))
		var audible: bool = float(levels[key]) > 0.001 and not silent
		if audible and not node.playing: node.play()
		elif not audible and node.playing: node.stop()
