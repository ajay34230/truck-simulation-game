extends SceneTree
## Ajay's form: fast jobs, roadside help, random hour, easy or real driving.
const Rules=preload("res://scripts/trip_rules.gd")
const Help=preload("res://tests/dock_help.gd")
const M=preload("res://scenes/main.tscn")
const DT:=1.0/30.0
var failures:=0
var main
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	_time();_hours()
	main=M.instantiate();root.add_child(main);for i in 4: await process_frame
	main.set_physics_process(false);main.economy.reset_career()
	for i in 3: main.journeys.delete_slot(i)
	_pay();await _help();_driving()
	for i in 3: main.journeys.delete_slot(i)
	main.economy.reset_career();print("trip_rules failures=%d"%failures);quit(1 if failures else 0)
func _time()->void:
	var slow:={"distance":5000.0};var fast:={"distance":5000.0,"fast":true}
	check(Rules.time_limit(slow)==0.0 and Rules.late_factor(slow,99999.0)==1.0 and Rules.time_text(slow,10.0)=="","ordinary jobs have no time limit")
	var limit:float=Rules.time_limit(fast)
	check(limit>500.0 and limit<700.0,"a fast 5 km job allows %d s"%int(limit))
	check(Rules.late_factor(fast,limit)==1.0 and is_equal_approx(Rules.late_factor(fast,limit*1.1),0.9),"ten percent late costs ten percent")
	check(is_equal_approx(Rules.late_factor(fast,limit*9.0),0.6),"never more than 40 percent")
	check(Rules.time_text(fast,limit-65.0)=="Time left 1:05" and Rules.time_text(fast,limit+5.0)=="Late by 0:05","the clock reads right")
	check(Rules.time_limit({"fast":true,"time_limit_s":120.0})==120.0,"a job can bring its own limit")
func _hours()->void:
	var seen:=[0,0,0,0]
	for i in 1000: seen[Rules.time_of_day("trip-%d-abc"%i)]+=1
	check(seen.min()>120 and seen[0]>seen[3],"every hour comes up, day most often (%s)"%str(seen))
	check(Rules.time_of_day("trip-7-abc")==Rules.time_of_day("trip-7-abc"),"a saved trip keeps its hour")
func _pay()->void:
	var e=main.economy;var c:Dictionary=e.CONTRACTS[0]
	var ok:Dictionary=e.reward_breakdown(0,100.0,0.0,50.0,99999.0,1.0,{},c)
	var late:Dictionary=c.duplicate();late.fast=true
	var cut:Dictionary=e.reward_breakdown(0,100.0,0.0,50.0,99999.0,1.0,{},late)
	check(int(ok.late_deduction)==0 and int(cut.late_deduction)>0 and int(cut.total)+int(cut.late_deduction)==int(ok.total),"only a fast job loses pay for being late (%d of %d)"%[cut.late_deduction,ok.total])
	e.coins=50
	e.pay_help(120);check(e.coins==0 and e.owed==70,"help takes the coins there are and writes down the rest")
	e.save_progress();var other=load("res://scripts/economy.gd").new();other.load_progress();check(other.owed==70,"the rest is remembered")
	var done:Dictionary=e.complete_detailed(0,100.0,0.0,50.0,900.0,1.0,float(c.distance),"trip-help-1")
	check(int(done.help_paid)==70 and e.owed==0 and e.coins==int(done.reward)-70,"and taken from the next pay")
	e.owed=100000;var before:int=e.coins;done=e.complete_detailed(0,100.0,0.0,50.0,900.0,1.0,float(c.distance),"trip-help-2")
	check(e.coins-before>=int(done.reward)/2,"never more than half of a pay");e.owed=0;e.coins=1000
func _start()->void:
	if main.delivery_phase!="menu": main._return_to_menu()
	for i in 3: main.journeys.delete_slot(i)
	main.economy.truck_damage.fill(0.0);main.economy.selected_truck=0;main.economy.selected_contract=0
	main._start_contract();main.set_physics_process(false);Help.pick_up(main)
