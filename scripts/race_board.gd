class_name RaceBoard
extends Control
## The race on the driving screen: the player's place, who is in front and who behind, and 3, 2, 1, GO! at the start.
const Kit = preload("res://scripts/menu_kit.gd")
var _card: PanelContainer
var _place: Label
var _front: Label
var _back: Label
var _count: Label
var _go: float = 0.0

func setup(kit: Kit) -> void:
	name = "RaceBoard"; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = kit.panel(self,Color("#1a2328dd"),8); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; kit.place(_card,0.5,0,0.5,0,-215,116,215,116); _card.custom_minimum_size = Vector2(430,0)
	var stack: BoxContainer = kit.box(_card,false,14); stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place = kit.label("",24,Kit.AMBER); _front = kit.label("",16,Kit.INK); _back = kit.label("",16,Kit.MUTED)
	for l: Label in [_place,_front,_back]: l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; stack.add_child(l)
	_count = kit.label("",92,Kit.AMBER); _count.mouse_filter = Control.MOUSE_FILTER_IGNORE; _count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_color_override("font_outline_color",Kit.BG); _count.add_theme_constant_override("outline_size",18); add_child(_count); kit.place(_count,0.5,0,0.5,0,-200,160,200,280); hide()

func show_state(race: RoadRace, delta: float) -> void:
	visible = not race.state.is_empty()
	if not visible: _go = 1.3; return
	_put(_place,Kit.t("%s of 6" % RoadRace.ORDER[race.standing()-1]) if race.state!="wait" else Kit.t("Race"))
	var near: Array = race.around(); var wait: bool = race.state=="wait"
	_put(_front,Kit.t("Load, then it starts.") if wait else ("▲ %s  %d m" % [Kit.t(str(near[0][0])),roundi(near[0][1])] if not near[0].is_empty() and race.place==0 else ""))
	_put(_back,"" if wait or near[1].is_empty() or race.place>0 else "▼ %s  %d m" % [Kit.t(str(near[1][0])),roundi(near[1][1])])
	if race.state=="count": _put(_count,str(mini(3,ceili(race.count)))); _go = 1.3
	else:
		_go = maxf(0.0,_go-delta); _put(_count,Kit.t("GO!") if race.state=="go" and _go>0.0 and race.clock<2.0 else "")

static func _put(label: Label, text: String) -> void:
	if label.text!=text: label.text = text
	label.visible = not text.is_empty()
