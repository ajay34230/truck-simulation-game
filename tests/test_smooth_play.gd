extends SceneTree
## G05: the game draws less when it runs slowly. Frame times here are made up; no phone is used.
const Smooth=preload("res://scripts/smooth_play.gd")
const M=preload("res://scenes/main.tscn")
var failures:=0
var main
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func feed(s:RefCounted,ms:float,seconds:float,limit:float=30.0)->void:
	var t:=0.0
	while t<seconds: s.frame(ms,limit);t+=ms/1000.0
func play(ms:float,seconds:float)->void:
	var t:=0.0
	while t<seconds: main.watch_speed(ms);t+=ms/1000.0
func _run()->void:
	_rules();await _game();print("smooth_play failures=%d"%failures);quit(1 if failures else 0)
func _rules()->void:
	var s:=Smooth.new()
	feed(s,33.4,60);check(s.level==0,"a game at its limit is left alone")
	for i in 20: s.frame(33.4,30.0);s.frame(33.4,30.0);s.frame(33.4,30.0);s.frame(180.0,30.0);feed(s,33.4,2.0)
	check(s.level==0,"single slow frames change nothing")
	s.frame(4000.0,30.0);feed(s,33.4,4);check(s.level==0,"a long stop (loading, another app) is not counted")
	feed(s,50.0,2);check(s.level==0,"two slow seconds are not enough")
	feed(s,50.0,3);check(s.level==1,"slow for a few seconds: one step (%d)"%s.level)
	feed(s,50.0,80);check(s.level==Smooth.LAST,"still slow: down to the last step and no further")
	feed(s,33.4,10);check(s.level==Smooth.LAST,"ten good seconds do not raise it")
	feed(s,33.4,25);check(s.level==Smooth.LAST-1,"a long good spell raises one step (%d)"%s.level)
	# The raise was too much for the phone: back down, and the next try waits longer.
	feed(s,50.0,6);check(s.level==Smooth.LAST,"slow again: back down")
	feed(s,33.4,35);check(s.level==Smooth.LAST,"the next try waits longer, so it doesn't swing")
	feed(s,33.4,30);check(s.level==Smooth.LAST-1,"but it does try again")
	var q:=Smooth.new();feed(q,33.4,8,60.0);check(q.level>=1,"measured against the player's own limit of 60 FPS")
	q=Smooth.new();feed(q,50.0,30,20.0);check(q.level==0,"at a 20 FPS limit, 20 FPS is fine")
	# Fog distance follows speed.
	check(is_equal_approx(Smooth.view(Smooth.DETAIL,20.0,1.0,800.0),800.0),"far view stays until shadows, plants and detail are used up")
	var at80:float=Smooth.view(Smooth.LAST,80.0/3.6,1.0,1000.0)
	check(at80>=195.0 and at80<=230.0,"about 200 m at 80 km/h (%d m)"%int(at80))
	check(Smooth.view(Smooth.LAST,0.0,1.0,1000.0)>=100.0 and Smooth.view(Smooth.LAST,0.0,1.0,1000.0)<140.0,"nearer only when slow (%d m)"%int(Smooth.view(Smooth.LAST,0.0,1.0,1000.0)))
	check(Smooth.view(Smooth.LAST,80.0/3.6,0.4,1000.0)>at80+80.0,"further on slippery ground")
	check(Smooth.view(Smooth.FOG,10.0,1.0,1000.0)>Smooth.view(Smooth.FOG+1,10.0,1.0,1000.0),"it closes in two steps")
	for v in 31:
		var stop:float=float(v)*float(v)/(2.0*2.6)+float(v)*1.5
		if Smooth.view(Smooth.LAST,float(v),1.0,1500.0)<stop+20.0: check(false,"room to stop at %d m/s"%v);return
	check(true,"always room to stop, up to 108 km/h")
func _game()->void:
	main=M.instantiate();root.add_child(main);for i in 3: await process_frame
	main.set_physics_process(false)
	main._save_and_apply(main.settings.preset_values(3));main._save_and_apply({"auto_optimize":true,"fps_limit":30,"traffic_density":3})
	main._start_quick({"truck":0,"region":0,"traffic":3})
	for i in 3: await process_frame
	var t=main.traffic;var w=main.weather
	check(main.sun.shadow_enabled and t.active_count==9 or t.active_count==0,"starts as chosen")
	main.truck.reset_at(400.0);t.reset(400.0);t.step(0.03,main.truck,3)
	check(t.active_count==9,"nine vehicles at High traffic outside the city")
	var pay:float=float(main.run_rules.reward_multiplier);var sight:float=w.sight_m;var grip:float=float(main.truck.weather_grip)
	play(33.4,7);play(50.0,4)
	check(main.smooth.level==Smooth.CLOUDS and main.sun.shadow_enabled and w.cloud_goal()==0.0,"first the moving clouds, nothing else")
	play(50.0,5);check(main.smooth.level==Smooth.WEATHER and w._lean and main.sun.shadow_enabled,"then half of the rain, snow or dust")
	play(50.0,5)
	check(main.smooth.level==Smooth.SHADOWS and not main.sun.shadow_enabled and is_equal_approx(main.get_viewport().scaling_3d_scale,1.0),"then the shadows and small plants")
	play(50.0,5);check(main.smooth.level==Smooth.DETAIL and main.get_viewport().scaling_3d_scale<0.9 and main.camera.far>=1500.0,"then detail, the view stays")
	play(50.0,12);for i in 200: main._follow_view(0.05)
	check(main.smooth.level>=Smooth.FOG+1 and main.camera.far<700.0 and w.view_limit_m>0.0,"then the view closes in behind fog (%d m)"%int(main.camera.far))
	check(w._env.fog_enabled and w._env.fog_depth_end<=main.camera.far+0.5 and w._env.fog_depth_begin>40.0,"fog hides the far edge")
	check(is_equal_approx(w.sight_m,sight) and is_equal_approx(float(main.truck.weather_grip),grip),"weather sight and grip are untouched")
	# Traffic goes last and never disappears in front of the player.
	play(50.0,20);check(main.smooth.level==Smooth.LAST and t.share<0.5,"last step: less traffic")
	var popped:=false;var fewest:=12
	for i in 6000:
		var seen:Dictionary={}
		for k in t.active_count: seen[t.actors[k]]=t.actors[k].visible and t.positions[k]>main.truck.distance_m-85.0
		var before:int=t.active_count
		main.truck.distance_m=minf(main.truck.distance_m+0.4,4000.0);t.step(0.033,main.truck,3)
		for k in range(t.active_count,before):
			if seen[t.actors[k]]: popped=true
		fewest=mini(fewest,t.active_count)
	check(not popped and fewest>=1 and fewest<=6,"vehicles leave only out of view (%d left)"%fewest)
	check(is_equal_approx(float(main.run_rules.reward_multiplier),pay) and int(main.run_rules.traffic_density)==3,"pay follows the chosen traffic")
	# Paused time doesn't count, and a choice by hand is shown at once.
	main.paused=true;play(33.4,200);check(main.smooth.level==Smooth.LAST,"the pause menu isn't measured");main.paused=false
	main._set_graphics("preset",2);check(main.smooth.level==0 and is_equal_approx(main.camera.far,1000.0) and w.cloud_goal()>0.0,"a new choice shows at once")
	main.paused=false;main.delivery_phase="quick"
	main._set_graphics("auto_optimize",false);main.paused=false;play(50.0,60);check(main.smooth.level==0,"Automatic off: nothing is lowered")
	check(bool(main._menu_data().graphics.has("automatic")),"Pause shows the Automatic choice")
	main.queue_free();await process_frame
