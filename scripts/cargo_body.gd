class_name CargoBody
extends RefCounted
const Kit = preload("res://scripts/scene_kit.gd")
## Plain low-poly view of the load on the deck: crates or a tank, tie-downs and cover.
## Drawing only; the cargo ledger owns every number.

## Goods of the missions are shown with the free cargo models: [file, turned a quarter, stacked].
const SACK: String = "real:50kg_cement_bag"
const GOODS: Dictionary = {
	"Animal feed":[SACK,false,true],"Grain":[SACK,false,true],"Fertiliser":[SACK,false,true],"Cement":[SACK,false,true],"Seeds":[SACK,false,true],
	"Logs":["log_large",false,true],"Wood":["timber_stack",true,false],"Firewood":["timber_stack",true,false],"Grass":["hay_bale_large",false,true],
	"Bricks":["real:stack_of_bricks",false,false],"Coal":["rubble_heap",false,false],"Stone":["rubble_heap",false,false],"Sand":["sand_heap",false,false],
	"Vegetables":["market_crate_fruit",true,true],"Fresh fruit":["market_crate_fruit",true,true],"Fish":["real:blue_plastic_drum",false,false],"Drinking water":["real:blue_plastic_drum",false,false],
	"Books":["cardboard_box_large",false,true],"Household goods":["cardboard_box_large",false,true],"Tents and blankets":["cardboard_box_large",false,true],
	"Machinery":["real:wooden_crate",false,false],"Steel":["real:wooden_crate",false,false],"Electronics":["real:wooden_crate",false,false]
}
## Heaps wear the ground of the realistic look: [surface, tint].
const HEAPS: Dictionary = {"Coal":["stones",Color("#34363c")],"Stone":["grey_cliff",Color("#d8d6d0")],"Sand":["sand",Color("#e9dcc4")]}

## The model file of a kind of goods for SceneKit: the realistic ones have their own folder.
static func file_of(name: String) -> String: return name if name.begins_with("real:") else "cargo/"+name

## Fills the deck space with one model, drawn in one go.
static func _goods(parent: Node3D, dims: Vector3, cargo: String) -> void:
	var how: Array = GOODS[cargo]
	var part: Array = Kit.parts(file_of(str(how[0])))[0]
	var turn := Transform3D(Basis(Vector3.UP,PI*0.5) if how[1] else Basis.IDENTITY,Vector3.ZERO)*(part[1] as Transform3D)
	var box: AABB = turn*(part[0] as Mesh).get_aabb()
	var heap: bool = str(how[0]).ends_with("heap")
	var nx: int = 1 if heap else maxi(1,floori(dims.x/box.size.x)); var nz: int = 1 if heap else maxi(1,floori(dims.z/box.size.z)); var ny: int = maxi(1,floori(dims.y/box.size.y)) if how[2] else 1
	while nx*ny*nz>140 and ny>1: ny -= 1
	var cell := Vector3(dims.x/float(nx),box.size.y if how[2] else dims.y,dims.z/float(nz))
	var size := Vector3(cell.x/box.size.x,1.0 if how[2] else minf(1.25,dims.y/box.size.y),cell.z/box.size.z)
	if not heap: size.x = minf(1.0,size.x); size.z = minf(1.0,size.z)
	var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = light(part[0],clampi(9000/(nx*ny*nz),60,1500)) if str(how[0]).begins_with("real:") else part[0]; many.instance_count = nx*ny*nz
	var middle: Vector3 = box.position+box.size*0.5; var n: int = 0
	for y in ny:
		for z in nz:
			for x in nx:
				var at := Vector3((float(x)+0.5)*cell.x-dims.x*0.5,float(y)*cell.y,(float(z)+0.5)*cell.z-dims.z*0.5)
				many.set_instance_transform(n,Transform3D(Basis.from_scale(size),at-Vector3(middle.x,box.position.y,middle.z)*size)*turn); n += 1
	var item := MultiMeshInstance3D.new(); item.name = "Goods"; item.multimesh = many
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if HEAPS.has(cargo): item.material_override = _ground(HEAPS[cargo])
	parent.add_child(item)

