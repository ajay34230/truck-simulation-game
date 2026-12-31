class_name LandView
extends Node3D
## Draws the land round the truck: 200 m tiles near it, one coarse mesh for the far land,
## lakes, the sea and the outer mountains. Road strips draw their own surroundings; a tile
## shows a simple road and simple ground there while no detailed strip is loaded.

const TILE: int = 10 # cells
const REACH: float = 430.0 # tiles nearer than this are drawn
const FAR: int = 5 # cells per far cell

var land: RegionLand
var region: Dictionary
var map: RoadMap
var lines: Array[PackedVector3Array] = [] # per road, 5 m samples
var half: float = 3.5
var tiles: Dictionary = {} # Vector2i -> {"node","plug","keys"}
var build_ms: float = 0.0
var _by_tile: Dictionary = {} # Vector2i -> [[road, sample], ...] every 4th sample
var _at := Vector2(1.0e9,0.0)
var _wanted: Array[Vector2i] = []
var _material: StandardMaterial3D

func setup(region_id: int, info: Dictionary, road_map: RoadMap, all_lines: Array[PackedVector3Array], material: StandardMaterial3D) -> void:
	land = RegionLand.of(region_id); region = info; map = road_map; lines = all_lines; _material = material
	half = float(info.width)*0.5
	for r in lines.size():
		for i in range(0,lines[r].size()-1,4):
			var key: Vector2i = tile_of(lines[r][i])
			if not _by_tile.has(key): _by_tile[key] = []
			_by_tile[key].append([r,i])
	_make_far(); _make_water()

func tile_of(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x-land.x0)/(RegionLand.CELL*TILE)),floori((p.z-land.z0)/(RegionLand.CELL*TILE)))

## Adds and removes tiles. At most one new tile a call, except the ones right beside the truck.
func follow(at: Vector3, loaded: Dictionary, all_now: bool = false) -> void:
	var here := Vector2(at.x,at.z)
	if here.distance_squared_to(_at)>400.0 or all_now:
		_at = here; _wanted.clear()
		var size: float = RegionLand.CELL*TILE; var c: Vector2i = tile_of(at); var n: int = ceili(REACH/size)
		var keep: Dictionary = {}
		for i in range(c.x-n,c.x+n+1):
			for j in range(c.y-n,c.y+n+1):
				if i<0 or j<0 or i*TILE>=land.w-1 or j*TILE>=land.h-1: continue
				var lo := Vector2(land.x0+i*size,land.z0+j*size)
				var gap: float = here.distance_to(here.clamp(lo,lo+Vector2(size,size)))
				var key := Vector2i(i,j)
				if gap<REACH+(90.0 if tiles.has(key) else 0.0): keep[key] = gap
		for key: Vector2i in tiles.keys():
			if keep.has(key): continue
			tiles[key].node.queue_free(); tiles.erase(key)
		for key: Vector2i in keep:
			if not tiles.has(key): _wanted.append(key)
		_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return float(keep[a])<float(keep[b]))
	var made: int = 0
	while not _wanted.is_empty() and (all_now or made<1):
		_make_tile(_wanted.pop_front()); made += 1
	for key: Vector2i in tiles:
		var t: Dictionary = tiles[key]
		if t.plug==null: continue
		var show: bool = true
		for k: Vector2i in t.keys:
			if loaded.has(k): show = false; break
		t.plug.visible = show

func _color(y: float, steep: float, x: float, z: float) -> Color:
	var c: Color = region.earth
	var shade: float = 0.92+0.10*sin(x*0.021+sin(z*0.013)*2.0)*cos(z*0.017)
	match int(region.id):
		1: c = c.lerp(Color(region.shoulder),clampf(0.5+0.5*sin(x*0.03+z*0.011),0.0,1.0)*0.6)
		5: c = [Color("#76974c"),Color("#b2a65e"),Color("#8aa852"),Color("#9c8f4e")][posmod(floori(x/80.0)*3+floori(z/60.0)*5,4)]
		4: steep *= 0.75
		0: if y>300.0: c = c.lerp(Color("#dfe6e6"),clampf((y-300.0)/70.0,0.0,1.0))
		6: if y<9.0: c = Color("#d3bf8c")
	if steep>0.45: c = c.lerp(Color(region.rock),clampf((steep-0.45)*3.0,0.0,1.0))
	return c*shade

