class_name SceneKit
extends RefCounted
## Collects simple coloured shapes for one road chunk and draws them as a few batches.
## Coordinates are local to a spot: x along the road, y up from the ground, z away from the road.

const NAMES: Array[String] = ["Boxes","Cylinders","Cones","Balls","Roofs","Mounds","Slabs","Dunes"]
static var _meshes: Array[Mesh] = []
static var _parts: Dictionary = {}
static var _lock := Mutex.new() # the next region is made on another core

## Models that no region uses any more leave memory (region_swap.gd).
static func forget() -> void: _lock.lock(); _parts.clear(); RealModels.forget(); OwnPicture.forget(); _lock.unlock()
## Another class that keeps meshes made from these parts waits here as well.
static func hold(on: bool) -> void:
	if on: _lock.lock()
	else: _lock.unlock()

var origin: Vector3
var basis: Basis # x along, y up, z away
var shade: float = 1.0
var models: Dictionary = {} # file -> [Transform3D, Color, ...]
var ground: Material # what a mound of this region's own soil wears; none: its plain colour
var taken: Array[Vector3] = [] # x, room, z of the buildings that stand here already (scenery.gd)
var walls: Array[Transform3D] = [] # old_wall.gd
## An old plastered wall along the road, 8.4 m long, for paintings and posters.
func old_wall() -> void: walls.append(Transform3D(basis,origin))
var shops: int = 0 # boards in turn, so that neighbours differ
var real: Dictionary = {} # old model -> realistic ones (real_models.gd); empty where the region is still plain
var pictures: Dictionary = {} # name of an own picture -> [Transform3D, ...]
var lists: Array = [[],[],[],[],[],[],[],[]] # per mesh: [Transform3D, Color, ...]

static func meshes() -> Array[Mesh]:
	if not _meshes.is_empty(): return _meshes
	var list: Array[Mesh] = []
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.roughness = 1.0
	var box := BoxMesh.new(); box.size = Vector3.ONE
	var pole := CylinderMesh.new(); pole.top_radius = 0.5; pole.bottom_radius = 0.5; pole.height = 1.0; pole.radial_segments = 8; pole.rings = 0
	var cone := CylinderMesh.new(); cone.top_radius = 0.02; cone.bottom_radius = 0.5; cone.height = 1.0; cone.radial_segments = 6; cone.rings = 0; cone.cap_top = false
	var ball := SphereMesh.new(); ball.radius = 0.5; ball.height = 1.0; ball.radial_segments = 7; ball.rings = 3
	var roof := PrismMesh.new(); roof.size = Vector3.ONE
	var mound := SphereMesh.new(); mound.radius = 0.5; mound.height = 1.0; mound.radial_segments = 14; mound.rings = 7
	var slab := BoxMesh.new(); slab.size = Vector3.ONE
	for m: PrimitiveMesh in [box,pole,cone,ball,roof,mound,slab]: m.material = mat; list.append(m)
	list.append(_dune(mat))
	_meshes = list
	return _meshes

## A heap of blown sand in the same box as the round one: its foot runs out into the land, the side away from the wind is
## steeper and its two ends reach forward. Half the triangles, and no UV, because that marks the cut banks for ground_look.gd.
static func _dune(mat: Material) -> ArrayMesh:
	const ROUND: int = 16; const RINGS: Array[float] = [0.10,0.20,0.30,0.40,0.50]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows: Array[PackedVector3Array] = []
	for r: float in RINGS+[0.53]:
		var row := PackedVector3Array()
		for i in ROUND:
			var a: float = TAU*float(i)/float(ROUND); var h: float = 0.5*pow(cos(PI*minf(r,0.5)),2.0) if r<=0.5 else -0.30
			var x: float = cos(a)*r; row.append(Vector3(x,h,sin(a)*r+0.16*maxf(h,0.0)+0.45*x*x-0.05))
		rows.append(row)
	st.set_uv(Vector2.ZERO); st.add_vertex(Vector3(0,0.5,0.03))
	for row: PackedVector3Array in rows:
		for p: Vector3 in row: st.set_uv(Vector2.ZERO); st.add_vertex(p)
	for i in ROUND:
		var j: int = (i+1)%ROUND
		for n: int in [0,1+i,1+j]: st.add_index(n)
		for k in rows.size()-1:
			var a: int = 1+k*ROUND
			for n: int in [a+i,a+ROUND+i,a+ROUND+j,a+i,a+ROUND+j,a+j]: st.add_index(n)
	st.generate_normals(); st.set_material(mat); return st.commit()

func spot(at: Vector3, away: Vector3) -> void:
	var z := Vector3(away.x,0,away.z).normalized()
	origin = at; basis = Basis(Vector3.UP.cross(z),Vector3.UP,z)

