class_name Roadside
extends RefCounted
## Everything beside the road that a truck can touch: road edges, small open strips,
## the solid limit behind each strip, and loose things standing in it.
## mountain_world.gd draws from this file and truck.gd drives on it, so what is
## drawn and what is solid are the same numbers. Metres, SI units. side: -1 left, +1 right.
## "station" = one 5 m road sample. d = distance outward from the paved edge.

const STEP: float = 5.0
const EDGE: float = 0.62 # d of a road edge (rail, kerb, wall)
const TUNNEL_EDGE: float = 0.65
const SHOULDER: float = 0.8
const SHOULDER_DROP: float = 0.18
const TAPER: float = 3.2 # m the limit may move sideways in one station
const FACE_RUN: float = 0.20 # horizontal run of the solid face behind a strip
const MIN_FACE: float = 0.95 # m, never lower than a bumper
## City footpath: a raised strip along both sides. A truck can climb the kerb; the compound wall behind the path is the limit.
const WALK: float = 2.9 # d of that wall
const KERB: float = 0.15 # m high, let down to KERB_LOW at junctions
const KERB_LOW: float = 0.02
const KERB_D: Vector2 = Vector2(0.20,0.34) # d where the kerb starts and ends
const WALK_ROADS: Array[String] = ["highstreet","towers","oldtown","building","suburb"] # sceneries with footpaths in other regions
const STEEP: float = 2.2 # m of drop within 9.5 m: there the solid road edge stays
const END_WALL: float = 4.0 # m past both road ends
const YARD_DEPTH: float = 5.6 # d of the depot front

## Ground beside the road: grip, rolling drag, roughness, softness (0 hard, 1 bog).
## Game estimates. Same scale as RoadSurface.PROFILES.
const GROUND := {
	"gravel":[0.72,0.032,0.065,0.0], "grass":[0.62,0.055,0.090,0.35], "field":[0.58,0.066,0.100,0.50],
	"sand":[0.54,0.080,0.070,0.70], "forest":[0.56,0.068,0.110,0.55], "snow":[0.42,0.075,0.060,0.60],
	"rocky":[0.70,0.045,0.130,0.05], "paving":[0.90,0.018,0.030,0.0], "wet grass":[0.50,0.066,0.090,0.55],
	"beach":[0.56,0.070,0.070,0.60], "water":[0.45,0.090,0.080,0.45]
}
## edge = look of the road edge; face = look and height of the limit behind a strip;
## share = wanted part of the route with a strip on one side.
const STYLE: Array[Dictionary] = [
	{"edge":"rail","ground":"grass","face":"rock","height":4.5,"width":6.5,"share":0.24,"water":false,"thing":"rock"},
	{"edge":"rail","ground":"sand","face":"rock","height":2.6,"width":7.5,"share":0.30,"water":false,"thing":"rock"},
	{"edge":"concrete","ground":"paving","face":"wall","height":2.7,"width":6.5,"share":0.24,"water":false,"thing":"crate"},
	{"edge":"log","ground":"forest","face":"bank","height":1.7,"width":6.0,"share":0.20,"water":true,"thing":"tree"},
	{"edge":"rail","ground":"snow","face":"rock","height":3.0,"width":6.0,"share":0.22,"water":false,"thing":"tree"},
	{"edge":"stone","ground":"field","face":"stone","height":1.15,"width":7.5,"share":0.30,"water":true,"thing":"tree"},
	{"edge":"rail","ground":"beach","face":"rock","height":1.6,"width":7.0,"share":0.26,"water":true,"thing":"rock"},
	{"edge":"rail","ground":"rocky","face":"rock","height":5.5,"width":6.5,"share":0.24,"water":false,"thing":"rock"},
	{"edge":"concrete","ground":"paving","face":"wall","height":2.4,"width":7.0,"share":0.26,"water":false,"thing":"crate"},
	{"edge":"stone","ground":"wet grass","face":"bank","height":2.2,"width":6.0,"share":0.20,"water":true,"thing":"tree"}
]
const NOTHING: Dictionary = {"h":0.0,"kind":"","depth":0.0}
const WATER_LEVEL: float = -0.42 # below the paved edge
const WATER_BED: float = -0.95

const MARKET: float = 4.6 # metres from the road to the kerb in front of the stalls

