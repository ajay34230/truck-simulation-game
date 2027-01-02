shader_type spatial;
// Realistic vehicles: photo colour, dents and shine from pictures, body paint in any colour, road dirt.
uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_map : filter_linear_mipmap; // red = where the body paint is, green = roughness, blue = metal
uniform float mean = 0.2; // brightness of the painted area in the picture, tools/make_truck_files.py
instance uniform vec4 paint_1 : source_color = vec4(1.0, 1.0, 1.0, 0.0); // alpha 0 keeps the picture's own colour
uniform float mean_2 = 0.2; // the same behind the cab
uniform float split = 1000.0; // z behind the cab, in metres of the model file
instance uniform vec4 paint_2 : source_color = vec4(0.0); // bed or tank behind the cab, alpha 0 keeps the picture's own colour
instance uniform vec4 dirt = vec4(0.45, 0.36, 0.26, 0.0); // colour of the dirt, alpha = how much
// A painting on the flat sides and the back doors, laid on by place because the model's own picture layout has no room for one.
uniform bool has_art = false;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // sides above, back below left (tools/make_own_pictures.py)
uniform vec4 panel = vec4(0.0); // along the length from, to, bottom, top
uniform vec4 band = vec4(0.0); // strip under the windows of a bus: along the length from, to, bottom, top; shows the upper half of the sheet
uniform vec3 cloth_colour : source_color = vec3(0.56, 0.47, 0.32);
uniform vec2 finish = vec2(0.22, 0.25); // body paint: roughness, metal
uniform vec2 cloth = vec2(1000.0); // canvas cover: behind this z and above this height
uniform vec2 panes = vec2(0.0); // height of a row of windows, from, to: no body paint there
uniform vec4 cab = vec4(0.0); // painted part of the cab: along the length from, to, bottom, top; only where body paint is
varying vec3 place;
varying vec3 out_way;

void vertex() { place = VERTEX; out_way = NORMAL; }

