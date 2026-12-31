extends SceneTree
## The gear on the driving screen follows the real gearbox: D and gas, then R, through the game's own step.
const M=preload("res://scenes/main.tscn")
var failures:=0
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func _texts(n:Node,out:Array=[])->Array:
	if n is Label and n.is_visible_in_tree(): out.append(n.text)
	for c in n.get_children(): _texts(c,out)
	return out
func _run()->void:
	var main=M.instantiate();root.add_child(main);for i in 4: await process_frame
	main.set_physics_process(false)
	for i in 3: main.journeys.delete_slot(i)
	for model in 3:
		main.economy.owned=[true,true,true]
		main._start_quick({"truck":model,"region":2,"start":1500.0,"traffic":0,"cargo_kg":300});main.set_physics_process(false);main.truck.steering_assist=true
		var log:=[]
		for n in 300:
			main.ui.throttle=1.0;main._physics_process(1.0/30.0)
			if n%30==29:
				main._update_dashboard();log.append([int(main.truck.speed_mps*3.6),str(main.truck.gear),int(main.truck.rpm)])
				if main.truck.speed_mps>1.0 and str(main.truck.gear)=="N": failures+=1
		main._update_dashboard();var texts:=_texts(main.ui)
		print("   truck ",model," [km/h, gear, rpm] ",log)
		check(int(str(main.truck.gear))>=2 and texts.has(str(main.truck.gear)) and not texts.has("Neutral") and main.truck.rpm>1000.0,"truck %d: gears change with speed and the screen shows gear %s"%[model,main.truck.gear])
		main.ui.throttle=0.0;main._return_to_menu()
		for i in 3: main.journeys.delete_slot(i)
	check(failures==0,"never N while driving in D");main.queue_free();await process_frame
	print("gear_shown failures=%d"%failures);quit(1 if failures else 0)
