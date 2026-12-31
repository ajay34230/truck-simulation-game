class_name TruckModel
extends RefCounted
## Shows a player's truck with one of the free vehicle models (assets/vehicles). The physics never
## looks at it: the model is stretched to the length, width and wheel size of the truck's numbers.

const FOLDER: String = "res://assets/vehicles/"
## Returns {"root","wheels":[nodes that roll],"front":[nodes that steer]}. Wheel nodes stand at
## truck size directly under root, so the springs can move them up and down in metres.
static func build(file: String, color: Color, length: float, width: float, radius: float) -> Dictionary:
	var near: Node3D = (load(FOLDER+file+".glb") as PackedScene).instantiate()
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
	VehiclePaint.apply(root,color)
	return {"root":root,"wheels":wheels,"front":front}
