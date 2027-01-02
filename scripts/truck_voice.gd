class_name TruckVoice
extends RefCounted
## What a truck sounds like, as pure numbers (no players): which recordings run, how loud and how fast.
## A new truck has only its engine, its tyres and its driver's clicks. Each worn part adds its own
## recorded sound on top, tied to the same wear the workshop repairs, so a player can hear what needs
## service and it is gone after the repair. scripts/game_audio.gd plays it; docs/SOUNDS.md explains it.

## One engine for each truck in the order of Fleet.TRUCKS. idle and pull = recordings; at = the engine
## speeds (rpm) they are played at without a change of pitch; loud = trim in dB.
const ENGINES: Array[Dictionary] = [
	{"idle":"engines/pickup_idle","pull":"engines/pickup_pull","at":Vector2(850,2500),"horn":"horns/pickup","start":"engines/start_pickup","loud":0.0},
	{"idle":"engines/cargo_idle","pull":"engines/cargo_pull","at":Vector2(750,1900),"horn":"horns/cargo","start":"engines/start_diesel","loud":0.0},
	{"idle":"engines/hauler_idle","pull":"engines/hauler_pull","at":Vector2(720,1700),"horn":"horns/hauler","start":"engines/start_heavy","loud":1.0},
	{"idle":"engines/tanker_idle","pull":"engines/tanker_pull","at":Vector2(750,1800),"horn":"horns/tanker","start":"engines/start_heavy","loud":0.5},
	{"idle":"engines/dairy_idle","pull":"engines/dairy_pull","at":Vector2(750,2000),"horn":"horns/dairy","start":"engines/start_diesel","loud":0.0},
	{"idle":"engines/feed_idle","pull":"engines/feed_pull","at":Vector2(750,1800),"horn":"horns/feed","start":"engines/start_diesel","loud":0.0},
	{"idle":"engines/mini_idle","pull":"engines/mini_pull","at":Vector2(850,2300),"horn":"horns/mini","start":"engines/start_pickup","loud":-1.0},
	{"idle":"engines/water_idle","pull":"engines/water_pull","at":Vector2(750,1700),"horn":"horns/water","start":"engines/start_heavy","loud":0.0},
	{"idle":"traffic/truck","pull":"engines/hauler_pull","at":Vector2(720,1850),"horn":"horns/truck_1","start":"engines/start_heavy","loud":1.0},
	{"idle":"traffic/bus","pull":"engines/tanker_pull","at":Vector2(700,1750),"horn":"horns/truck_2","start":"engines/start_heavy","loud":1.0},
	{"idle":"traffic/motor_van","pull":"engines/cargo_pull","at":Vector2(750,1850),"horn":"horns/bus_2","start":"engines/start_diesel","loud":0.5}
]

## Sounds of worn parts. part = the wear that causes it, from = wear % where it starts to be heard
## (a little before the workshop asks for service), full = wear % at which it is as loud as it gets.
const FAULTS: Dictionary = {
	"knock":{"file":"faults/knock","part":"engine","from":35.0,"full":85.0,"loud":0.75},
	"sputter":{"file":"faults/sputter","part":"engine","from":68.0,"full":100.0,"loud":0.65},
	"squeal":{"file":"faults/brake_squeal","part":"brakes","from":35.0,"full":85.0,"loud":0.7},
	"hiss":{"file":"faults/air_hiss","part":"brakes","from":60.0,"full":95.0,"loud":0.4},
	"rattle":{"file":"faults/body_rattle","part":"bodywork","from":25.0,"full":80.0,"loud":0.7},
	"squeak":{"file":"faults/spring_squeak","part":"suspension","from":35.0,"full":85.0,"loud":0.55},
	"hum":{"file":"faults/tyre_hum","part":"tyres","from":35.0,"full":85.0,"loud":0.7},
	"whine":{"file":"faults/gear_whine","part":"transmission","from":35.0,"full":85.0,"loud":0.5}
}
const MOST_FAULTS: int = 3 # the loudest ones are played, the rest wait

static func engine(truck: int) -> Dictionary: return ENGINES[clampi(truck,0,ENGINES.size()-1)]

## 0 = as new, 1 = as bad as it gets. Crash damage shakes the body and hurts the engine too.
static func age(fault: String, wear: Dictionary, damage: float) -> float:
	var f: Dictionary = FAULTS[fault]
	var w: float = float(wear.get(str(f.part),0.0))
	match fault:
		"rattle": w = maxf(w,maxf(float(wear.get("chassis",0.0)),float(wear.get("cargo_platform",0.0))*0.8)); w = maxf(w,damage*0.95)
		"sputter": w = maxf(w,maxf(float(wear.get("fuel_system",0.0)),damage*0.95))
		"hum": pass
	return smoothstep(float(f.from),float(f.full),w)

