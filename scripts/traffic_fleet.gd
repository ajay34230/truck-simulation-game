extends RefCounted
## The vehicles of the traffic: what they are, where each kind is common, and their models.
## Near the camera a vehicle has turning wheels (4 or 5 parts), further away it is one piece.
const FOLDER: String = "res://assets/vehicles/"
const NEAR: float = 65.0 # m, beyond this one piece is drawn
const NEAR_REAL: float = 26.0 # m, the same for the detailed trucks ("real" = a model of assets/realism/trucks)
## length and width in m, mass in kg, speed = usual speed on an open road in m/s.
const TYPES: Dictionary = {
	"auto_rickshaw":{"length":2.69,"width":1.30,"mass":650.0,"speed":9.0},
	"scooter":{"length":1.80,"width":0.73,"mass":180.0,"speed":10.0},
	"car_hatchback":{"length":3.80,"width":1.70,"mass":1050.0,"speed":14.0,"real":"blue_hatchback_car"},
	"car_sedan":{"length":4.40,"width":1.71,"mass":1300.0,"speed":15.0,"real":"1990s_family_sedan"},
	"car_estate":{"length":4.20,"width":1.80,"mass":1500.0,"speed":14.5,"real":"compact_suv"},
	"car_suv":{"length":4.60,"width":1.88,"mass":2100.0,"speed":15.0,"real":"brown_suv"},
	"van_small":{"length":3.68,"width":1.54,"mass":1100.0,"speed":12.5,"real":"retro_microvan","scale":1.05},
	"taxi":{"length":4.30,"width":1.68,"mass":1300.0,"speed":13.5,"real":"classic_indian_sedan_car"},
	"motorbike":{"length":1.99,"width":0.75,"mass":200.0,"speed":12.5,"real":"red_commuter_motorcycle"},
	"cargo_rickshaw":{"length":3.20,"width":1.84,"mass":900.0,"speed":9.0,"real":"cargo_auto_rickshaw"},
	"pickup_white":{"length":4.93,"width":1.84,"mass":2400.0,"speed":13.5,"real":"single_cab_pickup_truck","scale":1.05},
	"mini_truck_orange":{"length":5.92,"width":2.0,"mass":4200.0,"speed":12.0,"real":"red_cargo_truck","scale":0.8},
	"mini_truck_yellow":{"length":4.83,"width":1.9,"mass":4200.0,"speed":12.0,"real":"mini_cargo_truck","scale":1.15},
	"city_bus":{"length":8.05,"width":2.50,"mass":8000.0,"speed":12.0,"real":"passenger_minibus","scale":1.15},
	"low_floor_bus":{"length":9.90,"width":2.34,"mass":11000.0,"speed":11.0,"real":"city_transit_bus","scale":0.9},
	"sleeper_bus":{"length":10.20,"width":2.25,"mass":12000.0,"speed":14.0,"real":"luxury_sleeper_bus","scale":0.85},
	"box_truck_small":{"length":6.3,"width":2.16,"mass":7000.0,"speed":11.5,"real":"refrigerated_truck","scale":0.9},
	"water_tanker_small":{"length":6.86,"width":2.2,"mass":9000.0,"speed":10.5,"real":"water_tanker_truck","scale":0.88},
	"indian_bus":{"length":7.32,"width":2.60,"mass":9000.0,"speed":11.5},
	"indian_truck":{"length":6.83,"width":2.25,"mass":9500.0,"speed":11.0,"real":"indian_decorated_truck","scale":0.9},
	"tipper_truck":{"length":5.64,"width":2.55,"mass":11000.0,"speed":10.5},
	"ambulance":{"length":6.2,"width":2.2,"mass":4500.0,"speed":16.0,"real":"box_ambulance_truck"}, # only trip_drama.gd brings it
	"mixer_truck":{"length":7.14,"width":2.25,"mass":13000.0,"speed":10.0,"real":"concrete_mixer_truck","scale":0.85},
	"painted_truck":{"length":6.86,"width":2.29,"mass":9500.0,"speed":11.0,"real":"pakistani_decorated_truck","scale":0.88},
	"tractor_cane_trailer":{"length":7.80,"width":2.55,"mass":6000.0,"speed":6.5,"scale":0.79}
}
const MIX: Dictionary = {
	"city":{"auto_rickshaw":5,"scooter":3,"motorbike":4,"car_hatchback":3,"car_sedan":2,"car_estate":2,"car_suv":1,"van_small":2,"taxi":3,"cargo_rickshaw":2,"city_bus":1,"low_floor_bus":1,"indian_bus":1,"indian_truck":1,"tipper_truck":1,"mini_truck_orange":1,"mini_truck_yellow":1,"box_truck_small":1,"mixer_truck":1},
	"village":{"auto_rickshaw":2,"scooter":2,"motorbike":3,"car_hatchback":1,"van_small":2,"cargo_rickshaw":1,"pickup_white":2,"mini_truck_orange":2,"mini_truck_yellow":2,"tractor_cane_trailer":3,"indian_truck":1,"painted_truck":1,"indian_bus":1,"water_tanker_small":1},
	"open":{"car_hatchback":2,"car_sedan":2,"car_estate":2,"car_suv":2,"van_small":1,"motorbike":2,"pickup_white":2,"mini_truck_orange":2,"mini_truck_yellow":2,"indian_truck":2,"painted_truck":2,"tipper_truck":1,"mixer_truck":1,"indian_bus":1,"city_bus":1,"sleeper_bus":2,"box_truck_small":2,"water_tanker_small":1,"scooter":1,"auto_rickshaw":1,"tractor_cane_trailer":1}
}
## Who sits on an open vehicle: place of the feet, size. The sitting people are made by tools/make_vehicle_parts.gd.
const SEATS: Dictionary = {"motorbike":[Vector3(0,0.30,0.16),0.95],"scooter":[Vector3(0,0.27,0.27),0.95],"auto_rickshaw":[Vector3(0,0.30,-0.12),0.92]}
## Where the lamps are, in metres of the model file: head lamps (half the distance between them, height), tail lamps the same. 0 = one lamp in the middle.
const LAMPS: Dictionary = {
	"auto_rickshaw":[0.43,0.87,0.50,0.50],"scooter":[0.0,1.17,0.0,0.68],"motorbike":[0.0,0.88,0.0,0.74],"cargo_rickshaw":[0.0,0.72,0.60,0.66],
	"car_hatchback":[0.56,0.74,0.56,0.93],"car_sedan":[0.55,0.64,0.58,0.84],"car_estate":[0.60,0.86,0.62,1.03],"car_suv":[0.66,0.88,0.72,1.0],"van_small":[0.49,0.71,0.58,0.74],"taxi":[0.50,0.86,0.60,0.68],
	"pickup_white":[0.61,0.83,0.73,0.84],"mini_truck_orange":[0.73,1.25,0.90,0.76],"mini_truck_yellow":[0.495,0.80,0.60,0.70],"box_truck_small":[0.84,0.97,0.95,0.70],"water_tanker_small":[0.50,0.81,0.55,0.95],
	"city_bus":[0.86,0.90,0.90,0.86],"low_floor_bus":[0.94,0.65,0.98,1.0],"sleeper_bus":[0.82,0.86,0.96,1.0],"indian_bus":[0.88,1.0,0.95,0.86],
	"indian_truck":[0.75,1.22,0.95,0.94],"painted_truck":[0.82,0.84,0.95,0.84],"tipper_truck":[1.0,1.2,0.70,0.90],"ambulance":[0.80,0.95,0.90,0.90],"mixer_truck":[1.0,1.05,0.90,0.95],"tractor_cane_trailer":[0.15,1.2,1.2,1.1]
}
const LAMP_LIGHT: Shader = preload("res://scripts/traffic_lamps.gdshader")
static var _glow: ShaderMaterial
static var near_real: float = NEAR_REAL # the lowest level changes to the light version earlier
var _lamp_shapes: Dictionary = {}

