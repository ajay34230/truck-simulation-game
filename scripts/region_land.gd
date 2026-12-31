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
		_made[region] = RegionLand.new(LANDS[clampi(region,0,LANDS.size()-1)])
	return _made[region]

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
