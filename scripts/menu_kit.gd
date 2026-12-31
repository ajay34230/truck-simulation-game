class_name MenuKit
extends RefCounted
## Shared look, touch size, original icons and text lookup for every menu layer.
## Keeping these in one place makes pages consistent and translatable.

const BG := Color("#10161a")
const PANEL := Color("#1a2328")
const PANEL_ALT := Color("#243036")
const EDGE := Color("#3a4a50")
const MUTED := Color("#b3c0c2")
const INK := Color("#f1f5f2")
const AMBER := Color("#f2b544")
const GREEN := Color("#86cf9c")
const RED := Color("#f09a86")
## 48 dp is about 63 canvas pixels when the 540 pixel canvas fills a phone
## that is about 411 dp high in landscape.
const TOUCH := 64.0

const ICONS := {
	"back": "<path d='M15 4 L7 12 L15 20'/>",
	"left": "<path d='M15 5 L8 12 L15 19'/>",
	"right": "<path d='M9 5 L16 12 L9 19'/>",
	"play": "<path d='M7 4 L20 12 L7 20 Z' fill='#fff'/>",
	"jobs": "<path d='M3 8 L12 4 L21 8 L21 17 L12 21 L3 17 Z'/><path d='M3 8 L12 12 L21 8'/><path d='M12 12 L12 21'/>",
	"map": "<path d='M3 6 L9 4 L15 6 L21 4 L21 18 L15 20 L9 18 L3 20 Z'/><path d='M9 4 L9 18'/><path d='M15 6 L15 20'/>",
	"garage": "<path d='M3 10 L12 4 L21 10 L21 20 L3 20 Z'/><path d='M7 20 L7 13 L17 13 L17 20'/><path d='M7 16.5 L17 16.5'/>",
	"profile": "<circle cx='12' cy='8' r='4'/><path d='M4 21 C4 15.5 8 14 12 14 C16 14 20 15.5 20 21'/>",
	"settings": "<path d='M4 7 L20 7'/><path d='M4 12 L20 12'/><path d='M4 17 L20 17'/><circle cx='9' cy='7' r='2.4' fill='#fff'/><circle cx='15' cy='12' r='2.4' fill='#fff'/><circle cx='8' cy='17' r='2.4' fill='#fff'/>",
	"coin": "<circle cx='12' cy='12' r='8.5'/><circle cx='12' cy='12' r='4.2' fill='#fff'/>",
	"star": "<path d='M12 3.5 L14.6 9.3 L21 10 L16.2 14.2 L17.6 20.5 L12 17.2 L6.4 20.5 L7.8 14.2 L3 10 L9.4 9.3 Z' fill='#fff'/>",
	"knob": "<circle cx='12' cy='12' r='10' fill='#fff'/>"
}
static var _icon_cache: Dictionary = {}
static var _numbers: RegEx

var text_size: int = 1
var high_contrast: bool = false
var _bold: FontVariation

## Text lookup. Exact text first, then the same text with its numbers replaced
## by "#", then each part of a joined line. English passes straight through.
static func t(text: String) -> String:
	if text.is_empty() or not TranslationServer.get_locale().begins_with("hi"):
		return text
	var direct := String(TranslationServer.translate(text))
	if direct != text:
		return direct
	if _numbers == null:
		_numbers = RegEx.create_from_string("\\d+(?:[.,:]\\d+)*")
	var found := _numbers.search_all(text)
	if not found.is_empty():
		var key := _numbers.sub(text,"#",true)
		var form := String(TranslationServer.translate(key))
		if form != key:
			var pieces := form.split("#")
			var out := pieces[0]
			for i: int in range(1,pieces.size()):
				out += (found[i-1].get_string() if i-1 < found.size() else "")+pieces[i]
			return out
	for mark: String in ["\n"," · "," • "," / ",": "," | "]:
		if text.contains(mark):
			var parts := PackedStringArray()
			for part: String in text.split(mark):
				parts.append(t(part))
			return mark.join(parts)
	return text

static func icon(name: String, pixels: int = 28) -> Texture2D:
	var id := "%s%d" % [name,pixels]
	if not _icon_cache.has(id):
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='#fff' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'>"+str(ICONS.get(name,""))+"</svg>"
		var image := Image.new()
		if image.load_svg_from_string(svg,float(pixels)/24.0) != OK:
			image = Image.create(pixels,pixels,false,Image.FORMAT_RGBA8)
		_icon_cache[id] = ImageTexture.create_from_image(image)
	return _icon_cache[id]

