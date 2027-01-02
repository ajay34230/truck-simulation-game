class_name GroundLook
extends RefCounted
## Real land and road surfaces of a region (steps P07.2 to P07.7). A region without a line in SETS keeps its plain
## colours. The meshes only say what is land: `land()` puts that into the alpha of the vertex colour; everything
## else in the same mesh (lines, barriers) stays painted. The picture never decides the grip: that is RoadSurface.
const FOLDER := "res://assets/realism/ground/"
## Layers in the order of tools/make_ground_set.py: name, metres one picture covers, mean colour in light.
const DESERT := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],
	["sandy_gravel",4.0,Vector3(0.325,0.174,0.087)],["sand",7.0,Vector3(0.227,0.174,0.110)],["cracked_earth",5.0,Vector3(0.634,0.405,0.225)],["red_rock",9.0,Vector3(0.232,0.146,0.084)]]
const VILLAGES := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["meadow",4.0,Vector3(0.345,0.321,0.120)],["grass_soil",3.0,Vector3(0.238,0.218,0.079)],["field_soil",4.0,Vector3(0.154,0.125,0.079)],["grey_cliff",7.0,Vector3(0.274,0.270,0.260)]]
const CANYON_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["red_laterite",4.0,Vector3(0.132,0.050,0.028)],["red_mud",4.0,Vector3(0.160,0.059,0.023)],["sandy_gravel",4.0,Vector3(0.325,0.174,0.087)],["red_rock",9.0,Vector3(0.232,0.146,0.084)]]
const COAST_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["meadow",4.0,Vector3(0.345,0.321,0.120)],["coast_ground",4.0,Vector3(0.227,0.174,0.110)],["beach",9.0,Vector3(0.282,0.238,0.195)],["rock_pale",6.0,Vector3(0.400,0.340,0.272)]]
const HILLS_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["clover",2.5,Vector3(0.120,0.217,0.023)],["forest_floor",3.5,Vector3(0.291,0.249,0.119)],["red_laterite",4.0,Vector3(0.132,0.050,0.028)],["grey_cliff",7.0,Vector3(0.274,0.270,0.260)]]
const FOREST_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["forest_floor",3.5,Vector3(0.291,0.249,0.119)],["clover",2.5,Vector3(0.120,0.217,0.023)],["field_soil",4.0,Vector3(0.154,0.125,0.079)],["grey_cliff",7.0,Vector3(0.274,0.270,0.260)]]
const HIMALAYA_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["meadow",4.0,Vector3(0.345,0.321,0.120)],["forest_floor",3.5,Vector3(0.291,0.249,0.119)],["sandy_gravel",4.0,Vector3(0.325,0.174,0.087)],["cliff_brown",7.0,Vector3(0.232,0.146,0.084)]]
const SNOW_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["snow",8.0,Vector3(0.383,0.381,0.392)],["snow_soil",4.0,Vector3(0.341,0.331,0.339)],["rock_pale",6.0,Vector3(0.400,0.340,0.272)]]
const CITY_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["old_concrete",5.0,Vector3(0.201,0.170,0.116)],["grey_slabs",4.0,Vector3(0.240,0.220,0.180)],["field_soil",4.0,Vector3(0.154,0.125,0.079)],["grey_cliff",7.0,Vector3(0.274,0.270,0.260)]]
const INDUSTRY_LAND := [["asphalt",3.5,Vector3(0.101,0.081,0.062)],["asphalt_worn",5.0,Vector3(0.068,0.041,0.027)],["gravel_road",3.5,Vector3(0.192,0.099,0.051)],["old_concrete",5.0,Vector3(0.201,0.170,0.116)],["sandy_gravel",4.0,Vector3(0.325,0.174,0.087)],["field_soil",4.0,Vector3(0.154,0.125,0.079)],["grey_cliff",7.0,Vector3(0.274,0.270,0.260)]]
## By region: file, layers, land (most of it, between, patches, steep), how much the old colour still tints it,
## colour of the land in light, and how much loose sand lies on the road.
const SETS := {1:{"file":"desert","layers":DESERT,"land":["sandy_gravel","sand","cracked_earth","red_rock"],"tint":0.18,"earth":Vector3(0.56,0.405,0.280),"rock":Vector3(0.50,0.315,0.205),"loose":1.0},
	5:{"file":"villages","layers":VILLAGES,"land":["meadow","grass_soil","field_soil","grey_cliff"],"tint":0.46,"earth":Vector3(0.360,0.345,0.225),"rock":Vector3(0.340,0.300,0.240),"loose":0.45,"roads":{"dirt":["gravel_road",Vector3(0.400,0.325,0.250),0.0,0.6],"gravel":["gravel_road",Vector3(0.300,0.255,0.210),0.0,0.5]}},
	7:{"file":"canyon","layers":CANYON_LAND,"land":["red_laterite","red_mud","sandy_gravel","red_rock"],"tint":0.1,"earth":Vector3(0.520,0.345,0.235),"rock":Vector3(0.46,0.27,0.17),"loose":1.0,"roads":{"dirt":["gravel_road",Vector3(0.40,0.27,0.18),0.0,0.7],"gravel":["gravel_road",Vector3(0.38,0.27,0.19),0.0,0.6]}},
	6:{"file":"coast","layers":COAST_LAND,"land":["meadow","coast_ground","beach","rock_pale"],"tint":0.45,"earth":Vector3(0.323,0.366,0.212),"rock":Vector3(0.326,0.270,0.205),"loose":0.7},
	9:{"file":"hills","layers":HILLS_LAND,"land":["clover","forest_floor","red_laterite","grey_cliff"],"tint":0.25,"earth":Vector3(0.300,0.350,0.160),"rock":Vector3(0.30,0.30,0.24),"loose":0.35,"roads":{"wet":["asphalt",Vector3(0.24,0.25,0.245),0.5,0.4],"gravel":["gravel_road",Vector3(0.30,0.25,0.19),0.0,0.5]}},
	3:{"file":"forest","layers":FOREST_LAND,"land":["forest_floor","clover","field_soil","grey_cliff"],"tint":0.28,"earth":Vector3(0.300,0.300,0.170),"rock":Vector3(0.27,0.27,0.22),"loose":0.5,"roads":{"mud":["gravel_road",Vector3(0.27,0.20,0.14),0.0,0.6],"gravel":["gravel_road",Vector3(0.28,0.22,0.16),0.0,0.5]}},
	0:{"file":"himalaya","layers":HIMALAYA_LAND,"land":["meadow","forest_floor","sandy_gravel","cliff_brown"],"tint":0.28,"earth":Vector3(0.330,0.335,0.215),"rock":Vector3(0.36,0.32,0.27),"loose":0.3},
	2:{"file":"city","layers":CITY_LAND,"land":["field_soil","old_concrete","grey_slabs","grey_cliff"],"tint":0.10,"earth":Vector3(0.460,0.415,0.345),"rock":Vector3(0.330,0.320,0.300),"loose":0.25},
	8:{"file":"industry","layers":INDUSTRY_LAND,"land":["sandy_gravel","old_concrete","field_soil","grey_cliff"],"tint":0.10,"earth":Vector3(0.430,0.380,0.310),"rock":Vector3(0.330,0.310,0.280),"loose":0.45},
	4:{"file":"snow","layers":SNOW_LAND,"land":["snow","snow","snow","rock_pale"],"tint":0.1,"earth":Vector3(0.74,0.78,0.84),"rock":Vector3(0.46,0.47,0.49),"loose":1.2,"roads":{"snow":["snow",Vector3(0.66,0.70,0.75),0.0,0.5],"ice":["snow",Vector3(0.48,0.57,0.64),0.0,0.2],"gravel":["snow_soil",Vector3(0.60,0.62,0.64),0.0,0.6],"asphalt":["asphalt",Vector3(0.36,0.38,0.40),0.5,1.3]}}}
