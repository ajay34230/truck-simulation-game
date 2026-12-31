class_name TunnelPortal
extends RefCounted
## What one sees of a tunnel from outside: a hill over it and a concrete front with the opening.
## Belongs to the far land (LandView), so it stands there as long as its region is loaded.
## The board with the name is in mountain_world.gd (_add_gate), the inside in tunnel_tube.gd.

const Tunnel = preload("res://scripts/tunnel_shape.gd")
const SIGN_Y: float = 9.6
const TOP: float = 12.2
const WIDE: float = 16.0 # half width of the concrete front
const XS: Array[float] = [-104.0,-82.0,-62.0,-46.0,-30.0,-16.0,0.0,16.0,30.0,46.0,62.0,82.0,104.0,126.0]
const ZS: Array[float] = [0.0,14.0,30.0,50.0,72.0,96.0,122.0,150.0,180.0,212.0,246.0,282.0,312.0]
const RISE: Array[Vector2] = [Vector2(0,11.6),Vector2(40,20),Vector2(110,33),Vector2(200,30),Vector2(270,14),Vector2(320,0)]

static func build(view: LandView, road: Dictionary) -> void:
	var line: PackedVector3Array = view.map.line(int(road.id)); var first: int = int(float(road.portal)/5.0)
	var place: Transform3D = Tunnel.at(line[first],line[first]-line[first-1])
	var tall: float = clampf(0.7+0.5*float(view.region.get("roughness",1.0)),0.8,1.4)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray()
	var grid: Array = []
	for z: float in ZS:
		var row: Array[Vector3] = []
		for x: float in XS: row.append(_top(view.land,place,x,z,tall))
		grid.append(row)
	for j in ZS.size()-1:
		for i in XS.size()-1:
			var a: Vector3 = grid[j][i]; var b: Vector3 = grid[j][i+1]; var c: Vector3 = grid[j+1][i]; var d: Vector3 = grid[j+1][i+1]
			_tri(v,n,col,view,a,c,b); _tri(v,n,col,view,b,c,d)
	# The cut in front, beside the concrete.
	for i in XS.size()-1:
		if absf(XS[i]+XS[i+1])*0.5<WIDE: continue
		var a: Vector3 = grid[0][i]; var b: Vector3 = grid[0][i+1]
		var a0 := Vector3(a.x,minf(a.y,view.land.natural(a.x,a.z))-5.0,a.z); var b0 := Vector3(b.x,minf(b.y,view.land.natural(b.x,b.z))-5.0,b.z)
		for t: Array in [[a0,a,b],[a0,b,b0]]:
			for p: Vector3 in t: v.append(p); n.append(place.basis.z); col.append(Color(view.region.rock)*0.95)
	view._shape(view._mesh(v,n,col),"TunnelHill",view)
	_plant(view,v,n)
	_front(view,place)

static func _top(land: RegionLand, place: Transform3D, x: float, z: float, tall: float) -> Vector3:
	var near: float = 1.0e9; var along: int = 0; var points: PackedVector3Array = Tunnel.points()
	for i in range(0,70,2):
		var d: float = Vector2(points[i].x-x,points[i].z+z).length()
		if d<near: near = d; along = i
	var u: float = float(along)*Tunnel.STEP; var rise: float = 0.0
	for k in RISE.size()-1:
		if u>=RISE[k].x and u<=RISE[k+1].x: rise = lerpf(RISE[k].y,RISE[k+1].y,smoothstep(RISE[k].x,RISE[k+1].x,u))
	if u>20.0: rise = maxf(rise*tall,minf(rise,11.6))
	var at: Vector3 = place*Vector3(x,0.0,-z); var ground: float = land.natural(at.x,at.z)
	if near>80.0 or u>310.0: at.y = ground-4.0
	else: at.y = maxf(ground+0.3,at.y+rise*(1.0-smoothstep(15.0,80.0,near)))
	return at

static func _tri(v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray, view: LandView, a: Vector3, b: Vector3, c: Vector3) -> void:
	var up: Vector3 = (b-a).cross(c-a).normalized()
	if up.y<0.0: up = -up
	var shade: Color = view._color((a.y+b.y+c.y)/3.0,sqrt(maxf(0.0,1.0-up.y*up.y))/maxf(0.2,up.y),(a.x+b.x+c.x)/3.0,(a.z+b.z+c.z)/3.0); shade.a = 1.0
	for p: Vector3 in [a,b,c]: v.append(p); n.append(up); col.append(shade)

