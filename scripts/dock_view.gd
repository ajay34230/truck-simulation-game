class_name DockView
extends Node3D
## The place where a mission loads or unloads, seen from the truck: the zone in the yard, two
## workers, their goods and, for tank trucks, the hose. It only shows what dock.gd counts.
const Kit = preload("res://scripts/scene_kit.gd")
const CargoBody = preload("res://scripts/cargo_body.gd")
const HOSE: int = 14 # pieces of the hose
const STACK: int = 12 # goods shown waiting in the yard
const BY_TANK: Dictionary = {"Fuel":Color("#2a2d30"),"Milk":Color("#e8e6dc"),"Drinking water":Color("#2f7fc4")}

var side: float = 1.0
var edge: float = 4.0 # where the paving ends
var loading: bool = true
var tank: bool = false
var workers: Array = [] # [node, AnimationPlayer, item in hand, start of its walk 0..1]
var _stack: MultiMeshInstance3D
var _hose: MultiMeshInstance3D
var _forklift: Node3D
var _clock: float = 0.0

## road = the road's world, spot = a stop of missions.gd. goods = its cargo.
func setup(road: Node, spot: Dictionary, is_load: bool, goods: String, is_tank: bool) -> void:
	name = "DeliveryCheckpoint"; loading = is_load; tank = is_tank; side = float(spot.side)
	var p: Dictionary = road.pose(clampf(float(spot.s),0.0,float(road.total_length)))
	position = p.position; edge = float(p.width)*0.5
	var ahead: Vector3 = p.forward; var flat := Vector3(ahead.x,0,ahead.z).normalized()
	basis = Basis(flat.cross(Vector3.UP),Vector3.UP,-flat)
	# The zone lies on the ground of the yard, wherever that is.
	var pad := PlaneMesh.new(); pad.size = Vector2(4.6,15.0)
	var paint := StandardMaterial3D.new(); paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.20,0.86,0.53,0.50) if loading else Color(0.97,0.69,0.20,0.58)
	var zone := MeshInstance3D.new(); zone.name = "Zone"; zone.mesh = pad; zone.material_override = paint; zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.position = Vector3(side*(edge+2.5),0.12,0); add_child(zone)
	var file: String = str((CargoBody.GOODS.get(goods,["cardboard_box_large"]) as Array)[0]); if file.ends_with("heap") or file in ["log_large","timber_stack"]: file = "wooden_box" if file!="timber_stack" else "timber_stack"
	if not tank and (str(spot.kind).ends_with("_store") and spot.kind!="village_store" or spot.kind in ["factory","sawmill","feed_mill"]): _add_forklift()
	if not tank: _add_stack(file)
	else: _add_hose(BY_TANK.get(goods,Color("#2a2d30")))
	var who: Array = ["worker_orange","worker_blue_shirt"] if loading else (["farmer","man_white_polo"] if spot.kind in ["farm","house","dairy","village_store"] else ["mechanic_navy","worker_blue_shirt"])
	for n in 2: _add_worker(str(who[n]),float(n)*0.5,file if not tank else "")
	step(null,0.0,null)

