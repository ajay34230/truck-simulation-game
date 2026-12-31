extends RefCounted
## Shared steps for tests: the player's own presses, with the waiting done in big steps.
static func wait(main,most:int=200)->void:
	for i in most:
		if not main.dock.busy():return
		main._step_dock(0.25)
static func pick_up(main,tie:bool=true)->void:
	main.truck.reset_at(0.0);main._action();main._menu_request("start_loading",{});wait(main)
	if tie and main._cargo_need()!="":
		main._action()
		for i in 60:main._step_cargo_work(0.25)
		main.message="";main.message_timer=0.0
static func hand_over(main)->void:
	main._action();wait(main)