func _help()->void:
	check(Rules.help_needed(0.0,0.0,9.0)=="","a rolling truck needs no help yet")
	_start();check(main.weather.time_of_day==Rules.time_of_day(main.journey_id) and main.headlights==(main.weather.time_of_day==3),"a job starts at its own hour, lights on at night")
	main.truck.reset_at(900.0);main.truck.fuel=0.0
	for i in 5: main._physics_process(DT)
	check(main.delivery_phase=="drive" and main.paused and main.menu_page=="help_call","an empty tank stops the trip, it doesn't end it")
	var coins:int=main.economy.coins;var price:int=Rules.help_price("fuel",0.0,true);var was:float=main.elapsed
	main._menu_request("call_help",{});check(main.economy.coins==coins-price and is_equal_approx(main.truck.fuel,30.0) and not main.paused and main.elapsed>=was+Rules.HELP_SECONDS,"help brings fuel for %d coins and takes time"%price)
	main._menu_request("call_help",{});check(main.economy.coins==coins-price,"it can't be called when nothing is wrong")
	main.truck.damage=100.0;main.truck.speed_mps=0.0
	for i in 5: main._physics_process(DT)
	check(main.menu_page=="help_call","a breakdown asks too")
	main._go_back();check(main.menu_page=="help_call","Back doesn't skip the question")
	main._menu_request("call_help",{});check(is_equal_approx(main.truck.damage,Rules.HELP_DAMAGE) and main.delivery_phase=="drive","the truck is patched, not repaired")
	main.truck.damage=100.0;for i in 5: main._physics_process(DT)
	main._menu_request("abandon",{});await process_frame;check(main.delivery_phase=="menu" and is_equal_approx(float(main.economy.truck_damage[0]),90.0),"giving up is still possible")
func _drive(easy:bool,grip:float)->Dictionary:
	main.truck.setup(main.world,0,{},300.0);main.truck.reset_at(120.0);var t=main.truck
	t.easy=easy;t.wear_enabled=true;t.weather_grip=grip;t.speed_mps=20.0
	var out:={}
	for i in 200:
		if t.speed_mps<0.2: break
		t.step(DT,0.0,1.0,0.0,false)
	out.stop=t.distance_m-120.0
	# Full lock at speed: Real tips or slides off, Easy stays on its wheels.
	t.setup(main.world,0,{},600.0);t.reset_at(120.0);t.easy=easy;t.speed_mps=24.0;out.lean=0.0
	for i in 45: t.step(DT,0.3,0.0,1.0,false);out.lean=maxf(out.lean,absf(t.tip_angle)+(1.0 if t.rolled_over else 0.0))
	return out
func _driving()->void:
	check(Rules.easy_grip(0.95)==0.95 and Rules.easy_grip(0.3)>0.5,"easy: slippery ground grips more")
	var real:=_drive(false,0.5);var easy:=_drive(true,0.5)
	check(easy.stop<real.stop-3.0,"easy stops sooner on a wet road (%.0f m, real %.0f m)"%[easy.stop,real.stop])
	check(easy.lean<=0.001,"easy keeps its wheels down at full lock (lean %.2f, real %.2f)"%[easy.lean,real.lean])
	main.settings.set_values({"driving_style":0});main._apply_settings(main.settings.values);var rules:Dictionary=main._make_rules()
	main.settings.set_values({"driving_style":1});main._apply_settings(main.settings.values);var plain:Dictionary=main._make_rules()
	check(bool(rules.easy_driving) and not bool(plain.easy_driving) and is_equal_approx(float(rules.reward_multiplier),float(plain.reward_multiplier)*0.9),"easy pays a tenth less")
	main.settings.set_values({"driving_style":0});main._apply_settings(main.settings.values);_start()
	check(main.truck.easy,"a trip starts with the chosen driving")
	main.settings.set_values({"driving_style":1});main._apply_settings(main.settings.values);check(main.truck.easy,"and keeps it to the end")
	main._save_journey(0,false,true);main._return_to_menu();main._load_journey(0);check(main.truck.easy,"also after saving and loading")
	main._return_to_menu()
