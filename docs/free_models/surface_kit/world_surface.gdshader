shader_type spatial;
// One material for every model: colour comes from the mesh, detail from one shared picture stack.
// UV = metres / tile size, UV2 = the model's own shade picture (below 0: none), COLOR.rgb = paint, COLOR.a = surface * 8 + wear.
render_mode cull_disabled;
uniform sampler2DArray surface_albedo : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray surface_normal_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shade : repeat_disable, filter_linear_mipmap;
uniform float dust : hint_range(0.0, 1.0) = 0.35;
uniform float dust_height = 1.4;
uniform vec3 dust_colour = vec3(0.60, 0.51, 0.40);
const float METAL[27] = float[](0.000, 1.000, 0.350, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.250, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 0.000, 1.000, 0.000, 0.000, 0.000);
varying flat float layer;
varying flat float wear;
varying float height;
void vertex() {
	float a = floor(COLOR.a * 255.0 + 0.5);
	layer = floor(a / 8.0);
	wear = (a - layer * 8.0) / 7.0;
	height = VERTEX.y;
}
void fragment() {
	// all colours are handled as screen (sRGB) values, the way the Compatibility renderer lights them
	vec3 tint = COLOR.rgb;
	vec3 d = texture(surface_albedo, vec3(UV, layer)).rgb * 1.648;
	vec3 nr = texture(surface_normal_rough, vec3(UV, layer)).rgb;
	vec3 own = UV2.x < 0.0 ? vec3(1.0) : texture(shade, UV2).rgb * 1.878;
	// slow, soft pattern against repeats; the sharp one places chips and rust on edges
	float soft = clamp(texture(surface_albedo, vec3(UV * 0.23 + 0.17, 2.0), 4.0).b * 1.648, 0.5, 1.3);
	float r = nr.b;
	float m = METAL[int(layer)];
	vec3 c = tint * d * own * mix(1.0, soft, 0.16 * (1.0 - m));
	if (wear > 0.0) {
		float chip = texture(surface_albedo, vec3(UV * 1.9 + 0.31, 2.0)).b * 1.648;
		float bare = 1.0 - smoothstep(wear * 0.55 - 0.05, wear * 0.55 + 0.05, chip);
		c = mix(c, mix(vec3(0.34, 0.21, 0.14), vec3(0.52, 0.51, 0.50), step(0.5, wear) * soft * 0.6), bare * 0.9);
		r = mix(r, 0.72, bare);
		m = mix(m, 0.35, bare);
	}
	float dusty = dust * clamp(1.0 - height / dust_height, 0.0, 1.0) * clamp(soft, 0.35, 1.0);
	c = mix(c, dust_colour, dusty);
	r = mix(r, 0.95, dusty);
	m *= 1.0 - dusty;
	c = clamp(c, vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = 0.5;
	NORMAL_MAP = vec3(nr.rg, 1.0);
	NORMAL_MAP_DEPTH = 0.9;
}
