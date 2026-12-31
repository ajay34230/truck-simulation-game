class_name TruckModel
extends RefCounted
## Shows a player's truck with one of the free vehicle models (assets/vehicles). The physics never
## looks at it: the model is stretched to the length, width and wheel size of the truck's numbers.

const Fleet = preload("res://scripts/traffic_fleet.gd")
const FOLDER: String = "res://assets/vehicles/"
## Paint of the model that takes the colour chosen in the garage.
const PAINT: Dictionary = {"fuel_tanker_small":"d8602b","milk_tanker_small":"3e7cb8","water_tanker_small":"f4f1ea","box_truck_small":"3f78bf","mini_truck_yellow":"f5c51d"}

static var _made: Dictionary = {}

## Returns {"root","wheels":[nodes that roll],"front":[nodes that steer]}. Wheel nodes stand at
## truck size directly under root, so the springs can move them up and down in metres.
static func build(file: String, color: Color, length: float, width: float, radius: float) -> Dictionary:
	var near: Node3D = (load(FOLDER+file+".glb") as PackedScene).instantiate()
	var root := Node3D.new(); root.name = "Model"
	var wheels: Array[Node3D] = []; var front: Array[Node3D] = []; var found: Array = []; var box := AABB()
	for n: Node in near.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n; var at := Transform3D.IDENTITY; var up: Node = m
		while up!=near: at = (up as Node3D).transform*at; up = up.get_parent()
		found.append([str(m.name),_paint(file,str(m.name),m.mesh,color),at])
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
	return {"root":root,"wheels":wheels,"front":front}

static func _paint(file: String, part: String, mesh: Mesh, color: Color) -> Mesh:
	var key: String = "%s/%s/%s"%[file,part,color.to_html(false)]
	if _made.has(key): return _made[key]
	var from: Array[Color] = [Color(str(PAINT.get(file,"000000")))]; var to: Array[Color] = [color]
	var arrays: Array = mesh.surface_get_arrays(0); var material: StandardMaterial3D = mesh.surface_get_material(0)
	if arrays[Mesh.ARRAY_COLOR]!=null and not (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty():
		var list: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for n in list.size():
			if absf(list[n].r-from[0].r)+absf(list[n].g-from[0].g)+absf(list[n].b-from[0].b)<0.05: list[n] = color
		arrays[Mesh.ARRAY_COLOR] = list
	elif material.albedo_texture!=null:
		var image: Image = material.albedo_texture.get_image()
		if image.is_compressed(): image.decompress()
		for y in image.get_height():
			for x in image.get_width(): image.set_pixel(x,y,Fleet._repaint(image.get_pixel(x,y),from,to))
		if image.has_mipmaps(): image.generate_mipmaps()
		material = material.duplicate(); material.albedo_texture = ImageTexture.create_from_image(image)
	var made := ArrayMesh.new(); made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); made.surface_set_material(0,material)
	if _made.size()>60: _made.clear()
	_made[key] = made
	return made