## Head lamps with their light on the road, tail and brake lamps, indicators: one small mesh per vehicle, shown only when something shines.
func _lamps(kind: String) -> MeshInstance3D:
	if not _lamp_shapes.has(kind):
		var l: Array = LAMPS[kind]; var k: float = float(TYPES[kind].get("scale",1.0)); var half: float = float(TYPES[kind].length)*0.5
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for end: int in 2:
			var x: float = float(l[end*2])*k; var y: float = float(l[end*2+1])*k; var z: float = (half+0.02)*(1.0 if end==1 else -1.0)
			for side: float in ([0.0] if x<0.05 else [-1.0,1.0]): _quad(st,Vector3(x*side,y,z),0.17 if end==0 else 0.13,float(end),end)
			for side: float in [-1.0,1.0]: _quad(st,Vector3(maxf(x+0.10,0.16)*side,y-0.04,z),0.12,2.0 if side<0.0 else 3.0,end)
		# The light on the road in front.
		for v: Array in [[-1,0],[1,0],[1,1],[-1,0],[1,1],[-1,1]]:
			st.set_normal(Vector3.UP); st.set_uv(Vector2(v[0],float(v[1])*2.0-1.0)); st.set_uv2(Vector2(0.0,4.0)); st.add_vertex(Vector3(float(v[0])*(1.3+1.3*float(v[1])),0.09,-half-0.4-11.0*float(v[1])))
		_lamp_shapes[kind] = st.commit()
	if _glow==null: _glow = ShaderMaterial.new(); _glow.shader = LAMP_LIGHT
	var out := MeshInstance3D.new(); out.name = "Lamps"; out.mesh = _lamp_shapes[kind]; out.material_override = _glow; out.visible = false; out.extra_cull_margin = 2.0
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

