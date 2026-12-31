shader_type spatial;
// Realistic vehicles: photo colour, dents and shine from pictures, body paint in any colour, road dirt.
uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_map : filter_linear_mipmap; // red = where the body paint is, green = roughness, blue = metal
uniform float mean = 0.2; // brightness of the painted area in the picture, tools/make_truck_files.py
instance uniform vec4 paint_1 : source_color = vec4(1.0, 1.0, 1.0, 0.0); // alpha 0 keeps the picture's own colour
instance uniform vec4 dirt = vec4(0.45, 0.36, 0.26, 0.0); // colour of the dirt, alpha = how much
varying vec3 place;

void vertex() { place = VERTEX; }

void fragment() {
	vec3 c = texture(colour_map, UV).rgb; vec3 orm = texture(orm_map, UV).rgb;
	float light = dot(c, vec3(0.2126, 0.7152, 0.0722)) / mean;
	float body = smoothstep(0.35, 0.75, orm.r) * paint_1.a;
	c = mix(c, paint_1.rgb * clamp(mix(1.0, light, 0.65), 0.25, 1.5), body);
	// Dirt lies thick near the ground and in streaks further up.
	float streak = texture(colour_map, place.zy * vec2(0.31, 0.07) + 0.37).g;
	float low = 1.0 - smoothstep(0.3, 0.9 + 2.6 * dirt.a, place.y + streak * 0.9);
	float d = clamp(dirt.a * (0.18 + 1.3 * low), 0.0, 0.76);
	ALBEDO = mix(c, dirt.rgb, d);
	NORMAL_MAP = texture(normal_map, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - 0.6 * d;
	METALLIC = mix(orm.b, 0.25, body) * (1.0 - d);
	ROUGHNESS = mix(mix(max(orm.g, 0.36), 0.22, body), 0.95, d);
	SPECULAR = 0.5 * (1.0 - 0.7 * d);
}
