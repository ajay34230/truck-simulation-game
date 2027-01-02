class_name ServicePage
extends RefCounted
## The work list inside a service centre and the strip shown while the work is done. Drawn with the
## menu kit of front_menu.gd; every press goes to service_centre.gd.
const Kit = preload("res://scripts/menu_kit.gd")
const Parts = preload("res://scripts/part_service.gd")
const TABS: Array = [["repair","Repair"],["upgrade","Upgrade"],["paint","Paint"],["style","Style"]]
static var tab: String = "repair"

static func show(menu: Node, data: Dictionary) -> void:
	var kit: Kit = menu.kit; var send: Callable = menu._send; var at: Dictionary = data.service; var i: int = at.truck; var specs: Dictionary = menu._truck(i)
	menu._clear(data,"service",true)
	var head: BoxContainer = kit.box(menu._screen,false,10); kit.place(head,0,0,1,0,16,12,-16,76)
	head.add_child(kit.label("Service centre",24)); (head.get_child(0) as Label).add_theme_color_override("font_outline_color",Kit.BG); (head.get_child(0) as Label).add_theme_constant_override("outline_size",8)
	var space := Control.new(); kit.grow(space); head.add_child(space); menu._chips(head)
	var side: PanelContainer = kit.panel(menu._screen,Color("#1a2328f5"),12); kit.place(side,1,0,1,1,-416,86,-16,-116)
	var work: BoxContainer = kit.box(side,true,8)
	var strip: BoxContainer = kit.tabs(work,TABS,tab,func(id: String): tab = id; show(menu,menu._data))
	for t: Button in strip.get_children(): t.custom_minimum_size = Vector2(80,Kit.TOUCH); t.add_theme_font_size_override("font_size",kit.scaled(15)); kit.grow(t)
	var rows: BoxContainer = kit.scroll(work,8)
	match tab:
		"upgrade": _upgrades(kit,send,rows,at,specs)
		"paint": _paint(kit,send,rows,at,specs)
		"style": _style(kit,send,rows,at,specs)
		_: _repairs(kit,send,rows,at)
	menu._remember_scroll(rows)
	var foot: BoxContainer = kit.box(menu._screen,false,10); kit.place(foot,0,1,1,1,16,-104,-16,-16)
	var leave: Button = kit.button("Drive out",send.bind("service_leave",{}),false,Vector2(170,84)); foot.add_child(leave)
	var gap := Control.new(); kit.grow(gap); foot.add_child(gap)
	var price: int = at.price
	var go: Button = kit.button("Pick some work" if bool(at.empty) else (Kit.t("Start work")+(" · %d" % price if price > 0 else "")),send.bind("service_start",{}),true,Vector2(400,84))
	go.disabled = bool(at.empty) or price > int(at.coins); go.set_meta("service","start"); foot.add_child(go)
	menu._primary = go if not go.disabled else leave
	var bar: BoxContainer = kit.box(menu._screen,true,0); kit.place(bar,0.5,0,0.5,0,-230,80,190,130); menu._feedback_bar(bar)

static func _row(kit: Kit, rows: BoxContainer, title: String, note: String, color: Color) -> BoxContainer:
	var line: BoxContainer = kit.box(rows,false,8); var info: BoxContainer = kit.box(line,true,0); info.alignment = BoxContainer.ALIGNMENT_CENTER; kit.grow(info)
	info.add_child(kit.label(title,16,Kit.INK,true)); if not note.is_empty(): info.add_child(kit.label(note,13,color,true))
	return line

static func _tick(kit: Kit, line: BoxContainer, text: String, on: bool, off: bool, press: Callable, tag: String) -> void:
	var b: Button = kit.button((Kit.t("Chosen") if on else text),press,on,Vector2(138,Kit.TOUCH)); b.disabled = off; b.set_meta("service",tag); line.add_child(b)

static func _repairs(kit: Kit, send: Callable, rows: BoxContainer, at: Dictionary) -> void:
	var state: Dictionary = at.state; var order: Dictionary = at.order; var i: int = at.truck
	var keys: Array = state.wear.keys().filter(func(k: Variant) -> bool: return float(state.wear[k]) > 0.01)
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(state.wear[a]) > float(state.wear[b]))
	var hurt: bool = float(state.damage) > 0.01
	var muddy: bool = float(state.get("dirt",0.0)) > ServiceOrders.MUD
	if not hurt and not muddy and keys.is_empty(): rows.add_child(kit.label("Everything is fine",18,Kit.GREEN)); return
	var whole: bool = (bool(order.body) or not hurt) and (bool(order.get("wash",false)) or not muddy) and (order.parts as Array).size() == keys.size()
	var all: Button = kit.button("Everything chosen" if whole else (Kit.t("Repair everything")+(" · %d" % int(at.all) if int(at.all) > 0 else "")),send.bind("service_all",{}),not whole); all.set_meta("service","all"); rows.add_child(all)
	if muddy:
		var line: BoxContainer = _row(kit,rows,"Wash","Water and foam all round",Kit.MUTED)
		_tick(kit,line,_price(ServiceOrders.wash_price(i,state)),bool(order.get("wash",false)),false,send.bind("service_toggle",{"list":"wash"}),"wash")
	if hurt:
		var line: BoxContainer = _row(kit,rows,"Body","%.0f%%" % (100.0-float(state.damage)),Kit.GREEN if float(state.damage) < 30.0 else Kit.RED)
		_tick(kit,line,_price(ServiceOrders.body_price(i,state)),bool(order.body),false,send.bind("service_toggle",{"list":"body"}),"body")
	for key: String in keys:
		var need: String = Parts.state(float(state.wear[key])); var good: float = 100.0-float(state.wear[key])
		var line: BoxContainer = _row(kit,rows,Parts.part_name(key),"%.0f%%" % good if need == "good" else ("%.0f%% · Service due" % good if need == "service" else "%.0f%% · Worn out" % good),{"good":Kit.GREEN,"service":Kit.AMBER,"replace":Kit.RED}[need])
		_tick(kit,line,_price(ServiceOrders.part_price(i,state,key)),(order.parts as Array).has(key),false,send.bind("service_toggle",{"list":"parts","key":key}),"part/"+key)

