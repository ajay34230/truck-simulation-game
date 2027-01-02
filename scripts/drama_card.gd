class_name DramaCard
extends Control
## The card of trip_drama.gd on the driving screen: what happens now, how it stands, YES and NO; the call of a story
## chapter; and the small streak line. Made with the menu kit.
signal answered(yes: bool)
const Kit = preload("res://scripts/menu_kit.gd")
var _card: PanelContainer
var _title: Label
var _text: Label
var _bar: ProgressBar
var _buttons: BoxContainer
var _streak: Label
var _said: String = ""
var _call: float = 0.0

func setup(kit: Kit) -> void:
	name = "DramaCard"; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = kit.panel(self,Color("#1a2328ee"),10); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; kit.place(_card,0.5,0,0.5,0,-215,92,215,92); _card.custom_minimum_size = Vector2(430,0); _card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var stack: BoxContainer = kit.box(_card,true,4); stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = kit.label("",19,Kit.AMBER); stack.add_child(_title)
	_text = kit.label("",15,Kit.INK,true); stack.add_child(_text)
	_bar = ProgressBar.new(); _bar.show_percentage = false; _bar.max_value = 1.0; _bar.custom_minimum_size = Vector2(0,10); _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for one: Array in [["background",Color("#0d1316")],["fill",Kit.AMBER]]: var face := StyleBoxFlat.new(); face.bg_color = one[1]; face.set_corner_radius_all(5); _bar.add_theme_stylebox_override(one[0],face)
	stack.add_child(_bar)
	_buttons = kit.box(stack,false,10)
	for one: Array in [["YES",true],["NO",false]]: var b: Button = kit.button(str(one[0]),func() -> void: answered.emit(bool(one[1])),bool(one[1]),Vector2(0,Kit.TOUCH)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _buttons.add_child(b)
	_streak = kit.label("",17,Kit.AMBER); _streak.mouse_filter = Control.MOUSE_FILTER_IGNORE; _streak.add_theme_color_override("font_outline_color",Kit.BG); _streak.add_theme_constant_override("outline_size",6); _streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_streak); kit.place(_streak,0.5,1,0.5,1,-170,-56,170,-26); _card.hide()

## A call of the story: stands for some seconds while nothing else needs the card.
func phone(who: String, text: String) -> void: _call = 11.0; _title.text = Kit.t(who); _text.text = Kit.t(text); _bar.hide(); _buttons.hide(); _card.show()

func show_state(drama: TripDrama, delta: float) -> void:
	var line: String = ""
	if drama.hurry>=0.0: line = Kit.t("Customer waits: %d s" % roundi(drama.hurry))
	if drama.last_age<2.6: line = Kit.t(drama.last)+(" ×%d" % drama.times if drama.times>1 else "")
	elif drama.points>0 and line.is_empty(): line = Kit.t("Streak %d" % drama.points)+(" ×%d" % drama.times if drama.times>1 else "")
	_streak.text = line; _call = maxf(0.0,_call-delta)
	if drama.card.is_empty():
		if _call<=0.0: _card.hide()
		return
	_call = 0.0; var c: Dictionary = drama.card; _card.show(); _title.text = Kit.t(str(c.title))+(" · %d" % ceili(float(c.time)) if c.has("time") else "")
	if str(c.text)!=_said: _said = str(c.text); _text.text = Kit.t(_said)
	_text.visible = not _said.is_empty(); _bar.visible = float(c.bar)>=0.0; _bar.value = maxf(0.0,float(c.bar)); _buttons.visible = bool(c.ask)
	if _card.get_combined_minimum_size().y!=_card.size.y: _card.reset_size(); _card.position.x = (size.x-_card.size.x)*0.5
