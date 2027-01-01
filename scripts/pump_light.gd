class_name PumpLight
extends Node3D
## The lamps of a realistic petrol pump after dark (P07.18): bright panels under its roof, a thin line along the roof's edge,
## one light without shadow on ground, pumps and shop, and the lit price sign. Off and not drawn by day.
## weather_manager.gd says how dark it is; coordinates are those of places.gd: x along the road, z away from it.

const ROOF := Rect2(-5.73,9.03,11.09,6.72) # x and z under the roof of "petrol_pump_station" as places.gd puts it
const UNDER: float = 6.55
const TONE := Color("#fff1d8")
static var _night: float = 0.0 # 0 by day, 1 at night
static var _share: float = 1.0 # RealSky.SPARE with a real sky, like every other lamp
static var _all: Array[PumpLight] = []
static var _mesh: ArrayMesh
static var _glow: StandardMaterial3D
var _lamp: OmniLight3D

## How much the lamps are needed: full at night, less at dusk, dawn and under a dark storm.
static func need(hour: int, darkness: float) -> float: return maxf([0.0,0.45,0.6,1.0][clampi(hour,0,3)],0.5 if darkness>0.55 else 0.0)

static func set_night(amount: float, share: float) -> void:
	if is_equal_approx(amount,_night) and is_equal_approx(share,_share): return
	_night = amount; _share = share
	for one: PumpLight in _all: one._show()

static func make(at: Vector3, basis_value: Basis) -> PumpLight:
	var it := PumpLight.new(); it.name = "PumpLight"; it.transform = Transform3D(basis_value,at)
	var panels := MeshInstance3D.new(); panels.name = "Panels"; panels.mesh = _panels(); panels.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; panels.visibility_range_end = 420.0; panels.layers = 1 << (CockpitView.SMALL_LAYER-1); it.add_child(panels)
	var lamp := OmniLight3D.new(); lamp.name = "Lamp"; lamp.position = Vector3(ROOF.get_center().x,UNDER-0.9,ROOF.get_center().y-1.2); lamp.light_color = TONE; lamp.omni_range = 24.0; lamp.omni_attenuation = 0.75; lamp.light_specular = 0.25; lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true; lamp.distance_fade_begin = 170.0; lamp.distance_fade_length = 50.0; it.add_child(lamp); it._lamp = lamp
	return it

func _enter_tree() -> void: _all.append(self); _show()
func _exit_tree() -> void: _all.erase(self)

func _show() -> void:
	visible = _night>0.01
	_lamp.light_energy = 9.0*_night*_share
	if _glow!=null: _glow.albedo_color = Color(TONE.r,TONE.g,TONE.b)*(_share*lerpf(0.7,1.0,_night))
	if OwnPicture.path("fuel_station_sign")=="": return
	var sign_face: StandardMaterial3D = OwnPicture.material("fuel_station_sign")
	sign_face.emission_enabled = visible
	if visible: sign_face.emission_texture = sign_face.albedo_texture; sign_face.emission = Color.BLACK; sign_face.emission_operator = BaseMaterial3D.EMISSION_OP_ADD; sign_face.emission_energy_multiplier = 0.9*_night*_share

static func _panels() -> ArrayMesh:
	if _mesh!=null: return _mesh
	_glow = StandardMaterial3D.new(); _glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _glow.albedo_color = TONE
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var mid: Vector2 = ROOF.get_center()
	for x: float in [-3.3,0.0,3.3]:
		for z: float in [-1.7,1.7]: _box(st,Vector3(mid.x+x,UNDER,mid.y+z),Vector3(1.5,0.07,0.38))
	var y: float = UNDER+0.06 # the line along the front and both sides of the roof
	_box(st,Vector3(mid.x,y,ROOF.position.y-0.04),Vector3(ROOF.size.x+0.12,0.09,0.06))
	for x: float in [ROOF.position.x-0.04,ROOF.end.x+0.04]: _box(st,Vector3(x,y,mid.y),Vector3(0.06,0.09,ROOF.size.y))
	st.set_material(_glow); _mesh = st.commit(); return _mesh

static func _box(st: SurfaceTool, at: Vector3, size: Vector3) -> void:
	for axis in 3:
		for way: float in [-1.0,1.0]:
			if axis==1 and way>0.0: continue # nobody sees the top
			var out := Vector3.ZERO; out[axis] = way; var up: Vector3 = Vector3.BACK if axis==1 else Vector3.UP; var right: Vector3 = up.cross(out); var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]: p.append(at+(out+right*q.x+up*q.y)*size*0.5)
			for i: int in [0,1,2,0,2,3]: st.set_normal(out); st.add_vertex(p[i])