func scaled(size: int) -> int:
	return maxi(12,roundi(float(size)*[0.92,1.0,1.14][clampi(text_size,0,2)]))

func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.75
	return _bold

func style(bg: Color, border: Color = EDGE, radius: int = 10, padding: int = 10, width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	if high_contrast and bg.a > 0.0 and bg != AMBER:
		box.bg_color = Color(bg.darkened(0.55),1.0)
		if width > 0 and border.a > 0.0: box.border_color = border if border == AMBER else Color("#c9d5d3")
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	return box

func theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = scaled(16)
	for kind: String in ["Button","CheckButton"]:
		result.set_color("font_color",kind,INK)
		result.set_color("font_hover_color",kind,INK)
		result.set_color("font_focus_color",kind,INK)
		result.set_color("font_pressed_color",kind,BG)
		result.set_color("font_hover_pressed_color",kind,BG)
		result.set_color("font_disabled_color",kind,Color("#7d8b8e"))
		result.set_color("icon_normal_color",kind,INK)
		result.set_color("icon_hover_color",kind,INK)
		result.set_color("icon_focus_color",kind,INK)
		result.set_color("icon_pressed_color",kind,BG)
		result.set_color("icon_disabled_color",kind,Color("#5d6a6d"))
		result.set_stylebox("normal",kind,style(PANEL_ALT,EDGE))
		result.set_stylebox("hover",kind,style(Color("#2f3e45"),Color("#6d8087")))
		result.set_stylebox("pressed",kind,style(AMBER,AMBER))
		result.set_stylebox("hover_pressed",kind,style(AMBER,AMBER))
		result.set_stylebox("disabled",kind,style(Color("#182024"),Color("#29353a")))
		result.set_stylebox("focus",kind,style(Color.TRANSPARENT,INK,10,10,3))
	result.set_stylebox("panel","PanelContainer",style(PANEL,EDGE,12,12))
	result.set_color("font_color","Label",INK)
	result.set_stylebox("background","ProgressBar",style(Color("#334046"),Color.TRANSPARENT,5,0,0))
	result.set_stylebox("fill","ProgressBar",style(AMBER,Color.TRANSPARENT,5,0,0))
	result.set_stylebox("slider","HSlider",style(Color("#3b4a50"),Color.TRANSPARENT,5,5,0))
	result.set_stylebox("grabber_area","HSlider",style(AMBER.darkened(0.25),Color.TRANSPARENT,5,5,0))
	result.set_stylebox("grabber_area_highlight","HSlider",style(AMBER,Color.TRANSPARENT,5,5,0))
	for state: String in ["grabber","grabber_highlight","grabber_disabled"]:
		result.set_icon(state,"HSlider",icon("knob",34))
	result.set_constant("scroll_deadzone","ScrollContainer",12)
	return result

func label(text: String, size: int = 16, color: Color = INK, wrap: bool = false) -> Label:
	var node := Label.new()
	node.text = t(text)
	node.add_theme_font_size_override("font_size",scaled(size))
	node.add_theme_color_override("font_color",INK if high_contrast and color == MUTED else color)
	if size >= 20: node.add_theme_font_override("font",bold())
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap: node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

func box(parent: Node, vertical: bool = true, gap: int = 8) -> BoxContainer:
	var result: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	result.add_theme_constant_override("separation",gap)
	parent.add_child(result)
	return result

func panel(parent: Node, color: Color = PANEL, padding: int = 12) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel",style(color,EDGE,12,padding))
	parent.add_child(node)
	return node

func grow(control: Control, horizontal: bool = true, vertical: bool = false) -> void:
	if horizontal: control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vertical: control.size_flags_vertical = Control.SIZE_EXPAND_FILL

func place(node: Control, ax: float, ay: float, bx: float, by: float, x1: float, y1: float, x2: float, y2: float) -> void:
	node.anchor_left = ax; node.anchor_top = ay; node.anchor_right = bx; node.anchor_bottom = by
	node.offset_left = x1; node.offset_top = y1; node.offset_right = x2; node.offset_bottom = y2

func scroll(parent: Node, gap: int = 8) -> BoxContainer:
	var area := ScrollContainer.new()
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.follow_focus = true
	grow(area,true,true)
	parent.add_child(area)
	var rows := box(area,true,gap)
	grow(rows)
	return rows

func feature(button: Button) -> void:
	button.add_theme_stylebox_override("normal",style(AMBER,AMBER,10,10,0))
	button.add_theme_stylebox_override("hover",style(Color("#ffcc6b"),AMBER,10,10,0))
	button.add_theme_stylebox_override("pressed",style(Color("#d3962a"),AMBER,10,10,0))
	button.add_theme_font_override("font",bold())
	for state: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:
		button.add_theme_color_override(state,BG)

func button(text: String, action: Callable, featured: bool = false, min_size: Vector2 = Vector2(0,TOUCH), icon_name: String = "", icon_pixels: int = 26) -> Button:
	var node := Button.new()
	node.text = t(text)
	node.custom_minimum_size = min_size
	node.focus_mode = Control.FOCUS_ALL
	if not icon_name.is_empty(): node.icon = icon(icon_name,icon_pixels)
	node.pressed.connect(action)
	if featured: feature(node)
	return node

## Full-width START button: the icon stays beside the word, not at the edge.
func start_button(text: String, action: Callable, side_space: float) -> Button:
	var node := button(text,action,true,Vector2(0,72),"play",30)
	node.add_theme_font_size_override("font_size",scaled(26))
	node.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: String in ["normal","hover","pressed"]:
		var face: StyleBoxFlat = node.get_theme_stylebox(state).duplicate()
		face.content_margin_left = side_space
		face.content_margin_right = side_space
		node.add_theme_stylebox_override(state,face)
	return node

## Tab row used by every hub and by settings. ids: [[id, title], ...]
func tabs(parent: Node, ids: Array, current: String, pick: Callable, vertical: bool = false) -> BoxContainer:
	var row := box(parent,vertical,6)
	for item: Array in ids:
		var id: String = item[0]
		var node := button(str(item[1]),pick.bind(id),id == current,Vector2(0 if vertical else 112,TOUCH if vertical else 56))
		node.set_meta("tab",id)
		row.add_child(node)
	return row

## Previous / value / next. Replaces drop-down lists, whose rows are too thin
## for a thumb. Emits `changed` with the new index.
class Stepper extends HBoxContainer:
	signal changed(index: int)
	var items: Array = []
	var index: int = 0
	var value_label: Label
	var previous: Button
	var next: Button

	func set_items(values: Array, selected: int) -> void:
		items = values
		index = clampi(selected,0,maxi(0,items.size()-1))
		_show()

	func step(direction: int) -> void:
		if items.size() < 2: return
		index = posmod(index+direction,items.size())
		_show()
		changed.emit(index)

	func set_locked(locked: bool) -> void:
		previous.disabled = locked
		next.disabled = locked

	func _show() -> void:
		value_label.text = MenuKit.t(str(items[index])) if index < items.size() else "-"

func stepper(values: Array, selected: int, action: Callable, width: float = 170.0) -> Stepper:
	var node := Stepper.new()
	node.add_theme_constant_override("separation",4)
	node.previous = button("",func(): node.step(-1),false,Vector2(TOUCH,TOUCH),"left")
	node.next = button("",func(): node.step(1),false,Vector2(TOUCH,TOUCH),"right")
	for side: Button in [node.previous,node.next]: side.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.value_label = label("",16,INK,true)
	node.value_label.custom_minimum_size.x = width
	node.value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grow(node.value_label)
	node.add_child(node.previous)
	node.add_child(node.value_label)
	node.add_child(node.next)
	node.set_items(values,selected)
	if action.is_valid(): node.changed.connect(action)
	return node

func toggle(on: bool, action: Callable) -> Button:
	var node := button("ON" if on else "OFF",func(): pass,false,Vector2(92,TOUCH))
	node.toggle_mode = true
	node.button_pressed = on
	node.toggled.connect(func(value: bool):
		node.text = t("ON" if value else "OFF")
		action.call(value))
	return node

## Yes / no question over a page. Returns the overlay so a layer can close it.
func dialog(parent: Control, title: String, detail: String, accept_text: String, accept: Callable, close: Callable) -> Control:
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color("#05090be0")
	overlay.add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := panel(center,PANEL,20)
	card.custom_minimum_size.x = 500
	var stack := box(card,true,14)
	stack.add_child(label(title,24,INK,true))
	stack.add_child(label(detail,16,MUTED,true))
	var row := box(stack,false,12)
	var cancel := button("Cancel",close)
	grow(cancel)
	row.add_child(cancel)
	var confirm := button(accept_text,func():
		close.call()
		accept.call()
	,true)
	grow(confirm)
	row.add_child(confirm)
	return overlay