func _cells(list: Array[Vector2i], step: int, drop: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray()
	for c: Vector2i in list:
		var x: float = land.x0+c.x*RegionLand.CELL; var z: float = land.z0+c.y*RegionLand.CELL; var d: float = RegionLand.CELL*step
		var a := Vector3(x,_low(c.x,c.y,step)-drop,z); var b := Vector3(x+d,_low(c.x+step,c.y,step)-drop,z)
		var e := Vector3(x,_low(c.x,c.y+step,step)-drop,z+d); var f := Vector3(x+d,_low(c.x+step,c.y+step,step)-drop,z+d)
		for t: Array in [[a,b,e],[b,f,e]]:
			var up: Vector3 = (t[2]-t[0]).cross(t[1]-t[0]).normalized()
			var shade: Color = _color((t[0].y+t[1].y+t[2].y)/3.0,sqrt(maxf(0.0,1.0-up.y*up.y))/maxf(0.2,up.y),x+d*0.5,z+d*0.5); shade.a = 1.0
			for p: Vector3 in t: v.append(p); n.append(up); col.append(shade)
	return _mesh(v,n,col)

func _low(i: int, j: int, step: int) -> float:
	# The far mesh stays below the land it stands for, so it never shows through near tiles.
	if step==1: return land.node(i,j)
	var y: float = land.node(i,j)
	for d: Vector2i in [Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2)]: y = minf(y,land.node(i+d.x,j+d.y)+3.0)
	return y

func _mesh(v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray) -> ArrayMesh:
	if v.is_empty(): return null
	var arrays: Array = []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); mesh.surface_set_material(0,_material)
	return mesh

func _shape(mesh: Mesh, label: String, parent: Node3D) -> MeshInstance3D:
	if mesh==null: return null
	var item := MeshInstance3D.new(); item.name = label; item.mesh = mesh
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item); return item

func _make_tile(key: Vector2i) -> void:
	var t0: int = Time.get_ticks_usec()
	var open: Array[Vector2i] = []; var covered: Array[Vector2i] = []
	for i in range(key.x*TILE,mini(land.w-1,(key.x+1)*TILE)):
		for j in range(key.y*TILE,mini(land.h-1,(key.y+1)*TILE)):
			if land.is_road_cell(i,j): covered.append(Vector2i(i,j))
			else: open.append(Vector2i(i,j))
	var root := Node3D.new(); root.name = "Land_%d_%d"%[key.x,key.y]; add_child(root)
	_shape(_cells(open,1,0.0),"Ground",root)
	var plug: Node3D = null; var keys: Dictionary = {}
	if not covered.is_empty():
		plug = Node3D.new(); plug.name = "SimpleRoad"; root.add_child(plug)
		_shape(_cells(covered,1,0.9),"Bed",plug)
		var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray()
		for near in [Vector2i.ZERO,Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			for q: Array in _by_tile.get(key+near,[]): keys[Vector2i(q[0],int(q[1])/50)] = true
		var paint: Color = region.road; paint.a = 1.0
		for q: Array in _by_tile.get(key,[]):
			var line: PackedVector3Array = lines[q[0]]
			var a: Vector3 = line[q[1]]; var b: Vector3 = line[mini(line.size()-1,q[1]+4)]
			var f: Vector3 = b-a; var r: Vector3 = Vector3(-f.z,0,f.x).normalized()*half
			for p: Vector3 in [a-r,a+r,b-r,a+r,b+r,b-r]: v.append(p); n.append(Vector3.UP); col.append(paint)
		_shape(_mesh(v,n,col),"SimpleSurface",plug)
	tiles[key] = {"node":root,"plug":plug,"keys":keys.keys()}
	build_ms = float(Time.get_ticks_usec()-t0)/1000.0

func _make_far() -> void:
	var list: Array[Vector2i] = []
	for i in range(0,land.w-1-FAR,FAR):
		for j in range(0,land.h-1-FAR,FAR): list.append(Vector2i(i,j))
	_shape(_cells(list,FAR,7.0),"FarLand",self)

func _make_water() -> void:
	var mats: Array[StandardMaterial3D] = []
	for c: String in ["#3e8aa0","#c4dbe4","#54664a"]:
		var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.roughness = 0.25 if c!="#54664a" else 0.6; mats.append(m)
	for q: Array in land.water:
		var plane := PlaneMesh.new(); plane.size = Vector2(float(q[3])*2.0,float(q[2])*2.0); plane.material = mats[int(q[6])]
		var item: MeshInstance3D = _shape(plane,"Lake",self)
		item.position = Vector3(q[0],q[5],q[1]); item.rotation.y = -float(q[4]); item.visibility_range_end = 900.0
	if int(region.id)==6:
		var plane := PlaneMesh.new(); plane.size = Vector2(9000,14000); plane.material = mats[0]
		var item: MeshInstance3D = _shape(plane,"Sea",self)
		item.position = Vector3(land.x0+land.w*10.0+3500.0,5.0,land.z0+land.h*10.0)
