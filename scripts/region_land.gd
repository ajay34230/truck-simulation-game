class_name RegionLand
extends RefCounted
## Heights of the land between the roads: a 20 m grid made offline by tools/maps/build_land.py.
## Roads lie level with it. A marked cell belongs to a road strip, which draws it in detail.

const CELL: float = 20.0
const LANDS: Array[GDScript] = [
	preload("res://scripts/maps/land_0.gd"),preload("res://scripts/maps/land_1.gd"),preload("res://scripts/maps/land_2.gd"),preload("res://scripts/maps/land_3.gd"),preload("res://scripts/maps/land_4.gd"),
	preload("res://scripts/maps/land_5.gd"),preload("res://scripts/maps/land_6.gd"),preload("res://scripts/maps/land_7.gd"),preload("res://scripts/maps/land_8.gd"),preload("res://scripts/maps/land_9.gd")
]
static var _made: Dictionary = {}

var x0: float
var z0: float
var w: int
var h: int
var water: Array
var _data: PackedByteArray

static func of(region: int) -> RegionLand:
	if not _made.has(region):
		if _made.size()>1: _made.clear() # one region is about 150 kB
		_made[region] = fresh(region,RoadMap.of(region))
	return _made[region]

## A copy that nobody else holds: region_swap.gd makes the next region beside the game.
static func fresh(region: int, map: RoadMap) -> RegionLand:
	var made := RegionLand.new(LANDS[clampi(region,0,LANDS.size()-1)])
	for r: Dictionary in map.roads:
		if float(r.portal)>0.0: made._dig(map.line(int(r.id)),int(float(r.portal)/5.0))
	return made

## The region that was left behind goes out of memory.
static func forget(region: int) -> void: _made.erase(region)
static func keep(region: int, land: RegionLand) -> void: _made[region] = land

const DUG: float = 30.0 # m on each side of a tunnel's middle line
const DUG_LENGTH: float = 330.0 # as far as anybody sees it from outside
var _digs: Array[Dictionary] = [] # {"box","line","y"}: where a tunnel runs; no land and no plants inside it

## Lowers the land where a tunnel goes in, so that none of it stands inside. tunnel_portal.gd puts
## a hill with the old heights on top.
func _dig(line: PackedVector3Array, first: int) -> void:
	var some := PackedVector2Array(); var box := Rect2(Vector2(line[first].x,line[first].z),Vector2.ZERO)
	for i in range(first,first+int(DUG_LENGTH/5.0),2): some.append(Vector2(line[i].x,line[i].z)); box = box.expand(some[-1])
	box = box.grow(DUG); var y: float = line[first].y-1.6
	var dig: Dictionary = {"box":box,"line":some,"y":y,"was":{}}
	var ahead: Vector2 = (some[1]-some[0]).normalized()
	for j in range(maxi(0,floori((box.position.y-z0)/CELL)),mini(h-1,ceili((box.end.y-z0)/CELL))+1):
		for i in range(maxi(0,floori((box.position.x-x0)/CELL)),mini(w-1,ceili((box.end.x-x0)/CELL))+1):
			var at := Vector2(x0+i*CELL,z0+j*CELL)
			if node(i,j)<=y or (at-some[0]).dot(ahead)<-1.0 or _from(some,at)>DUG: continue
			dig.was[Vector2i(i,j)] = node(i,j)
			var k: int = (j*w+i)*2
			_data.encode_s16(k,(floori(y*10.0)<<1)|(_data.decode_s16(k)&1))
	_digs.append(dig)

func _from(line: PackedVector2Array, at: Vector2) -> float:
	var near: float = 1.0e9
	for p: Vector2 in line: near = minf(near,p.distance_squared_to(at))
	return sqrt(near)

## True on top of a tunnel, where only its hill is drawn.
func in_dig(x: float, z: float) -> bool:
	for d: Dictionary in _digs:
		if Rect2(d.box).has_point(Vector2(x,z)) and _from(d.line,Vector2(x,z))<DUG: return true
	return false

## The height of the land as it was before the tunnels were dug.
func natural(x: float, z: float) -> float:
	var a: float = clampf((x-x0)/CELL,0.0,float(w-1)-0.001); var b: float = clampf((z-z0)/CELL,0.0,float(h-1)-0.001)
	var i: int = int(a); var j: int = int(b)
	return lerpf(lerpf(_was(i,j),_was(i+1,j),a-i),lerpf(_was(i,j+1),_was(i+1,j+1),a-i),b-j)

func _was(i: int, j: int) -> float:
	for d: Dictionary in _digs: if d.was.has(Vector2i(i,j)): return d.was[Vector2i(i,j)]
	return node(i,j)

func _init(source: GDScript) -> void:
	x0 = source.X; z0 = source.Z; w = source.W; h = source.H; water = source.WATER
	_data = Marshalls.base64_to_raw(source.DATA).decompress(source.RAW,FileAccess.COMPRESSION_DEFLATE)

func node(i: int, j: int) -> float:
	return float(_data.decode_s16((clampi(j,0,h-1)*w+clampi(i,0,w-1))*2)>>1)*0.1

## True where a road strip draws the land instead of a land tile.
func is_road_cell(i: int, j: int) -> bool:
	return i>=0 and j>=0 and i<w and j<h and _data.decode_s16((j*w+i)*2)&1==1

func height(x: float, z: float) -> float:
	var a: float = clampf((x-x0)/CELL,0.0,float(w-1)-0.001); var b: float = clampf((z-z0)/CELL,0.0,float(h-1)-0.001)
	var k: int = (int(b)*w+int(a))*2; var u: float = a-floorf(a); var v: float = b-floorf(b); var down: int = w*2
	return lerpf(lerpf(float(_data.decode_s16(k)>>1),float(_data.decode_s16(k+2)>>1),u),lerpf(float(_data.decode_s16(k+down)>>1),float(_data.decode_s16(k+down+2)>>1),u),v)*0.1
