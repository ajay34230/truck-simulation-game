class_name ServiceLook
extends Node3D
## How a service centre looks from near: concrete floor and yard, walls in the colours of the region, lamps, tools,
## and what is seen of the work: water, sparks, paint mist, a wheel that comes off. Child of service_centre.gd, so it
## costs nothing away from a centre. The hall itself is drawn with the road (service_hall.gd).
const Hall = preload("res://scripts/service_hall.gd")
## Region: walls outside, lower band inside.
const COLOURS: Array = [["#5f7f96","#41637c"],["#b9734a","#8a4f2f"],["#3f6f9e","#2c5179"],["#5d7a52","#40593a"],["#a8433a","#7d2f29"],["#c29a4c","#7c6a36"],["#4b94a0","#2f6d78"],["#a65a3c","#74402b"],["#8a8f94","#c27a2c"],["#6a8f5f","#3f6a55"]]
const HALL := "shader_type spatial;
render_mode cull_disabled; // the walls are single sheets, seen from both sides
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D worn : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 wall : source_color = vec3(0.3);
uniform vec3 band : source_color = vec3(0.2);
uniform float snow = 0.0;
varying vec3 place; varying vec3 way;
void vertex() { place = VERTEX; way = NORMAL; }
void fragment() {
	vec3 c = texture(picture, UV).rgb; float light = dot(c, vec3(0.2126, 0.7152, 0.0722));
	bool up = way.y > 0.35 && FRONT_FACING; bool inside = !FRONT_FACING || way.y < -0.7;
	vec2 at = abs(way.x) > abs(way.z) ? place.zy : place.xy; if (abs(way.y) > 0.6) at = place.xz;
	float old = clamp(dot(texture(worn, at * 0.21).rgb, vec3(0.33)) / 0.30, 0.45, 1.5);
	float sheet = 1.0 - smoothstep(0.30, 0.50, light); // the white frames and doors stay white
	float ribs = abs(way.y) < 0.5 ? 0.86 + 0.14 * sin(at.x * 52.0) : 0.90 + 0.10 * sin(place.z * 30.0);
	ribs = mix(ribs, 0.9, clamp(fwidth(at.x) * 14.0, 0.0, 1.0));
	vec3 coat = wall;
	if (inside) { coat = place.y < 1.28 ? band : vec3(0.66, 0.65, 0.59); if (abs(place.y - 1.30) < 0.035) coat = vec3(0.75, 0.52, 0.10); }
	if (up) coat = mix(vec3(0.30, 0.31, 0.32), wall, 0.25);
	float low = inside ? 0.0 : 1.0 - smoothstep(0.0, 0.9, place.y); // splashed mud at the foot of the walls
	c = mix(c * mix(1.0, old, 0.35), coat * ribs * mix(1.0, old, inside ? 0.25 : 0.38), sheet);
	c = mix(c, vec3(0.20, 0.14, 0.09) * old, low * 0.55);
	if (up && snow > 0.5) c = mix(c, vec3(0.80, 0.84, 0.90), smoothstep(0.5, 0.9, old));
	ALBEDO = c; ROUGHNESS = 0.72; METALLIC = 0.0; SPECULAR = 0.35;
}"
static var _coat: ShaderMaterial

## Puts the colours of this region on the hall. All halls share one model and only one region is open.
static func paint_hall(region: int) -> void:
	var mesh: Mesh = SceneKit.parts("workshop/service_hall")[0][0]
	if _coat==null:
		var own: Material = mesh.surface_get_material(0); _coat = ShaderMaterial.new(); _coat.shader = Shader.new(); _coat.shader.code = HALL
		if own is BaseMaterial3D: _coat.set_shader_parameter("picture",(own as BaseMaterial3D).albedo_texture)
		_coat.set_shader_parameter("worn",load("res://assets/realism/ground/workshop_c.webp"))
	var bench: Material = (SceneKit.parts("workshop/workbench")[0][0] as Mesh).surface_get_material(0)
	if bench is BaseMaterial3D: (bench as BaseMaterial3D).albedo_color = Color(0.58,0.56,0.55) # its wood is too bright an orange
	if mesh.surface_get_material(0)!=_coat: mesh.surface_set_material(0,_coat)
	var c: Array = COLOURS[clampi(region,0,COLOURS.size()-1)]; _coat.set_shader_parameter("wall",Color(c[0])); _coat.set_shader_parameter("band",Color(c[1])); _coat.set_shader_parameter("snow",1.0 if region==4 else 0.0)

