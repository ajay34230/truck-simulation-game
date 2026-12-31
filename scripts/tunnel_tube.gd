class_name TunnelTube
extends Node3D
## The inside of a tunnel between two regions: walls, road, lamps and a steel gate at each end.
## It belongs to no region. When the region round the truck changes, the whole tube is moved
## along with the truck, so nothing inside looks different from one picture to the next.
## Own axes as in tunnel_shape.gd; end 0 is the mouth at metre 0, end 1 the one at the other side.

const Tunnel = preload("res://scripts/tunnel_shape.gd")
const PIECE: int = 10 # stations in one piece, 50 m
const LAMP: int = 4 # stations between two lamps
const SHOWN: float = 270.0 # pieces further away are behind a bend

var pieces: Array[MeshInstance3D] = []
var gates: Array[Node3D] = []
var open: Array[float] = [0.0,0.0] # 1 = up, out of the way
var _material: StandardMaterial3D
var _next: int = 0

func _init() -> void:
	name = "TunnelTube"
	_material = StandardMaterial3D.new(); _material.vertex_color_use_as_albedo = true; _material.vertex_color_is_srgb = true
	# Its lamps are painted into the colours, so it costs no light and looks the same at any hour.
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for end in 2: _make_gate(end)

func total() -> int: return (Tunnel.points().size()-1)/PIECE
func complete() -> bool: return _next>=total()

## One piece a call, from both ends inwards.
func build(all_now: bool = false) -> void:
	while not complete():
		_make_piece(_next/2 if _next%2==0 else total()-1-_next/2); _next += 1
		if not all_now: return

func frame(i: int) -> Transform3D:
	var p: PackedVector3Array = Tunnel.points(); var last: int = p.size()-1
	return Tunnel.at(p[i],(p[mini(last,i+1)]-p[maxi(0,i-1)]))

func _make_piece(k: int) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray()
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cc: Color) -> void:
		for p: Array in [[a,ca],[b,ca],[c,cc],[b,ca],[d,cc],[c,cc]]: v.append(p[0]); n.append(Vector3.UP); col.append(p[1])
	for i in range(k*PIECE,(k+1)*PIECE):
		var f0: Transform3D = frame(i); var f1: Transform3D = frame(i+1)
		var u0: float = float(i)*Tunnel.STEP; var u1: float = u0+Tunnel.STEP
		var w0: float = Tunnel.half_width(u0); var w1: float = Tunnel.half_width(u1)
		var l0: float = _light(i); var l1: float = _light(i+1)
		var a: Array[Vector2] = TunnelPortal.arch(w0+Tunnel.WALL); var b: Array[Vector2] = TunnelPortal.arch(w1+Tunnel.WALL)
		for m in a.size()-1:
			var paint: Color = Color("#8d9190") if m in [0,4] else (Color("#6c6e6b") if m in [1,3] else Color("#55575a"))
			var dim: float = 1.0 if m in [0,4] else 1.12
			quad.call(f0*_flat(a[m]),f0*_flat(a[m+1]),f1*_flat(b[m]),f1*_flat(b[m+1]),paint*l0*dim,paint*l1*dim)
		for side: float in [-1.0,1.0]:
			# Light tiles to the height of a car, with a dark kerb.
			var x0: float = side*(w0+Tunnel.WALL-0.03); var x1: float = side*(w1+Tunnel.WALL-0.03)
			quad.call(f0*Vector3(x0,0.35,0),f0*Vector3(x0,2.5,0),f1*Vector3(x1,0.35,0),f1*Vector3(x1,2.5,0),Color("#d8d2bd")*l0,Color("#d8d2bd")*l1)
			quad.call(f0*Vector3(side*w0,0.0,0),f0*Vector3(x0,0.18,0),f1*Vector3(side*w1,0.0,0),f1*Vector3(x1,0.18,0),Color("#5e605d")*l0,Color("#5e605d")*l1)
			quad.call(f0*Vector3(side*(w0-0.32),0.02,0),f0*Vector3(side*(w0-0.2),0.02,0),f1*Vector3(side*(w1-0.32),0.02,0),f1*Vector3(side*(w1-0.2),0.02,0),Color("#dcdcd2")*l0,Color("#dcdcd2")*l1)
		quad.call(f0*Vector3(-w0,0,0),f0*Vector3(w0,0,0),f1*Vector3(-w1,0,0),f1*Vector3(w1,0,0),Color("#474a4b")*l0,Color("#474a4b")*l1)
		if i%2==0: quad.call(f0*Vector3(-0.07,0.02,-0.6),f0*Vector3(0.07,0.02,-0.6),f1*Vector3(-0.07,0.02,1.0),f1*Vector3(0.07,0.02,1.0),Color("#e6cc62")*l0,Color("#e6cc62")*l1)
		if i%LAMP==0:
			for side: float in [-1.0,1.0]:
				var x: float = side*(w0+Tunnel.WALL)*0.56; var y: float = Tunnel.HEIGHT-0.14
				quad.call(f0*Vector3(x-0.28,y,1.1),f0*Vector3(x+0.28,y,1.1),f0*Vector3(x-0.28,y,-1.1),f0*Vector3(x+0.28,y,-1.1),Color("#fff2c8"),Color("#fff2c8"))
	for p in col.size(): col[p].a = 1.0
	var arrays: Array = []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = v; arrays[Mesh.ARRAY_NORMAL] = n; arrays[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); mesh.surface_set_material(0,_material)
	var item := MeshInstance3D.new(); item.name = "Tube%d"%k; item.mesh = mesh; item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.set_meta("u",(float(k)+0.5)*float(PIECE)*Tunnel.STEP)
	# The camera stays inside the walls.
	var shape := ConcavePolygonShape3D.new(); shape.backface_collision = true; shape.set_faces(v)
	var hit := CollisionShape3D.new(); hit.shape = shape
	var body := StaticBody3D.new(); body.collision_layer = MountainWorld.CAMERA_COLLISION_LAYER; body.collision_mask = 0; body.add_child(hit); item.add_child(body)
	add_child(item); pieces.append(item)

