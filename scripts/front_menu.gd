class_name FrontMenu
extends CanvasLayer
## Simple native menu. First level: one big PLAY, then Garage, Map and Settings;
## the coins open the profile. PLAY shows three cards. Rare choices sit behind
## "More options". Pictures stand behind the pages (see menu_calm.gd).

signal request(action: String, payload: Dictionary)

const Kit = preload("res://scripts/menu_kit.gd")
const Parts = preload("res://scripts/part_service.gd")
const BG := Kit.BG
const PANEL := Kit.PANEL
const PANEL_ALT := Kit.PANEL_ALT
const MUTED := Kit.MUTED
const INK := Kit.INK
const AMBER := Kit.AMBER
const GREEN := Kit.GREEN
const RED := Kit.RED
const TOUCH := Kit.TOUCH
## PLAY and these three; the coins at the top open the profile.
const HOME_ITEMS := [["garage","Garage","garage"], ["map","Map","map"], ["settings","Settings","settings"]]
const JOB_TABS := [["contracts","All jobs"],["quick_missions","Short jobs"]]
const PROFILE_TABS := [["career","Career"],["company","Company"],["achievements","Awards"],["profile","Driver"]]
const TRIP_TABS := [["delivery_details","Trip"],["world_map","Map"],["truck_status","Truck"]]
const GARAGE_TABS := [["upgrade","Upgrade"],["body","Body"],["repair","Repair"],["paint","Paint"],["extras","Style"]]
const PAGE_ALIASES := {"quick":"quick_drive","truck_garage":"garage","privacy":"credits"}
const QUALITY_NAMES := ["Ultra Lite","Low","Medium","High"]
const COMPONENTS := [
	["engine", "Engine"], ["brakes", "Brakes"], ["suspension", "Suspension"],
	["tyres", "Tyres"], ["fuel", "Fuel tank"], ["durability", "Durability"],
	["cargo_capacity", "Cargo capacity"]
]
const PAINT_NAMES := ["Amber","Blue","Clay","Pine","Glacier","Graphite","Rose","Ochre","Slate"]
const PAINT_FALLBACK := ["#e6ab53","#5289af","#b86c51","#587b63","#d7d8d0","#454b54","#8d4957","#d0a44d","#6b79aa"]
const DIFFICULTIES := ["Easy","Normal","Hard","Simulation"]
const WEATHER := ["Clear","Light rain","Heavy rain","Thunderstorm","Fog","Snowfall","Dust storm","Snowstorm","Cloudy","Strong wind","Mountain mist","Desert haze"]
const Ledger = preload("res://scripts/cargo_manifest.gd")
const Heat = preload("res://scripts/part_heat.gd")
const RESTRAINTS := ["rope","straps","chains","net","container"]

var trip_gifts: int = 0 # help and detours on the way
var trip_fines: int = 0 # taken on the way, shown on the receipt
var kit := Kit.new()
var _screen: Control
var _dialog: Control
var _feedback: Label
var _data: Dictionary = {}
var _page: String = "home"
var _quick: Dictionary = {}
var _preview_index: int = -1
var _garage_tab: String = "upgrade"
var _more: bool = false # the seldom used choices of a page are open
var _scroll_memory: Dictionary = {}
var _main_scroll: ScrollContainer
var _primary: Button
var _key_navigation: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20

func _input(event: InputEvent) -> void:
	# Keyboard or controller: show where the focus is, starting on the main button.
	if not is_instance_valid(_screen): return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		_key_navigation = false
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
		_key_navigation = true
		if get_viewport().gui_get_focus_owner() == null and is_instance_valid(_primary):
			_primary.grab_focus()
			if event.is_action("ui_accept") or event.is_action("ui_focus_next") or event.is_action("ui_down") or event.is_action("ui_right"):
				get_viewport().set_input_as_handled()

func set_text_size(index: int) -> void:
	kit.text_size = clampi(index,0,2)

func set_high_contrast(on: bool) -> void:
	kit.high_contrast = on

func hide_menu() -> void:
	if is_instance_valid(_main_scroll):
		_scroll_memory[_page] = _main_scroll.scroll_vertical
	if is_instance_valid(_screen):
		_screen.hide()
		remove_child(_screen)
		_screen.queue_free()
	_screen = null
	_dialog = null
	_feedback = null
	_main_scroll = null
	_primary = null

func _clear(data: Dictionary, page: String, transparent: bool = false) -> void:
	hide_menu()
	if page != _page: _scroll_memory.erase(page)
	_data = data
	_page = page
	_screen = Control.new()
	_screen.name = "FrontMenuScreen"
	_screen.theme = kit.theme()
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	if not transparent:
		# The backdrop sits outside the safe area so no 3D strip shows at a notch.
		var bg := ColorRect.new()
		bg.color = BG if kit.high_contrast else Color(BG,0.80) # the still picture shines through
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_screen.add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side: int in 4: bg.set_offset(side,-400.0 if side < 2 else 400.0)
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preload("res://scripts/safe_area.gd").apply(_screen)
	if _key_navigation:
		(func():
			if is_instance_valid(_primary) and _primary.is_inside_tree(): _primary.grab_focus()
		).call_deferred()

func _send(action: String, payload: Dictionary = {}) -> void:
	request.emit(action, payload)

func _go(page: String) -> void:
	if page == "settings": _send("settings")
	elif page == "exit": confirm_exit()
	else: _send("navigate", {"page":page})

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
		return value.get(index,value.get(str(index),fallback))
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

func _in_game() -> bool:
	return bool(_data.get("in_game",false))

func _km(metres: float) -> String:
	var miles: bool = int(_data.get("settings",{}).get("distance_units",0)) == 1
	return "%.1f %s" % [metres/(1609.344 if miles else 1000.0),"mi" if miles else "km"]

# --- Feedback, dialogs, back -------------------------------------------------

func _feedback_bar(parent: Node) -> void:
	_feedback = kit.label("",15,AMBER,true)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.hide()
	parent.add_child(_feedback)

func show_feedback(text: String) -> void:
	if not is_instance_valid(_screen): return
	if not is_instance_valid(_feedback):
		var note := kit.panel(_screen,Color("#0c1114f2"),10)
		kit.place(note,0.5,0,0.5,0,-250,84,250,128)
		_feedback_bar(note)
	_feedback.get_parent().show()
	_feedback.text = Kit.t(text)
	_feedback.visible = not text.is_empty()

func _confirm(title: String, detail: String, accept: Callable, accept_text: String = "Confirm") -> void:
	if is_instance_valid(_dialog) or not is_instance_valid(_screen): return
	_dialog = kit.dialog(_screen,title,detail,accept_text,accept,_dismiss_dialog)

func _dismiss_dialog() -> void:
	if is_instance_valid(_dialog):
		_dialog.hide()
		_dialog.queue_free()
	_dialog = null

## Closes an open question first. Returns true when it used the back press.
func close_dialog() -> bool:
	if not is_instance_valid(_dialog): return false
	_dismiss_dialog()
	return true

func confirm_exit() -> void:
	_confirm("Exit game?","Your progress stays saved on this phone.",func(): _send("exit",{"confirmed":true}),"Exit")

## All three save slots hold unfinished trips: offer the only useful way on.
func ask_replace_trip(action: String, payload: Dictionary, old_trip: String) -> void:
	var next := payload.duplicate(true)
	next["replace_oldest"] = true
	_confirm("Replace your oldest trip?","All 3 trip slots are full.\n%s" % old_trip,_send.bind(action,next),"Replace")

# --- Shared page frame -------------------------------------------------------

func _chips(parent: Node) -> void:
	var chip := kit.panel(parent,Color("#1a2328e8"),0)
	if not _in_game() and not _page in ["career","company","achievements","profile"]:
		var open := Button.new(); open.flat = true; open.focus_mode = Control.FOCUS_ALL; open.tooltip_text = Kit.t("Profile"); open.name = "ProfileButton"; open.set_meta("opens","career"); open.pressed.connect(_go.bind("career"))
		chip.add_child(open); open.custom_minimum_size = Vector2(TOUCH,TOUCH)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var room := MarginContainer.new(); room.mouse_filter = Control.MOUSE_FILTER_IGNORE; for edge: String in ["left","right","top","bottom"]: room.add_theme_constant_override("margin_"+edge,10)
	chip.add_child(room); var row := kit.box(room,false,8)
	var coin := TextureRect.new()
	coin.texture = Kit.icon("coin",22)
	coin.modulate = AMBER
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(coin)
	row.add_child(kit.label(str(_coins()),20,AMBER))
	row.add_child(kit.label("LEVEL %d" % int(_data.get("level",1)),14,MUTED))

## Header with back button, page title or tabs, coins and level.
func _shell(title: String, tab_items: Array = []) -> BoxContainer:
	var shell := kit.box(_screen,true,10)
	kit.place(shell,0,0,1,1,16,12,-16,-12)
	_header(shell,title,tab_items)
	var body := kit.box(shell,true,8)
	kit.grow(body,true,true)
	_feedback_bar(shell)
	return body

func _header(parent: Node, title: String, tab_items: Array = []) -> void:
	var row := kit.box(parent,false,10)
	row.custom_minimum_size.y = TOUCH
	var back := kit.button("",func(): _send("back"),false,Vector2(TOUCH,TOUCH),"back")
	back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.set_meta("back",true)
	row.add_child(back)
	_primary = back
	if tab_items.is_empty():
		var name_label := kit.label(title,24,INK)
		name_label.add_theme_color_override("font_outline_color",BG)
		name_label.add_theme_constant_override("outline_size",8)
		row.add_child(name_label)
	else:
		var strip := kit.tabs(row,tab_items,_page,_go)
		for tab: Button in strip.get_children(): tab.custom_minimum_size.y = TOUCH
	var space := Control.new()
	kit.grow(space)
	row.add_child(space)
	_chips(row)