## Files are fetched beside the game, so that passing a centre never stops it. True once all are there.
const FILES: Array[String] = ["res://assets/realism/ground/workshop_c.webp","res://assets/realism/ground/workshop_n.webp","res://assets/realism/models/portable_generator.glb","res://assets/realism/models/blue_steel_barrel.glb","res://assets/realism/models/red_metal_jerrycan.glb",
	"res://assets/realism/models/stacked_tire_pile.glb","res://assets/realism/models/wooden_pallet.glb","res://assets/realism/models/wooden_crate.glb"]
static var _held: Dictionary = {}
static func loaded() -> bool:
	for f: String in FILES:
		if _held.has(f): continue
		match ResourceLoader.load_threaded_get_status(f):
			ResourceLoader.THREAD_LOAD_LOADED: _held[f] = ResourceLoader.load_threaded_get(f)
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_request(f)
	return _held.size()==FILES.size()

const PALE := Color(0.86,0.92,1.02)
var _floor: StandardMaterial3D
var water: CPUParticles3D
var foam: CPUParticles3D
var sparks: CPUParticles3D
var mist: CPUParticles3D
var stool: MeshInstance3D
var wet: float = 0.0
var _wheel: Node3D

func setup(region: int) -> void:
	name = "Look"; paint_hall(region)
	_floor = StandardMaterial3D.new(); _floor.albedo_texture = load("res://assets/realism/ground/workshop_c.webp"); _floor.normal_enabled = true; _floor.normal_texture = load("res://assets/realism/ground/workshop_n.webp"); _floor.normal_scale = 0.7
	_floor.albedo_color = PALE; _floor.roughness = 0.8; _floor.uv1_scale = Vector3.ONE*0.30; _floor.uv1_triplanar = true
	_slab(0.0,Hall.HALF*2.0-0.1,Hall.WALL_NEAR,Hall.WALL_FAR,0.033)
	for e: float in [-1.0,1.0]: _slab(e*(Hall.HALF+4.3),8.6,Hall.WALL_NEAR-0.1,Hall.WALL_FAR+0.2,0.024)
	var tubes := StandardMaterial3D.new(); tubes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tubes.albedo_color = Color("#fff4dd")
	var tin := StandardMaterial3D.new(); tin.albedo_color = Color("#d8d8d2")
	for x: float in [-6.2,-2.1,2.1,6.2]:
		for z: float in [3.0,6.9]: _box(Vector3(x,4.18,z),Vector3(1.9,0.05,0.14),tubes); _box(Vector3(x,4.24,z),Vector3(2.0,0.07,0.24),tin)
	# Real things along the workshop wall; the benches, the hoist and the cylinders come with the hall.
	var back: float = Hall.WALL_FAR
	for one: Array in [["portable_generator",Vector3(4.55,0.033,back-0.75),0.2,1.0],["blue_steel_barrel",Vector3(-8.5,0.033,back-0.6),0.0,1.0],["blue_steel_barrel",Vector3(-8.45,0.033,back-1.3),1.9,1.0],
		["red_metal_jerrycan",Vector3(5.45,0.033,back-0.5),0.4,1.0],["red_metal_jerrycan",Vector3(5.75,0.033,back-0.62),2.1,1.0],["stacked_tire_pile",Vector3(-5.35,0.033,back-0.65),0.6,0.9],
		["wooden_pallet",Vector3(Hall.HALF+2.2,0.024,back-0.85),0.05,1.0],["wooden_crate",Vector3(Hall.HALF+2.2,0.17,back-0.85),0.2,0.8],["stacked_tire_pile",Vector3(-Hall.HALF-2.0,0.024,back-0.7),2.0,1.0]]: _thing(str(one[0]),one[1],float(one[2]),float(one[3]))
	stool = _thing("wooden_crate",Vector3.ZERO,0.3,0.42); stool.visible = false
	var soft := GradientTexture2D.new(); soft.fill = GradientTexture2D.FILL_RADIAL; soft.fill_from = Vector2(0.5,0.5); soft.fill_to = Vector2(0.5,0.0); soft.width = 64; soft.height = 64
	var g := Gradient.new(); g.set_color(0,Color.WHITE); g.set_color(1,Color(1,1,1,0)); soft.gradient = g
	water = _spray(soft,150,0.55,Color(0.82,0.90,0.97,0.50),0.17,8.5,9.0,-7.0); foam = _spray(soft,170,1.9,Color(0.95,0.97,1.0,0.62),0.36,0.15,40.0,-0.55)
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; foam.emission_box_extents = Vector3(2.9,0.75,0.05)
	sparks = _spray(soft,46,0.45,Color(1.0,0.78,0.35,1.0),0.06,4.2,55.0,-9.0,true); mist = _spray(soft,40,0.9,Color(0.8,0.3,0.2,0.16),0.42,1.9,16.0,0.1)

