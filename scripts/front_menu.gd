class_name FrontMenu
extends CanvasLayer
## Native, lightweight menu layer. The garage deliberately reveals the live 3D
## game viewport instead of creating a second world or model.

signal request(action: String, payload: Dictionary)

const BG := Color("#101513")
const PANEL := Color("#1c2520")
const PANEL_ALT := Color("#242f29")
const EDGE := Color("#3d4b42")
const MUTED := Color("#a8b4aa")
const INK := Color("#edf2e9")
const AMBER := Color("#edb757")
const GREEN := Color("#83bf97")
const RED := Color("#e18b78")
const NAV_ITEMS := [
	["home", "Home"], ["career", "Career"], ["contracts", "Contracts"],
	["map", "World map"], ["garage", "Garage"], ["achievements", "Achievements"],
	["profile", "Profile"], ["settings", "Settings"], ["help", "Help"],
	["credits", "Credits"], ["exit", "Exit"]
]
const COMPONENTS := [
	["engine", "Engine"], ["brakes", "Brakes"], ["suspension", "Suspension"],
	["tyres", "Tyres"], ["fuel", "Fuel tank"], ["durability", "Durability"],
	["cargo_capacity", "Cargo capacity"]
]
const PAINT_NAMES := ["Amber","Blue","Clay","Pine","Glacier","Graphite","Rose","Ochre","Slate"]
const PAINT_FALLBACK := ["#e6ab53","#5289af","#b86c51","#587b63","#d7d8d0","#454b54","#8d4957","#d0a44d","#6b79aa"]

var _screen: Control
var _dialog: Control
var _feedback: Label
var _theme: Theme
var _data: Dictionary = {}
var _page: String = "home"
var _quick: Dictionary = {}
var _quick_cargo: OptionButton
var _preview_index: int = -1
var _text_size_index: int = 1

