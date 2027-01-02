class_name Figures
extends RefCounted
## Realistic people and animals that move without bones: tools/make_figures.py wrote into the second UV which point belongs to a leg,
## an arm or the head, and one small shader swings them. One mesh, one picture and one draw for each figure.
## pose = (step of the walk in radians, how much it walks 0..1, arms: 0 swing, 1 talk, head down 0..1 of an animal)
const FOLDER: String = "res://assets/realism/life/"
## name: [height, long cloth 0/1, sound of its voice: man or woman]
const PEOPLE: Dictionary = {"man_kurta":[1.72,0,"man"],"man_dhoti":[1.70,1,"man"],"man_turban":[1.82,0,"man"],"man_young":[1.74,0,"man"],"man_driver":[1.68,0,"man"],"tea_seller":[1.66,0,"man"],"old_man":[1.66,0,"man"],"farmer":[1.70,0,"man"],"sadhu":[1.85,1,"man"],
	"woman_village":[1.60,1,"woman"],"woman_salwar":[1.60,0,"woman"],"woman_sari":[1.60,1,"woman"],"old_woman":[1.50,1,"woman"],"woman_young":[1.62,0,"woman"],"guard":[1.76,0,"man"],"worker_yellow":[1.75,0,"man"],"worker_orange":[1.80,0,"man"]}
## name: [height, belly, half length, metres of a step, head can reach the ground 0/1]
const ANIMALS: Dictionary = {"cow_white":[1.55,0.66,0.96,1.25,1],"cow_brown":[1.35,0.56,0.77,1.1,1],"cow_dairy":[1.45,0.62,1.0,1.2,1],"calf":[0.95,0.40,0.47,0.8,1],"goat_spotted":[0.55,0.22,0.26,0.45,1],"sheep":[0.80,0.27,0.43,0.55,1],"donkey":[1.45,0.66,0.77,1.2,1],
	"camel":[2.30,1.12,1.18,2.0,0],"yak":[1.60,0.52,1.08,1.2,1],"elephant":[2.80,1.05,1.72,2.0,0],"monkey":[0.62,0.0,0.29,1.0,0],"dog_sitting":[0.68,0.0,0.35,1.0,0],"hen":[0.40,0.0,0.18,1.0,0],"crow":[0.38,0.0,0.22,1.0,0]}
const CODE: String = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform float tall = 1.7;
uniform float cloth = 0.0;
uniform float belly = 0.0; // above 0: an animal
uniform float long = 1.0;
instance uniform vec4 pose = vec4(0.0);
void turn(inout vec3 v, inout vec3 n, vec2 pivot, float a) {
	float c = cos(a), s = sin(a); vec2 q = v.yz - pivot; // (up, ahead)
	v.yz = pivot + vec2(q.x * c + q.y * s, q.y * c - q.x * s); n.yz = vec2(n.y * c + n.z * s, n.z * c - n.y * s);
}
void vertex() {
	float side = sign(UV2.x), w = abs(UV2.x), step_ = sin(pose.x), y = VERTEX.y;
	if (belly > 0.0) {
		turn(VERTEX, NORMAL, vec2(belly * 0.35, VERTEX.z), w * pose.y * 0.35 * max(0.0, cos(pose.x) * side) * (1.0 - smoothstep(belly * 0.3, belly * 0.45, y)));
		turn(VERTEX, NORMAL, vec2(belly, sign(VERTEX.z) * long * 0.62), w * pose.y * 0.36 * side * step_);
		turn(VERTEX, NORMAL, vec2(tall * 0.62, long * 0.50), UV2.y * (-1.05 * pose.w + 0.05 * sin(pose.x * 2.0) * pose.y));
		VERTEX.y += 0.012 * tall * pose.y * abs(cos(pose.x));
	} else if (tall > 1.2) {
		float free = 1.0 - 0.66 * cloth;
		turn(VERTEX, NORMAL, vec2(tall * 0.27, VERTEX.z), -w * pose.y * 0.95 * free * max(0.0, cos(pose.x) * side) * (1.0 - smoothstep(tall * 0.22, tall * 0.33, y)));
		turn(VERTEX, NORMAL, vec2(tall * 0.50, 0.0), w * pose.y * 0.46 * free * side * step_);
		float arm = UV2.y, a = -pose.y * 0.42 * sign(arm) * step_;
		if (pose.z > 0.5) a = arm < 0.0 ? 0.10 + 0.10 * sin(pose.x * 1.7) : 0.04 + 0.07 * sin(pose.x * 1.1 + 1.0); // hands are grown to the clothes: small movements only
		turn(VERTEX, NORMAL, vec2(tall * 0.79, 0.0), abs(arm) * a);
		VERTEX.y += 0.022 * pose.y * abs(cos(pose.x)); VERTEX.x += (0.010 * sin(pose.x * 0.5) + 0.012 * step_ * pose.y) * y / tall;
	} else {
		turn(VERTEX, NORMAL, vec2(tall * 0.62, 0.0), UV2.y * 0.5 * pose.w); VERTEX.x += 0.02 * UV2.y * sin(pose.x * 0.6) * tall;
	}
}
void fragment() { ALBEDO = texture(picture, UV).rgb; ROUGHNESS = 0.86; SPECULAR = 0.28; }
"""
static var _shader: Shader
static var _kept: Dictionary = {}

static func has(name: String) -> bool: return PEOPLE.has(name) or ANIMALS.has(name)
static func path(name: String) -> String: return FOLDER+name+".glb"

## [mesh, material] of a figure, read once.
static func look(name: String) -> Array:
	if _kept.has(name): return _kept[name]
	if not ResourceLoader.exists(path(name)): return []
	if _shader==null: _shader = Shader.new(); _shader.code = CODE
	var scene: Node = (load(path(name)) as PackedScene).instantiate(); var from: MeshInstance3D = scene as MeshInstance3D if scene is MeshInstance3D else scene.find_children("*","MeshInstance3D",true,false)[0]
	var skin := ShaderMaterial.new(); skin.shader = _shader; skin.set_shader_parameter("picture",(from.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	if PEOPLE.has(name): skin.set_shader_parameter("tall",PEOPLE[name][0]); skin.set_shader_parameter("cloth",float(PEOPLE[name][1]))
	else: skin.set_shader_parameter("tall",ANIMALS[name][0]); skin.set_shader_parameter("belly",ANIMALS[name][1]); skin.set_shader_parameter("long",ANIMALS[name][2])
	_kept[name] = [from.mesh,skin]; scene.free(); return _kept[name]

static func forget(keep: Array) -> void:
	for name: String in _kept.keys(): if not keep.has(name): _kept.erase(name)

static func make(name: String, reach: float, fine: float = 0.7) -> MeshInstance3D:
	var l: Array = look(name)
	if l.is_empty(): return null
	var node := MeshInstance3D.new(); node.mesh = l[0]; node.material_override = l[1]; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = reach; node.lod_bias = fine; node.custom_aabb = AABB(Vector3(-1.6,-0.3,-2.2),Vector3(3.2,3.6,4.4)); node.set_meta("figure",name); return node

static func pose(node: MeshInstance3D, step: float, walk: float, arms: float = 0.0, head: float = 0.0) -> void: node.set_instance_shader_parameter("pose",Vector4(step,walk,arms,head))
