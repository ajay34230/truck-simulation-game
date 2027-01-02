class_name GameUI
extends CanvasLayer
## Lightweight landscape UI layer. All artwork is Godot primitives/theme styles.

signal camera_requested
signal centre_requested
signal headlights_requested
signal signal_requested(way: int) # -1 left, 1 right, 0 both sides
signal pause_requested
signal recover_requested
signal horn_requested
signal wipers_requested
signal truck_selected(index: int)
signal contract_selected(index: int)
signal start_requested
signal truck_buy_requested(index: int)
signal upgrade_requested(index: int)
signal action_requested
signal menu_requested
signal quality_requested(index: int)
signal drive_mode_requested(mode: String)
signal controls_requested(size_index: int, opacity_index: int, sensitivity_index: int)

var throttle: float = 0.0
var brake: float = 0.0
var steering: float = 0.0
var handbrake: bool = false
## D, N or R. The game decides if a change is allowed, then calls set_drive_mode.
var drive_mode: String = "D"

const Kit = preload("res://scripts/menu_kit.gd")
const INK := Color("#ecf4ed")
const MUTED := Color("#a9b9ae")
const ACCENT := Color("#e3b45d")
const GREEN := Color("#4f8668")
const PANEL := Color("#142421e8")
const BG := Color("#0e1917")
const LINE := Color("#354c43")

var _screen: Control
var _pause_overlay: Control
var _hud_visible: bool = false
var _hold_controls: Dictionary = {}
var _mouse_holds: Dictionary = {}
var _touch_holds: Dictionary = {}
var _hud: Dictionary = {}
var _theme_cache: Theme
var _quality: int = 0
var control_size_index: int = 1
var control_opacity_index: int = 0
var steering_sensitivity_index: int = 1
var settings_options: Dictionary = {}
var input_enabled: bool = true
var font_scale: float = 1.0
var _menu_quality: OptionButton
var _menu_feedback: Label
var _wheel_mode: bool = false
var _wheel: WheelControl
var _wheel_touch: int = -1
var _wheel_value: float = 0.0
var _wheel_previous: Vector2 = Vector2.ZERO
var _wheel_mouse: bool = false
var _camera_mouse: bool = false
var _camera_drag: Vector2 = Vector2.ZERO
var _ui_blockers: Array[Control] = []
## One-press controls. They are read from raw touches as well, because Godot
## buttons only follow the first finger and a driver already holds a pedal.
var pad: Dictionary = {"steer":0.0,"gas":0.0,"brake":0.0,"handbrake":false}
var _tap_controls: Dictionary = {}
var _tap_touches: Dictionary = {}

# Original vector-drawn cockpit wheel: an open three-spoke rim, leather grip,
# metallic trim and an amber top-centre mark. No textures or extra sprites.
## The small stick to look around: the only way to turn the view on a phone, so a stray finger moves nothing.
class LookStick extends Control:
	var push: Vector2 = Vector2.ZERO:
		set(value):
			var n := value.limit_length(1.0)
			if not push.is_equal_approx(n): push = n; queue_redraw()
	var held: bool = false:
		set(value):
			if held != value: held = value; queue_redraw()

	func _draw() -> void:
		var c := size*0.5; var r: float = minf(size.x,size.y)*0.5-2.0
		draw_circle(c,r,Color(0.05,0.09,0.12,0.55)); draw_arc(c,r,0.0,TAU,40,Color(1,1,1,0.65),2.0,true)
		for k in 4:
			var out := Vector2.from_angle(float(k)*PI*0.5); var side := out.orthogonal()*r*0.10
			draw_colored_polygon(PackedVector2Array([c+out*r*0.88,c+out*r*0.72+side,c+out*r*0.72-side]),Color(1,1,1,0.75))
		var knob := c+push*r*0.42
		draw_circle(knob,r*0.44,Color("#f2a93b") if held else Color(0.92,0.95,0.97,0.85))
		draw_arc(knob,r*0.21,0.0,TAU,24,Color("#17222b"),2.0,true); draw_circle(knob,r*0.08,Color("#17222b"))

class WheelControl extends Control:
	var turn: float = 0.0:
		set(value):
			var n := clampf(value,-1.0,1.0)
			if not is_equal_approx(turn,n):
				turn = n
				queue_redraw()
	var engaged: bool = false:
		set(value):
			if engaged != value:
				engaged = value
				queue_redraw()

	func _spoke(c: Vector2, angle: float, radius: float, tint: Color) -> void:
		var forward := Vector2.from_angle(angle)
		var normal := forward.orthogonal()
		var points := PackedVector2Array([
			c+forward*radius*0.19+normal*radius*0.13,
			c+forward*radius*0.88+normal*radius*0.077,
			c+forward*radius*0.88-normal*radius*0.077,
			c+forward*radius*0.19-normal*radius*0.13
		])
		draw_colored_polygon(points,tint)
		draw_line(points[0],points[1],Color("#8c9790"),1.7,true)
		draw_line(points[2],points[3],Color("#111815"),2.0,true)

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x,size.y)*0.425
		var grip := radius*0.235
		var rotation := turn*1.8
		# Deep silhouette and inner bevel read clearly against bright roads
		# while the central holes remain transparent.
		draw_arc(center+Vector2(0,2),radius,0.0,TAU,48,Color("#080d0bbf"),grip+6.0,true)
		draw_arc(center,radius,0.0,TAU,48,Color("#a3a9a1"),grip+1.5,true)
		draw_arc(center,radius,0.0,TAU,48,Color("#1b201e"),grip-1.5,true)
		draw_arc(center,radius-3.0,0.0,TAU,48,Color("#343c36"),3.5,true)
		draw_arc(center,radius+grip*0.30,-PI*0.92,-PI*0.08,22,Color("#59625a"),2.0,true)
		draw_arc(center,radius-grip*0.47,PI*0.17,PI*0.83,18,Color("#0c120f"),2.2,true)
		for i: int in range(16):
			var angle := TAU*float(i)/16.0+rotation
			var d := Vector2.from_angle(angle)
			var start := center+d*(radius-grip*0.30)
			draw_line(start,start+d*2.3,Color("#555e56"),1.3,true)
		for angle: float in [0.05,PI-0.05,PI*0.5]:
			_spoke(center,angle+rotation,radius,Color("#38413b"))
		var hub := radius*0.30
		draw_circle(center+Vector2(0,2),hub+3.5,Color("#0a100dba"))
		draw_circle(center,hub+2.0,Color("#7a857b"))
		draw_circle(center,hub,Color("#242b26"))
		draw_arc(center,hub-3.0,-PI*0.93,-PI*0.07,20,Color("#646d64"),1.6,true)
		var emblem := Vector2.from_angle(-PI*0.5+rotation)
		draw_line(center-emblem*4.0,center+emblem*6.0,Color("#d9ad60"),3.2,true)
		var direction := Vector2.from_angle(-PI*0.5+rotation)
		var side := direction.orthogonal()
		var mark_center := center+direction*radius
		draw_colored_polygon(PackedVector2Array([mark_center+side*3.0+direction*grip*0.50,mark_center-side*3.0+direction*grip*0.50,mark_center-side*3.0-direction*grip*0.50,mark_center+side*3.0-direction*grip*0.50]),Color("#f5c56c"))
		if engaged:
			var start_angle := -PI*0.5
			var end_angle := start_angle+rotation
			if absf(rotation)>0.025:
				draw_arc(center,radius+grip*0.75,minf(start_angle,end_angle),maxf(start_angle,end_angle),24,Color("#edbd67"),2.6,true)