func _remember_scroll(rows: BoxContainer) -> void:
	_main_scroll = rows.get_parent()
	var offset: int = int(_scroll_memory.get(_page,0))
	if offset > 0:
		(func():
			await get_tree().process_frame
			if is_instance_valid(rows) and rows.is_inside_tree(): rows.get_parent().scroll_vertical = offset
		).call()

func _metric(parent: Node, caption: String, value: String, color: Color = INK) -> void:
	var card := kit.panel(parent,PANEL_ALT,10)
	kit.grow(card)
	var stack := kit.box(card,true,0)
	stack.add_child(kit.label(caption,14,MUTED,true))
	stack.add_child(kit.label(value,24,color,true))

func _stat_line(parent: Node, caption: String, value: String, color: Color = INK) -> void:
	var row := kit.box(parent,false,6)
	var text := kit.label(caption,15,MUTED,true)
	kit.grow(text)
	row.add_child(text)
	row.add_child(kit.label(value,15,color))

func _field(parent: Node, caption: String, control: Control, caption_width: float = 104.0) -> void:
	var row := kit.box(parent,false,6)
	var text := kit.label(caption,15,MUTED,true)
	text.custom_minimum_size.x = caption_width
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	kit.grow(control)
	row.add_child(control)

func _duration(seconds: float) -> String:
	var whole := maxi(0,roundi(seconds))
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole/60,whole%60]

