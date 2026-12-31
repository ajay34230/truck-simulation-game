extends SceneTree
## Group D: pickup zone, load plan, loading, tying down, inspection, unloading, one payment.
const Dock=preload("res://scripts/dock.gd")
const Help=preload("res://tests/dock_help.gd")
const Game=preload("res://scenes/main.tscn")
var failures:int=0
var main
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func fresh(job:int=0)->void:
	main._return_to_menu();for i in 3:main.journeys.delete_slot(i)
	main.economy.own(3);main.economy.selected_truck=2 if job in [2,3] else 0;main.economy.selected_contract=job
	main._start_contract({"index":job});main.truck.reset_at(0.0)
func button()->Node:return main.ui._hud["action"]
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	# Rules without a scene.
	check(Dock.blocked(4.0,0.0,0.5,0.1,0.05,0,false)=="","stopped inside the zone is accepted")
	check(Dock.blocked(4.0,0.0,0.5,0.1,PI-0.05,0,false)=="","backing in is accepted too")
	var why:Array=[Dock.blocked(30.0,0.0,0,0,0,0,false),Dock.blocked(4.0,0.0,0,3.0,0,0,false),Dock.blocked(4.0,0.0,2.6,0,0,0,false),Dock.blocked(4.0,0.0,0,0,1.2,0,false),Dock.blocked(4.0,0.0,0,0,0,1,false),Dock.blocked(4.0,0.0,0,0,0,0,true)]
	check(why==["away","moving","side","crooked","away","rolled"],"off the zone, moving, beside it, across it, on a bypass, on its side: "+str(why))
	var d:=Dock.new();d.begin("load",80,2000.0)
	var last:int=0;var smooth:bool=true;var ticks:int=0
	while d.busy() and ticks<2000:
		d.step(1.0/30.0);smooth=smooth and d.moved()>=last and d.moved()<=80;last=d.moved();ticks+=1
	check(last==80 and smooth and ticks>120 and ticks<450,"80 items come aboard one after another in %.1f s"%(ticks/30.0))
	d.begin("load",80,2000.0);d.step(2.0);d.cancel();check(not d.busy() and d.moved()==0,"stopping halfway leaves nothing half loaded")
	var quick:=Dock.seconds("load",4,100.0);var long:=Dock.seconds("load",200,5000.0)
	check(quick>=4.0 and long>quick and long<=14.0,"small load %.0f s, big load %.0f s"%[quick,long])
	main=Game.instantiate();root.add_child(main);await process_frame
	main.set_physics_process(false);main.set_process(false);main.economy.reset_career()
	main._apply_settings(main.settings.default_values())
	# D01 where and how the truck may stand.
	fresh();main.truck.speed_mps=4.0;main._action()
	check(main.delivery_phase=="pickup" and not main.paused and main.message.contains("Stop"),"a moving truck is not loaded: "+main.message)
	main.truck.speed_mps=0.0;main.truck.reset_at(60.0);main._action();check(main.menu_page!="load_plan" and main.truck.cargo_kg==0.0,"outside the zone nothing happens: "+main.message)
	main.truck.reset_at(2.0);main.truck.lateral_m=2.6;main._action();check(not main.paused,"beside the zone: "+main.message)
	# D02 the plan before loading.
	fresh();main._update_dashboard();check(button().visible,"the button shows in the zone");main._action()
	var plan:Dictionary=main._load_plan()
	check(main.paused and main.menu_page=="load_plan" and main.truck.cargo_kg==0.0,"the plan opens first, nothing is loaded yet")
	check(plan.items==14 and plan.kg==350 and plan.gross==2150 and plan.capacity>=600,"plan: %d items, %d kg, truck will weigh %d kg"%[plan.items,plan.kg,plan.gross])
	main._go_back();check(not main.paused and main.delivery_phase=="pickup" and main.truck.cargo_kg==0.0,"Not now goes back to the truck, still empty")
	fresh(3);plan=main._load_plan();check(plan.weak_bridges>0,"a heavy load says %d bridges are too weak for it"%plan.weak_bridges)
	# Loading: weight grows, stops when the truck moves, saves nothing half done.
	fresh();main._action();main._menu_request("start_loading",{});check(not main.paused and main.dock.busy(),"START LOADING begins")
	main._menu_request("start_loading",{});var seen:Array=[]
	for i in 12:main._step_dock(0.25);seen.append(main.truck.cargo_kg)
	check(seen[0]<seen[-1] and seen[-1]<350.0,"weight grows while loading: %d to %d kg"%[seen[0],seen[-1]])
	check(main._save_journey(main.journey_slot,false),"saving while loading works");var slot:int=main.journey_slot;main._load_journey(slot)
	check(main.delivery_phase=="pickup" and main.truck.cargo_kg==0.0 and not main.dock.busy(),"a trip saved while loading comes back empty, ready to load")
	main._action();main._menu_request("start_loading",{});main._step_dock(1.0);main.truck.speed_mps=3.0;main._step_dock(0.1)
	check(not main.dock.busy() and main.truck.cargo_kg==0.0 and main.delivery_phase=="pickup","driving off stops loading, the goods stay at the depot")
	# D05 tie down and leave.
	fresh();Help.pick_up(main,false)
	check(main.delivery_phase=="drive" and main.truck.cargo_kg==350.0 and main.cargo_manifest.remaining()==14 and main.cargo_manifest.tension<0.5,"all 14 aboard, not tied down yet")
	main._update_dashboard();check(button().visible and button().text=="TIE DOWN","TIE DOWN is offered")
	main._action();for i in 40:main._step_cargo_work(0.25)
	check(main.cargo_manifest.tension>0.99 and main.cargo_manifest.tightened==0,"tied down once, ready to leave")
	main.run_rules.cargo_damage=false;fresh();main.run_rules.cargo_damage=false;Help.pick_up(main,false);check(main.cargo_manifest.tension==1.0,"with cargo damage off nobody has to tie down")
	# D06 to D08 perfect, damaged, missing.
	var paid:Array=[]
	for case in ["perfect","damaged","missing"]:
		fresh();Help.pick_up(main)
		if case=="damaged":main.cargo_manifest.good-=4;main.cargo_manifest.partial+=4
		if case=="missing":main.cargo_manifest.lose_items(5,300.0,0);main.truck.set_cargo(main.cargo_manifest.loaded_mass())
		main.truck.cargo_condition=main.cargo_manifest.quality();main.truck.reset_at(main.destination);main.elapsed=5000.0
		var coins:int=main.economy.coins;var xp:int=main.economy.xp;main._action();main._action()
		check(main.dock.kind=="inspect" and main.economy.coins==coins,case+": the receiver checks first, nothing is paid yet")
		main._step_dock(3.0);var said:String=main.message
		check(main.dock.kind=="unload" and said.contains(str(main.cargo_manifest.good)),case+": "+said)
		main._save_journey(main.journey_slot,false);var held:Dictionary=main.journeys.load_snapshot(main.journey_slot)
		main._step_dock(2.0);check(main.truck.cargo_kg<main.cargo_manifest.loaded_mass(),case+": the truck gets lighter")
		check(not held.is_empty() and is_equal_approx(float(held.cargo_kg),main.cargo_manifest.loaded_mass()),case+": a save during unloading keeps the whole load")
		Help.wait(main);var got:int=main.economy.coins-coins;paid.append(got)
		check(main.delivery_phase=="complete" and got==main.last_reward and main.economy.xp>xp and str(main.last_completion.agent_dialogue)!="",case+": paid %d coins, \"%s\""%[got,main.last_completion.get("agent_dialogue","")])
		main._step_dock(5.0);main.dock.begin("unload",5,100.0);main._step_dock(20.0);check(main.economy.coins==coins+got,case+": paid once")
	check(paid[0]>paid[1] and paid[1]>paid[2],"perfect, damaged, missing pay %s"%str(paid))
	# Driving off during unloading.
	fresh();Help.pick_up(main);main.truck.reset_at(main.destination);var before:int=main.economy.coins
	main._action();main._step_dock(3.0);main._step_dock(2.0);main.truck.speed_mps=2.0;main._step_dock(0.1)
	check(main.delivery_phase=="drive" and is_equal_approx(main.truck.cargo_kg,main.cargo_manifest.loaded_mass()) and main.economy.coins==before,"driving off stops unloading: the load is back aboard, no pay")
	main.truck.speed_mps=0.0;main.truck.reset_at(main.destination);Help.hand_over(main);check(main.delivery_phase=="complete" and main.economy.coins>before,"stopping again finishes it")
	fresh();main._action();main._menu_request("start_loading",{});main._recover();check(not main.dock.busy() and main.truck.cargo_kg==0.0,"Recover ends dock work")
	fresh();Help.pick_up(main,false);main.truck.reset_at(main.destination);Help.hand_over(main)
	check(main.delivery_phase=="complete","a load that was never tied down can still be handed over")
	# G02 the depot can tie the load down, and warnings can be switched off.
	for on in [false,true]:
		fresh();main.settings_values.auto_tie=on;Help.pick_up(main,false);for i in 40:main._step_cargo_work(0.25)
		check((main.cargo_manifest.tension>0.99)==on,"Tie down by itself %s: tension %.2f after loading"%["on" if on else "off",main.cargo_manifest.tension])
	main.settings_values.auto_tie=false
	for on in [true,false]:
		fresh();Help.pick_up(main);main.settings_values.driving_warnings=on;main.cargo_manifest.tension=0.5;main.message="";main.message_timer=0.0;main._cargo_told.clear();main.truck.speed_mps=8.0;main._cargo_advice()
		check(str(main.message).contains("loose")==on,"driving warnings %s: \"%s\""%["on" if on else "off",main.message])
	main.settings_values.driving_warnings=true
	# G03 the chosen weather stays with the trip and leaves with it.
	main._return_to_menu();for i in 3:main.journeys.delete_slot(i)
	main._start_quick({"truck":0,"region":1,"start":0,"cargo_kg":0,"weather":6,"time_of_day":3});var at:int=main.journey_slot;main._save_journey(at,false)
	main._return_to_menu();check(main.weather.target==0 and main.weather.dust==0.0,"the menu is clear again after a dust storm trip")
	main._load_journey(at);check(main.weather.target==6 and main.weather.time_of_day==3,"the dust storm and the night come back with the saved trip")
	var skies:Dictionary={};load("res://scripts/weather_manager.gd").always=-1
	for k in 14:
		main._return_to_menu();for i in 3:main.journeys.delete_slot(i)
		main._menu_request("start_contract",{"index":0});var had:int=main.weather.target;skies[had]=true;var hour:int=main.weather.time_of_day
		if k%5==0:
			var place:int=main.journey_slot;main._save_journey(place,false);main._return_to_menu();main._load_journey(place);check(main.weather.target==had and main.weather.time_of_day==hour,"a saved trip keeps its weather, %s"%main.weather.NAMES[had])
	check(skies.size()>=2,"the same job comes in different weather: %s"%str(skies.keys()));load("res://scripts/weather_manager.gd").always=0
	print("DELIVERY RESULT failures=",failures);main.free();quit(1 if failures else 0)
