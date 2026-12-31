class_name LookCatalogue
extends RefCounted
## Every picture and sky of the realistic look with the places where it fits (docs/realism/PICTURES.md, SKIES.md).
## One mission gets one set. The mission's id decides, so a saved trip looks the same after loading.

## Weather kinds of WeatherManager that share a sky.
const CLEAR := "clear"
const CLOUD := "cloud"
const WET := "wet"
const MIST := "mist"
const SNOW := "snow"
const SAND := "sand"
const WEATHER := [CLEAR,WET,WET,WET,MIST,SNOW,SAND,SNOW,CLOUD,CLEAR,MIST,CLEAR]
const ALL := [0,1,2,3,4,5,6,7,8,9]
## Regions, hours (0 day, 1 sunrise, 2 sunset, 3 night), weathers. The first ten are the owner's own skies.
const SKIES := {
	"HimalayanDawn":[[0],[1,2],[CLEAR,CLOUD]], "TharSunset":[[1],[1,2],[CLEAR,CLOUD]], "MetroBlue":[[2],[2,3],[CLEAR,CLOUD]],
	"CedarMist":[[3],[1,2],[CLEAR,CLOUD,MIST]], "GlacierPass":[[4],[0],[CLEAR,CLOUD]], "AravalliHarvest":[[5],[1,2],[CLEAR,CLOUD]],
	"KonkanCove":[[6],[0],[CLEAR,CLOUD]], "AmberCanyon":[[7],[1,2],[CLEAR,CLOUD]], "HarbourLights":[[8],[2,3],[CLEAR,CLOUD]],
	"MonsoonGhats":[[9],[0],[CLOUD,WET,MIST]],
	"autumn_field":[[0,1,4,7],[0,1],[CLEAR]], "qwantani_noon":[[1,6,7],[0],[CLEAR]],
	"kloofendal_48d_partly_cloudy":[[0,1,2,3,5,6,7,8,9],[0],[CLEAR,CLOUD]], "sunflowers":[[2,3,5,8,9],[0],[CLEAR,CLOUD]],
	"citrus_orchard_road":[[0,5,9,3,2],[1],[CLEAR,CLOUD]], "qwantani_sunset":[[1,6,7,5],[2],[CLEAR]],
	"industrial_sunset":[[2,8,3,6],[2],[CLEAR,CLOUD]], "scythian_tombs":[[1,7],[0,1,2],[CLOUD,SAND]],
	"rosendal_park_sunset":[ALL,[1,2],[CLEAR]], "qwantani_dusk_2":[ALL,[1,2],[CLEAR,CLOUD,MIST,SAND]],
	"belfast_sunset":[ALL,[1,2],[CLOUD,WET]], "qwantani_dusk_1":[ALL,[1,2],[CLOUD,WET,MIST,SNOW,SAND]],
	"qwantani_moon_noon":[ALL,[3],[CLEAR,CLOUD]], "qwantani_night":[[0,1,2,4,6,7,8],[3],[CLEAR]],
	"mud_road":[ALL,[0,3],[WET,CLOUD,SAND]], "overcast_soil":[ALL,[0,1,2,3],[WET]],
	"kloofendal_misty_morning":[ALL,[0,1,2,3],[MIST,SAND]], "snow_field":[[0,4],[0,1,2,3],[SNOW,CLOUD]]
}

## Skies that come out too bright for their hour beside the others (a town's glow in one of them).
const DIM := {"qwantani_night":0.30,"HarbourLights":0.8,"MetroBlue":0.8,"rosendal_park_sunset":0.75,"qwantani_dusk_2":0.8}

## Skies that fit, best match first dropped to looser ones: never empty.
static func skies_for(region: int, hour: int, weather: int) -> Array[String]:
	var kind: String = WEATHER[clampi(weather,0,WEATHER.size()-1)]
	for loose: int in 4:
		var out: Array[String] = []
		for name: String in SKIES:
			var s: Array = SKIES[name]
			if not hour in s[1] and loose<3: continue
			if not region in s[0] and loose<2: continue
			if not (kind in s[2] or loose>=1 and kind==SNOW and WET in s[2]): continue
			out.append(name)
		if not out.is_empty(): return out
	return ["mud_road"]

## One of a list for a mission: the same id always gives the same one; what the last missions showed is
## skipped as long as another one fits.
static func pick(list: Array[String], id: String, recent: Array = []) -> String:
	var fresh: Array[String] = list.filter(func(n: String) -> bool: return not n in recent)
	var from: Array[String] = list if fresh.is_empty() else fresh
	var dice := RandomNumberGenerator.new(); dice.seed = hash("look "+id)
	return from[dice.randi_range(0,from.size()-1)]