class Strip extends RefCounted:
	var side: float
	var first: int # stations; the limit is back at EDGE on both of them
	var last: int
	var width: float
	var water: bool
	var yard: bool
	var walk: bool
	var market: bool # open ground in front of a settlement: a low wall, nothing in the way
	var slope: float
	var things: Array[Dictionary] = []

var world: Node
var style: Dictionary = STYLE[0]
var strips: Array[Strip] = []
var broken: Dictionary = {} # thing id -> flat push direction, for this drive
var _count: int = 0
var _half: PackedFloat32Array
var _reach: Array[PackedFloat32Array] = [PackedFloat32Array(),PackedFloat32Array()] # d of the limit
var _strip_of: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array()]
var _forks: Dictionary = {} # station -> bridge, where the road to the bypass is not yet divided
var _gores: Array[Dictionary] = [] # first divided stations
var _bridge_of: Dictionary = {} # station -> bridge while a bypass exists
var _solids: Dictionary = {}
var _cliff: PackedFloat32Array # share of a dangerous part, signed with the side of its drop; empty on other roads
var _rail: Dictionary = {} # stations with a piece of barrier on the drop side
var _bite: PackedFloat32Array # metres missing from the paving on the drop side
var _mouth_of: Array[PackedByteArray] = [PackedByteArray(),PackedByteArray()]

func _init(owner_world: Node) -> void:
	world = owner_world

static func side_index(side: float) -> int:
	return 1 if side>0.0 else 0

func build() -> void:
	style = STYLE[clampi(int(world.region_id),0,STYLE.size()-1)]
	strips.clear(); broken.clear(); _solids.clear(); _forks.clear(); _gores.clear(); _bridge_of.clear()
	_count = world._positions.size()
	_half = PackedFloat32Array(); _half.resize(_count)
	for k in 2:
		_reach[k] = PackedFloat32Array(); _reach[k].resize(_count)
		_strip_of[k] = PackedInt32Array(); _strip_of[k].resize(_count); _strip_of[k].fill(-1)
	for i in _count:
		_half[i] = float(world._widths[i])*0.5
		var d: float = TUNNEL_EDGE if world._is_tunnel(float(i)*STEP) else EDGE
		_reach[0][i] = d; _reach[1][i] = d
	_build_forks()
	_build_mouths()
	_build_cliffs()
	_place_strips()

# ---------------------------------------------------------------- dangerous parts

func _build_cliffs() -> void:
	_cliff = PackedFloat32Array(); _bite = PackedFloat32Array(); _rail.clear()
	var here: Array = Cliffs.list(int(world.region_id),int(world.road_id))
	if here.is_empty(): return
	_cliff.resize(_count); _bite.resize(_count)
	for c: Array in here:
		var a: int = int(c[1])/int(STEP); var z: int = mini(_count-1,int(c[2])/int(STEP)); var side: float = float(c[3]); var best: int = -1; var sharp: float = 0.0
		for i in range(a,z+1):
			_cliff[i] = side*float(Cliffs.at(int(world.region_id),int(world.road_id),float(i)*STEP).get("share",0.0))
			# The worst bend: where a truck that goes straight on flies out.
			if i>a+10 and i<z-10 and -float(world._curves[i])*side>sharp: sharp = -float(world._curves[i])*side; best = i
		# A short barrier there, with a piece knocked out of it, and a shorter one at the start.
		if best<0: best = (a+z)/2
		for i: int in [best-3,best-2,best+1,best+2,a+7,a+8]: _rail[i] = true
		var rng := RandomNumberGenerator.new(); rng.seed = a*31+int(world.road_id)*977
		for n in 2:
			for turn in 12:
				var mid: int = rng.randi_range(a+12,z-12)
				if range(mid-4,mid+5).any(func(k: int) -> bool: return _rail.has(k) or _bite[k]>0.0) or range(mid-7,mid+8).any(func(k: int) -> bool: return float(world.ice_at(float(k)*STEP))>0.0): continue
				for k in range(-1,3): _bite[mid+k] = Cliffs.BITE*[0.45,1.0,0.85,0.35][k+1]
				break

## Side of the drop where the road is deadly (-1, +1), 0 elsewhere.
func drop_side(i: int) -> float:
	return 0.0 if _cliff.is_empty() or absf(_cliff[clampi(i,0,_count-1)])<Cliffs.SURE else signf(_cliff[clampi(i,0,_count-1)])
