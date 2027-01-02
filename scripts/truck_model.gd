class_name TruckModel
extends RefCounted
## Shows a player's truck with one of the free vehicle models (assets/vehicles). The physics never
## looks at it: the model is stretched to the length, width and wheel size of the truck's numbers.

const FOLDER: String = "res://assets/vehicles/"
## Realistic models: the shape alone, their pictures beside it (tools/make_truck_files.py). mean = brightness of the painted
## area; lamp and signal = where the right head lamp and front indicator are, in metres of the drawn truck.
const REAL_FOLDER: String = "res://assets/realism/trucks/"
const REAL: Dictionary = {
	"semi_truck_tractor":{"mean":0.054,"lamps":[Vector3(0.93,1.11,-3.90),Vector3(0.77,1.11,-3.90)],"signal":Vector3(0.98,1.37,-3.33),"cab":Vector4(-1.45,1.75,1.25,3.0)},
	"semi_box_trailer":{"mean":0.6985,"panel":Vector4(-6.03,6.03,1.18,3.86)}, # flat sides: from, to along the length, bottom, top
	# The next ones give their places in metres of the model file ("own"), because several trucks of other lengths wear them.
	# split = z behind the cab; behind it "second" is painted (without it the model's own colour stays), mean_2 = brightness there.
	# points = where bought parts go, see truck_parts.gd. bed = floor height, middle and length of an open bed, where the goods stand. covered = the goods are not seen.
	"single_cab_pickup_truck":{"own":true,"mean":0.672,"lamps":[Vector3(0.61,0.83,-2.19)],"signal":Vector3(0.71,0.85,-2.05),"cab":Vector4(-2.3,2.35,0.45,1.70),"bed":Vector3(0.78,1.24,1.9),
		"points":{"roof":1.68,"front_top":-0.66,"cab_half":0.62,"cab_back":0.16,"nose":-2.32,"bumper":0.55}},
	"indian_decorated_truck":{"own":true,"mean":0.222,"lamps":[Vector3(0.75,1.22,-3.58)],"signal":Vector3(0.93,0.92,-3.70),"split":-1.08,"covered":true,
		"points":{"roof":2.98,"front_top":-2.95,"cab_half":0.95,"cab_back":-1.12,"nose":-3.74,"visor_y":2.58,"visor_z":-3.42}},
	"cargo_lorry":{"own":true,"mean":0.115,"lamps":[Vector3(0.74,0.89,-3.88)],"signal":Vector3(0.88,0.89,-3.84),"cab":Vector4(-3.75,-1.5,0.95,2.75),"bed":Vector3(1.26,1.20,5.0)},
	"mini_cargo_truck":{"own":true,"mean":0.618,"mean_2":0.166,"lamps":[Vector3(0.495,0.80,-2.07)],"signal":Vector3(0.49,0.60,-2.08),"cab":Vector4(-2.05,-0.5,0.4,1.95),"split":-0.50,"bed":Vector3(0.90,0.80,2.4),
		"points":{"roof":1.86,"front_top":-1.42,"cab_half":0.68,"cab_back":-0.5,"nose":-2.1}},
	"refrigerated_truck":{"own":true,"mean":0.713,"split":-1.62,"lamps":[Vector3(0.84,0.97,-3.38)],"signal":Vector3(0.97,0.99,-3.25),"cab":Vector4(-3.4,-1.62,0.75,2.42),"panel":Vector4(-1.58,3.40,0.92,3.20),
		"points":{"roof":2.38,"front_top":-3.0,"cab_half":0.95,"cab_back":-1.72,"nose":-3.46}},
	# tip = [hinge of the tipping bed, how far it goes up in degrees, hinge of its rear flap]; the nodes "bed" and "gate" are those parts of the model. tail = the right tail lamp. cloth = behind this z and above this height is canvas, never painted.
	"quarry_tipper":{"own":true,"mean":0.1348,"mean_2":0.1458,"split":-1.45,"second":Color("#6f7375"),"lamps":[Vector3(1.02,1.47,-4.10)],"signal":Vector3(1.33,1.40,-4.02),"cab":Vector4(0,0,0,0),"bed":Vector3(1.98,1.35,4.0),"tail":Vector3(0.40,1.30,3.24),"tip":[Vector3(0,1.60,3.02),48.0,Vector3(0,2.92,3.66)],
		"points":{"roof":3.02,"front_top":-3.95,"cab_half":0.85,"cab_back":-2.5,"nose":-4.3,"bumper":0.95}},
	"canvas_truck":{"own":true,"tail":Vector3(1.05,1.36,3.40),"mean":0.0899,"cloth":Vector2(-0.80,1.83),"lamps":[Vector3(0.80,1.27,-3.30)],"signal":Vector3(1.0,1.33,-2.9),"covered":true,
		"points":{"roof":2.75,"front_top":-2.05,"cab_half":0.85,"cab_back":-1.12,"nose":-3.44,"bumper":1.1}},
	# Traffic only. band = free strip under the windows of a bus for his paintings: from, to along the length, bottom, top.
	"red_cargo_truck":{"own":true,"mean":0.064},"blue_hatchback_car":{"own":true,"mean":0.0541},"1990s_family_sedan":{"own":true,"mean":0.099},"compact_suv":{"own":true,"mean":0.0279},
	"classic_indian_sedan_car":{"own":true,"mean":0.6014},"brown_suv":{"own":true,"mean":0.1532},"city_transit_bus":{"own":true,"mean":0.2072},"luxury_sleeper_bus":{"own":true,"mean":0.3402},
	"passenger_minibus":{"own":true,"mean":0.6903,"band":Vector4(-3.35,3.42,0.62,1.46),"panes":Vector2(1.46,2.36)},"retro_microvan":{"own":true,"mean":0.5508},"cargo_auto_rickshaw":{"own":true,"mean":0.208},
	"red_commuter_motorcycle":{"own":true,"mean":0.1554},"box_ambulance_truck":{"own":true,"mean":0.6204},"concrete_mixer_truck":{"own":true,"mean":0.2988},"pakistani_decorated_truck":{"own":true,"mean":0.2},
	"water_tanker":{"file":"water_tanker_truck"},
	"milk_tanker":{"file":"water_tanker_truck","second":Color("#f2f4f0")},
	"fuel_tanker":{"file":"water_tanker_truck","second":Color("#d8652a")},
	"water_tanker_truck":{"own":true,"mean":0.789,"mean_2":0.178,"lamps":[Vector3(0.50,0.81,-3.87)],"signal":Vector3(0.58,0.81,-3.84),"cab":Vector4(-3.8,-2.17,1.1,2.68),"split":-2.17,
		"points":{"roof":2.66,"front_top":-3.52,"cab_half":0.62,"cab_back":-2.26,"nose":-3.87,"stripe":-2.1}}
}
const PAINT: Shader = preload("res://scripts/truck_paint.gdshader")
static var _coats: Dictionary = {}

