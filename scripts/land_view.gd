class_name LandView
extends Node3D
## Draws the land round the truck: 200 m tiles near it, one coarse mesh for the far land,
## lakes, the sea and the outer mountains. Road strips draw their own surroundings; a tile
## shows a simple road and simple ground there while no detailed strip is loaded.

const TILE: int = 10 # cells
const REACH: float = 430.0 # tiles nearer than this are drawn
const PIECE: float = 1000.0 # metres, size of one piece of the far land
const FAR: int = 5 # cells per far cell

var land: RegionLand
var region: Dictionary
var map: RoadMap
var lines: Array[PackedVector3Array] = [] # per road, 5 m samples
var half: float = 3.5
var tiles: Dictionary = {} # Vector2i -> {"node","plug","keys"}
var build_ms: float = 0.0
var _by_tile: Dictionary = {} # Vector2i -> [[road, sample], ...] every 4th sample
var _share: float = 0.68
var _at := Vector2(1.0e9,0.0)
var _wanted: Array[Vector2i] = []
var _material: Material

func setup(own_land: RegionLand, info: Dictionary, road_map: RoadMap, all_lines: Array[PackedVector3Array], material: Material) -> void:
	land = own_land; region = info; map = road_map; lines = all_lines; _material = material
	half = float(info.width)*0.5
	for r in lines.size():
		var last: int = lines[r].size()-1 if map.portal(r)<0.0 else int(map.portal(r)/5.0)
		for i in range(0,last,4):
			var key: Vector2i = tile_of(lines[r][i])
			if not _by_tile.has(key): _by_tile[key] = []
			_by_tile[key].append([r,i])
	_make_far(); _make_water()
	for r: Dictionary in map.roads:
		if float(r.portal)>0.0: TunnelPortal.build(self,r)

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
	var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray(); var ups: Dictionary = {} # round hills: every corner has one normal for all its triangles
	for c: Vector2i in list:
		var x: float = land.x0+c.x*RegionLand.CELL; var z: float = land.z0+c.y*RegionLand.CELL; var d: float = RegionLand.CELL*step
		var a := Vector3(x,_low(c.x,c.y,step)-drop,z); var b := Vector3(x+d,_low(c.x+step,c.y,step)-drop,z)
		var e := Vector3(x,_low(c.x,c.y+step,step)-drop,z+d); var f := Vector3(x+d,_low(c.x+step,c.y+step,step)-drop,z+d)
		var at: Array[Vector3] = []
		for q: Vector2i in [c,c+Vector2i(step,0),c+Vector2i(0,step),c+Vector2i(step,step)]:
			if not ups.has(q): ups[q] = Vector3(land.node(q.x-step,q.y)-land.node(q.x+step,q.y),d*2.0,land.node(q.x,q.y-step)-land.node(q.x,q.y+step)).normalized()
			at.append(ups[q])
		for t: Array in [[a,b,e,0,1,2],[b,f,e,1,3,2]]:
			var up: Vector3 = (t[2]-t[0]).cross(t[1]-t[0]).normalized()
			var shade: Color = _color((t[0].y+t[1].y+t[2].y)/3.0,sqrt(maxf(0.0,1.0-up.y*up.y))/maxf(0.2,up.y),x+d*0.5,z+d*0.5); shade.a = 0.0 # land, see GroundLook
			for k in 3: v.append(t[k]); n.append(at[t[3+k]]); col.append(shade)
	return _mesh(v,n,col)

func _low(i: int, j: int, step: int) -> float:
	# The far mesh stays below the land it stands for, so it never shows through near tiles.
	if step==1: return land.node(i,j)
	var y: float = land.node(i,j)
	for d: Vector2i in [Vector2i(2,0),Vector2i(-2,0),Vector2i(0,2),Vector2i(0,-2)]: y = minf(y,land.node(i+d.x,j+d.y)+3.0)
	# The wide cells of the far mesh would slope through a tunnel, so they stay under it.
	for dig: Dictionary in land._digs:
		if Rect2(dig.box).grow(90.0).has_point(Vector2(land.x0+i*RegionLand.CELL,land.z0+j*RegionLand.CELL)): y = minf(y,float(dig.y)-6.0)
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
	_make_plants(key,open,root)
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