func _xp_progress(parent: Node, data: Dictionary) -> void:
	var next := int(data.get("next_level_xp",0))
	var row := kit.box(parent,false,10)
	row.add_child(kit.label("Level %d" % int(data.get("level",data.get("level_after",1))),16,INK))
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.value = clampf(float(data.get("xp_progress",0.0)),0.0,1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(85,12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kit.grow(bar)
	row.add_child(bar)
	row.add_child(kit.label("%d / %d XP" % [int(data.get("xp",0)),next] if next > 0 else "%d XP" % int(data.get("xp",0)),15,MUTED))

# --- First level -------------------------------------------------------------

func show_home(data: Dictionary) -> void:
	_clear(data,"home",true); _more = false
	# A soft shade on the left keeps the words readable on any picture.
	var fade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0,Color("#0b1013d8")); gradient.set_color(1,Color("#0b101300"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient; texture.fill_from = Vector2(0,0); texture.fill_to = Vector2(1,0); texture.width = 64; texture.height = 8
	fade.texture = texture
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(fade)
	kit.place(fade,0,0,0.55,1,-400,-60,0,60)
	var top := kit.box(_screen,false,10)
	kit.place(top,1,0,1,0,-330,14,-20,70)
	top.alignment = BoxContainer.ALIGNMENT_END
	_chips(top)
	var column := kit.box(_screen,true,14)
	kit.place(column,0,0,0,1,34,24,454,-28)
	column.alignment = BoxContainer.ALIGNMENT_END
	var brand := kit.label("BEYOND ROADS",46,INK)
	brand.name = "Brand"
	brand.add_theme_color_override("font_shadow_color",Color("#000000a0")); brand.add_theme_constant_override("shadow_offset_y",3)
	column.add_child(brand)
	var space := Control.new(); space.custom_minimum_size.y = 8; column.add_child(space)
	var has_trip := bool(data.get("has_journey",false))
	var play := kit.button("PLAY",_go.bind("play"),true,Vector2(420,112),"play",44)
	play.name = "PlayButton"
	play.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	play.add_theme_font_size_override("font_size",kit.scaled(44))
	for state: String in ["normal","hover","pressed"]:
		var face: StyleBoxFlat = play.get_theme_stylebox(state).duplicate()
		face.set_corner_radius_all(18); face.content_margin_left = 104; face.content_margin_right = 104
		if has_trip: face.content_margin_bottom = 34
		play.add_theme_stylebox_override(state,face)
	column.add_child(play)
	if has_trip:
		var hint := kit.label(_drive_hint(),15,BG)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.clip_text = true
		play.add_child(hint)
		kit.place(hint,0,1,1,1,10,-34,-10,-10)
	var row := kit.box(column,false,12)
	for item: Array in HOME_ITEMS:
		var tile := kit.button(str(item[1]),_go.bind(str(item[0])),false,Vector2(0,88),str(item[2]),32)
		kit.grow(tile)
		tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(tile)
		if str(item[0]) == "garage":
			var waiting: int = Parts.due(Dictionary(_at("trucks",int(_data.get("selected_truck",0)),{})).get("wear",{})).size()
			if waiting > 0: _badge(tile,waiting)
	_primary = play

func _drive_hint() -> String:
	var slots: Array = _data.get("slot_info",[])
	var index := int(_data.get("continue_slot",-1))
	if index < 0 or index >= slots.size(): return "Continue your trip"
	var slot: Dictionary = slots[index]
	var left := maxf(0.0,float(slot.get("destination",0.0))-float(slot.get("distance_m",0.0)))
	return "%s · %s left" % [str(slot.get("name","")),_km(left)]

## Three ways to drive, each with a picture and one line.
func _play_page(body: BoxContainer) -> void:
	var row := kit.box(body,false,16)
	kit.grow(row,true,true)
	if bool(_data.get("has_journey",false)):
		_primary = _big_card(row,"play_next_job","Continue",_drive_hint(),_send.bind("continue"),true)
	else:
		var offers: Array = _data.get("offers",[]); var at: int = -1
		for i in offers.size(): if at < 0 and int(offers[i].truck) >= 0: at = i
		if at >= 0: _primary = _big_card(row,"play_next_job","Next job","%s · %s · %d coins" % [Kit.t(str(offers[at].cargo)),_km(float(offers[at].distance)),int(offers[at].reward)],_send.bind("start_offer",{"index":at,"quick":false}),true)
		else: _primary = _big_card(row,"play_next_job","Next job","Pick a short one",_go.bind("quick_missions"),true)
	_big_card(row,"play_choose_job","Choose a job","Pick the load, the road and the pay",_go.bind("contracts"),false)
	_big_card(row,"play_free_drive","Free drive","Drive anywhere, no pay",_go.bind("quick_drive"),false)

func _big_card(row: BoxContainer, picture: String, title: String, line: String, action: Callable, first: bool) -> Button:
	var card := kit.button("",action,false,Vector2(200,0)); card.name = "Card"+title.replace(" ",""); card.set_meta("card",title)
	card.clip_contents = true
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL; kit.grow(card,true,true)
	card.add_theme_stylebox_override("normal",kit.style(PANEL,AMBER if first else Kit.EDGE,16,4,3 if first else 1))
	row.add_child(card)
	var stack := kit.box(card,true,0); stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); for side: int in 4: stack.set_offset(side,5.0 if side < 2 else -5.0)
	var view := TextureRect.new(); view.texture = OwnPicture.get_picture(picture); view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE; view.size_flags_vertical = Control.SIZE_EXPAND_FILL; stack.add_child(view)
	var words := MarginContainer.new(); words.mouse_filter = Control.MOUSE_FILTER_IGNORE; for side: String in ["left","right"]: words.add_theme_constant_override("margin_"+side,12)
	words.add_theme_constant_override("margin_top",10); words.add_theme_constant_override("margin_bottom",12); stack.add_child(words)
	var text := kit.box(words,true,2); text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(kit.label(title,26,AMBER if first else INK)); var small := kit.label(line,16,MUTED,true); small.custom_minimum_size.y = 46; text.add_child(small)
	return card

## Opens and closes the seldom used choices of a page.
func _more_button(parent: Node) -> void:
	var button := kit.button("Fewer options" if _more else "More options",func(): _more = not _more; _go(_page),false,Vector2(170,TOUCH)); button.set_meta("more",true)
	parent.add_child(button)

func show_page(page: String, data: Dictionary) -> void:
	page = str(PAGE_ALIASES.get(page,page))
	match page:
		"settings":
			_send("settings")
			return
		"garage":
			if _page != "garage": _preview_index = int(data.get("selected_truck",0))
			_show_garage(data)
			return
		"pause":
			show_pause(data)
			return
		"graphics":
			_quick_graphics(data)
			return
		"load_plan":
			_show_load_plan(data)
			return
		"service": ServicePage.show(self,data); return
		"service_work": ServicePage.show_work(self,data); return
	var pages := {
		"career":[_career,PROFILE_TABS], "company":[_company,PROFILE_TABS], "achievements":[_achievements,PROFILE_TABS], "profile":[_profile,PROFILE_TABS],
		"play":[_play_page,[]], "contracts":[_contracts_page,JOB_TABS], "quick_missions":[_quick_missions,JOB_TABS], "quick_drive":[_quick_page,[]], "map":[_map_page,[]],
		"delivery_details":[_delivery_details,TRIP_TABS], "world_map":[_map_page,TRIP_TABS], "truck_status":[_truck_status,TRIP_TABS],
		"extra_coins":[_extra_coins,[]], "help":[_help,[]], "credits":[_credits,[]]
	}
	if not pages.has(page):
		# An unknown name can only come from code; never strand the player.
		show_pause(data) if bool(data.get("in_game",false)) else show_home(data)
		return
	_clear(data,page)
	pages[page][0].call(_shell({"play":"Play","quick_drive":"Free drive","map":"Map","extra_coins":"Extra coins","help":"How to drive","credits":"About & privacy"}.get(page,""),pages[page][1]))

# --- Jobs hub ----------------------------------------------------------------

## Random missions, three to pick from. Used by the job page and by quick play.
func _offer_cards(rows: BoxContainer, title: String, quick: bool) -> void:
	var head := kit.box(rows,false,8)
	var name_of := kit.label(title,17,AMBER)
	name_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kit.grow(name_of)
	head.add_child(name_of)
	head.add_child(kit.button("New offers",_send.bind("new_offers",{}),false,Vector2(150,TOUCH)))
	var offers: Array = _data.get("offers",[])
	for i: int in range(offers.size()):
		var job: Dictionary = offers[i]
		var fits: bool = int(job.get("truck",-1)) >= 0
		_job_card(rows,str(job.name),"%s · %s · %d kg" % [Kit.t(str(job.place)),_km(float(job.distance)),int(job.cargo_kg)],_most(job),fits,i == int(_data.get("chosen_offer",0)),_send.bind("select_offer",{"index":i}),"offer",i,Kit.t(str(job.cargo)))

## The pay on a card: in a race what the winner gets.
func _most(job: Dictionary) -> int: return int(RoadRace.prizes(int(job.reward))[0]) if RoadRace.is_race(job) else int(job.reward)

func _job_card(rows: BoxContainer, title: String, line_two: String, pay_coins: int, fits: bool, chosen: bool, action: Callable, tag: String, index: int, extra: String = "") -> void:
	var card := kit.button("",action,false,Vector2(0,74))
	card.set_meta(tag,index)
	if chosen: card.add_theme_stylebox_override("normal",kit.style(Color("#3a3a24"),AMBER,10,10,2))
	rows.add_child(card)
	var line := kit.box(card,false,8)
	kit.place(line,0,0,1,1,14,8,-14,-8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var info := kit.box(line,true,0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	kit.grow(info)
	info.add_child(kit.label(Kit.t(title)+(" · "+Kit.t(extra) if not extra.is_empty() else ""),17,INK))
	info.add_child(kit.label(line_two,14,MUTED if fits else RED))
	var pay := kit.label(str(pay_coins),20,AMBER)
	pay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(pay)

## What is missing for a mission, in the player's words.
func _missing_text(missing: Dictionary) -> String:
	var parts: Array = []
	for need: Dictionary in missing.get("lacks",[]):
		if str(need.part) == "body": parts.append(Kit.t("a "+str(Fleet.BODIES[str(need.body)].name).to_lower()))
		else: parts.append("%s %s" % [Kit.t({"cargo_capacity":"Cargo capacity","engine":"Engine","brakes":"Brakes","tyres":"Tyres"}.get(str(need.part),str(need.part))),Kit.t("level %d" % int(need.level))])
	var said: Array = []
	if not parts.is_empty(): said.append("%s: %s" % [Kit.t(_truck_name(int(missing.truck))),", ".join(parts)])
	if int(missing.get("buy",-1)) >= 0: said.append("%s %s" % [Kit.t("Buy:"),Kit.t(_truck_name(int(missing.buy)))])
	return ("\n"+Kit.t("or")+" ").join(said)

func _offer_detail(detail: BoxContainer, quick: bool) -> void:
	var offers: Array = _data.get("offers",[]); var at: int = int(_data.get("chosen_offer",0))
	if at < 0 or at >= offers.size(): return
	var pick: Dictionary = offers[at]
	var facts := kit.scroll(detail,5)
	facts.add_child(kit.label(str(pick.name),23,INK,true))
	facts.add_child(kit.label(str(pick.place),14,MUTED,true))
	_stat_line(facts,"Cargo",str(pick.cargo))
	_stat_line(facts,"From",str(pick.start.name))
	var names: Array = []
	for stop: Dictionary in pick.stops:
		if stop.action == "reload" or (stop.action == "collect" and stop.s == pick.start.s and stop.road == pick.start.road): continue
		names.append(Kit.t(str(stop.name)))
	_stat_line(facts,"To","%s · %d" % [names[0],names.size()] if names.size() > 1 and names.count(names[0]) == names.size() else ", ".join(names))
	if pick.has("back"): _stat_line(facts,"On the way back","%s · %d kg" % [Kit.t(str(pick.back.cargo)),int(pick.back.cargo_kg)])
	_stat_line(facts,"Weight and distance","%d kg · %s" % [int(pick.cargo_kg),_km(float(pick.distance))])
	if RoadRace.is_race(pick):
		var all: Array = RoadRace.prizes(int(pick.reward))
		for k: int in 4: _stat_line(facts,["1st place","2nd place","3rd place","Last place"][k],"%d coins" % int(all[k]),AMBER if k==0 else INK)
	else: _stat_line(facts,"Pay","%d coins" % int(pick.reward),AMBER)
	if bool(pick.get("fast",false)): _stat_line(facts,"Time limit",_duration(float(pick.time_limit_s)),RED)
	else: _stat_line(facts,"Takes about",Kit.t("%d min" % int(pick.minutes)))
	if pick.has("climb_kmh"):
		_stat_line(facts,"Uphill at least","%d km/h" % int(pick.climb_kmh),RED)
		_stat_line(facts,"Stop downhill within","%.0f m" % ceilf(float(pick.stop_m)),RED)
	_stat_line(facts,"Road level","●".repeat(int(pick.difficulty))+"○".repeat(maxi(0,3-int(pick.difficulty))),AMBER)
	var ready: bool = int(pick.truck) >= 0
	var truck_row := kit.box(detail,false,8)
	var truck_text := kit.label("%s\n%s" % [Kit.t("Your truck"),Kit.t(_truck_name(int(pick.truck)))] if ready else "%s\n%s" % [Kit.t("You still need"),_missing_text(pick.missing)],15,INK if ready else RED,true)
	kit.grow(truck_text)
	truck_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	truck_row.add_child(truck_text)
	truck_row.add_child(kit.button("Garage",func():
		if not ready: _preview_index = int(pick.missing.get("truck",-1)) if int(pick.missing.get("truck",-1)) >= 0 else int(pick.missing.get("buy",0))
		_go("garage"),not ready,Vector2(120,TOUCH)))
	if not quick and not _more: _more_button(detail)
	if not quick and _more: _field(detail,"Difficulty",kit.stepper(DIFFICULTIES,int(_data.get("difficulty",1)),func(i: int): _send("difficulty",{"index":i}),90),84)
	var start := kit.start_button("START",_send.bind("start_offer",{"index":at,"quick":quick}),90)
	start.disabled = not ready
	detail.add_child(start)
	if ready: _primary = start

## Quick play: short missions the game makes by itself, for a few coins at any time.
func _quick_missions(body: BoxContainer) -> void:
	var columns := kit.box(body,false,12)
	kit.grow(columns,true,true)
	var rows := kit.scroll(columns,8)
	_offer_cards(rows,"Short missions",true)
	rows.add_child(kit.label("New places and goods every time, like the missions you finished, only shorter.",15,MUTED,true))
	var side := kit.panel(columns,PANEL,14)
	side.custom_minimum_size.x = 372
	_offer_detail(kit.box(side,true,5),true)

func _contracts_page(body: BoxContainer) -> void:
	var columns := kit.box(body,false,12)
	kit.grow(columns,true,true)
	var rows := kit.scroll(columns,8)
	_remember_scroll(rows)
	var contracts := _contracts()
	var truck := int(_data.get("selected_truck",0))
	var on_offer: bool = int(_data.get("chosen_offer",-1)) >= 0 and not (_data.get("offers",[]) as Array).is_empty()
	var chosen := clampi(int(_data.get("selected_contract",0)),0,maxi(0,contracts.size()-1))
	_offer_cards(rows,"Pick one of three",false)
	rows.add_child(kit.label("Main road jobs",17,AMBER))
	for i: int in range(contracts.size()):
		var job: Dictionary = contracts[i]
		var fits := _capacity(truck) >= int(job.get("cargo_kg",0))
		_job_card(rows,str(job.get("name","Job")),("%s · %d kg" if fits else "%s · %d kg · too heavy") % [_km(float(job.get("distance",0.0))),int(job.get("cargo_kg",0))],int(job.get("reward",0)),fits,i == chosen and not on_offer,_send.bind("select_contract",{"index":i}),"job",i)
	var side := kit.panel(columns,PANEL,14)
	side.custom_minimum_size.x = 372
	var detail := kit.box(side,true,5)
	if on_offer: _offer_detail(detail,false); return
	if contracts.is_empty(): return
	var pick: Dictionary = contracts[chosen]
	# The facts scroll when a language or text size needs more room, so START always stays on screen.
	var facts := kit.scroll(detail,5)
	facts.add_child(kit.label(str(pick.get("name","")),23,INK,true))
	facts.add_child(kit.label(str(pick.get("description","")),14,MUTED,true))
	_stat_line(facts,"Cargo",str(pick.get("cargo","")))
	_stat_line(facts,"Weight and distance","%d kg · %s" % [int(pick.get("cargo_kg",0)),_km(float(pick.get("distance",0.0)))])
	_stat_line(facts,"Pay","%d coins" % int(pick.get("reward",0)),AMBER)
	_stat_line(facts,"Road level","●".repeat(int(pick.get("difficulty",1)))+"○".repeat(maxi(0,3-int(pick.get("difficulty",1)))),AMBER)
	var can_carry := _owned(truck) and _capacity(truck) >= int(pick.get("cargo_kg",0))
	var truck_row := kit.box(detail,false,8)
	var truck_text := kit.label("%s\nCarries %d kg" % [_truck_name(truck),_capacity(truck)],15,INK if can_carry else RED,true)
	kit.grow(truck_text)
	truck_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	truck_row.add_child(truck_text)
	truck_row.add_child(kit.button("Change truck",_go.bind("garage"),not can_carry,Vector2(142,TOUCH)))
	if not _more: _more_button(detail)
	else: _field(detail,"Difficulty",kit.stepper(DIFFICULTIES,int(_data.get("difficulty",1)),func(i: int): _send("difficulty",{"index":i}),90),84)
	var start := kit.start_button("START",_send.bind("start_contract",{"index":chosen}),90)
	start.disabled = not can_carry
	detail.add_child(start)
	if can_carry: _primary = start

func _cargo_choices() -> Array[int]:
	var capacity := maxi(0,_capacity(int(_quick.get("truck",0))))
	var values: Array[int] = [0]
	for amount: int in [100,350,500,1000,2200,4800]:
		if amount <= capacity: values.append(amount)
	if capacity > 0 and not values.has(capacity): values.append(capacity)
	return values

func _quick_page(body: BoxContainer) -> void:
	var regions: Array = _data.get("regions",[])
	if _quick.is_empty():
		_quick = {"start":0, "cargo_kg":0, "traffic":1, "weather":0, "time_of_day":0, "fuel":true, "damage":true, "cargo_type":Ledger.QUICK_LOADS[0]}
	_quick["region"] = int(_data.get("region_id",0))
	var trucks: Array[int] = []
	for i: int in range(_catalog().size()):
		if _owned(i): trucks.append(i)
	if not trucks.has(int(_quick.get("truck",-1))): _quick["truck"] = int(_data.get("selected_truck",0))
	var columns := kit.box(body,false,24)
	kit.grow(columns,true,true)
	var left := kit.box(columns,true,8)
	var right := kit.box(columns,true,8)
	for column: Control in [left,right]:
		kit.grow(column)
		column.size_flags_stretch_ratio = 1.0
	var start_stepper: Kit.Stepper = kit.stepper(["-"],0,Callable())
	var starts: Array[int] = []
	var fill_starts := func():
		starts.clear()
		var names: Array = []
		var length_m := float(regions[int(_quick.region)].length) if not regions.is_empty() else 10000.0
		for fraction: float in [0.0,0.25,0.6]:
			var station := int(length_m*fraction)
			starts.append(station)
			names.append("Depot" if station == 0 else "%s along the road" % _km(station))
		var at := maxi(0,starts.find(int(_quick.start)))
		_quick["start"] = starts[at]
		start_stepper.set_items(names,at)
	fill_starts.call()
	start_stepper.changed.connect(func(i: int): _quick["start"] = starts[i])
	var cargo_stepper: Kit.Stepper = kit.stepper(["-"],0,Callable())
	var fill_cargo := func():
		var values := _cargo_choices()
		var at := maxi(0,values.find(int(_quick.cargo_kg)))
		_quick["cargo_kg"] = values[at]
		cargo_stepper.set_items(values.map(func(v: int): return "No cargo" if v == 0 else "%d kg" % v),at)
	fill_cargo.call()
	cargo_stepper.changed.connect(func(i: int): _quick["cargo_kg"] = _cargo_choices()[i])
	_field(left,"Place",kit.stepper(regions.map(func(r): return str(r.name)),int(_quick.region),func(i: int):
		_quick["region"] = i
		fill_starts.call()))
	if _more: _field(left,"Start at",start_stepper)
	else: start_stepper.free.call_deferred()
	_field(left,"Truck",kit.stepper(trucks.map(func(i: int): return _truck_name(i)),maxi(0,trucks.find(int(_quick.truck))),func(i: int):
		_quick["truck"] = trucks[i]
		fill_cargo.call()))
	if _more: _field(left,"Cargo",cargo_stepper)
	else: cargo_stepper.free.call_deferred()
	left.add_child(kit.label("Drive anywhere. No pay, no career change.",15,MUTED,true))
	if _more: _field(right,"Load",kit.stepper(Ledger.QUICK_LOADS,maxi(0,Ledger.QUICK_LOADS.find(_quick.get("cargo_type",""))),func(i: int): _quick["cargo_type"] = Ledger.QUICK_LOADS[i]))
	_field(right,"Weather",kit.stepper(WEATHER,int(_quick.weather),func(i: int): _quick["weather"] = i))
	_field(right,"Time",kit.stepper(["Daylight","Sunrise","Sunset","Night"],int(_quick.time_of_day),func(i: int): _quick["time_of_day"] = i))
	if _more: _field(right,"Traffic",kit.stepper(["None","Light","Medium","Busy"],int(_quick.traffic),func(i: int): _quick["traffic"] = i))
	var switches := kit.box(right,false,14)
	for item: Array in ([["fuel","Fuel use"],["damage","Damage"]] if _more else []):
		var key: String = item[0]
		var caption := kit.label(str(item[1]),15,MUTED,true)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kit.grow(caption)
		switches.add_child(caption)
		switches.add_child(kit.toggle(bool(_quick[key]),func(on: bool): _quick[key] = on))
	var launch := kit.start_button("START",func(): _send("quick_start",_quick.duplicate(true)),110)
	launch.custom_minimum_size.x = 420
	launch.disabled = trucks.is_empty()
	var foot := kit.box(body,false,14); foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_more_button(foot); foot.add_child(launch)
	_primary = launch

func _map_page(body: BoxContainer) -> void:
	var length := _number("region_length",10000.0)
	var row := kit.box(body,false,12)
	kit.grow(row,true,true)
	var frame := kit.panel(row,PANEL,6)
	kit.grow(frame,true,true)
	var stack := kit.box(frame,true,4)
	var map := NetMap.new()
	map.setup(int(_data.get("region_id",0)))
	if _in_game():
		map.truck = _data.get("truck_point",Vector2.INF)
		map.way = _data.get("way_points",PackedVector2Array())
		map.stops = _data.get("map_marks",[])
	kit.grow(map,true,true)
	map.custom_minimum_size = Vector2(300,240)
	stack.add_child(map)
	var legend := HFlowContainer.new()
	legend.add_theme_constant_override("h_separation",10)
	stack.add_child(legend)
	for item: Array in [["store","Shops and stores"],["farm","Farms and dairies"],["work","Works"],["fuel","Fuel"],["people","Houses"],["service","Service centres"],["gate","Next region"]]:
		legend.add_child(kit.label("● "+Kit.t(str(item[1])),12,NetMap.COLORS[item[0]]))
	var side := kit.panel(row,PANEL,12)
	side.custom_minimum_size.x = 350
	var list := kit.box(side,true,8)
	if _in_game():
		list.add_child(kit.label(str(_data.get("region_name","")),22,INK,true))
		_stat_line(list,"Driven",_km(_number("distance")),GREEN)
		_stat_line(list,"Remaining",_km(maxf(0.0,_number("destination",length)-_number("distance"))),AMBER)
	else:
		var regions: Array = _data.get("regions",[])
		list.add_child(kit.stepper(regions.map(func(r): return str(r.name)),int(_data.get("region_id",0)),func(i: int): _send("map_region",{"index":i}),150))
		_stat_line(list,"All roads",_km(_number("network_length",length)))
	var stops := kit.scroll(list,6)
	# On a trip the list shows its stops; in the menu every road of the region.
	for one: Dictionary in _data.get("trip_stops",[]) if _in_game() and not (_data.get("trip_stops",[]) as Array).is_empty() else _data.get("network_roads",[]):
		var line := kit.box(stops,false,8)
		var text := kit.label(str(one.name),15,GREEN if bool(one.get("next",false)) else INK,true)
		kit.grow(text)
		line.add_child(text)
		line.add_child(kit.label(str(one.get("note","")) if one.has("note") else _km(float(one.get("length",0.0))),15,MUTED))
	if not _in_game():
		var drive := kit.button("Drive here",_go.bind("quick_drive"),true)
		list.add_child(drive)
		_primary = drive

# --- Garage ------------------------------------------------------------------

func _show_garage(data: Dictionary) -> void:
	_clear(data,"garage",true)
	var head := kit.box(_screen,true,0)
	kit.place(head,0,0,1,0,16,12,-16,76)
	_header(head,"Garage")
	if bool(data.get("extra",false)):
		var more := kit.button("Extra coins",_go.bind("extra_coins"),false,Vector2(150,TOUCH))
		head.get_child(0).add_child(more); head.get_child(0).move_child(more,2)
	var count := maxi(1,_catalog().size())
	var selected := clampi(_preview_index if _preview_index >= 0 else int(data.get("selected_truck",0)),0,count-1)
	var specs := _truck(selected)
	var owned := _owned(selected)
	var current := selected == int(data.get("selected_truck",0))
	var price := int(specs.get("price",0))
	var health := clampf(float(specs.get("condition",_at("truck_condition",selected,100.0))),0.0,100.0)

	var bottom := kit.panel(_screen,Color("#1a2328f0"),12)
	kit.place(bottom,0,1,1,1,16,-172,-408,-12)
	var stack := kit.box(bottom,true,8)
	var picker := kit.box(stack,false,8)
	var previous := kit.button("",_preview.bind(posmod(selected-1,count)),false,Vector2(TOUCH,TOUCH),"left")
	previous.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker.add_child(previous)
	var names := kit.box(picker,true,0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	kit.grow(names)
	var title := kit.label(_truck_name(selected),21,INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names.add_child(title)
	var line := kit.label("Carries %d kg · Condition %.0f%%" % [_capacity(selected),health],14,MUTED if health > 70.0 else RED,true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names.add_child(line)
	var next := kit.button("",_preview.bind(posmod(selected+1,count)),false,Vector2(TOUCH,TOUCH),"right")
	next.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker.add_child(next)
	var actions := kit.box(stack,false,8)
	var use := kit.button("In use" if current and owned else ("Use this truck" if owned else "Buy · %d coins" % price),_send.bind("select_truck" if owned else "buy_truck",{"index":selected}),true)
	use.disabled = (owned and current) or (not owned and _coins() < price)
	kit.grow(use)
	actions.add_child(use)
	if not use.disabled: _primary = use
	var resale := int(specs.get("resale_price",0))
	var sell := kit.button("Sell · %d" % resale,func():
		_confirm("Sell this truck?","%s · %d coins\nIts upgrades are sold too." % [_truck_name(selected),resale],_send.bind("sell_truck",{"index":selected,"confirmed":true}),"Sell")
	,false,Vector2(150,TOUCH))
	sell.disabled = not owned or selected == 0 or _owned_count() < 2
	actions.add_child(sell)

	var side := kit.panel(_screen,Color("#1a2328f5"),12)
	kit.place(side,1,0,1,1,-396,86,-16,-12)
	var work := kit.box(side,true,8)
	var strip := kit.tabs(work,GARAGE_TABS,_garage_tab,func(id: String):
		_garage_tab = id
		_show_garage(_data))
	for tab: Button in strip.get_children():
		tab.custom_minimum_size = Vector2(66,TOUCH); tab.add_theme_font_size_override("font_size",kit.scaled(14))
		kit.grow(tab)
	if not owned: work.add_child(kit.label("Buy this truck to work on it.",15,AMBER,true))
	var rows := kit.scroll(work,8)
	match _garage_tab:
		"repair": _repair_rows(rows,selected,specs,owned,health)
		"paint": _paint_rows(rows,selected,specs,owned)
		"extras": _extra_rows(rows,selected,specs,owned)
		"body": _body_rows(rows,selected,specs,owned)
		_: _upgrade_rows(rows,selected,specs,owned)
	_remember_scroll(rows)

func _upgrade_rows(rows: BoxContainer, selected: int, specs: Dictionary, owned: bool) -> void:
	var components: Variant = _at("component_levels",selected,{})
	if not components is Dictionary: components = {}
	for item: Array in COMPONENTS:
		var key: String = item[0]
		var level := int(components.get(key,0))
		var line := kit.box(rows,false,8)
		var info := kit.box(line,true,6)
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		kit.grow(info)
		info.add_child(kit.label(str(item[1]),16,INK))
		info.add_child(kit.label(Parts.note(key,level) if level > 0 else "Next: %s" % Parts.note(key,1),13,MUTED))
		var pips := kit.box(info,false,4)
		for step: int in 5:
			var pip := ColorRect.new()
			pip.color = AMBER if step < level else Color("#3b4a50")
			pip.custom_minimum_size = Vector2(24,7)
			pips.add_child(pip)
		var price := int(_entry(specs.get("component_prices",{}),[key],0))
		var upgrade := kit.button("MAX" if level >= 5 else "+ %d" % price,_send.bind("upgrade_component",{"index":selected,"component":key}),false,Vector2(112,TOUCH))
		upgrade.set_meta("component",key)
		upgrade.disabled = not owned or level >= 5 or _coins() < price
		line.add_child(upgrade)

func _repair_rows(rows: BoxContainer, selected: int, specs: Dictionary, owned: bool, health: float) -> void:
	var fuel := float(specs.get("fuel",100.0))
	var tank := kit.box(rows,false,8)
	var level := kit.label("%s\n%d%%" % [Kit.t("Fuel"),roundi(fuel)],15,INK if fuel > 30.0 else RED,true)
	kit.grow(level); tank.add_child(level)
	var fill := kit.button("Full" if fuel > 99.0 else "Fill · %d" % int(specs.get("fuel_price",0)),_send.bind("fill_tank",{"index":selected}),false,Vector2(138,TOUCH))
	fill.disabled = not owned or fuel > 99.0 or _coins() <= 0
	tank.add_child(fill)
	var cost := int(specs.get("repair_price",0))
	var all := kit.button("Everything is fine" if cost <= 0 else "Fix everything · %d" % cost,_send.bind("repair_truck",{"index":selected}),cost > 0)
	all.disabled = not owned or cost <= 0 or cost > _coins()
	rows.add_child(all)
	_stat_line(rows,"Body","%.0f%%" % health,GREEN if health >= 70.0 else RED)
	var wear: Dictionary = specs.get("wear",{})
	var costs: Dictionary = specs.get("repair_costs",{})
	var order: Array = wear.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return float(wear[a]) > float(wear[b]))
	for component: Variant in order:
		var key := str(component)
		var need: String = Parts.state(float(wear[component]))
		var condition := 100.0-clampf(float(wear[component]),0.0,100.0)
		var line := kit.box(rows,false,8)
		var info := kit.box(line,true,0)
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		kit.grow(info)
		info.add_child(kit.label(key.capitalize(),16,INK))
		info.add_child(kit.label("%.0f%%" % condition if need == "good" else ("%.0f%% · Service due" % condition if need == "service" else "%.0f%% · Worn out" % condition),14,GREEN if need == "good" else (AMBER if need == "service" else RED)))
		var part_cost := int(costs.get(key,0))
		var good := condition >= 99.95 or part_cost <= 0
		var fix := kit.button("Good" if good else ("Replace · %d" % part_cost if need == "replace" else "Service · %d" % part_cost),_send.bind("repair_component",{"index":selected,"component":key}),false,Vector2(112,TOUCH))
		fix.set_meta("component",key)
		fix.disabled = not owned or good or part_cost > _coins()
		line.add_child(fix)

func _badge(tile: Button, count: int) -> void:
	# Amber dot with the number of parts asking for care.
	var dot := Label.new()
	dot.name = "ServiceBadge"
	dot.text = str(count)
	dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_font_size_override("font_size",15)
	dot.add_theme_color_override("font_color",Color("#1a2328"))
	var round_box := StyleBoxFlat.new()
	round_box.bg_color = AMBER
	round_box.set_corner_radius_all(13)
	dot.add_theme_stylebox_override("normal",round_box)
	tile.add_child(dot)
	kit.place(dot,1,0,1,0,-32,6,-6,32)

func _paint_rows(rows: BoxContainer, selected: int, specs: Dictionary, owned: bool) -> void:
	var palette := GridContainer.new()
	palette.columns = 3
	palette.add_theme_constant_override("h_separation",8)
	palette.add_theme_constant_override("v_separation",8)
	rows.add_child(palette)
	var colors: Variant = specs.get("colors", PAINT_FALLBACK)
	if not colors is Array: colors = PAINT_FALLBACK
	for i: int in range(colors.size()):
		var value: String = str(colors[i])
		var color := Color(value)
		var swatch := kit.button(PAINT_NAMES[i] if i < PAINT_NAMES.size() else "Paint",_send.bind("color_truck",{"index":selected,"color":value}),false,Vector2(0,80))
		kit.grow(swatch)
		var chosen := str(specs.get("color","")) == value
		var face := StyleBoxFlat.new()
		face.bg_color = color
		face.set_corner_radius_all(10)
		face.set_border_width_all(4 if chosen else 0)
		face.border_color = INK
		for state: String in ["normal","hover","disabled"]: swatch.add_theme_stylebox_override(state,face)
		var ink := BG if color.get_luminance() > 0.35 else INK
		for state: String in ["font_color","font_hover_color","font_focus_color","font_disabled_color"]: swatch.add_theme_color_override(state,ink)
		swatch.disabled = not owned
		palette.add_child(swatch)

## Horn, lights, stripe and something for the dashboard.
func _extra_rows(rows: BoxContainer, selected: int, specs: Dictionary, owned: bool) -> void:
	for part: String in Fleet.extras_for(str(specs.get("body","open"))):
		rows.add_child(kit.label(str(Fleet.EXTRAS[part].name),18,AMBER))
		for one: Array in Fleet.EXTRAS[part].list:
			var line := kit.box(rows,false,8)
			var text := kit.label(str(one[1]),15,INK,true); kit.grow(text); line.add_child(text)
			var on: bool = str(specs.get("extras",{}).get(part,"plain")) == str(one[0])
			var have: bool = int(one[2]) == 0 or specs.get("extras_owned",[]).has(part+"/"+str(one[0]))
			var press := kit.button("In use" if on else ("Use" if have else "%d coins" % int(one[2])),_send.bind("extra",{"index":selected,"part":part,"id":str(one[0])}),false,Vector2(138,TOUCH))
			press.disabled = on or not owned or (not have and _coins() < int(one[2]))
			line.add_child(press)

## Other bodies for the open trucks: a tank or a box costs less than a whole new truck.
func _body_rows(rows: BoxContainer, selected: int, specs: Dictionary, owned: bool) -> void:
	if not bool(specs.get("can_change_body",false)):
		rows.add_child(kit.label("This truck always keeps its body.",15,MUTED,true))
		return
	for one: Dictionary in specs.get("bodies",[]):
		var line := kit.box(rows,false,8)
		var text := kit.label("%s\n%s" % [Kit.t(str(one.name)),Kit.t("Carries %d kg" % int(one.kg))],15,INK,true)
		kit.grow(text)
		line.add_child(text)
		var key: String = str(one.id)
		var press := kit.button("In use" if one.on else ("Use" if one.owned else "%d coins" % int(one.price)),_send.bind("fit_body" if one.owned else "buy_body",{"index":selected,"body":key}),not one.on and not one.owned,Vector2(138,TOUCH))
		press.set_meta("body",key)
		press.disabled = bool(one.on) or not owned or (not one.owned and _coins() < int(one.price))
		line.add_child(press)

func _preview(index: int) -> void:
	_preview_index = index
	_send("preview_truck",{"index":index})
	_show_garage(_data)

# --- Profile hub -------------------------------------------------------------

func _career(body: BoxContainer) -> void:
	var stats: Variant = _data.get("stats",{})
	var metrics := kit.box(body,false,10)
	_metric(metrics,"Deliveries",str(int(_data.get("completed",0))))
	_metric(metrics,"Clean deliveries",str(int(_entry(stats,["clean_deliveries"],0))),GREEN)
	_metric(metrics,"Distance",_km(float(_entry(stats,["total_distance_m"],0.0))))
	_metric(metrics,"Total earned",str(int(_entry(stats,["total_earned"],0))),AMBER)
	_xp_progress(body,_data)
	body.add_child(kit.label("Delivery history",20,INK))
	var rows := kit.scroll(body,6)
	_remember_scroll(rows)
	var history: Variant = _data.get("history",[])
	if not history is Array or history.is_empty():
		rows.add_child(kit.label("No deliveries yet. Press Jobs to start.",16,MUTED,true))
		return
	for item: Variant in history:
		var line := kit.box(kit.panel(rows,PANEL_ALT,10),false,8)
		var info := kit.box(line,true,0)
		kit.grow(info)
		info.add_child(kit.label(str(_entry(item,["contract","contract_name","name","title"],"Delivery")),16,INK,true))
		info.add_child(kit.label("%s · %d kg · %s" % [_km(float(_entry(item,["distance_m"],0.0))),int(_entry(item,["cargo_kg"],0)),_duration(float(_entry(item,["elapsed"],0.0)))],14,MUTED,true))
		line.add_child(kit.label("+%d" % int(_entry(item,["reward","coins"],0)),18,AMBER))

## The trucks the player owns and who drives them.
func _company(body: BoxContainer) -> void:
	var list: Array = _data.get("company",[])
	var metrics := kit.box(body,false,10)
	_metric(metrics,"Trucks",str(list.size()))
	_metric(metrics,"Drivers",str(list.filter(func(r: Dictionary) -> bool: return r.has("driver")).size()))
	_metric(metrics,"Earned by drivers",str(list.reduce(func(sum: int, r: Dictionary) -> int: return sum+int(r.get("earned",0)),0)),AMBER)
	body.add_child(kit.label("Drivers work with your other trucks while you drive. You get a part of the pay." if bool(_data.get("company_open",false)) else "Drivers come from level 3, when you own two trucks.",15,MUTED,true))
	var rows := kit.scroll(body,8)
	_remember_scroll(rows)
	for r: Dictionary in list:
		var line := kit.box(kit.panel(rows,PANEL_ALT,10),false,10)
		var info := kit.box(line,true,0); kit.grow(info)
		info.add_child(kit.label(str(r.name),17,INK,true))
		if r.has("driver"):
			info.add_child(kit.label("%s · %s · %s" % [str(r.driver),Kit.t(str(r.skill)),Kit.t("Trips: %d" % int(r.trips))],14,MUTED,true))
			info.add_child(kit.label("The truck waits for a repair." if bool(r.worn) else ("%s · %d%%" % [Kit.t(str(r.job)),roundi(float(r.share)*100.0)] if not str(r.job).is_empty() else "Ready for the next job."),14,RED if bool(r.worn) else GREEN,true))
			line.add_child(kit.label("+%d" % int(r.earned),18,AMBER))
			line.add_child(kit.button("Let go",func(): _confirm("Let this driver go?","The truck is yours again. The hiring money does not come back.",_send.bind("dismiss_driver",{"index":int(r.truck)}),"Let go"),false,Vector2(120,TOUCH)))
			continue
		info.add_child(kit.label("You drive this truck yourself." if bool(r.yours) else "No driver yet.",14,MUTED,true))
		if bool(r.yours) or not bool(_data.get("company_open",false)): continue
		for i in Company.SKILLS.size():
			var s: Dictionary = Company.SKILLS[i]
			var press := kit.button("%s\n%d" % [Kit.t(str(s.name)),int(s.price)],_send.bind("hire_driver",{"index":int(r.truck),"skill":i}),false,Vector2(140,TOUCH))
			press.disabled = _coins() < int(s.price); line.add_child(press)

func _achievements(body: BoxContainer) -> void:
	body.add_child(kit.label("%d of %d awards won" % [int(_data.get("achievements_unlocked",0)),int(_data.get("achievement_total",0))],16,MUTED))
	var rows := kit.scroll(body,8)
	_remember_scroll(rows)
	for item: Variant in _data.get("achievements",[]):
		var won := bool(_entry(item,["unlocked"],false))
		var row := kit.box(kit.panel(rows,PANEL_ALT,12),false,12)
		var star := TextureRect.new()
		star.texture = Kit.icon("star",32)
		star.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		star.modulate = AMBER if won else Color("#4d5c61")
		row.add_child(star)
		var info := kit.box(row,true,0)
		kit.grow(info)
		info.add_child(kit.label(str(_entry(item,["name"],"")),17,INK))
		info.add_child(kit.label(str(_entry(item,["description"],"")),14,MUTED,true))
		row.add_child(kit.label("Won" if won else "Not yet",15,GREEN if won else MUTED))

func _profile(body: BoxContainer) -> void:
	var metrics := kit.box(body,false,10)
	_metric(metrics,"Driver level",str(int(_data.get("level",1))),AMBER)
	_metric(metrics,"Experience","%d XP" % int(_data.get("xp",0)))
	_metric(metrics,"Coins",str(_coins()),AMBER)
	_xp_progress(body,_data)
	var card := kit.box(kit.panel(body,PANEL,16),true,12)
	var stats: Variant = _data.get("stats",{})
	_stat_line(card,"Current truck",_truck_name(int(_data.get("selected_truck",0))))
	_stat_line(card,"Trucks owned","%d / %d" % [_owned_count(),_catalog().size()])
	_stat_line(card,"Deliveries",str(int(_data.get("completed",0))))
	_stat_line(card,"Longest delivery",_km(_number("best_distance")))
	_stat_line(card,"Total distance",_km(float(_entry(stats,["total_distance_m","total_distance"],0.0))))
	_stat_line(card,"Awards","%d / %d" % [int(_data.get("achievements_unlocked",0)),int(_data.get("achievement_total",0))])
	body.add_child(kit.label("Your progress is saved on this phone.",14,MUTED,true))

# --- Help and credits (opened from Settings > More) --------------------------

func _cards(body: BoxContainer, items: Array) -> void:
	var rows := kit.scroll(body,8)
	_main_scroll = rows.get_parent()
	for item: Array in items:
		var card := kit.box(kit.panel(rows,PANEL_ALT,12),true,4)
		card.add_child(kit.label(str(item[0]),18,AMBER))
		for text: String in item.slice(1): card.add_child(kit.label(text,15,INK,true))

func _help(body: BoxContainer) -> void:
	_cards(body,[
		["1. Start a job","Press Jobs, pick one your truck can carry, then press START.","Stop in the green zone and press COLLECT CARGO."],
		["2. Drive","Right pedal: go. Left pedal: brake. Turn with the wheel, the arrows or by tilting the phone.","Push the small stick to look around, tap it twice to look at the road again."],
		["3. Reverse","Stop first. Press R, then the right pedal to go back. Press D to go forward again.","You can change this to one pedal in Settings, Controls."],
		["4. Deliver","Stop inside the yellow zone and press DELIVER CARGO. Smooth driving keeps the cargo safe and pays more."],
		["Loose or wet load?","Rough roads loosen the straps. Stop and press TIGHTEN LOAD.","In rain, stop and press COVER LOAD. You can also do both from Pause, Trip."],
		["Stuck or rolled over?","Press Recover. It puts the truck back on the road and costs a little cargo condition."],
		["Bridges","Each bridge has a weight limit. If your truck is too heavy, slow down and press TAKE BYPASS."],
		["Keyboard","W / S or arrows: go and brake. A / D: turn. X: drive or reverse. Space: handbrake.","C: camera. L: lights. H: horn. R: recover. E: action. Escape: pause."],
		["Controller","Right trigger: go. Left trigger: brake. Left stick: turn. Start: pause.","Change the other buttons in Settings, Controls, Advanced."],
		["Slow phone?","Settings, Graphics: choose Ultra Lite or turn on Battery saver."]
	])

func _credits(body: BoxContainer) -> void:
	_cards(body,[
		["Beyond Roads","Truck Simulation Game","Version %s" % str(_data.get("version","")),"Made with Godot Engine (MIT licence). Trucks, roads and icons are original to this game."],
		["Sounds","Real recordings from freesound.org, cut for this game. Licence CC BY (creativecommons.org/licenses/by/4.0 and /3.0): "+SoundBank.MAKERS+".","More recordings are free of conditions (CC0). Thank you to everyone who recorded them."],
		["Privacy","The game works offline. It has no account, no ads and no tracking.","Your progress and settings stay on this phone. A trip code leaves the phone only if you copy it yourself."],
		["Report a problem","Tell us the version, your phone model and what you did just before. A screenshot helps."],
		["Coming later","Realistic graphics are planned. They are not in this version."]
	])

# --- During a trip -----------------------------------------------------------

func _delivery_details(body: BoxContainer) -> void:
	var rows := kit.scroll(body,8)
	_main_scroll = rows.get_parent()
	rows.add_child(kit.label(str(_data.get("contract_name","Delivery")),23,INK,true))
	var columns := kit.box(rows,false,12)
	var trip := kit.box(_grown_panel(columns),true,10)
	_stat_line(trip,"Cargo",str(_data.get("cargo","")))
	_stat_line(trip,"Driven","%s / %s" % [_km(_number("distance")),_km(_number("destination",10000.0))],AMBER)
	if trip_gifts > 0: _stat_line(trip,"Prizes and extras","+%d" % trip_gifts,GREEN)
	if trip_fines > 0: _stat_line(trip,"Traffic fines","−%d" % trip_fines,RED)
	_stat_line(trip,"Time",_duration(_number("elapsed")))
	_stat_line(trip,"Cargo condition","%.0f%%" % _number("cargo_condition",100.0),GREEN)
	var manifest: Dictionary = _data.get("cargo_manifest",{})
	if int(manifest.get("original",0)) <= 0: return
	var load_list := kit.box(_grown_panel(columns),true,10)
	_stat_line(load_list,"Items loaded",str(manifest.original))
	_stat_line(load_list,"Good / damaged","%d / %d" % [manifest.good,manifest.partial],GREEN)
	_stat_line(load_list,"Ruined / lost","%d / %d" % [manifest.ruined,manifest.lost],RED if int(manifest.ruined)+int(manifest.lost) > 0 else INK)
	_stat_line(load_list,"Picked up again",str(manifest.recovered))
	_stat_line(load_list,"Load weight","%.1f kg" % float(manifest.delivered_kg))
	var held := str(manifest.get("securement","straps"))
	if bool(_data.get("can_secure",false)):
		_field(rows,"Cargo held with",kit.stepper(RESTRAINTS.map(func(m: String): return m.capitalize()),maxi(0,RESTRAINTS.find(held)),func(i: int): _send("secure_cargo",{"method":RESTRAINTS[i]})),150)
		if bool(manifest.get("hired_container",false)): rows.add_child(kit.label("Hiring a container takes 8% of the job pay.",14,AMBER,true))
	else:
		_stat_line(load_list,"Cargo held with",held.capitalize())
	if bool(manifest.get("tank",false)): _stat_line(load_list,"Tank filled","%.0f%%" % (100.0*float(manifest.delivered_kg)/maxf(1.0,float(_capacity(int(_data.get("selected_truck",0)))))))
	elif Ledger.STRETCH.has(held):
		var tension := float(manifest.get("tension",1.0))
		_stat_line(load_list,"Tightness","%.0f%%" % (tension*100.0),GREEN if tension >= Ledger.LOOSE else RED)
	var moved := roundi(absf(float(manifest.get("shift",0.0)))*100.0)
	if moved >= 5: _stat_line(load_list,"Load moved","%d cm" % moved,AMBER if moved < 36 else RED)
	if int(manifest.get("rain_damaged",0)) > 0: _stat_line(load_list,"Damaged by rain",str(manifest.rain_damaged),RED)
	if not bool(_data.get("can_work",false)):
		rows.add_child(kit.label("Stop the truck to work on the load.",14,MUTED,true))
		return
	var work := kit.box(rows,false,10)
	var jobs: Array = []
	if bool(manifest.get("can_tighten",false)): jobs.append(["Tighten load","tighten"])
	if bool(manifest.get("can_cover",false)): jobs.append(["Take cover off","uncover"] if bool(manifest.get("covered",false)) else ["Cover load","cover"])
	for item: Array in jobs:
		var node := kit.button(str(item[0]),_send.bind("cargo_work",{"kind":item[1]}),false,Vector2(0,TOUCH))
		kit.grow(node)
		work.add_child(node)

func _grown_panel(parent: Node) -> PanelContainer:
	var node := kit.panel(parent,PANEL,14)
	kit.grow(node)
	return node

func _truck_status(body: BoxContainer) -> void:
	var metrics := kit.box(body,false,10)
	_metric(metrics,"Fuel","%.0f%%" % _number("fuel",100.0),AMBER)
	_metric(metrics,"Truck health","%.0f%%" % (100.0-_number("damage",0.0)))
	_metric(metrics,"Cargo","%.0f%%" % _number("cargo_condition",100.0),GREEN)
	body.add_child(kit.label(_truck_name(int(_data.get("selected_truck",0))),20,INK))
	var rows := kit.scroll(body,8)
	_main_scroll = rows.get_parent()
	var heat: Dictionary = _data.get("heat",{})
	if not heat.is_empty():
		_stat_line(rows,"Brakes now","%d °C" % roundi(float(heat.brakes)),RED if float(heat.brakes) >= Heat.BRAKE_HOT else INK)
		_stat_line(rows,"Engine now","%d °C" % roundi(float(heat.engine)),RED if float(heat.engine) >= Heat.ENGINE_HOT else INK)
	var wear: Dictionary = _data.get("component_wear",{})
	for component: Variant in wear:
		var health := 100.0-clampf(float(wear[component]),0.0,100.0)
		_stat_line(rows,str(component).capitalize(),"%.0f%%" % health,{"good":GREEN,"service":AMBER,"replace":RED}[Parts.state(float(wear[component]))])
	body.add_child(kit.button("Recover truck",_send.bind("recover",{})))

func _overlay_card(width: float, height: float) -> BoxContainer:
	var shade := ColorRect.new()
	shade.color = Color("#070c0ecc")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: int in 4: shade.set_offset(side,-400.0 if side < 2 else 400.0)
	var card := kit.panel(_screen,Color("#1a2328f8"),16)
	kit.place(card,0.5,0.5,0.5,0.5,-width*0.5,-height*0.5,width*0.5,height*0.5)
	return kit.box(card,true,10)

func show_pause(data: Dictionary) -> void:
	_clear(data,"pause",true)
	var stack := _overlay_card(860,452)
	var head := kit.box(stack,false,10)
	var title := kit.label("PAUSED",26,INK)
	kit.grow(title)
	head.add_child(title)
	head.add_child(kit.label("%s · %s driven" % [str(data.get("contract_name","Delivery")),_km(float(data.get("distance",0.0)))],16,MUTED))
	var resume := kit.start_button("RESUME",_send.bind("resume",{}),310)
	resume.custom_minimum_size.y = 92
	resume.add_theme_font_size_override("font_size",kit.scaled(30))
	stack.add_child(resume)
	_primary = resume
	var look := kit.box(stack,false,10)
	for item: Array in [["world_map","Map"],["delivery_details","Trip"],["truck_status","Truck"],["graphics","Graphics"],["settings","Settings"]]:
		var tile := kit.button(str(item[1]),_go.bind(str(item[0])),false,Vector2(0,76))
		kit.grow(tile)
		look.add_child(tile)
	var act := kit.box(stack,false,10)
	var leave := kit.box(stack,false,10)
	for item: Array in [
		[act,"Save trip",_send.bind("save_journey",{})],
		[act,"Recover truck",_send.bind("recover",{})],
		[act,"Stop leading me" if bool(data.get("service_led",false)) else "Find service centre",_send.bind("service_guide",{})],
		[leave,"Restart",func(): _confirm("Restart this trip?","You start again from the beginning.",_send.bind("restart_delivery",{"confirmed":true}),"Restart")],
		[leave,"Give up job",func(): _confirm("Give up this job?","This trip and its pay are lost.",_send.bind("abandon",{"confirmed":true}),"Give up")],
		[leave,"Main menu",_send.bind("main_menu",{"confirmed":true})]
	]:
		var node := kit.button(str(item[1]),item[2],false,Vector2(0,70))
		kit.grow(node)
		item[0].add_child(node)
	_feedback_bar(stack)

## Before loading: what goes on the truck and what it means for the road ahead.
func _show_load_plan(data: Dictionary) -> void:
	_clear(data,"load_plan",true)
	var plan: Dictionary = data.get("load_plan",{})
	var stack := _overlay_card(760,452)
	var head := kit.box(stack,false,10)
	var title := kit.label(str(plan.get("name","")),24,INK)
	kit.grow(title)
	head.add_child(title)
	head.add_child(kit.label(_km(float(plan.get("distance",0.0))),16,MUTED))
	head.add_child(kit.label("%d coins" % int(plan.get("pay",0)),18,AMBER))
	# The facts scroll in large text, so both buttons always stay on screen.
	var facts := kit.scroll(stack,6)
	_stat_line(facts,"Cargo",str(plan.get("cargo","")))
	_stat_line(facts,"Items and weight","%d · %d kg" % [int(plan.get("items",0)),int(plan.get("kg",0))])
	var full: bool = int(plan.get("kg",0)) > int(plan.get("capacity",0))*9/10
	_stat_line(facts,"Your truck carries","%d kg" % int(plan.get("capacity",0)),AMBER if full else INK)
	_stat_line(facts,"Truck and load together","%.1f t" % (float(plan.get("gross",0))/1000.0))
	_stat_line(facts,"Held by",str(plan.get("held","")).capitalize())
	if int(plan.get("stops",1)) > 1: _stat_line(facts,"Stops on the way",str(int(plan.stops)))
	if int(plan.get("weak_bridges",0)) > 0: _stat_line(facts,"Bridges too weak, take the bypass",str(int(plan.weak_bridges)),RED)
	if bool(plan.get("fragile",false)): _stat_line(facts,"Handle with care","Fragile",AMBER)
	if bool(plan.get("keep_dry",false)): _stat_line(facts,"In rain","Cover the load",AMBER)
	var buttons := kit.box(stack,false,10)
	buttons.add_child(kit.button("Not now",_send.bind("back",{}),false,Vector2(170,84)))
	var go := kit.start_button("START LOADING",_send.bind("start_loading",{}),20)
	go.custom_minimum_size.y = 84
	kit.grow(go)
	buttons.add_child(go)
	_primary = go
	_feedback_bar(stack)

## Graphics during a trip: a low bar, so the road above shows every change at once.
func _quick_graphics(data: Dictionary) -> void:
	_clear(data,"graphics",true)
	var now: Dictionary = data.get("graphics",{})
	var card := kit.panel(_screen,Color("#1a2328f2"),12)
	kit.place(card,0,1,1,1,16,-216,-16,-12)
	var stack := kit.box(card,true,8)
	var levels := kit.box(stack,false,8)
	for i: int in QUALITY_NAMES.size():
		var node := kit.button(QUALITY_NAMES[i],_send.bind("set_graphics",{"key":"preset","value":i}),i == int(now.get("quality",1)),Vector2(0,72))
		node.set_meta("quality",i)
		kit.grow(node)
		levels.add_child(node)
	var extras := kit.box(stack,false,8)
	for item: Array in [["Automatic","automatic"],["Shadows","shadows"],["Battery saver","battery_saver"]]:
		var key: String = item[1]
		var on: bool = bool(now.get(key,false))
		var node := kit.button(Kit.t(str(item[0]))+" · "+Kit.t("ON" if on else "OFF"),_send.bind("set_graphics",{"key":"auto_optimize" if key == "automatic" else key,"value":not on}),false,Vector2(0,72))
		node.set_meta("graphics",key)
		kit.grow(node)
		extras.add_child(node)
	extras.add_child(kit.button("Back",_send.bind("back",{}),false,Vector2(150,72)))
	var resume := kit.start_button("RESUME",_send.bind("resume",{}),20)
	resume.custom_minimum_size.y = 72
	extras.add_child(resume)
	_primary = resume
	_feedback_bar(stack)
	if bool(now.get("lowered",false)): show_feedback("Automatic draws less right now to stay smooth.")

## Out of fuel or broken down. Two answers only, so nothing can be missed.
func show_help_call(data: Dictionary) -> void:
	_clear(_data,"help_call",true)
	var stack := _overlay_card(700,290 if int(data.price) > int(data.coins) else 262)
	var fuel: bool = str(data.kind) == "fuel"
	stack.add_child(kit.label("Out of fuel" if fuel else "The truck broke down",28,AMBER))
	var text: String = "A helper brings enough fuel to go on." if fuel else "A helper patches the truck so it can go on. Repair it fully in the garage."
	stack.add_child(kit.label(text,17,INK,true))
	var price := int(data.price)
	if price > 0:
		var chips := kit.box(stack,false,10)
		_metric(chips,"Price",str(price),AMBER)
		_metric(chips,"Your coins",str(int(data.coins)))
		if price > int(data.coins): stack.add_child(kit.label("The rest comes off your next pay.",15,MUTED,true))
	var buttons := kit.box(stack,false,10)
	var leave := kit.button("Give up trip",_send.bind("abandon",{}),false,Vector2(0,72))
	kit.grow(leave); buttons.add_child(leave)
	if bool(data.get("extra",false)) and price > 0:
		var ad := kit.button("Watch an ad, free help",_watch.bind("fuel"),false,Vector2(0,72))
		kit.grow(ad); buttons.add_child(ad)
	if int(data.get("tow",-1)) >= 0:
		var tow := kit.button("Tow to service"+(" · %d" % int(data.tow) if int(data.tow) > 0 else ""),_send.bind("tow",{}),false,Vector2(0,72))
		tow.set_meta("service","tow"); kit.grow(tow); buttons.add_child(tow)
	var call := kit.button("Call help",_send.bind("call_help",{}),true,Vector2(0,72))
	kit.grow(call); buttons.add_child(call); _primary = call
	_feedback_bar(stack)

var _extra_button: Button

## Shows the pretend advert of the tester's build, then says that it was watched to the end.
func _watch(place: String) -> void:
	if ExtraCoins.provider != null: ExtraCoins.provider.call("show",place,_send.bind("extra_done",{"place":place})); return
	var cover := ColorRect.new()
	cover.color = Color("#0b1114f2")
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.name = "PretendAd"
	_screen.add_child(cover)
	var text := kit.label("Test ad. Nothing is shown or sent.",22,INK,true)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover.add_child(text)
	await get_tree().create_timer(ExtraCoins.PRETEND_SECONDS).timeout
	if not is_instance_valid(cover): return
	cover.queue_free()
	_send("extra_done",{"place":place})

## Only where a provider exists: players see neither this page nor a way to it.
func _extra_coins(body: BoxContainer) -> void:
	if not bool(_data.get("extra",false)): return
	body.add_child(kit.label("Every truck can be earned by driving. This is only a shortcut.",16,MUTED,true))
	var rows := kit.scroll(body,10)
	var gift := int(_data.get("garage_gift",0))
	var line := kit.box(rows,false,10)
	var text := kit.label("Watch an ad",19,INK,true)
	kit.grow(text); line.add_child(text)
	var watch := kit.button("+%d" % ExtraCoins.worth("garage") if gift > 0 else "After the next delivery",_watch.bind("garage"),true,Vector2(230,TOUCH))
	watch.disabled = gift <= 0
	line.add_child(watch)
	for pack: Dictionary in _data.get("packs",[]):
		var row := kit.box(rows,false,10)
		var name_of := kit.label("%s\n%s" % [Kit.t(str(pack.name)),Kit.t("%d coins" % int(pack.coins))],19,INK,true)
		kit.grow(name_of); row.add_child(name_of)
		row.add_child(kit.button("Test purchase",_watch.bind(str(pack.id)),false,Vector2(230,TOUCH)))

func extra_paid(amount: int, _coins_now: int) -> void:
	if is_instance_valid(_extra_button): _extra_button.disabled = true
	show_feedback("%s +%d" % [Kit.t("Extra coins"),amount])

func show_completion(data: Dictionary) -> void:
	_clear(data,"completion",true)
	var stack := _overlay_card(900,508)
	var good := bool(data.get("success",data.get("ok",true)))
	var head := kit.box(stack,false,10)
	var title := kit.label("DELIVERED" if good else "DELIVERY FAILED",28,GREEN if good else RED)
	kit.grow(title)
	head.add_child(title)
	_chips(head)
	var line := str(data.get("agent_dialogue","")) if good else str(data.get("reason",""))
	stack.add_child(kit.label(str(data.get("contract_name",data.get("contract","Delivery")))+("" if line.is_empty() else "\n"+line),15,MUTED if good else RED,true))
	var metrics := kit.box(stack,false,10)
	_metric(metrics,"Coins","+%d" % int(data.get("reward",data.get("last_reward",0))),AMBER if good else MUTED)
	_metric(metrics,"Experience","+%d XP" % int(data.get("xp_earned",0)),GREEN if good else MUTED)
	_metric(metrics,"Distance",_km(float(data.get("distance",data.get("distance_m",0.0)))))
	if int(data.get("extra",0)) > 0:
		_extra_button = kit.button("%s\n+%d" % [Kit.t("Watch an ad"),int(data.extra)],_watch.bind("delivery"),false,Vector2(170,TOUCH))
		metrics.add_child(_extra_button)
	var rows := kit.scroll(stack,6)
	_main_scroll = rows.get_parent()
	var columns := kit.box(rows,false,10)
	var pay := kit.box(_grown_panel(columns),true,4)
	var trip := kit.box(_grown_panel(columns),true,4)
	var sums: Variant = data.get("breakdown",{})
	pay.add_child(kit.label("Pay",17,INK))
	var manifest: Variant = _entry(sums,["manifest"],{})
	var has_items: bool = manifest is Dictionary and int(manifest.get("original",0)) > 0
	if has_items:
		# A bill the player can add up: every line below sums to the coins above.
		_stat_line(pay,"Transport fee",str(int(_entry(sums,["transport_fee"],0))))
		_stat_line(pay,"Good items · %d" % int(manifest.good),"+%d" % int(_entry(sums,["good_paid"],0)),GREEN)
		if int(manifest.partial) > 0: _stat_line(pay,"Damaged items, part pay · %d" % int(manifest.partial),"+%d" % int(_entry(sums,["partial_paid"],0)),AMBER)
		if int(manifest.ruined)+int(manifest.lost) > 0: _stat_line(pay,"Ruined or lost, no pay · %d" % (int(manifest.ruined)+int(manifest.lost)),"0",RED)
		var truck_cut := int(_entry(sums,["vehicle_deduction"],0))
		if truck_cut > 0: _stat_line(pay,"Truck damage","−%d" % truck_cut,RED)
	else:
		_stat_line(pay,"Job pay",str(int(data.get("base_reward",_entry(sums,["base_reward"],0)))))
		_stat_line(pay,"Penalty","−%d" % int(data.get("penalties",_entry(sums,["penalties"],0))),RED)
	_stat_line(pay,"Bonus","+%d" % int(data.get("bonus",_entry(sums,["bonus"],0))),GREEN)
	var hire := int(_entry(sums,["container_fee"],0))
	if hire > 0: _stat_line(pay,"Container hire","−%d" % hire,RED)
	var late := int(_entry(sums,["late_deduction"],0))
	if late > 0: _stat_line(pay,"Late","−%d" % late,RED)
	var extra := int(_entry(sums,["multiplier_adjustment"],0))
	if extra != 0: _stat_line(pay,"Difficulty","%+d" % extra,AMBER)
	if has_items: _stat_line(pay,"Total","%d" % int(_entry(sums,["total"],0)),AMBER)
	if int(data.get("help_paid",0)) > 0: _stat_line(pay,"Roadside help, rest","−%d" % int(data.help_paid),RED)
	trip.add_child(kit.label("Trip",17,INK))
	_stat_line(trip,"Time",_duration(float(data.get("elapsed",data.get("time",0.0)))))
	_stat_line(trip,"Fuel used","%.1f%%" % float(data.get("fuel_used",data.get("fuel_consumed",100.0-float(data.get("fuel",100.0))))))
	_stat_line(trip,"Cargo condition","%.1f%%" % float(data.get("cargo_condition",100.0)),GREEN)
	_stat_line(trip,"Truck health","%.1f%%" % (100.0-float(data.get("damage",0.0))))
	_stat_line(trip,"Driving score","%d%%" % int(data.get("driving_performance",_entry(sums,["driving_performance"],0))),AMBER)
	if has_items:
		_stat_line(trip,"Items loaded / delivered","%d / %d" % [manifest.original,int(manifest.good)+int(manifest.partial)+int(manifest.ruined)])
		_stat_line(trip,"Good / damaged","%d / %d" % [manifest.good,manifest.partial],GREEN)
		_stat_line(trip,"Ruined / lost","%d / %d" % [manifest.ruined,manifest.lost],RED if int(manifest.ruined)+int(manifest.lost) > 0 else INK)
		_stat_line(trip,"Picked up again",str(manifest.recovered))
		if int(manifest.get("rain_damaged",0)) > 0: _stat_line(trip,"Damaged by rain",str(manifest.rain_damaged),RED)
	var worn: Array[String] = Parts.due(data.get("component_wear",{}))
	if not worn.is_empty():
		_stat_line(trip,"Service due"," · ".join(worn.slice(0,3).map(func(key: String) -> String: return Parts.part_name(key))),AMBER)
	_xp_progress(stack,data)
	var buttons := kit.box(stack,false,10)
	for item: Array in [["Next job","next_contract"],["Garage","garage"],["Main menu","main_menu"]]:
		var node := kit.button(str(item[0]),_send.bind(str(item[1]),{}),item[1] == "next_contract",Vector2(0,68))
		kit.grow(node)
		buttons.add_child(node)
		if item[1] == "next_contract": _primary = node
	_feedback_bar(stack)