func is_cliff(i: int) -> bool: return not _cliff.is_empty() and (_cliff[clampi(i,0,_count-1)]!=0.0 or _cliff[clampi(i+1,0,_count-1)]!=0.0)
## The rock itself is the limit; where it is still low at both ends, the usual rail stands in front of it.
func on_wall(i: int, side: float) -> bool: return drop_side(i)==-side and drop_side(i+1)==-side
## The drop side between two stations has no barrier.
func is_drop(i: int, side: float) -> bool: return drop_side(i)==side and drop_side(i+1)==side and not _rail.has(i)
func bite(i: int, side: float) -> float: return _bite[clampi(i,0,_count-1)] if not _bite.is_empty() and side*_cliff[clampi(i,0,_count-1)]>0.0 else 0.0
## Metres from the middle of the road to the edge that still carries, towards side.
func firm(s: float, side: float) -> float:
	var i: int = clampi(int(s/STEP),0,_count-2); var u: float = clampf(s/STEP-float(i),0.0,1.0); return lerpf(_half[i]-bite(i,side),_half[i+1]-bite(i+1,side),u)

# ---------------------------------------------------------------- bypass forks

func _build_forks() -> void:
	for b: Dictionary in world._bridges:
		var a: int = int(float(b.branch_start)/STEP)
		var z: int = int(float(b.branch_end)/STEP)
		var divided: bool = false
		for i in range(a,z+1):
			var s: float = float(i)*STEP
			_bridge_of[i] = b
			var off: float = absf(world._branch_offset(s,b))
			var wb: float = float(world.pose(s,int(b.id)).width)*0.5
			var open: bool = off < _half[i]+wb+EDGE*2.0+0.35
			if open: _forks[i] = b
			if open==divided and i>a:
				_gores.append({"station":i if not open else i-1,"bridge":b})
			divided = not open

func is_fork(i: int, side: float) -> bool:
	return _forks.has(i) and side==float(_forks[i].detour_side)

# ---------------------------------------------------------------- junctions

func _build_mouths() -> void:
	for k in 2:
		_mouth_of[k] = PackedByteArray(); _mouth_of[k].resize(_count)
	for m: Dictionary in world.mouths:
		var span: Vector2i = world.mouth_span(m)
		for i in range(span.x,span.y): _mouth_of[side_index(float(m.side))][i] = 1
	for k in 2:
		if not world.has_start_wall():
			for i in world.NECK: _mouth_of[k][i] = 1
		if not world.has_end_wall():
			for i in world.NECK+1: _mouth_of[k][_count-1-i] = 1

## True where the interval i to i+1 belongs to a junction: paved, without an edge of its own.
func is_mouth(i: int, side: float) -> bool:
	return i>=0 and i<_count and _mouth_of[side_index(side)][i]==1

# ---------------------------------------------------------------- open strips

func _place_strips() -> void:
	# A yard in front of both depots, then short strips spread along the route.
	for y: Array in world.yard_spans(): _try_strip(float(y[0]),int(y[1]),int(y[2]),float(y[3]) if y.size()>3 else YARD_DEPTH,true)
	_place_halls()
	if has_walks(): _place_walks(); return
	for h: Dictionary in world.hamlets():
		for side_: float in [-1.0,1.0]:
			var mid: int = roundi(float(h.s)/STEP)
			if _try_strip(side_,mid-6,mid+6,MARKET,false): strips[-1].market = true
	var rng := RandomNumberGenerator.new(); rng.seed = 77003+int(world.region_id)*9173+int(world.road_id)*611953
	var length: float = float(_count-1)*STEP
	var wanted: float = length*float(style.share)
	var sofar: float = 0.0
	var side: float = 1.0 if int(world.region_id)%2==0 else -1.0
	var i: int = 34
	while i<_count-46:
		var ideal: float = wanted*float(i)/float(_count)
		var made: bool = false
		if sofar<=ideal:
			var long: int = rng.randi_range(9,17) # 45 to 85 m
			var width: float = float(style.width)*rng.randf_range(0.82,1.12)
			for turn in 2:
				if _try_strip(side,i,i+long,width,false):
					sofar += float(long)*STEP; side = -side; i += long+5; made = true
					break
				side = -side
		if not made: i += 2
	for n in strips.size(): _fill_strip(n,rng)

