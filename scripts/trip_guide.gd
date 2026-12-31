class_name TripGuide
extends RefCounted
## Finds the way from the truck to the next stop over the whole road network: how far it still
## is, the next turn, and the line for the small map. Pure data, asked a few times a second.
const Map = preload("res://scripts/road_map.gd")

var way: Dictionary = {}
var beyond: float = 0.0 # metres in the next region, when the way leads through a tunnel
var closed: Dictionary = {} # a spot nobody can pass, see RoadEvents
var gate: int = -1 # the region the way leads into now, or -1
var _from: Array = []
var _goal: String = ""

func clear() -> void: way = {}; _from = []; _goal = ""; beyond = 0.0; gate = -1; closed = {}

## Works the way out again when the target changed or the truck left it.
func update(region: int, road: int, s: float, target: Dictionary) -> void:
	var goal: String = "%d %d %d %s"%[int(target.region),int(target.road),roundi(float(target.s)),"" if closed.is_empty() else str(roundi(float(closed.s)))]
	var map: RoadMap = Map.of(region)
	if goal==_goal and not _from.is_empty() and int(_from[0])==region and not way.is_empty():
		var leg: Dictionary = way.legs[0]
		if int(leg.road)==road and absf(s-float(leg.to))<=absf(float(leg.from)-float(leg.to))+25.0 and absf(s-float(leg.from))<=absf(float(leg.from)-float(leg.to))+25.0:
			leg.from = s; return
	var at: Dictionary = {"road":road,"s":s}; beyond = 0.0; gate = -1
	if int(target.region)==region: way = map.way(at,target,closed)
	else:
		# Regions stand in a ring; the shorter way round is taken, through as many tunnels as it needs.
		var turn: int = Map.direction(region,int(target.region))
		gate = posmod(region+turn,10); way = map.way(at,map.far_end(gate),closed)
		var r: int = gate
		while r!=int(target.region):
			var through: RoadMap = Map.of(r)
			beyond += maxf(0.0,through.distance(through.mouth_of(posmod(r-turn,10)),through.far_end(posmod(r+turn,10)))); r = posmod(r+turn,10)
		beyond += maxf(0.0,Map.of(r).distance(Map.of(r).mouth_of(posmod(r-turn,10)),target))
	if way.is_empty() and not closed.is_empty(): way = map.way(at,target if int(target.region)==region else map.far_end(gate))
	_goal = goal; _from = [region,road,s]

func left() -> float:
	var sum: float = beyond
	for leg: Dictionary in way.get("legs",[]): sum += absf(float(leg.to)-float(leg.from))
	return sum

## {"in":metres,"side":-1 or 1,"road":id} or {}.
func turn(region: int) -> Dictionary: return Map.of(region).next_turn(way) if not way.is_empty() else {}

## True when the truck drives away from the next place on this road.
func wrong_way(speed: float, heading: float) -> bool:
	if way.is_empty() or absf(speed)<3.0: return false
	var leg: Dictionary = way.legs[0]
	return absf(float(leg.to)-float(leg.from))>120.0 and signf(speed*cos(heading))!=signf(float(leg.to)-float(leg.from))

## True when the next place lies behind the truck, far enough that turning round is worth it.
func behind(heading: float) -> bool:
	if way.is_empty(): return false
	var leg: Dictionary = way.legs[0]
	return absf(float(leg.to)-float(leg.from))>40.0 and signf(cos(heading))!=signf(float(leg.to)-float(leg.from))

## The way as map points, one every 40 m.
func line(region: int) -> PackedVector2Array:
	var out := PackedVector2Array(); var map: RoadMap = Map.of(region)
	for leg: Dictionary in way.get("legs",[]):
		var points: PackedVector3Array = map.line(int(leg.road))
		var a: int = clampi(roundi(float(leg.from)/5.0),0,points.size()-1); var b: int = clampi(roundi(float(leg.to)/5.0),0,points.size()-1)
		var step: int = 8 if b>=a else -8
		var i: int = a
		while (b-i)*signi(step)>0: out.append(Vector2(points[i].x,points[i].z)); i += step
		out.append(Vector2(points[b].x,points[b].z))
	return out

## All roads of a region as map lines, for the small map and the map page.
static var _roads: Dictionary = {}
static func roads(region: int) -> Array:
	if not _roads.has(region):
		var list: Array = []; var map: RoadMap = Map.of(region)
		for r in map.roads.size():
			var points: PackedVector3Array = map.line(r); var flat := PackedVector2Array()
			for i in range(0,points.size(),12): flat.append(Vector2(points[i].x,points[i].z))
			flat.append(Vector2(points[-1].x,points[-1].z)); list.append(flat)
		_roads[region] = list
	return _roads[region]