static func build(parent: Node3D, dims: Vector3, rows: int, look: Dictionary, crate: Material, dark: Material) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	var top: float=dims.y
	if bool(look.get("tank",false)):
		var mesh:=CylinderMesh.new()
		mesh.top_radius=dims.x*0.5; mesh.bottom_radius=dims.x*0.5; mesh.height=dims.z*1.15; mesh.radial_segments=14; mesh.rings=1
		var tank:=_add(parent,"Tank",mesh,_paint(Color("#b9c4c8")))
		tank.rotation.x=PI*0.5; tank.position.y=dims.x*0.5+0.06
		for z: float in [-0.36,0.36]: _box(parent,"Saddle",Vector3(0,0.16,dims.z*z),Vector3(dims.x*0.8,0.32,0.16),dark)
		return
	var cell:=Vector3(dims.x*0.5-0.018,dims.y,dims.z/float(rows)-0.025)
	if GOODS.has(str(look.get("cargo",""))): _goods(parent,dims,str(look.cargo))
	else:
		for j: int in rows:
			for i: int in 2:
				_box(parent,"Crate_%d_%d"%[i,j],Vector3((float(i)-0.5)*dims.x*0.5,dims.y*0.5,(float(j)+0.5)*dims.z/float(rows)-dims.z*0.5),cell,crate)
	if bool(look.get("covered",false)):
		_box(parent,"Cover",Vector3(0,dims.y*0.62,0),Vector3(dims.x+0.07,dims.y*0.80,dims.z+0.07),_paint(Color("#3f6f8f")))
		top+=0.03
	if str(look.get("held","straps"))=="unsecured": return
	for z: float in [-0.33,0.33]:
		# A loose strap sags to the side of the load instead of lying flat across it.
		var slack: float=clampf(1.0-float(look.get("tension",1.0)),0.0,1.0)
		var tie:=_box(parent,"TieDown%d"%roundi(z*100.0),Vector3(0,top+0.012+slack*0.10,dims.z*z),Vector3(dims.x+0.10,0.03,0.075),dark)
		tie.rotation.z=slack*0.16
		for side: float in [-1.0,1.0]: _box(parent,"TieDownSide",Vector3(side*(dims.x*0.5+0.045),top*0.5,dims.z*z),Vector3(0.025,top,0.075),dark)

static func place(node: Node3D, rest: Vector3, dims: Vector3, shift: Vector2, tank: bool) -> void:
	# Goods slide to the bed rail, then lean out over it. A tank itself stays bolted.
	if tank or not is_instance_valid(node): return
	var gap: float=dims.x*0.07
	var lean: float=signf(shift.x)*maxf(0.0,absf(shift.x)-gap)*0.36
	node.rotation=Vector3(0,0,-lean)
	node.position=rest+Vector3(clampf(shift.x,-gap,gap),dims.x*0.5*absf(sin(lean)),-shift.y)

static var _light: Dictionary = {}
## The same shape with at most this many triangles: one of the simpler versions that the import has made already.
## Dozens of goods lie close to the camera, where the engine itself would draw every one of them in full.
static func light(mesh: Mesh, most: int) -> Mesh:
	if not mesh is ArrayMesh or mesh.get_surface_count()==0: return mesh
	var key: String = "%s %d"%[mesh.resource_path if not mesh.resource_path.is_empty() else str(mesh.get_instance_id()),most]
	if _light.has(key): return _light[key]
	var full: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	if full.size()/3<=most: _light[key] = mesh; return mesh
	var raw: Dictionary = RenderingServer.mesh_get_surface(mesh.get_rid(),0); var wide: bool = int(raw.vertex_count)>65535; var best: PackedInt32Array = full
	for lod: Dictionary in raw.get("lods",[]):
		var data: PackedByteArray = lod.index_data; var count: int = data.size()/(4 if wide else 2)
		if count>=best.size(): continue
		best = PackedInt32Array(); best.resize(count)
		for i in count: best[i] = data.decode_u32(i*4) if wide else data.decode_u16(i*2)
		if count/3<=most: break
	var arrays: Array = mesh.surface_get_arrays(0); arrays[Mesh.ARRAY_INDEX] = best; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); out.surface_set_material(0,mesh.surface_get_material(0)); _light[key] = out; return out

static func _ground(look: Array) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new(); mat.albedo_color = look[1]; mat.roughness = 1.0; mat.metallic_specular = 0.1
	mat.albedo_texture = load("res://assets/realism/surfaces/%s_c.webp"%str(look[0])); mat.uv1_triplanar = true; mat.uv1_scale = Vector3.ONE*0.7; return mat

static func _paint(color: Color) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color; mat.roughness=0.9
	return mat

static func _add(parent: Node3D, label: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.name=label; item.mesh=mesh; item.material_override=mat
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

static func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new(); mesh.size=size
	var item:=_add(parent,label,mesh,mat)
	item.position=at
	return item
