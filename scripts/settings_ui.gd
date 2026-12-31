class_name SettingsUI
extends CanvasLayer
## Settings in six tabs. A change is saved at once. Graphics changes that can
## make the game slow or dark are tried first and undone unless confirmed.

signal request(action: String, payload: Dictionary)

const Kit = preload("res://scripts/menu_kit.gd")
const INK := Kit.INK
const MUTED := Kit.MUTED
const ACCENT := Kit.AMBER
const RED := Kit.RED
const TOUCH := Kit.TOUCH
## [tab id, title, setting categories shown on that tab]
const TABS := [
	["controls","Controls",["controls"]],
	["graphics","Graphics",["graphics"]],
	["audio","Sound",["audio"]],
	["gameplay","Game",["gameplay"]],
	["screen","Screen",["language","hud","camera","accessibility"]],
	["more","More",["info","storage"]]
]

var kit := Kit.new()
var _manager
var _context: Dictionary = {}
var _baseline: Dictionary = {}
var _draft: Dictionary = {}
var _category: String = "controls"
var _advanced: Dictionary = {}
var _slot: int = 0
var _root: Control
var _content: BoxContainer
var _scroll: ScrollContainer
var _status: Label
var _apply_bar: Control
var _modal: Control
var _undo_values: Dictionary = {} # graphics from before the first change on this visit
var _feedback: String = ""
var _preview_inputs: Dictionary = {"steer":0.0,"accelerator":0.0,"brake":0.0}
var _preview_label: Label

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_settings(manager, context: Dictionary = {}) -> void:
	hide_settings()
	_manager = manager
	_context = context.duplicate(true)
	_baseline = _manager.validated(_manager.values)
	_undo_values.clear()
	_draft = _baseline.duplicate(true)
	_category = "controls"
	_advanced.clear()
	_slot = clampi(int(_context.get("current_slot",0)),0,2)
	_feedback = ""
	_build_shell()

func hide_settings() -> void:
	_remove_modal()
	if is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	_root = null
	_content = null
	_scroll = null
	_status = null
	_apply_bar = null
	_preview_label = null

func refresh() -> void:
	if is_open(): _rebuild()

func update_context(context: Dictionary) -> void:
	_context = context.duplicate(true)
	if is_instance_valid(_root) and _tab() == "more": _build_page()

func is_open() -> bool:
	return is_instance_valid(_root)

func draft_values() -> Dictionary:
	return _draft.duplicate(true)

func set_draft_value(key: String, value: Variant) -> bool:
	if _manager == null or not _manager.is_valid(key,value): return false
	# Convert slider input to schema type and canonical precision.
	if typeof(_manager.get_spec(key).default) == TYPE_FLOAT: value = snappedf(float(value),0.00001)
	if key == "preset": _draft.merge(_manager.preset_values(int(value)),true)
	else: _draft[key] = value
	_feedback = ""
	_refresh_footer()
	_update_control_preview()
	return true

## A control on the page changed: use it and save it at once, also during a trip.
func _changed(key: String, value: Variant) -> void:
	var before: Variant = _draft.get(key)
	if not set_draft_value(key,value): return
	if key.begins_with("pad_"): _swap_pad_button(key,before)
	_save(_draft.duplicate(true))
	if key in ["preset","text_size","language","high_contrast","steering_mode"] or key.begins_with("pad_"): _rebuild.call_deferred()

## One controller button does one thing: the action that had it gets the old one.
func _swap_pad_button(key: String, before: Variant) -> void:
	if int(_draft[key]) == 0: return
	for other: String in _manager.PAD_ACTIONS:
		if other != key and _draft[other] == _draft[key]: _draft[other] = before

func _save(values: Dictionary) -> void:
	# The picture from before the first graphics change stays one tap away.
	if _undo_values.is_empty() and _manager.risky_changed(values,_baseline): _undo_values = _baseline.duplicate(true)
	request.emit("apply",{"values":values.duplicate(true)})
	_baseline = values
	_feedback = "Saved"
	_refresh_footer()

func _rebuild_now() -> void:
	if is_instance_valid(_root): _build_shell()

func _rebuild() -> void:
	if not is_instance_valid(_root): return
	var offset: int = _scroll.scroll_vertical
	_build_shell()
	await get_tree().process_frame
	if is_instance_valid(_scroll): _scroll.scroll_vertical = offset