## What each driving surface looks like: the layer, its colour in light, how much of it is worn, and how much sand lies on it.
const ROADS := {"asphalt":["asphalt",Vector3(0.330,0.318,0.300),0.35,0.6],"damaged_asphalt":["asphalt_worn",Vector3(0.300,0.284,0.262),1.0,0.8],"sand":["asphalt",Vector3(0.340,0.312,0.272),0.55,1.3],
	"concrete":["asphalt",Vector3(0.440,0.420,0.385),0.15,0.5],"gravel":["gravel_road",Vector3(0.360,0.262,0.180),0.0,0.7],"dirt":["gravel_road",Vector3(0.420,0.285,0.180),0.0,0.8],"rocky":["gravel_road",Vector3(0.340,0.245,0.170),0.0,0.5],
	"wet":["asphalt",Vector3(0.24,0.25,0.245),0.5,0.4],"mud":["gravel_road",Vector3(0.27,0.20,0.14),0.0,0.6],"snow":["asphalt",Vector3(0.66,0.70,0.75),0.0,0.5],"ice":["asphalt",Vector3(0.48,0.57,0.64),0.0,0.2]}
const CODE := "shader_type spatial;
render_mode cull_disabled;
uniform sampler2DArray pic_c : repeat_enable, filter_linear_mipmap_anisotropic; // turned into light by to_light: this renderer does not do it for stacked pictures
uniform sampler2DArray pic_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray pic_orm : repeat_enable, filter_linear_mipmap;
uniform vec4 kinds[8]; // mean colour, metres
uniform bool is_road = false;
uniform int road = 0;
uniform vec3 road_colour = vec3(0.1);
uniform float worn = 0.0;
uniform float loose = 0.0;
uniform ivec4 land = ivec4(0);
uniform vec3 earth = vec3(0.4);
uniform vec3 rock = vec3(0.3);
uniform float tint = 0.2;
uniform float wet = 0.0;
uniform int detail = 2;
varying vec3 at;
varying vec3 up;
varying vec4 paint;
vec3 to_light(vec3 c) { return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; mat3 m = mat3(MODEL_MATRIX); up = m * (NORMAL / vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2]))); // right for flattened heaps too
	paint = vec4(to_light(COLOR.rgb), COLOR.a);
}
// Colour of a layer over its mean, so that every surface can take the colour of the place.
vec3 grain(vec2 p, int k) { return to_light(texture(pic_c, vec3(p / kinds[k].w, float(k))).rgb) / kinds[k].rgb; }
// What the water shows of a grey sky: little from above, much at a flat angle. Lit like the land, so it is dark at night.
vec3 sheen(vec3 c, vec3 n_, vec3 eye, float pool, float wet_) {
	float flat_ = pow(1.0 - clamp(dot(n_, eye), 0.0, 1.0), 2.6);
	return mix(c, vec3(0.50, 0.54, 0.58), clamp(flat_ * mix(0.42 * wet_, 0.95, pool) + 0.10 * pool, 0.0, 0.9));
}
float puddle(float mid, float big, float side, float worn_, float wet_) {
	float ruts = 1.0 - smoothstep(0.05, 0.20, abs(abs(side - 0.5) - 0.21)); float rim = smoothstep(0.78, 0.96, side) * (1.0 - smoothstep(1.0, 1.04, side));
	float low = (1.0 - mid) * 1.5 + (1.0 - big) * 0.7 + ruts * 0.16 + rim * 0.22 + worn_ * 0.10;
	return smoothstep(0.0, 0.10, low - mix(0.80, 0.42, smoothstep(0.15, 1.0, wet_))) * smoothstep(0.05, 0.25, wet_);
}
void fragment() {
	vec3 n = normalize(up); if (!FRONT_FACING) n = -n;
	vec3 face = abs(normalize(cross(dFdx(at), dFdy(at)))); // the real slope, without the soft shading
	if (!is_road && paint.a > 0.75) {
		ALBEDO = paint.rgb; ROUGHNESS = 0.9;
		// Painted lines on the road lie under blown sand here and there and are rubbed thin.
		if (n.y > 0.8 && road_colour.r > 0.0) {
			float d = to_light(textureLod(pic_c, vec3(at.zx / 47.0, float(land.x)), 4.0).rgb).g / kinds[land.x].g; vec3 s = grain(at.xz, land.y);
			ALBEDO = mix(ALBEDO * (0.80 + 0.2 * s.g), earth * s, smoothstep(0.98, 1.16, d + (s.r - 1.0) * 0.25) * min(loose, 1.0) * 0.92);
		}
	}
	else {
		// Big soft patches out of the pictures themselves: no two places repeat within sight.
		float big = to_light(textureLod(pic_c, vec3(at.xz / 163.0, float(land.y)), 4.5).rgb).g / kinds[land.y].g;
		float mid = to_light(textureLod(pic_c, vec3(at.zx / 47.0, float(land.x)), 4.0).rgb).g / kinds[land.x].g;
		float far = length(at - CAMERA_POSITION_WORLD);
		vec3 colour; vec3 shine = vec3(1.0, 0.9, 0.0); float soft = 1.0; int kind; vec2 p = at.xz; bool wall = false;
		if (is_road) {
			kind = road;
			float side = abs(UV.x);
			vec3 g = grain(p, road);
			float old = max(worn * smoothstep(0.86, 1.12, big * 0.6 + mid * 0.4), UV.y * smoothstep(0.70, 0.95, mid * 0.5 + 0.5 * smoothstep(1.0, 0.4, side)));
			g = mix(g, grain(p, 1), old); g = mix(g, vec3(dot(g, vec3(0.333))), 0.75);
			// Two darker lines where tyres roll, in each lane.
			float lane = abs(side - 0.5); float rolled = 1.0 - smoothstep(0.05, 0.17, abs(lane - 0.21));
			colour = road_colour * g * (1.0 - 0.13 * rolled) * mix(1.0, mid, 0.25) * (1.0 - 0.22 * old);
			// Sand blown in from both edges and lying in thin veils.
			float veil = loose * clamp(smoothstep(0.88, 1.05, side + (mid - 1.04) * 1.15 + (grain(p, land.y).r - 1.0) * 0.22) * 0.95 + smoothstep(1.12, 1.45, big) * 0.22 * (1.0 - rolled), 0.0, 0.95);
			colour = mix(colour, earth * grain(p, land.y), veil);
			if (veil > 0.6) kind = land.y;
			soft = smoothstep(0.0, 0.25, abs(veil - 0.6));
		} else if (paint.a > max(0.10, 0.25 + (mid - 1.0) * 0.45 + (grain(p, land.x).r - 1.0) * 0.12)) {
			kind = 2; colour = road_colour * grain(p, 2) * mix(0.85, 1.15, clamp(mid - 0.5, 0.0, 1.0));
			colour = mix(colour, earth * grain(p, land.x), smoothstep(1.0, 1.25, big + (mid - 1.0) * 0.4) * 0.8);
		} else {
			float steep = 1.0 - smoothstep(0.46, 0.64, (UV.x > 0.5 ? face.y : mix(face.y, abs(normalize(up).y), 0.8)) + (mid - 1.0) * 0.12);
			// The cut bank beside the road (UV.x = 1, UV.y = 0 at its foot, 1 on top): sand lies heaped at the foot and runs over the top.
			if (UV.x > 0.5) {
				float rough = (mid - 1.0) * 0.9 + (grain(face.x > face.z ? at.zy : at.xy, land.y).r - 1.0) * 0.35 + 0.16 * sin((at.x + at.z) * 0.55) + 0.09 * sin((at.x - at.z) * 1.7);
				steep *= smoothstep(0.16, 0.50, UV.y + rough * 0.7) * (1.0 - smoothstep(0.66, 0.98, UV.y + rough * 0.8));
			}
			wall = steep > 0.5;
			if (UV.x > 0.5 && !is_road && face.y < 0.75) p = face.x > face.z ? at.zy : at.xy;
			float between = smoothstep(0.90, 1.12, big + (mid - 1.0) * 0.5);
			vec3 g = mix(grain(p, land.x), grain(p, land.y), between);
			// Further off a second, much larger print of the same ground takes over, so that no pattern shows.
			if (detail > 0 && far > 18.0) g = mix(g, grain(p.yx * 0.173, land.x), smoothstep(18.0, 70.0, far) * 0.8);
			float dry = smoothstep(1.06, 1.26, big * 0.5 + (2.0 - mid) * 0.5) * 0.7;
			g = mix(g, grain(p, land.z), dry);
			kind = between > 0.5 ? land.y : land.x; if (dry > 0.4) kind = land.z;
			colour = earth * g * mix(0.86, 1.14, clamp(big - 0.5, 0.0, 1.0));
			if (steep > 0.01) {
				vec2 q = face.x > face.z ? at.zy : at.xy;
				if (wall) { kind = land.w; p = q; }
				vec3 stone = grain(q, land.w);
				// High faces: further off a much larger print takes over and the layers of the rock show, so that no pattern does.
				if (far > 14.0) {
					float away = smoothstep(14.0, 55.0, far);
					stone = mix(stone, grain(q.yx * 0.137 + vec2(0.31, 0.17), land.w) * mix(0.72, 1.28, smoothstep(0.6, 1.4, mid)), away * 0.86);
					stone *= 1.0 + away * 0.16 * sin(at.y * 0.42 + mid * 7.0 + (at.x + at.z) * 0.03);
				}
				colour = mix(colour, rock * stone, steep);
			}
			colour = mix(colour, colour * paint.rgb / max(dot(paint.rgb, vec3(0.333)), 0.02), tint);
		}
		if (detail > 0 && far < 90.0) {
			vec3 b = texture(pic_n, vec3(p / kinds[kind].w, float(kind))).rgb * 2.0 - 1.0;
			float k = 1.0 - smoothstep(45.0, 90.0, far);
			vec3 push = wall || (UV.x > 0.5 && !is_road) ? (face.x > face.z ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0)) : vec3(b.x, 0.0, -b.y);
			n = normalize(n + push * k * soft);
		}
		if (detail > 1 && far < 60.0) shine = mix(texture(pic_orm, vec3(p / kinds[kind].w, float(kind))).rgb, shine, smoothstep(30.0, 60.0, far));
		ALBEDO = colour * mix(vec3(1.0), is_road ? vec3(0.64, 0.67, 0.71) : vec3(0.72), wet);
		AO = shine.r; ROUGHNESS = mix(shine.g, is_road ? 0.22 : 0.55, wet); SPECULAR = 0.4;
		// Water stands where the road is low and worn; it goes last when the road dries.
		if (is_road && wet > 0.02) {
			float pool = puddle(mid, big, abs(UV.x), worn, wet);
			n = normalize(mix(n, vec3(0.0, 1.0, 0.0), pool * 0.96)); ALBEDO = sheen(ALBEDO, n, normalize(CAMERA_POSITION_WORLD - at), pool, wet); ROUGHNESS = mix(ROUGHNESS, 0.17, pool); SPECULAR = mix(SPECULAR, 0.6, pool); AO = mix(AO, 1.0, pool);
		}
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}"
static var _shader: Shader
## The painted road of a region without real ground: its colours stay, but rain darkens it, makes it shine and leaves puddles.
const PLAIN_ROAD := "shader_type spatial;
render_mode cull_disabled;
uniform float wet = 0.0;
varying vec3 at;
float dot_(vec2 c) { c = fract(c * vec2(0.1031, 0.1130)); c += dot(c, c.yx + 33.33); return fract((c.x + c.y) * c.x * 7.0); }
float lump(vec2 q) { vec2 c = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(dot_(c), dot_(c + vec2(1, 0)), f.x), mix(dot_(c + vec2(0, 1)), dot_(c + vec2(1, 1)), f.x), f.y); }
// What the water shows of a grey sky: little from above, much at a flat angle. Lit like the land, so it is dark at night.
vec3 sheen(vec3 c, vec3 n_, vec3 eye, float pool, float wet_) {
	float flat_ = pow(1.0 - clamp(dot(n_, eye), 0.0, 1.0), 2.6);
	return mix(c, vec3(0.50, 0.54, 0.58), clamp(flat_ * mix(0.42 * wet_, 0.95, pool) + 0.10 * pool, 0.0, 0.9));
}
float puddle(float mid, float big, float side, float worn_, float wet_) {
	float ruts = 1.0 - smoothstep(0.05, 0.20, abs(abs(side - 0.5) - 0.21)); float rim = smoothstep(0.78, 0.96, side) * (1.0 - smoothstep(1.0, 1.04, side));
	float low = (1.0 - mid) * 1.5 + (1.0 - big) * 0.7 + ruts * 0.16 + rim * 0.22 + worn_ * 0.10;
	return smoothstep(0.0, 0.10, low - mix(0.80, 0.42, smoothstep(0.15, 1.0, wet_))) * smoothstep(0.05, 0.25, wet_);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = COLOR.rgb; // this renderer takes painted colours as they are, like the plain material did
	ALBEDO = c; ROUGHNESS = 1.0;
	if (wet > 0.02) {
		float mid = 0.58 + 0.84 * (0.7 * lump(at.xz / 5.5) + 0.3 * lump(at.zx / 1.9)); float big = 0.5 + lump(at.xz / 31.0);
		float pool = puddle(mid, big, abs(UV.x), 0.5, wet);
		ALBEDO = c * mix(vec3(1.0), vec3(0.52, 0.55, 0.59), wet);
		ALBEDO = sheen(ALBEDO, vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - at), pool, wet);
		ROUGHNESS = mix(mix(1.0, 0.36, wet), 0.17, pool); SPECULAR = mix(0.5, 0.65, pool);
		if (pool > 0.01) NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), pool * 0.96));
	}
}"
static func plain_road() -> ShaderMaterial:
	var mat := ShaderMaterial.new(); mat.shader = Shader.new(); mat.shader.code = PLAIN_ROAD; return mat