## A free model from assets/models. It faces the road; yaw turns it.
func model(path: String, x: float = 0.0, y: float = 0.0, z: float = 0.0, yaw: float = 0.0, size: float = 1.0) -> void:
	var color := Color(shade,shade,shade)
	if real.has(path):
		var v: Array = RealModels.pick(real[path],origin+basis*Vector3(x,y,z)); path = "real:"+str(v[0]); size *= float(v[1]); yaw += float(v[2]); y += float(v[3])*size
	if BOARDS.has(path): # the owner's board over a shop: [pictures, one by place, middle height, front, width]
		var b: Array = BOARDS[path]; var others: Array = b[0]; var spot: Vector3 = origin+basis*Vector3(x,0,z); var out: Vector3 = Basis(Vector3.UP,yaw)*Vector3(0,0,-float(b[2])*size)
		picture(str(others[posmod(roundi(spot.x*0.31+spot.z*0.17),others.size())]),x+out.x,y+float(b[1])*size,z+out.z,float(b[3])*size,float(b[3])*size*0.25,yaw)
	if not models.has(path): models[path] = []
	models[path].append(Transform3D(basis*Basis(Vector3.UP,PI+yaw).scaled(Vector3.ONE*size),origin+basis*Vector3(x,y,z))); models[path].append(color)

const CAR_NEAR: float = 45.0
const BOARDS := {"buildings/indian_grocery_shop":[["shop_general_store","shop_ganga_provisions","shop_gulab_mithai"],3.25,1.50,3.4],"real:roadside_dhaba_restaurant":[["shop_dhaba","shop_safar_dhaba","shop_malabar_cafe"],3.05,2.80,5.6],
	"roadside/indian_tea_stall":[["shop_tea","shop_nukkad_chai"],2.45,1.02,2.3]} # the carpet stall has no board: none of the pictures sells carpets

## One of the owner's pictures as a flat face towards the road: middle x, y, z, width and height.
func picture(name: String, x: float, y: float, z: float, wide: float, high: float, yaw: float = 0.0, lean_by: float = 0.0) -> void:
	if OwnPicture.path(name)=="": return
	if not pictures.has(name): pictures[name] = []
	pictures[name].append(Transform3D(basis*Basis(Vector3.UP,PI+yaw)*Basis(Vector3.BACK,lean_by)*Basis.from_scale(Vector3(wide,high,1.0)),origin+basis*Vector3(x,y,z)))

## A board on two posts at the edge of a yard.
func standing(name: String, x: float, z: float, wide: float, foot: float = 2.2) -> void:
	if OwnPicture.path(name)=="": return
	var high: float = wide*0.25
	for q: float in [-0.44,0.44]: box(x+wide*q,-0.6,z+0.10,0.12,foot+0.6+high,0.12,Color("#5a5f61"))
	box(x,foot,z+0.03,wide,high,0.06,Color("#4a4d4f")); picture(name,x,foot+high*0.5,z-0.012,wide,high)

static func parts(path: String) -> Array: # [mesh, transform] of a model file
	_lock.lock()
	if not _parts.has(path):
		if path.begins_with("real:facade:") or path=="real:bulb": _parts[path] = RealModels.facade(path) if path!="real:bulb" else RealModels.bulb(); var flat: Array = _parts[path]; _lock.unlock(); return flat
		if path.begins_with("real:card:") or path.begins_with("real:field:"): _parts[path] = RealModels.card(path.trim_prefix("real:")) if path.begins_with("real:card:") else RealModels.field(path.trim_prefix("real:")); var made: Array = _parts[path]; _lock.unlock(); return made
		var list: Array = []; var root: Node = load("res://assets/vehicles/%s.glb"%path.trim_prefix("vehicle:") if path.begins_with("vehicle:") else ("res://assets/models/%s.glb"%path if not path.begins_with("real:") else RealModels.FOLDER+path.trim_prefix("real:")+".glb")).instantiate()
		for node: Node in [root]+root.find_children("*","MeshInstance3D",true,false):
			if not node is MeshInstance3D: continue
			var at := Transform3D.IDENTITY; var up: Node = node
			while up is Node3D: at = up.transform*at; up = up.get_parent()
			list.append([node.mesh,at])
		if path.begins_with("real:"): RealModels.dress(path.trim_prefix("real:"),list)
		root.free(); _parts[path] = list
	var found: Array = _parts[path]
	_lock.unlock()
	return found

func _put(k: int, x: float, y: float, z: float, size: Vector3, c: Color, turn: Basis) -> void:
	var color: Color = c*shade; color.a = 1.0
	lists[k].append(Transform3D(basis*turn*Basis.IDENTITY.scaled(size),origin+basis*Vector3(x,y+size.y*0.5,z))); lists[k].append(color)

