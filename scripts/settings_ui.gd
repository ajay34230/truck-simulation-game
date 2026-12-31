class_name SettingsUI
extends CanvasLayer
## Schema-driven touch settings editor. Draft changes are isolated until Apply.
## Root owns persistence and runtime side effects through the request signal.

signal request(action: String, payload: Dictionary)

const BG := Color("#0c1715")
const PANEL := Color("#182924")
const PANEL_DARK := Color("#101f1b")
const ROW := Color("#1d3029")
const LINE := Color("#385146")
const INK := Color("#edf4ee")
const MUTED := Color("#a6b8ac")
const ACCENT := Color("#e5b45f")
const GREEN := Color("#47775a")
const RED := Color("#c77b72")
const PREVIEW_SECONDS: float = 12.0

var _manager
var _context: Dictionary = {}
var _baseline: Dictionary = {}
var _draft: Dictionary = {}
var _category: String = "graphics"
var _slot: int = 0
var _root: Control
var _content: VBoxContainer
var _nav: VBoxContainer
var _scroll: ScrollContainer
var _status: Label
var _apply_button: Button
var _cancel_button: Button
var _reset_button: Button
var _modal: Control
var _countdown_label: Label
var _risk_remaining: float = 0.0
var _risk_pending: bool = false
var _feedback: String = ""
var _preview_inputs: Dictionary = {"steer":0.0,"accelerator":0.0,"brake":0.0}
var _preview_label: Label
var _theme: Theme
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
	_category = "graphics"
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
	_status = null
	_apply_button = null
	_reset_button = null
	_cancel_button = null
	_preview_label = null
	set_process(false)

func update_context(context: Dictionary) -> void:
	_context = context.duplicate(true)
	if is_instance_valid(_root) and _category == "storage": _build_category()

func is_open() -> bool:
	return is_instance_valid(_root)

func draft_values() -> Dictionary:
	return _draft.duplicate(true)

func is_preview_pending() -> bool:
	return _risk_pending

func set_draft_value(key: String, value: Variant) -> bool:
	if _manager == null or _risk_pending or not _manager.is_valid(key,value): return false
	var current_value: Variant = _draft.get(key)
	# Convert slider input to schema type and canonical precision.
	var spec: Dictionary = _manager.get_spec(key)
	if typeof(spec.default) == TYPE_FLOAT: value = snappedf(float(value),0.00001)
	if key == "preset":
		for preset_key: String in _manager.preset_values(int(value)):
			_draft[preset_key] = _manager.preset_values(int(value))[preset_key]
		call_deferred("_rebuild_if_visible",false)
	else:
		_draft[key] = value
		if key == "text_size" and current_value != value: call_deferred("_rebuild_if_visible",true)
	_feedback = ""
	_refresh_footer()
	_update_control_preview()
	return true

func _rebuild_if_visible(shell: bool) -> void:
	if not is_instance_valid(_root): return
	if shell: _build_shell()
	else: _build_category()

func reset_category() -> void:
	if _manager == null or _risk_pending: return
	var reset: Dictionary = _manager.defaults_for(_category)
	if reset.is_empty(): return
	for key: String in reset: _draft[key] = reset[key]
	_feedback = "Category defaults restored to draft. Apply to save."
	if _category == "accessibility": _build_shell()
	else: _build_category()
	_refresh_footer()

func apply_draft() -> bool:
	if _manager == null or _risk_pending or _draft == _baseline: return false
	if _manager.risky_changed(_draft,_baseline):
		_risk_pending = true
		_risk_remaining = PREVIEW_SECONDS
		request.emit("preview",{"values":_draft.duplicate(true)})
		_show_risk_modal()
		set_process(true)
		return true
	_commit()
	return true

func confirm_preview() -> void:
	if not _risk_pending: return
	_risk_pending = false
	set_process(false)
	_remove_modal()
	_commit()