## The facts of a model by the name a truck uses for it.
static func real(name: String) -> Dictionary: return REAL.get(str(REAL.get(name,{}).get("file",name)),{})

static func _coat(file: String) -> ShaderMaterial:
	if not _coats.has(file):
		if _coats.size()>3: _coats.clear() # looking through the garage must not keep every truck's pictures in memory
		var m := ShaderMaterial.new(); m.shader = PAINT; m.set_shader_parameter("mean",REAL[file].mean)
		for part: Array in [["colour_map","c"],["normal_map","n"],["orm_map","orm"]]: m.set_shader_parameter(part[0],load(REAL_FOLDER+file+"_"+part[1]+".jpg"))
		m.set_shader_parameter("cloth",REAL[file].get("cloth",Vector2(1000,1000))); m.set_shader_parameter("split",REAL[file].get("split",1000.0)); m.set_shader_parameter("mean_2",REAL[file].get("mean_2",REAL[file].mean))
		_coats[file] = m
	return _coats[file]

## The same look for a vehicle of the traffic, from quarter-size pictures (NAME_t_c, NAME_t_orm) and without dents.
static var _traffic: Dictionary = {}
static func traffic_coat(file: String, art: Texture2D) -> ShaderMaterial:
	var key: Array = [file,art]
	if not _traffic.has(key):
		var m := ShaderMaterial.new(); m.shader = PAINT; var what: Dictionary = REAL[file]; m.set_shader_parameter("mean",what.mean); m.set_shader_parameter("mean_2",what.get("mean_2",what.mean)); m.set_shader_parameter("split",what.get("split",1000.0))
		m.set_shader_parameter("colour_map",load(REAL_FOLDER+file+"_t_c.jpg")); m.set_shader_parameter("orm_map",load(REAL_FOLDER+file+"_t_orm.jpg"))
		m.set_shader_parameter("has_art",art!=null); m.set_shader_parameter("art",art); m.set_shader_parameter("panel",what.get("panel",Vector4.ZERO)); m.set_shader_parameter("band",what.get("band",Vector4.ZERO)); m.set_shader_parameter("panes",what.get("panes",Vector2.ZERO))
		_traffic[key] = m
	return _traffic[key]

