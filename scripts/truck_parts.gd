class_name TruckParts
extends RefCounted
## Shows upgrades and bought looks on the outside of a truck. The physics never looks at it.
## Every truck has named attachment points in metres of its own drawing (front is -z, ground is 0).
## POINTS can give any of them by hand for a model file; whatever is left out is measured. A new truck
## model needs only a line there. The parts: assets/truck_parts, described in docs/SERVICE_CENTRES.md.
const FOLDER: String = "res://assets/truck_parts/"
## roof = height of the cab roof, front_top = z of its front edge, cab_half = half its width,
## cab_back = z behind the cab, nose = z of the front, bumper = height of the bumper's middle,
## chassis = height of the frame, tank = z of the side tank's middle, stack_x = side of the exhausts.
const POINTS: Dictionary = {"8/semi_truck_tractor":{"roof":3.02,"front_top":-1.35,"cab_half":1.0,"cab_back":1.72,"nose":-3.93,"bumper":0.62,"chassis":0.74,"tank":0.55,"stack_x":1.27}}
## What each upgrade level adds: [part, level it appears at].
const SHOWN: Dictionary = {
	"engine":[["exhaust_right",1],["exhaust_left",3]], "brakes":[["discs",1]], "tyres":[["road_tyres",1],["mud_tyres",3]],
	"suspension":[["springs_front",1],["springs_rear",3]], "fuel":[["tank_left",1],["tank_right",3]],
	"durability":[["steel_bumper",1],["guard_bars",3]], "cargo_capacity":[["side_rails",1],["second_rails",3]]
}
const RIMS: Dictionary = {"plain":["rim_star","rim_steel"],"star":["rim_star","chrome"],"spoke":["rim_spoke","chrome"],"gold":["rim_spoke","gold"],"black":["rim_spoke","gloss_black"]}
## name -> [colour, metallic, roughness]
const PAINT: Dictionary = {
	"chrome":["#e4e8ec",0.75,0.18],"steel":["#9ea5ab",0.45,0.40],"rim_steel":["#aab0b4",0.30,0.50],"dark":["#1b1e21",0.1,0.6],"gloss_black":["#15171a",0.35,0.22],
	"gold":["#d9a53a",0.65,0.25],"red":["#c21f1a",0.05,0.45],"blue":["#1478d4",0.05,0.45],"lens":["#fff6d8",0.0,0.2],"flap_red":["#a81f1c",0.0,0.8],"flap_black":["#202326",0.0,0.9]
}
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}
static var _measured: Dictionary = {}

## Names of the parts an upgrade level shows.
static func shown(component: String, level: int) -> Array:
	return SHOWN.get(component,[]).filter(func(p: Array) -> bool: return level>=int(p[1])).map(func(p: Array) -> String: return str(p[0]))

static func material(name: String) -> StandardMaterial3D:
	if not _materials.has(name):
		var m := StandardMaterial3D.new(); var p: Array = PAINT[name]
		m.albedo_color = Color(str(p[0])); m.metallic = float(p[1]); m.roughness = float(p[2])
		if name=="lens": m.emission_enabled = true; m.emission = Color("#fff0c2"); m.emission_energy_multiplier = 0.35
		_materials[name] = m
	return _materials[name]

static func _mesh(file: String) -> Mesh:
	if not _meshes.has(file):
		var scene: Node = (load(FOLDER+file+".glb") as PackedScene).instantiate()
		_meshes[file] = (scene if scene is MeshInstance3D else scene.find_children("*","MeshInstance3D",true,false)[0]).mesh; scene.free()
	return _meshes[file]

## One part. paint replaces the material of every surface; without it each surface keeps its own kind.
static func _put(parent: Node3D, name: String, file: String, at: Vector3, size: Vector3, turn: Vector3 = Vector3.ZERO, paint: String = "") -> MeshInstance3D:
	var item := MeshInstance3D.new(); item.name = name; item.mesh = _mesh(file)
	item.transform = Transform3D(Basis.from_euler(turn)*Basis.from_scale(size),at)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in item.mesh.get_surface_count():
		var own: Material = item.mesh.surface_get_material(i); var kind: String = paint if not paint.is_empty() else str(own.resource_name if own!=null else "")
		if PAINT.has(kind): item.set_surface_override_material(i,material(kind))
	parent.add_child(item)
	return item