func _quad(st: SurfaceTool, at: Vector3, size: float, what: float, end: int) -> void:
	for v: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		st.set_normal(Vector3.BACK if end==1 else Vector3.FORWARD); st.set_uv(v); st.set_uv2(Vector2(size,what)); st.add_vertex(at)

## night 0 to 1, braking, signal -1 left, 1 right, 2 both. Returns without work while nothing changes.
static func shine(vehicle: Node3D, night: float, braking: bool, signal_way: int) -> void:
	var lamps: MeshInstance3D = vehicle.get_node_or_null("Lamps")
	if lamps==null: return
	var state := Vector4(snappedf(night,0.1),1.0 if braking else 0.0,1.0 if signal_way in [-1,2] else 0.0,1.0 if signal_way in [1,2] else 0.0)
	if lamps.get_meta("state",Vector4(-1,0,0,0))==state: return
	lamps.set_meta("state",state); lamps.visible = state!=Vector4.ZERO; lamps.set_instance_shader_parameter("state",state)

const RIDERS: Array[String] = ["driver_red_cap","driver_white_shirt","woman_purple"]
const CITY: Array[String] = ["highstreet","towers","oldtown","building","suburb"]
const VILLAGE: Array[String] = ["village","huts","mudtown","skitown","fair","fields","mustard","cane","dairyland","orchard","banana","terraces","tea"]

## Which part is body paint is marked inside each model; the colours it may get are in VehiclePaint.PALETTE.
## Ajay's paintings: a sheet named like the vehicle, city_bus_1.png, made with tools/make_painting.py.
const PAINTINGS: String = "res://assets/paintings/"

var paintings: Dictionary = {} # kind -> sheets that are there
var _scenes: Dictionary = {}
var _whole: Dictionary = {}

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
	if not _scenes.has(kind): _scenes[kind] = load(TruckModel.REAL_FOLDER+str(TYPES[kind].real)+".glb" if TYPES[kind].has("real") else FOLDER+kind+".glb")
	var node: Node3D = _scenes[kind].instantiate()
	node.scale = Vector3.ONE*float(TYPES[kind].get("scale",1.0))
	return node

static func _lists(kind: String) -> Array:
	return VehiclePaint.PALETTE.get(kind,[VehiclePaint.CAR,[]])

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