static func _plant(view: LandView, v: PackedVector3Array, n: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = int(view.region.id)*977+v.size()
	var kind: Array = LandView.PLANTS[int(view.region.id)][0]; var list: Array[Transform3D] = []
	for k in 46:
		var t: int = rng.randi_range(0,v.size()/3-1)*3
		if n[t].y<0.72: continue
		var a: float = rng.randf(); var b: float = rng.randf()*(1.0-a)
		list.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.8,1.4)),v[t]*(1.0-a-b)+v[t+1]*a+v[t+2]*b+Vector3.DOWN*0.4))
	if list.is_empty(): return
	var part: Array = SceneKit.parts("nature/"+str(kind[0]))[0]
	var batch := MultiMesh.new(); batch.transform_format = MultiMesh.TRANSFORM_3D; batch.mesh = part[0]; batch.instance_count = list.size()
	for i in list.size(): batch.set_instance_transform(i,list[i]*Transform3D(part[1]))
	var item := MultiMeshInstance3D.new(); item.name = "TunnelTrees"; item.multimesh = batch; item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.visibility_range_end = 480.0; view.add_child(item)

## The opening has the shape of the tube behind it.
static func arch(half: float) -> Array[Vector2]:
	return [Vector2(-half,-0.3),Vector2(-half,4.9),Vector2(-half*0.56,Tunnel.HEIGHT),Vector2(half*0.56,Tunnel.HEIGHT),Vector2(half,4.9),Vector2(half,-0.3)]

static func _front(view: LandView, place: Transform3D) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color) -> void:
		var up: Vector3 = (place.basis*(b-a).cross(c-a)).normalized()
		for p: Vector3 in [a,b,c,b,d,c]: v.append(place*p); n.append(up); col.append(paint)
	var grey := Color("#b4b1a8"); var z: float = 0.5; var hole: Array[Vector2] = arch(Tunnel.HALF+Tunnel.WALL)
	for side: float in [-1.0,1.0]:
		var inner: float = side*(Tunnel.HALF+Tunnel.WALL)
		quad.call(Vector3(side*WIDE,TOP,z),Vector3(inner,TOP,z),Vector3(side*WIDE,-5.0,z),Vector3(inner,-5.0,z),grey)
		quad.call(Vector3(side*WIDE,TOP,z),Vector3(side*WIDE,-5.0,z),Vector3(side*WIDE,TOP,-4.0),Vector3(side*WIDE,-5.0,-4.0),grey.darkened(0.2))
	for k in range(1,4):
		quad.call(Vector3(hole[k].x,TOP,z),Vector3(hole[k+1].x,TOP,z),Vector3(hole[k].x,hole[k].y,z),Vector3(hole[k+1].x,hole[k+1].y,z),grey)
	for k in 5: # the edge of the opening, black and yellow at the sides
		quad.call(Vector3(hole[k].x,hole[k].y,z),Vector3(hole[k+1].x,hole[k+1].y,z),Vector3(hole[k].x,hole[k].y,-1.0),Vector3(hole[k+1].x,hole[k+1].y,-1.0),Color("#d9a93c") if k in [0,4] else grey.darkened(0.35))
	quad.call(Vector3(-WIDE-0.6,TOP,z+0.5),Vector3(WIDE+0.6,TOP,z+0.5),Vector3(-WIDE-0.6,TOP-0.9,z+0.5),Vector3(WIDE+0.6,TOP-0.9,z+0.5),grey.lightened(0.15))
	quad.call(Vector3(-WIDE-0.6,TOP,-4.0),Vector3(WIDE+0.6,TOP,-4.0),Vector3(-WIDE-0.6,TOP,z+0.5),Vector3(WIDE+0.6,TOP,z+0.5),grey.lightened(0.05))
	quad.call(Vector3(-8.6,SIGN_Y+1.05,z+0.15),Vector3(8.6,SIGN_Y+1.05,z+0.15),Vector3(-8.6,SIGN_Y-1.05,z+0.15),Vector3(8.6,SIGN_Y-1.05,z+0.15),Color("#1f5fa8"))
	view._shape(view._mesh(v,n,col),"TunnelFront",view)