static func _bar(parent: Node3D, name: String, from: Vector3, to: Vector3, thick: float, paint: String) -> void:
	var item := MeshInstance3D.new(); item.name = name; var tube := CylinderMesh.new(); tube.top_radius = thick*0.5; tube.bottom_radius = thick*0.5; tube.height = from.distance_to(to); tube.radial_segments = 8; tube.rings = 0
	item.mesh = tube; item.material_override = material(paint); item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up: Vector3 = (to-from).normalized(); var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z)<0.9 else Vector3.RIGHT).normalized()
	item.transform = Transform3D(Basis(side,up,side.cross(up)),(from+to)*0.5); parent.add_child(item)

static func _sheet(parent: Node3D, name: String, at: Vector3, size: Vector3, paint: String) -> void:
	var item := MeshInstance3D.new(); item.name = name; var box := BoxMesh.new(); box.size = size; item.mesh = box; item.position = at
	item.material_override = material(paint); item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(item)

## The attachment points of a truck as it is drawn now.
static func points(truck: Node3D, visual: Node3D) -> Dictionary:
	var spec: Dictionary = truck._spec; var length: float = spec.length; var width: float = spec.width; var radius: float = spec.wheel
	var file: String = Fleet.model(int(truck.model_id),str(truck.body)); var key: String = "%d/%s"%[truck.model_id,file]
	if _measured.has(key): return _measured[key]
	var out: Dictionary = {}
	if not file.is_empty():
		var top: float = 0.0; var spots: PackedVector3Array = []
		for m: Node in visual.get_node("Model").get_children():
			if not m is MeshInstance3D: continue
			for s in (m as MeshInstance3D).mesh.get_surface_count():
				for v: Vector3 in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: spots.append(m.transform*v)
		var cab: float = -length*0.5+length*0.24
		for v: Vector3 in spots: if v.z<cab: top = maxf(top,v.y)
		var front: float = 0.0; var half: float = 0.0
		for v: Vector3 in spots:
			if v.z<cab and v.y>top-0.16: front = minf(front,v.z); half = maxf(half,absf(v.x))
		out = {"roof":top,"front_top":front,"cab_half":half,"cab_back":-length*0.5+length*0.29,"nose":-length*0.5-0.02,"bumper":radius*1.15}
	out.merge({"chassis":radius*1.35,"tank":lerpf(out.cab_back,length*0.5-radius*2.2,0.42),"stack_x":width*0.5+0.03})
	out.merge(POINTS.get(key,{}),true)
	if visual.has_node("Model"): out.merge(visual.get_node("Model").get_meta("points",{}),true)
	_measured[key] = out
	return out