func reset_category() -> void:
	if _manager == null: return
	for id: String in _groups():
		for key: String in _manager.defaults_for(id): _draft[key] = _manager.defaults_for(id)[key]
	if _draft != _baseline: _save(_draft.duplicate(true))
	_rebuild.call_deferred()

func can_undo_graphics() -> bool:
	return not _undo_values.is_empty() and _manager.risky_changed(_undo_values,_baseline)

func undo_graphics() -> void:
	if not can_undo_graphics(): return
	for key: String in _undo_values:
		if bool(_manager.get_spec(key).get("risky",false)): _draft[key] = _undo_values[key]
	_save(_draft.duplicate(true))
	_undo_values.clear()
	_feedback = "Undone"
	_rebuild()

## Closes an open question first, then the settings screen.
func go_back() -> void:
	if is_instance_valid(_modal): _remove_modal()
	else: _go_back()

func _go_back() -> void:
	_draft = _baseline.duplicate(true)
	hide_settings()
	request.emit("back",{})

# --- Page frame --------------------------------------------------------------

func _tab() -> String:
	for tab: Array in TABS:
		if tab[2].has(_category): return tab[0]
	return "controls"

func _groups() -> Array:
	for tab: Array in TABS:
		if tab[2].has(_category): return tab[2]
	return []

func _build_shell() -> void:
	if is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	kit.text_size = int(_draft.get("text_size",1))
	kit.high_contrast = bool(_draft.get("high_contrast",false))
	_root = Control.new()
	_root.name = "SettingsScreen"
	_root.theme = kit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://scripts/safe_area.gd").apply(_root)
	var bg := ColorRect.new()
	bg.color = Kit.BG if kit.high_contrast else Color(Kit.BG,0.86)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: int in 4: bg.set_offset(side,-400.0 if side < 2 else 400.0)
	var stack := kit.box(_root,true,10)
	kit.place(stack,0,0,1,1,16,12,-16,-12)
	var header := kit.box(stack,false,10)
	header.custom_minimum_size.y = TOUCH
	var back := kit.button("",go_back,false,Vector2(TOUCH,TOUCH),"back")
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(back)
	var strip := kit.tabs(header,TABS,_tab(),_select_tab)
	for tab: Button in strip.get_children(): tab.custom_minimum_size.y = TOUCH
	_status = kit.label("",15,Kit.GREEN)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.clip_text = true
	kit.grow(_status)
	header.add_child(_status)
	_content = kit.scroll(stack,8)
	_scroll = _content.get_parent()
	_apply_bar = kit.box(stack,false,10)
	var hint := kit.label("Graphics changed.",16,ACCENT,true)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kit.grow(hint)
	_apply_bar.add_child(hint)
	_apply_bar.add_child(kit.button("Undo",undo_graphics,false,Vector2(130,TOUCH)))
	_build_page()
	_refresh_footer()

func _select_tab(id: String) -> void:
	for tab: Array in TABS:
		if tab[0] == id: _select_category(tab[2][0])

func _select_category(id: String) -> void:
	if not is_instance_valid(_root): return
	_category = id
	_feedback = ""
	_build_shell()
	var head: Node = _content.find_child("Group_"+id,false,false)
	if head and head.get_index() > 0:
		await get_tree().process_frame
		if is_instance_valid(head) and head.is_inside_tree(): _scroll.scroll_vertical = int(head.position.y)

func _entry(id: String) -> Dictionary:
	for entry: Dictionary in _manager.schema:
		if entry.id == id: return entry
	return {}

