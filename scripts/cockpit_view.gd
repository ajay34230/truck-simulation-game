class_name CockpitView
extends CanvasLayer
## Lightweight first-person cabin and true camera feeds. All four camera feeds
## share the existing World3D; no cloned terrain, trucks or physics are created.

const CABIN_LAYER := 20
const CABIN_MASK := 1 << (CABIN_LAYER - 1)
const INK := Color("#edf3eb")
const MUTED := Color("#a6b9aa")
const AMBER := Color("#e4b35c")
var _canvas: Control
var _reverse_panel: Control
var _dash_label: Label
var _views: Array[SubViewport] = []
var _view_cameras: Array[Camera3D] = []
var _interior: Node3D
var _steering_wheel: Node3D
var _attached_truck: Node3D
## Where the driver sits: 0.42 m from the middle, on the right (1) or the left (-1). The eye is truck.gd's.
const SEAT_X: float = 0.5
## The approved closed cabin (dashboard, seat, wheel, lever, door mirrors), one file for each side of the wheel.
const REAL := "res://assets/realism/cabin/truck_cabin_%s_drive.glb"
const EYE := Vector3(0,1.36,0.46) # the driver's eye over the middle of the cabin floor
const GEAR_SHIFT := Vector3(0.02,0.10,-0.11) # lever a little up and forward, so that the hand on it stays in view
const FEED := "shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D picture : source_color, filter_linear;
uniform float share = 0.75;
uniform float live = 0.0; // 0 at rest: plain glass, or a dark screen
uniform vec3 sky = vec3(0.0);
void fragment() {
	float up = UV.y; vec3 rest = sky * mix(0.95, 0.38, smoothstep(0.38, 0.62, up));
	ALBEDO = mix(rest, texture(picture, UV).rgb * share, live);
}"
var _real: Node3D
var _seats: Array[Node3D] = []
var _feed_skins: Array[ShaderMaterial] = [] # left mirror, rear screen, right mirror
## Middles of the two dials for the wheel on the right, and the needles: speed left, engine speed right.
const DIALS := [Vector3(0.3876,0.7345,-0.3865),Vector3(0.6188,0.7345,-0.3865)]
const SWEEP := deg_to_rad(118.0)
var _needles: Array[Node3D] = []
## Dirt on the windscreen outside the wipers' path, lit like everything else.
const GLASS := "shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2DArray grain : repeat_enable, filter_linear_mipmap;
uniform float dust = 0.4;
uniform sampler2D drops_light : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D drops_heavy : source_color, filter_linear_mipmap, repeat_enable;
uniform float rain = 0.0; // 0 dry, 1 a downpour
uniform float clock = -1.0; // seconds since the wipers set off, below 0: they rest
uniform float round = 2.0; // seconds from one start to the next
const float SWEEP = 0.55; // seconds one way
const float REST = 0.06; const float END = 2.75; // angles of the blade
float turned(float t) { float x = t < SWEEP ? t / SWEEP : max(0.0, 2.0 - t / SWEEP); return mix(REST, END, x * x * (3.0 - 2.0 * x)); }
// Seconds since a blade went over this place; 99 where none reaches.
float since(vec2 q, float there) {
	float a = clamp((atan(q.y, q.x) - REST) / (END - REST), 0.0, 1.0);
	float x = 0.5 - sin(asin(1.0 - 2.0 * a) / 3.0); // where the swing is at that angle
	float one = x * SWEEP; float two = (2.0 - x) * SWEEP;
	float ago = clock >= two ? clock - two : (clock >= one ? clock - one : clock + round - two);
	return mix(99.0, ago, there);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.5, 1.0 - UV.y);
	float left = length(p - vec2(-0.80, -0.16)); float right = length(p - vec2(0.36, -0.16));
	float wiped = max(smoothstep(1.02, 0.96, left) * smoothstep(0.02, 0.08, left), smoothstep(1.02, 0.96, right) * smoothstep(0.02, 0.08, right));
	float fine = texture(grain, vec3(p * 3.1, 2.0)).b * 1.6; float broad = texture(grain, vec3(p.yx * 0.7 + 0.3, 2.0)).b * 1.6;
	float spots = smoothstep(0.35, 1.0, fine) * smoothstep(0.25, 0.9, broad) + 0.25 * broad;
	float rim = smoothstep(0.75, 1.30, abs(p.x)) + smoothstep(0.80, 1.0, p.y);
	ALBEDO = vec3(0.86, 0.74, 0.60); ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = clamp(dust * spots * (mix(0.42, 0.03, wiped) + 0.45 * rim * (1.0 - wiped)), 0.0, 0.7);
	if (rain > 0.01) {
		vec2 l = p - vec2(-0.80, -0.16); vec2 r = p - vec2(0.36, -0.16);
		float ago = clock < 0.0 ? 99.0 : min(since(l, step(left, 0.98) * step(0.06, left)), since(r, step(right, 0.98) * step(0.06, right)));
		// Drops come one after another: every spot has its own moment.
		float turn = texture(grain, vec3(p * 1.9 + 0.17, 2.0)).b * 1.3; float full = clamp(ago * mix(0.25, 0.9, rain), 0.0, 1.0);
		float there = smoothstep(turn - 0.22, turn + 0.05, full * 1.25);
		vec4 a = texture(drops_light, p * 1.15); vec4 b = texture(drops_heavy, vec2(p.x, p.y) * 0.95 + vec2(0.0, 0.0));
		vec4 d = mix(a, b, smoothstep(0.45, 0.9, rain));
		float film = 0.05 * rain * there; float shown = d.a * there * mix(0.55, 0.85, rain);
		ALBEDO = mix(ALBEDO, mix(vec3(0.55, 0.60, 0.64), d.rgb, 0.7), step(ALPHA, shown + film)); ALPHA = max(ALPHA, shown + film);
	}
	// The blades themselves: thin rubber, a little lighter along the arm.
	if (rain > 0.01 || clock >= 0.0) {
		float way = clock < 0.0 ? REST : turned(clock); vec2 along = vec2(cos(way), sin(way)); vec2 across = vec2(-along.y, along.x);
		for (int i = 0; i < 2; i++) {
			vec2 q = p - vec2(i == 0 ? -0.80 : 0.36, -0.16); float u = dot(q, along); float v = abs(dot(q, across));
			float blade = step(0.18, u) * step(u, 0.98) * smoothstep(0.011, 0.007, v) + step(0.0, u) * step(u, 0.62) * smoothstep(0.016, 0.011, abs(dot(q, across) + 0.018 * (1.0 - u)));
			if (blade > 0.0) { ALBEDO = mix(ALBEDO, vec3(0.018), min(blade, 1.0)); ALPHA = max(ALPHA, min(blade, 1.0) * 0.96); }
		}
	}
}"
var glass: bool = true
var dust: float = 0.3
var sway: float = 1.0
var rain: float = 0.0 # falling on the glass now
var wipers: int = 0 # 0 by themselves in rain, 1 on, 2 off
var _wipe: float = -1.0 # seconds in the running swing, -1 at rest
var _pane: MeshInstance3D
var _warning: Label3D
var _number: Label3D
var _arrows: Array[MeshInstance3D] = [] # left, right: green arrows between the dials
const WHEEL := Vector3(0,-0.385,-0.655)
var wheel_side: float = 1.0
var show_hands: bool = true
var horn_s: float = 0.0 # the horn hand stays down this long
var _built_side: float = 0.0
var _hands: CabinHands
var _lever: Node3D
var _last_ms: int = 0
var _active: bool = false
var _reversing: bool = false
var _initialized: bool = false
var _quality: int = -1
var _shape: int = -1 # 1: pictures have the shape of the real mirrors and screen
var _next_mirror_ms: int = 0
var _next_reverse_ms: int = 0
var _mirror_cursor: int = 0
var _headless: bool = false
var _dash_text: String = ""
## Only needed while the driving gauge is hidden in settings.
var show_dash_text: bool = false
## Mirrors and rear screen show only from the driver's seat, and a door mirror is drawn only while the indicator of its side
## is on, and a second longer (his wishes, 31 December: "when we turn left or right", "With indicator"). At other times the glass keeps its last picture. So usually
## one picture is drawn, at the speed of the game; while reversing all three take turns, one of them per frame.
const STAYS_MS: int = 1000
const FEED_MS: int = 30 # not more often than this for one picture
## Owner, 1 January 2027: the rear view plays only in reverse gear, a door mirror only while its indicator is on. At rest nothing is drawn for them.
var _shine: Array[float] = [0.0,0.0,0.0] # how far each picture has faded in
var _live_until: Array[int] = [0,0,0]
const SMALL_LAYER: int = 12 # bushes, stones and other small things: not drawn in mirrors
var _fed: Array[int] = [0,0,0]
var _shrunk: int = 0 # steps the pictures are smaller than their quality level asks
var _slow_ms: int = 0