## Which paintings drive in which region, so that a phone holds only a few of them: sheet numbers of box trucks and buses.
const LOCAL: Dictionary = {0:[2,4,7],1:[6,11],2:[1,8,12,14],3:[3,5,9],4:[2,7],5:[3,10,14],6:[4,9,13],7:[5,6,11],8:[10,12,13],9:[9,12,13]}
var region: int = -1: # -1: all
	set(v):
		if v!=region: paintings.clear()
		region = v
func here(kind: String, n: int) -> bool:
	return region<0 or (LOCAL.get(region,[n]).has(n) if kind=="box_truck_small" else n%2==region%2 if kind=="city_bus" else true)

func _sheets(kind: String) -> Array:
	if not paintings.has(kind):
		var list: Array = []
		for n in range(1,16):
			if not here(kind,n): continue
			for ending: String in ["webp","png"]:
				var path: String = "%s%s_%d.%s"%[PAINTINGS,kind,n,ending]
				if ResourceLoader.exists(path): list.append(load(path)); break
		paintings[kind] = list
	return paintings[kind]

## A model ready for use. Its meta "wheels" lists [node, radius].
func build(kind: String, colour: int = 0) -> Node3D:
	var root := Node3D.new(); root.name = kind
	var near: Node3D = _parts(kind); root.add_child(near); var real: String = str(TYPES[kind].get("real","")); var change: float = NEAR if real=="" else near_real
	var light: String = FOLDER+"far/%s.res"%kind if real=="" else TruckModel.REAL_FOLDER+"far_%s.res"%real
	var wheels: Array = []; var pieces: Array[MeshInstance3D] = []
	for n: Node in near.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n; pieces.append(m)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = change
		if str(m.name).begins_with("wheel") or str(m.name).begins_with("axle"): wheels.append([m,maxf(0.1,m.get_aabb().size.y*0.5*near.scale.y)])
	if not _whole.has(kind) and ResourceLoader.exists(light): # a light version of a heavy model
		_whole[kind] = load(light)
	if not _whole.has(kind):
		var st := SurfaceTool.new()
		for m: MeshInstance3D in pieces:
			var at := Transform3D.IDENTITY; var up: Node = m
			while up!=root: at = (up as Node3D).transform*at; up = up.get_parent()
			st.append_from(m.mesh,0,at)
		st.set_material(pieces[0].mesh.surface_get_material(0))
		_whole[kind] = st.commit()
	var far := MeshInstance3D.new(); far.name = "Far"; far.mesh = _whole[kind]
	if ResourceLoader.exists(light): far.scale = near.scale
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; far.visibility_range_begin = change
	root.add_child(far)
	# Half of the vehicles that have paintings carry one, the others only their paint.
	var sheets: Array = _sheets(kind); var painting: Texture2D = null
	if not sheets.is_empty() and randf()<0.5: painting = sheets[randi()%sheets.size()]
	var both: Array[Color] = paint(kind,colour)
	if real=="": VehiclePaint.apply(root,both[0],both[1],painting)
	else:
		var dirt := Color(0.47,0.38,0.27,randf_range(0.05,0.35))
		for m: MeshInstance3D in pieces+([far] as Array[MeshInstance3D]):
			var rolls: bool = m!=far and m.name!="body"; m.material_override = TruckModel.traffic_coat(real,painting); m.set_instance_shader_parameter("dirt",dirt)
			m.set_instance_shader_parameter("paint_1",Color(both[0],0.0) if rolls else both[0]); m.set_instance_shader_parameter("paint_2",Color(both[1],0.0) if rolls else both[1])
	if SEATS.has(kind):
		var rider := MeshInstance3D.new(); rider.name = "Rider"; rider.mesh = load(FOLDER+"riders/%s.res"%RIDERS[(colour+int(kind=="scooter"))%RIDERS.size()])
		rider.transform = Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*float(SEATS[kind][1])),SEATS[kind][0])
		rider.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rider.visibility_range_end = NEAR*2.0; root.add_child(rider)
	root.add_child(_lamps(kind)); root.set_meta("wheels",wheels); root.set_meta("kind",kind)
	return root
