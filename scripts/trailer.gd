class_name TruckTrailer
extends Node3D
## The trailer behind a highway truck. It hangs on the coupling behind the cab and its wheels roll where they
## are pulled: forwards it follows by itself and cuts the corner in a bend, backwards it folds the other way,
## as a real one does. The truck owns the weight and the brakes (truck.gd); this file owns the angle.
## Origin = coupling at road height, -Z forward. Sizes come from the truck's "trailer" entry in fleet.gd.
const Contact = preload("res://scripts/solid_contact.gd")
const FOLD: float = 1.15 # rad, further back the corner of the box would touch the cab
const JUMP: float = 3.0 # m in one step: the truck was set down somewhere else

var fold: float = 0.0 # rad, trailer's nose against the truck's nose, right positive
var spec: Dictionary = {}
var left_behind: bool = false # waits outside a service centre
var route: Dictionary = {} # middle and tail in road metres: s, lat, heading, tail_s
var blocked: bool = false # its back stands against something
var _wheels: Array[Node3D] = []
var _shown: Node3D
var _hitch: Vector3 = Vector3.INF
var _dir: Vector3 = Vector3.FORWARD
var _height: float = 0.0
var _spin: float = 0.0

func setup(p_spec: Dictionary, color: Color, brake_light: Material, signals: Array, art: Texture2D = null) -> void:
	spec = p_spec; top_level = true; name = "Trailer"
	var made: Dictionary = TruckModel.build(str(spec.model),color,float(spec.length),float(spec.width),float(spec.wheel),art)
	_shown = made.root; _shown.position.z = float(spec.length)*0.5-float(spec.pin); add_child(_shown)
	for w: Node3D in made.wheels: _wheels.append(w)
	for side: float in [-1.0,1.0]:
		var lamp := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(0.30,0.12,0.04); lamp.mesh = box; lamp.material_override = brake_light
		lamp.position = Vector3(side*float(spec.width)*0.40,1.02,float(spec.length)*0.5+0.01); lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _shown.add_child(lamp)
		var turn := MeshInstance3D.new(); var small := BoxMesh.new(); small.size = Vector3(0.10,0.12,0.04); turn.mesh = small; turn.material_override = signals[0 if side<0.0 else 1]
		turn.position = lamp.position+Vector3(side*0.19,0,0); turn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _shown.add_child(turn)
	var shade: MeshInstance3D = (get_parent().get("_contact_shadow") as MeshInstance3D)
	if shade != null:
		var own: MeshInstance3D = shade.duplicate(); own.scale = Vector3(float(spec.width)*0.66,1.0,float(spec.length)*0.55); own.position = Vector3(0,0.055,middle_back()); add_child(own)

## Metres from the coupling to the middle of the wheels, to the middle of the box and to its end.
func wheels_back() -> float: return float(spec.length)*0.5-float(spec.pin)+float(spec.axle)
func middle_back() -> float: return float(spec.length)*0.5-float(spec.pin)
func end_back() -> float: return float(spec.length)-float(spec.pin)

func straighten() -> void: fold = 0.0; _hitch = Vector3.INF

## A point behind the back doors, in the world.
func behind(out: float, height: float) -> Vector3: return to_global(Vector3(0,height,end_back()+out))

## True when rolling back further would fold the trailer into the cab.
func folded(backwards: bool) -> bool: return backwards and not left_behind and absf(fold) >= FOLD-0.01

## After the truck has moved. pose = the truck road's own pose function.
func follow(truck: Node3D, pose: Callable, dt: float) -> void:
	visible = not left_behind
	if left_behind: route = {}; return
	var ahead: Vector3 = -truck.global_basis.z; ahead.y = 0.0; ahead = ahead.normalized()
	var hitch: Vector3 = truck.to_global(Vector3(0,0,float(spec.hitch)))
	if not _hitch.is_finite() or _hitch.distance_to(hitch) > JUMP: _dir = ahead.rotated(Vector3.UP,-fold); _height = INF
	else:
		var pull: Vector3 = hitch-(_hitch-_dir*wheels_back()); pull.y = 0.0
		if pull.length() > 0.1: _dir = pull.normalized()
	_hitch = hitch
	fold = -ahead.signed_angle_to(_dir,Vector3.UP)
	if absf(fold) > FOLD: fold = signf(fold)*FOLD; _dir = ahead.rotated(Vector3.UP,-fold)
	_stand(truck,pose,dt)
	_spin = fposmod(_spin-float(truck.speed_mps)*cos(fold)/float(spec.wheel)*dt,TAU)
	for w: Node3D in _wheels: w.rotation.x = _spin
	_shown.rotation.z = truck._visual.rotation.z if bool(truck.rolled_over) else float(truck._visual.rotation.z)*0.8
	_shown.position.y = float(truck._visual.position.y) if bool(truck.rolled_over) else 0.0