# Dashboard controls keep Godot Button's native touch/mouse semantics, but
# draw their own lean vector surface, icons and labels. The same widgets are
# reused at every control size so no per-device texture memory is required.
class DriveButton extends Button:
	var kind: String = "utility"
	var caption_scale: float = 1.0
	var held: bool = false:
		set(value):
			if held != value:
				held = value
				queue_redraw()
	var level: float = 0.0: # how far a tilted phone presses this pedal
		set(value):
			if absf(level-value) > 0.02 or value == 0.0 and level != 0.0:
				level = value
				queue_redraw()
	var status_on: bool = false:
		set(value):
			if status_on != value:
				status_on = value
				queue_redraw()
	var _box_normal: StyleBoxFlat
	var _box_active: StyleBoxFlat
	var _box_off: StyleBoxFlat
	var _plate: StyleBoxFlat
	var _plate_active: StyleBoxFlat
	var _accent: Color = Color("#edbd67")

	func _surface(bg: Color, border: Color, radius: int = 11, edge: int = 1, shadow: int = 2) -> StyleBoxFlat:
		var box := StyleBoxFlat.new()
		box.bg_color = bg
		box.border_color = border
		box.set_border_width_all(edge)
		box.set_corner_radius_all(radius)
		box.shadow_color = Color("#07110d9a")
		box.shadow_size = shadow
		box.shadow_offset = Vector2(0,2) if shadow > 0 else Vector2.ZERO
		return box

	func setup(control_kind: String, ui_scale: float) -> void:
		kind = control_kind
		caption_scale = ui_scale
		clip_text = true
		focus_mode = Control.FOCUS_NONE
		var empty := StyleBoxEmpty.new()
		for state: String in ["normal","hover","pressed","disabled","focus"]:
			add_theme_stylebox_override(state,empty)
		for state: String in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color"]:
			add_theme_color_override(state,Color.TRANSPARENT)
		_accent = Color("#d9927b") if kind=="brake" else Color("#eabe6d")
		_box_normal = _surface(Color("#1c2521ee"),Color("#65736a"),11,1,3)
		_box_active = _surface(Color("#39473c"),_accent,11,2,1)
		_box_off = _surface(Color("#1d2723b9"),Color("#404d45"),11,1,1)
		_plate = _surface(Color("#333c37"),Color("#8a968a"),8,1,1)
		_plate_active = _surface(Color("#45534a"),_accent,8,2,0)
		if kind == "gear":
			_box_active = _surface(Color("#f2b544"),Color("#ffe0a0"),10,2,1)
		if kind == "action":
			_box_normal = _surface(Color("#e8b966"),Color("#f9d493"),10,1,3)
			_box_active = _surface(Color("#ffd68a"),Color("#fff0b9"),10,2,1)
		button_down.connect(func(): held=true)
		button_up.connect(func(): held=false)

	func _text(value: String, c: Vector2, max_width: float, nominal: int, tint: Color) -> void:
		var font := get_theme_font("font")
		var font_size := maxi(9,roundi(float(nominal)*caption_scale))
		var measure := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
		while measure.x > max_width and font_size > 8:
			font_size -= 1
			measure = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
		var baseline := c.y + (font.get_ascent(font_size)-font.get_descent(font_size))*0.5
		draw_string(font,Vector2(c.x-measure.x*0.5,baseline),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,tint)

	func _line_icon(c: Vector2, s: float, tint: Color) -> void:
		var w := maxf(1.6,s*0.11)
		match kind:
			"left", "right":
				var sign_n := -1.0 if kind=="left" else 1.0
				draw_polyline(PackedVector2Array([c+Vector2(-sign_n*s*0.32,-s*0.33),c+Vector2(sign_n*s*0.35,0),c+Vector2(-sign_n*s*0.32,s*0.33)]),tint,w*1.8,true)
			"signal_left", "signal_right":
				var q := -1.0 if kind=="signal_left" else 1.0
				draw_colored_polygon(PackedVector2Array([c+Vector2(q*s*0.44,0),c+Vector2(q*s*0.02,-s*0.36),c+Vector2(q*s*0.02,-s*0.15),c+Vector2(-q*s*0.40,-s*0.15),c+Vector2(-q*s*0.40,s*0.15),c+Vector2(q*s*0.02,s*0.15),c+Vector2(q*s*0.02,s*0.36)]),tint)
			"hazard":
				for k: float in [0.46,0.20]: draw_polyline(PackedVector2Array([c+Vector2(0,-s*k),c+Vector2(s*k*0.95,s*k*0.72),c+Vector2(-s*k*0.95,s*k*0.72),c+Vector2(0,-s*k)]),tint,w,true)
			"pause":
				draw_rect(Rect2(c+Vector2(-s*0.30,-s*0.40),Vector2(s*0.22,s*0.80)),tint)
				draw_rect(Rect2(c+Vector2(s*0.08,-s*0.40),Vector2(s*0.22,s*0.80)),tint)
			"camera":
				draw_rect(Rect2(c-Vector2(s*0.43,s*0.30),Vector2(s*0.86,s*0.60)),tint,false,w)
				draw_rect(Rect2(c+Vector2(-s*0.24,-s*0.42),Vector2(s*0.31,s*0.12)),tint)
				draw_arc(c,s*0.18,0,TAU,16,tint,w,true)
			"lights":
				draw_arc(c+Vector2(s*0.06,0),s*0.30,-PI*0.52,PI*0.52,16,tint,w,true)
				draw_line(c+Vector2(s*0.06,-s*0.30),c+Vector2(s*0.06,s*0.30),tint,w,true)
				for yy: float in [-0.24,0.0,0.24]:
					draw_line(c+Vector2(-s*0.12,s*yy),c+Vector2(-s*0.47,s*(yy+0.06)),tint,w,true)
			"horn":
				draw_colored_polygon(PackedVector2Array([c+Vector2(-s*0.42,-s*0.15),c+Vector2(-s*0.13,-s*0.15),c+Vector2(s*0.16,-s*0.36),c+Vector2(s*0.16,s*0.36),c+Vector2(-s*0.13,s*0.15),c+Vector2(-s*0.42,s*0.15)]),tint)
				draw_arc(c+Vector2(s*0.12,0),s*0.30,-PI*0.35,PI*0.35,12,tint,w,true)
				draw_arc(c+Vector2(s*0.12,0),s*0.46,-PI*0.35,PI*0.35,12,tint,w,true)
			"wipers":
				draw_arc(c+Vector2(0,s*0.34),s*0.72,-PI*0.80,-PI*0.20,16,tint,w,true); draw_line(c+Vector2(0,s*0.34),c+Vector2(s*0.30,-s*0.24),tint,w*1.3,true)
				draw_circle(c+Vector2(0,s*0.34),s*0.07,tint)
			"centre":
				draw_arc(c,s*0.12,0,TAU,14,tint,w,true)
				for way: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]: draw_line(c+way*s*0.24,c+way*s*0.44,tint,w,true)
			"recover":
				draw_arc(c,s*0.32,0.10,TAU*0.82,22,tint,w*1.1,true)
				draw_colored_polygon(PackedVector2Array([c+Vector2(s*0.17,-s*0.41),c+Vector2(s*0.41,-s*0.19),c+Vector2(s*0.13,-s*0.10)]),tint)
			"handbrake":
				draw_arc(c,s*0.37,0,TAU,22,tint,w,true)
				draw_line(c+Vector2(-s*0.08,-s*0.22),c+Vector2(-s*0.08,s*0.22),tint,w,true)
				draw_arc(c+Vector2(-s*0.03,-s*0.10),s*0.12,-PI*0.52,PI*0.52,12,tint,w,true)
				draw_line(c+Vector2(-s*0.08,-s*0.22),c+Vector2(-s*0.03,-s*0.22),tint,w,true)
				draw_line(c+Vector2(-s*0.08,s*0.02),c+Vector2(-s*0.03,s*0.02),tint,w,true)
			"throttle":
				draw_polyline(PackedVector2Array([c+Vector2(-s*0.26,-s*0.04),c+Vector2(0,-s*0.31),c+Vector2(s*0.26,-s*0.04)]),tint,w*1.4,true)
				draw_line(c+Vector2(0,-s*0.27),c+Vector2(0,s*0.28),tint,w*1.4,true)
			"brake":
				var r := s*0.29
				var points := PackedVector2Array()
				for k: int in range(9):
					points.append(c+Vector2.from_angle(TAU*float(k)/8.0+PI/8.0)*r)
				draw_polyline(points,tint,w*1.4,true)
				draw_line(c-Vector2(r*0.45,0),c+Vector2(r*0.45,0),tint,w*1.5,true)

	func _pedal(active: bool) -> void:
		var r := Rect2(Vector2(10,8),Vector2(maxf(4,size.x-20),maxf(12,size.y-30)))
		if kind == "throttle":
			r.position.x += 4
			r.size.x -= 8
		var face := _plate_active if active else _plate
		draw_style_box(face,r)
		# Tactile machined grip: long parallel channels for accelerator,
		# broad cross-ribs for brake. These are real draw commands, not images.
		var tread := Color("#18221e") if not active else Color("#29362e")
		var shine := Color("#89938a")
		if kind == "throttle":
			for i: int in range(3):
				var x := r.position.x+r.size.x*(float(i+1)/4.0)
				draw_line(Vector2(x,r.position.y+7),Vector2(x,r.end.y-7),tread,3.3,true)
				draw_line(Vector2(x+1.6,r.position.y+7),Vector2(x+1.6,r.end.y-7),shine,0.8,true)
		else:
			for i: int in range(3):
				var y := r.position.y+r.size.y*(float(i+1)/4.0)
				draw_line(Vector2(r.position.x+7,y),Vector2(r.end.x-7,y),tread,4.2,true)
				draw_line(Vector2(r.position.x+7,y+2),Vector2(r.end.x-7,y+2),shine,0.8,true)
		if level > 0.0: # filled from below, as far as the phone is leaned
			draw_rect(Rect2(r.position+Vector2(4,4+(r.size.y-8)*(1.0-level)),Vector2(r.size.x-8,(r.size.y-8)*level)),Color(_accent,0.55))
		var c := r.get_center()
		draw_circle(c,minf(r.size.x,r.size.y)*0.28,Color("#19231ee5"))
		_line_icon(c,minf(r.size.x,r.size.y)*0.54,_accent)
		_text(text,Vector2(size.x*0.5,size.y-12.5),size.x-8.0,13,Color("#f2f5ef"))

	func _draw() -> void:
		if _box_normal == null:
			return
		var active := held or status_on or button_pressed
		var r := Rect2(Vector2(2,2),size-Vector2(4,5))
		draw_style_box(_box_off if disabled else (_box_active if active else _box_normal),r)
		var bright := Color("#f2f4ee")
		var icon_color := _accent if active else Color("#dce6dc")
		if kind == "action":
			_text(text, size*0.5,size.x-17.0,16,Color("#171e19") if not disabled else Color("#a6b2a7"))
		elif kind in ["throttle","brake"]:
			_pedal(active)
		elif kind in ["left","right"]:
			_line_icon(Vector2(size.x*0.5,size.y*0.39),minf(size.x,size.y)*0.48,icon_color)
			_text(text.to_upper(),Vector2(size.x*0.5,size.y*0.76),size.x-10.0,12,bright)
		elif kind == "gear":
			_text(text,size*0.5,size.x-8.0,24,Color("#171e19") if status_on else bright)
		else:
			_line_icon(Vector2(size.x*0.5,size.y*0.38),minf(size.x,size.y)*0.46,icon_color)
			_text(text,Vector2(size.x*0.5,size.y-11.0),size.x-4.0,11,bright)