func rollback_preview() -> void:
	if not _risk_pending: return
	_risk_pending = false
	set_process(false)
	_remove_modal()
	request.emit("rollback",{"values":_baseline.duplicate(true)})
	_draft = _baseline.duplicate(true)
	_feedback = "Preview reverted. No settings were saved."
	if is_instance_valid(_root): _build_shell()

func _commit() -> void:
	# Root atomically validates, persists and applies this snapshot. The draft
	# stays in this overlay so players can continue changing other categories.
	request.emit("apply",{"values":_draft.duplicate(true)})
	_baseline = _draft.duplicate(true)
	_feedback = "Settings applied."
	_refresh_footer()

func _process(delta: float) -> void:
	if not _risk_pending:
		set_process(false)
		return
	_risk_remaining -= delta
	if is_instance_valid(_countdown_label):
		_countdown_label.text = "Automatically reverting in %d seconds." % maxi(0,int(ceil(_risk_remaining)))
	if _risk_remaining <= 0.0: rollback_preview()

## Closes an open question first, then the settings screen.
func go_back() -> void:
	if is_instance_valid(_modal) and not _risk_pending: _remove_modal()
	else: _go_back()

func _go_back() -> void:
	if _risk_pending: rollback_preview()
	# Draft edits are discarded; only applied settings survive a close/cancel.
	_draft = _baseline.duplicate(true)
	hide_settings()
	request.emit("back",{})

func _font_size(base: int) -> int:
	var mode: int = clampi(int(_draft.get("text_size",1)),0,2)
	return int(round(float(base) * [0.92,1.0,1.15][mode]))

