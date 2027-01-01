class_name OldWall
extends Object
## The roadside wall that carries the owner's paintings and posters. Wall, painting and poster take plaster, bricks, stains and damage
## from one function of the place in the world, so a crack or a fallen piece of plaster runs on from the wall through the paint.
## His pictures themselves stay unchanged. All surfaces come from the photo kit that is in memory anyway (RealModels.KIT).

const PLASTER: int = 5
const BRICK: int = 6
const PAINTED: int = 17
const SIZE := Vector3(8.4,2.3,0.24) # the top above the zero point; it reaches 3.8 m down into the ground
const DEEP: float = 3.8
const PAINTING := Rect2(-1.3,1.12,4.3,2.15) # middle x and y, width and height on the wall

const SHARED := "shader_type spatial;
render_mode diffuse_burley;
uniform sampler2DArray kit_c : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray kit_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tone = vec3(0.80, 0.70, 0.55);
varying vec2 place; // metres along the wall and up, the same for wall, painting and poster
varying float side;
vec3 find_place(mat4 model, vec3 v) { // along, up, and which way the face counts
	vec3 at = (model * vec4(v, 1.0)).xyz; vec2 along = normalize(model[0].xz);
	float s = along.x < 0.0 ? -1.0 : 1.0;
	return vec3(dot(at.xz, along * s), -at.y, s);
}
float flakes(vec2 p) { return clamp(texture(kit_c, vec3(p, 2.0)).b * 1.648, 0.0, 1.0); } // 0 in a rust flake, 1 beside it
float cloudy(vec2 p) { return clamp(texture(kit_c, vec3(p, 2.0), 4.5).b * 1.648, 0.0, 1.0); }
// up: metres above the foot of the wall. lost: 1 where the plaster has fallen off.
vec3 bare_wall(vec2 p, float up, out float lost, out float worn) {
	float big = cloudy(p * 0.083 + 0.37); float flake = flakes(p * 0.31 + 0.11);
	worn = big;
	float low = smoothstep(0.5, 0.0, up) * 0.24 + smoothstep(2.05, 2.3, up) * 0.10 - 0.20;
	lost = 1.0 - smoothstep(0.30, 0.36, flake + (big - 0.52) * 2.6 - low);
	float rim = (1.0 - smoothstep(0.36, 0.62, flake + (big - 0.52) * 2.6 - low)) * (1.0 - lost);
	vec3 plaster = tone * texture(kit_c, vec3(p * 0.45, 5.0)).rgb * 1.648 * mix(vec3(1.0), texture(kit_c, vec3(p * 0.3 + 0.5, 17.0)).rgb * 1.648, 0.7) * mix(0.86, 1.08, big) * (1.0 - rim * 0.22);
	vec3 b = texture(kit_c, vec3(p * 0.62, 6.0)).rgb * 1.648;
	vec3 brick = mix(vec3(dot(b, vec3(0.333))), b, 0.45) * vec3(0.72, 0.52, 0.42);
	return mix(plaster, brick, lost);
}
// rain runs down from the top, damp and road dust climb up from the foot
vec3 weather(vec3 c, vec2 p, float up, float worn) {
	float run = flakes(vec2(p.x * 0.55, p.y * 0.035 + 0.3)); float top = smoothstep(0.5, 2.3, up);
	c *= 1.0 - 0.20 * top * (1.0 - smoothstep(0.25, 0.85, run));
	float foot = smoothstep(0.85, 0.0, up + (worn - 0.5) * 0.9);
	return mix(c, c * vec3(0.60, 0.55, 0.47), foot * 0.45);
}
vec3 lit(vec3 c) { return pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(1.45)); }
vec3 relief(vec2 p, float lost, float s) {
	vec2 n = mix(texture(kit_n, vec3(p * 0.45, 5.0)).rg, texture(kit_n, vec3(p * 0.62, 6.0)).rg, lost);
	return vec3(s < 0.0 ? 1.0 - n.x : n.x, n.y, 1.0);
}
"
const WALL := "varying float up;
void vertex() { vec3 f = find_place(MODEL_MATRIX, VERTEX); place = f.xy; side = f.z; up = VERTEX.y; }
void fragment() {
	float lost; float worn; vec3 c = bare_wall(place, up, lost, worn) * COLOR.rgb;
	ALBEDO = lit(weather(c, place, up, worn)); ROUGHNESS = 0.96; SPECULAR = 0.15; NORMAL_MAP = relief(place, lost, side); NORMAL_MAP_DEPTH = 1.1;
}"
## Paint on plaster: faded by the sun, chipped, ragged at its edges, gone where the plaster is gone.
const PAINT := "uniform sampler2D pic : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 spot = vec4(0.0, 1.12, 4.3, 2.15); // middle height, width and height on the wall
void vertex() { vec3 f = find_place(MODEL_MATRIX, VERTEX); place = f.xy; side = f.z; }
void fragment() {
	float up = spot.y + (0.5 - UV.y) * spot.w; float lost; float worn; vec3 wall = bare_wall(place, up, lost, worn);
	vec3 p = texture(pic, UV).rgb; float grey = dot(p, vec3(0.3, 0.59, 0.11));
	p = mix(p, vec3(grey), 0.18); p = mix(p, tone, 0.18); // sun
	p *= mix(vec3(1.0), texture(kit_c, vec3(place * 0.45, 5.0)).rgb * 1.648, 0.9) * mix(0.90, 1.06, worn);
	vec2 rim = min(UV, 1.0 - UV) * spot.zw; float edge = min(rim.x, rim.y);
	float chip = flakes(place * 0.8 + 0.43);
	float keep = smoothstep(0.0, 0.10, chip - 0.16 - (0.50 - worn) * 0.7 - 0.75 * (1.0 - smoothstep(0.0, 0.16, edge)));
	keep *= 1.0 - lost; keep = min(keep, smoothstep(0.0, 0.015, edge)) * 0.95;
	ALBEDO = lit(weather(mix(wall, p, keep), place, up, worn)); ROUGHNESS = 0.94; SPECULAR = 0.15; NORMAL_MAP = relief(place, lost, side); NORMAL_MAP_DEPTH = 1.0;
}"
## Paper on plaster: bleached, wrinkled, torn at edges and corners with a white rim of paper, water stains; what is torn off shows the real wall.
const PAPER := "uniform sampler2D pic : repeat_disable, filter_linear_mipmap_anisotropic;
void vertex() { vec3 f = find_place(MODEL_MATRIX, VERTEX); place = f.xy; side = f.z; }
void fragment() {
	vec4 t = texture(pic, UV); vec2 size = vec2(1.0, 1.5); vec2 rim = min(UV, 1.0 - UV) * size; float edge = min(rim.x, rim.y); float corner = length(rim);
	float tear = flakes(place * 0.55 + 0.71); float small = flakes(place * 1.7 + 0.2); float worn = cloudy(place * 0.11 + 0.6);
	float hold = tear * 0.7 + small * 0.3 + (worn - 0.5) * 1.2 - 0.62 * (1.0 - smoothstep(0.0, 0.13, edge)) - 0.55 * (1.0 - smoothstep(0.05, 0.34, corner)) + 0.10;
	if (hold < 0.22 || t.a < 0.5) discard;
	vec3 p = t.rgb; float grey = dot(p, vec3(0.3, 0.59, 0.11));
	p = mix(p, vec3(grey), 0.24); p = mix(p, vec3(0.80, 0.73, 0.58), 0.20);
	p = mix(vec3(0.83, 0.79, 0.70), p, smoothstep(0.235, 0.29, hold)); // the torn rim
	vec2 w = place * vec2(0.9, 0.7); float fold = texture(kit_c, vec3(w, 8.0)).g * 1.648; p *= mix(0.80, 1.04, clamp(fold, 0.0, 1.0));
	p *= mix(vec3(1.0), texture(kit_c, vec3(place * 0.45, 5.0)).rgb * 1.648, 0.6);
	float stain = flakes(vec2(place.x * 0.8 + 0.4, place.y * 0.05)); p *= 1.0 - 0.24 * (1.0 - smoothstep(0.2, 0.9, stain)) * (1.0 - UV.y * 0.6);
	ALBEDO = lit(p); ROUGHNESS = 0.9; SPECULAR = 0.2; NORMAL_MAP = relief(place, 0.0, side); NORMAL_MAP_DEPTH = 0.8;
}"

