class_name CabinHands
extends Node3D
## The driver's arms in the cabin (steps P05.8a to P05.8c): the approved hands with sleeves (Godot XR Tools, CC0).
## Still poses come with the models; the movement between them is made here. A hand is always at one station
## (rim, palm, lever, horn) and travels to the next in about a third of a second, a little off the wheel.
## The poses were made for a wheel on the left. With the wheel on the right each hand takes the mirrored pose of
## the other one, so the door side always does horn and palm and the inner side always does the lever.
const FOLDER := "res://assets/realism/cabin/"
const RIM := 0.226 # metres to the middle of the tube the poses were made for
const TILT := deg_to_rad(40.0)
const FORE := 0.313
const UPPER := 0.324
const SHOULDER := Vector3(0.24,0.08,0.54) # from the middle of the wheel: outward, up, back
const PALM_ON := deg_to_rad(42.0)
const PALM_OFF := deg_to_rad(18.0)
const TRAVEL := 0.34
const HOLD := 0.32 # the lever is moved
const ROLLS := [20.0,85.0,150.0,215.0]
enum {ON_RIM,PALM,LEVER,HORN}

var side: float = 1.0 # 1: wheel on the right
var wheel_at: Vector3
var knob_at: Vector3
var _arms: Array[Dictionary] = [] # 0 right hand, 1 left hand
var _places: Dictionary = {} # pose -> [Transform3D right, Transform3D left], as made (wheel on the left)
var _poses: Dictionary = {} # pose -> [{bone: Quaternion} right, {...} left]
var _palming: bool = false
var _gear: String = ""
var _shift: float = 9.0 # seconds since the last gear change
## Skin and sleeve. Shade in a cabin is lit by roof, seats and dashboard, not by the open blue sky, so the even light
## here has its own warm colour; without that brown skin turned purple in the shade.
const SKIN: String = "shader_type spatial; render_mode ambient_light_disabled;
uniform sampler2D colour : source_color, filter_linear_mipmap; uniform sampler2D bumps : hint_normal, filter_linear_mipmap; uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 shade = vec3(0.3); uniform float flesh = 0.0;
void fragment() {
	vec3 c = texture(colour, UV).rgb; vec3 o = texture(orm, UV).rgb;
	ALBEDO = c; NORMAL_MAP = texture(bumps, UV).rgb; NORMAL_MAP_DEPTH = 0.9; ROUGHNESS = clamp(o.g, 0.45, 1.0); SPECULAR = 0.18; METALLIC = 0.0;
	// Light from above and in front is stronger than from below; blood under the skin keeps thin edges warm.
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); float open = 0.72 + 0.28 * dot(NORMAL, up);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * flesh;
	EMISSION = c * shade * open * o.r + vec3(0.30, 0.09, 0.04) * shade * rim * 0.35;
}"
static var _shader: Shader
var _materials: Array[ShaderMaterial] = []
var _shade: Vector3 = Vector3(-1,-1,-1)

## Even light of the hour, taken from the world's own; warm by day, a little cool at night.
func light(env: Environment) -> void:
	if env==null: return
	var c: Color = env.ambient_light_color.srgb_to_linear()*env.ambient_light_energy
	var much: float = Vector3(c.r,c.g,c.b).dot(Vector3(0.2126,0.7152,0.0722)); var tint: Vector3 = Vector3(0.99,1.0,0.99) if c.b<c.r*1.25 else Vector3(0.92,0.98,1.16)
	var now: Vector3 = tint*much*1.9
	if now.is_equal_approx(_shade): return
	_shade = now
	for m: ShaderMaterial in _materials: m.set_shader_parameter("shade",now)

var _time: float = 0.0
## 0 to 1 to 0 while the lever moves; the cabin moves its lever by it.
var lever: float = 0.0

static func there() -> bool: return ResourceLoader.exists(FOLDER+"driver_arm_r.glb") and FileAccess.file_exists(FOLDER+"driver_arm_places.json")

