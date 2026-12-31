class_name CargoBody
extends RefCounted
## Plain low-poly view of the load on the deck: crates or a tank, tie-downs and cover.
## Drawing only; the cargo ledger owns every number.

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