func has_walks() -> bool:
	return int(world.region_id)==2 or world.map!=null and int(world.road_id)<world.map.roads.size() and WALK_ROADS.has(str(world.map.roads[int(world.road_id)].scenery))

## Footpaths everywhere but on bridges, in tunnels, beside yards and above steep drops.
func _place_walks() -> void:
	for side: float in [-1.0,1.0]:
		var k: int = side_index(side); var from: int = -1
		for i in range(1,_count):
			var free: bool = i<_count-1 and _walk_here(i,side,k)
			if free and from<0: from = i
			var cut: bool = free and _mouth_of[k][i]==1 # the junction starts here
			if from>=0 and (not free or cut):
				var last: int = i if cut else i-1
				if last-from>=2 or last>from and _mouth_of[k][from-1]==1: _add_walk(side,k,from,last)
				from = -1

func _walk_here(i: int, side: float, k: int) -> bool:
	if _strip_of[k][i]>=0 or _mouth_of[k][i]==1 and _mouth_of[k][i-1]==1: return false
	var s: float = float(i)*STEP
	for near: int in [i-2,i,i+2]: if _bridge_of.has(near) or world._is_bridge(float(near)*STEP): return false
	if world._is_tunnel(s-15.0) or world._is_tunnel(s+15.0): return false
	return not is_steep(i,side) and _clear_of_other_roads(i,side,_half[i]+WALK+0.5)

func is_steep(i: int, side: float) -> bool:
	if world.land==null: return false
	for d: float in [5.0,9.5]:
		var at: Vector3 = world._point(float(i)*STEP,side*(_half[clampi(i,0,_count-1)]+d))
		if at.y-world.land.height(at.x,at.z)>STEEP: return true
	return false

func _add_walk(side: float, k: int, first: int, last: int) -> void:
	var strip := Strip.new(); strip.side = side; strip.first = first; strip.last = last; strip.width = WALK; strip.walk = true
	for i in range(first,last+1):
		# Beside a road edge the limit runs back to it; at a junction the path stays open and goes on round the corner.
		_reach[k][i] = EDGE if i==first and _mouth_of[k][i-1]==0 or i==last and _mouth_of[k][i]==0 else WALK
		_strip_of[k][i] = strips.size()
	strips.append(strip)

func kerb_height(i: int, side: float) -> float:
	var k: int = side_index(side); return KERB_LOW if _mouth_of[k][clampi(i,0,_count-1)]==1 or _mouth_of[k][clampi(i-1,0,_count-1)]==1 else KERB

## Colour number and height of the compound wall at a station, a new one every 30 m or so.
func wall_kind(i: int, side: float) -> int: return posmod(hash([int(world.region_id),int(world.road_id),int(side),i/7]),6)

## Walls of the service centres, and their doors while these are shut.
var halls: Array[Dictionary] = [] # {"s", "walls": lines, "doors": [line, line], "shut": [bool, bool]}
func _place_halls() -> void:
	halls.clear()
	for p: Dictionary in world.map.place_on(int(world.road_id)) if world.map!=null else []:
		if str(p.kind)=="service": halls.append(ServiceHall.solids(world,p))

## which = 0 for the door at the start of the road, 1 for the one at its end.
func shut_door(s: float, which: int, shut: bool) -> void:
	for h: Dictionary in halls:
		if absf(float(h.s)-s)<1.0 and bool(h.shut[which])!=shut: h.shut[which] = shut; _solids.clear()

func _try_strip(side: float, first: int, last: int, width: float, yard: bool) -> bool:
	var k: int = side_index(side)
	for i in range(first-2,last+3):
		if i<1 or i>=_count-1: return false
		if _strip_of[k][i]>=0 or _mouth_of[k][i]==1: return false
		if yard: continue
		if is_cliff(i): return false
		var s: float = float(i)*STEP
		if _bridge_of.has(i) or _bridge_of.has(i-8) or _bridge_of.has(i+8): return false
		if world._is_tunnel(s-25.0) or world._is_tunnel(s+25.0): return false
		if not world._turning_bay_at(s-30.0).is_empty() or not world._turning_bay_at(s+30.0).is_empty(): return false
		for c: float in world._checkpoints:
			if absf(c-s)<14.0: return false
		# Sharp bends keep their edge.
		if absf(float(world._curves[i]))>0.0135: return false
		if i%3==0 and not _clear_of_other_roads(i,side,_half[i]+width+FACE_RUN): return false
	var strip := Strip.new()
	strip.side = side; strip.first = first; strip.last = last; strip.width = width; strip.yard = yard
	var n: int = strips.size()
	for i in range(first,last+1):
		var near_end: int = mini(i-first,last-i)
		_reach[k][i] = minf(width,EDGE+TAPER*float(near_end))
		_strip_of[k][i] = n
	strips.append(strip)
	return true

