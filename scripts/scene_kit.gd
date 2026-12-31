class_name SceneKit
extends RefCounted
## Collects simple coloured shapes for one road chunk and draws them as a few batches.
## Coordinates are local to a spot: x along the road, y up from the ground, z away from the road.

const NAMES: Array[String] = ["Boxes","Cylinders","Cones","Balls","Roofs"]
static var _meshes: Array[Mesh] = []

var origin: Vector3
var basis: Basis # x along, y up, z away
var shade: float = 1.0
var lists: Array = [[],[],[],[],[]] # per mesh: [Transform3D, Color, ...]

static func meshes() -> Array[Mesh]:
	if not _meshes.is_empty(): return _meshes
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.roughness = 1.0
	var box := BoxMesh.new(); box.size = Vector3.ONE
	var pole := CylinderMesh.new(); pole.top_radius = 0.5; pole.bottom_radius = 0.5; pole.height = 1.0; pole.radial_segments = 8; pole.rings = 0
	var cone := CylinderMesh.new(); cone.top_radius = 0.02; cone.bottom_radius = 0.5; cone.height = 1.0; cone.radial_segments = 6; cone.rings = 0; cone.cap_top = false
	var ball := SphereMesh.new(); ball.radius = 0.5; ball.height = 1.0; ball.radial_segments = 7; ball.rings = 3
	var roof := PrismMesh.new(); roof.size = Vector3.ONE
	for m: PrimitiveMesh in [box,pole,cone,ball,roof]: m.material = mat; _meshes.append(m)
	return _meshes

func spot(at: Vector3, along: Vector3, away: Vector3) -> void:
	origin = at; basis = Basis(Vector3(along.x,0,along.z).normalized(),Vector3.UP,Vector3(away.x,0,away.z).normalized())

func _put(k: int, x: float, y: float, z: float, size: Vector3, c: Color, turn: Basis) -> void:
	var color: Color = c*shade; color.a = 1.0
	lists[k].append(Transform3D(basis*turn*Basis.IDENTITY.scaled(size),origin+basis*Vector3(x,y+size.y*0.5,z))); lists[k].append(color)

func box(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color, yaw: float = 0.0) -> void: _put(0,x,y,z,Vector3(sx,sy,sz),c,Basis(Vector3.UP,yaw))
func pole(x: float, y: float, z: float, d: float, h: float, c: Color) -> void: _put(1,x,y,z,Vector3(d,h,d),c,Basis.IDENTITY)
func cone(x: float, y: float, z: float, d: float, h: float, c: Color) -> void: _put(2,x,y,z,Vector3(d,h,d),c,Basis.IDENTITY)
func ball(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color) -> void: _put(3,x,y,z,Vector3(sx,sy,sz),c,Basis.IDENTITY)
func roof(x: float, y: float, z: float, sx: float, sy: float, sz: float, c: Color, yaw: float = 0.0) -> void: _put(4,x,y,z,Vector3(sx,sy,sz),c,Basis(Vector3.UP,yaw))
## A pole lying along the road (side false) or away from it (side true), its middle at x, y, z.
func log(x: float, y: float, z: float, d: float, length: float, c: Color, side: bool = false) -> void:
	var turn := Basis(Vector3.RIGHT,PI*0.5) if side else Basis(Vector3.BACK,PI*0.5)
	var color: Color = c*shade; color.a = 1.0
	lists[1].append(Transform3D(basis*turn*Basis.IDENTITY.scaled(Vector3(d,length,d)),origin+basis*Vector3(x,y,z))); lists[1].append(color)
func lean(k: int, x: float, y: float, z: float, size: Vector3, c: Color, turn: Basis) -> void: _put(k,x,y,z,size,c,turn)

func flush(parent: Node3D, prefix: String, reach: float) -> void:
	var shapes: Array[Mesh] = meshes()
	for k in lists.size():
		var list: Array = lists[k]
		if list.is_empty(): continue
		var batch := MultiMesh.new(); batch.transform_format = MultiMesh.TRANSFORM_3D; batch.use_colors = true; batch.mesh = shapes[k]
		batch.instance_count = list.size()/2
		for i in list.size()/2: batch.set_instance_transform(i,list[i*2]); batch.set_instance_color(i,list[i*2+1])
		var item := MultiMeshInstance3D.new(); item.name = prefix+NAMES[k]; item.multimesh = batch
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; item.visibility_range_end = reach
		parent.add_child(item)
	lists = [[],[],[],[],[]]