func box(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color, yaw: float = 0.0) -> void: _put(0,x,y,z,Vector3(sx,sy,sz),c,Basis(Vector3.UP,yaw))
func pole(x: float, y: float, z: float, d: float, h: float, c: Color) -> void: _put(1,x,y,z,Vector3(d,h,d),c,Basis.IDENTITY)
func cone(x: float, y: float, z: float, d: float, h: float, c: Color) -> void: _put(2,x,y,z,Vector3(d,h,d),c,Basis.IDENTITY)
func ball(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color) -> void: _put(3,x,y,z,Vector3(sx,sy,sz),c,Basis.IDENTITY)
## Level ground under a stop: trodden like its yard.
func slab(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color) -> void:
	_put(6,x,y,z,Vector3(sx,sy,sz),c,Basis.IDENTITY)
	if ground!=null: lists[6][-1] = GroundLook.yard(lists[6][-1])
## A smooth round heap. `soil`: made of the ground it stands on.
func mound(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color, soil: bool = false) -> void:
	var k: int = 7 if soil and ground!=null else 5
	_put(k,x,y,z,Vector3(sx,sy,sz),c,Basis.IDENTITY)
	if k==7: lists[7][-1] = GroundLook.land(lists[7][-1])
func roof(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color, yaw: float = 0.0) -> void: _put(4,x,y,z,Vector3(sx,sy,sz),c,Basis(Vector3.UP,yaw))
## A pole lying along the road (side false) or away from it (side true), its middle at x, y, z.
func log(x: float, y: float, z: float, d: float, length: float, c: Color, side: bool = false) -> void:
	var turn := Basis(Vector3.RIGHT,PI*0.5) if side else Basis(Vector3.BACK,PI*0.5)
	var color: Color = c*shade; color.a = 1.0
	lists[1].append(Transform3D(basis*turn*Basis.IDENTITY.scaled(Vector3(d,length,d)),origin+basis*Vector3(x,y,z))); lists[1].append(color)
func lean(k: int, x: float, y: float, z: float, size: Vector3, c: Color, turn: Basis) -> void: _put(k,x,y,z,size,c,turn)

## Plain shapes of a realistic region wear photographed brick, plaster, steel or stone; their own colour stays.
const WEAR := "shader_type spatial;
render_mode cull_back;
uniform sampler2DArray kit : source_color, repeat_enable, filter_linear_mipmap;
uniform bool rocky = false;
varying vec3 at;
varying vec3 face;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; face = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 a = abs(face); vec2 p = a.y > 0.7 ? at.xz : (a.x > a.z ? at.zy : at.xy); p.y = -p.y;
	vec3 c = COLOR.rgb; float red = c.r - max(c.g, c.b); float high = max(c.r, max(c.g, c.b)); float grey = high - min(c.r, min(c.g, c.b));
	vec3 g;
	if (rocky && red > 0.04) g = mix(texture(kit, vec3(p / 9.0, 18.0)).rgb, texture(kit, vec3(p / 3.1, 18.0)).rgb, 0.4) / vec3(0.327,0.327,0.323);
	else if (red > 0.10 && c.g < 0.48) g = texture(kit, vec3(p / 2.6, 6.0)).rgb / vec3(0.325,0.325,0.323);
	else if (grey < 0.09 && c.b >= c.r) g = texture(kit, vec3(p / 2.2, 1.0)).rgb / vec3(0.325,0.325,0.325);
	else g = texture(kit, vec3(p / 3.4, 5.0)).rgb / vec3(0.324,0.325,0.323);
	float dirt = texture(kit, vec3(p / 13.0, 5.0)).g / vec3(0.324,0.325,0.323).g;
	vec3 own = pow(c, vec3(2.0)); own = mix(vec3(dot(own, vec3(0.34, 0.50, 0.16))), own, 0.52) * 0.60; // sun-bleached, like the land around
	ALBEDO = own * clamp(mix(vec3(1.0), pow(g, vec3(1.5)), 0.95), 0.2, 1.8) * clamp(mix(1.0, dirt, 0.6), 0.6, 1.25); ROUGHNESS = 0.92; SPECULAR = 0.25;
}"
static var _wear: ShaderMaterial
static func wear() -> ShaderMaterial:
	if _wear==null: _wear = ShaderMaterial.new(); _wear.shader = Shader.new(); _wear.shader.code = WEAR; _wear.set_shader_parameter("kit",load(RealModels.KIT+"kit_c.webp"))
	_wear.set_shader_parameter("rocky",RealModels.region in [1,7]); return _wear

