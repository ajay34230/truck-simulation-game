class_name GameUI
extends CanvasLayer
## Lightweight landscape UI layer. All artwork is Godot primitives/theme styles.

signal camera_requested
signal headlights_requested
signal pause_requested
signal recover_requested
signal horn_requested
signal truck_selected(index: int)
signal contract_selected(index: int)
signal start_requested
signal truck_buy_requested(index: int)
signal upgrade_requested(index: int)
signal action_requested
signal menu_requested
signal quality_requested(index: int)
signal controls_requested(size_index: int, opacity_index: int, sensitivity_index: int)

var throttle: float = 0.0
var brake: float = 0.0
var steering: float = 0.0
var handbrake: bool = false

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
var _camera_touch: int = -1
var _camera_mouse: bool = false
var _camera_drag: Vector2 = Vector2.ZERO
var _ui_blockers: Array[Control] = []

# Primitive analog steering wheel. Pointer rotation drives the same steering
# value as the original hold buttons so the vehicle API remains unchanged.
class WheelControl extends Control:
	var turn: float = 0.0:
		set(value):
			turn = clampf(value,-1.0,1.0)
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var radius := minf(size.x,size.y)*0.44
		draw_circle(c,radius+5.0,Color("#15231ddd"))
		draw_arc(c,radius,0.0,TAU,32,Color("#9bb0a1"),11.0,true)
		draw_arc(c,radius,0.0,TAU,32,Color("#263b32"),7.0,true)
		var spin := turn*1.8
		for spoke: float in [-PI*0.5,PI*0.15,PI*0.85]:
			var direction := Vector2.from_angle(spoke+spin)
			draw_line(c,c+direction*(radius-4.0),Color("#728779"),8.0,true)
		draw_circle(c,radius*0.28,Color("#253a2e"))
		draw_circle(c,radius*0.19,Color("#e3b45d"))
		var pointer := Vector2.from_angle(-PI*0.5+spin)
		draw_line(c+pointer*(radius-10.0),c+pointer*(radius+1.0),Color("#e3b45d"),4.0,true)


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

	func _draw() -> void:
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
		draw_rect(Rect2(Vector2.ZERO, size), Color("#20362d"))
		draw_polyline(transformed, Color("#758d77"), 6.0, true)
		for branch: PackedVector2Array in branches:
			var projected := PackedVector2Array()
			for point: Vector2 in branch:
				projected.append(origin+(point-min_point)*zoom)
			draw_polyline(projected,Color("#47959c"),2.5,true)
		draw_polyline(transformed, Color("#d0dfc8"), 2.0, true)
		var marker := origin + (player - min_point) * zoom
		draw_circle(marker, 5.0, Color("#e3b45d"))
		draw_circle(marker, 2.0, Color("#182c21"))
		draw_circle(transformed[-1], 3.0, Color("#78be8c"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_theme()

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
	_wheel_mode = int(options.get("steering_mode",0)) == 1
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
	l.text = tr(value)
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
	bar.custom_minimum_size = Vector2(65, 9)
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

func _hold_button(parent: Node, caption: String, key: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = tr(caption)
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", roundi(17*font_scale))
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
	var dash := _hud_panel(0,0,0,0,10,10,198,138)
	_hud["dash_panel"] = dash
	_ui_blockers.append(dash)
	var dash_v := _box(dash, true, 3)
	var speed_row := _box(dash_v, false, 4)
	var speed := _label("0", 30, INK)
	speed_row.add_child(speed)
	var speed_unit := _label("km/h", 11, MUTED)
	speed_unit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	speed_row.add_child(speed_unit)
	var gear := _label("D", 18, ACCENT)
	gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	speed_row.add_child(gear)
	_hud["speed_unit"] = speed_unit
	_hud["speed"] = speed
	_hud["gear"] = gear
	_meter(dash_v, "fuel", "FUEL", ACCENT)
	_meter(dash_v, "cargo_condition", "CARGO", Color("#77a780"))
	_meter(dash_v, "damage", "HEALTH", Color("#9dc291"))

	var nav := _hud_panel(0.5,0,0.5,0,-220,10,220,109)
	_hud["nav_panel"] = nav
	_ui_blockers.append(nav)
	var nav_row := _box(nav, false, 8)
	var mini := MiniMap.new()
	mini.custom_minimum_size = Vector2(104, 62)
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.hide()
	nav_row.add_child(mini)
	_hud["minimap"] = mini
	var nav_v := _box(nav_row, true, 1)
	_expand(nav_v, true, true)
	var head := _box(nav_v, false, 4)
	var objective := _label("Mountain delivery", 17, ACCENT, true)
	_expand(objective)
	head.add_child(objective)
	var distance := _label("0.0 / 10.0 km", 12, MUTED)
	distance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(distance)
	var status := _label("Collect cargo and follow the road.", 12, INK, true)
	nav_v.add_child(status)
	var route := RouteStrip.new()
	route.custom_minimum_size = Vector2(0, 15)
	nav_v.add_child(route)
	_hud["objective"] = objective
	_hud["distance"] = distance
	_hud["status"] = status
	_hud["route_progress"] = route

	var upper_right := _box(_screen, true, 5)
	_place(upper_right,1,0,1,0,-188,10,-10,146)
	_ui_blockers.append(upper_right)
	var info := _panel(upper_right, PANEL, 7)
	_hud["info_panel"] = info
	var info_row := _box(info, false, 3)
	var coin := _label("0 coins", 14, ACCENT)
	_expand(coin)
	info_row.add_child(coin)
	var fps := _label("30 FPS", 11, MUTED)
	info_row.add_child(fps)
	_hud["coins"] = coin
	_hud["frame_rate"] = fps
	var top_actions := _box(upper_right, false, 5)
	var pause := _button("Pause", func(): pause_requested.emit(), Vector2(0,40))
	var cam := _button("Camera", func(): camera_requested.emit(), Vector2(0,40))
	_expand(pause)
	_expand(cam)
	top_actions.add_child(pause)
	top_actions.add_child(cam)
	var secondary := _box(upper_right, false, 5)
	var light := _button("Lights", func(): headlights_requested.emit(), Vector2(0,40))
	var horn := _button("Horn", func(): horn_requested.emit(), Vector2(0,40))
	_expand(light)
	_expand(horn)
	secondary.add_child(light)
	secondary.add_child(horn)

	var cs: float = [0.85,1.0,1.15][control_size_index]
	var alpha: float = [0.45,0.70,1.0][control_opacity_index]
	var drive_left := _box(_screen, false, 7)
	drive_left.modulate.a = alpha
	if bool(settings_options.get("left_handed",false)):
		_place(drive_left,1,1,1,1,-12-210*cs,-102*cs,-12,-12)
	else:
		_place(drive_left,0,1,0,1,12,-102*cs,12+210*cs,-12)
	_hold_button(drive_left, "LEFT", "left", Vector2(98,86)*cs)
	_hold_button(drive_left, "RIGHT", "right", Vector2(98,86)*cs)
	drive_left.visible = not _wheel_mode
	_ui_blockers.append(drive_left)
	_wheel = WheelControl.new()
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.modulate.a = alpha
	_screen.add_child(_wheel)
	var wheel_side := 142.0*cs
	if bool(settings_options.get("left_handed",false)):
		_place(_wheel,1,1,1,1,-wheel_side-12,-wheel_side-12,-12,-12)
	else:
		_place(_wheel,0,1,0,1,12,-wheel_side-12,12+wheel_side,-12)
	_wheel.visible = _wheel_mode
	_hold_controls["wheel"] = _wheel
	_ui_blockers.append(_wheel)

	var drive_right := _box(_screen, false, 7)
	drive_right.modulate.a = alpha
	_ui_blockers.append(drive_right)
	if bool(settings_options.get("left_handed",false)):
		_place(drive_right,0,1,0,1,12,-122*cs,12+230*cs,-12)
	else:
		_place(drive_right,1,1,1,1,-12-230*cs,-122*cs,-12,-12)
	var reverse := _hold_button(drive_right, "BRAKE\nREV", "brake", Vector2(96,106)*cs)
	var gas := _hold_button(drive_right, "ACCEL\n▲", "throttle", Vector2(118,106)*cs)
	gas.add_theme_stylebox_override("normal", _style(Color("#355c47ee"), Color("#5b9772"), 12, 2, 6))
	reverse.add_theme_stylebox_override("normal", _style(Color("#4c3830ee"), Color("#9a7056"), 12, 2, 6))

	var center := _box(_screen, true, 5)
	center.modulate.a = alpha
	_ui_blockers.append(center)
	_place(center,0.5,1,0.5,1,-125*cs,-122*cs,125*cs,-12)
	var action := _button("COLLECT / DELIVER", func(): action_requested.emit(), Vector2(244,48)*cs, true)
	center.add_child(action)
	_hud["action"] = action
	var util := _box(center, false, 5)
	var hand := _hold_button(util, "HANDBRAKE", "handbrake", Vector2(128,50)*cs)
	hand.add_theme_font_size_override("font_size",12)
	util.add_child(_button("Recover", func(): recover_requested.emit(), Vector2(104,50)*cs))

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
	_hud["gear"].text = str(data.get("gear", "D"))
	_hud["coins"].text = "%d coins" % int(data.get("coins", 0))
	_hud["frame_rate"].text = "%d FPS" % int(data.get("frame_rate", 30))
	var distance := float(data.get("distance", 0.0))
	var total := maxf(1.0, float(data.get("total", 10000.0)))
	var miles: bool = int(settings_options.get("distance_units",0)) == 1
	var divisor: float = 1609.344 if miles else 1000.0
	_hud["distance"].text = "%.1f / %.1f %s" % [distance/divisor,total/divisor,"mi" if miles else "km"]
	_hud["objective"].text = str(data.get("objective", "Mountain delivery"))
	var status_text := str(data.get("status", "Follow the route."))
	for key: String in ["region", "bridge_status"]:
		if data.has(key) and not str(data[key]).is_empty():
			status_text += " · " + str(data[key])
	_hud["status"].text = status_text
	_hud["route_progress"].progress = float(data.get("route_progress", distance / total))
	_hud["route_progress"].visible = bool(settings_options.get("progress_visible",true))
	if data.has("minimap_points") and bool(settings_options.get("minimap_visible",true)):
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
	_hud["action"].text = str(data.get("action_label", action_default))
	_hud["action"].disabled = not bool(data.get("action_available", true))
	for key: String in ["fuel", "cargo_condition", "damage"]:
		var visible_key: String = "cargo_visible" if key == "cargo_condition" else key+"_visible"
		_hud[key+"_row"].visible = bool(settings_options.get(visible_key,true))
		var value := clampf(float(data.get(key, 0.0 if key == "damage" else 100.0)), 0.0, 100.0)
		if key == "damage":
			value = 100.0 - value
		_hud[key].value = value
		_hud[key + "_label"].text = str(roundi(value))

func consume_camera_drag() -> Vector2:
	var accumulated := _camera_drag
	_camera_drag = Vector2.ZERO
	return accumulated

func _reset_holds() -> void:
	_mouse_holds.clear()
	_touch_holds.clear()
	_camera_touch = -1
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

func _input(event: InputEvent) -> void:
	if not _hud_visible or not input_enabled or is_instance_valid(_pause_overlay):
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var action := _action_at(touch.position)
			if action == "wheel" and _wheel_touch < 0 and not _wheel_mouse:
				_wheel_touch = touch.index
				_touch_holds[touch.index] = action
				_start_wheel(touch.position)
				get_viewport().set_input_as_handled()
			elif not action.is_empty() and action != "wheel":
				_touch_holds[touch.index] = action
				_refresh_holds()
				get_viewport().set_input_as_handled()
			elif action.is_empty() and _camera_touch < 0 and _free_look_area(touch.position):
				_camera_touch = touch.index
				get_viewport().set_input_as_handled()
		elif touch.index == _camera_touch:
			_camera_touch = -1
			get_viewport().set_input_as_handled()
		elif _touch_holds.has(touch.index):
			if touch.index == _wheel_touch:
				_wheel_touch = -1
				_wheel_value = 0.0
			_touch_holds.erase(touch.index)
			_refresh_holds()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _camera_touch:
			_camera_drag += drag.relative
			get_viewport().set_input_as_handled()
		elif drag.index == _wheel_touch:
			_drag_wheel(drag.position)
			get_viewport().set_input_as_handled()
		elif _touch_holds.has(drag.index):
			var action := _action_at(drag.position)
			_touch_holds[drag.index] = "" if action == "wheel" else action
			_refresh_holds()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		# Emulated mouse events from an active finger must not steal ownership.
		if not _touch_holds.is_empty() or _camera_touch >= 0:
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
