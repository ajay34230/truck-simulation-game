class_name PartService
extends RefCounted
## One place for what each upgrade gives, how each part wears and when it needs care.
## Pure data and functions. Rates are game pacing, not workshop intervals: with normal
## driving tyres and brakes ask first, then the engine and the rest much later.
const SERVICE_AT: float = 40.0 # wear % at which a part asks for service
const REPLACE_AT: float = 75.0 # wear % at which service is no longer enough
const REPLACE_PRICE: float = 1.6 # a new part against servicing the old one

## Gain for each upgrade level.
const ENGINE_POWER: float = 0.12
const ENGINE_SPEED: float = 0.035
const BRAKE_FORCE: float = 0.08
const TYRE_GRIP: float = 0.05
const SUSPENSION_SOFT: float = 0.12
const ARMOR: float = 0.12
const FUEL_RANGE: float = 0.10
const CARGO_ROOM: float = 0.10
const SLOWER_WEAR: float = 0.08 # an upgraded part also lasts longer

static func note(component: String, level: int) -> String:
	# Total gain at this level, from the same numbers the simulation uses.
	var n: float=float(clampi(level,0,5))
	match component:
		"engine": return "Power +%d%% · speed +%d%%"%[roundi(n*ENGINE_POWER*100.0),roundi(n*ENGINE_SPEED*100.0)]
		"brakes": return "Brake force +%d%%"%roundi(n*BRAKE_FORCE*100.0)
		"tyres": return "Grip +%d%%"%roundi(n*TYRE_GRIP*100.0)
		"suspension": return "Bump shock -%d%%"%roundi((1.0-1.0/(1.0+n*SUSPENSION_SOFT))*100.0)
		"durability": return "Crash damage -%d%%"%roundi((1.0-1.0/(1.0+n*ARMOR))*100.0)
		"fuel_capacity","fuel": return "Range +%d%%"%roundi(n*FUEL_RANGE*100.0)
		"cargo_capacity","capacity": return "Load +%d%%"%roundi(n*CARGO_ROOM*100.0)
	return ""

static func state(wear: float) -> String:
	if wear>=REPLACE_AT: return "replace"
	if wear>=SERVICE_AT: return "service"
	return "good"

static func part_name(key: String) -> String:
	return key.capitalize()

static func due(wear: Dictionary) -> Array[String]:
	# Parts that need care, worst first.
	var out: Array[String]=[]
	for key in wear:
		if float(wear[key])>=SERVICE_AT: out.append(str(key))
	out.sort_custom(func(a:String,b:String)->bool:return float(wear[a])>float(wear[b]))
	return out

static func price(wear: float, truck_price: float) -> int:
	if wear<=0.01: return 0
	return maxi(5,ceili(wear*maxf(900.0,truck_price)*0.00042*(REPLACE_PRICE if wear>=REPLACE_AT else 1.0)))

## Wear % from one step of ordinary use. Every entry grows with what really strains it.
static func use_wear(metres: float, load_ratio: float, roughness: float, engine_load: float, rev_share: float, brake_work: float, side_g: float, slope: float, abrasion: float = 1.0, overload: float = 1.0) -> Dictionary:
	# abrasion = how hard this ground is on tyres; overload = cargo / allowed cargo.
	var strain: float=1.0+OVERLOAD_WEAR*clampf(overload-1.0,0.0,1.0)
	var km: float=metres*0.001
	var rough: float=1.0+clampf(roughness/0.05,0.0,2.0)
	var heavy: float=1.0+clampf(load_ratio,0.0,1.5)*0.6
	return {
		"tyres":km*0.40*abrasion*strain*heavy*(0.7+0.3*rough)*(1.0+8.0*side_g*side_g),
		# brake_work = heat put into the brakes per kilogram of empty truck, J/kg.
		"brakes":brake_work*0.0009,
		"engine":km*0.13*(0.6+0.9*engine_load)*(1.0+2.0*maxf(0.0,rev_share-0.8)),
		"transmission":km*0.08*(0.6+0.9*engine_load)*heavy*strain,
		"suspension":km*0.11*heavy*rough*strain,
		"steering":km*0.06*rough*(1.0+2.0*absf(side_g)),
		"chassis":km*0.03*heavy*rough*strain,
		"bodywork":km*0.015*rough,
		"fuel_system":km*0.12*(0.7+0.6*engine_load+maxf(0.0,slope)),
		"cargo_platform":km*0.04*(0.3+load_ratio)*rough,
	}
const OVERLOAD_WEAR: float = 2.0 # extra wear share per 100 % above the load limit
const UNEVEN_TYRES: float = 0.25 # extra tyre wear when the suspension is fully worn

static func worn_grip(health: float, slippery: float) -> float:
	# Worn tread loses about half as much again on wet or loose ground (slippery 0..1).
	# On soft ground never less than 0.45: with bald tyres a truck must still crawl to a service centre.
	var loose: float = clampf(slippery,0.0,1.0)
	return maxf(lerpf(0.2,0.45,loose),1.0-(1.0-health)*(1.0+0.5*loose))
const SHIFT_WEAR: float = 0.006 # transmission wear % per gear change under load