void fragment() {
	vec3 c = texture(colour_map, UV).rgb; vec3 orm = texture(orm_map, UV).rgb;
	bool behind = place.z > split; vec4 coat = behind ? paint_2 : paint_1;
	float light = dot(c, vec3(0.2126, 0.7152, 0.0722)) / (behind ? mean_2 : mean);
	float body = smoothstep(0.35, 0.75, orm.r) * coat.a;
	if (place.z > cloth.x && place.y > cloth.y) { body = 0.0; c = cloth_colour * clamp(dot(c, vec3(0.2126, 0.7152, 0.0722)) / 0.19, 0.0, 1.6); }
	if (place.y > panes.x && place.y < panes.y) body = 0.0;
	c = mix(c, coat.rgb * clamp(mix(1.0, light, 0.65), 0.25, 1.5), body);
	float drawn = 0.0;
	if (has_art && band.y > band.x && abs(out_way.x) > 0.7 && abs(place.x) > 0.9 && place.z > band.x && place.z < band.y && place.y > band.z && place.y < band.w) {
		float along = (place.z - band.x) / (band.y - band.x); along = out_way.x > 0.0 ? 1.0 - along : along;
		c = texture(art, vec2(clamp(along, 0.003, 0.997), clamp((band.w - place.y) / (band.w - band.z), 0.01, 0.99) * 0.5)).rgb * clamp(mix(1.0, light, 0.5), 0.35, 1.2); drawn = 1.0;
	}
	if (has_art) {
		float high = (place.y - panel.z) / (panel.w - panel.z); vec2 at = vec2(-1.0);
		if (abs(out_way.x) > 0.8 && abs(place.x) > 1.08 && place.z > panel.x && place.z < panel.y) {
			// As many copies along the side as fit, cut a little above and below so that nothing is stretched. Both sides read from left to right.
			float tall = panel.w - panel.z; float copies = max(1.0, round((panel.y - panel.x) / tall / 2.25)); float one = (panel.y - panel.x) / copies;
			float along = (place.z - panel.x) / (panel.y - panel.x); along = out_way.x > 0.0 ? 1.0 - along : along;
			at = vec2(clamp(fract(along * copies), 0.004, 0.996), clamp(mix(0.925, 0.075, high), 0.0, 1.0) * 0.5);
			vec2 dx = dFdx(place.zy) / vec2(one, -2.35 * tall), dy = dFdy(place.zy) / vec2(one, -2.35 * tall);
			if (high > 0.0 && high < 1.0) { vec3 p = textureGrad(art, at, dx, dy).rgb; drawn = 1.0; c = p * clamp(mix(1.0, light, 0.55), 0.3, 1.2); }
		} else if (out_way.z > 0.8 && place.z > panel.y - 0.12 && abs(place.x) < 1.05) {
			at = vec2(place.x / 2.1 + 0.5, (mix(panel.z, panel.w, 0.91) - place.y) / 2.1);
			if (at.y > 0.0 && at.y < 1.0) { c = texture(art, clamp(at, 0.005, 0.995) * 0.5 + vec2(0.0, 0.5)).rgb * clamp(mix(1.0, light, 0.55), 0.3, 1.2); drawn = 1.0; }
		}
	}
	if (has_art && drawn < 0.5) {
		vec2 at = vec2(-1.0); float much = 1.0;
		if (panel.y > panel.x && place.z > panel.x - 0.12 && place.z < panel.y + 0.12) {
			float tall = panel.w - panel.z; float copies = max(1.0, round((panel.y - panel.x) / tall / 2.25)); float x = clamp(place.x / 2.5 + 0.5, 0.0, 1.0);
			if (out_way.y > 0.8 && place.y > panel.w - 0.12) at = vec2(fract((place.z - panel.x) / (panel.y - panel.x) * copies), x); // roof
			else if (out_way.z < -0.8 && place.z < panel.x + 0.12 && place.y > panel.z) at = vec2(0.75 - 0.5 * x, clamp((panel.w - place.y) / tall, 0.0, 1.0)); // wall behind the cab
		}
		if (cab.y > cab.x && place.z > cab.x && place.z < cab.y) {
			float wide = cab.y - cab.x; float tall = cab.w - cab.z; float along = (place.z - cab.x) / wide;
			if (abs(out_way.x) > 0.7 && place.y > cab.z && place.y < cab.w) { along = out_way.x > 0.0 ? 1.0 - along : along; at = vec2(0.5 + (along - 0.5) * min(1.0, wide / tall * 0.5), (cab.w - place.y) / tall); }
			else if (out_way.y > 0.6 && place.y > cab.w - 0.5) at = vec2(0.5 - (place.x / 2.3) * 0.96, along);
			much = smoothstep(0.35, 0.75, orm.r);
		}
		if (at.x >= 0.0) {
			vec2 dx = dFdx(place.xy + place.zz) * 0.12, dy = dFdy(place.xy + place.zz) * 0.12;
			vec3 p = textureGrad(art, vec2(clamp(at.x, 0.004, 0.996), clamp(at.y, 0.004, 0.996) * 0.5), dx, dy).rgb; drawn = much; c = mix(c, p * clamp(mix(1.0, light, 0.5), 0.35, 1.25), much);
		}
	}
	// Dirt lies thick near the ground and in streaks further up.
	float streak = texture(colour_map, place.zy * vec2(0.31, 0.07) + 0.37).g;
	float low = 1.0 - smoothstep(0.3, 0.9 + 2.6 * dirt.a, place.y + streak * 0.9);
	float d = clamp(dirt.a * (0.18 + 1.3 * low), 0.0, 0.76);
	ALBEDO = mix(c, dirt.rgb, d);
	NORMAL_MAP = texture(normal_map, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - 0.6 * d;
	METALLIC = mix(mix(orm.b, finish.y, body), 0.0, drawn) * (1.0 - d);
	ROUGHNESS = mix(mix(mix(max(orm.g, 0.36), finish.x, body), 0.38, drawn), 0.95, d);
	SPECULAR = 0.5 * (1.0 - 0.7 * d);
}