func _clear_of_other_roads(i: int, side: float, reach: float) -> bool:
	var p: Vector3 = world._positions[i]
	var f: Vector3 = world._forwards[i]
	var at := Vector2(p.x,p.z)+Vector2(-f.z,f.x).normalized()*side*reach
	for j in range(0,_count,4):
		if absi(j-i)<18: continue
		var q: Vector3 = world._positions[j]
		if at.distance_squared_to(Vector2(q.x,q.z))<484.0: return false
	return true

func _fill_strip(n: int, rng: RandomNumberGenerator) -> void:
	var strip: Strip = strips[n]
	if strip.market: return
	strip.water = bool(style.water) and not strip.yard and n%3==1
	strip.slope = 0.0 if strip.yard else rng.randf_range(-0.07,0.07)
	if strip.yard or strip.water: return
	# One loose or standing thing about every 20 m, close to the limit, so a truck can pass.
	var i: int = strip.first+3
	while i<=strip.last-3:
		if rng.randf()<0.78:
			var kind: String = str(style.thing) if rng.randf()<0.72 else ("tree" if float(world._region.tree_density)>0.1 else "rock")
			var size: float = rng.randf_range(0.8,1.45) if kind=="tree" else (rng.randf_range(0.65,0.95) if kind=="rock" else rng.randf_range(0.8,1.1))
			var d: float = _reach[side_index(strip.side)][i]-rng.randf_range(0.7,1.5)
			strip.things.append({"id":n*100+strip.things.size(),"station":i,"side":strip.side,"d":d,"kind":kind,"size":size,"yaw":rng.randf_range(0.0,TAU)})
		i += rng.randi_range(3,5)

func strip_at(i: int, side: float) -> Strip:
	var n: int = _strip_of[side_index(side)][clampi(i,0,_count-1)]
	return strips[n] if n>=0 else null

func reach_at(i: int, side: float) -> float:
	return _reach[side_index(side)][clampi(i,0,_count-1)]

## True where the road between station i and i+1 has a drawn, solid road edge.
func has_edge(i: int, side: float) -> bool:
	return not is_open(i,side) and not is_joined(i,side) and not is_drop(i,side)

## True where main road and bypass are still one wide road, so nothing stands between them.
func is_joined(i: int, side: float) -> bool:
	return is_mouth(i,side) or (_bridge_of.has(i) and _bridge_of.has(i+1) and (is_fork(i,side) or is_fork(i+1,side)))

func is_open(i: int, side: float) -> bool:
	var k: int = side_index(side)
	var n: int = _strip_of[k][clampi(i,0,_count-1)]
	return n>=0 and n==_strip_of[k][clampi(i+1,0,_count-1)]

## Part of the route with an open strip on at least one side, and part of all edges that is open.
func open_share() -> Vector2:
	var any: int = 0; var both: int = 0
	for i in _count-1:
		var l: bool = is_open(i,-1.0) and not strip_at(i,-1.0).walk; var r: bool = is_open(i,1.0) and not strip_at(i,1.0).walk
		any += 1 if l or r else 0; both += (1 if l else 0)+(1 if r else 0)
	return Vector2(float(any),float(both)*0.5)/float(maxi(1,_count-1))

## Room for a truck centre: signed offsets from the road centre to both limits. Used only
## as a last safety net behind the solid shapes, and for the traffic cars.
func limits(s: float) -> Vector2:
	var q: float = clampf(s/STEP,0.0,float(_count-1)-0.001)
	var i: int = int(q); var u: float = q-float(i)
	var out := Vector2.ZERO
	for k in 2:
		var side: float = -1.0 if k==0 else 1.0
		var a: float = _outer(i,side); var b: float = _outer(i+1,side)
		if k==0: out.x = -lerpf(a,b,u)
		else: out.y = lerpf(a,b,u)
	return out

