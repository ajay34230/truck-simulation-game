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
const PREVIEW_SECONDS: float = 12.0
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
var _countdown_label: Label
var _risk_remaining: float = 0.0
var _risk_pending: bool = false
var _feedback: String = ""
var _preview_inputs: Dictionary = {"steer":0.0,"accelerator":0.0,"brake":0.0}
var _preview_label: Label
var _risk_hidden: Array[Control] = []

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func show_settings(manager, context: Dictionary = {}) -> void:
	hide_settings()
	_manager = manager
	_context = context.duplicate(true)
	_baseline = _manager.validated(_manager.values)
	_draft = _baseline.duplicate(true)
	_category = "controls"
	_advanced.clear()
	_slot = clampi(int(_context.get("current_slot",0)),0,2)
	_feedback = ""
	_build_shell()

func hide_settings() -> void:
	if _risk_pending: rollback_preview()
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
	set_process(false)

func update_context(context: Dictionary) -> void:
	_context = context.duplicate(true)
	if is_instance_valid(_root) and _tab() == "more": _build_page()

func is_open() -> bool:
	return is_instance_valid(_root)

func draft_values() -> Dictionary:
	return _draft.duplicate(true)

func is_preview_pending() -> bool:
	return _risk_pending

func set_draft_value(key: String, value: Variant) -> bool:
	if _manager == null or _risk_pending or not _manager.is_valid(key,value): return false
	# Convert slider input to schema type and canonical precision.
	if typeof(_manager.get_spec(key).default) == TYPE_FLOAT: value = snappedf(float(value),0.00001)
	if key == "preset": _draft.merge(_manager.preset_values(int(value)),true)
	else: _draft[key] = value
	_feedback = ""
	_refresh_footer()
	_update_control_preview()
	return true

## A control on the page changed. Safe settings are saved now; risky graphics
## settings wait for the "Try it" bar.
func _changed(key: String, value: Variant) -> void:
	var before: Variant = _draft.get(key)
	if not set_draft_value(key,value): return
	if key.begins_with("pad_"): _swap_pad_button(key,before)
	if not _manager.get_spec(key).get("risky",false):
		var saved: Dictionary = _baseline.duplicate(true)
		saved[key] = _draft[key]
		if key.begins_with("pad_"):
			for other: String in _manager.PAD_ACTIONS: saved[other] = _draft[other]
		_save(saved)
	if key in ["preset","text_size","language","high_contrast","steering_mode"] or key.begins_with("pad_"): _rebuild.call_deferred()

## One controller button does one thing: the action that had it gets the old one.
func _swap_pad_button(key: String, before: Variant) -> void:
	if int(_draft[key]) == 0: return
	for other: String in _manager.PAD_ACTIONS:
		if other != key and _draft[other] == _draft[key]: _draft[other] = before

func _save(values: Dictionary) -> void:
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
	if _manager == null or _risk_pending: return
	for id: String in _groups():
		for key: String in _manager.defaults_for(id): _draft[key] = _manager.defaults_for(id)[key]
	if _manager.risky_changed(_draft,_baseline): _feedback = "Press Try it to use these."
	elif _draft != _baseline: _save(_draft.duplicate(true))
	_rebuild.call_deferred()

func apply_draft() -> bool:
	if _manager == null or _risk_pending or _draft == _baseline: return false
	if _manager.risky_changed(_draft,_baseline):
		_risk_pending = true
		_risk_remaining = PREVIEW_SECONDS
		request.emit("preview",{"values":_draft.duplicate(true)})
		_show_risk_modal()
		set_process(true)
		return true
	_save(_draft.duplicate(true))
	return true

func confirm_preview() -> void:
	if not _risk_pending: return
	_risk_pending = false
	set_process(false)
	_remove_modal()
	_save(_draft.duplicate(true))

func rollback_preview() -> void:
	if not _risk_pending: return
	_risk_pending = false
	set_process(false)
	_remove_modal()
	request.emit("rollback",{"values":_baseline.duplicate(true)})
	_draft = _baseline.duplicate(true)
	_feedback = "Undone"
	if is_instance_valid(_root): _build_shell()

func _undo_draft() -> void:
	_draft = _baseline.duplicate(true)
	_feedback = "Undone"
	_rebuild()

func _process(delta: float) -> void:
	if not _risk_pending:
		set_process(false)
		return
	_risk_remaining -= delta
	if is_instance_valid(_countdown_label):
		_countdown_label.text = Kit.t("Goes back in %d seconds" % maxi(0,int(ceil(_risk_remaining))))
	if _risk_remaining <= 0.0: rollback_preview()

## Closes an open question first, then the settings screen.
func go_back() -> void:
	if _risk_pending: rollback_preview()
	elif is_instance_valid(_modal): _remove_modal()
	else: _go_back()

func _go_back() -> void:
	if _risk_pending: rollback_preview()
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
	bg.color = Kit.BG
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
	var hint := kit.label("New graphics are ready to try.",16,ACCENT,true)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kit.grow(hint)
	_apply_bar.add_child(hint)
	_apply_bar.add_child(kit.button("Undo",_undo_draft,false,Vector2(130,TOUCH)))
	_apply_bar.add_child(kit.button("Try it",apply_draft,true,Vector2(170,TOUCH)))
	_build_page()
	_refresh_footer()

func _select_tab(id: String) -> void:
	for tab: Array in TABS:
		if tab[0] == id: _select_category(tab[2][0])

func _select_category(id: String) -> void:
	if _risk_pending or not is_instance_valid(_root): return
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
			if _manager.is_common(str(spec.key)):
				_build_option(spec)
				if spec.key == "steering_mode" and int(_draft.steering_mode) == 2 and Input.get_accelerometer() == Vector3.ZERO:
					_content.add_child(kit.label("No tilt sensor answers on this device. The wheel on the screen works instead.",15,ACCENT,true))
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
	_apply_bar.visible = _draft != _baseline and not _risk_pending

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
	for hidden in _risk_hidden:
		if is_instance_valid(hidden): hidden.show()
	_risk_hidden.clear()
	if is_instance_valid(_modal):
		_modal.hide()
		_modal.queue_free()
	_modal = null
	_countdown_label = null

func _show_confirm(title: String, detail: String, accept_text: String, callback: Callable) -> void:
	if not is_instance_valid(_root): return
	_remove_modal()
	_modal = kit.dialog(_root,title,detail,accept_text,callback,_remove_modal)

func _show_risk_modal() -> void:
	if not is_instance_valid(_root): return
	_remove_modal()
	# Hide the page so the live 3D view shows the new picture.
	for sibling: Node in _root.get_children():
		if sibling is Control and sibling.visible:
			_risk_hidden.append(sibling); sibling.hide()
	_modal = Control.new()
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := kit.panel(_modal,Color("#1a2328f2"),16)
	kit.place(card,0.5,1,0.5,1,-330,-176,330,-16)
	var stack := kit.box(card,true,10)
	stack.add_child(kit.label("Keep this picture?",24,INK))
	_countdown_label = kit.label("Goes back in %d seconds" % int(PREVIEW_SECONDS),16,ACCENT)
	stack.add_child(_countdown_label)
	var row := kit.box(stack,false,12)
	for item: Array in [["Undo",rollback_preview,false],["Keep",confirm_preview,true]]:
		var node := kit.button(str(item[0]),item[1],item[2])
		kit.grow(node)
		row.add_child(node)