static func _price(coins: int) -> String: return Kit.t("Free") if coins <= 0 else "%d coins" % coins

static func _upgrades(kit: Kit, send: Callable, rows: BoxContainer, at: Dictionary, specs: Dictionary) -> void:
	for c: String in MountainEconomy.COMPONENTS:
		var level: int = int(specs.component_levels[c]); var chosen: bool = (at.order.levels as Array).has(c); var price: int = int(specs.component_prices[c])
		var line: BoxContainer = _row(kit,rows,str(MountainEconomy.COMPONENT_NAMES[c]),"%s %d/5 · %s" % [Kit.t("Level"),level,Kit.t(Parts.note(c,mini(5,level+1)))] if level < 5 else Kit.t(Parts.note(c,level)),Kit.AMBER if chosen else Kit.MUTED)
		_tick(kit,line,"MAX" if level >= 5 else "%d coins" % price,chosen,level >= 5,send.bind("service_toggle",{"list":"levels","key":c}),"level/"+c)

static func _paint(kit: Kit, send: Callable, rows: BoxContainer, at: Dictionary, specs: Dictionary) -> void:
	var grid := GridContainer.new(); grid.columns = 3; grid.add_theme_constant_override("h_separation",8); grid.add_theme_constant_override("v_separation",8); rows.add_child(grid)
	var now: String = str(at.order.color) if not str(at.order.color).is_empty() else str(specs.color)
	for i in MountainEconomy.COLORS.size():
		var hex: String = MountainEconomy.COLORS[i]; var b: Button = kit.button(["Amber","Blue","Clay","Pine","Glacier","Graphite","Rose","Ochre","Slate"][i],send.bind("service_toggle",{"list":"color","key":hex}),false,Vector2(0,80)); kit.grow(b); b.set_meta("service","color/"+hex)
		var face := StyleBoxFlat.new(); face.bg_color = Color(hex); face.set_corner_radius_all(10); face.set_border_width_all(4 if hex == now else 0); face.border_color = Kit.INK
		for s: String in ["normal","hover","disabled"]: b.add_theme_stylebox_override(s,face)
		var ink: Color = Kit.BG if Color(hex).get_luminance() > 0.35 else Kit.INK
		for s: String in ["font_color","font_hover_color","font_focus_color","font_disabled_color"]: b.add_theme_color_override(s,ink)
		grid.add_child(b)
	_looks(kit,send,rows,at,specs,["finish","stripe","art"].filter(func(p: String) -> bool: return Fleet.extras_for(str(specs.get("body","open"))).has(p)))

static func _style(kit: Kit, send: Callable, rows: BoxContainer, at: Dictionary, specs: Dictionary) -> void:
	_looks(kit,send,rows,at,specs,Fleet.EXTRAS.keys().filter(func(p: String) -> bool: return not p in ["stripe","art","finish"]))

static func _looks(kit: Kit, send: Callable, rows: BoxContainer, at: Dictionary, specs: Dictionary, parts: Array) -> void:
	for part: String in parts:
		rows.add_child(kit.label(str(Fleet.EXTRAS[part].name),18,Kit.AMBER))
		var now: String = str(specs.extras.get(part,"plain")); var want: String = str(at.order.looks.get(part,now))
		for one: Array in Fleet.EXTRAS[part].list:
			var id: String = str(one[0]); var have: bool = int(one[2]) == 0 or specs.extras_owned.has(part+"/"+id)
			var line: BoxContainer = _row(kit,rows,str(one[1]),"",Kit.MUTED)
			_tick(kit,line,"In use" if id == now else ("Use" if have else "%d coins" % int(one[2])),want == id and id != now,want == id and id == now,send.bind("service_toggle",{"list":"looks","key":part,"id":id}),"look/%s/%s" % [part,id])

## While the mechanics work: what they do now, and a button for those who don't want to watch.
static func show_work(menu: Node, data: Dictionary) -> void:
	var kit: Kit = menu.kit; menu._clear(data,"service_work",true)
	var foot: BoxContainer = kit.box(menu._screen,false,10); kit.place(foot,0,1,1,1,16,-104,-16,-16)
	var note: PanelContainer = kit.panel(foot,Color("#1a2328e8"),14); kit.grow(note)
	var jobs: Array = data.service_jobs; var most: int = 7
	var names: Array = jobs.slice(0,most).map(func(j: Array) -> String: return Kit.t(str(j[0]))+(" %s %d" % [Kit.t("Level"),int(j[3])] if j.size() > 3 else ""))
	if jobs.size() > most: names.append("+%d" % (jobs.size()-most))
	var words: BoxContainer = kit.box(note,true,2); words.add_child(kit.label("The mechanics are at work.",20)); words.add_child(kit.label(" · ".join(names),14,Kit.MUTED,true))
	var go: Button = kit.button("Skip",menu._send.bind("service_skip",{}),true,Vector2(200,84)); go.set_meta("service","skip"); foot.add_child(go); menu._primary = go