func _outer(i: int, side: float) -> float:
	if is_mouth(i,side) or is_mouth(i-1,side): return 60.0
	if is_fork(i,side):
		var b: Dictionary = _forks[i]
		return maxf(_half[i],absf(world._branch_offset(float(i)*STEP,b))+float(world.pose(float(i)*STEP,int(b.id)).width)*0.5)+EDGE
	return _half[i]+_reach[side_index(side)][i]

# ---------------------------------------------------------------- ground

## The drawn cross-section of a strip: 6 lateral offsets d and heights. Empty for a plain edge.
func has_row(i: int, side: float) -> bool:
	return strip_at(i,side)!=null

func row(i: int, side: float, natural_near: float, natural_far: float) -> PackedVector2Array:
	var strip: Strip = strip_at(i,side)
	var w: float = reach_at(i,side)
	if strip.walk:
		var h: float = kerb_height(i,side); return PackedVector2Array([Vector2(KERB_D.x,0.0),Vector2(KERB_D.y,h),Vector2(w,h),Vector2(w+0.30,minf(h-0.05,natural_near)),Vector2(w+11.3,natural_near),Vector2(100.0,natural_far)])
	var d0: float = minf(SHOULDER,w)
	var face: float = _face_height(i,strip,w)
	var run: float = 0.12 if str(style.face) in ["wall","stone"] or strip.yard or strip.market else FACE_RUN
	var toe: float = _strip_height(i,strip,w,w)
	var top: float = toe+face
	var back: float = maxf(natural_near,top) if natural_near>top*0.6 else natural_near
	if strip.yard: back = minf(0.0,natural_near)
	return PackedVector2Array([Vector2(d0,_strip_height(i,strip,d0,w)),Vector2((d0+w)*0.5,_strip_height(i,strip,(d0+w)*0.5,w)),Vector2(w,toe),Vector2(w+run,top),Vector2(w+run+11.0,back),Vector2(100.0,natural_far)])

func _face_height(i: int, strip: Strip, w: float) -> float:
	if strip.yard: return 1.1
	if strip.market: return MIN_FACE # low enough to see the stalls over it, high enough to be seen
	var full: float = float(style.height)
	# A cut hillside is high, the lip above a drop is a low ridge.
	if str(style.face)=="rock" and world._hill(float(i)*STEP,strip.side)<0.12: full = minf(full,1.5)
	return maxf(MIN_FACE,lerpf(MIN_FACE,full,clampf((w-EDGE)/4.0,0.0,1.0))*(1.0 if str(style.face) in ["wall","stone"] else 0.86+0.14*sin(float(i)*2.1)))

func _strip_height(i: int, strip: Strip, d: float, w: float) -> float:
	if strip.yard: return 0.0
	var shoulder: float = -SHOULDER_DROP*minf(1.0,d/SHOULDER)
	if d<=SHOULDER: return shoulder
	var share: float = clampf((w-EDGE)/3.0,0.0,1.0)
	if strip.water: return lerpf(shoulder,WATER_BED,smoothstep(0.25,0.95,d/maxf(w,0.01))*share)
	var bumps: float = 0.16*sin(float(i)*1.37+strip.side)+0.10*sin(float(i)*0.61+d)
	return shoulder+(strip.slope*(d-SHOULDER)+bumps*smoothstep(SHOULDER,SHOULDER+2.0,d))*share