func _build_page() -> void:
	if not is_instance_valid(_content): return
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_preview_label = null
	var groups := _groups()
	var extra: Array = []
	var notes: Array = []
	var resettable := false
	for id: String in groups:
		var entry := _entry(id)
		if groups.size() > 1:
			var head := kit.label(str(entry.title),20,ACCENT)
			head.name = "Group_"+id
			_content.add_child(head)
		if id == "storage": _build_storage()
		elif id == "info": _build_info()
		for spec: Dictionary in entry.options:
			resettable = true
			# Tilt settings show only while tilting is chosen.
			if str(spec.key).begins_with("tilt_") and int(_draft.steering_mode) != 2: continue
			if _manager.is_common(str(spec.key)):
				_build_option(spec)
				if spec.key == "music_source" and int(_draft.music_source) > 0: _build_songs(int(_draft.music_source))
				if spec.key == "steering_mode" and int(_draft.steering_mode) == 2: _build_tilt_test()
			else: extra.append(spec)
		if not str(entry.note).is_empty(): notes.append(str(entry.note))
	if not extra.is_empty():
		var open := bool(_advanced.get(_tab(),false))
		_content.add_child(kit.button("Hide advanced" if open else "Advanced",func():
			_advanced[_tab()] = not open
			_rebuild()))
		if open:
			for spec: Dictionary in extra: _build_option(spec)
			if _category == "controls": _build_control_preview()
	for note: String in notes: _content.add_child(kit.label(note,14,MUTED,true))
	if resettable: _content.add_child(kit.button("Reset this page",reset_category))

## Under "Steering" with tilting chosen: tilt the phone and see at once what the truck gets.
func _build_tilt_test() -> void:
	if tilt_source.call()[0].length() < 1.0:
		_content.add_child(kit.label("No tilt sensor answers on this device. The wheel on the screen works instead.",15,ACCENT,true)); return
	var row := _option_row("Try it","Tilt the phone. The bars show what the truck gets.")
	var meter := TiltMeter.new(); meter.owner_ui = self; meter.custom_minimum_size = Vector2(230,64); row.add_child(meter)
	row.add_child(kit.button("Centre",func(): _tilt.centre()))

var tilt_source: Callable = func() -> Array:
	var pull: Vector3 = Input.get_gravity()
	return [pull if pull.length() > 1.0 else Input.get_accelerometer(),Input.get_gyroscope()]
var _tilt := TiltDrive.new()

class TiltMeter extends Control:
	var owner_ui: Node
	func _process(delta: float) -> void:
		if not is_visible_in_tree(): return
		var felt: Array = owner_ui.tilt_source.call()
		owner_ui._tilt.setup(owner_ui._draft); owner_ui._tilt.step(felt[0],felt[1],delta); queue_redraw()
	func _draw() -> void:
		var t: TiltDrive = owner_ui._tilt; var mid: float = size.x*0.5
		for at: float in [12.0,32.0,52.0]: draw_rect(Rect2(0,at-5.0,size.x,10),Color("#2a363b"))
		draw_rect(Rect2(mid+minf(0.0,t.steer)*mid,7,absf(t.steer)*mid,10),Color("#f2b544"))
		draw_rect(Rect2(0,27,size.x*t.gas,10),Color("#86cf9c")); draw_rect(Rect2(0,47,size.x*t.brake,10),Color("#d9927b"))
		draw_line(Vector2(mid,5),Vector2(mid,19),Color("#f1f5f2"),2.0)

## Under "Music from": the songs in the game, or what to do in the phone's music app.
func _build_songs(source: int) -> void:
	if source == 2:
		_content.add_child(kit.label("Start a song in your music app and come back. The game stays without music.",15,ACCENT,true))
		return
	var count: int = OwnMusic.list().size()
	var row := _option_row("My songs","No songs yet. Choose mp3, ogg or wav files." if count == 0 else "%d songs are in the game." % count)
	row.add_child(kit.button("Choose songs",func(): request.emit("choose_songs",{})))
	if count > 0: row.add_child(kit.button("Remove",func(): request.emit("remove_songs",{})))

func _option_row(title: String, detail: String) -> BoxContainer:
	var card := kit.panel(_content,Kit.PANEL_ALT,8)
	var row := kit.box(card,false,12)
	var copy := kit.box(row,true,0)
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	kit.grow(copy)
	copy.add_child(kit.label(title,17,INK,true))
	if not detail.is_empty(): copy.add_child(kit.label(detail,14,MUTED,true))
	return row