## Puts everything on that belongs to truck.upgrades. Called at the end of drawing a truck.
static func fit(truck: Node3D, visual: Node3D, pivots: Array[Node3D]) -> void:
	var spec: Dictionary = truck._spec; var width: float = spec.width; var length: float = spec.length; var radius: float = spec.wheel
	var look: Dictionary = truck.upgrades.get("look",{}) if truck.upgrades.get("look",{}) is Dictionary else {}
	var level := func(c: String) -> int: return clampi(roundi(float(truck.upgrades.get(c,0))),0,5)
	var parts: Array = []
	for c: String in SHOWN: parts.append_array(shown(c,level.call(c)))
	var art: Texture2D = Fleet.art(str(look.get("art","plain")))
	if parts.is_empty() and look.is_empty(): return
	var p: Dictionary = points(truck,visual); var size: float = [0.8,0.95,1.1][int(truck.frame)]
	var root := Node3D.new(); root.name = "Parts"; visual.add_child(root)
	_wheels(pivots,radius,float(spec.tyre_width),width,parts,str(look.get("wheels","plain")),level.call("tyres"),level.call("brakes"))
	for side: float in [-1.0,1.0]:
		if parts.has("exhaust_right" if side>0.0 else "exhaust_left"):
			var low: float = p.chassis+0.12; var tall: float = float(p.roof)-low+0.30+0.05*float(level.call("engine"))
			_put(root,"Exhaust",("exhaust"),Vector3(side*(float(p.stack_x)+0.04),low,float(p.cab_back)+0.10),Vector3(2.7*size,tall,2.7*size),Vector3(0,PI if side<0.0 else 0.0,0))
		if parts.has("tank_left" if side<0.0 else "tank_right"):
			var long: float = clampf(length*(0.15+0.012*float(level.call("fuel"))),0.6,1.5)
			_put(root,"SideTank","side_tank",Vector3(side*(width*0.5-0.20*size),p.chassis-0.10,p.tank),Vector3(1.5*size,1.5*size,long))
			for end: float in [-0.485,0.485]: _bar(root,"TankEnd",Vector3(side*(width*0.5-0.20*size),p.chassis-0.10,p.tank+long*end),Vector3(side*(width*0.5-0.20*size),p.chassis-0.10,p.tank+long*end*1.03),0.455*size,"steel")
		if parts.has("side_rails"):
			var y: float = float(p.chassis)-0.02; var a: float = float(p.tank)+0.15; var b: float = length*0.5-radius*2.1
			for k in 2 if parts.has("second_rails") else 1:
				_bar(root,"SideRail",Vector3(side*(width*0.5+0.01),y-0.16*float(k),a+0.55),Vector3(side*(width*0.5+0.01),y-0.16*float(k),maxf(b,a+0.9)),0.07,"steel")
		if str(look.get("flaps","plain"))!="plain":
			_sheet(root,"MudFlap",Vector3(side*(width*0.5-float(spec.tyre_width)*0.7),radius*0.72,length*0.5-0.06),Vector3(float(spec.tyre_width)*1.25,radius*0.95,0.03),"flap_"+str(look.flaps))
	if parts.has("springs_front"): _springs(root,pivots,radius,width,parts.has("springs_rear"),length)
	if parts.has("steel_bumper"):
		_put(root,"SteelBumper","bumper",Vector3(0,p.bumper,float(p.nose)-0.05),Vector3(width*1.08,1.5*size,1.6*size))
		if parts.has("guard_bars"):
			var z: float = float(p.nose)-0.24; var y0: float = float(p.bumper)-0.05; var y1: float = float(p.bumper)+0.62*size; var w: float = width*0.30
			_bar(root,"GuardBar",Vector3(-w,y1,z),Vector3(w,y1,z),0.075,"chrome"); _bar(root,"GuardBar",Vector3(-w,(y0+y1)*0.5,z),Vector3(w,(y0+y1)*0.5,z),0.055,"chrome")
			for x: float in [-w,w]: _bar(root,"GuardBar",Vector3(x,y0,z),Vector3(x,y1,z),0.075,"chrome")
	var roof: float = p.roof; var top: float = p.front_top
	if str(look.get("visor","plain"))!="plain":
		_put(root,"SunVisor","visor",Vector3(0,p.get("visor_y",roof-0.10),float(p.get("visor_z",top))-0.02),Vector3(float(p.cab_half)*1.9,1.15,0.75),Vector3.ZERO,"chrome" if look.visor=="chrome" else "gloss_black")
	var lamps: int = {"two":2,"four":4}.get(str(look.get("roof","plain")),0)
	for i in lamps:
		var x: float = (float(i)-float(lamps-1)*0.5)*float(p.cab_half)*(0.42 if lamps==4 else 1.0)
		_put(root,"RoofLamp","spot_lamp",Vector3(x,roof+0.13*size,top+0.22),Vector3.ONE*0.23*size)
	if art!=null: _crown(root,art,Vector3(0,roof+(0.10 if lamps==0 else 0.42)*size,top+(0.10 if lamps==0 else 0.52)),float(p.cab_half)*1.9,0.42*size)
	var horns: int = {"deep":1,"tune":2}.get(str(look.get("horn","plain")),0)
	for i in horns:
		var x: float = 0.0 if horns==1 else (float(i)-0.5)*float(p.cab_half)*0.75
		_put(root,"AirHorn","air_horn",Vector3(x,roof+0.10*size,top+0.95),Vector3(0.20,0.20,0.52+0.12*float(i))*size,Vector3.ZERO,"chrome")

