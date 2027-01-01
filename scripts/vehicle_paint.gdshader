shader_type spatial;
// Paint for the vehicle models. The alpha of the model's own colour says what is body paint:
// 255 = never painted (glass, tyres, lamps), 5 to 112 = area 1, 120 to 232 = area 2. The shade is kept inside.
uniform sampler2D model_picture : source_color, filter_linear_mipmap; // only for models that have one
uniform bool has_picture = false;
uniform sampler2D painting : source_color, filter_linear_mipmap, repeat_disable; // the PNG painting, see INDEX.md
uniform bool has_painting = false;
instance uniform vec4 paint_1 : source_color = vec4(1.0, 1.0, 1.0, 0.0); // alpha 0 keeps the model's own colour
instance uniform vec4 paint_2 : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 back = vec4(0.0); // flat back doors without a place of their own on the sheet: z, half width, bottom, top
uniform vec3 bus = vec3(0.0); // half length, bottom and top of the band under the windows; the sheet then holds two strips, see tools/make_own_pictures.py
varying vec2 panel_uv;
varying vec3 place;
varying float behind;

void vertex() {
	place = VERTEX; behind = NORMAL.z;
	panel_uv = has_picture ? UV2 : UV;
}

void fragment() {
	vec4 base = has_picture ? texture(model_picture, UV) : COLOR;
	vec3 col = base.rgb;
	// the paint mark is read without smoothing: a blend of two marks would mean a third area
	float a = (has_picture ? texelFetch(model_picture, ivec2(clamp(UV, 0.0, 0.9999) * vec2(textureSize(model_picture, 0))), 0).a : base.a) * 255.0;
	float shade = 1.0;
	if (a < 116.0) {
		shade = pow(clamp((a - 5.0) / 70.0, 0.0, 1.5), 2.2);
		col = mix(col, paint_1.rgb * shade, paint_1.a);
	} else if (a < 240.0) {
		shade = pow(clamp((a - 124.0) / 70.0, 0.0, 1.5), 2.2);
		col = mix(col, paint_2.rgb * shade, paint_2.a);
	}
	float out_x = abs(place.x);
	bool stripe = bus.x > 0.0 && place.y > 0.62 && place.y < 1.14 && out_x > 1.095 && out_x < 1.147; // the model's own two stripes lie over the name
	if (has_painting && bus.x > 0.0) {
		if (panel_uv.x >= 0.0 || stripe) {
			float u = clamp(place.x < 0.0 ? 0.5 + place.z / bus.x * 0.5 : 0.5 - place.z / bus.x * 0.5, 0.002, 0.998);
			float v = clamp((bus.z - place.y) / (bus.z - bus.y), 0.01, 0.99);
			vec3 p = place.y > bus.z ? textureLod(painting, vec2(0.985, 0.75), 0.0).rgb : texture(painting, vec2(u, v * 0.5 + (place.x < 0.0 ? 0.5 : 0.0))).rgb;
			col = p * mix(1.0, stripe ? 1.0 : min(shade, 1.0), 0.35);
		}
	} else if (has_painting && panel_uv.x >= 0.0) {
		vec4 p = texture(painting, panel_uv);
		col = mix(col, p.rgb * mix(1.0, min(shade, 1.0), 0.35), p.a);
	}
	if (has_painting && back.y > 0.0 && behind > 0.9 && place.z > back.x) {
		vec2 at = vec2(place.x / back.y * 0.5 + 0.5, (back.w - place.y) / (back.w - back.z));
		if (min(at.x, at.y) > 0.0 && max(at.x, at.y) < 1.0) { vec4 p = texture(painting, clamp(at, 0.006, 0.994) * 0.5 + vec2(0.0, 0.5)); col = mix(col, p.rgb, p.a); }
	}
	ALBEDO = min(col, vec3(1.0));
	ROUGHNESS = has_painting ? 0.5 : 0.8; // enamel paint shines a little
}