func setup(wheel: Vector3, knob: Vector3, wheel_side: float, layers: int) -> void:
	name = "DriverHands"; wheel_at = wheel; knob_at = knob; side = signf(wheel_side)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER+"driver_arm_places.json"))
	for pose: String in raw:
		_places[pose] = []; _poses[pose] = [{},{}]
		for h: String in ["r","l"]: _places[pose].append(_read(raw[pose][h],pose=="gear" and h=="r"))
	for i in 2:
		var scene: Node = (load(FOLDER+["driver_arm_r.glb","driver_arm_l.glb"][i]) as PackedScene).instantiate()
		var bones: Skeleton3D = scene.find_children("*","Skeleton3D",true,false)[0]; var player: AnimationPlayer = scene.find_children("*","AnimationPlayer",true,false)[0]
		for pose: String in _poses:
			var a: Animation = player.get_animation(pose)
			for t in a.get_track_count():
				if a.track_get_type(t)==Animation.TYPE_ROTATION_3D: _poses[pose][i][str(a.track_get_path(t)).get_slice(":",1).trim_suffix("_R").trim_suffix("_L")] = a.rotation_track_interpolate(t,0.0)
		player.free(); add_child(scene)
		for m: Node in scene.find_children("*","MeshInstance3D",true,false): (m as MeshInstance3D).layers = layers; (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (m as MeshInstance3D).extra_cull_margin = 1.0
		var index: Dictionary = {}
		for b in bones.get_bone_count(): index[bones.get_bone_name(b).trim_suffix("_R").trim_suffix("_L")] = b
		_arms.append({"root":scene,"bones":bones,"index":index,"out":1.0 if i==0 else -1.0,"at":ON_RIM,"from":Transform3D.IDENTITY,"fingers":{},"t":1.0,"now":Transform3D.IDENTITY,"shown":{}})
	_share_materials()

## The files hold Blender axes; the models came through glTF: local (x, y, z) there is (x, -z, y) here.
static func _read(m: Array, from_knob: bool) -> Transform3D:
	var c := Basis(Vector3(m[0][0],m[1][0],m[2][0]),Vector3(m[0][2],m[1][2],m[2][2]),-Vector3(m[0][1],m[1][1],m[2][1])); var o := Vector3(m[0][3],m[1][3],m[2][3])
	if not from_knob: return Transform3D(c,o)
	var turn := Basis(Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,1,0)) # Blender's world to the cabin: right, up, back
	return Transform3D(turn*c,turn*o)

static func mirrored(t: Transform3D) -> Transform3D:
	var s := Basis.from_scale(Vector3(-1,1,1)); return Transform3D(s*t.basis*s,Vector3(-t.origin.x,t.origin.y,t.origin.z))

func _place(hand: int, pose: String) -> Transform3D: return _places[pose][hand] if side<0.0 else mirrored(_places[pose][1-hand])

func _fingers(hand: int, pose: String) -> Dictionary:
	if side<0.0: return _poses[pose][hand]
	var key: String = pose+str(hand); if _poses.has(key): return _poses[key]
	var out: Dictionary = {}
	for b: String in _poses[pose][1-hand]: var q: Quaternion = _poses[pose][1-hand][b]; out[b] = Quaternion(q.x,-q.y,-q.z,q.w)
	_poses[key] = out; return out

static func _mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if k<=0.0 or b.is_empty(): return a
	if k>=1.0 or a.is_empty(): return b
	var out: Dictionary = {}
	for bone: String in a: out[bone] = (a[bone] as Quaternion).slerp(b.get(bone,a[bone]),k)
	return out

## The hand of the door side (horn, palm) and of the inner side (lever).
func outer() -> int: return 0 if side>0.0 else 1
func inner() -> int: return 1-outer()

func _hub() -> Transform3D: return Transform3D(Basis(Vector3.RIGHT,-TILT),wheel_at)