func _build_option(spec: Dictionary) -> void:
	var key: String = str(spec.key)
	var row := _option_row(str(spec.label),str(spec.detail))
	var control: Control
	match str(spec.kind):
		"bool":
			control = kit.toggle(bool(_draft[key]),func(on: bool): _changed(key,on))
		"choice":
			var names: Array = []
			var at := 0
			for i: int in range(spec.choices.size()):
				names.append(str(spec.choices[i].label))
				if spec.choices[i].value == _draft[key]: at = i
			control = kit.stepper(names,at,func(i: int): _changed(key,int(spec.choices[i].value)),150)
		"slider":
			control = HBoxContainer.new()
			control.add_theme_constant_override("separation",10)
			var slider := HSlider.new()
			slider.min_value = float(spec.min)
			slider.max_value = float(spec.max)
			slider.step = float(spec.step)
			slider.value = float(_draft[key])
			slider.custom_minimum_size = Vector2(250,TOUCH)
			slider.scrollable = false
			control.add_child(slider)
			var readout := kit.label(_format_slider(spec,_draft[key]),17,ACCENT)
			readout.custom_minimum_size.x = 72
			readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			control.add_child(readout)
			var typed := func() -> Variant: return int(round(slider.value)) if typeof(spec.default) == TYPE_INT else slider.value
			# One save when the finger lifts, not one for each step of a drag.
			var dragging := [false]
			slider.drag_started.connect(func(): dragging[0] = true)
			slider.drag_ended.connect(func(_moved: bool):
				dragging[0] = false
				_changed(key,typed.call()))
			slider.value_changed.connect(func(_v: float):
				readout.text = _format_slider(spec,typed.call())
				if dragging[0]: set_draft_value(key,typed.call())
				else: _changed(key,typed.call()))
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	control.set_meta("setting",key)
	row.add_child(control)

func _format_slider(spec: Dictionary, value: Variant) -> String:
	match str(spec.get("unit","")):
		"°": return "%.1f°" % float(value)
		"percent": return "%d%%" % int(round(float(value) * 100.0))
		"m": return "%d m" % int(value)
		"deg": return "%d°" % int(round(float(value)))
	return str(value)

func _build_control_preview() -> void:
	var stack := kit.box(kit.panel(_content,Kit.PANEL,12),true,6)
	stack.add_child(kit.label("Test your controls",17,ACCENT))
	stack.add_child(kit.label("Move the sliders to see what the truck will get.",14,MUTED,true))
	for item: Array in [["steer","Left / right",-1.0],["accelerator","Gas",0.0],["brake","Brake",0.0]]:
		var key: String = item[0]
		var row := kit.box(stack,false,10)
		var title := kit.label(str(item[1]),15)
		title.custom_minimum_size.x = 120
		row.add_child(title)
		var slider := HSlider.new()
		slider.min_value = float(item[2])
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(_preview_inputs[key])
		slider.custom_minimum_size.y = 52
		slider.scrollable = false
		kit.grow(slider)
		row.add_child(slider)
		slider.value_changed.connect(func(v: float): _preview_inputs[key] = v; _update_control_preview())
	_preview_label = kit.label("",16,ACCENT,true)
	stack.add_child(_preview_label)
	_update_control_preview()

func _update_control_preview() -> void:
	if not is_instance_valid(_preview_label): return
	var steer: float = clampf(float(_preview_inputs.steer) * float(_draft.get("steering_sensitivity",1.0)) * (-1.0 if bool(_draft.get("invert_steering",false)) else 1.0),-1.0,1.0)
	var gas: float = clampf(float(_preview_inputs.accelerator) * float(_draft.get("accelerator_sensitivity",1.0)),0.0,1.0)
	var brake: float = clampf(float(_preview_inputs.brake) * float(_draft.get("brake_sensitivity",1.0)),0.0,1.0)
	_preview_label.text = Kit.t("Steering: %+.0f%% | Gas: %.0f%% | Brake: %.0f%%" % [steer * 100.0,gas * 100.0,brake * 100.0])

func _refresh_footer() -> void:
	if not is_instance_valid(_status): return
	_status.text = Kit.t(_feedback)
	_apply_bar.visible = can_undo_graphics()

# --- Help, saves, new game, exit ---------------------------------------------

