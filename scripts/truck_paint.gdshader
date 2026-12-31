shader_type spatial;
// Realistic vehicles: photo colour, dents and shine from pictures, body paint in any colour, road dirt.
uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_map : filter_linear_mipmap; // red = where the body paint is, green = roughness, blue = metal
uniform float mean = 0.2; // brightness of the painted area in the picture, tools/make_truck_files.py
instance uniform vec4 paint_1 : source_color = vec4(1.0, 1.0, 1.0, 0.0); // alpha 0 keeps the picture's own colour
instance uniform vec4 dirt = vec4(0.45, 0.36, 0.26, 0.0); // colour of the dirt, alpha = how much
// A painting on the flat sides and the back doors, laid on by place because the model's own picture layout has no room for one.
uniform bool has_art = false;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // sides above, back below left (tools/make_own_pictures.py)
uniform vec4 panel = vec4(0.0); // along the length from, to, bottom, top
varying vec3 place;
varying vec3 out_way;

void vertex() { place = VERTEX; out_way = NORMAL; }

void fragment() {
	vec3 c = texture(colour_map, UV).rgb; vec3 orm = texture(orm_map, UV).rgb;
	float light = dot(c, vec3(0.2126, 0.7152, 0.0722)) / mean;
	float body = smoothstep(0.35, 0.75, orm.r) * paint_1.a;
	c = mix(c, paint_1.rgb * clamp(mix(1.0, light, 0.65), 0.25, 1.5), body);
	float drawn = 0.0;
	if (has_art) {
		float high = (place.y - panel.z) / (panel.w - panel.z); vec2 at = vec2(-1.0);
		if (abs(out_way.x) > 0.8 && abs(place.x) > 1.08 && place.z > panel.x && place.z < panel.y) {
			// Two copies along the side, cut a little above and below so that nothing is stretched. Both sides read from left to right.
			float along = (place.z - panel.x) / (panel.y - panel.x); along = out_way.x > 0.0 ? 1.0 - along : along;
			at = vec2(clamp(fract(along * 2.0), 0.004, 0.996), clamp(mix(0.925, 0.075, high), 0.0, 1.0) * 0.5);
			vec2 dx = dFdx(place.zy) / vec2(6.03, -6.3), dy = dFdy(place.zy) / vec2(6.03, -6.3);
			if (high > 0.0 && high < 1.0) { vec3 p = textureGrad(art, at, dx, dy).rgb; drawn = 1.0; c = p * clamp(mix(1.0, light, 0.55), 0.3, 1.2); }
		} else if (out_way.z > 0.8 && place.z > panel.y - 0.12 && abs(place.x) < 1.05) {
			at = vec2(place.x / 2.1 + 0.5, (3.62 - place.y) / 2.1);
			if (at.y > 0.0 && at.y < 1.0) { c = texture(art, clamp(at, 0.005, 0.995) * 0.5 + vec2(0.0, 0.5)).rgb * clamp(mix(1.0, light, 0.55), 0.3, 1.2); drawn = 1.0; }
		}
	}
	// Dirt lies thick near the ground and in streaks further up.
	float streak = texture(colour_map, place.zy * vec2(0.31, 0.07) + 0.37).g;
	float low = 1.0 - smoothstep(0.3, 0.9 + 2.6 * dirt.a, place.y + streak * 0.9);
	float d = clamp(dirt.a * (0.18 + 1.3 * low), 0.0, 0.76);
	ALBEDO = mix(c, dirt.rgb, d);
	NORMAL_MAP = texture(normal_map, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - 0.6 * d;
	METALLIC = mix(mix(orm.b, 0.25, body), 0.0, drawn) * (1.0 - d);
	ROUGHNESS = mix(mix(mix(max(orm.g, 0.36), 0.22, body), 0.38, drawn), 0.95, d);
	SPECULAR = 0.5 * (1.0 - 0.7 * d);
}
