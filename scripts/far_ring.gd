class_name FarRing
extends MeshInstance3D
## What stands on the horizon behind the land (step P07.10): cliffs, hills or a skyline, one strip that closes
## round every camera. It never comes nearer, hides behind all land, and takes its light from the haze of the hour.
const FOLDER := "res://assets/realism/far/"
## By region: strip made by tools/make_far_ring.py, times it goes round, how much air lies before it.
const RINGS := {1:["desert_ring",3,0.26]}
const CODE := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 haze = vec3(0.5); // in light
uniform float air = 0.35; // 0 clear, 1 nothing but haze
uniform float rounds = 3.0;
uniform float strength = 1.0;
void vertex() {
	vec4 at = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, 1.0);
	at.z = -at.w * 0.9999999; // as far as the sky (this renderer counts depth from 1 near to -1 far)
	POSITION = at;
}
void fragment() {
	float foot = smoothstep(0.86, 0.95, UV.y); // below the picture only haze is left
	vec4 t = texture(pic, vec2(UV.x * rounds, min(UV.y, 0.97)));
	float low = clamp((UV.y - 0.55) / 0.45, 0.0, 1.0);
	float thick = max(foot, min(1.0, air + (1.0 - air) * low * low * 0.7));
	ALBEDO = mix(t.rgb * mix(haze, vec3(dot(haze, vec3(0.3333))), 0.5) * 3.2, haze * 1.25, thick);
	ALPHA = max(t.a * step(UV.y, 1.0), foot * (1.0 - smoothstep(1.3, 1.9, UV.y))) * strength;
}"
const SIDES: int = 48
static var _ring: ArrayMesh
var region: int = -1

func _init() -> void:
	name = "FarRing"; mesh = _shape(); extra_cull_margin = 16384.0; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; visible = false
	var mat := ShaderMaterial.new(); mat.shader = Shader.new(); mat.shader.code = CODE; mat.render_priority = -110; material_override = mat

## UV.y 0 at the top of the picture, 1 at the horizon's foot, 2 below it, where only haze is left.
static func _shape() -> ArrayMesh:
	if _ring!=null: return _ring
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SIDES:
		var a: Array = []
		for k in 2:
			var turn: float = TAU*float(i+k)/SIDES
			for y in 3: a.append([Vector3(sin(turn),1.0-float(y),-cos(turn)),Vector2(float(i+k)/SIDES,y)])
		for t: int in [0,3,1,1,3,4,1,4,2,2,4,5]: st.set_uv(a[t][1]); st.add_vertex(a[t][0])
	_ring = st.commit(); return _ring

## The strip of a region; none where there is no picture. The old one leaves the memory.
func show_region(id: int) -> void:
	if id==region: return
	region = id; var mat: ShaderMaterial = material_override; mat.set_shader_parameter("pic",null); visible = RINGS.has(id)
	if not visible: return
	var pic: Texture2D = load(FOLDER+str(RINGS[id][0])+".webp"); mat.set_shader_parameter("pic",pic); mat.set_shader_parameter("rounds",float(RINGS[id][1]))
	# As high as the picture is, seen from the middle of the ring, its foot a little under the horizon.
	var high: float = tan(TAU/float(RINGS[id][1])*pic.get_height()/pic.get_width()); scale = Vector3(1,high,1); position.y = -high*0.16

## `haze` as light, `clear` 0 to 1: how much can be seen through the weather.
func light(haze: Color, share: float, clear: float) -> void:
	if not visible: return
	var c: Color = haze.srgb_to_linear()*share; var mat: ShaderMaterial = material_override
	mat.set_shader_parameter("haze",Vector3(c.r,c.g,c.b)); mat.set_shader_parameter("air",lerpf(1.0,float(RINGS[region][2]),clear)); mat.set_shader_parameter("strength",smoothstep(0.02,0.3,clear))