## The left arm has no pictures of its own (tools/strip_pictures.py): it wears the right arm's.
func _share_materials() -> void:
	for m: Node in _arms[0].root.find_children("*","MeshInstance3D",true,false):
		var own := (m as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D; var mat := ShaderMaterial.new()
		if _shader==null: _shader = Shader.new(); _shader.code = SKIN
		mat.shader = _shader; mat.set_shader_parameter("colour",own.albedo_texture); mat.set_shader_parameter("bumps",own.normal_texture); mat.set_shader_parameter("orm",own.roughness_texture)
		mat.set_shader_parameter("flesh",1.0 if str(m.name).begins_with("Hand") else 0.0); _materials.append(mat); (m as MeshInstance3D).material_override = mat
	var right: Array[Node] = _arms[0].root.find_children("*","MeshInstance3D",true,false); var left: Array[Node] = _arms[1].root.find_children("*","MeshInstance3D",true,false)
	for i in mini(right.size(),left.size()): (left[i] as MeshInstance3D).material_override = (right[i] as MeshInstance3D).material_override

## Where a hand belongs at a station: [wrist in the cabin, fingers]. `turn` is the wheel's angle, left is positive.
func station(hand: int, which: int, turn: float) -> Array:
	match which:
		LEVER: return [Transform3D(Basis.IDENTITY,knob_at)*_place(hand,"gear"),_fingers(hand,"gear")]
		HORN: return [_hub()*_place(hand,"horn"),_fingers(hand,"horn")]
		PALM:
			# As made for the left hand of a wheel on the left; for the other side the whole round is mirrored.
			var a: float = -rad_to_deg(turn)*side; var on: float = clampf((150.0 if a<0.0 else 110.0)+a,ROLLS[0],ROLLS[3]); var k: int = 0
			while k<2 and on>ROLLS[k+1]: k += 1
			var w: float = (on-ROLLS[k])/(ROLLS[k+1]-ROLLS[k]); var lo: Transform3D = _place(hand,"roll%d"%int(ROLLS[k])); var hi: Transform3D = _place(hand,"roll%d"%int(ROLLS[k+1]))
			var mid: Transform3D = lo.interpolate_with(hi,w); mid.origin = _round(lo.origin,hi.origin,w)
			return [_hub()*mid,_mix(_fingers(hand,"roll%d"%int(ROLLS[k])),_fingers(hand,"roll%d"%int(ROLLS[k+1])),w)]
	var far: float = deg_to_rad(28.0); var part: float = clampf(turn/far,-1.0,1.0); var pose: String = "turn_plus28" if part>0.0 else "turn_minus28"
	var rest: Transform3D = _place(hand,"drive"); var end: Transform3D = _place(hand,pose if side<0.0 else ("turn_minus28" if part>0.0 else "turn_plus28")); var held: Transform3D = rest.interpolate_with(end,absf(part)); held.origin = _round(rest.origin,end.origin,absf(part))
	return [_hub()*Transform3D(Basis(Vector3.BACK,turn-part*far),Vector3.ZERO)*held,_mix(_fingers(hand,"drive"),_fingers(hand,pose if side<0.0 else ("turn_minus28" if part>0.0 else "turn_plus28")),absf(part))]

## Along the round rim, not straight across it.
static func _round(a: Vector3, b: Vector3, w: float) -> Vector3:
	var p := Vector2(a.x,a.y); var q := Vector2(b.x,b.y); var r: float = lerpf(p.length(),q.length(),w)
	var v: Vector2 = Vector2.from_angle(lerp_angle(p.angle(),q.angle(),w))*r; return Vector3(v.x,v.y,lerpf(a.z,b.z,w))

func update(delta: float, turn: float, gear: String, horn: bool) -> void:
	_time += delta; _shift += delta
	if gear!=_gear:
		if not _gear.is_empty(): _shift = 0.0
		_gear = gear
	if absf(turn)>PALM_ON: _palming = true
	elif absf(turn)<PALM_OFF: _palming = false
	var want: Array = [ON_RIM,ON_RIM]
	if _palming: want[outer()] = PALM; want[inner()] = LEVER
	elif horn: want[outer()] = HORN
	if _shift<TRAVEL+HOLD: want[inner()] = LEVER
	lever = clampf(1.0-absf(_shift-TRAVEL-HOLD*0.5)/(HOLD*0.5),0.0,1.0)
	for h in 2:
		var arm: Dictionary = _arms[h]
		if int(arm.at)!=int(want[h]): arm.at = want[h]; arm.from = arm.now; arm.fingers = arm.shown; arm.t = 0.0
		var goal: Array = station(h,int(arm.at),turn); var t: float = float(arm.t)
		var wrist: Transform3D = goal[0]; var fingers: Dictionary = goal[1]
		if int(arm.at)==LEVER: wrist.origin += Vector3(0,-0.012,0.05)*lever
		if t<1.0:
			arm.t = minf(1.0,t+delta/TRAVEL); var k: float = smoothstep(0.0,1.0,float(arm.t))
			wrist = (arm.from as Transform3D).interpolate_with(wrist,k); wrist.origin += _hub().basis.z*0.055*sin(PI*k); fingers = _mix(arm.fingers,fingers,k)
		else: wrist.origin += Vector3(sin(_time*1.3+h),sin(_time*0.9+h*2.0),0)*0.0008
		arm.now = wrist; arm.shown = fingers; _show(arm,wrist,fingers)

func _show(arm: Dictionary, wrist: Transform3D, fingers: Dictionary) -> void:
	var bones: Skeleton3D = arm.bones; var index: Dictionary = arm.index; arm.root.transform = wrist
	for b: String in fingers:
		if index.has(b) and not b in ["Forearm","UpperArm"]: bones.set_bone_pose_rotation(index[b],fingers[b])
	# Two bones from the wrist to a fixed shoulder, the elbow pushed outward and down.
	var out: float = arm.out; var here: Transform3D = wrist.affine_inverse(); var shoulder: Vector3 = here*(wheel_at+Vector3(SHOULDER.x*out,SHOULDER.y,SHOULDER.z))
	var start: Transform3D = bones.get_bone_global_pose(index.Wrist)*bones.get_bone_rest(index.Forearm); var gap: Vector3 = shoulder-start.origin; var long: float = clampf(gap.length(),0.12,(FORE+UPPER)*0.995); var way: Vector3 = gap.normalized()
	var along: float = (FORE*FORE-UPPER*UPPER+long*long)/(2.0*long); var off: float = sqrt(maxf(0.0,FORE*FORE-along*along))
	var hint: Vector3 = here.basis*Vector3(0.6*out,-1.0,0.1); hint = (hint-way*hint.dot(way)).normalized()
	var elbow: Vector3 = start.origin+way*along+hint*off
	var fore := Transform3D(_aim(start.basis,elbow-start.origin),start.origin); bones.set_bone_global_pose(index.Forearm,fore)
	var next: Transform3D = fore*bones.get_bone_rest(index.UpperArm); bones.set_bone_global_pose(index.UpperArm,Transform3D(_aim(next.basis,shoulder-next.origin),next.origin))

## Turns a bone's own length (Y) to a direction with the least twist.
static func _aim(b: Basis, to: Vector3) -> Basis:
	var y: Vector3 = b.y.normalized(); var d: Vector3 = to.normalized(); var axis: Vector3 = y.cross(d)
	return b if axis.length()<0.0001 else Basis(axis.normalized(),y.angle_to(d))*b
