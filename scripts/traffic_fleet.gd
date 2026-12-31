extends RefCounted
## The vehicles of the traffic: what they are, where each kind is common, and their models.
## Near the camera a vehicle has turning wheels (4 or 5 parts), further away it is one piece.
const FOLDER: String = "res://assets/vehicles/"
const NEAR: float = 65.0 # m, beyond this one piece is drawn
## length and width in m, mass in kg, speed = usual speed on an open road in m/s.
const TYPES: Dictionary = {
	"auto":{"length":2.75,"width":1.40,"mass":650.0,"speed":9.0},
	"car_hatchback":{"length":3.79,"width":1.80,"mass":1050.0,"speed":14.0},
	"car_sedan":{"length":4.41,"width":1.80,"mass":1300.0,"speed":15.0},
	"car_estate":{"length":4.41,"width":1.80,"mass":1500.0,"speed":14.5},
	"taxi":{"length":4.41,"width":1.80,"mass":1300.0,"speed":14.5},
	"pickup_white":{"length":5.30,"width":2.05,"mass":2400.0,"speed":13.5},
	"mini_truck_orange":{"length":5.30,"width":2.14,"mass":4200.0,"speed":12.0},
	"mini_truck_yellow":{"length":5.35,"width":2.14,"mass":4200.0,"speed":12.0},
	"city_bus":{"length":8.03,"width":2.40,"mass":9500.0,"speed":12.0},
	"box_truck_small":{"length":6.31,"width":2.40,"mass":7000.0,"speed":11.5},
	"water_tanker_small":{"length":6.53,"width":2.40,"mass":9000.0,"speed":10.5},
	"garbage_truck":{"length":6.62,"width":2.40,"mass":8000.0,"speed":9.5},
	"tractor_cane_trailer":{"length":7.80,"width":2.55,"mass":6000.0,"speed":6.5,"scale":0.79}
}
const MIX: Dictionary = {
	"city":{"auto":5,"car_hatchback":4,"car_sedan":3,"taxi":3,"city_bus":2,"mini_truck_orange":1,"mini_truck_yellow":1,"box_truck_small":1,"garbage_truck":1},
	"village":{"auto":2,"car_hatchback":2,"pickup_white":2,"mini_truck_orange":2,"mini_truck_yellow":2,"tractor_cane_trailer":3,"city_bus":1,"water_tanker_small":1},
	"open":{"car_hatchback":3,"car_sedan":2,"car_estate":2,"pickup_white":2,"mini_truck_orange":2,"mini_truck_yellow":2,"city_bus":2,"box_truck_small":2,"water_tanker_small":1,"auto":1,"tractor_cane_trailer":1}
}
const CITY: Array[String] = ["highstreet","towers","oldtown","building","suburb"]
const VILLAGE: Array[String] = ["village","huts","mudtown","skitown","fair","fields","mustard","cane","dairyland","orchard","banana","terraces","tea"]

