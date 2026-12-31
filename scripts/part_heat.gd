class_name PartHeat
extends RefCounted
## Brake and engine temperature, C. Pure functions, bounded, independent of frame rate
## and graphics. Shapes come from public truck data (docs/ROADS_AND_HEAT.md); the sizes
## are game estimates, never measurements of a real truck.

## Mean air temperature by region id.
const AIR: Array[float] = [12.0,40.0,26.0,22.0,-8.0,27.0,24.0,34.0,26.0,29.0]

## Brakes: joules per kg of EMPTY truck that warm the working faces of all drums and
## linings by 1 C. Chosen so that riding the brakes down our longest hills gets them hot.
const BRAKE_HEAT: float = 7.0
## Highway-agency descent model: cooling per hour = 1.1852 + 0.0331 x mph for a very
## heavy truck. Ours are lighter and trips last minutes, so they cool faster.
const BRAKE_COOLING: float = 5.0
const BRAKE_HOT: float = 250.0 # C, strength starts to fall
const BRAKE_FADED: float = 450.0 # C, weakest
const BRAKE_LEFT: float = 0.45 # share of strength left when fully faded
const BRAKE_MAX: float = 700.0

## Engine coolant. Heat and cooling are shares of the heat at full power.
const ENGINE_START: float = 82.0 # already warm when a trip begins
const ENGINE_HOT: float = 108.0 # C, the engine starts to protect itself
const ENGINE_MAX: float = 125.0
const ENGINE_LEFT: float = 0.65 # share of power left at the limit
const ENGINE_MASS: float = 3.0 # s at full heat for each C, without cooling

static func air(region: int) -> float:
	return AIR[clampi(region,0,AIR.size()-1)]

static func start(region: int) -> Dictionary:
	return {"brakes":air(region),"engine":ENGINE_START}

static func valid(saved: Dictionary, region: int) -> Dictionary:
	# Saves from before this model, or damaged ones, begin at normal temperatures.
	var out: Dictionary=start(region)
	var top: Dictionary={"brakes":BRAKE_MAX,"engine":ENGINE_MAX}
	for key: String in out:
		var v: Variant=saved.get(key)
		if (v is float or v is int) and is_finite(float(v)): out[key]=clampf(float(v),-20.0,top[key])
	return out

static func brake_step(temp: float, watts_per_kg: float, speed: float, air_c: float, dt: float) -> float:
	# Exact solution of dT/dt = P/C - k(T - air) over one step.
	var k: float=BRAKE_COOLING*(1.1852+0.0331*absf(speed)*2.23694)/3600.0
	var settled: float=air_c+maxf(0.0,watts_per_kg)/(BRAKE_HEAT*k)
	return clampf(settled+(temp-settled)*exp(-k*maxf(0.0,dt)),-20.0,BRAKE_MAX)

static func brake_fade(temp: float) -> float:
	return lerpf(1.0,BRAKE_LEFT,smoothstep(BRAKE_HOT,BRAKE_FADED,temp))

static func brake_wear(temp: float) -> float:
	return 1.0+3.0*clampf((temp-BRAKE_HOT)/(BRAKE_FADED-BRAKE_HOT),0.0,1.3)

static func engine_step(temp: float, power_share: float, speed: float, air_c: float, health: float, dt: float) -> float:
	# power_share = power now / full power. Air through the radiator grows with speed.
	var heat: float=(0.12+0.88*clampf(power_share,0.0,1.2))*(1.0+0.35*(1.0-clampf(health,0.0,1.0)))
	var thermostat: float=lerpf(0.12,1.0,smoothstep(80.0,95.0,temp))
	var fan: float=1.0+0.35*smoothstep(97.0,102.0,temp)
	var cooling: float=(0.0046+0.000475*minf(absf(speed),20.0))*thermostat*fan
	return clampf(temp+(heat-cooling*(temp-air_c))/ENGINE_MASS*maxf(0.0,dt),-20.0,ENGINE_MAX)

static func engine_power(temp: float) -> float:
	return lerpf(1.0,ENGINE_LEFT,smoothstep(ENGINE_HOT,ENGINE_MAX,temp))

static func engine_wear(temp: float) -> float:
	return 1.0+5.0*clampf((temp-ENGINE_HOT)/(ENGINE_MAX-ENGINE_HOT),0.0,1.0)

static func warning(heat: Dictionary) -> String:
	if float(heat.get("brakes",0.0))>=330.0: return "Brakes fading • stop and let them cool"
	if float(heat.get("engine",0.0))>=ENGINE_HOT+2.0: return "Engine too hot • ease off the pedal"
	if float(heat.get("brakes",0.0))>=BRAKE_HOT: return "Brakes hot • go slower, let the engine hold"
	return ""