## s: rpm, idle, redline, throttle 0..1, speed m/s, brake 0..1, wear {part: %}, damage 0..100, bump g,
## heavy (has air brakes), running. Returns {fault: {"level","pitch"}} for what is heard right now.
static func faults(s: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if not bool(s.get("running",true)): return out
	var wear: Dictionary = s.get("wear",{}); var damage: float = float(s.get("damage",0.0))
	var v: float = absf(float(s.get("speed",0.0))); var gas: float = clampf(float(s.get("throttle",0.0)),0.0,1.0)
	var turn: float = float(s.get("rpm",800.0))/maxf(1.0,float(s.get("idle",800.0)))
	var roll: float = clampf(v/14.0,0.0,1.0); var bump: float = clampf(absf(float(s.get("bump",0.0)))*1.6,0.0,1.0)
	var now: Dictionary = {
		"knock":[0.65+0.35*gas,clampf(turn,0.8,2.2)],
		"sputter":[1.0-0.45*clampf(turn-1.0,0.0,1.0),clampf(0.6+0.4*turn,0.85,1.5)],
		"squeal":[clampf(float(s.get("brake",0.0))*1.4,0.0,1.0)*clampf(v/1.5,0.0,1.0)*(1.0-0.5*roll),0.9+0.15*roll],
		"hiss":[1.0 if bool(s.get("heavy",false)) else 0.0,1.0],
		"rattle":[clampf(0.18+0.5*roll+bump,0.0,1.0),0.92+0.12*roll],
		"squeak":[clampf(bump*1.3+0.15*roll,0.0,1.0) if v>0.4 else 0.0,0.95+0.1*bump],
		"hum":[roll,0.65+0.5*clampf(v/22.0,0.0,1.2)],
		"whine":[clampf(v/3.0,0.0,1.0)*(0.55+0.45*gas),clampf(0.45+0.38*turn,0.6,1.7)]
	}
	for key: String in FAULTS:
		var level: float = age(key,wear,damage)*float(now[key][0])*float(FAULTS[key].loud)
		if level>0.02: out[key] = {"level":level,"pitch":float(now[key][1])}
	var order: Array = out.keys(); order.sort_custom(func(a: String,b: String) -> bool: return float(out[a].level)>float(out[b].level))
	for key: String in order.slice(MOST_FAULTS): out.erase(key)
	return out

## Two recordings share the work: idle at the bottom, pull above. An unhealthy engine turns unevenly;
## t = seconds, so the unevenness is the same for the same moment (tests).
static func motor(truck: int, s: Dictionary, t: float = 0.0) -> Dictionary:
	var e: Dictionary = engine(truck); var at: Vector2 = e.at
	var rpm: float = float(s.get("rpm",at.x)); var gas: float = clampf(float(s.get("throttle",0.0)),0.0,1.0)
	var ill: float = age("sputter",s.get("wear",{}),float(s.get("damage",0.0)))
	var tired: float = age("knock",s.get("wear",{}),float(s.get("damage",0.0)))
	var uneven: float = 1.0+(0.02*tired+0.07*ill)*(sin(t*7.3)*0.5+sin(t*11.9+1.0)*0.3+sin(t*3.1+2.0)*0.2)
	var share: float = clampf((rpm-at.x*1.08)/maxf(1.0,(at.y-at.x)*0.62),0.0,1.0)
	return {
		"idle":{"level":cos(share*PI*0.5)*(0.62+0.18*gas),"pitch":clampf(rpm/at.x*uneven,0.7,1.8)},
		"pull":{"level":sin(share*PI*0.5)*(0.5+0.5*gas),"pitch":clampf(rpm/at.y*uneven,0.6,1.7)}
	}

## Does it start at once, or does the starter have to turn for a while first?
static func hard_start(wear: Dictionary, damage: float) -> bool:
	return maxf(maxf(float(wear.get("engine",0.0)),float(wear.get("fuel_system",0.0))),damage*0.9)>=PartService.SERVICE_AT

static func gear_cue(wear: Dictionary) -> String:
	return "gear_grind" if float(wear.get("transmission",0.0))>=PartService.REPLACE_AT*0.9 else "gear"

## In words, for the workshop: what a player hears and which part it is.
const HEARD: Dictionary = {"knock":"Knocking engine","sputter":"Engine runs unevenly","squeal":"Squealing brakes","hiss":"Air leaks from the brakes","rattle":"Rattling body","squeak":"Squeaking springs","hum":"Humming tyres","whine":"Whining gearbox"}

static func complaints(wear: Dictionary, damage: float) -> Array[String]:
	var out: Array[String] = []
	for key: String in FAULTS: if age(key,wear,damage)>0.12: out.append(key)
	return out