func _build_info() -> void:
	var grid := kit.box(_content,false,10)
	for item: Array in [["How to drive","help"],["About & privacy","credits"]]:
		var node := kit.button(str(item[0]),func(): request.emit(str(item[1]),{}))
		kit.grow(node)
		grid.add_child(node)
	var wipe := kit.button("New game",func(): _show_confirm("Start a new game?","This deletes your coins, trucks, upgrades, awards and all saved trips. You cannot undo it.","Delete all and start",func(): request.emit("reset_career",{"confirmed":true})))
	wipe.add_theme_color_override("font_color",RED)
	kit.grow(wipe)
	grid.add_child(wipe)
	var leave := kit.button("Exit game",func(): _show_confirm("Exit game?","Your progress stays saved on this phone.","Exit",func(): request.emit("exit",{})))
	kit.grow(leave)
	grid.add_child(leave)
	if TestTools.on():
		# The tester's build only: a public build has no such row and no such money.
		var row := kit.box(_content,false,10)
		var text := kit.label("Unlimited test money",17,INK,true)
		kit.grow(text); row.add_child(text)
		row.add_child(kit.toggle(TestTools.money_wanted(),func(on: bool): request.emit("test_money",{"on":on})))
		_content.add_child(kit.label("A second career with all the coins you need. Your own career stays as it is.",14,MUTED,true))

func _slot_data(slot: int) -> Dictionary:
	var slots: Array = _context.get("slots",[])
	return slots[slot] if slot < slots.size() and slots[slot] is Dictionary else {}

func _slot_exists(slot: int) -> bool:
	return bool(_slot_data(slot).get("exists",false))

func _slot_summary(slot: int) -> String:
	if not _slot_exists(slot): return "Empty"
	var data := _slot_data(slot)
	if not bool(data.get("valid",false)): return "Damaged save"
	var minutes := int(float(data.get("elapsed",0.0))/60.0)
	return "%s · %.1f / %.1f km · %d min" % [str(data.get("name","")),float(data.get("distance_m",0.0))/1000.0,float(data.get("destination",0.0))/1000.0,minutes]

func _build_storage() -> void:
	var stack := kit.box(kit.panel(_content,Kit.PANEL_ALT,12),true,8)
	var top := kit.box(stack,false,12)
	var text := kit.label(_slot_summary(_slot),17,INK,true)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kit.grow(text)
	top.add_child(text)
	top.add_child(kit.stepper(["Slot 1","Slot 2","Slot 3"],_slot,func(i: int): _slot = i; _rebuild(),90))
	var exists := _slot_exists(_slot)
	var in_game := bool(_context.get("in_game",false))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	stack.add_child(grid)
	for item: Array in [
		["Load trip",exists,func(): _ask(in_game,"Load this trip?","The trip you are driving now will be replaced.","Load","load_journey")],
		["Save here",in_game,func(): _ask(exists,"Replace this slot?","The trip in slot %d will be replaced." % (_slot+1),"Replace","save_journey")],
		["Delete trip",exists,func(): _ask(true,"Delete this trip?","Slot %d will be empty. Your career stays." % (_slot+1),"Delete","delete_journey")],
		["Make backup",exists,func(): _ask(false,"","","","export_slot")],
		["Restore backup",true,func(): _ask(exists,"Replace this slot?","The trip in slot %d will be replaced." % (_slot+1),"Replace","import_slot")],
		["Copy trip code",exists,func(): _ask(false,"","","","copy_code")],
		["Paste trip code",true,func(): _ask(exists,"Replace this slot?","The trip in slot %d will be replaced." % (_slot+1),"Replace","paste_code")]
	]:
		var node := kit.button(str(item[0]),item[2])
		node.disabled = not item[1]
		kit.grow(node)
		grid.add_child(node)
	_content.add_child(kit.label("A trip code is text. Copy it here, send it to yourself, and paste it on another phone.",14,MUTED,true))
	var kb := maxf(0.0,float(_context.get("storage_bytes",0)))/1024.0
	_content.add_child(kit.label("The game uses %.1f KB for saves." % kb,14,MUTED,true))

func _ask(question: bool, title: String, detail: String, accept: String, action: String) -> void:
	var send := func(): request.emit(action,{"slot":_slot,"overwrite":question})
	if question: _show_confirm(title,detail,accept,send)
	else: send.call()

func show_feedback(text: String) -> void:
	_feedback = text
	_refresh_footer()

# --- Questions ---------------------------------------------------------------

func _remove_modal() -> void:
	if is_instance_valid(_modal):
		_modal.hide()
		_modal.queue_free()
	_modal = null

func _show_confirm(title: String, detail: String, accept_text: String, callback: Callable) -> void:
	if not is_instance_valid(_root): return
	_remove_modal()
	_modal = kit.dialog(_root,title,detail,accept_text,callback,_remove_modal)

