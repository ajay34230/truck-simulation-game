class_name RoadMap
extends RefCounted
## The road network of one region as plain data: roads, junctions, places and the way
## between them. No nodes and no meshes, so menus, missions, saves and tests can use it.
## Format, rules and the parts other code may call: docs/ROAD_NETWORK.md.
## Road 0 is the region's old main road; 1 to 10 come from scripts/maps/map_N.gd.
## A spot is {"road":int,"s":metres along that road}. side: -1 left, +1 right.

const Catalog = preload("res://scripts/region_catalog.gd")
const Tunnel = preload("res://scripts/tunnel_shape.gd")
const SERVICE: GDScript = preload("res://scripts/maps/service_spots.gd")
const STEP: float = 5.0
const MAPS: Array[GDScript] = [
	preload("res://scripts/maps/map_0.gd"),preload("res://scripts/maps/map_1.gd"),preload("res://scripts/maps/map_2.gd"),preload("res://scripts/maps/map_3.gd"),preload("res://scripts/maps/map_4.gd"),
	preload("res://scripts/maps/map_5.gd"),preload("res://scripts/maps/map_6.gd"),preload("res://scripts/maps/map_7.gd"),preload("res://scripts/maps/map_8.gd"),preload("res://scripts/maps/map_9.gd")
]
## km/h a loaded truck really averages on each surface, bends and hills included (game estimate).
const SPEEDS := {"asphalt":44.0,"concrete":44.0,"wet":38.0,"gravel":34.0,"dirt":31.0,"mud":27.0,"sand":30.0,"snow":29.0,"rocky":24.0}
const MAIN_ROAD: String = "Main Road"

static var _made: Dictionary = {}

var region: int = 0
var roads: Array[Dictionary] = [] # id, name, hi, scenery, surface, length, start, end, bridge, gate, portal
var places: Array[Dictionary] = [] # id, kind, road, s, side
var sites: Array[Dictionary] = [] # id, road, s, side, length, depth, place: see work_sites.gd, empty today
var _joins: Array[Array] = [] # per road: {"s","side","other","tail"}; tail = the other road ends here
var _lines: Dictionary = {}

static func of(region_id: int) -> RoadMap:
	var id: int = clampi(region_id,0,MAPS.size()-1)
	if not _made.has(id):
		var made := RoadMap.new(); made._read(id); _made[id] = made
	return _made[id]

## A copy that nobody else holds, with all its lines: region_swap.gd makes the next region beside the game.
static func fresh(region_id: int) -> RoadMap:
	var made := RoadMap.new(); made._read(clampi(region_id,0,MAPS.size()-1))
	for r: Dictionary in made.roads: made.line(int(r.id))
	return made

static func keep(region_id: int, map: RoadMap) -> void: _made[region_id] = map
## The region that was left behind goes out of memory; asked for again, it is read again.
static func forget(region_id: int) -> void: _made.erase(region_id)

## +1 or -1: the shorter way round the ring of regions.
static func direction(from: int, to: int) -> int: return 1 if posmod(to-from,10)<=5 else -1

func _read(id: int) -> void:
	region = id
	roads.append({"id":0,"name":MAIN_ROAD,"hi":"मुख्य सड़क","scenery":"","surface":str(Catalog.REGIONS[id].surface),"length":float(Catalog.REGIONS[id].length),"start":[],"end":[],"bridge":-1.0,"gate":-1,"portal":-1.0})
	for raw: Dictionary in MAPS[id].ROADS:
		roads.append({"id":roads.size(),"name":raw.name,"hi":raw.hi,"scenery":raw.scenery,"surface":raw.surface,"length":float(raw.length)+(Tunnel.LENGTH if int(raw.gate)>=0 else 0.0),"start":raw.start,"end":raw.end,"bridge":float(raw.bridge),"gate":int(raw.gate),"portal":float(raw.length) if int(raw.gate)>=0 else -1.0})
	for r: Dictionary in roads: _joins.append([])
	for r: Dictionary in roads:
		for tail in 2:
			var at: Array = r.end if tail==1 else r.start
			if not at.is_empty(): _joins[int(at[0])].append({"s":float(at[1]),"side":float(at[2]),"other":int(r.id),"tail":tail==1})
	for raw: Array in MAPS[id].PLACES:
		places.append({"id":places.size(),"kind":str(raw[0]),"road":int(raw[1]),"s":float(raw[2]),"side":float(raw[3])})
	# Service centres come last, so the numbers of the other places stay as saves know them.
	for raw: Array in SERVICE.SPOTS[id]:
		places.append({"id":places.size(),"kind":"service","road":int(raw[0]),"s":float(raw[1]),"side":float(raw[2])})
	sites = WorkSites.read(WorkSites.MARKS[id],roads,places)

