shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lamps of the traffic. UV = corner, UV2 = size in metres and kind: 0 head, 1 tail, 2 left, 3 right indicator, 4 light on the road.
instance uniform vec4 state = vec4(0.0); // night, braking, left indicator, right indicator
varying flat vec3 glow;
varying flat float flat_light;

void vertex() {
	float kind = UV2.y; flat_light = step(3.5, kind); float blink = step(0.5, fract(TIME * 1.45));
	float day = 1.0 - state.x;
	if (kind < 0.5) glow = vec3(1.0, 0.90, 0.70) * 1.5 * state.x;
	else if (kind < 1.5) glow = vec3(1.0, 0.05, 0.03) * (0.55 * state.x + state.y * (1.0 + 0.6 * day));
	else if (kind < 2.5) glow = vec3(1.0, 0.45, 0.04) * (1.2 + 0.5 * day) * state.z * blink;
	else if (kind < 3.5) glow = vec3(1.0, 0.45, 0.04) * (1.2 + 0.5 * day) * state.w * blink;
	else glow = vec3(1.0, 0.86, 0.62) * 0.30 * state.x;
	if (flat_light < 0.5) {
		vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); float far = length(at.xyz); vec3 look = at.xyz / max(far, 0.01);
		vec3 way = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float seen = smoothstep(0.02, 0.35, -dot(look, way)); glow *= seen;
		// The halo is larger at night, and never smaller than a few points of the screen, as lamps far away are.
		float size = UV2.x * (1.0 + 0.9 * state.x) + far * mix(0.0065, 0.0085, state.x);
		at.xyz -= look * 0.25; at.xy += UV * size * (seen > 0.0 && dot(glow, vec3(1.0)) > 0.001 ? 1.0 : 0.0);
		POSITION = PROJECTION_MATRIX * at; VERTEX = at.xyz;
	} else POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float r = length(UV); float light;
	if (flat_light < 0.5) { light = exp(-r * r * 9.0) + 0.28 * pow(max(0.0, 1.0 - r), 2.0); ALBEDO = (glow + vec3(0.35) * exp(-r * r * 40.0) * step(0.01, dot(glow, vec3(1.0)))) * light; }
	else { float along = UV.y * 0.5 + 0.5; light = pow(max(0.0, 1.0 - UV.x * UV.x), 2.0) * smoothstep(0.0, 0.18, along) * pow(1.0 - along, 1.2); ALBEDO = glow * light; }
}
