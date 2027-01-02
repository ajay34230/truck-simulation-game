class_name SoundBank
extends RefCounted
## All recordings in one place: which file belongs to what, and only what this trip needs in memory.
## Every file is a real recording; maker, page and licence are in docs/ASSET_LICENSES.md.
## Files are cut and levelled by tools/cut_sounds.py from the list tools/sound_list.json.
const FOLDER: String = "res://assets/audio/"

## Short sounds: name -> recordings that take turns.
## Makers of the CC BY recordings; their licence asks us to name them (About page).
const MAKERS: String = "arundasstp, Benboncan, digifishmusic, GowlerMusic, IENBA, InspectorJ, JustinBW, kalhan, murkertrer, OBXJohn, RICHERlandTV, seenms, Soundholder, therentcollector, tim.kahn, viertelnachvier, Xampi8, xserra, YleArkisto, yottasounds"
const CUES: Dictionary = {
	"hit_light":["hits/light_1","hits/light_2"],"hit_heavy":["hits/heavy_1","hits/heavy_2"],"hit_plastic":["hits/plastic"],
	"crate":["work/crate_1","work/crate_2"],"paid":["work/paid"],
	"gear":["cab/gear_1","cab/gear_2"],"gear_grind":["faults/gear_grind"],"air_brake":["cab/air_brake"],"start_hard":["engines/start_hard"],
	"man":["people/man_1","people/man_2","people/man_3"],"woman":["people/woman_1","people/woman_2","people/woman_3"],
	"child":["people/child_1","people/child_2","people/child_3"],"worker":["people/worker_1","people/worker_2","people/worker_3"],
	"goat":["animals/goat_1","animals/goat_2"],"cow":["animals/cow_1","animals/cow_2"],"dog":["animals/dog_1","animals/dog_2"],
	"horn_car":["horns/car_1","horns/car_2"],"horn_bus":["horns/bus_1","horns/bus_2"],"horn_truck":["horns/truck_1","horns/truck_2"],
	"horn_auto":["horns/auto"],"horn_scooter":["horns/scooter"],"horn_tractor":["horns/tractor"],
	"shop_door_down":["shop/door_down"],"shop_door_up":["shop/door_up"],"shop_tools":["shop/ratchet","shop/tools"],
	"shop_air_gun":["shop/air_gun_1","shop/air_gun_2"],"shop_spray":["shop/spray"],"shop_lift":["shop/lift"]
}
## Loud engines around the player, by kind of vehicle: [engine loop, horn cue].
const VEHICLES: Dictionary = {
	"auto_rickshaw":["traffic/auto","horn_auto"],"scooter":["traffic/scooter","horn_scooter"],
	"car_hatchback":["traffic/car","horn_car"],"car_sedan":["traffic/car","horn_car"],"car_estate":["traffic/car","horn_car"],"taxi":["traffic/car","horn_car"],
	"pickup_white":["traffic/motor_van","horn_car"],"mini_truck_orange":["traffic/motor_van","horn_car"],"mini_truck_yellow":["traffic/motor_van","horn_car"],
	"city_bus":["traffic/bus","horn_bus"],"indian_bus":["traffic/bus","horn_bus"],
	"box_truck_small":["traffic/truck","horn_truck"],"water_tanker_small":["traffic/truck","horn_truck"],"indian_truck":["traffic/truck","horn_truck"],
	"tipper_truck":["traffic/truck","horn_truck"],"ambulance":["traffic/motor_van","horn_bus"],"mixer_truck":["traffic/truck","horn_truck"],"painted_truck":["traffic/truck","horn_truck"],
	"car_suv":["traffic/car","horn_car"],"van_small":["traffic/motor_van","horn_car"],"motorbike":["traffic/scooter","horn_scooter"],"cargo_rickshaw":["traffic/auto","horn_auto"],"low_floor_bus":["traffic/bus","horn_bus"],"sleeper_bus":["traffic/bus","horn_bus"],"tractor_cane_trailer":["traffic/tractor","horn_tractor"]
}
## What a place sounds like, by region (region_catalog.gd): 0 Himalaya, 1 desert, 2 city, 3 forest,
## 4 snow, 5 villages, 6 coast, 7 canyon, 8 industry, 9 tropical hills. A town on the way uses "city" or "village".
const PLACES: Array[String] = ["birds","","city","forest","","village","sea","crows","works","forest"]
const BEDS: Dictionary = {"city":"places/city","village":"places/village","forest":"places/forest","birds":"places/birds","sea":"places/sea","crows":"places/crows","works":"places/works","night":"places/night","crowd":"places/crowd","children":"places/children"}

var _held: Dictionary = {}

## Which recordings run round without an end.
static func is_loop(path: String) -> bool:
	return path.ends_with("_idle") or path.ends_with("_pull") or path.begins_with("traffic/") or path.begins_with("places/") or path.begins_with("faults/") and path!="faults/gear_grind" or path in ["cab/reverse_beep","cab/road","cab/gravel","hits/scrape","work/pour","music/road"]

## path without folder and ending.
func sound(path: String) -> AudioStream:
	if path.is_empty(): return null
	if not _held.has(path):
		var file: String = FOLDER+path+".ogg"
		_held[path] = load(file) if ResourceLoader.exists(file) else null
		if _held[path] is AudioStreamOggVorbis: (_held[path] as AudioStreamOggVorbis).loop = is_loop(path)
	return _held[path]

func cue(key: String, turn: int = 0) -> AudioStream:
	var list: Array = CUES.get(key,[])
	return null if list.is_empty() else sound(str(list[posmod(turn,list.size())]))

## Everything a trip can need, loaded before it starts; the rest is let go.
func prepare(truck: int, region: int) -> void:
	var need: Dictionary = {}
	var e: Dictionary = TruckVoice.engine(truck)
	for key: String in ["idle","pull","horn","start"]: need[str(e[key])] = true
	for f: Dictionary in TruckVoice.FAULTS.values(): need[str(f.file)] = true
	for list: Array in CUES.values(): for one: String in list: need[one] = true
	for v: Array in VEHICLES.values(): need[str(v[0])] = true
	for one: String in [PLACES[clampi(region,0,PLACES.size()-1)],"city","village","night","crowd","children"]: if BEDS.has(one): need[str(BEDS[one])] = true
	for one: String in ALWAYS: need[one] = true
	for path: String in _held.keys(): if not need.has(path): _held.erase(path)
	for path: String in need: sound(path)
const ALWAYS: Array[String] = ["places/wind","places/rain","places/rain_roof","cab/reverse_beep","cab/road","cab/gravel","hits/scrape","work/pour","horns/deep","horns/tune"]

func count() -> int: return _held.size()
func paths() -> Array: return _held.keys()
func missing() -> Array[String]:
	var out: Array[String] = []
	for path: String in _held: if _held[path]==null: out.append(path)
	return out

## Bytes in memory: ogg files stay packed until they are played.
func bytes() -> int:
	var sum: int = 0
	for s: Variant in _held.values(): if s is AudioStreamOggVorbis: for page: Array in (s as AudioStreamOggVorbis).packet_sequence.packet_data: for p: PackedByteArray in page: sum += p.size()
	return sum