## The painted board over the windscreen, higher in the middle, with the owner's picture on both faces and a gold foot.
static func _crown(root: Node3D, art: Texture2D, at: Vector3, wide: float, tall: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: float in [-1.0,1.0]:
		st.set_normal(Vector3(0,0,face))
		for k in 12:
			var u0: float = float(k)/12.0; var u1: float = float(k+1)/12.0; var h: Callable = func(u: float) -> float: return tall*(0.62+0.38*sin(u*PI))
			var p: Array[Vector3] = [Vector3((u0-0.5)*wide,0,face*0.025),Vector3((u0-0.5)*wide,h.call(u0),face*0.025),Vector3((u1-0.5)*wide,0,face*0.025),Vector3((u1-0.5)*wide,h.call(u1),face*0.025)]
			for q: int in ([0,1,2,2,1,3] if face<0.0 else [0,2,1,1,2,3]):
				var x: float = p[q].x/wide; var y: float = p[q].y/tall; st.set_uv(Vector2(0.5+face*x*0.96,lerpf(0.36,0.12,y))); st.add_vertex(p[q])
	var item := MeshInstance3D.new(); item.name = "CrownBoard"; item.mesh = st.commit(); item.position = at-Vector3.UP*tall*0.35; item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.albedo_texture = art; m.roughness = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.texture_repeat = false; item.material_override = m; root.add_child(item)
	_bar(root,"CrownFoot",item.position+Vector3(-wide*0.5,0,0),item.position+Vector3(wide*0.5,0,0),0.05,"gold")

## New tyres, rims and the brake discs behind them. pivot = what rolls; a pivot in the middle carries a whole axle.
static func _wheels(pivots: Array[Node3D], radius: float, tyre_width: float, width: float, parts: Array, rim: String, tyres: int, brakes: int) -> void:
	if not parts.has("road_tyres") and not parts.has("discs") and rim=="plain": return
	var file: String = "tyre_mud" if parts.has("mud_tyres") else "tyre_road"; var wide: float = tyre_width*(1.0+0.05*float(tyres))
	var kind: Array = RIMS.get(rim,RIMS.plain)
	for pivot: Node3D in pivots:
		var holder: Node3D = pivot.get_parent() if absf(pivot.position.x)<0.05 and pivot.get_parent()!=null and not pivot.get_parent().name in ["TruckVisual","Model"] else pivot
		var x: float = holder.position.x
		for old: Node in pivot.get_children(): pivot.remove_child(old); old.queue_free()
		for side: float in ([signf(x)] if absf(x)>0.2 else [-1.0,1.0]):
			var hub := Node3D.new(); hub.name = "Wheel"; hub.rotation.y = 0.0 if side>0.0 else PI
			hub.position.x = 0.0 if absf(x)>0.2 else side*(width*0.5-wide*0.5+0.15); pivot.add_child(hub)
			_put(hub,"Tyre",file,Vector3.ZERO,Vector3(wide*0.5/0.40,radius,radius))
			var flat: bool = str(kind[0])=="rim_spoke"
			_put(hub,"Rim",str(kind[0]),Vector3(wide*0.32 if flat else 0.0,0,0),Vector3(wide*0.42/0.40 if not flat else radius,radius,radius),Vector3.ZERO,str(kind[1]))
			if brakes>0:
				var big: float = radius*(0.78+0.05*float(brakes))
				_put(hub,"BrakeDisc","brake_disc",Vector3(-wide*0.02,0,0),Vector3(radius*0.55,big,big))
			elif flat: _sheet(hub,"HubBack",Vector3(-wide*0.1,0,0),Vector3(0.02,radius*0.7,radius*0.7),"dark")

static func _springs(root: Node3D, pivots: Array[Node3D], radius: float, width: float, rear: bool, length: float) -> void:
	var axles: Array[float] = []
	for pivot: Node3D in pivots:
		var z: float = pivot.position.z if absf(pivot.position.z)>0.05 else (pivot.get_parent() as Node3D).position.z
		if not axles.any(func(a: float) -> bool: return absf(a-z)<0.3): axles.append(z)
	axles.sort()
	for i in axles.size():
		if i>0 and not rear: continue
		for side: float in [-1.0,1.0]:
			_put(root,"Spring","coil_spring",Vector3(side*(width*0.5-0.24),radius*0.80,axles[i]+(radius+0.16 if i==0 else -radius-0.16)),Vector3(0.62,radius*1.35,0.62)*Vector3(1,1,1),Vector3(0,0,side*0.10))
