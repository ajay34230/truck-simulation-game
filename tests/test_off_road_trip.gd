extends SceneTree
## A trip on a strip beside the road through the real game: save, load, recover, traffic at the edge.
const M=preload("res://scenes/main.tscn")
const DT:float=1.0/30.0
var failures:int=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func _run()->void:
	load("res://scripts/weather_manager.gd").always = 0 # clear sky: this test is about something else
	var main=M.instantiate();root.add_child(main)
	for i in 3:await process_frame
	main.set_physics_process(false)
	main._menu_request("start_contract",{"index":0});main.truck.reset_at(0.0);main._action()
	var t=main.truck;var w=main.world
	var strip=w.roadside.strips.filter(func(x):return not x.yard and not x.water)[0]
	var s:float=float(strip.first+strip.last)*2.5
	t.reset_at(s);t.lateral_m=strip.side*(float(w.pose(s).width)*0.5+2.4);t.settle(w.pose(s));w.update_stream(s)
	var place:Vector3=t.global_position
	var lat:float=t.lateral_m
	var snap:Dictionary=main._snapshot()
	check(not snap.is_empty() and not main.store.validate_snapshot(snap).is_empty() if main.get("store")!=null else not snap.is_empty(),"a trip can be saved on a strip")
	main._save_journey(0,false)
	t.reset_at(0.0);main._load_journey(0)
	check(absf(t.lateral_m-lat)<0.02 and t.global_position.distance_to(place)<0.12 and t.off_road>0.5,"it goes on there: %.2f m from the saved place"%t.global_position.distance_to(place))
	main._recover()
	check(t.lateral_m<-0.5 and t.lateral_m>-2.3 and absf(t.lift)<0.05 and t.off_road==0.0 and absf(t.ground_roll)<0.03,"Recover puts the truck back on the road in its own lane, %.1f m, lift %.2f, roll %.2f"%[t.lateral_m,t.lift,t.ground_roll])
	t.reset_at(0.0)
	for i in 150:t.step(DT,0,1.0,0,false)
	var behind:float=t.distance_m;snap=main._snapshot()
	check(behind<0.0 and float(snap.distance_m)==0.0,"backed against the depot wall at %.2f m, the trip still saves"%behind)
	# A car pushed by the truck stays inside the road edges.
	t.setup(w,2,{},5000.0);t.reset_at(300.0);t.steering_assist=false;var out:float=0.0
	for i in 200:
		t.speed_mps=9.0;t.heading_error=0.5;main.traffic.positions[0]=t.distance_m+4.0
		if i==0:main.traffic.lanes[0]=t.lateral_m+1.0
		t.step(DT,0.6,0,0,false);main.traffic._vehicle_contact(0,t)
		var free:Vector2=w.edge_limits(main.traffic.positions[0])
		out=maxf(out,maxf(main.traffic.lanes[0]+0.825-free.y,free.x-main.traffic.lanes[0]+0.825))
	check(out<0.01,"a pushed car never goes through a road edge")
	print("OFF ROAD TRIP RESULT failures=",failures);quit(1 if failures else 0)