static var _shaders: Dictionary = {}
static var _mesh: ArrayMesh

static func _made(code: String) -> ShaderMaterial:
	if not _shaders.has(code): _shaders[code] = Shader.new(); (_shaders[code] as Shader).code = SHARED+code
	var mat := ShaderMaterial.new(); mat.shader = _shaders[code]
	mat.set_shader_parameter("kit_c",load(RealModels.KIT+"kit_c.webp")); mat.set_shader_parameter("kit_n",load(RealModels.KIT+"kit_n.webp")); return mat

## Is this one of the owner's pictures that belongs on a wall?
static func takes(name: String) -> bool: return name.begins_with("wall_") or name.begins_with("poster_")
static func material(name: String, pic: Texture2D) -> ShaderMaterial:
	var mat: ShaderMaterial = _made(PAINT if name.begins_with("wall_") else PAPER); mat.set_shader_parameter("pic",pic); return mat

## Body, a pillar at each end and a cap of two courses. The face towards the road lies at z 0.03.
static func mesh() -> ArrayMesh:
	if _mesh!=null: return _mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n: int = 0
	var list: Array = [[Vector3(0,(SIZE.y-DEEP)*0.5,0.15),Vector3(SIZE.x,SIZE.y+DEEP,SIZE.z),Color.WHITE],[Vector3(0,SIZE.y+0.03,0.15),Vector3(SIZE.x+0.10,0.06,0.32),Color(0.84,0.82,0.78)],[Vector3(0,SIZE.y+0.095,0.15),Vector3(SIZE.x+0.24,0.07,0.42),Color(0.78,0.76,0.72)]]
	for x: float in [-SIZE.x*0.5,SIZE.x*0.5]:
		list.append([Vector3(x,(SIZE.y+0.16-DEEP)*0.5,0.15),Vector3(0.44,SIZE.y+0.16+DEEP,0.44),Color(0.95,0.94,0.92)]); list.append([Vector3(x,SIZE.y+0.21,0.15),Vector3(0.56,0.10,0.56),Color(0.78,0.76,0.72)])
	for b: Array in list:
		for axis in 3:
			for way: float in [-1.0,1.0]:
				if axis==1 and way<0.0: continue
				var out := Vector3.ZERO; out[axis] = way; var up: Vector3 = Vector3.BACK if axis==1 else Vector3.UP; var right: Vector3 = up.cross(out)
				for q: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
					st.set_color(b[2]); st.set_normal(out); st.set_tangent(Plane(right,1.0)); st.set_uv(q); st.add_vertex(Vector3(b[0])+(out+right*q.x+up*q.y)*Vector3(b[1])*0.5)
				for i: int in [0,1,2,0,2,3]: st.add_index(n+i)
				n += 4
	st.set_material(_made(WALL)); _mesh = st.commit(); return _mesh