## Round engine gauge. The needle is the truck's own RPM and the red part starts
## at the truck's own redline.
class Gauge extends Control:
	const FROM := PI*0.75
	const SWEEP := PI*1.5
	var rpm: float = 0.0
	var redline: float = 3000.0

	func show_rpm(value: float, limit: float) -> void:
		if absf(value-rpm) < 4.0 and is_equal_approx(limit,redline): return
		rpm = value
		redline = maxf(500.0,limit)
		queue_redraw()

	func _draw() -> void:
		var center := size*0.5
		var radius := minf(size.x,size.y)*0.5-4.0
		var thick := radius*0.13
		var full := redline*1.15
		var red_from := FROM+SWEEP*redline/full
		draw_arc(center,radius,FROM,FROM+SWEEP,48,Color("#3b474c"),thick,true)
		draw_arc(center,radius,red_from,FROM+SWEEP,12,Color("#d8553f"),thick,true)
		var now := FROM+SWEEP*clampf(rpm/full,0.0,1.0)
		draw_arc(center,radius,FROM,now,40,Color("#f2b544") if rpm < redline else Color("#ff7a5c"),thick,true)
		for mark: int in range(0,int(full/500.0)+1):
			var way := Vector2.from_angle(FROM+SWEEP*float(mark)*500.0/full)
			draw_line(center+way*radius*0.87,center+way*radius*(0.76 if mark%2==0 else 0.81),Color("#b3c0c2"),1.5,true)
		var tip := Vector2.from_angle(now)
		draw_line(center+tip*radius*0.72,center+tip*(radius+2.0),Color("#f1f5f2"),2.4,true)

# The navigation strip uses a real route-progress value. Actual route points
# can be added later without changing the HUD data contract.
class RouteStrip extends Control:
	var progress: float = 0.0:
		set(value):
			progress = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		var y := size.y * 0.6
		var start := Vector2(8.0, y)
		var end := Vector2(maxf(8.0, size.x - 8.0), y)
		draw_line(start, end, Color("#40564b"), 5.0, true)
		var dot := start.lerp(end, progress)
		draw_line(start, dot, Color("#e3b45d"), 5.0, true)
		draw_circle(start, 4.0, Color("#ecf4ed"))
		draw_circle(end, 4.0, Color("#7bb18c"))
		draw_circle(dot, 6.0, Color("#e3b45d"))
		draw_circle(dot, 2.0, Color("#15221e"))