## Roads that begin or end beside this road.
func joins(road: int) -> Array:
	return _joins[road] if road>=0 and road<_joins.size() else []

func length(road: int) -> float:
	return float(roads[clampi(road,0,roads.size()-1)].length)

## The middle of the tunnel to a neighbouring region, or {} if there is no road to it. Both regions
## draw the whole tunnel, so the two halves of a way over it add up to its real length.
func gate_to(other: int) -> Dictionary:
	for r: Dictionary in roads:
		if int(r.gate)==other: return {"road":int(r.id),"s":float(r.length)-Tunnel.LENGTH*0.5}
	return {}

## The far end of the tunnel to a neighbour, and the mouth where one comes out of it: for the guide.
func far_end(other: int) -> Dictionary:
	var g: Dictionary = gate_to(other)
	return {"road":g.road,"s":length(int(g.road))} if not g.is_empty() else {}
func mouth_of(other: int) -> Dictionary:
	var g: Dictionary = gate_to(other)
	return {"road":g.road,"s":portal(int(g.road))} if not g.is_empty() else {}

## Metres where the tunnel at the end of this road begins, or -1 on every other road.
func portal(road: int) -> float: return float(roads[clampi(road,0,roads.size()-1)].portal)

## Driving time of a way in seconds at the sensible speed of each road's surface.
func seconds(w: Dictionary) -> float:
	var t: float = 0.0
	for leg: Dictionary in w.get("legs",[]):
		t += absf(float(leg.to)-float(leg.from))/(float(SPEEDS.get(str(roads[int(leg.road)].surface),40.0))/3.6)
	return t

func has_road(road: int) -> bool: return road>=0 and road<roads.size()

func places_of(kind: String) -> Array[Dictionary]:
	return places.filter(func(p: Dictionary) -> bool: return p.kind==kind)

func place_on(road: int) -> Array[Dictionary]:
	return places.filter(func(p: Dictionary) -> bool: return int(p.road)==road)

## 5 m samples (x, y, z) of a road, made from the stored 20 m points. Road 0 is a copy for menus
## and missions: the world builds the old main road itself, the same to a few centimetres.
func line(road: int) -> PackedVector3Array:
	if _lines.has(road): return _lines[road]
	var raw: PackedByteArray = Marshalls.base64_to_raw(MAPS[region].MAIN if road==0 else MAPS[region].ROADS[road-1].line)
	var at := Vector3i(raw.decode_s32(0),raw.decode_s32(8),raw.decode_s32(4))
	var points := PackedVector3Array([Vector3(at)*0.01])
	for k in range(12,raw.size(),6):
		at += Vector3i(raw.decode_s16(k),raw.decode_s16(k+4),raw.decode_s16(k+2))
		points.append(Vector3(at)*0.01)
	var n: int = points.size()
	var dense := PackedVector3Array()
	for i in n-1:
		var a: Vector3 = points[i-1] if i>0 else points[0]*2.0-points[1]
		var d: Vector3 = points[i+2] if i<n-2 else points[n-1]*2.0-points[n-2]
		for t: float in [0.0,0.25,0.5,0.75]: dense.append(points[i].cubic_interpolate(points[i+1],a,d,t))
	dense.append(points[n-1])
	# Even spacing along the ground, exactly length/5 + 1 samples.
	var tunnel: bool = portal(road)>0.0
	var count: int = roundi((portal(road) if tunnel else length(road))/STEP)+1
	var along := PackedFloat32Array([0.0])
	for i in range(1,dense.size()): along.append(along[-1]+Vector2(dense[i].x-dense[i-1].x,dense[i].z-dense[i-1].z).length())
	var step: float = along[-1]/float(count-1)
	var out := PackedVector3Array(); var j: int = 0
	for i in count:
		var want: float = step*float(i)
		while j<dense.size()-2 and along[j+1]<want: j += 1
		out.append(dense[j].lerp(dense[j+1],clampf((want-along[j])/maxf(0.001,along[j+1]-along[j]),0.0,1.0)))
	if tunnel:
		var into: Transform3D = Tunnel.at(out[count-1],out[count-1]-out[count-2])
		for i in range(1,Tunnel.points().size()): out.append(into*Tunnel.points()[i])
	_lines[road] = out
	return out

