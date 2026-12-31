class_name TruckModel
extends RefCounted
## Shows a player's truck with one of the free vehicle models (assets/vehicles). The physics never
## looks at it: the model is stretched to the length, width and wheel size of the truck's numbers.

const FOLDER: String = "res://assets/vehicles/"
## Realistic models: the shape alone, their pictures beside it (tools/make_truck_files.py). mean = brightness of the painted
## area; lamp and signal = where the right head lamp and front indicator are, in metres of the drawn truck.
const REAL_FOLDER: String = "res://assets/realism/trucks/"
const REAL: Dictionary = {
	"semi_truck_tractor":{"mean":0.054,"lamps":[Vector3(0.93,1.11,-3.90),Vector3(0.77,1.11,-3.90)],"signal":Vector3(0.98,1.37,-3.33)},
	"semi_box_trailer":{"mean":0.6985,"panel":Vector4(-6.03,6.03,1.18,3.86)} # flat sides: from, to along the length, bottom, top
}
const PAINT: Shader = preload("res://scripts/truck_paint.gdshader")
static var _coats: Dictionary = {}

static func _coat(file: String) -> ShaderMaterial:
	if not _coats.has(file):
		var m := ShaderMaterial.new(); m.shader = PAINT; m.set_shader_parameter("mean",REAL[file].mean)
		for part: Array in [["colour_map","c"],["normal_map","n"],["orm_map","orm"]]: m.set_shader_parameter(part[0],load(REAL_FOLDER+file+"_"+part[1]+".jpg"))
		_coats[file] = m
	return _coats[file]

## Road dirt on a realistic model, 0 clean to 1.
static func dirty(root: Node, much: float, colour: Color) -> void:
	for n: Node in root.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader==PAINT: m.set_instance_shader_parameter("dirt",Color(colour.r,colour.g,colour.b,much))

## Returns {"root","wheels":[nodes that roll],"front":[nodes that steer]}. Wheel nodes stand at
## truck size directly under root, so the springs can move them up and down in metres.
static func build(file: String, color: Color, length: float, width: float, radius: float, art: Texture2D = null) -> Dictionary:
	var near: Node3D = (load((REAL_FOLDER if REAL.has(file) else FOLDER)+file+".glb") as PackedScene).instantiate()
	var root := Node3D.new(); root.name = "Model"
	var wheels: Array[Node3D] = []; var front: Array[Node3D] = []; var found: Array = []; var box := AABB()
	for n: Node in near.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n; var at := Transform3D.IDENTITY; var up: Node = m
		while up!=near: at = (up as Node3D).transform*at; up = up.get_parent()
		found.append([str(m.name),m.mesh,at])
		if not (str(m.name).begins_with("wheel") or str(m.name).begins_with("axle")): box = at*m.mesh.get_aabb()
	near.free()
	var size := Vector3(width/maxf(0.1,box.size.x),length/maxf(0.1,box.size.z),length/maxf(0.1,box.size.z)); var shift: float = -(box.position.z+box.size.z*0.5)*size.z
	for f: Array in found:
		var show := MeshInstance3D.new(); show.name = f[0]; show.mesh = f[1]; show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at: Transform3D = f[2]
		if not (str(f[0]).begins_with("wheel") or str(f[0]).begins_with("axle")):
			show.transform = Transform3D(Basis.from_scale(size),Vector3(0,0,shift))*at; root.add_child(show); continue
		var roll := Node3D.new(); var round: float = radius/maxf(0.05,(at.basis*(f[1] as Mesh).get_aabb().size).abs().y*0.5)
		show.transform = Transform3D(at.basis.scaled(Vector3(size.x,round,round)),Vector3.ZERO); roll.add_child(show)
		var place := Vector3(at.origin.x*size.x,radius,at.origin.z*size.z+shift)
		if str(f[0]).begins_with("wheel_front"):
			var steer := Node3D.new(); steer.position = place; steer.add_child(roll); root.add_child(steer); front.append(steer)
		else: roll.position = place; root.add_child(roll)
		wheels.append(roll)
	# The player's colour goes on the painted area; tank or box keep the model's own.
	if REAL.has(file):
		for n: Node in root.find_children("*","MeshInstance3D",true,false):
			var m: MeshInstance3D = n; m.material_override = _coat(file); _coat(file).set_shader_parameter("art",art); _coat(file).set_shader_parameter("has_art",art!=null and REAL[file].has("panel"))
			if REAL[file].has("panel"): _coat(file).set_shader_parameter("panel",REAL[file].panel)
			m.set_instance_shader_parameter("paint_1",color)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.name=="body" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return {"root":root,"wheels":wheels,"front":front,"real":true}
	VehiclePaint.apply(root,color,Color(0,0,0,0),art)
	return {"root":root,"wheels":wheels,"front":front}