class MiniMap extends Control:
	var points: PackedVector2Array = PackedVector2Array()
	var branches: Array[PackedVector2Array] = []
	var player: Vector2 = Vector2.ZERO

	func set_route(data: Variant, location: Variant, alternate_paths: Variant = []) -> void:
		points.clear()
		branches.clear()
		if alternate_paths is Array:
			for source: Variant in alternate_paths:
				var branch := PackedVector2Array()
				if source is Array or source is PackedVector2Array:
					for item: Variant in source:
						if item is Vector2:
							branch.append(item)
						elif item is Vector3:
							branch.append(Vector2(item.x,item.z))
				if branch.size() > 1:
					branches.append(branch)
		if data is Array or data is PackedVector2Array:
			for point: Variant in data:
				if point is Vector2:
					points.append(point)
				elif point is Vector3:
					points.append(Vector2(point.x, point.z))
		if location is Vector2:
			player = location
		elif location is Vector3:
			player = Vector2(location.x, location.z)
		elif not points.is_empty():
			player = points[0]
		visible = points.size() > 1
		queue_redraw()

	var roads: Array = [] # lines of the whole region
	var way := PackedVector2Array()
	var marks: Array = [] # [point, 0 done, 1 later, 2 next]
	var heading: float = 0.0
	var rivals := PackedVector2Array() # the other drivers of a race

	## A mission shows the roads round the truck, nose up, with the way in yellow.
	func set_network(all: Array, line: PackedVector2Array, places: Array, at: Vector2, turned: float) -> void:
		roads = all; way = line; marks = places; player = at; heading = turned; visible = true; clip_contents = true
		queue_redraw()

	func _draw_network() -> void:
		var zoom: float = size.x/1100.0; var middle := Vector2(size.x*0.5,size.y*0.68)
		draw_rect(Rect2(Vector2.ZERO,size),Color("#202a24"))
		var turn := Transform2D(-heading,middle)*Transform2D(0.0,Vector2(zoom,zoom),0.0,Vector2.ZERO)*Transform2D(0.0,-player)
		for line: PackedVector2Array in roads: _near(line,turn,Color("#74827a"),2.5)
		_near(way,turn,Color("#f2c14e"),4.0)
		for m: Array in marks:
			if int(m[1])==0: continue
			var p: Vector2 = turn*(m[0] as Vector2); p = p.clamp(Vector2(6,6),size-Vector2(6,6))
			draw_circle(p,5.0 if int(m[1])==2 else 3.5,Color("#78be8c") if int(m[1])==2 else Color("#d9dde0"))
		for r: Vector2 in rivals:
			var dot: Vector2 = turn*r
			if Rect2(Vector2.ZERO,size).has_point(dot): draw_circle(dot,4.0,Color("#e8604c"))
		draw_colored_polygon(PackedVector2Array([middle+Vector2(0,-8),middle+Vector2(6,6),middle+Vector2(0,3),middle+Vector2(-6,6)]),Color("#ffffff"))

	## Only the pieces that can be seen are drawn.
	func _near(line: PackedVector2Array, turn: Transform2D, color: Color, wide: float) -> void:
		var piece := PackedVector2Array()
		for i in line.size():
			var close: bool = line[i].distance_squared_to(player)<900.0*900.0
			if close: piece.append(turn*line[i])
			if (not close or i==line.size()-1) and not piece.is_empty():
				if piece.size()>1: draw_polyline(piece,color,wide,true)
				piece = PackedVector2Array()

	func _draw() -> void:
		if not roads.is_empty(): _draw_network(); return
		if points.size() < 2:
			return
		var min_point := player
		var max_point := player
		for point: Vector2 in points:
			min_point = min_point.min(point)
			max_point = max_point.max(point)
		for branch: PackedVector2Array in branches:
			for point: Vector2 in branch:
				min_point = min_point.min(point)
				max_point = max_point.max(point)
		var range_xy := max_point - min_point
		var extent := Vector2(maxf(1.0, range_xy.x), maxf(1.0, range_xy.y))
		var inner := size - Vector2(14,14)
		var zoom := minf(inner.x / extent.x, inner.y / extent.y)
		var origin := (size - extent * zoom) * 0.5
		var transformed := PackedVector2Array()
		for point: Vector2 in points:
			transformed.append(origin + (point - min_point) * zoom)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#202a24"))
		draw_polyline(transformed, Color("#69766b"), 6.0, true)
		for branch: PackedVector2Array in branches:
			var projected := PackedVector2Array()
			for point: Vector2 in branch:
				projected.append(origin+(point-min_point)*zoom)
			draw_polyline(projected,Color("#47959c"),2.5,true)
		draw_polyline(transformed, Color("#e5d6a5"), 2.0, true)
		var marker := origin + (player - min_point) * zoom
		draw_circle(marker, 5.0, Color("#e3b45d"))
		draw_circle(marker, 2.0, Color("#182c21"))
		draw_circle(transformed[-1], 3.0, Color("#78be8c"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_theme()

func _notification(what: int) -> void:
	# Android can cancel all touches on an OS interruption without generating
	# their normal release events. Never leave accelerator/brake engaged.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_reset_holds()

func _make_theme() -> void:
	if _theme_cache != null:
		return
	_theme_cache = Theme.new()
	_theme_cache.default_font_size = 15
	_theme_cache.set_color("font_color", "Label", INK)
	_theme_cache.set_color("font_color", "Button", INK)
	_theme_cache.set_color("font_hover_color", "Button", INK)
	_theme_cache.set_color("font_pressed_color", "Button", Color("#10211a"))
	_theme_cache.set_color("font_disabled_color", "Button", MUTED)
	_theme_cache.set_stylebox("normal", "Button", _style(Color("#263b32"), LINE, 7, 1, 8))
	_theme_cache.set_stylebox("hover", "Button", _style(Color("#3b5948"), Color("#6e9b79"), 7, 1, 8))
	_theme_cache.set_stylebox("pressed", "Button", _style(ACCENT, ACCENT, 7, 1, 8))
	_theme_cache.set_stylebox("focus", "Button", _style(Color(0, 0, 0, 0), ACCENT, 7, 2, 6))
	_theme_cache.set_stylebox("disabled", "Button", _style(Color("#1b2822"), Color("#2a3b32"), 7, 1, 8))
	_theme_cache.set_stylebox("panel", "PanelContainer", _style(PANEL, LINE, 12, 1, 11))
	_theme_cache.set_stylebox("background", "ProgressBar", _style(Color("#30433a"), Color(0,0,0,0), 4, 0, 0))
	_theme_cache.set_stylebox("fill", "ProgressBar", _style(GREEN, Color(0,0,0,0), 4, 0, 0))
	_theme_cache.set_constant("separation", "VBoxContainer", 6)
	_theme_cache.set_constant("separation", "HBoxContainer", 8)

func _style(bg: Color, border_color: Color, radius: int, border: int, padding: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border_color
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.content_margin_left = padding
	s.content_margin_right = padding
	s.content_margin_top = padding
	s.content_margin_bottom = padding
	return s

func _clear_screen() -> void:
	_reset_holds()
	_hold_controls.clear()
	_ui_blockers.clear()
	_tap_controls.clear()
	_wheel = null
	_hud.clear()
	_pause_overlay = null
	_menu_quality = null
	_menu_feedback = null
	if is_instance_valid(_screen):
		_screen.hide()
		remove_child(_screen)
		_screen.queue_free()
	_make_theme()
	_screen = Control.new()
	_screen.name = "GameScreen"
	_screen.theme = _theme_cache
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://scripts/safe_area.gd").apply(_screen)

func configure_settings(options: Dictionary) -> void:
	settings_options = options.duplicate()
	control_size_index = clampi(int(options.get("button_size",1)),0,2)
	control_opacity_index = clampi(int(options.get("button_opacity",2)),0,2)
	_wheel_mode = int(options.get("steering_mode",0)) >= 1
	tilt.setup(options)
	font_scale = float([0.9,1.0,1.13][clampi(int(options.get("text_size",1)),0,2)])

func hide_hud() -> void:
	_hud_visible = false
	input_enabled = false
	_reset_holds()
	if is_instance_valid(_screen): _screen.hide()

func suspend_input() -> void:
	input_enabled = false
	_reset_holds()

func _label(value: String, font_size: int = 15, color: Color = INK, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = Kit.t(value)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", roundi(font_size*font_scale))
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(value: String, callback: Callable, min_size: Vector2 = Vector2(0, 38), featured: bool = false) -> Button:
	var b := Button.new()
	b.text = tr(value)
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(callback)
	if featured:
		b.add_theme_stylebox_override("normal", _style(ACCENT, ACCENT, 7, 0, 9))
		b.add_theme_stylebox_override("hover", _style(Color("#f1c97c"), ACCENT, 7, 0, 9))
		b.add_theme_color_override("font_color", Color("#16241d"))
		b.add_theme_color_override("font_hover_color", Color("#16241d"))
	return b

func _panel(parent: Node, fill: Color = PANEL, padding: int = 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(fill, LINE, 10, 1, padding))
	parent.add_child(p)
	return p

func _box(parent: Node, vertical: bool = true, spacing: int = 6) -> BoxContainer:
	var b: BoxContainer
	if vertical:
		b = VBoxContainer.new()
	else:
		b = HBoxContainer.new()
	b.add_theme_constant_override("separation", spacing)
	parent.add_child(b)
	return b

func _expand(control: Control, horizontal: bool = true, vertical: bool = false) -> void:
	if horizontal:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vertical:
		control.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _place(control: Control, ax: float, ay: float, bx: float, by: float, x1: float, y1: float, x2: float, y2: float) -> void:
	control.anchor_left = ax
	control.anchor_top = ay
	control.anchor_right = bx
	control.anchor_bottom = by
	control.offset_left = x1
	control.offset_top = y1
	control.offset_right = x2
	control.offset_bottom = y2

func _entry(entry: Variant, keys: Array, fallback: Variant = "") -> Variant:
	if entry is Dictionary:
		for key: Variant in keys:
			if entry.has(key):
				return entry[key]
	return fallback

func _title(entry: Variant, fallback: String) -> String:
	if entry is String:
		return str(entry)
	return str(_entry(entry, ["name", "title"], fallback))

func _is_owned(owned: Array, i: int) -> bool:
	if owned.size() > i and typeof(owned[i]) == TYPE_BOOL:
		return bool(owned[i])
	return owned.has(i)

func _upgrade_level(upgrades: Array, index: int) -> String:
	if index >= upgrades.size():
		return "Stock"
	var upgrade: Variant = upgrades[index]
	if upgrade is Dictionary:
		if upgrade.is_empty():
			return "Stock"
		# Don't assume the game's upgrade representation is a single level.
		if upgrade.has("level"):
			return "Lv. %s" % str(upgrade["level"])
		var total: int = 0
		for value: Variant in upgrade.values():
			if value is int:
				total += maxi(0, value)
		return "%d upgrades" % total if total > 0 else "Stock"
	if upgrade is int or upgrade is float:
		return "Lv. %d" % int(upgrade) if int(upgrade) > 0 else "Stock"
	return "Stock"

func configure_controls(size_index: int, opacity_index: int, sensitivity_index: int) -> void:
	control_size_index = clampi(size_index,0,2)
	control_opacity_index = clampi(opacity_index,0,2)
	steering_sensitivity_index = clampi(sensitivity_index,0,2)

func _control_option(parent: Node, label_text: String, options: Array, index: int, callback: Callable) -> void:
	var item := _box(parent,true,2)
	item.add_child(_label(label_text,11,MUTED))
	var select := OptionButton.new()
	for opt in options: select.add_item(str(opt))
	select.select(index)
	select.custom_minimum_size = Vector2(115,32)
	select.item_selected.connect(callback)
	item.add_child(select)

func show_menu(coins: int, truck_models: Array, contracts: Array, selected_truck: int, selected_contract: int, owned: Array, upgrades: Array, quality_index: int = 0) -> void:
	_clear_screen()
	_hud_visible = false
	_quality = clampi(quality_index, 0, 3)
	var background := ColorRect.new()
	background.color = BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shell := _box(_screen, true, 9)
	_place(shell, 0.0, 0.0, 1.0, 1.0, 15, 10, -15, -10)

	var header := _box(shell, false, 10)
	var branding := _box(header, true, 1)
	_expand(branding)
	branding.add_child(_label("TRUCK SIMULATION GAME", 23, INK))
	branding.add_child(_label("BEYOND ROADS  /  MOUNTAIN EDITION", 12, MUTED))
	var coin_box := _panel(header, Color("#293728"), 8)
	coin_box.add_child(_label("COINS  %d" % coins, 17, ACCENT))

	var body := _box(shell, false, 10)
	_expand(body, true, true)
	var garage := _panel(body)
	_expand(garage, true, true)
	var garage_v := _box(garage, true, 5)
	garage_v.add_child(_label("Garage", 21, INK))
	garage_v.add_child(_label("Choose a truck suited to your cargo.", 12, MUTED, true))
	var truck_scroll := ScrollContainer.new()
	truck_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_expand(truck_scroll, true, true)
	garage_v.add_child(truck_scroll)
	var trucks := _box(truck_scroll, true, 6)
	_expand(trucks)
	for i in truck_models.size():
		var truck: Variant = truck_models[i]
		var is_owned := _is_owned(owned, i)
		var selected := i == selected_truck
		var card := _panel(trucks, Color("#33483c") if selected else Color("#21342c"), 6)
		var row := _box(card, false, 5)
		var info := _box(row, true, 2)
		_expand(info)
		info.add_child(_label(_title(truck, "Truck %d" % (i + 1)), 15, ACCENT if selected else INK))
		var capacity: Variant = _entry(truck, ["capacity_kg", "cargo_capacity_kg"], "")
		var detail := str(_entry(truck, ["description", "desc"], ""))
		if str(capacity) != "":
			detail = "%s kg capacity" % str(capacity)
		info.add_child(_label(detail if not detail.is_empty() else "Mountain delivery truck", 12, MUTED, true))
		info.add_child(_label(_upgrade_level(upgrades, i) if is_owned else "%s coins" % str(_entry(truck, ["price", "cost"], "—")), 11, MUTED))
		var actions := _box(row, true, 3)
		if is_owned:
			var pick := _button("Selected" if selected else "Select", func(): truck_selected.emit(i), Vector2(90, 31), selected)
			actions.add_child(pick)
			pick.disabled = selected
			var up_price := int(_entry(truck,["upgrade_price"],200))
			var up_btn := _button("Upgrade %d" % up_price, func(): upgrade_requested.emit(i), Vector2(102, 32))
			up_btn.disabled = coins < up_price or (i < upgrades.size() and int(upgrades[i]) >= 5)
			actions.add_child(up_btn)
		else:
			var buy_btn := _button("Buy", func(): truck_buy_requested.emit(i), Vector2(90, 36), true)
			buy_btn.disabled = coins < int(_entry(truck,["price"],0))
			actions.add_child(buy_btn)

	var jobs := _panel(body)
	_expand(jobs, true, true)
	var jobs_v := _box(jobs, true, 5)
	jobs_v.add_child(_label("Delivery contracts", 21, INK))
	jobs_v.add_child(_label("Collect cargo, drive the route and park safely.", 12, MUTED, true))
	var jobs_scroll := ScrollContainer.new()
	jobs_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_expand(jobs_scroll, true, true)
	jobs_v.add_child(jobs_scroll)
	var job_cards := _box(jobs_scroll, true, 6)
	_expand(job_cards)
	for i in contracts.size():
		var contract: Variant = contracts[i]
		var selected := selected_contract == i
		var job := _panel(job_cards, Color("#33483c") if selected else Color("#21342c"), 7)
		var job_row := _box(job, false, 7)
		var job_info := _box(job_row, true, 1)
		_expand(job_info)
		job_info.add_child(_label(_title(contract, "Delivery %d" % (i + 1)), 15, ACCENT if selected else INK, true))
		var cargo := str(_entry(contract, ["cargo", "cargo_name"], "Cargo"))
		var mass: Variant = _entry(contract, ["cargo_kg", "weight_kg", "weight"], "—")
		var km: Variant = _entry(contract, ["distance_km", "distance"], "—")
		job_info.add_child(_label("%s  •  %s kg  •  %s km" % [cargo, str(mass), str(km)], 12, MUTED, true))
		var reward: Variant = _entry(contract, ["reward", "coins", "base_reward"], "")
		if str(reward) != "":
			job_info.add_child(_label("%s coins" % str(reward), 12, ACCENT))
		var jbutton := _button("Selected" if selected else "Choose", func(): contract_selected.emit(i), Vector2(93, 38), selected)
		job_row.add_child(jbutton)
		jbutton.disabled = selected

	var controls := _box(shell,false,10)
	_control_option(controls,"Control size",["Small","Standard","Large"],control_size_index,func(i:int):
		control_size_index = i
		controls_requested.emit(i,control_opacity_index,steering_sensitivity_index))
	_control_option(controls,"Control opacity",["100%","85%","65%"],control_opacity_index,func(i:int):
		control_opacity_index = i
		controls_requested.emit(control_size_index,i,steering_sensitivity_index))
	_control_option(controls,"Steering",["Gentle","Normal","Quick"],steering_sensitivity_index,func(i:int):
		steering_sensitivity_index = i
		controls_requested.emit(control_size_index,control_opacity_index,i))
	var keys := _label("Keyboard: WASD · Space · E · C · H · R",12,MUTED,true)
	_expand(keys)
	keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(keys)
	var footer := _box(shell, false, 9)
	var settings := _box(footer, true, 2)
	settings.add_child(_label("Graphics", 11, MUTED))
	var preset := OptionButton.new()
	preset.custom_minimum_size = Vector2(165, 36)
	for tier: String in ["Ultra Lite", "Low", "Medium", "High", "Realistic (future)"]:
		preset.add_item(tier)
	preset.set_item_disabled(4, true)
	preset.select(_quality)
	preset.item_selected.connect(func(idx: int): 
		_quality = idx
		quality_requested.emit(idx)
	)
	settings.add_child(preset)
	_menu_quality = preset
	var compatible: bool = true
	var available := selected_truck >= 0 and selected_truck < truck_models.size() and selected_contract >= 0 and selected_contract < contracts.size()
	if available:
		var capacity := float(_entry(truck_models[selected_truck], ["capacity_kg", "cargo_capacity_kg"], 999999.0))
		var required := float(_entry(contracts[selected_contract], ["cargo_kg", "weight_kg", "weight"], 0.0))
		compatible = capacity >= required
	var note_text := "10 km mountain route  •  Offline"
	if not compatible:
		note_text = "Select a truck with enough cargo capacity."
	var note := _label(note_text, 14, MUTED if compatible else ACCENT, true)
	_expand(note)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(note)
	_menu_feedback = note
	var start := _button("START DELIVERY", func(): start_requested.emit(), Vector2(204, 48), true)
	footer.add_child(start)
	start.disabled = not available or not compatible or not _is_owned(owned, selected_truck)

func set_quality_index(index: int) -> void:
	_quality = clampi(index,0,3)
	if is_instance_valid(_menu_quality):
		_menu_quality.select(_quality)

func set_menu_feedback(message: String) -> void:
	if is_instance_valid(_menu_feedback):
		_menu_feedback.text = message
		_menu_feedback.add_theme_color_override("font_color", ACCENT)

func _hud_panel(ax: float, ay: float, bx: float, by: float, x1: float, y1: float, x2: float, y2: float) -> PanelContainer:
	var panel := _panel(_screen)
	panel.add_theme_stylebox_override("panel",_style(Color("#1c2420ee"),Color("#727e72"),12,1,10))
	_place(panel, ax, ay, bx, by, x1, y1, x2, y2)
	return panel

func _meter(parent: Node, key: String, caption: String, color: Color) -> void:
	var row := _box(parent, false, 4)
	var title := _label(caption, 11, MUTED)
	title.custom_minimum_size.x = 48
	row.add_child(title)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(60, 7)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("fill", _style(color, Color(0,0,0,0), 4, 0, 0))
	row.add_child(bar)
	var value := _label("100", 11, INK)
	value.custom_minimum_size.x = 27
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	_hud[key+"_row"] = row
	_hud[key] = bar
	_hud[key + "_label"] = value

func _drive_button(caption: String, key: String, min_size: Vector2, callback: Callable = Callable()) -> DriveButton:
	var button := DriveButton.new()
	button.text = Kit.t(caption)
	button.custom_minimum_size = min_size
	button.setup(key,font_scale)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button

func _hold_button(parent: Node, caption: String, key: String, min_size: Vector2) -> Button:
	var b := _drive_button(caption,key,min_size)
	b.button_down.connect(func():
		_mouse_holds[key] = true
		_refresh_holds()
	)
	b.button_up.connect(func():
		_mouse_holds.erase(key)
		_refresh_holds()
	)
	parent.add_child(b)
	_hold_controls[key] = b
	return b

func show_hud() -> void:
	_clear_screen()
	_hud_visible = true
	input_enabled = true
	_build_hud()
	set_drive_mode(drive_mode)

func set_drive_mode(mode: String) -> void:
	drive_mode = mode
	for key: String in ["R","N","D"]:
		if _hud.has("gear_"+key): _hud["gear_"+key].status_on = key == mode

func _tap_button(parent: Node, caption: String, key: String, icon_name: String, side: float, action: Callable) -> DriveButton:
	var node := _drive_button(caption,icon_name,Vector2(side,side),action)
	parent.add_child(node)
	_tap_controls[key] = node
	return node

func _build_hud() -> void:
	var cs: float = [0.85,1.0,1.15][control_size_index]
	var alpha: float = [0.45,0.70,1.0][control_opacity_index]
	var left_handed: bool = bool(settings_options.get("left_handed",false))
	var contrast: bool = bool(settings_options.get("high_contrast",false))
	var glass := _style(Color("#000000") if contrast else Color("#141d22d9"),Color("#f1f5f2") if contrast else Color("#53636a"),12,2 if contrast else 1,8)

	# Top left: where am I. Top centre: what to do. Top right: pause and view.
	var info := _panel(_screen)
	info.add_theme_stylebox_override("panel",glass)
	_place(info,0,0,0,0,12,10,164,12)
	_hud["info_panel"] = info
	_ui_blockers.append(info)
	var info_box := _box(info,true,2)
	var mini := MiniMap.new()
	mini.custom_minimum_size = Vector2(136,92)
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.hide()
	info_box.add_child(mini)
	_hud["minimap"] = mini
	var purse := _box(info_box,false,4)
	var coin := _label("0 coins",13,ACCENT)
	_expand(coin)
	purse.add_child(coin)
	var fps := _label("30 FPS",12,MUTED)
	purse.add_child(fps)
	_hud["coins"] = coin
	_hud["frame_rate"] = fps

	var nav := _panel(_screen)
	nav.add_theme_stylebox_override("panel",glass)
	_place(nav,0.5,0,0.5,0,-306,10,56,12)
	_hud["nav_panel"] = nav
	_ui_blockers.append(nav)
	var nav_v := _box(nav,true,2)
	var objective := _label("",17,INK,true)
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_v.add_child(objective)
	var line := _box(nav_v,false,8)
	var status := _label("",13,ACCENT)
	line.add_child(status)
	var route := RouteStrip.new()
	route.custom_minimum_size = Vector2(0,18)
	_expand(route)
	line.add_child(route)
	var distance := _label("",13,MUTED)
	line.add_child(distance)
	_hud["objective"] = objective
	_hud["distance"] = distance
	_hud["status"] = status
	_hud["route_progress"] = route

	var top := _box(_screen,false,10)
	_place(top,1,0,1,0,-12-138,10,-12,74)
	_ui_blockers.append(top)
	_tap_button(top,"View","camera","camera",64,func(): camera_requested.emit())
	_tap_button(top,"Pause","pause","pause",64,func(): pause_requested.emit())

	# Beside the task: a small gauge. The lower middle stays free for the truck and the road.
	var dash := _panel(_screen)
	dash.add_theme_stylebox_override("panel",_style(Color("#000000") if contrast else Color("#141d22d9"),Color("#f1f5f2") if contrast else Color("#53636a"),12,2 if contrast else 1,5))
	_place(dash,0.5,0,0.5,0,64,10,314,90)
	_hud["dash_panel"] = dash
	_ui_blockers.append(dash)
	var dash_row := _box(dash,false,8)
	var gauge := Gauge.new()
	gauge.custom_minimum_size = Vector2(76,70)
	dash_row.add_child(gauge)
	_hud["gauge"] = gauge
	var speed := _label("0",24,INK)
	var speed_unit := _label("km/h",10,MUTED)
	for item: Array in [[speed,-0.34,0.14],[speed_unit,0.14,0.36]]:
		var node: Label = item[0]
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gauge.add_child(node)
		_place(node,0,0.5+float(item[1]),1,0.5+float(item[2]),0,0,0,0)
	speed.add_theme_font_override("font",Kit.new().bold())
	_hud["speed"] = speed
	_hud["speed_unit"] = speed_unit
	var bars := _box(dash_row,true,0)
	_expand(bars)
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	var gear_row := _box(bars,false,6)
	gear_row.add_child(_label("Gear",11,MUTED))
	var gear := _label("N",16,ACCENT)
	gear.add_theme_font_override("font",Kit.new().bold())
	gear_row.add_child(gear)
	_hud["gear"] = gear
	var rpm := _label("0 RPM",11,MUTED)
	_expand(rpm)
	rpm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gear_row.add_child(rpm)
	_hud["rpm"] = rpm
	_meter(bars,"fuel","Fuel",ACCENT)
	_meter(bars,"cargo_condition","Cargo",Color("#86cf9c"))
	_meter(bars,"damage","Truck",Color("#9dc2d6"))
	var action := _drive_button("COLLECT / DELIVER","action",Vector2(292,64),func(): action_requested.emit())
	_screen.add_child(action)
	_place(action,0.5,1,0.5,1,-146,-76,146,-12)
	_tap_controls["action"] = action
	_ui_blockers.append(action)
	_hud["action"] = action

	# Two small columns between the middle and the thumbs.
	var stop_column := _box(_screen,true,10)
	var signal_column := _box(_screen,true,10)
	for item: Array in [[stop_column,left_handed],[signal_column,not left_handed]]:
		item[0].modulate.a = maxf(alpha,0.6)
		_ui_blockers.append(item[0])
		if item[1]: _place(item[0],0.5,1,0.5,1,156,-150,220,-12)
		else: _place(item[0],0.5,1,0.5,1,-220,-150,-156,-12)
	_tap_button(stop_column,"Recover","recover","recover",64,func(): recover_requested.emit())
	_hold_button(stop_column,"Handbrake","handbrake",Vector2(64,64))
	_tap_controls.erase("centre")
	if tilting():
		# Sets the way the phone is held now as straight ahead, no gas, no brake.
		var middle := _box(_screen,true,0)
		middle.modulate.a = maxf(alpha,0.6)
		_ui_blockers.append(middle)
		if left_handed: _place(middle,0.5,1,0.5,1,156,-372,220,-308)
		else: _place(middle,0.5,1,0.5,1,-220,-298,-156,-234)
		_tap_button(middle,"Centre","centre","centre",64,func(): tilt.centre(); centre_requested.emit())
	var light := _tap_button(signal_column,"Lights","lights","lights",64,func(): headlights_requested.emit())
	_hud["light_button"] = light
	_tap_button(signal_column,"Horn","horn","horn",64,func(): horn_requested.emit())

	# Indicators above the small columns; the hazard button only shows while the truck is slow or it is on.
	for item: Array in [["signal_left","Left",-1,-220,-224],["signal_right","Right",1,156,-224],["hazard","Hazard",0,156,-298]]:
		var holder := _box(_screen,true,0); holder.modulate.a = maxf(alpha,0.6); _ui_blockers.append(holder)
		_place(holder,0.5,1,0.5,1,item[3],item[4],int(item[3])+64,int(item[4])+64)
		_hud[item[0]] = _tap_button(holder,str(item[1]),str(item[0]),str(item[0]),64,func(): signal_requested.emit(int(item[2])))

	var wipe := _box(_screen,true,0); wipe.modulate.a = maxf(alpha,0.6); _ui_blockers.append(wipe); _place(wipe,0.5,1,0.5,1,-220,-372,-156,-308)
	_hud["wipers"] = _tap_button(wipe,"Wipers","wipers","wipers",64,func(): wipers_requested.emit()); wipe.visible = false # only in the cabin, in rain
	# Steering in one corner, pedals in the other.
	var steer := _box(_screen,false,10)
	steer.modulate.a = alpha
	var steer_width := 206.0*cs
	if left_handed: _place(steer,1,1,1,1,-12-steer_width,-12-116*cs,-12,-12)
	else: _place(steer,0,1,0,1,12,-12-116*cs,12+steer_width,-12)
	_hold_button(steer,"Left","left",Vector2(98,116)*cs)
	_hold_button(steer,"Right","right",Vector2(98,116)*cs)
	steer.visible = not _wheel_mode
	_ui_blockers.append(steer)
	_wheel = WheelControl.new()
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.modulate.a = alpha
	_screen.add_child(_wheel)
	var wheel_side := 200.0*cs
	if left_handed: _place(_wheel,1,1,1,1,-wheel_side-12,-wheel_side-12,-12,-12)
	else: _place(_wheel,0,1,0,1,12,-wheel_side-12,12+wheel_side,-12)
	_wheel.visible = _wheel_mode
	_hold_controls["wheel"] = _wheel
	_ui_blockers.append(_wheel)

	# The look stick stands above the steering, clear of wheel, pedals and indicators.
	_stick = LookStick.new(); _stick.mouse_filter = Control.MOUSE_FILTER_IGNORE; _stick.modulate.a = clampf(alpha,0.5,0.7); _screen.add_child(_stick)
	var above: float = -12.0-200.0*cs-10.0
	if left_handed: _place(_stick,1,1,1,1,-12-88,above-88,-12,above)
	else: _place(_stick,0,1,0,1,12,above-88,100,above)
	_hold_controls["look"] = _stick; _ui_blockers.append(_stick)

	var use_lever: bool = int(settings_options.get("reverse_mode",0)) == 0
	var pedals := _box(_screen,false,10)
	pedals.modulate.a = alpha
	_ui_blockers.append(pedals)
	var pedal_width := 206.0*cs
	if left_handed: _place(pedals,0,1,0,1,12,-12-150*cs,12+pedal_width,-12)
	else: _place(pedals,1,1,1,1,-12-pedal_width,-12-150*cs,-12,-12)
	var pedal_order := [["throttle","Gas",Vector2(90,150)],["brake","Brake" if use_lever else "Brake / back",Vector2(106,116)]]
	if not left_handed: pedal_order.reverse()
	for item: Array in pedal_order:
		_hold_button(pedals,str(item[1]),str(item[0]),item[2]*cs).size_flags_vertical = Control.SIZE_SHRINK_END
	if use_lever:
		var lever := _box(_screen,false,8)
		lever.modulate.a = maxf(alpha,0.7)
		_ui_blockers.append(lever)
		var lift := 12.0+150.0*cs+12.0
		if left_handed: _place(lever,0,1,0,1,12,-lift-64,12+208,-lift)
		else: _place(lever,1,1,1,1,-12-208,-lift-64,-12,-lift)
		for key: String in ["R","N","D"]:
			var node := _tap_button(lever,key,"gear_"+key,"gear",64,func(): drive_mode_requested.emit(key))
			_hud["gear_"+key] = node

func show_pause() -> void:
	if is_instance_valid(_pause_overlay):
		return
	_reset_holds()
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_screen.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay = overlay
	var shade := ColorRect.new()
	shade.color = Color("#08120ed9")
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu := _panel(overlay, Color("#142923"), 16)
	_place(menu,0.5,0.5,0.5,0.5,-156,-116,156,116)
	var v := _box(menu,true,10)
	var title := _label("Delivery paused",22, INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var hint := _label("Stay safe on the mountain.", 13, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	v.add_child(_button("Resume", func(): pause_requested.emit(), Vector2(270,50), true))
	v.add_child(_button("Return to garage", func(): menu_requested.emit(), Vector2(270,48)))

func hide_pause() -> void:
	if is_instance_valid(_pause_overlay):
		_pause_overlay.queue_free()
		_pause_overlay = null

func update_hud(data: Dictionary) -> void:
	if not _hud_visible or _hud.is_empty():
		return
	var speed := absf(float(data.get("speed_kmh", 0.0)))
	var mph: bool = int(settings_options.get("speed_units",0)) == 1
	if mph: speed *= 0.621371
	_hud["speed_unit"].text = "mph" if mph else "km/h"
	var hide_telemetry: bool = bool(settings_options.get("hud_hide",false))
	for panel_key in ["dash_panel","nav_panel","info_panel"]:
		_hud[panel_key].visible = not hide_telemetry
		_hud[panel_key].modulate.a = float(settings_options.get("hud_opacity",1.0))
	_hud["frame_rate"].visible = bool(settings_options.get("fps_counter",true))
	_hud["speed"].text = str(roundi(speed))
	_hud["rpm"].text = "%d RPM" % (roundi(float(data.get("rpm",0.0))/10.0)*10)
	_hud["gauge"].show_rpm(float(data.get("rpm",0.0)),float(data.get("redline",3000.0)))
	_hud["gear"].text = str(data.get("gear", "D"))
	_hud["coins"].text = Kit.t("%d coins" % int(data.get("coins", 0)))
	_hud["frame_rate"].text = "%d FPS" % int(data.get("frame_rate", 30))
	var distance := float(data.get("distance", 0.0))
	var total := maxf(1.0, float(data.get("total", 10000.0)))
	var miles: bool = int(settings_options.get("distance_units",0)) == 1
	var divisor: float = 1609.344 if miles else 1000.0
	_hud["distance"].text = Kit.t("%.1f / %.1f %s" % [distance/divisor,total/divisor,"mi" if miles else "km"])
	_hud["objective"].text = Kit.t(str(data.get("objective", "Mountain delivery")))
	var status_text := str(data.get("status", "Follow the route."))
	for key: String in ["region", "bridge_status"]:
		if data.has(key) and not str(data[key]).is_empty():
			status_text += " · " + str(data[key])
	_hud["status"].text = Kit.t(status_text)
	_hud["route_progress"].progress = float(data.get("route_progress", distance / total))
	_hud["route_progress"].visible = bool(settings_options.get("progress_visible",true))
	if data.has("minimap_roads") and bool(settings_options.get("minimap_visible",true)):
		_hud["minimap"].rivals = data.get("minimap_rivals",PackedVector2Array())
		_hud["minimap"].set_network(data["minimap_roads"],data["minimap_way"],data["minimap_places"],data.get("minimap_position",Vector2.ZERO),float(data.get("minimap_heading",0.0)))
	elif data.has("minimap_points") and bool(settings_options.get("minimap_visible",true)):
		_hud["minimap"].set_route(data["minimap_points"], data.get("minimap_position", Vector2.ZERO), data.get("minimap_branches",[]))
	else: _hud["minimap"].hide()
	var action_default := "COLLECT / DELIVER"
	match str(data.get("phase", "")):
		"pickup":
			action_default = "COLLECT CARGO"
		"drive":
			action_default = "DELIVER CARGO"
		"complete":
			action_default = "RETURN TO GARAGE"
	_hud["action"].text = Kit.t(str(data.get("action_label", action_default)))
	_hud["action"].visible = bool(data.get("action_available", true))
	_hud["light_button"].status_on = bool(data.get("headlights",false))
	var both: bool = bool(data.get("hazard",false)); var way: int = int(data.get("signal",0)); var lit: bool = bool(data.get("signal_lit",false))
	_hud["signal_left"].status_on = way<0 and lit; _hud["signal_right"].status_on = way>0 and lit; _hud["hazard"].status_on = both and lit
	_hud["wipers"].get_parent().visible = bool(data.get("wiper_button",false)); _hud["wipers"].status_on = bool(data.get("wipers",false))
	_hud["hazard"].get_parent().visible = both or float(data.get("speed_kmh",0.0))<8.0
	for key: String in ["fuel", "cargo_condition", "damage"]:
		var visible_key: String = "cargo_visible" if key == "cargo_condition" else key+"_visible"
		_hud[key+"_row"].visible = bool(settings_options.get(visible_key,true))
		var value := clampf(float(data.get(key, 0.0 if key == "damage" else 100.0)), 0.0, 100.0)
		if key == "damage":
			value = 100.0 - value
		_hud[key].value = value
		_hud[key + "_label"].text = str(roundi(value))

signal look_home
var _stick: LookStick
var _stick_touch: int = -1
var _stick_tap: int = -10000 # when the last short tap on the stick began
var _stick_moved: bool = false

## Where the look stick is pushed now, right and down are positive. The view stays when it is let go.
func look_push() -> Vector2: return _stick.push if _stick_touch >= 0 and is_instance_valid(_stick) else Vector2.ZERO

func _hold_stick(index: int, point: Vector2) -> void:
	_stick_touch = index; _stick.held = true; _stick_moved = false; _push_stick(point)
	var now: int = Time.get_ticks_msec()
	if now-_stick_tap < 350: _stick_tap = -10000; _stick_moved = true; look_home.emit()
	else: _stick_tap = now

func _push_stick(point: Vector2) -> void:
	var rect := _stick.get_global_rect(); var off: Vector2 = (point-rect.get_center())/(rect.size.x*0.42)
	if off.length() > 0.3: _stick_moved = true; _stick_tap = -10000
	_stick.push = off.normalized()*clampf(inverse_lerp(0.3,1.0,off.length()),0.0,1.0)

func _drop_stick() -> void:
	_stick_touch = -1
	if is_instance_valid(_stick): _stick.held = false; _stick.push = Vector2.ZERO

func consume_camera_drag() -> Vector2:
	var accumulated := _camera_drag
	_camera_drag = Vector2.ZERO
	return accumulated

func add_camera_drag(amount: Vector2) -> void:
	_camera_drag += amount

var tilt := TiltDrive.new()

func _reset_holds() -> void:
	_mouse_holds.clear()
	_touch_holds.clear()
	_tap_touches.clear()
	_drop_stick()
	_camera_mouse = false
	_camera_drag = Vector2.ZERO
	_wheel_touch = -1
	_wheel_mouse = false
	_wheel_value = 0.0
	_refresh_holds()

func _refresh_holds() -> void:
	var active: Dictionary = _mouse_holds.duplicate()
	for action: Variant in _touch_holds.values():
		if action is String and not action.is_empty():
			active[action] = true
	throttle = 1.0 if active.has("throttle") else 0.0
	brake = 1.0 if active.has("brake") else 0.0
	steering = (1.0 if active.has("right") else 0.0) - (1.0 if active.has("left") else 0.0)
	if active.has("wheel") or _wheel_mouse:
		steering = _wheel_value
	handbrake = active.has("handbrake")
	if is_instance_valid(_wheel):
		_wheel.turn = steering
		_wheel.engaged = active.has("wheel") or _wheel_mouse
	for key: String in _hold_controls:
		var control: Control = _hold_controls[key]
		if control is DriveButton:
			control.held = active.has(key)
	for key: String in _tap_controls:
		_tap_controls[key].held = _tap_touches.values().has(key)

func _tap_at(point: Vector2) -> String:
	for key: String in _tap_controls:
		var control: Control = _tap_controls[key]
		if control.is_visible_in_tree() and control.get_global_rect().has_point(point): return key
	return ""

func _action_at(point: Vector2) -> String:
	for key: String in _hold_controls:
		var control: Control = _hold_controls[key]
		if control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return key
	return ""

func _free_look_area(point: Vector2) -> bool:
	for control: Control in _ui_blockers:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return false
	return true

## The picture turned under the player's thumbs: let go of every control.
func screen_turned() -> void:
	_reset_holds()
	steering = 0.0

## Tilting the phone: right side down steers right, forward is gas, towards the driver is the
## brake. The wheel and the pedals on the screen show the result, and a finger on one of them
## counts more. Returns false when the device has no sensor, so everything keeps working by hand.
func apply_tilt(pull: Vector3, delta: float, spin: Vector3 = Vector3.ZERO) -> bool:
	if not input_enabled: tilt.let_go(); return pull.length() >= 1.0
	if not tilt.step(pull,spin,delta): return false
	if tilt.turned_over: screen_turned()
	for key: String in ["throttle","brake"]:
		if _hold_controls.has(key) and is_instance_valid(_hold_controls[key]): _hold_controls[key].level = tilt.gas if key == "throttle" else tilt.brake
	if _wheel_mouse or _touch_holds.values().has("wheel"): return true
	steering = tilt.steer
	if is_instance_valid(_wheel): _wheel.turn = steering
	return true

func tilting() -> bool: return int(settings_options.get("steering_mode",1)) == 2

## What the thumbs or the tilted phone ask for. A thumb on either pedal switches the tilt off.
func gas_wanted() -> float: return throttle if throttle > 0.0 or brake > 0.0 or not tilting() else tilt.gas
func brake_wanted() -> float: return brake if throttle > 0.0 or brake > 0.0 or not tilting() else tilt.brake

## Stick, triggers and held buttons of a connected controller.
func apply_pad(steer: float, gas: float, stop: float, hold: bool) -> void:
	pad = {"steer":steer if absf(steer) > 0.12 else 0.0,"gas":gas if gas > 0.05 else 0.0,"brake":stop if stop > 0.05 else 0.0,"handbrake":hold}
	if is_instance_valid(_wheel) and absf(float(pad.steer)) > 0.0: _wheel.turn = float(pad.steer)

func _start_wheel(point: Vector2) -> void:
	_wheel_value = 0.0
	_wheel_previous = point
	_refresh_holds()

func _drag_wheel(point: Vector2) -> void:
	if not is_instance_valid(_wheel):
		return
	var center: Vector2 = _wheel.get_global_rect().get_center()
	var past := _wheel_previous-center
	var now := point-center
	# Avoid unstable angle changes through the hub. A short horizontal gesture
	# close to the hub behaves like an analog horizontal slider.
	var delta := past.angle_to(now) if past.length() > 16.0 and now.length() > 16.0 else (point.x - _wheel_previous.x)/maxf(1.0,_wheel.size.x*0.30)
	_wheel_value = clampf(_wheel_value+delta/1.8,-1.0,1.0)
	_wheel_previous = point
	_refresh_holds()

func _release_touch(index: int) -> bool:
	if index == _stick_touch:
		_drop_stick()
		return true
	if _tap_touches.erase(index):
		_refresh_holds()
		return true
	if _touch_holds.has(index):
		if index == _wheel_touch:
			_wheel_touch = -1
			_wheel_value = 0.0
		_touch_holds.erase(index)
		_refresh_holds()
		return true
	return false

func _input(event: InputEvent) -> void:
	if not _hud_visible or not input_enabled or is_instance_valid(_pause_overlay):
		return
	# Every finger is handled below; the mouse copy of the first one would press twice.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.canceled:
			if _release_touch(touch.index):
				get_viewport().set_input_as_handled()
			return
		if touch.pressed:
			var action := _action_at(touch.position)
			var tap := _tap_at(touch.position) if action.is_empty() else ""
			if not tap.is_empty():
				_tap_touches[touch.index] = tap
				_refresh_holds()
				get_viewport().set_input_as_handled()
				_tap_controls[tap].pressed.emit()
			elif action == "wheel" and _wheel_touch < 0 and not _wheel_mouse:
				_wheel_touch = touch.index
				_touch_holds[touch.index] = action
				_start_wheel(touch.position)
				get_viewport().set_input_as_handled()
			elif action == "look":
				if _stick_touch < 0: _hold_stick(touch.index,touch.position)
				get_viewport().set_input_as_handled()
			elif not action.is_empty() and action != "wheel":
				_touch_holds[touch.index] = action
				_refresh_holds()
				get_viewport().set_input_as_handled()
		elif _release_touch(touch.index):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_touch:
			_push_stick(drag.position)
			get_viewport().set_input_as_handled()
		elif drag.index == _wheel_touch:
			_drag_wheel(drag.position)
			get_viewport().set_input_as_handled()
		elif _touch_holds.has(drag.index):
			var action := _action_at(drag.position)
			_touch_holds[drag.index] = "" if action in ["wheel","look"] else action
			_refresh_holds()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		# Emulated mouse events from an active finger must not steal ownership.
		if not _touch_holds.is_empty() or _stick_touch >= 0:
			return
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and _action_at(mouse.position) == "wheel":
			_wheel_mouse = true
			_start_wheel(mouse.position)
			get_viewport().set_input_as_handled()
		elif mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed and _wheel_mouse:
			_wheel_mouse = false
			_wheel_value = 0.0
			_refresh_holds()
			get_viewport().set_input_as_handled()
		elif mouse.button_index == MOUSE_BUTTON_RIGHT:
			_camera_mouse = mouse.pressed and _free_look_area(mouse.position)
			if _camera_mouse:
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _wheel_mouse:
			_drag_wheel(motion.position)
			get_viewport().set_input_as_handled()
		elif _camera_mouse:
			_camera_drag += motion.relative
			get_viewport().set_input_as_handled()