## The shortest way between two spots: {"length","legs":[{"road","from","to"}]}, or {} if none.
## Legs are in driving order; from > to means driving that road backwards.
## closed = a spot {"road","s"} nobody can pass.
func way(a: Dictionary, b: Dictionary, closed: Dictionary = {}) -> Dictionary:
	# Every junction has one node per road that meets there, joined by a turn of no length.
	var best: Dictionary = {}; var back: Dictionary = {}
	var open: Array = [[0.0,int(a.road),float(a.s)]]
	best[_key(int(a.road),float(a.s))] = 0.0
	var goal: String = _key(int(b.road),float(b.s))
	while not open.is_empty():
		var k: int = 0
		for i in range(1,open.size()):
			if float(open[i][0])<float(open[k][0]): k = i
		var here: Array = open[k]; open.remove_at(k)
		var road: int = here[1]; var s: float = here[2]; var id: String = _key(road,s)
		if float(here[0])>float(best[id])+0.001: continue
		if id==goal: break
		var next: Array = [] # [road, s, cost]
		for stop: float in _stops(road): next.append([road,stop,absf(stop-s)])
		if road==int(b.road): next.append([road,float(b.s),absf(float(b.s)-s)])
		if not closed.is_empty() and int(closed.road)==road:
			next = next.filter(func(n: Array) -> bool: return (float(n[1])-float(closed.s))*(s-float(closed.s))>0.0)
		next.append_array(_turns(road,s))
		for n: Array in next:
			var nid: String = _key(n[0],n[1]); var cost: float = float(here[0])+float(n[2])
			if nid!=id and cost<float(best.get(nid,1.0e12))-0.001:
				best[nid] = cost; back[nid] = [road,s]; open.append([cost,n[0],n[1]])
	if not best.has(goal): return {}
	var nodes: Array = [[int(b.road),float(b.s)]]
	while back.has(_key(nodes[0][0],nodes[0][1])) and nodes.size()<60: nodes.push_front(back[_key(nodes[0][0],nodes[0][1])])
	var legs: Array[Dictionary] = []
	for i in range(1,nodes.size()):
		if nodes[i][0]!=nodes[i-1][0]: continue
		if not legs.is_empty() and int(legs[-1].road)==int(nodes[i][0]) and absf(float(legs[-1].to)-float(nodes[i-1][1]))<0.01: legs[-1].to = nodes[i][1]
		elif absf(float(nodes[i][1])-float(nodes[i-1][1]))>0.01: legs.append({"road":nodes[i][0],"from":nodes[i-1][1],"to":nodes[i][1]})
	if legs.is_empty(): legs.append({"road":int(b.road),"from":float(a.s) if int(a.road)==int(b.road) else float(b.s),"to":float(b.s)})
	return {"length":float(best[goal]),"legs":legs}

func _key(road: int, s: float) -> String: return "%d:%d"%[road,roundi(s*10.0)]

func _stops(road: int) -> Array:
	var out: Array = _joins[road].map(func(j: Dictionary) -> float: return float(j.s))
	if not roads[road].start.is_empty(): out.append(0.0)
	if not roads[road].end.is_empty(): out.append(length(road))
	return out

func _turns(road: int, s: float) -> Array:
	var out: Array = []
	for j: Dictionary in _joins[road]:
		if absf(float(j.s)-s)<0.06: out.append([int(j.other),length(int(j.other)) if j.tail else 0.0,0.0])
	var r: Dictionary = roads[road]
	if s<0.06 and not r.start.is_empty(): out.append([int(r.start[0]),float(r.start[1]),0.0])
	if s>length(road)-0.06 and not r.end.is_empty(): out.append([int(r.end[0]),float(r.end[1]),0.0])
	return out

func distance(a: Dictionary, b: Dictionary) -> float:
	var w: Dictionary = way(a,b)
	return float(w.length) if not w.is_empty() else -1.0

## The next turn on a way for a truck at s on the first leg: {"in":metres,"side","road"} or {}.
func next_turn(w: Dictionary) -> Dictionary:
	var legs: Array = w.get("legs",[])
	if legs.size()<2: return {}
	var a: Dictionary = legs[0]; var b: Dictionary = legs[1]
	var go: float = 1.0 if float(a.to)>=float(a.from) else -1.0
	var next: float = 1.0 if float(b.to)>=float(b.from) else -1.0
	var side: float = 0.0
	for j: Dictionary in _joins[int(a.road)]:
		if int(j.other)==int(b.road) and absf(float(j.s)-float(a.to))<0.1: side = float(j.side)*go
	if side==0.0:
		# From the end of a side road onto the road it meets: facing outward from the junction
		# side, a truck that goes on forwards there turns to the side the junction lies on.
		var r: Dictionary = roads[int(a.road)]
		var at: Array = r.end if go>0.0 else r.start
		if at.size()==3: side = float(at[2])*next
	return {"in":absf(float(a.to)-float(a.from)),"side":side,"road":int(b.road)}