## A few plants on the open land of a tile: one kind a tile, so it costs one draw.
const PLANTS: Array = [
	[["pine_tree",38],["pine_tree_tall",26],["broadleaf_tree",7],["rock_large",6]],[["bush_dry",9],["cactus",8],["rock_large",5]],[["broadleaf_tree",6],["bush_green",6]],
	[["tropical_tree",48],["broadleaf_tree_large",44],["tropical_tree",36]],[["pine_tree_snowy",30],["rock_snowy",12],["pine_tree_snowy",20]],[["broadleaf_tree",7],["bush_green",8],["broadleaf_tree_large",5]],
	[["coconut_palm",9],["bush_green",9],["broadleaf_tree",7]],[["bush_dry",10],["rock_large",8],["sandstone_formation",3],["cactus",6]],[["broadleaf_tree",5],["bush_dry",7]],[["tropical_tree",34],["banana_plant",26],["coconut_palm",22]]
]
func _make_plants(key: Vector2i, open: Array[Vector2i], parent: Node3D) -> void:
	if open.size()<20: return
	var rng := RandomNumberGenerator.new(); rng.seed = key.x*7919+key.y*104729+int(region.id)*31
	var kinds: Array = PLANTS[int(region.id)]; var pick: Array = kinds[rng.randi()%kinds.size()]
	var list: Array[Transform3D] = []
	for k in int(float(pick[1])*float(open.size())/100.0*rng.randf_range(0.6,1.3)):
		var c: Vector2i = open[rng.randi()%open.size()]
		var x: float = land.x0+(c.x+rng.randf())*RegionLand.CELL; var z: float = land.z0+(c.y+rng.randf())*RegionLand.CELL; var y: float = land.height(x,z)
		if _in_water(x,z,y) or land.in_dig(x,z): continue
		list.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.8,1.5)),Vector3(x,y-0.35,z)))
	if list.is_empty(): return
	var file: String = "nature/"+str(pick[0]); var real: Dictionary = RealModels.table(int(region.id)); var part: Array = []
	if real.has(file):
		var v: Array = RealModels.pick(real[file],Vector3(key.x*31.0,0,key.y*17.0)); part = SceneKit.parts("real:"+str(v[0]))[0].duplicate(); part[1] = Transform3D(Basis.from_scale(Vector3.ONE*float(v[1])),Vector3(0,0.3,0))*Transform3D(part[1])
	else: part = SceneKit.parts(file)[0]
	var batch := MultiMesh.new(); batch.transform_format = MultiMesh.TRANSFORM_3D; batch.mesh = part[0]; batch.instance_count = list.size()
	for i in list.size(): batch.set_instance_transform(i,list[i]*Transform3D(part[1]))
	var item := MultiMeshInstance3D.new(); item.name = "Plants"; item.layers = 1 << (CockpitView.SMALL_LAYER-1); item.multimesh = batch; item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.visibility_range_end = 480.0; parent.add_child(item); _thin(parent)

## Share of the plants that is drawn, from the graphics setting.
func set_plants(share: float) -> void:
	_share = share
	for key: Vector2i in tiles: _thin(tiles[key].node)

func _thin(root: Node3D) -> void:
	var item: MultiMeshInstance3D = root.get_node_or_null("Plants")
	if item!=null: item.multimesh.visible_instance_count = ceili(item.multimesh.instance_count*_share)

func _in_water(x: float, z: float, y: float) -> bool:
	if int(region.id)==6 and y<5.5: return true
	for q: Array in land.water:
		if y<float(q[5])+0.4 and Vector2(x-float(q[0]),z-float(q[1])).length()<float(q[2]): return true
	return false

func _make_far() -> void:
	var list: Array[Vector2i] = []
	for i in range(0,land.w-1-FAR,FAR):
		for j in range(0,land.h-1-FAR,FAR): list.append(Vector2i(i,j))
	# In pieces, so that only what lies in front of the camera (or in a mirror) is drawn.
	var fields: Dictionary = {}
	for c: Vector2i in list: fields.get_or_add(Vector2i(floori(float(c.x)*RegionLand.CELL/PIECE),floori(float(c.y)*RegionLand.CELL/PIECE)),[] as Array[Vector2i]).append(c)
	for key: Vector2i in fields: _shape(_cells(fields[key],FAR,7.0),"FarLand",self)

func _make_water() -> void:
	var mats: Array[ShaderMaterial] = [WaterLook.material(0),WaterLook.material(1),WaterLook.material(2)]
	for q: Array in land.water:
		var plane := PlaneMesh.new(); plane.size = Vector2(float(q[3])*2.0,float(q[2])*2.0); plane.material = mats[int(q[6])]
		var item: MeshInstance3D = _shape(plane,"Lake",self)
		item.position = Vector3(q[0],q[5],q[1]); item.rotation.y = -float(q[4]); item.visibility_range_end = 900.0
	if int(region.id)==6:
		var plane := PlaneMesh.new(); plane.size = Vector2(9000,14000); plane.material = mats[0]
		var item: MeshInstance3D = _shape(plane,"Sea",self)
		item.position = Vector3(land.x0+land.w*10.0+3500.0,5.0,land.z0+land.h*10.0)