func _ready() -> void:
	layer = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	_headless = DisplayServer.get_name() == "headless"

func _place(control: Control, ax: float, ay: float, bx: float, by: float, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = ax
	control.anchor_top = ay
	control.anchor_right = bx
	control.anchor_bottom = by
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom

func _frame() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#141e1dea")
	style.border_color = Color("#58645b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style

func _label(text: String, size: int = 11, color: Color = MUTED) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	return l

func _new_view(index: int, camera: Camera3D) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.name = ["LeftMirrorView","CenterMirrorView","RightMirrorView","ReverseCameraView"][index]
	viewport.size = Vector2i(112,44) if index < 3 else Vector2i(160,84)
	viewport.own_world_3d = false
	viewport.world_3d = camera.get_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.positional_shadow_atlas_size = 0
	add_child(viewport)
	var mirror_cam := Camera3D.new()
	mirror_cam.name = "SharedWorldCamera"
	mirror_cam.near = 0.11
	mirror_cam.far = 220.0
	mirror_cam.fov = 69.0 if index < 3 else 83.0
	mirror_cam.cull_mask = ((1 << 20)-1) & ~CABIN_MASK & ~(1 << (SMALL_LAYER-1))
	viewport.add_child(mirror_cam)
	mirror_cam.current = true
	_views.append(viewport)
	_view_cameras.append(mirror_cam)
	return viewport

func _feed(parent: Node, viewport: SubViewport, title: String, mirror: bool, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",_frame())
	panel.custom_minimum_size = size
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation",1)
	panel.add_child(content)
	content.add_child(_label(title,10,INK))
	var feed := TextureRect.new()
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feed.texture = viewport.get_texture()
	feed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feed.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feed.flip_h = mirror
	feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feed.custom_minimum_size = Vector2(size.x-10.0,size.y-22.0)
	content.add_child(feed)
	return panel

func _ensure_views(camera: Camera3D) -> void:
	if _initialized:
		return
	_initialized = true
	_canvas = Control.new()
	_canvas.name = "CabinFeeds"
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://scripts/safe_area.gd").apply(_canvas)
	var mirrors := HBoxContainer.new()
	mirrors.mouse_filter = Control.MOUSE_FILTER_IGNORE; mirrors.visible = not has_real()
	mirrors.add_theme_constant_override("separation",7)
	_canvas.add_child(mirrors)
	_place(mirrors,0.5,0,0.5,0,-210,125,210,193)
	for i: int in range(3):
		var panel := _feed(mirrors,_new_view(i,camera),["LEFT","REAR","RIGHT"][i],true,Vector2(134,62))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reverse_panel = _feed(_canvas,_new_view(3,camera),"REVERSE CAMERA",false,Vector2(182,100))
	_place(_reverse_panel,0.5,0,0.5,0,-120,198,120,332)
	_reverse_panel.hide()
	var dash := PanelContainer.new()
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash.add_theme_stylebox_override("panel",_frame())
	_canvas.add_child(dash)
	_place(dash,0.5,1,0.5,1,-110,-190,110,-158)
	_dash_label = _label("0 km/h · N · FUEL 100%",12,AMBER)
	dash.add_child(_dash_label)
	_canvas.hide()

func _material(color: Color, roughness: float = 0.88) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _piece(parent: Node3D, label: String, p: Vector3, dimensions: Vector3, mat: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = p
	piece.layers = CABIN_MASK
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _build_interior(truck: Node3D) -> void:
	if is_instance_valid(_interior):
		_interior.queue_free()
	_interior = Node3D.new()
	_interior.name = "FirstPersonCabin"
	truck.add_child(_interior)
	_attached_truck = truck
	if has_real(): _build_real(truck); return
	var trim := _material(Color("#24312e"))
	var dash := _material(Color("#333e39"))
	var rubber := _material(Color("#161e1b"))
	var metal := _material(Color("#68766e"),0.52)
	# An open windshield (no expensive transparent glass): low-poly pillars,
	# roof rim, side door sills and actual dashboard geometry mounted ahead of
	# the driver's eye. The mesh layer never appears in auxiliary camera views.
	_piece(_interior,"Dashboard",Vector3(0,-0.67,-0.99),Vector3(2.02,0.30,0.66),dash)
	_piece(_interior,"DashboardTop",Vector3(0,-0.48,-1.05),Vector3(1.96,0.11,0.58),trim)
	_built_side = wheel_side; var seat: float = SEAT_X*wheel_side; _hands = null
	_piece(_interior,"InstrumentHood",Vector3(seat,-0.40,-0.91),Vector3(0.62,0.10,0.27),rubber)
	_piece(_interior,"Console",Vector3(-0.12*wheel_side,-0.68,-0.72),Vector3(0.40,0.39,0.26),rubber)
	_piece(_interior,"RoofRim",Vector3(0,0.68,-1.04),Vector3(2.06,0.14,0.33),trim)
	_piece(_interior,"OverheadLiner",Vector3(0,0.78,-0.09),Vector3(2.04,0.10,1.82),dash)
	for side: float in [-1.0,1.0]:
		var column := _piece(_interior,"APillar",Vector3(side*0.98,0.08,-1.09),Vector3(0.13,1.35,0.16),trim)
		column.rotation.z = side*0.04
		_piece(_interior,"SideWindowSill",Vector3(side*0.99,-0.53,-0.15),Vector3(0.14,0.25,1.72),trim)
		_piece(_interior,"DoorPanel",Vector3(side*0.99,-0.87,0.01),Vector3(0.16,0.53,1.58),dash)
		_piece(_interior,"RearPillar",Vector3(side*1.0,0.06,0.68),Vector3(0.15,1.41,0.16),trim)
	for i: int in range(3):
		_piece(_interior,"CenterVent",Vector3(-(0.13+float(i)*0.115)*wheel_side,-0.43,-0.84),Vector3(0.075,0.075,0.08),rubber)
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "CockpitSteeringWheel"
	var hub := Node3D.new(); hub.name = "SteeringColumn"; hub.position = WHEEL+Vector3(seat,0,0); hub.rotation.x = -CabinHands.TILT; _interior.add_child(hub)
	hub.add_child(_steering_wheel)
	_lever = Node3D.new(); _lever.name = "GearLever"; _lever.position = Vector3(seat-0.37*wheel_side,-0.99,-0.42); _interior.add_child(_lever)
	_piece(_lever,"Rod",Vector3(0,0.17,0),Vector3(0.018,0.36,0.018),metal)
	var knob := MeshInstance3D.new(); var ball := SphereMesh.new(); ball.radius = 0.027; ball.height = 0.056; ball.radial_segments = 16; ball.rings = 8; knob.mesh = ball; knob.material_override = rubber; knob.position.y = 0.37; knob.layers = CABIN_MASK; knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _lever.add_child(knob)
	if CabinHands.there():
		_hands = CabinHands.new(); _interior.add_child(_hands); _hands.setup(hub.position,_lever.position+Vector3(0,0.398,0),wheel_side,CABIN_MASK)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = CabinHands.RIM-0.015
	torus.outer_radius = CabinHands.RIM+0.015
	torus.rings = 48
	torus.ring_segments = 12
	ring.mesh = torus
	ring.material_override = rubber
	ring.rotation.x = PI*0.5
	ring.layers = CABIN_MASK
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steering_wheel.add_child(ring)
	for angle: float in [0.0,TAU/3.0,TAU*2.0/3.0]:
		var direction := Vector2.from_angle(angle)
		var spoke := _piece(_steering_wheel,"Spoke",Vector3(direction.x*0.105,direction.y*0.105,0),Vector3(0.22,0.035,0.04),metal)
		spoke.rotation.z = angle
	_piece(_steering_wheel,"Hub",Vector3.ZERO,Vector3(0.13,0.13,0.08),rubber)
	_put_on_dash(str(truck.get("upgrades").get("look",{}).get("dash","plain")) if "upgrades" in truck else "plain")
	_interior.hide()

## The one thing the driver should know first; empty when all is well.
static func warning(fuel: float, truck: Node3D) -> String:
	var heat: Dictionary = truck.get("heat") if "heat" in truck else {}
	if float(heat.get("brakes",0.0))>=PartHeat.BRAKE_HOT: return "HOT BRAKES"
	if float(heat.get("engine",0.0))>=PartHeat.ENGINE_HOT: return "HOT ENGINE"
	if fuel<15.0: return "LOW FUEL"
	return "SERVICE" if float(truck.get("damage"))>65.0 else ""

## The painted shell: its openings are cut with the distance to the edge (tools/smooth_cabin_edges.py), which gives a
## fine line on every screen, also with edge smoothing off.
const SHELL: String = "shader_type spatial; render_mode depth_draw_always, cull_disabled;
uniform sampler2D colour : source_color, filter_linear_mipmap, repeat_disable;
varying flat int sheet;
void vertex() { sheet = UV.x * 2048.0 < 682.0 ? 0 : (UV.y < 0.5 ? 1 : (UV.x * 2048.0 < 1364.0 ? 2 : 3)); }
void fragment() {
	// The picture holds separate sheets side by side: never read over the border between them.
	vec4 r = sheet == 0 ? vec4(0.5, 0.5, 680.5, 1023.5) : (sheet == 1 ? vec4(684.0, 0.5, 2047.5, 510.5) : (sheet == 2 ? vec4(684.5, 513.5, 1361.5, 1023.5) : vec4(1366.5, 513.5, 2047.5, 1023.5)));
	vec2 q = clamp(UV * vec2(2048.0, 1024.0), r.xy, r.zw) / vec2(2048.0, 1024.0);
	vec4 c = textureGrad(colour, q, dFdx(UV), dFdy(UV)); float a = clamp((c.a - 0.56) / clamp(fwidth(c.a), 0.002, 0.11) + 0.5, 0.0, 1.0); // the cap hides seams between the sheets of the picture
	if (a < 0.04) discard;
	ALBEDO = c.rgb; ALPHA = a; ROUGHNESS = 0.92; SPECULAR = 0.25;
}"

static func has_real() -> bool: return ResourceLoader.exists(REAL%"right")

func _build_real(truck: Node3D) -> void:
	_built_side = wheel_side; _hands = null
	_real = (load(REAL%("right" if wheel_side>0.0 else "left")) as PackedScene).instantiate(); _real.name = "ClosedCabin"; _real.position = -EYE; _interior.add_child(_real)
	_seats.clear()
	for behind: String in ["driver_seat","passenger_seat"]:
		var seat: Node = _real.find_child(behind,true,false)
		if seat is Node3D: _seats.append(seat as Node3D)
	for m: Node in _real.find_children("*","MeshInstance3D",true,false):
		(m as MeshInstance3D).layers = CABIN_MASK; (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shell: MeshInstance3D = _real.find_child("cabin_shell",true,false); var skin := ShaderMaterial.new(); skin.shader = Shader.new(); skin.shader.code = SHELL
	skin.set_shader_parameter("colour",(shell.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture); shell.material_override = skin
	var hub: Node3D = _real.find_child("steering",true,false); _steering_wheel = _real.find_child("steering_rim",true,false); _lever = _real.find_child("gear_lever",true,false)
	if hub==null: hub = _steering_wheel
	var move := Vector3(GEAR_SHIFT.x*wheel_side,GEAR_SHIFT.y,GEAR_SHIFT.z)
	for part: String in ["gear_lever","gear_plate","gear_box"]: (_real.find_child(part,true,false) as Node3D).position += move
	(_real.find_child("gear_box",true,false) as Node3D).scale.y = 1.25; _lever.scale = Vector3(0.72,0.95,0.72)
	if CabinHands.there():
		_hands = CabinHands.new(); _interior.add_child(_hands); _hands.setup(hub.position-EYE,_lever.position-EYE+Vector3(0,0.375,0),wheel_side,CABIN_MASK)
	var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(0.46,0.45,0.41); (_real.find_child("gauge_lights",true,false) as MeshInstance3D).material_override = glow
	var red := StandardMaterial3D.new(); red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; red.albedo_color = Color(0.75,0.20,0.06)
	_needles.clear()
	for i in 2:
		var pin := Node3D.new(); pin.name = ["SpeedNeedle","EngineNeedle"][i]; var at: Vector3 = DIALS[i if wheel_side>0.0 else 1-i]; pin.position = Vector3(at.x*wheel_side,at.y,at.z); pin.rotation.x = deg_to_rad(-7.0); _real.add_child(pin)
		var stick: MeshInstance3D = _piece(pin,"Needle",Vector3(0,0.021,0),Vector3(0.0035,0.050,0.0015),red); stick.name = "Needle"; _needles.append(pin)
	_number = Label3D.new(); _number.name = "SpeedNumber"; _number.position = Vector3(0.5032*wheel_side,0.784,-0.386); _number.pixel_size = 0.00042; _number.font_size = 64; _number.outline_size = 0
	_number.modulate = Color(0.62,0.60,0.54); _number.layers = CABIN_MASK; _number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; _real.add_child(_number)
	_warning = Label3D.new(); _warning.name = "WarningLamp"; _warning.position = Vector3(0.5032*wheel_side,0.812,-0.386); _warning.pixel_size = 0.00030; _warning.font_size = 64; _warning.outline_size = 0; _warning.layers = CABIN_MASK; _warning.modulate = Color(0.95,0.42,0.05); _warning.visible = false; _real.add_child(_warning)
	_arrows.clear()
	for way: float in [-1.0,1.0]:
		var arrow := MeshInstance3D.new(); arrow.name = "SignalLeft" if way<0.0 else "SignalRight"; var tip := PrismMesh.new(); tip.size = Vector3(0.013,0.012,0.001); arrow.mesh = tip; var green := StandardMaterial3D.new(); green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; green.albedo_color = Color(0.10,0.80,0.22); arrow.material_override = green
		arrow.position = Vector3(0.5032*wheel_side+way*0.036,0.786,-0.386); arrow.rotation.z = -way*PI*0.5; arrow.layers = CABIN_MASK; arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; arrow.visible = false; _real.add_child(arrow); _arrows.append(arrow)
	_pane = MeshInstance3D.new(); _pane.name = "Windscreen"; var quad := QuadMesh.new(); quad.size = Vector2(2.12,0.76); _pane.mesh = quad; _pane.position = Vector3(0,1.41,-0.74); _pane.rotation.x = deg_to_rad(-17.0); _pane.layers = CABIN_MASK; _pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dirt := ShaderMaterial.new(); dirt.shader = Shader.new(); dirt.shader.code = GLASS; dirt.set_shader_parameter("grain",load(RealModels.KIT+"kit_c.webp")); _pane.material_override = dirt; _real.add_child(_pane)
	# The rear camera is a screen in the dashboard, the side views are the glass of the door mirrors.
	var shader := Shader.new(); shader.code = FEED; _feed_skins.clear()
	for i in 3:
		var glass: MeshInstance3D = _real.find_child(["mirror_glass_left","rear_screen","mirror_glass_right"][i],true,false)
		var mat := ShaderMaterial.new(); mat.shader = shader; mat.set_shader_parameter("picture",_views[i].get_texture()); glass.material_override = mat; _feed_skins.append(mat)
	_put_on_dash(str(truck.get("upgrades").get("look",{}).get("dash","plain")) if "upgrades" in truck else "plain")
	_interior.hide()

## The seats cost 7,000 triangles and are out of the picture while the driver looks ahead. They come back as soon as the head turns or looks down, or with a wide view.
func sees_seats(truck: Node3D, camera: Camera3D) -> bool:
	var look: Vector3 = truck.global_basis.orthonormalized().inverse()*-camera.global_basis.z
	return absf(atan2(-look.x,-look.z)-deg_to_rad(5.0)*wheel_side)>0.24 or asin(clampf(look.y,-1.0,1.0))<deg_to_rad(-13.0) or camera.fov>68.0

func wiping() -> bool: return wipers==1 or wipers==0 and rain>0.06
## Seconds from one swing to the next: a pause in light rain, none in a storm.
func wipe_round() -> float: return 1.15 if wipers==1 and rain<0.06 else lerpf(4.2,1.15,smoothstep(0.1,0.8,rain))

func _step_glass(mat: ShaderMaterial, step: float) -> void:
	mat.set_shader_parameter("dust",dust); mat.set_shader_parameter("rain",rain if rain>0.01 else 0.0)
	if rain>0.01 and mat.get_shader_parameter("drops_light")==null:
		for kind: String in ["A","B"]: mat.set_shader_parameter("drops_light" if kind=="A" else "drops_heavy",load("res://assets/realism/fx/rain_glass_%s.webp"%kind))
	elif rain<=0.01 and mat.get_shader_parameter("drops_light")!=null: mat.set_shader_parameter("drops_light",null); mat.set_shader_parameter("drops_heavy",null)
	var every: float = wipe_round()
	if _wipe>=0.0 or wiping():
		_wipe = maxf(0.0,_wipe)+step
		if _wipe>=1.1 and not wiping(): _wipe = -1.0 # a swing that began is finished
		elif _wipe>=every: _wipe = fposmod(_wipe,every)
	mat.set_shader_parameter("clock",_wipe); mat.set_shader_parameter("round",every)

## A free model, made small, stands on the dashboard.
func _put_on_dash(id: String) -> void:
	var path: String = "res://assets/%s/%s.glb"%["vehicles" if id in ["taxi","city_bus"] else "models/cargo",id]
	if id=="plain" or not ResourceLoader.exists(path): return
	var toy: Node3D = (load(path) as PackedScene).instantiate(); toy.name = "DashToy"; _interior.add_child(toy)
	var most: float = 0.1
	for m: Node in toy.find_children("*","MeshInstance3D",true,false):
		most = maxf(most,(m as MeshInstance3D).get_aabb().get_longest_axis_size()); (m as MeshInstance3D).layers = CABIN_MASK; (m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	toy.scale = Vector3.ONE*((0.24 if id in ["taxi","city_bus"] else 0.13)/most); toy.position = Vector3(-0.42*wheel_side,-0.425,-1.0); toy.rotation.y = PI*0.72

func _set_quality(quality: int) -> void:
	var shape: int = 1 if _active and _real!=null and is_instance_valid(_real) else 0
	if quality == _quality and shape==_shape:
		return
	_quality = clampi(quality,0,3); _shape = shape
	var mirror_sizes: Array[Vector2i] = [Vector2i(96,36),Vector2i(112,44),Vector2i(136,52),Vector2i(160,60)]
	var reverse_sizes: Array[Vector2i] = [Vector2i(128,72),Vector2i(160,84),Vector2i(180,100),Vector2i(200,112)]
	for i: int in range(_views.size()):
		_views[i].size = mirror_sizes[_quality] if i < 3 else reverse_sizes[_quality]
		if _shape==1 and i<3: _views[i].size = [Vector2i(176,74),Vector2i(224,96),Vector2i(288,122),Vector2i(360,154)][maxi(0,_quality-_shrunk)] if i==1 else [Vector2i(76,124),Vector2i(104,170),Vector2i(136,224),Vector2i(168,276)][maxi(0,_quality-_shrunk)]
		_view_cameras[i].fov = 83.0 if i==3 else (69.0 if _shape==0 else (52.0 if i==1 else 34.0))
		_view_cameras[i].far = [90.0,110.0,140.0,170.0][_quality]

func set_active(active: bool) -> void:
	if active == _active:
		return
	_active = active
	if is_instance_valid(_canvas):
		_canvas.visible = active
	if is_instance_valid(_interior):
		_interior.visible = active
	if not active:
		for view: SubViewport in _views:
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_reversing = false
	else:
		_next_mirror_ms = 0
		_next_reverse_ms = 0
		_fed = [0,0,0]
		_mirror_cursor = 0

func _render_feed(index: int, truck: Node3D) -> void:
	var xform := truck.global_transform
	var frame := int(truck.get("frame"))
	var half_width := [1.08,1.28,1.43][clampi(frame,0,2)] as float
	var offset: Vector3 = truck.call("get_cab_camera_offset") if truck.has_method("get_cab_camera_offset") else Vector3(0,2.4,-2.0)
	var rear_edge := absf(offset.z)+0.45
	var eye := offset.y
	var loc := Vector3.ZERO
	var direction := Vector3.BACK
	match index:
		0:
			loc = Vector3(-half_width,eye-0.12,offset.z+0.35)
			direction = Vector3(-0.20,-0.05,1.0).normalized()
		1:
			loc = Vector3(0.0,eye+0.16,rear_edge)
			direction = Vector3(0.0,-0.10,1.0).normalized()
		2:
			loc = Vector3(half_width,eye-0.12,offset.z+0.35)
			direction = Vector3(0.20,-0.05,1.0).normalized()
		_:
			loc = Vector3(0,1.27,rear_edge+0.18)
			direction = Vector3(0,-0.34,1.0).normalized()
	if _shape==1 and index!=3: # cameras as tried out for the cabin model: beside the doors and at the back of the truck
		var way: float = [-1.0,0.0,1.0][index]
		loc = Vector3(way*(float(truck.get_vehicle_width())*0.5+0.17),eye-0.16,offset.z-0.96) if index!=1 else Vector3(0,eye+0.1,rear_edge)
		direction = Vector3(way*tan(deg_to_rad(3.5)),-tan(deg_to_rad(5.0 if index!=1 else 14.0)),1.0).normalized()
	var hung: Node3D = truck.get("trailer") as Node3D
	if hung!=null and not bool(hung.left_behind) and index in [1,3]: # the cameras behind sit on the trailer's doors
		xform = hung.global_transform; loc.z = hung.end_back()+0.12; loc.y = 3.1 if index==1 else 1.27
	var feed_camera := _view_cameras[index]
	feed_camera.global_position = xform * loc
	feed_camera.look_at(feed_camera.global_position + xform.basis * direction,Vector3.UP)
	if not _headless:
		_views[index].render_target_update_mode = SubViewport.UPDATE_ONCE

func update_view(active: bool, truck: Node3D, camera: Camera3D, reversing: bool, quality: int, speed_kmh: float = 0.0, gear: String = "D", fuel: float = 100.0, steering: float = 0.0) -> void:
	# Lazily build only on first cabin view; chase/menu never allocate feeds.
	if not active or not is_instance_valid(truck) or not is_instance_valid(camera):
		set_active(false)
		return
	_ensure_views(camera)
	if not is_instance_valid(_interior) or _attached_truck != truck or _built_side != wheel_side:
		_build_interior(truck)
	camera.set_cull_mask_value(CABIN_LAYER,true)
	var offset: Vector3 = truck.call("get_cab_camera_offset") if truck.has_method("get_cab_camera_offset") else Vector3(0,2.4,-2.0)
	_interior.position = Vector3(0,offset.y,offset.z)
	_interior.visible = true; var seats: bool = sees_seats(truck,camera)
	for seat: Node3D in _seats: seat.visible = seats
	_steering_wheel.rotation.z = -clampf(steering,-1.0,1.0)*1.8
	var ms: int = Time.get_ticks_msec(); var step: float = clampf((ms-_last_ms)/1000.0,0.0,0.1); _last_ms = ms; horn_s = maxf(0.0,horn_s-step)
	if _hands!=null:
		_hands.visible = show_hands
		if show_hands: _hands.light(camera.get_world_3d().environment); _hands.update(step,_steering_wheel.rotation.z,gear,horn_s>0.0); _lever.rotation.x = 0.12*_hands.lever
	if _shape==1 and is_instance_valid(_real):
		var near: float = minf(1.0,step*7.0)
		for i in 2:
			var part: float = clampf(absf(speed_kmh)/120.0,0.0,1.0) if i==0 else clampf(float(truck.get("rpm"))/3200.0,0.0,1.0)
			_needles[i].rotation.z = lerpf(_needles[i].rotation.z,lerpf(SWEEP,-SWEEP,part),near)
		_pane.visible = glass; if glass: _step_glass(_pane.material_override as ShaderMaterial,step)
		for i in 2: _arrows[i].visible = truck.has_method("signals") and bool(truck.signal_lit) and bool(truck.signals(-1 if i==0 else 1))
		var alarm: String = warning(fuel,truck); _warning.visible = alarm!=""; if _warning.text!=alarm: _warning.text = alarm
		# The cabin gives a little with the springs, the driver's head stays calmer.
		var springs: Object = truck.get("suspension"); var lean := Vector3.ZERO
		if springs!=null: lean = Vector3(clampf(float(springs.get("pitch")),-0.06,0.06),0.0,clampf(float(springs.get("roll")),-0.06,0.06))*0.35*sway
		_interior.rotation = _interior.rotation.lerp(lean,near)
		var shown: String = str(roundi(absf(speed_kmh))); if _number.text!=shown: _number.text = shown
	set_active(true)
	_set_quality(quality)
	if reversing != _reversing:
		_next_reverse_ms = 0
	_reversing = reversing
	_reverse_panel.visible = reversing and _shape==0
	_dash_label.get_parent().visible = not reversing and show_dash_text
	if not reversing:
		_views[3].render_target_update_mode = SubViewport.UPDATE_DISABLED
	var current_text := "%d km/h   ·   %s   ·   FUEL %d%%" % [roundi(absf(speed_kmh)),gear,roundi(clampf(fuel,0.0,100.0))]
	if current_text != _dash_text:
		_dash_text = current_text
		_dash_label.text = _dash_text
	# At most one auxiliary render per main frame.
	var now: int = Time.get_ticks_msec()
	if _shape==1:
		_fit_feeds(now); var pace: Array[int] = _pace(truck,reversing,now); var turn: int = _next_feed(pace,now); _fade_feeds(pace,step,camera)
		if turn>=0: _fed[turn] = now; _render_feed(turn,truck)
	elif reversing and now >= _next_reverse_ms:
		_render_feed(3,truck)
		_next_reverse_ms = now + int([210,160,130,105][_quality])
	elif now >= _next_mirror_ms:
		_render_feed(_mirror_cursor,truck)
		_mirror_cursor = (_mirror_cursor+1)%3
		_next_mirror_ms = now + int([220,155,115,85][_quality])

## Milliseconds between two pictures of each feed right now, 0 = let it rest: left mirror, rear screen, right mirror.
func _pace(truck: Node, reversing: bool, now: int) -> Array[int]:
	var way: int = int(truck.get("signal_way")) if "signal_way" in truck and not bool(truck.get("hazard")) else 0
	if reversing or way<0: _live_until[0] = now+STAYS_MS
	if reversing or way>0: _live_until[2] = now+STAYS_MS
	var left: bool = now<_live_until[0]; var right: bool = now<_live_until[2]
	return [FEED_MS if left else 0,FEED_MS if reversing else 0,FEED_MS if right else 0]

func _fade_feeds(pace: Array[int], step: float, camera: Camera3D) -> void:
	var haze: Color = camera.get_world_3d().environment.fog_light_color.srgb_to_linear() if camera.get_world_3d().environment!=null else Color(0.4,0.45,0.5)
	for i in 3:
		if pace[i]==0: _fed[i] = 0 # the next one starts with a fresh picture
		_shine[i] = move_toward(_shine[i],1.0 if pace[i]>0 and _fed[i]>0 else 0.0,step*5.0)
		if _feed_skins.size()==3: _feed_skins[i].set_shader_parameter("live",_shine[i]); _feed_skins[i].set_shader_parameter("sky",Vector3.ONE*0.006 if i==1 else Vector3(haze.r,haze.g,haze.b)*0.8)

func _next_feed(pace: Array[int], now: int) -> int:
	var best: int = -1; var most: float = 0.0
	for i in 3:
		if pace[i]<=0: continue
		var waited: float = INF if _fed[i]==0 else float(now-_fed[i])/float(pace[i])
		if waited>=1.0 and waited>most: most = waited; best = i
	return best

## Smaller pictures while the game runs below its 30 frames, full ones again when it has kept up for a while.
func _fit_feeds(now: int) -> void:
	if now<_slow_ms or _headless: return
	var fps: float = Engine.get_frames_per_second(); var want: int = clampi(_shrunk+(1 if fps<27.0 else (-1 if fps>=29.0 else 0)),0,2)
	_slow_ms = now+(1500 if want>_shrunk else 6000)
	if want!=_shrunk: _shrunk = want; var q: int = _quality; _quality = -1; _set_quality(q)

func _exit_tree() -> void:
	if is_instance_valid(_interior):
		_interior.queue_free()