func _slab(x: float, long: float, z0: float, z1: float, y: float) -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(long,z1-z0); m.mesh = p; m.material_override = _floor; m.position = Vector3(x,y,(z0+z1)*0.5); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

func _box(at: Vector3, size: Vector3, skin: Material) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b; m.position = at; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 70.0; m.material_override = skin; add_child(m)

func _thing(file: String, at: Vector3, yaw: float, size: float) -> MeshInstance3D:
	var part: Array = SceneKit.parts("real:"+file)[0]; var m := MeshInstance3D.new(); m.mesh = part[0]
	m.transform = Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),at)*(part[1] as Transform3D); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 60.0; add_child(m); return m

func _spray(soft: Texture2D, many: int, life: float, colour: Color, size: float, fast: float, wide: float, fall: float, glow: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.visible = false; p.amount = many; p.lifetime = life; p.direction = Vector3(0,0.12,-1); p.spread = wide; p.initial_velocity_min = fast*0.7; p.initial_velocity_max = fast; p.gravity = Vector3(0,fall,0); p.scale_amount_min = 0.6; p.scale_amount_max = 1.5; p.local_coords = true
	var q := QuadMesh.new(); q.size = Vector2.ONE*size; var m := StandardMaterial3D.new(); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = soft; m.albedo_color = colour
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m; p.mesh = q; var fade := Curve.new(); fade.add_point(Vector2(0,0.7)); fade.add_point(Vector2(0.5,1.0)); fade.add_point(Vector2(1,0)); p.scale_amount_curve = fade; add_child(p); return p

func _run(p: CPUParticles3D, on: bool, at: Vector3 = Vector3.ZERO) -> void:
	if on: p.position = at
	p.visible = on
	if p.emitting!=on: p.emitting = on

## Shows one moment of the work. kind as in service_centre.gd current_kind(); share = how far this job is, 0 to 1;
## at = the mechanic who does it; colour = the truck's paint.
func show_work(kind: String, share: float, at: Vector3, truck: Node3D, colour: Color, delta: float) -> void:
	var hand: Vector3 = at+Vector3(0.0,1.25,-0.35)
	_run(water,kind=="wash" and share>0.30,hand); _run(foam,kind=="wash" and share<0.75,Vector3(at.x+1.0,1.55,Hall.MIDDLE+1.32))
	_run(sparks,kind=="weld" and fposmod(share*9.0,1.0)<0.6,at+Vector3(0.1,0.95,-0.62)); _run(mist,kind=="paint",hand)
	if kind=="paint": ((mist.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(colour,0.20)
	wet = move_toward(wet,1.0 if kind=="wash" else 0.0,delta*(0.5 if kind=="wash" else 0.05)); _floor.roughness = lerpf(0.8,0.25,wet); _floor.albedo_color = PALE*lerpf(1.0,0.66,wet)
	# The front wheel on the workshop side comes off, stands beside the truck and goes back on.
	var wheel: Node3D = null
	if kind=="wheel" and truck!=null and truck._front_axle_pivots.size()>1:
		var n: int = 0 if to_local((truck._front_axle_pivots[0] as Node3D).global_position).z>to_local((truck._front_axle_pivots[1] as Node3D).global_position).z else 1
		if is_instance_valid(truck._wheel_pivots[n]): wheel = truck._wheel_pivots[n]
	if is_instance_valid(_wheel) and _wheel!=wheel: _wheel.position = Vector3.ZERO
	_wheel = wheel
	if wheel!=null:
		var out: float = smoothstep(0.10,0.35,share)*(1.0-smoothstep(0.62,0.90,share)); var hub: Node3D = wheel.get_parent()
		wheel.position = hub.global_basis.orthonormalized().inverse()*(global_basis.orthonormalized()*Vector3(0.15*out,0.02*out,0.62*out))

## Where the front wheel stands, in the building's metres, for the man who changes it.
func wheel_spot(truck: Node3D) -> Vector3:
	var best := Vector3.ZERO
	for node: Node3D in truck._front_axle_pivots:
		var p: Vector3 = to_local(node.global_position); if p.z>best.z: best = p
	return best

func rest() -> void:
	for p: CPUParticles3D in [water,foam,sparks,mist]: _run(p,false)
	if is_instance_valid(_wheel): _wheel.position = Vector3.ZERO
	_wheel = null; stool.visible = false