static var detail: int = 2
static var _in_use: Array[WeakRef] = []

static func has(region: int) -> bool: return SETS.has(region) and ResourceLoader.exists(FOLDER+str(SETS[region].file)+"_c.webp")

const YARD: float = 0.5
## Trodden ground of a yard: gravel in the colour of the place.
static func yard(c: Color) -> Color: return Color(c.r,c.g,c.b,YARD)
## A vertex colour that means: this is land.
static func land(c: Color) -> Color: return Color(c.r,c.g,c.b,0.0)

static func material(region: int, road_surface: String = "") -> ShaderMaterial:
	if not has(region): return null
	if _shader==null: _shader = Shader.new(); _shader.code = CODE
	var set: Dictionary = SETS[region]; var names: Array = set.layers.map(func(l: Array) -> String: return l[0]); var mat := ShaderMaterial.new(); mat.shader = _shader
	mat.set_shader_parameter("pic_c",load(FOLDER+str(set.file)+"_c.webp")); mat.resource_name = str(set.file); _dress(mat); _in_use.append(weakref(mat))
	var kinds := PackedVector4Array()
	for l: Array in set.layers: kinds.append(Vector4(l[2].x,l[2].y,l[2].z,l[1]))
	while kinds.size()<8: kinds.append(Vector4(1,1,1,4))
	mat.set_shader_parameter("kinds",kinds); mat.set_shader_parameter("land",Vector4i(names.find(set.land[0]),names.find(set.land[1]),names.find(set.land[2]),names.find(set.land[3])))
	mat.set_shader_parameter("earth",set.earth); mat.set_shader_parameter("rock",set.rock); mat.set_shader_parameter("tint",set.tint); mat.set_shader_parameter("road_colour",set.get("roads",{}).get("gravel",ROADS.gravel)[1])
	if not road_surface.is_empty():
		var road: Array = set.get("roads",{}).get(road_surface,ROADS.get(road_surface,ROADS.asphalt))
		mat.set_shader_parameter("is_road",true); mat.set_shader_parameter("road",maxi(0,names.find(road[0]))); mat.set_shader_parameter("road_colour",road[1]); mat.set_shader_parameter("worn",road[2]); mat.set_shader_parameter("loose",float(set.loose)*float(road[3]))
	return mat

## 0 colour alone, 1 with bumps, 2 with shine and dark corners too. Pictures that are not drawn leave the memory.
static func set_detail(level: int) -> void:
	detail = clampi(level,0,2)
	_in_use = _in_use.filter(func(w: WeakRef) -> bool: return w.get_ref()!=null)
	for w: WeakRef in _in_use: _dress(w.get_ref())

static func _dress(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("detail",detail)
	mat.set_shader_parameter("pic_n",load(FOLDER+mat.resource_name+"_n.webp") if detail>0 else null)
	mat.set_shader_parameter("pic_orm",load(FOLDER+mat.resource_name+"_orm.webp") if detail>1 else null)