func flush(parent: Node3D, prefix: String, reach: float) -> void:
	var shapes: Array[Mesh] = meshes()
	for k in lists.size(): _batch(parent,prefix+NAMES[k],shapes[k],Transform3D.IDENTITY,lists[k],reach,ground if k>=5 else (wear() if not real.is_empty() else null))
	for path: String in models:
		var n: int = 0
		if path.begins_with("real:"): _batch_real(parent,prefix,path,reach); continue
		# The detailed models (about 2500 triangles) end sooner; small ones are not seen far away.
		var far: float = minf(reach,140.0 if path.begins_with("roadside/indian") or path.ends_with("grocery_shop") else (230.0 if path.contains("/indian_") else reach))
		if path.begins_with("vehicle:"): # parked: all its parts close by, one light piece from afar
			var kind: String = path.trim_prefix("vehicle:"); var light: String = "res://assets/vehicles/far/%s.res"%kind
			for part: Array in parts(path): _batch(parent,"%s_%s%d"%[prefix,kind,n],part[0],part[1],models[path],CAR_NEAR if ResourceLoader.exists(light) else minf(reach,110.0)); n += 1
			if ResourceLoader.exists(light): _batch(parent,"%s_%s_far"%[prefix,kind],load(light),Transform3D.IDENTITY,models[path],reach); parent.get_child(-1).visibility_range_begin = CAR_NEAR
			continue
		for part: Array in parts(path): _batch(parent,"%s_%s%d"%[prefix,path.get_file(),n],part[0],part[1],models[path],far); n += 1
	if not walls.is_empty():
		var row := MultiMesh.new(); row.transform_format = MultiMesh.TRANSFORM_3D; row.mesh = OldWall.mesh(); row.instance_count = walls.size()
		for i in walls.size(): row.set_instance_transform(i,walls[i])
		var stand := MultiMeshInstance3D.new(); stand.name = prefix+"_old_walls"; stand.multimesh = row; stand.visibility_range_end = reach; parent.add_child(stand); walls.clear()
	for name: String in pictures:
		var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = _face(); many.instance_count = pictures[name].size()
		for i in pictures[name].size(): many.set_instance_transform(i,pictures[name][i])
		var item := MultiMeshInstance3D.new(); item.name = prefix+"_picture_"+name; item.multimesh = many; item.set_meta("places",pictures[name]); item.material_override = OwnPicture.material(name); item.layers = 1 << (CockpitView.SMALL_LAYER-1)
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; item.visibility_range_end = 340.0 if name.begins_with("hoarding") else (130.0 if name.begins_with("poster") else 220.0); parent.add_child(item)
	lists = [[],[],[],[],[],[],[],[]]; models.clear(); pictures.clear()

static var _quad: QuadMesh
static func _face() -> QuadMesh:
	if _quad==null: _quad = QuadMesh.new(); _quad.size = Vector2.ONE
	return _quad

## A building shows its light version from afar; small things are light already.
func _batch_real(parent: Node3D, prefix: String, path: String, reach: float) -> void:
	var name: String = path.trim_prefix("real:"); var n: int = 0; var light: bool = not name.ends_with("_far") and ResourceLoader.exists(RealModels.FOLDER+name+"_far.glb")
	for part: Array in parts(path):
		_batch(parent,"%s_%s%d"%[prefix,name.replace(":","_"),n],part[0],part[1],models[path],RealModels.FAR if light else reach,null,false); n += 1
		if light and name in RealModels.LEAN: parent.get_child(-1).set_meta("lean","near")
	if not light: return
	for part: Array in parts(path+"_far"):
		_batch(parent,"%s_%s_far%d"%[prefix,name,n],part[0],part[1],models[path],reach,null,false,RealModels.FAR); n += 1
		if name in RealModels.LEAN: parent.get_child(-1).set_meta("lean","far")

func _batch(parent: Node3D, label: String, mesh: Mesh, inner: Transform3D, list: Array, reach: float, wear: Material = null, tinted: bool = true, from: float = 0.0) -> void:
	if list.is_empty(): return
	var batch := MultiMesh.new(); batch.transform_format = MultiMesh.TRANSFORM_3D; batch.use_colors = tinted; batch.mesh = mesh
	batch.instance_count = list.size()/2
	for i in list.size()/2:
		batch.set_instance_transform(i,Transform3D(list[i*2])*inner)
		if tinted: batch.set_instance_color(i,list[i*2+1])
	var item := MultiMeshInstance3D.new(); item.name = label; item.layers = 1 << (CockpitView.SMALL_LAYER-1); item.multimesh = batch; item.material_override = wear
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; item.visibility_range_end = reach; item.visibility_range_begin = from
	parent.add_child(item)
