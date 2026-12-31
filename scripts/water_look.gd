class_name WaterLook
extends RefCounted
## Lakes, sea, swamp and ice: dark water that mirrors the sky, with small waves that fade with the distance.
const KINDS := [[Vector3(0.020,0.075,0.080),0.05,1.0],[Vector3(0.50,0.62,0.70),0.22,0.12],[Vector3(0.045,0.055,0.022),0.12,0.3]] # colour in light, roughness, waves: water, ice, swamp
const CODE := "shader_type spatial;
render_mode cull_disabled;
uniform vec3 colour = vec3(0.02, 0.07, 0.08);
uniform float rough = 0.05;
uniform float waves = 1.0;
uniform float plain = 0.0; // 1: reflections are off, the colour of the sky is painted on
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 wave(vec2 p, vec2 way, float size, float speed) { float turn = dot(p, way) * size + TIME * speed; return way * cos(turn + sin(dot(p, way.yx) * size * 0.37) * 1.7); }
void fragment() {
	float far = length(at - CAMERA_POSITION_WORLD);
	vec2 push = wave(at.xz, vec2(0.82, 0.57), 1.9, 1.3) + wave(at.xz, vec2(-0.45, 0.89), 2.7, 1.7) + wave(at.xz, vec2(0.99, -0.14), 4.3, 2.4) * 0.7 + wave(at.xz, vec2(-0.71, -0.70), 0.43, 0.6) * 1.2;
	vec3 n = normalize(vec3(push.x, 0.0, push.y) * 0.028 * waves / (1.0 + far * 0.012) + vec3(0.0, 1.0, 0.0));
	float look = 1.0 - clamp(dot(normalize(CAMERA_POSITION_WORLD - at), n), 0.0, 1.0);
	ALBEDO = mix(colour * (1.0 + 0.6 * (1.0 - look)), mix(vec3(0.06, 0.15, 0.19), vec3(0.30, 0.42, 0.52), pow(look, 3.0)), plain); ROUGHNESS = rough + clamp(far * 0.0003, 0.0, 0.15); SPECULAR = 0.6; METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}"
static var _shader: Shader
static var _plain: bool = false
static var _in_use: Array[WeakRef] = []

static func material(kind: int = 0) -> ShaderMaterial:
	if _shader==null: _shader = Shader.new(); _shader.code = CODE
	var mat := ShaderMaterial.new(); mat.shader = _shader; var k: Array = KINDS[clampi(kind,0,2)]
	mat.set_shader_parameter("colour",k[0]); mat.set_shader_parameter("rough",k[1]); mat.set_shader_parameter("waves",k[2]); mat.set_shader_parameter("plain",1.0 if _plain else 0.0); _in_use.append(weakref(mat))
	return mat

static func set_plain(on: bool) -> void:
	if on==_plain: return
	_plain = on; _in_use = _in_use.filter(func(w: WeakRef) -> bool: return w.get_ref()!=null)
	for w: WeakRef in _in_use: (w.get_ref() as ShaderMaterial).set_shader_parameter("plain",1.0 if on else 0.0)
