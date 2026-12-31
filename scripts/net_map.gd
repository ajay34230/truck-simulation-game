class_name NetMap
extends Control
## The whole road network of a region on one page: every road, the places, the truck and the way.
const Map = preload("res://scripts/road_map.gd")
const Guide = preload("res://scripts/trip_guide.gd")
const COLORS: Dictionary = {"store":Color("#e3b45d"),"farm":Color("#8fc06a"),"work":Color("#c98a5a"),"people":Color("#d9dde0"),"fuel":Color("#e2584a"),"gate":Color("#6fb4e8"),"service":Color("#4fd3c4")}
const GROUPS: Dictionary = {"service":"service","pump":"fuel","fuel_co":"fuel","farm":"farm","dairy":"farm","feed_mill":"farm","milk_plant":"farm","factory":"work","mine":"work","quarry":"work","sawmill":"work","power":"work","site":"work","gate":"gate","house":"people","hotel":"people","school":"people","clinic":"people","camp":"people"}

var region: int = 0
var way := PackedVector2Array()
var stops: Array = [] # [point, 0 done, 1 later, 2 next]
var truck: Vector2 = Vector2.INF
var _box := Rect2()

static func group(kind: String) -> String: return str(GROUPS.get(kind,"store"))

func setup(id: int) -> void:
	region = id; _box = Rect2()
	for line: PackedVector2Array in Guide.roads(region):
		for p: Vector2 in line: _box = Rect2(p,Vector2.ZERO) if _box.size==Vector2.ZERO and _box.position==Vector2.ZERO else _box.expand(p)
	clip_contents = true; queue_redraw()

func _draw() -> void:
	var room: Vector2 = size-Vector2(24,24)
	# A long narrow region is turned on its side, so it fills the wide page.
	var lying: bool = _box.size.y>_box.size.x
	var across: Vector2 = Vector2(_box.size.y,_box.size.x) if lying else _box.size
	var zoom: float = minf(room.x/maxf(1.0,across.x),room.y/maxf(1.0,across.y))
	var turn := Transform2D(PI*0.5 if lying else 0.0,Vector2(zoom,zoom),0.0,size*0.5)*Transform2D(0.0,-_box.get_center())
	var map: RoadMap = Map.of(region); var lines: Array = Guide.roads(region)
	for r in lines.size():
		var gate: bool = int(map.roads[r].gate)>=0
		draw_polyline(turn*(lines[r] as PackedVector2Array),Color("#d9c98f") if r==0 else (Color("#6fb4e8") if gate else Color("#8b9a92")),4.0 if r==0 else 2.5,true)
	if way.size()>1: draw_polyline(turn*way,Color("#f2a51e"),6.0,true)
	for p: Dictionary in map.places:
		var line: PackedVector3Array = map.line(int(p.road)); var at: Vector3 = line[clampi(roundi(float(p.s)/5.0),0,line.size()-1)]
		draw_circle(turn*Vector2(at.x,at.z),4.5,Color("#141d22")); draw_circle(turn*Vector2(at.x,at.z),3.2,COLORS[group(p.kind)])
	for m: Array in stops:
		var p: Vector2 = turn*(m[0] as Vector2)
		draw_circle(p,9.0,Color("#141d22")); draw_circle(p,7.0,Color("#78be8c") if int(m[1])==2 else (Color("#f1f5f2") if int(m[1])==1 else Color("#5b6a62")))
	if truck!=Vector2.INF:
		var p: Vector2 = turn*truck
		draw_circle(p,8.0,Color("#141d22")); draw_circle(p,6.0,Color("#4fd07f"))
