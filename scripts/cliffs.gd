class_name Cliffs
extends RefCounted
## Dangerous parts of a mountain road: rock wall on one side, a deep drop on the other, a narrow road between them.
## One list for everything: tools/maps/build_land.py cuts the land from it (run it again after a change here), roadside.gd makes
## the edge, mountain_world.gd draws, truck.gd falls. d = metres beyond the paved edge, heights from the road's level.
## Each row: road, first metre, last metre, side of the drop (-1 left, +1 right).
const LIST := {0:[
	[0,1515,1865,-1],[0,2745,3010,1],[0,4390,4735,1],
	[1,320,710,-1],[1,1375,1725,-1],[1,4210,4470,1],
	[3,1495,1815,1],[3,2045,2350,-1],[3,2475,2825,-1],
	[6,760,1090,1],[6,2055,2405,1],[6,2530,2965,-1],
	[8,265,670,-1],[8,795,1205,1],[8,3800,4215,-1],[8,4430,4775,-1],
	[10,345,745,-1],[10,965,1265,-1],[10,1390,1795,1],
	[11,870,1245,1],[11,2710,3135,-1],[12,1470,1720,-1]
]}
## Cross-section as [d, height]; build_land.py reads the same two lines.
const DROP: Array[Vector2] = [Vector2(0.0,0.0),Vector2(0.8,-0.18),Vector2(1.7,-5.0),Vector2(9.5,-27.0),Vector2(20.0,-46.0),Vector2(42.0,-68.0),Vector2(90.0,-85.0)]
const WALL: Array[Vector2] = [Vector2(0.0,0.0),Vector2(0.62,0.0),Vector2(1.5,5.5),Vector2(9.5,15.0),Vector2(20.0,25.0),Vector2(42.0,41.0),Vector2(90.0,60.0)]
const FADE: float = 40.0 # metres at both ends in which wall and drop grow
const NARROW: float = 5.9 # width of the paving
const RACING: float = 8.6 # the same for a race
const BITE: float = 0.95 # metres that a broken edge has lost
const SURE: float = 0.5 # share from which the edge is open and deadly

static func list(region: int, road: int) -> Array: return (LIST.get(region,[]) as Array).filter(func(c: Array) -> bool: return int(c[0])==road)

## {"side" of the drop, "share" 0 to 1, "from", "to"} or {}.
static func at(region: int, road: int, s: float) -> Dictionary:
	for c: Array in LIST.get(region,[]):
		if int(c[0])==road and s>float(c[1]) and s<float(c[2]): return {"side":float(c[3]),"share":smoothstep(0.0,FADE,minf(s-float(c[1]),float(c[2])-s)),"from":float(c[1]),"to":float(c[2])}
	return {}

static func width(region: int, road: int, s: float, base: float, race: bool = false) -> float:
	if not LIST.has(region): return base
	var c: Dictionary = at(region,road,s); return base if c.is_empty() else lerpf(base,minf(base,RACING if race else NARROW),float(c.share))

static func height(line: Array[Vector2], d: float) -> float:
	for i in range(1,line.size()): if d<=line[i].x: return lerpf(line[i-1].y,line[i].y,(d-line[i-1].x)/(line[i].x-line[i-1].x))
	return line[-1].y
