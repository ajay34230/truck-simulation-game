extends SceneTree
## How long each region takes to cross: the longest of the shortest ways between any two of its
## places and road ends, in minutes at the usual speeds. Prints one line per region.
const M = preload("res://scripts/missions.gd")
const Map = preload("res://scripts/road_map.gd")
const Regions = preload("res://scripts/region_catalog.gd")
func _init() -> void:
	for r in 10:
		var map: RoadMap = Map.of(r); var spots: Array = []; var all: float = 0.0
		for i in map.roads.size():
			all += map.length(i); spots.append({"region":r,"road":i,"s":1.0}); spots.append({"region":r,"road":i,"s":map.length(i)-1.0})
		var best: Dictionary = {}; var a: Dictionary = {}; var b: Dictionary = {}
		for i in spots.size():
			for k in range(i+1,spots.size()):
				var w: Dictionary = map.way(spots[i],spots[k])
				if float(w.get("length",0.0))>float(best.get("length",0.0)): best = w; a = spots[i]; b = spots[k]
		var parts: Array = [{"region":r,"way":best}]; var every: Array = []
		for i in map.roads.size(): every.append({"region":r,"way":{"length":map.length(i),"legs":[{"road":i,"from":0.0,"to":map.length(i)}]}})
		print("%s: across %.1f km, %.0f min; all roads %.0f km, %.0f min"%[Regions.REGIONS[r].name,float(best.length)/1000.0,M.trip_seconds(parts,0,{},400.0)/60.0,all/1000.0,M.trip_seconds(every,0,{},400.0)/60.0])
	quit()
