extends SceneTree
## G08: no way to earn or save money except by driving, and saves that can be trusted.
const M=preload("res://scenes/main.tscn")
const Help=preload("res://tests/dock_help.gd")
var failures:=0
var main
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func _begin(index:int=1)->void:
	main._menu_request("start_contract",{"index":index});await process_frame;main.set_physics_process(false)
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	main=M.instantiate();root.add_child(main);for i in 4: await process_frame
	main.set_physics_process(false);var e=main.economy;e.reset_career()
	for i in 3: main.journeys.delete_slot(i)
	_market(e);await _trips(e);await _codes(e)
	for i in 3: main.journeys.delete_slot(i)
	e.reset_career();print("money_and_saves failures=%d"%failures);quit(1 if failures else 0)
func _market(e)->void:
	e.coins=20000
	check(e.buy(1),"a truck can be bought")
	var fresh:int=e.resale_price(1);var price:int=int(e.TRUCKS[1].price)
	check(fresh<price,"selling pays less than buying")
	var worn:={}
	for key in main.truck.WEAR_COMPONENTS: worn[key]=100.0
	e.record_component_wear(1,worn)
	var fix:int=e.repair_price(1);var swap:int=price-e.resale_price(1)
	check(e.resale_price(1)<fresh and e.resale_price(1)>0,"a worn truck sells for less (%d, new %d)"%[e.resale_price(1),fresh])
	check(swap>=fix,"selling and buying again is never cheaper than repairing (%d against %d)"%[swap,fix])
	e.record_condition(1,100.0);check(price-e.resale_price(1)>=e.repair_price(1) or e.resale_price(1)==roundi(price*0.05),"the same with a wreck")
	var before:int=e.coins;e.sell(1);var gained:int=e.coins-before
	check(gained<fresh and not e.sell(1) and e.coins==before+gained,"a truck is sold once")
	e.coins=10;check(not e.buy(2) and e.coins==10 and not e.owned[2],"no truck without the money")
	check(not e.upgrade_component(0,"engine") and e.coins==10,"no part without the money")
	check(not e.upgrade_component(0,"wings") and not e.buy(-1) and not e.buy(9) and not e.sell(0),"nonsense is refused")
	e.coins=e.MAX_COINS-5;e.owned[1]=true;e.sell(1);check(e.coins==e.MAX_COINS,"the purse has an upper limit")
	e.coins=5000
	for i in 40: e.upgrade_component(0,"engine")
	check(e.component_level(0,"engine")==e.MAX_LEVEL and e.coins>=0,"parts stop at the top level, coins never go below zero")
func _trips(e)->void:
	e.reset_career();e.coins=30000;e.buy(1);e.buy(2);e.selected_truck=0
	await _begin(0)
	check(main.delivery_phase=="pickup","a trip starts")
	# Nothing in the garage or the job list may change a trip that is running.
	var coins:int=e.coins
	for item in [["start_contract",{"index":3}],["select_contract",{"index":3}],["buy_truck",{"index":2}],["sell_truck",{"index":2}],["repair_truck",{"index":0}],["upgrade_component",{"index":0,"component":"engine"}],["select_truck",{"index":2}],["quick_start",{"truck":2}]]: main._menu_request(item[0],item[1])
	check(e.selected_contract==0 and e.selected_truck==0 and e.coins==coins and main.delivery_phase=="pickup","jobs and garage are closed during a trip")
	# Crash, save, leave, delete the trip: the dent stays.
	Help.pick_up(main);main.truck.damage=40.0;main.truck.component_wear["brakes"]=55.0
	main._menu_request("main_menu",{});await process_frame
	check(main.delivery_phase=="menu" and main._truck_has_saved_journey(0),"the trip is saved")
	main._settings_request("delete_journey",{"slot":main.journey_slot})
	check(is_equal_approx(float(e.truck_damage[0]),40.0) and float(e.truck_wear[0].get("brakes",0))>=55.0,"deleting a saved trip does not repair the truck")
	e.repair(0)
	# The same when a new trip replaces the oldest one.
	for i in 3:
		await _begin(0);Help.pick_up(main);main.truck.damage=20.0+i;main._menu_request("main_menu",{});await process_frame
	e.truck_damage[0]=0.0
	main._menu_request("start_contract",{"index":0,"replace_oldest":true});await process_frame;main.set_physics_process(false)
	check(float(e.truck_damage[0])>=19.9,"replacing the oldest trip does not repair the truck")
	main._menu_request("abandon",{});await process_frame
	for i in 3: main.journeys.delete_slot(i)
	e.truck_damage.fill(0.0)
func _codes(e)->void:
	await _begin(0);Help.pick_up(main);main.truck.damage=0.0
	var id:String=main.journey_id;main._save_journey(0,false,true)
	var code:String=main.journeys.trip_code(0);check(not code.is_empty(),"a trip has a code")
	main.journeys.export_slot(0)
	var first:Dictionary=e.complete_detailed(0,100.0,0.0,50.0,900.0,1.0,float(e.CONTRACTS[0].distance),id)
	var coins:int=e.coins
	check(bool(first.ok) and coins>0,"the trip is paid")
	check(not bool(e.complete_detailed(0,100.0,0.0,50.0,900.0,1.0,float(e.CONTRACTS[0].distance),id).ok) and e.coins==coins,"but only once")
	main.journeys.import_slot(0);main.journeys.load_trip_code(code,1)
	main._return_to_menu();main._load_journey(0);check(main.delivery_phase=="menu","a backup of a paid trip can't be driven again")
	main._load_journey(1);check(main.delivery_phase=="menu","nor its code")
	check(main.journeys.load_trip_code(code.left(code.length()-6)+"AAAAAA",2)!=OK and main.journeys.load_trip_code("hello",2)!=OK and not main.journeys.has_valid(2),"a changed code is refused")
	# A damaged file must not take the other trips or the career with it.
	var f:=FileAccess.open(main.journeys.slot_path(1),FileAccess.WRITE);f.store_string("{broken");f.close()
	check(main.journeys.load_snapshot(1).is_empty() and main.journeys.slot_info().size()==3,"a broken save is seen as broken")
	check(not bool(e.complete_detailed(0,100.0,0.0,50.0,900.0,1.0,100.0,"").ok),"half the road earns nothing")
	check(not bool(e.complete_detailed(0,100.0,0.0,50.0,900.0,1.0,NAN,"").ok) and int(e.reward_breakdown(0,NAN,NAN,NAN,NAN,99.0).total)<=int(float(e.CONTRACTS[0].reward)*1.5*1.2),"wrong numbers can't raise the pay")
	e.save_progress();var other=load("res://scripts/economy.gd").new();other.load_progress()
	check(other.coins==e.coins and other.has_completed_journey(id),"the career is read back the same")