## What can be painted: "from" lists the model's own paint, "to" the colours it may get instead
## (one per entry of "from"). The first set is the model as it came. Taxis and the garbage truck
## keep their colours, and so should ambulance, fire truck, police and school bus if they come.
const PAINT: Dictionary = {
	"auto":{"from":["2f7d4a","f2b92c"],"to":[["2f7d4a","f2b92c"],["23282b","f2b92c"],["2f6fb0","f2b92c"],["2f7d4a","e9e4d2"]]},
	"car_hatchback":{"from":["dd3c40"],"to":[["dd3c40"],["e8e6e0"],["2d5fa8"],["8d9499"],["7a1f2b"],["e2a32b"]]},
	"car_sedan":{"from":["6185a4"],"to":[["6185a4"],["ece9e2"],["2b2f36"],["a8adb0"],["7b2430"],["c9b48a"]]},
	"car_estate":{"from":["00ab5d"],"to":[["00ab5d"],["e9e6df"],["3a4b66"],["9a5b34"],["8f979b"]]},
	"pickup_white":{"from":["ff7e1b"],"to":[["ff7e1b"],["2f73c4"],["c8322f"],["3f9b58"]]},
	"mini_truck_orange":{"from":["e8641b"],"to":[["e8641b"],["b3262b"],["2f8a4e"],["1f8c93"],["d8d2c2"]]},
	"mini_truck_yellow":{"from":["f5c51d"],"to":[["f5c51d"],["ef7fa0"],["63b3e8"],["8fc93f"]]},
	"city_bus":{"from":["f4f1ea"],"to":[["f4f1ea"],["c9352f"],["2f7fc1"],["e58a1f"],["3d9a5b"]]},
	"box_truck_small":{"from":["3f78bf","f2e2b6"],"to":[["3f78bf","f2e2b6"],["c8452f","ece7da"],["e0a92c","b9c6cf"],["3c8f57","efe3c4"],["7a4a2c","d9b46a"]]},
	"water_tanker_small":{"from":["1f8fd0","f4f1ea"],"to":[["1f8fd0","f4f1ea"],["2f9e63","f0d24a"],["d0d5d8","d6512f"],["e59a2f","3b6fb3"]]},
	"tractor_cane_trailer":{"from":["2f5f8f"],"to":[["2f5f8f"],["b5322a"],["2f8a45"]]}
}
## Room for a painting on both sides: [middle height, middle along (minus is the front), height, length].
## A picture named like the vehicle, city_bus_1.png, in PAINTINGS is put there by itself.
const PANEL: Dictionary = {"city_bus":[0.86,0.35,0.62,5.6],"box_truck_small":[1.78,0.95,1.35,3.7]}
const PAINTINGS: String = "res://assets/paintings/"

var _scenes: Dictionary = {}
var _painted: Dictionary = {}
var _pictures: Dictionary = {}
var _whole: Dictionary = {}
var _paint: StandardMaterial3D

## "city" is busy, "village" and "open" are light.
static func area(region: int, scenery: String) -> String:
	if CITY.has(scenery): return "city"
	if VILLAGE.has(scenery): return "village"
	if region in [2,8]: return "city"
	return "village" if region==5 and scenery.is_empty() else "open"

## roll is 0 to 1. Vehicles over the weight limit of the road's bridges stay away.
static func pick(where: String, roll: float, most_kg: float = 1.0e9) -> String:
	var mix: Dictionary = MIX[where]
	var sum: int = 0
	for kind: String in mix:
		if float(TYPES[kind].mass)<=most_kg: sum += int(mix[kind])
	var left: float = clampf(roll,0.0,0.9999)*float(sum)
	for kind: String in mix:
		if float(TYPES[kind].mass)>most_kg: continue
		left -= float(mix[kind])
		if left<0.0: return kind
	return "car_hatchback"

func _parts(kind: String) -> Node3D:
	if kind=="auto": return _auto_rickshaw()
	if not _scenes.has(kind): _scenes[kind] = load(FOLDER+kind+".glb")
	var node: Node3D = _scenes[kind].instantiate()
	node.scale = Vector3.ONE*float(TYPES[kind].get("scale",1.0))
	return node

static func colours(kind: String) -> int:
	return (PAINT[kind].to as Array).size() if PAINT.has(kind) else 1

## Everything that is read from the phone's storage, done while the trip loads.
func warm() -> void:
	for kind: String in TYPES: build(kind).free()

static func _same_paint(c: Color, from: Color) -> bool:
	if from.s<0.22: return absf(c.r-from.r)+absf(c.g-from.g)+absf(c.b-from.b)<0.10
	var hue: float = absf(c.h-from.h)
	return c.s>0.30 and minf(hue,1.0-hue)<0.055 and c.v>0.12

static func _repaint(c: Color, from: Array[Color], to: Array[Color]) -> Color:
	for k in from.size():
		if not _same_paint(c,from[k]): continue
		var light: float = clampf(c.v/maxf(0.05,from[k].v),0.45,1.25) # keeps the shading of the model
		return Color(minf(1.0,to[k].r*light),minf(1.0,to[k].g*light),minf(1.0,to[k].b*light),c.a)
	return c

