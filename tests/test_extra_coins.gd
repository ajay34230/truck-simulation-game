extends SceneTree
## Extra coins and test money: they work in the tester's build, never while driving, and a public
## build has neither. The player's own career is never touched by test money.
const Tools = preload("res://scripts/test_tools.gd")
const Extra = preload("res://scripts/extra_coins.gd")
const EconomyScript = preload("res://scripts/economy.gd")
const Help = preload("res://tests/dock_help.gd")
var fails: int = 0
var main
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func buttons(node: Node) -> Array: return node.find_children("*","Button",true,false).map(func(b: Node) -> String: return b.text)
func _run() -> void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	for i in 3: main.journeys.delete_slot(i)
	main.economy.reset_career(); var own: int = main.economy.coins
	check(Tools.on() and Extra.available(),"the tester's build has both")
	main._settings_request("test_money",{"on":true}); check(main.economy.coins==Tools.MONEY and main.economy.save_path!=EconomyScript.SAVE_PATH,"test money: %d coins in a career of its own"%main.economy.coins)
	main.economy.buy(3); main.economy.buy(7); check(main.economy.owned[7],"everything can be bought")
	main.economy.selected_truck = 0; main._start_contract({"index":0}); main._return_to_menu(); check(main.journeys.has_valid(0) and FileAccess.file_exists("user://mountain_journey_slot_test_1.json"),"its trips have their own places")
	main._settings_request("test_money",{"on":false})
	check(main.economy.coins==own and not main.economy.owned[7] and not main.journeys.has_valid(0),"switched off: %d coins, one truck, no test trip"%main.economy.coins)
	var file := EconomyScript.new(); file.load_progress(); check(file.coins==own and not file.owned[3],"and the career's file never saw it")
	main._start_contract({"index":0}); main._settings_request("test_money",{"on":true}); check(not main.test_money,"not in the middle of a trip")
	Help.pick_up(main); var coins: int = main.economy.coins
	for place: String in ["garage","delivery","fuel","coins_big"]: main._menu_request("extra_done",{"place":place})
	check(main.economy.coins==coins,"no extra coins while driving")
	main.truck.fuel = 0.0; main.truck.speed_mps = 0.0; main._ask_for_help(); main._menu_request("extra_done",{"place":"fuel"})
	check(main.economy.coins==coins and main.truck.fuel>20.0 and not main.paused,"out of fuel: an advert brings free help")
	main.truck.fuel = 40.0; main.truck.reset_at(main.destination); main.truck.speed_mps = 0.0; Help.hand_over(main); coins = main.economy.coins; var gift: int = main._delivery_gift
	check(main.delivery_phase=="complete" and gift==Extra.worth("delivery",main.last_reward) and gift>0,"after a delivery an advert is worth %d"%gift)
	main._menu_request("extra_done",{"place":"delivery"}); main._menu_request("extra_done",{"place":"delivery"}); check(main.economy.coins==coins+gift,"paid once"); coins += gift
	main._return_to_menu("garage"); main._menu_request("extra_done",{"place":"garage"}); main._menu_request("extra_done",{"place":"garage"}); check(main.economy.coins==coins+Extra.IN_GARAGE,"the garage advert too, until the next delivery")
	main.front._go("extra_coins"); check(buttons(main.front).has("Test purchase"),"the coin packs can be tried")
	# Fuel stays in the tank and costs coins.
	check(absf(float(main.economy.truck_fuel[0])-40.0)<2.0,"the tank keeps its level after the trip: %.0f%%"%main.economy.truck_fuel[0])
	coins = main.economy.coins; var price: int = main.economy.fuel_price(0,main.economy.truck_fuel[0]); main._menu_request("fill_tank",{"index":0}); check(main.economy.coins==coins-price and main.economy.truck_fuel[0]==100.0 and price>0,"filling up costs %d"%price)
	main._start_quick({"region":0,"truck":0}); var pump: Dictionary = main.world.map.places_of("pump")[0]
	main.truck.set_road(int(pump.road)); main.truck.reset_at(float(pump.s)); main.truck.fuel = 20.0; check(main._at_pump(),"a pump is found on the road"); main._action(); main._step_pump(5.0); check(main.truck.fuel==100.0,"and fills the tank")
	main._return_to_menu()
	# A packed test app starts with the test money on; the tester's own choice is kept afterwards.
	var flag: String = ProjectSettings.globalize_path(Tools.FLAG_PATH)
	if FileAccess.file_exists(flag): DirAccess.remove_absolute(flag)
	check(not Tools.money_wanted(),"on a computer the test money starts off")
	Tools.packed = true; check(Tools.money_wanted(),"in a packed test app it starts on")
	Tools.want_money(false); check(not Tools.money_wanted(),"switched off it stays off")
	DirAccess.remove_absolute(flag); Tools.pretend_public = true; check(not Tools.money_wanted(),"a packed public app never has it"); Tools.packed = false
	# The same game as a public build.
	check(not Tools.on() and not Extra.available() and not Tools.money_wanted(),"a public build has neither")
	main._settings_request("test_money",{"on":true}); check(not main.test_money and main.economy.coins<Tools.MONEY,"the switch does nothing there")
	coins = main.economy.coins; main._garage_gift = true
	for place: String in ["garage","delivery","fuel","coins_big"]: main._menu_request("extra_done",{"place":place})
	check(main.economy.coins==coins,"and no request brings coins")
	var seen: Array = []
	main._open_page("garage"); seen.append_array(buttons(main.front)); main._open_settings("info"); seen.append_array(buttons(main.settings_ui)); main.settings_ui.hide_settings(); main.is_settings_open = false
	main._start_contract({"index":0}); Help.pick_up(main); main.truck.reset_at(main.destination); main.truck.speed_mps = 0.0; Help.hand_over(main); seen.append_array(buttons(main.front))
	check(seen.size()>20 and not seen.any(func(t: String) -> bool: return t.contains("Extra") or t.contains("ad") and t.contains("Watch") or t.contains("est money")),"no button speaks of it")
	var words: String = ""
	for f: String in ["extra_coins","test_tools","main","front_menu","economy"]: words += FileAccess.get_file_as_string("res://scripts/%s.gd"%f)
	check(not words.contains("HTTPRequest") and not words.contains("HTTPClient") and not words.contains("AdMob") and not words.contains("Billing"),"there is no network, advert or shop program in it")
	Tools.pretend_public = false; print("%d failed"%fails); quit(1 if fails>0 else 0)