## Height above the flat road cross-section, ground kind and water depth under one point.
## lat = signed offset from the main road centre. Uses the same triangles as the drawing.
func ground(s: float, lat: float) -> Dictionary:
	if s<0.0 or s>=float(_count-1)*STEP: return NOTHING
	var q: float = s/STEP
	var i: int = mini(int(q),_count-2); var u: float = q-float(i)
	var d: float = absf(lat)-lerpf(_half[i],_half[i+1],u)
	var side: float = 1.0 if lat>0.0 else -1.0
	if d<=0.0 and (_bite.is_empty() or absf(lat)<=firm(s,side)): return NOTHING
	if is_joined(i,side): return NOTHING
	var strip: Strip = strip_at(i,side)
	if strip!=null and strip.walk and d>reach_at(i,side)+0.35: return {"h":kerb_height(i,side),"kind":"paving","depth":0.0}
	if strip==null and is_drop(i,side):
		# Loose rim without a hold: a wheel that stands on it hangs down.
		var over: float = absf(lat)-firm(s,side); return {"h":-minf(0.5,maxf(0.0,over-0.1)*1.1),"kind":"gravel","depth":0.0}
	if strip==null or not is_open(i,side):
		return {"h":-SHOULDER_DROP*minf(1.0,d/SHOULDER),"kind":"gravel","depth":0.0}
	var a: Array[Vector2] = _drive_row(i,strip); var b: Array[Vector2] = _drive_row(i+1,strip)
	var h: float = b[3].y if u>0.5 else a[3].y
	for j in 3:
		if d<=lerpf(a[j+1].x,b[j+1].x,u) or j==2:
			h = _quad_height(a[j],a[j+1],b[j],b[j+1],u,d)
			break
	var kind: String = "paving" if strip.yard or strip.walk else ("gravel" if d<SHOULDER else str(style.ground))
	var depth: float = maxf(0.0,WATER_LEVEL-h) if strip.water else 0.0
	return {"h":h,"kind":"water" if depth>0.05 else kind,"depth":depth}

func _drive_row(i: int, strip: Strip) -> Array[Vector2]:
	var w: float = reach_at(i,strip.side)
	if strip.walk: var h: float = kerb_height(i,strip.side); return [Vector2(0.0,0.0),Vector2(KERB_D.x,0.0),Vector2(KERB_D.y,h),Vector2(w,h)]
	var d0: float = minf(SHOULDER,w); var m: float = (d0+w)*0.5
	return [Vector2(0.0,0.0),Vector2(d0,_strip_height(i,strip,d0,w)),Vector2(m,_strip_height(i,strip,m,w)),Vector2(w,_strip_height(i,strip,w,w))]

static func _quad_height(a: Vector2, b: Vector2, c: Vector2, e: Vector2, u: float, d: float) -> float:
	# a,b at u=0 and c,e at u=1; x = lateral, y = height. The quad is drawn as (a,c,b),(b,c,e).
	var on_diagonal: float = lerpf(b.x,c.x,u)
	if d<=on_diagonal: return _plane(Vector3(0,a.x,a.y),Vector3(1,c.x,c.y),Vector3(0,b.x,b.y),u,d)
	return _plane(Vector3(0,b.x,b.y),Vector3(1,c.x,c.y),Vector3(1,e.x,e.y),u,d)

static func _plane(p: Vector3, q: Vector3, r: Vector3, u: float, d: float) -> float:
	var det: float = (q.x-p.x)*(r.y-p.y)-(r.x-p.x)*(q.y-p.y)
	if absf(det)<0.00001: return maxf(p.z,maxf(q.z,r.z)) if d<p.y else r.z
	var m: float = ((u-p.x)*(r.y-p.y)-(r.x-p.x)*(d-p.y))/det
	var n: float = ((q.x-p.x)*(d-p.y)-(u-p.x)*(q.y-p.y))/det
	return p.z+m*(q.z-p.z)+n*(r.z-p.z)

# ---------------------------------------------------------------- solid shapes

