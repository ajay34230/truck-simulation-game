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

## Which part is body paint is marked inside each model; the colours it may get are in VehiclePaint.PALETTE.
const AUTO: Array = [["#2f7d4a","#23282b","#2f6fb0"],["#f2b92c","#e9e4d2"]]
## Ajay's paintings: a sheet named like the vehicle, city_bus_1.png, made with tools/make_painting.py.
const PAINTINGS: String = "res://assets/paintings/"

var paintings: Dictionary = {} # kind -> sheets that are there
var _scenes: Dictionary = {}
var _whole: Dictionary = {}
var _plain: StandardMaterial3D = StandardMaterial3D.new()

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

static func _lists(kind: String) -> Array:
	return AUTO if kind=="auto" else VehiclePaint.PALETTE.get(kind,[VehiclePaint.CAR,[]])

static func colours(kind: String) -> int:
	var lists: Array = _lists(kind)
	return maxi(1,(lists[0] as Array).size())*maxi(1,(lists[1] as Array).size())

## Body colour and second colour of version number k. Alpha 0 keeps the model's own paint.
static func paint(kind: String, k: int) -> Array[Color]:
	var lists: Array = _lists(kind); var out: Array[Color] = []
	for list: Array in lists:
		out.append(Color(0,0,0,0) if list.is_empty() else Color(str(list[k%list.size()])))
		k /= maxi(1,list.size())
	return out

## Everything that is read from the phone's storage, done while the trip loads.
func warm() -> void:
	for kind: String in TYPES: build(kind).free()

func _sheets(kind: String) -> Array:
	if not paintings.has(kind):
		var list: Array = []
		for n in range(1,9):
			var path: String = "%s%s_%d.png"%[PAINTINGS,kind,n]
			if ResourceLoader.exists(path): list.append(load(path))
		paintings[kind] = list
	return paintings[kind]

## A model ready for use. Its meta "wheels" lists [node, radius].
func build(kind: String, colour: int = 0) -> Node3D:
	var root := Node3D.new(); root.name = kind
	var near: Node3D = _parts(kind); root.add_child(near)
	var wheels: Array = []; var pieces: Array[MeshInstance3D] = []
	for n: Node in near.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n; pieces.append(m)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = NEAR
		if str(m.name).begins_with("wheel") or str(m.name).begins_with("axle"): wheels.append([m,maxf(0.1,m.get_aabb().size.y*0.5*near.scale.y)])
	if not _whole.has(kind):
		var st := SurfaceTool.new()
		for m: MeshInstance3D in pieces:
			var at := Transform3D.IDENTITY; var up: Node = m
			while up!=root: at = (up as Node3D).transform*at; up = up.get_parent()
			st.append_from(m.mesh,0,at)
		st.set_material(pieces[0].mesh.surface_get_material(0))
		_whole[kind] = st.commit()
	var far := MeshInstance3D.new(); far.name = "Far"; far.mesh = _whole[kind]
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; far.visibility_range_begin = NEAR
	root.add_child(far)
	# Half of the vehicles that have paintings carry one, the others only their paint.
	var sheets: Array = _sheets(kind); var painting: Texture2D = null
	if not sheets.is_empty() and randf()<0.5: painting = sheets[randi()%sheets.size()]
	var both: Array[Color] = paint(kind,colour)
	VehiclePaint.apply(root,both[0],both[1],painting)
	root.set_meta("wheels",wheels); root.set_meta("kind",kind)
	return root

## Three wheels, green body, yellow roof: made here because no free model of one exists.
func _auto_rickshaw() -> Node3D:
	var root := Node3D.new()
	if not _scenes.has("auto"):
		var green := Color("#2f7d4a",75.0/255.0); var yellow := Color("#f2b92c",194.0/255.0); # paint areas 1 and 2
		var dark := Color("#23282b"); var glass := Color("#5f7f8c"); var light := Color("#fff1c9")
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
		st.generate_normals(); st.set_material(_plain)
		var wheel := SurfaceTool.new(); wheel.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 10:
			var a: float = TAU*float(k)/10.0; var b: float = TAU*float(k+1)/10.0
			var p := Vector3(0,cos(a),sin(a))*0.23; var q := Vector3(0,cos(b),sin(b))*0.23; var e := Vector3(0.06,0,0)
			for v: Array in [[p-e,q-e,p+e,dark],[p+e,q-e,q+e,dark],[-e,p-e,q-e,light],[e,q+e,p+e,light]]:
				for n in 3: wheel.set_color(v[3]); wheel.add_vertex(v[n])
		wheel.generate_normals(); wheel.set_material(_plain)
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