func _style(fill: Color, border: Color = LINE, radius: int = 7, edge: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(edge)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 11
	box.content_margin_right = 11
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box

func _create_theme() -> Theme:
	var theme_value := Theme.new()
	theme_value.default_font_size = _font_size(15)
	for kind: String in ["Button","OptionButton"]:
		theme_value.set_stylebox("normal",kind,_style(ROW))
		theme_value.set_stylebox("hover",kind,_style(Color("#294237"),GREEN))
		theme_value.set_stylebox("pressed",kind,_style(Color("#375442"),ACCENT))
		theme_value.set_stylebox("disabled",kind,_style(PANEL_DARK,Color("#253b31")))
		theme_value.set_stylebox("focus",kind,_style(Color.TRANSPARENT,ACCENT,7,2))
		theme_value.set_color("font_color",kind,INK)
		theme_value.set_color("font_hover_color",kind,INK)
		theme_value.set_color("font_pressed_color",kind,ACCENT)
		theme_value.set_color("font_disabled_color",kind,Color("#64796b"))
	theme_value.set_stylebox("panel","PanelContainer",_style(PANEL))
	theme_value.set_stylebox("panel","PopupMenu",_style(PANEL_DARK,LINE))
	theme_value.set_stylebox("hover","PopupMenu",_style(GREEN,GREEN))
	theme_value.set_color("font_color","PopupMenu",INK)
	theme_value.set_color("font_hover_color","PopupMenu",INK)
	theme_value.set_color("font_color","Label",INK)
	theme_value.set_stylebox("slider","HSlider",_style(Color("#385045"),Color("#385045"),4,0))
	theme_value.set_stylebox("grabber_area","HSlider",_style(GREEN,GREEN,4,0))
	theme_value.set_stylebox("grabber_area_highlight","HSlider",_style(ACCENT,ACCENT,4,0))
	return theme_value

func _label(text: String, size: int = 15, color: Color = INK, wrap: bool = false) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size",_font_size(size))
	result.add_theme_color_override("font_color",color)
	if wrap: result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func _button(text: String, callback: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = tr(text)
	b.custom_minimum_size = Vector2(0,38)
	b.pressed.connect(callback)
	if primary:
		b.add_theme_stylebox_override("normal",_style(ACCENT,ACCENT))
		b.add_theme_stylebox_override("hover",_style(Color("#f2cb83"),ACCENT))
		b.add_theme_stylebox_override("pressed",_style(Color("#cd9b47"),ACCENT))
		b.add_theme_color_override("font_color",BG)
		b.add_theme_color_override("font_hover_color",BG)
		b.add_theme_color_override("font_pressed_color",BG)
	return b

func _expand_h(control: Control) -> void:
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _expand_v(control: Control) -> void:
	control.size_flags_vertical = Control.SIZE_EXPAND_FILL

func _build_shell() -> void:
	if is_instance_valid(_root):
		remove_child(_root)
		_root.queue_free()
	_theme = _create_theme()
	_root = Control.new()
	_root.name = "SettingsScreen"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = _theme
	add_child(_root)
	preload("res://scripts/safe_area.gd").apply(_root)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bg)
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left","right","top","bottom"]: outer.add_theme_constant_override("margin_" + side,12)
	_root.add_child(outer)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",9)
	outer.add_child(stack)
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(header)
	var title := _label("Settings",27,INK)
	_expand_h(title)
	header.add_child(title)
	var context_label := _label("MOUNTAIN EDITION" + ("  ·  PAUSED" if bool(_context.get("in_game",false)) else ""),12,ACCENT)
	header.add_child(context_label)
	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation",10)
	_expand_v(main)
	stack.add_child(main)
	var side_panel := PanelContainer.new()
	side_panel.custom_minimum_size.x = 190
	side_panel.add_theme_stylebox_override("panel",_style(PANEL_DARK))
	main.add_child(side_panel)
	var nav_scroll := ScrollContainer.new()
	nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_panel.add_child(nav_scroll)
	_nav = VBoxContainer.new()
	_nav.add_theme_constant_override("separation",5)
	_expand_h(_nav)
	nav_scroll.add_child(_nav)
	var content_panel := PanelContainer.new()
	content_panel.add_theme_stylebox_override("panel",_style(PANEL_DARK))
	_expand_h(content_panel)
	main.add_child(content_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_panel.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation",7)
	_expand_h(_content)
	_scroll.add_child(_content)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",8)
	stack.add_child(footer)
	_reset_button = _button("Reset category",reset_category)
	footer.add_child(_reset_button)
	_status = _label("",12,MUTED,true)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_expand_h(_status)
	footer.add_child(_status)
	_cancel_button = _button("Close",_go_back)
	_cancel_button.custom_minimum_size.x = 95
	footer.add_child(_cancel_button)
	_apply_button = _button("Apply",apply_draft,true)
	_apply_button.custom_minimum_size.x = 110
	footer.add_child(_apply_button)
	_build_nav()
	_build_category()
	_refresh_footer()

func _clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _build_nav() -> void:
	if not is_instance_valid(_nav): return
	_clear(_nav)
	for entry: Dictionary in _manager.schema:
		var category_id: String = str(entry.id)
		var b := _button(str(entry.title),func(): _select_category(category_id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 37
		if category_id == _category:
			b.add_theme_stylebox_override("normal",_style(Color("#30483a"),ACCENT))
			b.add_theme_color_override("font_color",ACCENT)
		_nav.add_child(b)

func _select_category(id: String) -> void:
	if _risk_pending: return
	_category = id
	_feedback = ""
	_build_nav()
	_build_category()
	_refresh_footer()

func _current_category() -> Dictionary:
	for entry: Dictionary in _manager.schema:
		if entry.id == _category: return entry
	return _manager.schema[0]

func _build_category() -> void:
	if not is_instance_valid(_content): return
	_clear(_content)
	_preview_label = null
	var entry: Dictionary = _current_category()
	_content.add_child(_label(str(entry.title),22,INK))
	_content.add_child(_label(str(entry.description),14,MUTED,true))
	if _category == "storage": _build_storage()
	elif _category == "info": _build_info()
	else:
		for spec: Dictionary in entry.options: _build_option(spec)
		if _category == "controls": _build_control_preview()
	var note := PanelContainer.new()
	note.add_theme_stylebox_override("panel",_style(Color("#172720"),LINE))
	_content.add_child(note)
	note.add_child(_label(str(entry.note),13,MUTED,true))
	if is_instance_valid(_scroll): _scroll.set_deferred("scroll_vertical",0)
	if is_instance_valid(_reset_button): _reset_button.visible = not entry.options.is_empty()

func _option_row(label: String, detail: String) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_style(ROW,Color("#2b4137")))
	_expand_h(panel)
	_content.add_child(panel)
	var column := HBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	panel.add_child(column)
	var copy := VBoxContainer.new()
	copy.add_theme_constant_override("separation",2)
	_expand_h(copy)
	column.add_child(copy)
	copy.add_child(_label(label,16,INK,true))
	if not detail.is_empty(): copy.add_child(_label(detail,12,MUTED,true))
	return column

func _build_option(spec: Dictionary) -> void:
	var key: String = str(spec.key)
	var row := _option_row(str(spec.label),str(spec.detail))
	var kind: String = str(spec.kind)
	match kind:
		"bool":
			var b := Button.new()
			b.toggle_mode = true
			b.button_pressed = bool(_draft[key])
			b.text = "ON" if b.button_pressed else "OFF"
			b.custom_minimum_size = Vector2(91,38)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.toggled.connect(func(on: bool):
				b.text = "ON" if on else "OFF"
				set_draft_value(key,on))
			row.add_child(b)
		"choice":
			var select := OptionButton.new()
			select.custom_minimum_size = Vector2(170,38)
			select.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			for i in range(spec.choices.size()):
				var choice: Dictionary = spec.choices[i]
				select.add_item(str(choice.label))
				if choice.value == _draft[key]: select.select(i)
			select.item_selected.connect(func(i: int): set_draft_value(key,int(spec.choices[i].value)))
			row.add_child(select)
		"slider":
			var settings_controls := HBoxContainer.new()
			settings_controls.add_theme_constant_override("separation",8)
			settings_controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var slider := HSlider.new()
			slider.min_value = float(spec.min)
			slider.max_value = float(spec.max)
			slider.step = float(spec.step)
			slider.value = float(_draft[key])
			slider.custom_minimum_size = Vector2(155,36)
			settings_controls.add_child(slider)
			var readout := _label(_format_slider(spec,_draft[key]),14,ACCENT)
			readout.custom_minimum_size.x = 63
			readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			settings_controls.add_child(readout)
			slider.value_changed.connect(func(v: float):
				var value: Variant = int(round(v)) if typeof(spec.default) == TYPE_INT else v
				readout.text = _format_slider(spec,value)
				set_draft_value(key,value))
			row.add_child(settings_controls)

func _format_slider(spec: Dictionary, value: Variant) -> String:
	match str(spec.get("unit","")):
		"percent": return "%d%%" % int(round(float(value) * 100.0))
		"m": return "%d m" % int(value)
		"deg": return "%d°" % int(round(float(value)))
	return str(value)

func _build_control_preview() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_style(PANEL,LINE))
	_content.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	panel.add_child(stack)
	stack.add_child(_label("Control test",17,ACCENT))
	stack.add_child(_label("Move the test sliders to preview steering, accelerator and brake response without driving.",13,MUTED,true))
	for descriptor: Array in [["steer","Left / right",-1.0,1.0],["accelerator","Accelerator",0.0,1.0],["brake","Brake",0.0,1.0]]:
		var key: String = descriptor[0]
		var row := HBoxContainer.new()
		var title := _label(str(descriptor[1]),14)
		title.custom_minimum_size.x = 115
		row.add_child(title)
		var slider := HSlider.new()
		slider.min_value = float(descriptor[2])
		slider.max_value = float(descriptor[3])
		slider.step = 0.05
		slider.value = float(_preview_inputs[key])
		slider.custom_minimum_size.y = 30
		_expand_h(slider)
		row.add_child(slider)
		slider.value_changed.connect(func(v: float): _preview_inputs[key] = v; _update_control_preview())
		stack.add_child(row)
	_preview_label = _label("",15,ACCENT,true)
	stack.add_child(_preview_label)
	_update_control_preview()

func _update_control_preview() -> void:
	if not is_instance_valid(_preview_label): return
	var steer: float = clampf(float(_preview_inputs.steer) * float(_draft.get("steering_sensitivity",1.0)) * (-1.0 if bool(_draft.get("invert_steering",false)) else 1.0),-1.0,1.0)
	var accelerator: float = clampf(float(_preview_inputs.accelerator) * float(_draft.get("accelerator_sensitivity",1.0)),0.0,1.0)
	var brake: float = clampf(float(_preview_inputs.brake) * float(_draft.get("brake_sensitivity",1.0)),0.0,1.0)
	_preview_label.text = "Steering %+.0f%%   |   Accelerator %.0f%%   |   Brake %.0f%%" % [steer * 100.0,accelerator * 100.0,brake * 100.0]

func _refresh_footer() -> void:
	if not is_instance_valid(_status): return
	var dirty: bool = _draft != _baseline
	_status.text = _feedback if not _feedback.is_empty() else ("Unsaved changes" if dirty else "No unsaved changes")
	_status.add_theme_color_override("font_color",ACCENT if dirty else MUTED)
	_apply_button.disabled = not dirty or _risk_pending
	_cancel_button.text = "Cancel" if dirty else "Close"

func _slot_exists(slot: int) -> bool:
	var slots: Array = _context.get("slots",[])
	if slot >= slots.size(): return false
	var data: Variant = slots[slot]
	if data is Dictionary: return bool(data.get("exists",data.get("valid",not data.is_empty())))
	if data is String: return not data.is_empty()
	return bool(data) if data is bool else false

func _slot_summary(slot: int) -> String:
	if not _slot_exists(slot): return "Empty"
	var data: Variant = _context.get("slots",[])[slot]
	if data is Dictionary:
		var message: String = str(data.get("summary",data.get("label",data.get("name","Saved journey"))))
		return message
	if data is String: return data
	return "Saved journey"

func _build_storage() -> void:
	var row := _option_row("Journey slot","Choose a local snapshot to save, continue, export, import or delete.")
	var select := OptionButton.new()
	select.custom_minimum_size = Vector2(190,38)
	for i in range(3): select.add_item("Slot %d · %s" % [i + 1,_slot_summary(i).left(25)])
	select.select(_slot)
	select.item_selected.connect(func(i: int): _slot=i; call_deferred("_rebuild_if_visible",false))
	row.add_child(select)
	var session := PanelContainer.new()
	session.add_theme_stylebox_override("panel",_style(PANEL,LINE))
	_content.add_child(session)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",8)
	session.add_child(stack)
	stack.add_child(_label("Slot %d · %s" % [_slot+1,_slot_summary(_slot)],16,INK,true))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",6)
	stack.add_child(actions)
	var save_button := _button("Save journey",func():
		if _slot_exists(_slot):
			_show_confirm("Overwrite journey?","Saving now replaces the existing snapshot in Slot %d." % (_slot+1),"Overwrite",func(): request.emit("save_journey",{"slot":_slot,"overwrite":true}))
		else: request.emit("save_journey",{"slot":_slot}),true)
	save_button.disabled = not bool(_context.get("in_game",false))
	_expand_h(save_button)
	actions.add_child(save_button)
	var load_button := _button("Load journey",func():
		if bool(_context.get("in_game",false)):
			_show_confirm("Load saved journey?","Current unsaved journey progress will be replaced.","Load",func(): request.emit("load_journey",{"slot":_slot}))
		else: request.emit("load_journey",{"slot":_slot}))
	load_button.disabled = not _slot_exists(_slot)
	_expand_h(load_button)
	actions.add_child(load_button)
	var transfer := HBoxContainer.new()
	transfer.add_theme_constant_override("separation",6)
	stack.add_child(transfer)
	var export_button := _button("Export slot",func(): request.emit("export_slot",{"slot":_slot}))
	export_button.disabled = not _slot_exists(_slot)
	_expand_h(export_button)
	transfer.add_child(export_button)
	var import_button := _button("Import slot",func():
		if _slot_exists(_slot): _show_confirm("Import journey?","Import replaces the existing snapshot in Slot %d if a valid backup is found." % (_slot+1),"Import",func(): request.emit("import_slot",{"slot":_slot,"overwrite":true}))
		else: request.emit("import_slot",{"slot":_slot}))
	_expand_h(import_button)
	transfer.add_child(import_button)
	var delete_button := _button("Delete slot",func(): _show_confirm("Delete saved journey?","Permanently delete Slot %d. Career progress will be retained." % (_slot+1),"Delete",func(): request.emit("delete_journey",{"slot":_slot})))
	delete_button.disabled = not _slot_exists(_slot)
	_expand_h(delete_button)
	transfer.add_child(delete_button)
	var bytes: float = maxf(0.0,float(_context.get("storage_bytes",0)))
	var usage: String = "%.1f KB" % (bytes/1024.0) if bytes < 1024.0*1024.0 else "%.1f MB" % (bytes/(1024.0*1024.0))
	_content.add_child(_label("Local game storage: " + usage,13,MUTED,true))
	var danger := _option_row("New game","Permanently deletes coins, truck ownership, upgrades and all journey snapshots.")
	var wipe := _button("New game",func(): _show_confirm("Reset entire career?","This permanently deletes all career progress, coins, unlocked trucks, upgrades and every saved journey slot. This cannot be undone.","Delete all and start",func(): request.emit("reset_career",{})))
	wipe.add_theme_color_override("font_color",RED)
	danger.add_child(wipe)

func _build_info() -> void:
	var game := _option_row("Truck Simulation Game","Truck Delivery Simulator – Beyond Roads · Mountain Edition v0.1")
	game.add_child(_button("Credits",func(): request.emit("credits",{})))
	var privacy := _option_row("Privacy & offline play","No account or online connection is required for this trial.")
	privacy.add_child(_button("Privacy details",func(): request.emit("privacy",{})))

func show_feedback(text: String) -> void:
	_feedback = text
	_refresh_footer()

func _remove_modal() -> void:
	for hidden in _risk_hidden:
		if is_instance_valid(hidden): hidden.show()
	_risk_hidden.clear()
	if is_instance_valid(_modal):
		if is_instance_valid(_root): _root.remove_child(_modal)
		_modal.queue_free()
	_modal = null
	_countdown_label = null

func _modal_content(title: String, description: String) -> VBoxContainer:
	_remove_modal()
	_modal = Control.new()
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_modal)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02,0.05,0.04,0.88)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 475
	panel.add_theme_stylebox_override("panel",_style(PANEL,ACCENT,12,2))
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",14)
	panel.add_child(stack)
	stack.add_child(_label(title,23,INK,true))
	var description_label := _label(description,16,MUTED,true)
	description_label.custom_minimum_size.x = 440
	stack.add_child(description_label)
	return stack

func _show_confirm(title: String, description: String, action_text: String, callback: Callable) -> void:
	if not is_instance_valid(_root): return
	var stack := _modal_content(title,description)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	stack.add_child(row)
	row.add_child(_button("Cancel",_remove_modal))
	row.add_child(_button(action_text,func(): _remove_modal(); callback.call(),true))

func _show_risk_modal() -> void:
	if not is_instance_valid(_root): return
	var stack := _modal_content("Keep graphics settings?","Check the live 3D view and responsiveness. Unconfirmed settings automatically revert.")
	for sibling in _root.get_children():
		if sibling is Control and sibling != _modal and sibling.visible:
			_risk_hidden.append(sibling); sibling.hide()
	if is_instance_valid(_modal) and _modal.get_child_count()>0 and _modal.get_child(0) is ColorRect:
		_modal.get_child(0).color = Color(0.02,0.05,0.04,0.18)
	_countdown_label = _label("Automatically reverting in %d seconds." % int(PREVIEW_SECONDS),16,ACCENT)
	stack.add_child(_countdown_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	stack.add_child(row)
	row.add_child(_button("Revert",rollback_preview))
	row.add_child(_button("Keep settings",confirm_preview,true))