## The same shape in another colour. All vertex-coloured vehicles share one material; the two
## mini trucks have a small picture, which is repainted once per colour.
func _paint_mesh(kind: String, part: String, mesh: Mesh, colour: int) -> Mesh:
	var key: String = "%s/%s/%d"%[kind,part,colour]
	if _painted.has(key): return _painted[key]
	var from: Array[Color] = []; var to: Array[Color] = []
	if PAINT.has(kind) and colour>0:
		for hex: String in PAINT[kind].from: from.append(Color(hex))
		for hex: String in PAINT[kind].to[colour%(PAINT[kind].to as Array).size()]: to.append(Color(hex))
	var arrays: Array = mesh.surface_get_arrays(0)
	var material: StandardMaterial3D = mesh.surface_get_material(0)
	if arrays[Mesh.ARRAY_COLOR]==null or (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty():
		var name_of: String = "%s*%d"%[kind,colour]
		if not _pictures.has(name_of):
			if not from.is_empty() and material.albedo_texture!=null:
				var image: Image = material.albedo_texture.get_image()
				if image.is_compressed(): image.decompress()
				for y in image.get_height():
					for x in image.get_width(): image.set_pixel(x,y,_repaint(image.get_pixel(x,y),from,to))
				if image.has_mipmaps(): image.generate_mipmaps()
				material = material.duplicate(); material.albedo_texture = ImageTexture.create_from_image(image)
			_pictures[name_of] = material
		material = _pictures[name_of]
	else:
		if _paint==null: _paint = material
		material = _paint
		if not from.is_empty():
			var list: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for n in list.size(): list[n] = _repaint(list[n],from,to)
			arrays[Mesh.ARRAY_COLOR] = list
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	made.surface_set_material(0,material)
	_painted[key] = made
	return made

## A painting for the sides, when there is a picture for this kind.
func _add_painting(kind: String, root: Node3D) -> void:
	if not PANEL.has(kind): return
	if not _pictures.has(kind):
		var list: Array = []
		for n in range(1,9):
			var path: String = "%s%s_%d.png"%[PAINTINGS,kind,n]
			if not ResourceLoader.exists(path): break
			var m := StandardMaterial3D.new(); m.albedo_texture = load(path); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.roughness = 0.8
			list.append(m)
		_pictures[kind] = list
	var paintings: Array = _pictures[kind]
	if paintings.is_empty(): return
	var at: Array = PANEL[kind]
	var picture: StandardMaterial3D = paintings[randi()%paintings.size()]
	for side: float in [-1.0,1.0]:
		var quad := QuadMesh.new(); quad.size = Vector2(at[3],at[2])
		var m := MeshInstance3D.new(); m.name = "Painting"; m.mesh = quad; m.material_override = picture
		m.position = Vector3(side*(float(TYPES[kind].width)*0.5+0.05),at[0],at[1]); m.rotation.y = side*PI*0.5
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = NEAR
		root.add_child(m)

## A model ready for use. Its meta "wheels" lists [node, radius].
func build(kind: String, colour: int = 0) -> Node3D:
	var root := Node3D.new(); root.name = kind
	var near: Node3D = _parts(kind); root.add_child(near)
	var wheels: Array = []; var pieces: Array[MeshInstance3D] = []
	for n: Node in near.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n; pieces.append(m)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = NEAR
		m.mesh = _paint_mesh(kind,str(m.name),m.mesh,colour)
		if str(m.name).begins_with("wheel") or str(m.name).begins_with("axle"): wheels.append([m,maxf(0.1,m.get_aabb().size.y*0.5*near.scale.y)])
	var key: String = kind+str(colour)
	if not _whole.has(key):
		var st := SurfaceTool.new()
		for m: MeshInstance3D in pieces:
			var at := Transform3D.IDENTITY; var up: Node = m
			while up!=root: at = (up as Node3D).transform*at; up = up.get_parent()
			st.append_from(m.mesh,0,at)
		st.set_material(pieces[0].mesh.surface_get_material(0))
		_whole[key] = st.commit()
	var far := MeshInstance3D.new(); far.name = "Far"; far.mesh = _whole[key]
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; far.visibility_range_begin = NEAR
	root.add_child(far)
	_add_painting(kind,root)
	root.set_meta("wheels",wheels); root.set_meta("kind",kind)
	return root

## Three wheels, green body, yellow roof: made here because no free model of one exists.
func _auto_rickshaw() -> Node3D:
	var root := Node3D.new()
	if not _scenes.has("auto"):
		if _paint==null: build("car_sedan").free() # everybody uses the material of the first model
		var green := Color("#2f7d4a"); var yellow := Color("#f2b92c"); var dark := Color("#23282b"); var glass := Color("#5f7f8c"); var light := Color("#fff1c9")
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_box(st,Vector3(1.34,0.52,1.35),Vector3(0,0.56,0.62),green)
		_box(st,Vector3(1.10,0.14,1.10),Vector3(0,0.38,-0.45),dark)
		_box(st,Vector3(1.00,0.72,0.34),Vector3(0,0.78,-0.98),green,0.72)
		_box(st,Vector3(0.98,0.50,0.05),Vector3(0,1.36,-0.93),glass)
		_box(st,Vector3(1.36,0.12,2.05),Vector3(0,1.70,0.08),yellow,0.94)
		_box(st,Vector3(1.34,0.84,0.50),Vector3(0,1.24,1.02),yellow)
		_box(st,Vector3(1.10,0.44,0.16),Vector3(0,1.05,0.66),dark)
		for x: float in [-0.60,0.60]:
			_box(st,Vector3(0.07,0.86,0.07),Vector3(x,1.24,-0.86),dark)
			_box(st,Vector3(0.06,0.86,0.06),Vector3(x,1.24,0.12),yellow)
			_box(st,Vector3(0.14,0.12,0.04),Vector3(x*0.86,0.72,1.31),Color("#c23a2c"))
		_box(st,Vector3(0.20,0.20,0.06),Vector3(0,0.86,-1.17),light)
		st.generate_normals(); st.set_material(_paint)
		var wheel := SurfaceTool.new(); wheel.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 10:
			var a: float = TAU*float(k)/10.0; var b: float = TAU*float(k+1)/10.0
			var p := Vector3(0,cos(a),sin(a))*0.23; var q := Vector3(0,cos(b),sin(b))*0.23; var e := Vector3(0.06,0,0)
			for v: Array in [[p-e,q-e,p+e,dark],[p+e,q-e,q+e,dark],[-e,p-e,q-e,light],[e,q+e,p+e,light]]:
				for n in 3: wheel.set_color(v[3]); wheel.add_vertex(v[n])
		wheel.generate_normals(); wheel.set_material(_paint)
		_scenes["auto"] = [st.commit(),wheel.commit()]
	var body := MeshInstance3D.new(); body.name = "body"; body.mesh = _scenes["auto"][0]; root.add_child(body)
	for at: Array in [["wheel_front",Vector3(0,0.23,-1.02)],["wheel_left",Vector3(-0.56,0.23,0.72)],["wheel_right",Vector3(0.56,0.23,0.72)]]:
		var w := MeshInstance3D.new(); w.name = at[0]; w.mesh = _scenes["auto"][1]; w.position = at[1]; root.add_child(w)
	return root

## top < 1 narrows the upper side.
func _box(st: SurfaceTool, size: Vector3, at: Vector3, color: Color, top: float = 1.0) -> void:
	var p: Array[Vector3] = []
	for y: float in [-0.5,0.5]:
		var k: float = top if y>0.0 else 1.0
		for c: Vector2 in [Vector2(-0.5,-0.5),Vector2(0.5,-0.5),Vector2(0.5,0.5),Vector2(-0.5,0.5)]: p.append(at+Vector3(c.x*size.x*k,y*size.y,c.y*size.z*k))
	for f: Array in [[4,5,6,7],[0,4,7,3],[1,2,6,5],[0,1,5,4],[3,7,6,2],[0,3,2,1]]:
		for n: int in [0,1,2,0,2,3]: st.set_color(color); st.add_vertex(p[f[n]])
