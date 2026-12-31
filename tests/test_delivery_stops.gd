extends SceneTree
## One trip, several stops: a load shared between places, or collected from many and
## brought to one. Goods are counted once, paid once, and survive saving in between.
const Dock=preload("res://scripts/dock.gd")
const Ledger=preload("res://scripts/cargo_manifest.gd")
const Help=preload("res://tests/dock_help.gd")
const Game=preload("res://scenes/main.tscn")
var failures:int=0
var main
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func all(c)->int:return c.good+c.partial+c.ruined+c.lost+c.handed_good+c.handed_partial+c.handed_ruined+c.pending
func start(stops:Array)->void:
	main._return_to_menu();for i in 3:main.journeys.delete_slot(i)
	main.economy.own(3);main.economy.selected_truck=0;main.economy.selected_contract=0
	var job:Dictionary=main.economy.CONTRACTS[0].duplicate(true);job.stops=stops
	main.created_job=job;main._start_contract({"index":0});main.created_job=job;main.truck.reset_at(0.0)
func at(s:float)->void:
	main.truck.reset_at(s);main.message="";main.message_timer=0.0
func serve()->void:
	main._action();Help.wait(main)
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	# Rules without a scene.
	var one:=Dock.stops({"name":"A","distance":2500.0},14)
	check(one.size()==1 and one[0].items==14 and one[0].s==2500.0 and one[0].action=="deliver","an ordinary job is one stop with everything")
	var three:=Dock.stops({"name":"F","distance":2400.0,"stops":[{"name":"A","s":800.0},{"name":"B","s":1600.0},{"name":"C","s":2400.0}]},14)
	check(three.map(func(p):return p.items)==[5,5,4],"14 items shared between three places: 5, 5 and 4")
	var milk:=Dock.stops({"name":"M","distance":2400.0,"stops":[{"name":"A","s":800.0,"action":"collect","items":6},{"name":"B","s":1600.0,"action":"collect"},{"name":"Dairy","s":2400.0}]},14)
	check(milk.map(func(p):return p.items)==[6,8,14] and milk[2].action=="deliver","collecting 6 and the other 8, the dairy gets all 14")
	var c:=Ledger.new();c.setup("Food supplies",350.0);c.good=10;c.partial=3;c.lost=1
	var gave:Dictionary=c.hand_over(5);check(gave=={"good":5,"partial":0,"ruined":0,"short":0} and all(c)==14 and c.remaining()==8,"good items go first and stay counted")
	gave=c.hand_over(6);check(gave.good==5 and gave.partial==1 and all(c)==14,"then the damaged ones");gave=c.hand_over(5);check(gave.partial==2 and gave.short==3 and c.remaining()==0 and all(c)==14,"a missing item is short at the last place")
	var t:Dictionary=c.totals();check(t.good==10 and t.partial==3 and t.lost==1 and is_equal_approx(t.value_factor,(10+1.2)/14.0) and is_equal_approx(t.delivered_kg,325.0),"the bill counts everything handed over on the way")
	c.setup("Food supplies",350.0);c.begin_collecting();check(c.remaining()==0 and c.pending==14 and c.quality()==100.0,"a collecting trip starts empty");c.collect(6);check(c.remaining()==6 and c.tension<0.7 and all(c)==14,"what is put on must be tied down")
	c.tighten();c.collect(8);check(c.pending==0 and c.remaining()==14 and c.collect(3)==0,"no more than was waiting")
	var saved:=c.snapshot();check(not Ledger.validate(saved,"Food supplies",350.0,9000.0).is_empty(),"a load in parts can be saved")
	saved.pending=2;check(Ledger.validate(saved,"Food supplies",350.0,9000.0).is_empty(),"a save with invented goods is refused")
	# In the game: three houses.
	main=Game.instantiate();root.add_child(main);await process_frame
	main.set_physics_process(false);main.set_process(false);main.economy.reset_career();main._apply_settings(main.settings.default_values())
	var houses:Array=[{"name":"North house","s":800.0},{"name":"Mill house","s":1600.0},{"name":"Hill farm","s":2500.0}]
	start(houses);Help.pick_up(main);var coins:int=main.economy.coins;c=main.cargo_manifest
	at(1600.0);main._action();check(not main.dock.busy(),"places are served in order: "+main.message)
	at(800.0);main._update_dashboard();check(main.ui._hud["action"].visible,"the button shows at the first house")
	serve();check(main.delivery_phase=="drive" and c.remaining()==9 and main.truck.cargo_kg==225.0 and main.stop_index==1 and main.economy.coins==coins,"first house: 5 handed over, 225 kg left, no pay yet: "+main.message)
	main._update_dashboard();var line:String=str(main.ui._hud["objective"].text) if main.ui._hud.has("objective") else "";check(main._target()==1600.0,"the next target is the second house "+line)
	var slot:int=main.journey_slot;check(main._save_journey(slot,false),"saves between stops");main._return_to_menu();main.created_job=main.economy.CONTRACTS[0].duplicate(true);main.created_job.stops=houses;main._load_journey(slot);c=main.cargo_manifest
	check(main.stop_index==1 and c.remaining()==9 and c.handed_good==5 and main._target()==1600.0,"and comes back at the same stop")
	at(1600.0);main._action();main._step_dock(3.0);main._step_dock(1.0);main.truck.speed_mps=2.0;main._step_dock(0.1);check(c.remaining()==9 and main.stop_index==1 and main.truck.cargo_kg==225.0,"driving off gives nothing away");main.truck.speed_mps=0.0
	at(1600.0);serve();check(main.stop_index==2 and c.remaining()==4,"second house served");at(2500.0);main.elapsed=5000.0;serve()
	check(main.delivery_phase=="complete" and main.last_completion.breakdown.manifest.good==14 and main.economy.coins==coins+main.last_reward and main.last_reward>0,"last house: all 14 on one bill, %d coins"%main.last_reward)
	# In the game: a milk round.
	start([{"name":"Rose farm","s":700.0,"action":"collect","items":6},{"name":"Brook farm","s":1500.0,"action":"collect"},{"name":"Dairy","s":2500.0}]);c=main.cargo_manifest
	check(main.delivery_phase=="drive" and main.truck.cargo_kg==0.0 and c.pending==14,"the milk round leaves the depot empty")
	at(700.0);main._update_dashboard();check(main.ui._hud["action"].text=="LOAD HERE","LOAD HERE at the farm");serve();check(main.truck.cargo_kg==150.0 and main.stop_index==1 and c.tension<0.7,"6 cans aboard, tie them down")
	main._update_dashboard();check(main.ui._hud["action"].text=="TIE DOWN" and main._cargo_need()=="tighten","TIE DOWN follows");main._action();for i in 40:main._step_cargo_work(0.25)
	at(1500.0);serve();main._action();for i in 40:main._step_cargo_work(0.25)
	at(2500.0);main.elapsed=5000.0;serve();check(main.delivery_phase=="complete" and main.last_completion.breakdown.manifest.good==14,"the dairy receives all 14, paid once: %d coins"%main.last_reward)
	print("DELIVERY STOPS RESULT failures=",failures);main.free();quit(1 if failures else 0)