func _on_road(truck: Node3D, pose: Callable, at: Vector3, s: float) -> Array:
	var p: Dictionary = {}
	for k in 2:
		p = pose.call(s); var f := Vector3(p.forward.x,0,p.forward.z).normalized()
		s += (at-Vector3(p.position)).dot(f)/maxf(0.35,float(p.get("progress_scale",1.0)))
	p = pose.call(s); var off: Vector3 = at-Vector3(p.position)
	return [s,off.dot(Vector3(-p.forward.z,0,p.forward.x).normalized()),p]

func _stand(truck: Node3D, pose: Callable, dt: float) -> void:
	var facing: float = float(truck.heading_error)+fold
	var wheels: Vector3 = _hitch-_dir*wheels_back()
	var way: Array = _on_road(truck,pose,wheels,float(truck.distance_m)-cos(facing)*(wheels_back()+float(spec.hitch)))
	var p: Dictionary = way[2]; var road_f := Vector3(p.forward.x,0,p.forward.z).normalized(); var heading: float = -road_f.signed_angle_to(_dir,Vector3.UP)
	# On the road its wheels stand at road height; beside a bend of another road they keep the height they had.
	var on_it: bool = absf(float(way[1])) < float(p.get("width",7.0))*0.5+6.0
	var height: float = float(p.position.y) if on_it else (_height if is_finite(_height) else _hitch.y)
	_height = height if not is_finite(_height) else lerpf(_height,height,minf(1.0,dt*9.0))
	var from := Vector3(wheels.x,_height,wheels.z); var nose: Vector3 = (_hitch-from).normalized()
	var up: Vector3 = Vector3(p.right).cross(Vector3(p.forward)).normalized() if on_it else Vector3.UP
	var right: Vector3 = nose.cross(up).normalized()
	global_transform = Transform3D(Basis(right,right.cross(nose),-nose).orthonormalized(),_hitch)
	var hitch_s: float = float(truck.distance_m)-cos(float(truck.heading_error))*float(spec.hitch)
	var hitch_lat: float = float(truck.lateral_m)-sin(float(truck.heading_error))*float(spec.hitch)
	var share: float = middle_back()/wheels_back(); var whole: float = end_back()/wheels_back()
	route = {"s":lerpf(hitch_s,float(way[0]),share),"lat":lerpf(hitch_lat,float(way[1]),share),"heading":heading,"tail_s":lerpf(hitch_s,float(way[0]),whole),"on_road":on_it}

## Walls and posts push the box round its coupling. Gives back what the truck feels:
## {"rub": 0 or 1, "stop": the back stands against something, "hard": m/s into it, "broke": [ids]}.
func touch(lines: Array, posts: Array, gone: Dictionary, speed: float) -> Dictionary:
	var out: Dictionary = {"rub":0.0,"stop":false,"hard":0.0,"broke":[]}
	if left_behind or route.is_empty() or not bool(route.on_road): return out
	var half := Vector2(float(spec.length)*0.5,float(spec.width)*0.5); var back: float = middle_back()
	for turn in 3:
		var fwd := Vector2(_dir.x,_dir.z); var rgt := Vector2(-fwd.y,fwd.x); var at: Vector2 = Vector2(_hitch.x,_hitch.z)-fwd*back
		var best: Dictionary = {}; var strength: float = -1.0; var id: int = -1
		for l: Array in lines:
			var a: Vector2 = l[0]-at; var b: Vector2 = l[1]-at
			if a.length_squared() > 900.0 and b.length_squared() > 900.0: continue
			var c: Dictionary = Contact.line(Vector2(a.dot(fwd),a.dot(rgt)),Vector2(b.dot(fwd),b.dot(rgt)),half)
			if not c.is_empty() and float(c.depth) < 1.6 and (best.is_empty() or float(c.depth) > float(best.depth)): best = c; strength = -1.0; id = -1
		for o: Dictionary in posts:
			if int(o.id) >= 0 and gone.has(int(o.id)): continue
			var q: Vector2 = Vector2(o.at)-at; var c: Dictionary = Contact.post(Vector2(q.dot(fwd),q.dot(rgt)),float(o.r),half,Vector2(speed,0.0)*0.03)
			if not c.is_empty() and (best.is_empty() or float(c.depth) > float(best.depth)): best = c; strength = float(o.strength); id = int(o.id)
		if best.is_empty() or float(best.depth) < 0.002: break
		if strength > 0.0 and id >= 0: out.broke.append(id); gone = gone.duplicate(); gone[id] = true; continue
		var from_pin: float = float(best.at.x)-back # negative: behind the coupling
		var across: float = float(best.n.y); out.hard = maxf(out.hard,absf(speed)*absf(sin(fold))*absf(across))
		if absf(across) < 0.35:
			out.stop = out.stop or speed < 0.0 and float(best.n.x) > 0.0
			break
		out.rub = 1.0
		# The box turns about its pin until this corner is free.
		var angle: float = clampf(float(best.depth)*across/minf(-1.0,from_pin),-0.05,0.05)
		_dir = _dir.rotated(Vector3.UP,angle)
	return out