func _add_worker(file: String, phase: float, item: String) -> void:
	var node: Node3D = (load("res://assets/models/people/%s.glb"%file) as PackedScene).instantiate(); add_child(node)
	var player: AnimationPlayer = node.find_children("*","AnimationPlayer",true,false)[0] if not node.find_children("*","AnimationPlayer",true,false).is_empty() else null
	if player!=null:
		for a: String in ["idle","walk","push"]:
			if player.has_animation(a): player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for m: Node in node.find_children("*","MeshInstance3D",true,false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hold: Node3D = null
	if item!="":
		var part: Array = Kit.parts(CargoBody.file_of(item))[0]; var m := MeshInstance3D.new(); m.mesh = part[0]
		var box: AABB = (part[1] as Transform3D)*(part[0] as Mesh).get_aabb(); var size: float = minf(1.0,0.62/maxf(0.1,maxf(box.size.x,box.size.z)))
		m.transform = Transform3D(Basis.from_scale(Vector3.ONE*size),Vector3(-(box.position.x+box.size.x*0.5)*size,0,-(box.position.z+box.size.z*0.5)*size))*(part[1] as Transform3D)
		hold = Node3D.new(); hold.position = Vector3(0,0.92,0.42); hold.add_child(m); node.add_child(hold); hold.visible = false
	workers.append([node,player,hold,phase])

## Big warehouses have a forklift that shuttles beside the goods.
func _add_forklift() -> void:
	_forklift = (load("res://assets/vehicles/forklift.glb") as PackedScene).instantiate(); _forklift.name = "Forklift"; add_child(_forklift)
	for part: Array in Kit.parts("cargo/pallet_with_boxes"):
		var m := MeshInstance3D.new(); m.mesh = part[0]; m.transform = Transform3D(Basis.IDENTITY,Vector3(0,0.12,-1.25))*(part[1] as Transform3D); _forklift.add_child(m)
	for m: Node in _forklift.find_children("*","MeshInstance3D",true,false): (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (m as MeshInstance3D).visibility_range_end = 90.0
	_forklift.position = Vector3(side*(edge+5.5),0,7.4)

func _add_stack(file: String) -> void:
	var part: Array = Kit.parts(CargoBody.file_of(file))[0]; var turn: Transform3D = part[1]
	var box: AABB = turn*(part[0] as Mesh).get_aabb()
	var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = CargoBody.light(part[0],500) if file.begins_with("real:") else part[0]; many.instance_count = STACK
	for i in STACK:
		var at := Vector3(side*(edge+5.2)+float(i%2)*side*(box.size.x+0.05),float(i/6)*box.size.y,-2.6+float((i/2)%3)*(box.size.z+0.08))
		many.set_instance_transform(i,Transform3D(Basis.IDENTITY,at-Vector3(box.position.x+box.size.x*0.5,box.position.y,box.position.z+box.size.z*0.5))*turn)
	_stack = MultiMeshInstance3D.new(); _stack.name = "Stack"; _stack.multimesh = many; _stack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_stack)

func _add_hose(color: Color) -> void:
	var pipe := CylinderMesh.new(); pipe.top_radius = 0.055; pipe.bottom_radius = 0.055; pipe.height = 1.0; pipe.radial_segments = 6; pipe.rings = 1
	var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = pipe; many.instance_count = HOSE
	var paint := StandardMaterial3D.new(); paint.albedo_color = color; paint.roughness = 0.7
	_hose = MultiMeshInstance3D.new(); _hose.name = "Hose"; _hose.multimesh = many; _hose.material_override = paint; _hose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _hose.visible = false; add_child(_hose)

## Where the goods stand and where the ground connection of the hose is.
func _front(z: float) -> Vector3: return Vector3(side*(edge+4.9),0.0,z)

## The back of the truck in this node's own metres.
func _tail(truck: Node3D, out: float, height: float) -> Vector3:
	return to_local(truck.behind(out,height) if truck.has_method("behind") else truck.to_global(Vector3(0,height,float(truck.get_vehicle_length())*0.5+out)))

## Called every frame. dock = the running job, or null while nobody works.
func step(dock: DeliveryDock, delta: float, truck: Node3D) -> void:
	_clock += delta
	var busy: bool = dock!=null and dock.kind in ["load","unload"] and truck!=null
	var share: float = dock.share() if busy else 0.0
	if _forklift!=null:
		var gone: float = (0.5-0.5*cos(_clock*0.7))*3.6 if busy else 0.0; var rolled: float = _forklift.position.z-(7.4-gone)
		_forklift.position.z = 7.4-gone
		for w: Node in _forklift.get_children(): if str(w.name).begins_with("wheel") or str(w.name).begins_with("axle"): (w as Node3D).rotate_x(-rolled/0.28)
	if _stack!=null: _stack.multimesh.visible_instance_count = clampi(roundi(float(STACK)*(1.0-share if loading else share)),0,STACK)
	if not busy:
		if _hose!=null: _hose.visible = false
		for i in workers.size():
			var w: Array = workers[i]; var looking: bool = i==0 and dock!=null and dock.kind=="inspect" and truck!=null
			var to: Vector3 = _tail(truck,0.9,0.0) if looking else _front(1.2+float(i)*1.4)
			_stand(w,to,"idle",_tail(truck,-1.0,0.0) if looking else Vector3(0,0,to.z))
			if w[2]!=null: w[2].visible = false
		return
	if tank: _pump(share,truck); return
	for w: Array in workers:
		# There and back once in 5 s: with goods one way, with empty hands the other.
		var t: float = fposmod(_clock/5.0+float(w[3]),1.0); var out: bool = t<0.5; var k: float = t*2.0 if out else 2.0-t*2.0
		var a: Vector3 = _front(-1.8); var c: Vector3 = _tail(truck,0.7,0.0); c.y = 0.0
		var b := Vector3(a.x,0.0,c.z); var long: float = a.distance_to(b); var all: float = maxf(0.1,long+b.distance_to(c))
		var gone: float = k*all; var at: Vector3 = a.lerp(b,gone/maxf(0.01,long)) if gone<long else b.lerp(c,(gone-long)/maxf(0.01,all-long))
		var goal: Vector3 = (b if gone<long else c) if out else (b if gone>long else a)
		_stand(w,at,"walk",goal if goal.distance_to(at)>0.05 else c)
		if w[2]!=null: w[2].visible = out==loading

func _pump(share: float, truck: Node3D) -> void:
	# The hose is carried to the truck, liquid runs, and the hose goes back.
	var reach: float = clampf(minf(share/0.14,(1.0-share)/0.12),0.0,1.0)
	var from: Vector3 = _front(0.6)+Vector3(0,0.7,0); var valve: Vector3 = _tail(truck,0.12,0.85); var end: Vector3 = from.lerp(valve,reach)
	var low: Vector3 = (from+end)*0.5; low.y = 0.08
	_hose.visible = reach>0.02
	var last: Vector3 = from
	for i in HOSE:
		var t: float = float(i+1)/float(HOSE); var next: Vector3 = from.lerp(low,t).lerp(low.lerp(end,t),t)
		if reach>=1.0: next.y += 0.012*sin(_clock*9.0-float(i)*1.1) # liquid running
		var along: Vector3 = next-last; var size: float = maxf(0.001,along.length()); var up: Vector3 = along/size
		var x: Vector3 = up.cross(Vector3.RIGHT if absf(up.x)<0.9 else Vector3.BACK).normalized()
		_hose.multimesh.set_instance_transform(i,Transform3D(Basis(x,up*size*1.04,x.cross(up)),(next+last)*0.5)); last = next
	var beside: Vector3 = _tail(truck,0.55,0.0); beside.y = 0.0; var home: Vector3 = _front(0.6)
	var at: Vector3 = home.lerp(beside,reach)
	_stand(workers[0],at,"walk" if reach<1.0 else "push",_tail(truck,-1.0,0.0) if share<0.5 or reach>=1.0 else home)
	_stand(workers[1],_front(2.2),"idle",_tail(truck,-1.0,0.0))

func _stand(w: Array, at: Vector3, what: String, look: Vector3) -> void:
	var node: Node3D = w[0]; at.y = 0.0; node.position = at
	var way := Vector3(look.x-at.x,0,look.z-at.z)
	if way.length_squared()>0.01: node.rotation.y = atan2(way.x,way.z)
	var player: AnimationPlayer = w[1]
	if player!=null and player.has_animation(what) and player.current_animation!=what: player.play(what,0.2)
