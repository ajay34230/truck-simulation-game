extends SceneTree
## Hired drivers: who can be hired, what they bring, wear, saving, and the page.
var fails: int = 0
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false); for i in 3: main.journeys.delete_slot(i)
	var e = main.economy; e.reset_career(); e.coins = 20000; var rng := RandomNumberGenerator.new(); rng.seed = 4
	check(not Company.hire(e,0,0,rng),"nobody can be hired at the start")
	e.own(3); e.xp = 100000; e.selected_truck = 1
	check(not Company.hire(e,1,0,rng) and not Company.hire(e,5,0,rng),"not for the truck you drive, not for one you do not own")
	main.menu_page = "company"; main._menu_request("hire_driver",{"index":2,"skill":2}); check(not e.drivers[2].is_empty() and e.coins==20000-4800,"an expert is hired once for 4800")
	check(not e.garage().any(func(g: Dictionary) -> bool: return int(g.truck)==2),"the truck is not offered for your own jobs")
	main._select_truck(2); check(e.selected_truck==1,"and you cannot take it while the driver has it")
	var got: int = 0; var trips: int = 0; var start: int = Time.get_ticks_msec(); var worst: int = 0
	for i in 1080:
		var t: int = Time.get_ticks_msec()
		for one: Dictionary in Company.work(e,10.0,rng): got += int(one.coins); trips += 1
		worst = maxi(worst,Time.get_ticks_msec()-t)
	check(trips>=4 and got>0,"three hours of your driving: %d trips, %d coins, damage %.0f, slowest step %d ms"%[trips,got,float(e.truck_damage[2]),worst])
	check(float(got)/maxf(1.0,float(trips))<1600.0,"a driver brings less than your own trip")
	e.truck_damage[2] = 65.0; check(Company.work(e,9000.0,rng).is_empty(),"a worn-out truck waits for a repair"); e.truck_damage[2] = 0.0
	Company.work(e,20.0,rng); e.save_progress(); var again = load("res://scripts/economy.gd").new(); again.save_path = e.save_path; again.load_progress()
	check(str(again.drivers[2].name)==str(e.drivers[2].name) and int(again.drivers[2].earned)==got and not again.drivers[2].trip.is_empty(),"the save keeps the driver and the trip under way")
	check(Company.valid({"name":"Nobody","skill":0,"trips":0,"earned":0}).is_empty() and Company.valid({"name":"Anil","skill":9,"trips":0,"earned":0}).is_empty() and Company.valid("x").is_empty(),"wrong saved drivers are dropped")
	main._open_page("company"); check(main.front.find_children("*","Button",true,false).any(func(b: Button) -> bool: return b.text=="Let go"),"the page shows the driver")
	main._menu_request("dismiss_driver",{"index":2}); check(e.drivers[2].is_empty(),"a driver can be let go")
	Company.hire(e,0,0,rng); e.sell(1); check(e.selected_truck==0 and e.drivers[0].is_empty(),"after a sale you always have a truck")
	e.reset_career(); print("%d failed"%fails); quit(1 if fails>0 else 0)