## Flat (x,z) shapes of the interval from station i to i+1: "lines" = [a,b,kind], "posts" = circles.
func solids(i: int) -> Dictionary:
	if _solids.has(i): return _solids[i]
	if _solids.size()>160: _solids.clear()
	var lines: Array = []; var posts: Array = []
	var s0: float = float(i)*STEP; var s1: float = s0+STEP
	if (i==-1 and world.has_start_wall()) or (i==_count-1 and world.has_end_wall()):
		# A wall across the yard at both ends of the road.
		var s: float = -END_WALL if i==-1 else float(_count-1)*STEP+END_WALL
		var half: float = _half[0 if i==-1 else _count-1]+EDGE
		lines.append([_flat(s,-half),_flat(s,half),"end wall"])
		for side: float in [-1.0,1.0]: lines.append([_flat(minf(s,s0 if i>0 else 0.0),side*half),_flat(maxf(s,s0 if i>0 else 0.0),side*half),"edge"])
	elif i>=0 and i<_count-1:
		for side: float in [-1.0,1.0]:
			if has_edge(i,side):
				lines.append([_flat(s0,side*(_half[i]+reach_at(i,side))),_flat(s1,side*(_half[i+1]+reach_at(i+1,side))),"rock" if on_wall(i,side) else "edge"])
			elif is_open(i,side):
				lines.append([_flat(s0,side*(_half[i]+reach_at(i,side))),_flat(s1,side*(_half[i+1]+reach_at(i+1,side))),str(style.face)])
			var strip: Strip = strip_at(i,side)
			if strip!=null and (i==strip.first or i==strip.last) and reach_at(i,side)<EDGE+0.3:
				posts.append({"at":_flat(s0,side*(_half[i]+EDGE)),"r":0.17,"strength":-1.0,"kind":"edge end","id":-1})
		if _bridge_of.has(i) and _bridge_of.has(i+1):
			var b: Dictionary = _bridge_of[i]; var id: int = int(b.id); var out: float = float(b.detour_side)
			var w0: float = float(world.pose(s0,id).width)*0.5+EDGE; var w1: float = float(world.pose(s1,id).width)*0.5+EDGE
			if bypass_edge(i,out): lines.append([_flat(s0,out*w0,id),_flat(s1,out*w1,id),"edge"])
			if bypass_edge(i,-out): lines.append([_flat(s0,-out*w0,id),_flat(s1,-out*w1,id),"edge"])
		for g: Dictionary in _gores:
			if int(g.station)==i: posts.append({"at":gore_point(g),"r":0.55,"strength":-1.0,"kind":"gore","id":-1})
		for strip: Strip in strips:
			if i<strip.first or i>strip.last: continue
			for thing: Dictionary in strip.things:
				if int(thing.station)==i and not broken.has(int(thing.id)): posts.append(_post(thing))
	for h: Dictionary in halls:
		lines.append_array(h.walls.get(i,[]))
		for which in 2: if bool(h.shut[which]) and int(h.door_at[which])==i: lines.append(h.doors[which])
	var made := {"lines":lines,"posts":posts}
	_solids[i] = made
	return made

func _flat(s: float, lat: float, branch: int = 0) -> Vector2:
	var p: Vector3 = world._point(s,lat,0.0,branch)
	return Vector2(p.x,p.z)

## The outside of a bypass has an edge as soon as it leaves the main road's own edge.
func bypass_edge(i: int, side: float) -> bool:
	var b: Dictionary = _bridge_of.get(i,{})
	if b.is_empty() or not _bridge_of.has(i+1): return false
	if side!=float(b.detour_side): return not (_forks.has(i) or _forks.has(i+1))
	return true

func gore_point(g: Dictionary) -> Vector2:
	var i: int = int(g.station); var s: float = float(i)*STEP; var b: Dictionary = g.bridge
	var out: float = float(b.detour_side)
	var a: Vector2 = _flat(s,out*(_half[i]+EDGE))
	var z: Vector2 = _flat(s,-out*(float(world.pose(s,int(b.id)).width)*0.5+EDGE),int(b.id))
	return (a+z)*0.5

func thing_position(thing: Dictionary) -> Vector3:
	var s: float = float(thing.station)*STEP; var side: float = float(thing.side)
	var lat: float = side*(_half[int(thing.station)]+float(thing.d))
	return world._point(s,lat,float(ground(s+0.001,lat).h))

func _post(thing: Dictionary) -> Dictionary:
	var at: Vector3 = thing_position(thing); var size: float = float(thing.size)
	# strength = joules to knock it down; below zero it never moves.
	match str(thing.kind):
		"tree": return {"at":Vector2(at.x,at.z),"r":0.17*size,"strength":60000.0*size*size*size,"kind":"tree","id":int(thing.id)}
		"crate": return {"at":Vector2(at.x,at.z),"r":0.55*size,"strength":2500.0,"kind":"crate","id":int(thing.id)}
	return {"at":Vector2(at.x,at.z),"r":0.88*size,"strength":-1.0,"kind":"rock","id":int(thing.id)}

func knock_down(id: int, push: Vector2) -> void:
	broken[id] = push.normalized()
	_solids.erase(int(strips[id/100].things[id%100].station))

func stand_up_all() -> void:
	broken.clear(); _solids.clear()