class RouteMap extends Control:
	var points := PackedVector2Array()
	var branches: Array = []

	func set_points(value: Variant) -> void:
		points.clear()
		if value is Array or value is PackedVector2Array:
			for item: Variant in value:
				if item is Vector2:
					points.append(item)
				elif item is Vector3:
					points.append(Vector2(item.x, item.z))
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#18231d"))
		for x: int in range(0, int(size.x), 32):
			draw_line(Vector2(x,0),Vector2(x,size.y),Color("#25362b"),1.0)
		for y: int in range(0, int(size.y), 32):
			draw_line(Vector2(0,y),Vector2(size.x,y),Color("#25362b"),1.0)
		if points.size() < 2:
			return
		var low := points[0]
		var high := points[0]
		for point: Vector2 in points:
			low = low.min(point)
			high = high.max(point)
		for branch in branches:
			for point: Vector2 in branch:
				low=low.min(point); high=high.max(point)
		var ext := high - low
		ext = Vector2(maxf(1.0,ext.x),maxf(1.0,ext.y))
		var scale_factor := minf((size.x-45.0)/ext.x,(size.y-45.0)/ext.y)
		var offset := (size - ext*scale_factor)*0.5
		var projected := PackedVector2Array()
		for point: Vector2 in points:
			projected.append(offset+(point-low)*scale_factor)
		draw_polyline(projected,Color("#4c5d4f"),9.0,true)
		draw_polyline(projected,Color("#e3b45d"),3.0,true)
		for branch in branches:
			var alt := PackedVector2Array()
			for point: Vector2 in branch: alt.append(offset+(point-low)*scale_factor)
			if alt.size()>1: draw_polyline(alt,Color("#77b8b5"),2.0,true)
		for progress: float in [0.0,0.25,0.58,1.0]:
			var index := clampi(roundi(progress*float(projected.size()-1)),0,projected.size()-1)
			draw_circle(projected[index],6.0,Color("#e3b45d"))
			draw_circle(projected[index],3.0,Color("#253a2c"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	_setup_theme()

func _style(bg: Color, border: Color = EDGE, radius: int = 8, padding: int = 8, width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

func _setup_theme() -> void:
	if _theme != null:
		return
	_theme = Theme.new()
	_theme.default_font_size = _scaled(15)
	_theme.set_color("font_color","Label",INK)
	_theme.set_color("font_color","Button",INK)
	_theme.set_color("font_hover_color","Button",INK)
	_theme.set_color("font_pressed_color","Button",BG)
	_theme.set_color("font_disabled_color","Button",MUTED.darkened(0.10))
	_theme.set_stylebox("normal","Button",_style(PANEL_ALT,EDGE,7,6))
	_theme.set_stylebox("hover","Button",_style(Color("#364439"),AMBER,7,6))
	_theme.set_stylebox("pressed","Button",_style(AMBER,AMBER,7,6))
	_theme.set_stylebox("focus","Button",_style(Color.TRANSPARENT,AMBER,7,3,2))
	_theme.set_stylebox("disabled","Button",_style(Color("#19211c"),Color("#2f3a32"),7,6))
	_theme.set_stylebox("panel","PanelContainer",_style(PANEL,EDGE,11,10))
	_theme.set_constant("separation","VBoxContainer",7)
	_theme.set_constant("separation","HBoxContainer",8)
	_theme.set_constant("separation","GridContainer",8)
	_theme.set_stylebox("background","ProgressBar",_style(Color("#333f35"),Color.TRANSPARENT,4,0,0))
	_theme.set_stylebox("fill","ProgressBar",_style(AMBER,Color.TRANSPARENT,4,0,0))

func _scaled(size: int) -> int:
	return maxi(10,size+[-1,0,2][_text_size_index])

func set_text_size(index: int) -> void:
	_text_size_index = clampi(index,0,2)
	if _theme != null:
		_theme.default_font_size = _scaled(15)

func hide_menu() -> void:
	if is_instance_valid(_screen):
		_screen.hide()
		remove_child(_screen)
		_screen.queue_free()
	_screen = null
	_dialog = null
	_feedback = null

func _clear(data: Dictionary, page: String, transparent: bool = false) -> void:
	hide_menu()
	_setup_theme()
	_data = data
	_page = page
	_screen = Control.new()
	_screen.name = "FrontMenuScreen"
	_screen.theme = _theme
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://scripts/safe_area.gd").apply(_screen)
	if not transparent:
		var bg := ColorRect.new()
		bg.color = BG
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_screen.add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _place(node: Control, ax: float, ay: float, bx: float, by: float, x1: float, y1: float, x2: float, y2: float) -> void:
	node.anchor_left = ax
	node.anchor_top = ay
	node.anchor_right = bx
	node.anchor_bottom = by
	node.offset_left = x1
	node.offset_top = y1
	node.offset_right = x2
	node.offset_bottom = y2

func _box(parent: Node, vertical: bool = true, gap: int = 7) -> BoxContainer:
	var result: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	result.add_theme_constant_override("separation",gap)
	parent.add_child(result)
	return result

func _grow(control: Control, horizontal: bool = true, vertical: bool = false) -> void:
	if horizontal:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vertical:
		control.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _label(text: String, size: int = 15, color: Color = INK, wrap: bool = false) -> Label:
	var node := Label.new()
	node.text = tr(text)
	node.add_theme_font_size_override("font_size",_scaled(size))
	node.add_theme_color_override("font_color",color)
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

func _panel(parent: Node, color: Color = PANEL, padding: int = 10) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(color, EDGE, 10, padding))
	parent.add_child(panel)
	return panel

func _button(text: String, cb: Callable, featured: bool = false, min_size: Vector2 = Vector2(0,38)) -> Button:
	var node := Button.new()
	node.text = tr(text)
	node.custom_minimum_size = min_size
	node.focus_mode = Control.FOCUS_NONE
	node.pressed.connect(cb)
	if featured:
		node.add_theme_stylebox_override("normal",_style(AMBER,AMBER,7,6,0))
		node.add_theme_stylebox_override("hover",_style(Color("#f5ca7c"),AMBER,7,6,0))
		node.add_theme_color_override("font_color",BG)
		node.add_theme_color_override("font_hover_color",BG)
		node.add_theme_color_override("font_pressed_color",BG)
	return node

func _send(action: String, payload: Dictionary = {}) -> void:
	request.emit(action, payload)

func _go(page: String) -> void:
	if page == "settings":
		_send("settings")
	elif page == "exit":
		_confirm("Exit game?", "Your saved progress will remain on this device.", func(): _send("exit",{"confirmed":true}), "Exit")
	else:
		_send("navigate", {"page":page})

func _scroll(parent: Node, gap: int = 7) -> BoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grow(scroll,true,true)
	parent.add_child(scroll)
	var rows := _box(scroll,true,gap)
	_grow(rows)
	return rows

func _divider(parent: Node) -> void:
	var line := HSeparator.new()
	line.add_theme_stylebox_override("separator",_style(EDGE,Color.TRANSPARENT,0,0,0))
	parent.add_child(line)

func _entry(value: Variant, keys: Array, fallback: Variant = "") -> Variant:
	if value is Dictionary:
		for key: Variant in keys:
			if value.has(key):
				return value[key]
	return fallback

func _catalog() -> Array:
	var value: Variant = _data.get("trucks", [])
	return value if value is Array else []

func _contracts() -> Array:
	var value: Variant = _data.get("contracts", [])
	return value if value is Array else []

func _owned(index: int) -> bool:
	var items: Variant = _data.get("owned", [true])
	if items is Array:
		if index >= 0 and index < items.size() and typeof(items[index]) == TYPE_BOOL:
			return bool(items[index])
		return items.has(index)
	return index == 0

func _truck(index: int) -> Dictionary:
	var trucks := _catalog()
	if index >= 0 and index < trucks.size() and trucks[index] is Dictionary:
		return trucks[index]
	return {}

func _capacity(index: int) -> int:
	return int(_truck(index).get("capacity_kg",0))

func _truck_name(index: int) -> String:
	return str(_truck(index).get("name","Truck %d" % (index+1)))

func _at(key: String,index: int,fallback: Variant) -> Variant:
	var value: Variant = _data.get(key,[])
	if value is Array and index >= 0 and index < value.size():
		return value[index]
	if value is Dictionary:
		if value.has(index):
			return value[index]
		if value.has(str(index)):
			return value[str(index)]
	return fallback

func _coins() -> int:
	return int(_data.get("coins",0))

func _owned_count() -> int:
	var result := 0
	for i: int in range(_catalog().size()):
		if _owned(i):
			result += 1
	return result

func _number(key: String, fallback: float = 0.0) -> float:
	return float(_data.get(key,fallback))

func _topbar(parent: Node, title: String) -> void:
	var row := _box(parent,false,8)
	var brand := _box(row,true,1)
	_grow(brand)
	brand.add_child(_label("BEYOND ROADS",22,INK))
	brand.add_child(_label(title,12,MUTED))
	var wallet := _panel(row, Color("#2b3326"), 9)
	var wallet_row := _box(wallet,false,14)
	wallet_row.add_child(_label("COINS  %d" % _coins(),16,AMBER))
	wallet_row.add_child(_label("LV %d" % int(_data.get("level",1)),16,INK))
	_divider(parent)

func _nav(parent: Node) -> void:
	var nav := _panel(parent, Color("#19211c"), 5)
	nav.custom_minimum_size.x = 166
	var items := _box(nav,true,3)
	var navigation: Array = NAV_ITEMS
	if bool(_data.get("in_game",false)):
		navigation = [["world_map","World map"],["delivery_details","Delivery details"],["truck_status","Truck status"],["settings","Settings"]]
	for item: Array in navigation:
		var key: String = item[0]
		var text: String = item[1]
		var b := _button(text, _go.bind(key), _page == key, Vector2(154,32))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",_scaled(14))
		items.add_child(b)

func _feedback_bar(parent: Node) -> void:
	_feedback = _label("",13,AMBER,true)
	_feedback.custom_minimum_size.y = 19
	parent.add_child(_feedback)

func show_feedback(text: String) -> void:
	if is_instance_valid(_feedback):
		_feedback.text = text

func _shell(title: String) -> BoxContainer:
	var shell := _box(_screen,true,7)
	_place(shell,0,0,1,1,14,10,-14,-10)
	_topbar(shell,title)
	var row := _box(shell,false,10)
	_grow(row,true,true)
	_nav(row)
	var body := _box(row,true,7)
	_grow(body,true,true)
	_feedback_bar(shell)
	return body

func _heading(parent: Node, title: String, detail: String = "") -> void:
	parent.add_child(_label(title,23,INK))
	if not detail.is_empty():
		parent.add_child(_label(detail,13,MUTED,true))

func _metric(parent: Node, label: String, value: String, color: Color = INK) -> void:
	var panel := _panel(parent,PANEL_ALT,10)
	_grow(panel)
	var stack := _box(panel,true,2)
	stack.add_child(_label(label,12,MUTED,true))
	stack.add_child(_label(value,25,color,true))

func _confirm(title: String, detail: String, accept: Callable, label: String = "Confirm") -> void:
	if is_instance_valid(_dialog):
		return
	var overlay := Control.new()
	_screen.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog = overlay
	var dark := ColorRect.new()
	dark.color = Color("#07110bdd")
	overlay.add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel(overlay,Color("#243128"),15)
	_place(panel,0.5,0.5,0.5,0.5,-210,-108,210,108)
	var stack := _box(panel,true,12)
	stack.add_child(_label(title,23,INK,true))
	stack.add_child(_label(detail,14,MUTED,true))
	var row := _box(stack,false,8)
	var cancel := _button("Cancel", _dismiss_dialog,false,Vector2(0,44))
	_grow(cancel)
	row.add_child(cancel)
	var confirm := _button(label,func():
		_dismiss_dialog()
		accept.call()
	,true,Vector2(0,44))
	_grow(confirm)
	row.add_child(confirm)

func _dismiss_dialog() -> void:
	if is_instance_valid(_dialog):
		_dialog.hide()
		_dialog.queue_free()
	_dialog = null

func show_home(data: Dictionary) -> void:
	_clear(data,"home")
	var body := _shell("TRUCK SIMULATION GAME  /  MOUNTAIN EDITION")
	var feature := _panel(body,Color("#26372c"),14)
	_grow(feature)
	var intro := _box(feature,true,3)
	intro.add_child(_label("THE MOUNTAIN ROUTE",12,AMBER))
	intro.add_child(_label("Drive beyond the ordinary.",29,INK,true))
	intro.add_child(_label("73 km of roads · 10 environments · Offline delivery career",14,MUTED,true))
	var actions := _box(body,false,8)
	var resume := _button("CONTINUE JOURNEY" if bool(data.get("has_journey",false)) else "CONTINUE  ·  NO SAVE",func(): _send("continue"),true,Vector2(0,55))
	resume.disabled = not bool(data.get("has_journey",false))
	_grow(resume)
	actions.add_child(resume)
	var restart := _button("NEW GAME",func():
		_confirm("Start a new career?","This resets your existing career, coins, trucks and saved journey. This cannot be undone.",func(): _send("new_game",{"confirmed":true}),"Reset career")
	,false,Vector2(0,55))
	_grow(restart)
	actions.add_child(restart)
	var quick := _button("QUICK DRIVE",func(): _go("quick_drive"),false,Vector2(0,55))
	_grow(quick)
	actions.add_child(quick)
	var summary := _box(body,false,7)
	_metric(summary,"DELIVERIES",str(int(data.get("completed",0))))
	_metric(summary,"OWNED TRUCKS","%d / %d" % [_owned_count(),_catalog().size()])
	_metric(summary,"FARTHEST ROUTE","%.1f km" % (_number("best_distance")/1000.0),AMBER)
	var next := _panel(body,PANEL,10)
	var next_row := _box(next,false,8)
	var info := _box(next_row,true,2)
	_grow(info)
	info.add_child(_label("Your next delivery",17,INK))
	var contracts := _contracts()
	var selected := int(data.get("selected_contract",0))
	var c: Variant = contracts[selected] if selected >= 0 and selected < contracts.size() else {}
	info.add_child(_label(str(_entry(c,["name"],"Choose a contract to begin.")),13,MUTED,true))
	var choose := _button("View contracts",func(): _go("contracts"),true,Vector2(147,44))
	next_row.add_child(choose)

func show_page(page: String, data: Dictionary) -> void:
	if page == "home":
		show_home(data)
		return
	if page == "settings":
		_send("settings")
		return
	if page == "garage":
		_preview_index = int(data.get("selected_truck",0))
		_show_garage(data)
		return
	_clear(data,page)
	var body := _shell("MOUNTAIN EDITION")
	match page:
		"career": _career(body)
		"contracts": _contracts_page(body)
		"map", "world_map": _map_page(body)
		"quick_drive", "quick": _quick_page(body)
		"achievements": _achievements(body)
		"profile": _profile(body)
		"help": _help(body)
		"credits", "privacy": _credits(body)
		"delivery_details": _delivery_details(body)
		"truck_status": _truck_status(body)
		_:
			_heading(body,"Beyond Roads Trial","This page is not available in the trial.")
	if bool(data.get("in_game",false)):
		body.add_child(_button("Back to pause",func(): _send("navigate",{"page":"pause"}),true,Vector2(0,38)))

func _xp_progress(parent: Node, data: Dictionary) -> void:
	var xp := int(data.get("xp",0))
	var level := int(data.get("level",data.get("level_after",1)))
	var next := int(data.get("next_level_xp",0))
	var row := _box(parent,false,8)
	var caption := _label("Level %d  •  %d XP%s" % [level,xp," / %d XP" % next if next > 0 else ""],13,MUTED)
	row.add_child(caption)
	if data.has("xp_progress"):
		var xp_bar := ProgressBar.new()
		xp_bar.min_value = 0.0
		xp_bar.max_value = 1.0
		xp_bar.value = clampf(float(data.get("xp_progress",0.0)),0.0,1.0)
		xp_bar.show_percentage = false
		xp_bar.custom_minimum_size = Vector2(85,10)
		xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_grow(xp_bar)
		row.add_child(xp_bar)

func _career(body: BoxContainer) -> void:
	_heading(body,"Career","Complete contracts to earn coins and experience.")
	var metrics := _box(body,false,7)
	var stats: Variant = _data.get("stats",{})
	_metric(metrics,"DELIVERIES",str(int(_data.get("completed",0))))
	_metric(metrics,"CAREER DISTANCE","%.1f km" % (float(_entry(stats,["total_distance_m"],0.0))/1000.0))
	_metric(metrics,"TOTAL EARNED",str(int(_entry(stats,["total_earned"],0))),AMBER)
	_xp_progress(body,_data)
	var line := _label("Clean deliveries %d  ·  Milestones %d / %d  ·  10 regions available" % [int(_entry(stats,["clean_deliveries"],0)),int(_data.get("achievements_unlocked",0)),int(_data.get("achievement_total",0))],13,MUTED,true)
	body.add_child(line)
	var history_panel := _panel(body)
	_grow(history_panel,true,true)
	var contents := _box(history_panel,true,5)
	contents.add_child(_label("Delivery history",18,INK))
	var rows := _scroll(contents,5)
	var history: Variant = _data.get("history",[])
	if not history is Array or history.is_empty():
		rows.add_child(_label("No completed deliveries yet.",14,MUTED,true))
	else:
		for item: Variant in history:
			var row := _panel(rows,PANEL_ALT,6)
			var line_row := _box(row,false,7)
			var detail := _box(line_row,true,1)
			_grow(detail)
			detail.add_child(_label(str(_entry(item,["contract","contract_name","name","title"],"Delivery")),14,INK,true))
			detail.add_child(_label("%.1f km · %d kg · %s" % [float(_entry(item,["distance_m"],0.0))/1000.0,int(_entry(item,["cargo_kg"],0)),_duration(float(_entry(item,["elapsed"],0.0)))],12,MUTED,true))
			line_row.add_child(_label("+%d coins" % int(_entry(item,["reward","coins"],0)),14,AMBER))
	var footer := _box(body,false,7)
	footer.add_child(_label("Difficulty",13,MUTED))
	var difficulty := OptionButton.new()
	for mode: String in ["Easy","Normal","Hard","Simulation"]:
		difficulty.add_item(mode)
	difficulty.select(clampi(int(_data.get("difficulty",1)),0,3))
	difficulty.disabled = bool(_data.get("in_game",false))
	difficulty.custom_minimum_size = Vector2(135,40)
	difficulty.item_selected.connect(func(i: int): _send("difficulty",{"index":i}))
	footer.add_child(difficulty)
	var action := _button("Find a contract",func(): _go("contracts"),true,Vector2(0,42))
	_grow(action)
	footer.add_child(action)

func _contracts_page(body: BoxContainer) -> void:
	_heading(body,"Delivery contracts","Choose a job and an owned truck with sufficient cargo capacity.")
	var selected := int(_data.get("selected_truck",0))
	var truck_row := _box(body,false,8)
	var truck_label := _label("Truck: " + _truck_name(selected) + "  ·  %d kg capacity" % _capacity(selected),14,MUTED,true)
	_grow(truck_label)
	truck_row.add_child(truck_label)
	truck_row.add_child(_button("Change truck",func(): _go("garage"),false,Vector2(130,32)))
	var rows := _scroll(body,7)
	var contracts := _contracts()
	for i: int in range(contracts.size()):
		var job: Variant = contracts[i]
		var mass := int(_entry(job,["cargo_kg","weight_kg"],0))
		var eligible := _owned(selected) and _capacity(selected) >= mass
		var card := _panel(rows,Color("#354335") if i==int(_data.get("selected_contract",-1)) else PANEL_ALT,9)
		var row := _box(card,false,9)
		var info := _box(row,true,2)
		_grow(info)
		info.add_child(_label(str(_entry(job,["name"],"Contract")),17,INK,true))
		info.add_child(_label("%s • %d kg • %.1f km" % [str(_entry(job,["cargo"],"Cargo")),mass,float(_entry(job,["distance_km"],0.0))],13,MUTED,true))
		var difficulty := int(_entry(job,["difficulty"],1))
		info.add_child(_label("Difficulty %d" % difficulty if eligible else "Truck capacity insufficient",12,MUTED if eligible else RED))
		var right := _box(row,true,4)
		right.add_child(_label("%d coins" % int(_entry(job,["reward"],0)),16,AMBER))
		var accept := _button("Start delivery",_send.bind("start_contract",{"index":i}),eligible,Vector2(138,38))
		accept.disabled = not eligible
		right.add_child(accept)

func _show_garage(data: Dictionary) -> void:
	_clear(data,"garage",true)
	# Keep the central scenery region clear for the live truck and camera.
	var header := _panel(_screen,Color("#17231df5"),8)
	_place(header,0,0,1,0,14,10,-14,69)
	var header_v := _box(header,true,2)
	_topbar(header_v,"GARAGE  /  LIVE TRUCK PREVIEW")
	var nav_holder := _box(_screen,true,2)
	_place(nav_holder,0,0,0,1,14,82,181,-12)
	_nav(nav_holder)
	var selected := clampi(_preview_index if _preview_index >= 0 else int(data.get("selected_truck",0)),0,maxi(0,_catalog().size()-1))
	var preview_tag := _panel(_screen, Color("#19261dbf"), 7)
	_place(preview_tag,0,0,0,0,192,83,626,138)
	var tag := _box(preview_tag,true,1)
	tag.add_child(_label(_truck_name(selected),20,INK))
	tag.add_child(_label("Live 3D truck  •  %d kg payload" % _capacity(selected),12,MUTED))
	var bottom := _panel(_screen,Color("#15231ded"),7)
	_place(bottom,0,1,1,1,192,-118,-328,-12)
	var bottom_v := _box(bottom,true,5)
	var selector := _box(bottom_v,false,6)
	for i: int in range(_catalog().size()):
		var owned := _owned(i)
		var model := _truck(i)
		var choice := _button(_truck_name(i) if owned else "%s\n%d coins" % [_truck_name(i),int(model.get("price",0))],_preview.bind(i),i==selected,Vector2(0,46))
		_grow(choice)
		choice.add_theme_font_size_override("font_size",_scaled(12))
		selector.add_child(choice)
	_feedback = _label("",12,AMBER,true)
	_feedback.custom_minimum_size.y = 23
	bottom_v.add_child(_feedback)

	var service := _panel(_screen,Color("#16231df5"),8)
	_place(service,1,0,1,1,-316,82,-14,-12)
	var service_v := _box(service,true,5)
	service_v.add_child(_label("Truck workshop",20,INK))
	var specs := _truck(selected)
	service_v.add_child(_label(str(specs.get("description","Mountain delivery truck")),12,MUTED,true))
	var health := clampf(float(specs.get("condition",_at("truck_condition",selected,100.0))),0.0,100.0)
	var health_fmt := _label("Condition  %.0f%%   ·   Payload  %d kg" % [health,_capacity(selected)],12,GREEN if health > 70 else RED,true)
	service_v.add_child(health_fmt)
	var is_current := selected == int(data.get("selected_truck",0))
	var purchase := int(specs.get("price",0))
	var select_button := _button("Selected truck" if is_current and _owned(selected) else ("Use this truck" if _owned(selected) else "Buy for %d coins" % purchase),_send.bind("select_truck",{"index":selected}) if _owned(selected) else _send.bind("buy_truck",{"index":selected}),true,Vector2(0,35))
	select_button.disabled = (_owned(selected) and is_current) or (not _owned(selected) and _coins()<purchase)
	service_v.add_child(select_button)
	var maintenance := _box(service_v,false,5)
	var repair_cost := int(specs.get("repair_price",0))
	var repair := _button("Repair %d" % repair_cost,_send.bind("repair_truck",{"index":selected}),false,Vector2(0,34))
	repair.disabled = not _owned(selected) or repair_cost <= 0 or repair_cost > _coins()
	_grow(repair)
	maintenance.add_child(repair)
	var resale := int(specs.get("resale_price",0))
	var sell := _button("Sell %d" % resale,func():
		_confirm("Sell " + _truck_name(selected) + "?","Receive %d coins. This removes the vehicle and its upgrades from your garage." % resale,_send.bind("sell_truck",{"index":selected,"confirmed":true}),"Sell truck")
	,false,Vector2(0,34))
	sell.disabled = not _owned(selected) or selected == 0 or _owned_count() < 2
	_grow(sell)
	maintenance.add_child(sell)
	_divider(service_v)
	var rows := _scroll(service_v,4)
	rows.add_child(_label("Component upgrades",15,AMBER))
	var components: Variant = _at("component_levels",selected,{})
	if not components is Dictionary:
		components = {}
	var fallback: Variant = _at("upgrades",selected,0)
	for item: Array in COMPONENTS:
		var key: String = item[0]
		var name: String = item[1]
		var level_n := int(components.get(key,_entry(fallback,[key,"level"],fallback if fallback is int else 0)))
		var line := _box(rows,false,5)
		var caption := _label("%s · Lv %d" % [name,level_n],12,INK)
		_grow(caption)
		line.add_child(caption)
		var price := int(_entry(specs.get("component_prices",{}),[key],0))
		var upgrade := _button("Max" if level_n >= 5 else ("+  %d" % price if price > 0 else "Upgrade"),_send.bind("upgrade_component",{"index":selected,"component":key}),false,Vector2(70,31))
		upgrade.add_theme_font_size_override("font_size",_scaled(12))
		upgrade.disabled = not _owned(selected) or level_n >= 5 or (price > 0 and _coins() < price)
		line.add_child(upgrade)
	var wear:Dictionary=specs.get("wear",{})
	var repair_costs:Dictionary=specs.get("repair_costs",{})
	if not wear.is_empty():
		_divider(rows)
		rows.add_child(_label("Component condition",15,AMBER))
		for component in wear:
			var key:String=str(component)
			var condition_value:float=100.0-clampf(float(wear[component]),0.0,100.0)
			var repair_line:=_box(rows,false,4)
			var condition_label:=_label("%s %.0f%%"%[key.capitalize(),condition_value],11,GREEN if condition_value>=70 else RED)
			_grow(condition_label); repair_line.add_child(condition_label)
			var cost:int=int(repair_costs.get(key,0))
			var fix:=_button("Repair %d"%cost,_send.bind("repair_component",{"index":selected,"component":key}),false,Vector2(84,30))
			fix.disabled=not _owned(selected) or condition_value>=99.95 or cost<=0 or cost>_coins()
			fix.add_theme_font_size_override("font_size",_scaled(11)); repair_line.add_child(fix)
	_divider(rows)
	rows.add_child(_label("Truck paint",15,AMBER))
	var palette := GridContainer.new()
	palette.columns = 3
	rows.add_child(palette)
	var available_colors: Variant = specs.get("colors", PAINT_FALLBACK)
	if not available_colors is Array:
		available_colors = PAINT_FALLBACK
	for i: int in range(available_colors.size()):
		var paint_name: String = PAINT_NAMES[i] if i < PAINT_NAMES.size() else "Paint"
		var paint_color: String = str(available_colors[i])
		var color := Color(paint_color)
		var b := _button(paint_name,_send.bind("color_truck",{"index":selected,"color":paint_color}),false,Vector2(0,34))
		_grow(b)
		b.add_theme_font_size_override("font_size",_scaled(11))
		var already := str(specs.get("color","")) == paint_color
		b.add_theme_stylebox_override("normal",_style(color,AMBER if already else EDGE,6,5,3 if already else 1))
		b.add_theme_stylebox_override("hover",_style(color.lightened(0.14),AMBER,6,5,2))
		var fg := BG if color.get_luminance() > 0.4 else INK
		b.add_theme_color_override("font_color",fg)
		b.add_theme_color_override("font_hover_color",fg)
		b.disabled = not _owned(selected)
		palette.add_child(b)

func _preview(index: int) -> void:
	_preview_index = index
	_send("preview_truck",{"index":index})
	_show_garage(_data)

func _map_page(body: BoxContainer) -> void:
	_heading(body,str(_data.get("region_name","Himalayan mountains")),"%.1f km main road • alternate crossings and junctions" % (float(_data.get("region_length",10000.0))/1000.0))
	if not bool(_data.get("in_game",false)):
		var regions: Array = _data.get("regions",[])
		var selector := OptionButton.new()
		for i: int in range(regions.size()): selector.add_item(str(regions[i].name),i)
		if selector.item_count > 0: selector.select(clampi(int(_data.get("region_id",0)),0,selector.item_count-1))
		selector.item_selected.connect(func(i: int): _send("map_region",{"index":selector.get_item_id(i)}))
		_field(body,"Region",selector)
	var row := _box(body,false,8)
	_grow(row,true,true)
	var map_panel := _panel(row,PANEL,6)
	_grow(map_panel,true,true)
	var map_stack := _box(map_panel,true,4)
	var map := RouteMap.new()
	map.branches = _data.get("route_branches",[])
	map.set_points(_data.get("route_points",PackedVector2Array()))
	_grow(map,true,true)
	map.custom_minimum_size = Vector2(300,240)
	map_stack.add_child(map)
	if map.points.size() < 2:
		map_stack.add_child(_label("Route geometry unavailable.",12,MUTED))
	else:
		map_stack.add_child(_label("Amber: main road  •  Teal: alternate road",12,MUTED))
	var stops := _panel(row,PANEL_ALT,9)
	stops.custom_minimum_size.x = 172
	var list := _box(stops,true,9)
	list.add_child(_label("Checkpoints",17,INK))
	var length_km := float(_data.get("region_length",10000.0))/1000.0
	for item: Array in [["0.0 km","Cargo depot"],["%.1f km" % (length_km*0.33),"Approaching crossings"],["%.1f km" % (length_km*0.66),"Mid-route delivery area"],["%.1f km" % length_km,"Destination depot"]]:
		list.add_child(_label(item[0],14,AMBER))
		list.add_child(_label(item[1],13,INK,true))
	list.add_child(_label("Check road signs for speed, weight limits and one-lane bridge queues.",12,MUTED,true))

func _field(parent: Node, name: String, options: OptionButton) -> void:
	var row := _box(parent,false,7)
	var text := _label(name,14,INK,true)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_grow(text)
	row.add_child(text)
	options.custom_minimum_size = Vector2(226,35)
	row.add_child(options)

func _fill_cargo() -> void:
	if not is_instance_valid(_quick_cargo):
		return
	_quick_cargo.clear()
	var capacity := maxi(0,_capacity(int(_quick.get("truck",0))))
	var values: Array[int] = [0]
	for amount: int in [100,350,500,1000,2200,4800]:
		if amount <= capacity:
			values.append(amount)
	if capacity > 0 and not values.has(capacity):
		values.append(capacity)
	for amount: int in values:
		_quick_cargo.add_item("No cargo" if amount == 0 else "%d kg" % amount,amount)
	var selected := int(_quick.get("cargo_kg",0))
	var idx := values.find(selected)
	_quick_cargo.select(maxi(0,idx))
	_quick["cargo_kg"] = values[maxi(0,idx)]

func _quick_page(body: BoxContainer) -> void:
	_heading(body,"Quick Drive","Choose a region and practice without changing career progression.")
	_quick = {"truck":int(_data.get("selected_truck",0)), "region":int(_data.get("region_id",0)), "start":0, "cargo_kg":0, "traffic":1, "weather":0, "time_of_day":0, "fuel":true, "damage":true}
	var box := _panel(body,PANEL,10)
	_grow(box,true,true)
	var contents := _scroll(box,7)
	var truck_select := OptionButton.new()
	for i: int in range(_catalog().size()):
		if _owned(i):
			truck_select.add_item(_truck_name(i),i)
	var chosen := 0
	for i: int in range(truck_select.item_count):
		if truck_select.get_item_id(i) == int(_quick["truck"]):
			chosen = i
	truck_select.select(chosen)
	if truck_select.item_count > 0:
		_quick["truck"] = truck_select.get_item_id(chosen)
	truck_select.item_selected.connect(func(i: int):
		_quick["truck"] = truck_select.get_item_id(i)
		_fill_cargo()
	)
	_field(contents,"Truck",truck_select)
	var regions: Array = _data.get("regions",[])
	var location := OptionButton.new()
	var region_select := OptionButton.new()
	for i: int in range(regions.size()):
		region_select.add_item("%s · %.1f km" % [str(regions[i].name),float(regions[i].length)/1000.0],i)
	if region_select.item_count > 0: region_select.select(clampi(int(_quick.region),0,region_select.item_count-1))
	var fill_locations := func():
		location.clear()
		var length_m := float(regions[int(_quick.region)].length) if not regions.is_empty() else 10000.0
		for fraction: float in [0.0,0.25,0.6]:
			var station := int(length_m*fraction)
			location.add_item("Depot · 0 km" if station==0 else "Route · %.1f km" % (station/1000.0),station)
		location.select(0)
		_quick["start"]=0
	fill_locations.call()
	region_select.item_selected.connect(func(i: int): _quick["region"]=region_select.get_item_id(i); fill_locations.call())
	_field(contents,"Environment",region_select)
	location.item_selected.connect(func(i: int): _quick["start"] = location.get_item_id(i))
	_field(contents,"Start location",location)
	_quick_cargo = OptionButton.new()
	_fill_cargo()
	_quick_cargo.item_selected.connect(func(i: int): _quick["cargo_kg"] = _quick_cargo.get_item_id(i))
	_field(contents,"Cargo weight",_quick_cargo)
	var traffic := OptionButton.new()
	for i: int in range(4):
		traffic.add_item(["None","Easy – light","Medium – regular","Hard – busy"][i],i)
	traffic.select(1)
	traffic.item_selected.connect(func(i: int): _quick["traffic"] = traffic.get_item_id(i))
	_field(contents,"Traffic",traffic)
	var weather := OptionButton.new()
	for i in range(12): weather.add_item(["Clear","Light rain","Heavy rain","Thunderstorm","Fog","Snowfall","Dust storm","Snowstorm","Cloudy","Strong wind","Mountain mist","Desert haze"][i],i)
	weather.item_selected.connect(func(i: int): _quick["weather"] = weather.get_item_id(i))
	_field(contents,"Weather",weather)
	var daylight := OptionButton.new()
	for i in range(4): daylight.add_item(["Daylight","Sunrise","Sunset","Night"][i],i)
	daylight.item_selected.connect(func(i:int): _quick["time_of_day"]=daylight.get_item_id(i))
	_field(contents,"Time of day",daylight)
	var toggle := _box(contents,false,10)
	var fuel := CheckButton.new()
	fuel.text = "Fuel consumption"
	fuel.button_pressed = true
	fuel.toggled.connect(func(value: bool): _quick["fuel"] = value)
	_grow(fuel)
	toggle.add_child(fuel)
	var damage := CheckButton.new()
	damage.text = "Vehicle damage"
	damage.button_pressed = true
	damage.toggled.connect(func(value: bool): _quick["damage"] = value)
	_grow(damage)
	toggle.add_child(damage)
	var footer := _box(body,false,8)
	var back := _button("Back",func(): _go("home"),false,Vector2(130,45))
	footer.add_child(back)
	var launch := _button("START QUICK DRIVE",func(): _send("quick_start",_quick.duplicate(true)),true,Vector2(0,45))
	_grow(launch)
	launch.disabled = truck_select.item_count == 0
	footer.add_child(launch)

func _achievements(body: BoxContainer) -> void:
	_heading(body,"Achievements","Milestones earned in your offline career.")
	var rows := _scroll(body,6)
	var records: Variant = _data.get("achievements",[])
	if records is Array and not records.is_empty() and records[0] is Dictionary:
		for item: Dictionary in records:
			_achievement_row(rows,str(item.get("name","Milestone")),str(item.get("description","")),bool(item.get("unlocked",false)))
		return
	var completed := int(_data.get("completed",0))
	var farthest := _number("best_distance")
	var milestones := [
		["First delivery","Complete one contract",completed>=1],
		["Mountain runner","Deliver at the summit depot (10 km)",farthest>=9965.0],
		["Fleet builder","Own two trucks",_owned_count()>=2],
		["Mountain veteran","Complete ten deliveries",completed>=10],
		["Full garage","Own all three mountain trucks",_owned_count()>=3]
	]
	for item: Array in milestones:
		_achievement_row(rows,item[0],item[1],item[2])

func _achievement_row(parent: Node, title: String, subtitle: String, earned: bool) -> void:
	var card := _panel(parent,PANEL_ALT,8)
	var row := _box(card,false,9)
	var content := _box(row,true,1)
	_grow(content)
	content.add_child(_label(title,17,INK))
	content.add_child(_label(subtitle,13,MUTED,true))
	row.add_child(_label("EARNED" if earned else "LOCKED",13,GREEN if earned else MUTED))

func _profile(body: BoxContainer) -> void:
	_heading(body,"Driver profile","Your progress is stored on this device.")
	var summary := _box(body,false,7)
	_metric(summary,"DRIVER LEVEL",str(int(_data.get("level",1))),AMBER)
	_metric(summary,"XP",str(int(_data.get("xp",0))))
	_metric(summary,"COINS",str(_coins()),AMBER)
	var detail := _panel(body,PANEL_ALT,10)
	var v := _box(detail,true,7)
	v.add_child(_label("Career statistics",18,INK))
	v.add_child(_label("Completed deliveries   %d" % int(_data.get("completed",0)),14,INK))
	v.add_child(_label("Farthest delivery   %.1f km" % (_number("best_distance")/1000.0),14,INK))
	v.add_child(_label("Owned trucks   %d / %d" % [_owned_count(),_catalog().size()],14,INK))
	v.add_child(_label("Current truck   %s" % _truck_name(int(_data.get("selected_truck",0))),14,INK,true))
	var stats: Variant = _data.get("stats",_data.get("career_stats",{}))
	var total_distance := float(_entry(stats,["total_distance","total_distance_m"],_data.get("total_distance",0.0)))
	if total_distance > 0.0:
		v.add_child(_label("Career distance   %.1f km" % (total_distance/1000.0),14,INK))
	body.add_child(_button("View career history",func(): _go("career"),true,Vector2(0,42)))

func _help(body: BoxContainer) -> void:
	_heading(body,"How to drive","Beyond Roads Trial")
	var rows := _scroll(body,5)
	for item: Array in [
		["Start a delivery","Choose a contract and an owned truck with sufficient capacity. Start at the depot and collect cargo."],
		["Drive safely","Hold Drive to accelerate. Use Brake / Reverse to stop and reverse. Use Left and Right to steer."],
		["Deliver cargo","Follow the road and stop within the marked parking zone. Press Deliver Cargo when ready."],
		["Recover after an accident","Use Recover to return to a safe road position. Recovery can reduce cargo condition."],
		["Desktop controls","W / ↑ accelerate, S / ↓ brake and reverse, A / D steer. Space handbrake. Escape pauses."],
		["Performance","Use the Ultra Lite preset on entry-level devices; other presets may increase visual cost."]
	]:
		var card := _panel(rows,PANEL_ALT,7)
		var v := _box(card,true,3)
		v.add_child(_label(item[0],16,INK))
		v.add_child(_label(item[1],13,MUTED,true))

func _credits(body: BoxContainer) -> void:
	_heading(body,"Credits & privacy","Truck Simulation Game · Beyond Roads")
	var rows := _scroll(body,7)
	var p := _panel(rows,PANEL_ALT,9)
	var v := _box(p,true,5)
	v.add_child(_label("Technology",17,INK))
	v.add_child(_label("Godot Engine / Compatibility renderer. Procedural low-poly vehicle models and regional scenery.",14,MUTED,true))
	var privacy := _panel(rows,PANEL_ALT,9)
	var privacy_v := _box(privacy,true,5)
	privacy_v.add_child(_label("Privacy",17,INK))
	privacy_v.add_child(_label("This trial is designed for offline play. Career progress and local settings are stored on the device. No sign-in or advertising is required.",14,MUTED,true))
	var version := _panel(rows,PANEL_ALT,9)
	var version_v := _box(version,true,5)
	version_v.add_child(_label("Beyond Roads Trial",17,INK))
	version_v.add_child(_label("Version 0.4.0 · Build 4 · Godot 4.8 Compatibility renderer",14,MUTED,true))
	version_v.add_child(_label("Ten low-poly regions are available. Realistic graphics remain a future update. Android compatibility requires device testing.",14,MUTED,true))
	version_v.add_child(_label("Bug reports: include the version, device/OS, steps to reproduce, and a screenshot or log. No automated personal data collection.",13,MUTED,true))

func _delivery_details(body: BoxContainer) -> void:
	_heading(body,"Delivery details","Current journey")
	var panel := _panel(body)
	var v := _box(panel,true,8)
	var selected := int(_data.get("selected_contract",0))
	var contracts := _contracts()
	var job: Variant = contracts[selected] if selected >= 0 and selected < contracts.size() else {}
	v.add_child(_label(str(_data.get("contract_name",_entry(job,["name"],"Delivery journey"))),20,INK,true))
	v.add_child(_label("Cargo: %s" % str(_data.get("cargo",_entry(job,["cargo"],"None"))),15,MUTED,true))
	v.add_child(_label("Distance: %.1f / %.1f km" % [_number("distance")/1000.0,_number("destination",10000.0)/1000.0],15,AMBER))
	v.add_child(_label("Cargo condition: %.0f%%" % _number("cargo_condition",100.0),15,INK))
	var manifest: Dictionary = _data.get("cargo_manifest",{})
	if int(manifest.get("original",0))>0:
		_divider(v)
		v.add_child(_label("Delivery manifest",17,AMBER))
		_stat_line(v,"Original items",str(manifest.original))
		_stat_line(v,"Undamaged / partial","%d / %d" % [manifest.good,manifest.partial])
		_stat_line(v,"Ruined / lost","%d / %d" % [manifest.ruined,manifest.lost],RED)
		_stat_line(v,"Recovered",str(manifest.recovered))
		_stat_line(v,"Current payload","%.1f kg" % float(manifest.delivered_kg))
		v.add_child(_label("Securing: "+str(manifest.get("securement","straps")).capitalize(),14,MUTED))
		if bool(_data.get("can_secure",false)):
			var securing:=OptionButton.new()
			var methods:Array[String]=["rope","straps","chains","net","container"]
			for method in methods: securing.add_item(method.capitalize())
			securing.select(maxi(0,methods.find(str(manifest.get("securement","straps")))))
			securing.item_selected.connect(func(i:int): _send("secure_cargo",{"method":methods[i]}))
			_field(v,"Cargo restraint",securing)
			v.add_child(_label("Change restraint while stopped at the pickup zone.",12,MUTED,true))

func _truck_status(body: BoxContainer) -> void:
	_heading(body,"Truck status","Current vehicle")
	var metrics := _box(body,false,7)
	_metric(metrics,"FUEL","%.0f%%" % _number("fuel",100.0),AMBER)
	_metric(metrics,"HEALTH","%.0f%%" % (100.0-_number("damage",0.0)))
	_metric(metrics,"CARGO","%.0f%%" % _number("cargo_condition",100.0))
	body.add_child(_label(_truck_name(int(_data.get("selected_truck",0))),18,INK))
	var wear: Dictionary = _data.get("component_wear",{})
	if not wear.is_empty():
		var parts:=_scroll(body,4)
		for component in wear:
			var health:float=100.0-clampf(float(wear[component]),0.0,100.0)
			_stat_line(parts,str(component).capitalize(),"%.1f%%" % health,GREEN if health>=70 else RED)
	body.add_child(_button("Recover truck",_send.bind("recover",{}),false,Vector2(0,42)))

func show_pause(data: Dictionary) -> void:
	_clear(data,"pause",true)
	var shade := ColorRect.new()
	shade.color = Color("#07110ddd")
	_screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel(_screen,Color("#17251ef5"),14)
	_place(panel,0.5,0.5,0.5,0.5,-405,-242,405,242)
	var stack := _box(panel,true,8)
	var header := _box(stack,false,8)
	var title := _label("DELIVERY PAUSED",25,INK)
	_grow(title)
	header.add_child(title)
	header.add_child(_label("%d coins" % _coins(),16,AMBER))
	_divider(stack)
	var columns := _box(stack,false,10)
	_grow(columns,true,true)
	var controls := _box(columns,true,5)
	_grow(controls,true,true)
	var resume := _button("RESUME",_send.bind("resume",{}),true,Vector2(0,44))
	controls.add_child(resume)
	controls.add_child(_button("Save journey",_send.bind("save_journey",{}),false,Vector2(0,38)))
	controls.add_child(_button("Restart delivery",func():
		_confirm("Restart delivery?","Current delivery progress will be lost.",_send.bind("restart_delivery",{"confirmed":true}),"Restart")
	,false,Vector2(0,38)))
	controls.add_child(_button("Recover truck",_send.bind("recover",{}),false,Vector2(0,38)))
	controls.add_child(_button("Abandon delivery",func():
		_confirm("Abandon delivery?","You will lose unfinished delivery progress and any pending reward.",_send.bind("abandon",{"confirmed":true}),"Abandon")
	,false,Vector2(0,38)))
	controls.add_child(_button("Main menu",func():
		_confirm("Return to main menu?","Save your journey first if you want to resume it later.",_send.bind("main_menu",{"confirmed":true}),"Main menu")
	,false,Vector2(0,38)))
	var details := _box(columns,true,5)
	_grow(details,true,true)
	var summary := _panel(details,PANEL_ALT,9)
	var info := _box(summary,true,5)
	info.add_child(_label(str(data.get("contract_name","Delivery journey")),20,INK,true))
	info.add_child(_label("%.1f km travelled" % (float(data.get("distance",0.0))/1000.0),14,AMBER))
	info.add_child(_label("Fuel %.0f%%   Cargo %.0f%%" % [float(data.get("fuel",100.0)),float(data.get("cargo_condition",100.0))],14,MUTED))
	details.add_child(_button("World map",func(): _go("world_map"),false,Vector2(0,38)))
	details.add_child(_button("Delivery details",func(): _go("delivery_details"),false,Vector2(0,38)))
	details.add_child(_button("Truck status",func(): _go("truck_status"),false,Vector2(0,38)))
	details.add_child(_button("Settings",func(): _send("settings"),false,Vector2(0,38)))
	_feedback_bar(stack)

func _duration(seconds: float) -> String:
	var whole := maxi(0,roundi(seconds))
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole/60,whole%60]

func _stat_line(parent: Node, name: String, value: String, color: Color = INK) -> void:
	var row := _box(parent,false,4)
	var caption := _label(name,13,MUTED,true)
	_grow(caption)
	row.add_child(caption)
	row.add_child(_label(value,14,color))

func show_completion(data: Dictionary) -> void:
	_clear(data,"completion",true)
	var shade := ColorRect.new()
	shade.color = Color("#07110dda")
	_screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel(_screen,Color("#213127f8"),14)
	_place(panel,0.5,0.5,0.5,0.5,-410,-244,410,244)
	var stack := _box(panel,true,7)
	var successful := bool(data.get("success",data.get("ok",true)))
	var title_row := _box(stack,false,8)
	var result_title := _label("DELIVERY COMPLETE" if successful else "DELIVERY FAILED",26,GREEN if successful else RED)
	_grow(result_title)
	title_row.add_child(result_title)
	title_row.add_child(_label("COINS %d" % _coins(),16,AMBER))
	stack.add_child(_label(str(data.get("contract_name",data.get("contract","Delivery contract"))),15,MUTED,true))
	var agent_line:String=str(data.get("agent_dialogue",""))
	if not agent_line.is_empty(): stack.add_child(_label(agent_line,12,INK,true))
	if not successful:
		var reason := str(data.get("reason",""))
		stack.add_child(_label(reason if not reason.is_empty() else "The delivery was not completed.",14,RED,true))
	var metrics := _box(stack,false,7)
	_metric(metrics,"COIN REWARD","+%d" % int(data.get("reward",data.get("last_reward",0))),AMBER if successful else MUTED)
	_metric(metrics,"EXPERIENCE","+%d XP" % int(data.get("xp_earned",0)),GREEN if successful else MUTED)
	_metric(metrics,"DISTANCE","%.1f km" % (float(data.get("distance",data.get("distance_m",0.0)))/1000.0))
	var detail_scroll := _scroll(stack,4)
	var columns := _box(detail_scroll,false,7)
	var payout := _panel(columns,PANEL_ALT,8)
	_grow(payout)
	var payout_stack := _box(payout,true,3)
	payout_stack.add_child(_label("Reward breakdown",16,INK))
	var breakdown: Variant = data.get("breakdown",{})
	_stat_line(payout_stack,"Base reward",str(int(data.get("base_reward",_entry(breakdown,["base_reward"],0)))))
	_stat_line(payout_stack,"Bonuses","+%d" % int(data.get("bonus",_entry(breakdown,["bonus"],0))),GREEN)
	_stat_line(payout_stack,"Penalties","−%d" % int(data.get("penalties",_entry(breakdown,["penalties"],0))),RED)
	var manifest:Variant=_entry(breakdown,["manifest"],{})
	if manifest is Dictionary and int(manifest.get("original",0))>0:
		_stat_line(payout_stack,"Transport fee",str(int(_entry(breakdown,["transport_fee"],0))))
		_stat_line(payout_stack,"Cargo payment",str(int(_entry(breakdown,["cargo_paid"],0))),GREEN)
		_stat_line(payout_stack,"Cargo deduction","−%d" % int(_entry(breakdown,["cargo_deduction"],0)),RED)
	var multiplier_adjustment := int(_entry(breakdown,["multiplier_adjustment"],0))
	if multiplier_adjustment != 0:
		_stat_line(payout_stack,"Difficulty adjustment","%+d" % multiplier_adjustment,AMBER)
	var journey := _panel(columns,PANEL_ALT,8)
	_grow(journey)
	var journey_stack := _box(journey,true,3)
	journey_stack.add_child(_label("Journey performance",16,INK))
	_stat_line(journey_stack,"Time",_duration(float(data.get("elapsed",data.get("time",0.0)))))
	var consumed := float(data.get("fuel_used",data.get("fuel_consumed",100.0-float(data.get("fuel",100.0)))))
	_stat_line(journey_stack,"Fuel consumed","%.1f%%" % consumed)
	_stat_line(journey_stack,"Cargo condition","%.1f%%" % float(data.get("cargo_condition",100.0)),GREEN)
	_stat_line(journey_stack,"Truck health","%.1f%%" % (100.0-float(data.get("damage",0.0))))
	_stat_line(journey_stack,"Driving score","%d%%" % int(data.get("driving_performance",_entry(breakdown,["driving_performance"],0))),AMBER)
	if manifest is Dictionary and int(manifest.get("original",0))>0:
		_stat_line(journey_stack,"Original / delivered","%d / %d" % [manifest.original,int(manifest.good)+int(manifest.partial)+int(manifest.ruined)])
		_stat_line(journey_stack,"Good / partial","%d / %d" % [manifest.good,manifest.partial],GREEN)
		_stat_line(journey_stack,"Lost / ruined","%d / %d" % [manifest.lost,manifest.ruined],RED)
		_stat_line(journey_stack,"Recovered",str(manifest.recovered))
	_xp_progress(stack,data)
	var buttons := _box(stack,false,8)
	var next := _button("Next contract",_send.bind("next_contract",{}),true,Vector2(0,44))
	_grow(next)
	buttons.add_child(next)
	var garage := _button("Garage",_send.bind("garage",{}),false,Vector2(0,44))
	_grow(garage)
	buttons.add_child(garage)
	var home := _button("Main menu",_send.bind("main_menu",{}),false,Vector2(0,44))
	_grow(home)
	buttons.add_child(home)
	_feedback_bar(stack)