## Gloss, matte or metallic paint, one look of the garage.
const FINISH: Dictionary = {"plain":Vector2(0.22,0.25),"matte":Vector2(0.68,0.0),"metallic":Vector2(0.20,0.80)}
static func finish(root: Node, id: String) -> void:
	for n: Node in root.find_children("*","MeshInstance3D",true,false):
		var m: Material = (n as MeshInstance3D).material_override
		if m is ShaderMaterial and (m as ShaderMaterial).shader==PAINT: (m as ShaderMaterial).set_shader_parameter("finish",FINISH.get(id,FINISH.plain))

## Road dirt on a realistic model, 0 clean to 1.
static func dirty(root: Node, much: float, colour: Color) -> void:
	for n: Node in root.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n
		if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader==PAINT: m.set_instance_shader_parameter("dirt",Color(colour.r,colour.g,colour.b,much))

## Returns {"root","wheels":[nodes that roll],"front":[nodes that steer]}. Wheel nodes stand at
## truck size directly under root, so the springs can move them up and down in metres.
static func build(name: String, color: Color, length: float, width: float, radius: float, art: Texture2D = null) -> Dictionary:
	var file: String = str(REAL.get(name,{}).get("file",name)); var near: Node3D = (load((REAL_FOLDER if REAL.has(file) else FOLDER)+file+".glb") as PackedScene).instantiate()
	var root := Node3D.new(); root.name = "Model"
	var wheels: Array[Node3D] = []; var front: Array[Node3D] = []; var found: Array = []; var box := AABB()
	for n: Node in near.find_children("*","MeshInstance3D",true,false):
		var m: MeshInstance3D = n; var at := Transform3D.IDENTITY; var up: Node = m
		while up!=near: at = (up as Node3D).transform*at; up = up.get_parent()
		found.append([str(m.name),m.mesh,at])
		if not (str(m.name).begins_with("wheel") or str(m.name).begins_with("axle")): box = at*m.mesh.get_aabb() if box.size==Vector3.ZERO else box.merge(at*m.mesh.get_aabb())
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
			var m: MeshInstance3D = n; m.material_override = _coat(file); _coat(file).set_shader_parameter("art",art); _coat(file).set_shader_parameter("has_art",art!=null and (REAL[file].has("panel") or REAL[file].has("cab"))); _coat(file).set_shader_parameter("cab",REAL[file].get("cab",Vector4.ZERO))
			if REAL[file].has("panel"): _coat(file).set_shader_parameter("panel",REAL[file].panel)
			var rolls: bool = REAL[file].has("own") and not m.name in ["body","bed","gate"] # wheels keep their own steel
			m.set_instance_shader_parameter("paint_1",Color(color,0.0 if rolls else 1.0)); m.set_instance_shader_parameter("paint_2",Color(0,0,0,0) if rolls else REAL[name].get("second",Color(0,0,0,0)))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.name in ["body","bed","gate"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var own: bool = REAL[file].has("own"); var to := Transform3D(Basis.from_scale(size),Vector3(0,0,shift)) if own else Transform3D.IDENTITY
		var out: Dictionary = {"root":root,"wheels":wheels,"front":front,"real":true,"covered":REAL[file].has("covered"),"lamps":REAL[file].get("lamps",[]).map(func(at: Vector3) -> Vector3: return to*at),"signal":to*(REAL[file].get("signal",Vector3.ZERO) as Vector3)}
		if REAL[file].has("bed"): var b: Vector3 = REAL[file].bed; out.bed = Vector3(b.x*size.y,b.y*size.z+shift,b.z*size.z)
		if REAL[file].has("tip"): out.tip = {"node":root.get_node("bed"),"hinge":to*(REAL[file].tip[0] as Vector3),"most":deg_to_rad(float(REAL[file].tip[1])),"gate":root.get_node("gate"),"gate_hinge":to*(REAL[file].tip[2] as Vector3)}
		if REAL[file].has("tail"): out.tail = to*(REAL[file].tail as Vector3)
		var near_points: Dictionary = {}; var given: Dictionary = REAL[file].get("points",{})
		for p: String in given: near_points[p] = float(given[p])*(size.y if p in ["roof","bumper","visor_y"] else size.x if p=="cab_half" else size.z)+(0.0 if p in ["roof","bumper","visor_y","cab_half"] else shift)
		root.set_meta("points",near_points)
		return out
	VehiclePaint.apply(root,color,Color(0,0,0,0),art)
	return {"root":root,"wheels":wheels,"front":front}