func _flat(p: Vector2) -> Vector3: return Vector3(p.x,p.y,0.0)

## Bright under each lamp, darker between two, and daylight just inside each mouth.
func _light(i: int) -> float:
	var u: float = minf(float(i)*Tunnel.STEP,Tunnel.LENGTH-float(i)*Tunnel.STEP)
	return 0.78+0.22*cos(TAU*float(i)/float(LAMP))+0.35*(1.0-smoothstep(0.0,35.0,u))

func _surface(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; return m

## A steel gate that goes up when the land behind it is there.
func _make_gate(end: int) -> void:
	var gate := Node3D.new(); gate.name = "Gate%d"%end; add_child(gate); gates.append(gate)
	gate.transform = frame(1 if end==0 else Tunnel.points().size()-2)
	var wide: float = (Tunnel.HALF+Tunnel.WALL)*2.0
	for k in 7:
		var bar := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(wide,0.98,0.2); box.material = _surface(Color("#5c6468") if k%2==0 else Color("#6b7478")); bar.mesh = box
		bar.position.y = 0.5+float(k); bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gate.add_child(bar)
	for x: float in [-2.6,2.6]:
		var lamp := MeshInstance3D.new(); var ball := SphereMesh.new(); ball.radius = 0.24; ball.height = 0.3; ball.radial_segments = 8; ball.rings = 4; ball.material = _surface(Color("#ff4030")); lamp.mesh = ball
		lamp.position = Vector3(x,3.4,-0.2 if end==1 else -0.2); gate.add_child(lamp)
		var back: MeshInstance3D = lamp.duplicate(); back.position.z = 0.2; gate.add_child(back)

func set_open(end: int, share: float) -> void:
	open[end] = clampf(share,0.0,1.0)
	gates[end].visible = open[end]<0.999
	for k in gates[end].get_child_count():
		var part: Node3D = gates[end].get_child(k)
		if not part.has_meta("y"): part.set_meta("y",part.position.y)
		part.position.y = float(part.get_meta("y"))+open[end]*Tunnel.HEIGHT
		part.visible = part.position.y<Tunnel.HEIGHT-0.1

## Only the pieces near the truck are drawn, u metres from the mouth of this end. For somebody
## outside, that is the part up to the first bend: the rest would stand in the open behind the hill.
func show_near(u: float, end: int) -> void:
	for item: MeshInstance3D in pieces:
		var at: float = float(item.get_meta("u")) if end==0 else Tunnel.LENGTH-float(item.get_meta("u"))
		item.visible = absf(at-u)<SHOWN if u>30.0 else at<230.0

## Its painted light at the exposure of the sky outside.
func exposed(white: Color) -> void: _material.albedo_color = white

func fogged(yes: bool) -> void: _material.disable_fog = not yes
