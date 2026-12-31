class_name WheelDust
extends CPUParticles3D
## Soft puffs from the owner's dust and smoke pictures (step P07.13): sand behind the wheels, smoke from the
## exhaust, clouds of sand in a storm. One draw call each; the strength follows the ground, the speed and the wet.
const PICTURE := "res://assets/realism/fx/dust_smoke_1.webp" # three puffs of dust above three of smoke
const CODE := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 colour = vec3(0.4); // in light
uniform float row = 0.0;
uniform float near_fade = 5.0;
varying flat float frame;
void vertex() {
	frame = floor(fract(INSTANCE_CUSTOM.z * 0.999) * 3.0);
	vec3 across = vec3(INV_VIEW_MATRIX[0].xyz); vec3 tall = vec3(INV_VIEW_MATRIX[1].xyz);
	float size = length(MODEL_MATRIX[0].xyz); float turn = INSTANCE_CUSTOM.x; vec2 v = vec2(VERTEX.x * cos(turn) - VERTEX.y * sin(turn), VERTEX.x * sin(turn) + VERTEX.y * cos(turn)) * size;
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + across * v.x + tall * v.y, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	vec4 t = texture(pic, (vec2(frame, row) + clamp(UV, 0.015, 0.985)) / vec2(3.0, 2.0));
	ALBEDO = colour * (0.55 + 0.45 * t.r);
	ALPHA = t.a * COLOR.a * smoothstep(1.0, near_fade, -VERTEX.z);
}"
static var _shader: Shader
var strength: float = 0.0

## kind: 0 dust behind the wheels, 1 exhaust smoke, 2 sand in a storm.
static func make(kind: int, most: int) -> WheelDust:
	var d := WheelDust.new(); d.name = ["WheelDust","Exhaust","BlownSand"][kind]
	if _shader==null: _shader = Shader.new(); _shader.code = CODE
	var mat := ShaderMaterial.new(); mat.shader = _shader; mat.set_shader_parameter("pic",load(PICTURE)); mat.set_shader_parameter("row",1.0 if kind==1 else 0.0)
	var quad := QuadMesh.new(); quad.material = mat; d.mesh = quad; d.amount = most; d.local_coords = false; d.emitting = false
	d.anim_offset_min = 0.0; d.anim_offset_max = 1.0; d.angle_min = -25.0; d.angle_max = 25.0; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grow := Curve.new(); grow.add_point(Vector2(0,0.25)); grow.add_point(Vector2(1,1.0)); d.scale_amount_curve = grow
	var fade := Gradient.new(); fade.offsets = PackedFloat32Array([0.0,0.12,1.0]); fade.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,0)]); d.color_ramp = fade
	match kind:
		0: d.lifetime = 1.7; d.scale_amount_min = 1.8; d.scale_amount_max = 3.6; d.direction = Vector3.UP; d.spread = 35.0; d.initial_velocity_min = 0.5; d.initial_velocity_max = 1.6; d.gravity = Vector3(0,0.25,0); d.damping_min = 0.3; d.damping_max = 0.8
		1: d.lifetime = 1.3; d.scale_amount_min = 0.5; d.scale_amount_max = 1.1; d.direction = Vector3.UP; d.spread = 14.0; d.initial_velocity_min = 1.0; d.initial_velocity_max = 1.8; d.gravity = Vector3(0,0.5,0)
		2: d.lifetime = 3.2; d.local_coords = true; d.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; d.emission_box_extents = Vector3(26,3,30); d.scale_amount_min = 7.0; d.scale_amount_max = 14.0; d.direction = Vector3(1,0.05,0); d.spread = 8.0; d.initial_velocity_min = 7.0; d.initial_velocity_max = 13.0; d.gravity = Vector3.ZERO; mat.set_shader_parameter("near_fade",16.0)
	return d

func tint(light: Color, alpha: float) -> void:
	(mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("colour",Vector3(light.r,light.g,light.b)); color = Color(1,1,1,clampf(alpha,0.0,1.0))

## How much dust the wheels raise: loose ground, speed and dryness, nothing while standing.
static func raised(ground_dust: float, speed: float, wet: float, slip: bool = false) -> float:
	return clampf(ground_dust,0.0,1.0)*smoothstep(1.5,14.0,absf(speed))*(1.0-smoothstep(0.05,0.45,wet))*(1.3 if slip else 1.0)
