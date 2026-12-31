extends SceneTree
## Plays whole missions the way a player does: menu offer, driving with gas, brake and steering,
## loading, tying down, every stop, check posts, detours, tunnels to other regions, pay. Headless:
## truck=8 drives only with that truck of the garage.
##   godot --headless --path . --script res://tools/play_through.gd -- types=supply,fast regions=0,3 seed=1
## over=1 picks missions that lead through a tunnel, turn=1 turns round once in the middle of each tunnel.
## Prints one PLAY line per mission. Nothing is put in place by hand: the truck drives all the way.
const Main = preload("res://scenes/main.tscn")
const M = preload("res://scripts/missions.gd")
const DT: float = 1.0/30.0
var main: Node
var route: Array = [] # [Vector3, top speed]
var at: int = 0
var signature: String = ""
var said: Dictionary = {}
var notes: Array = []
var save_at: float = -1.0
var top: float = 52.0
var bad: int = 0
var trail: Array = []
var stood: float = 0.0
var hurt: Array = []
var expected: int = 0
var trouble: Array = [] # "fuel" and "repair": what goes wrong on the way
var notes_turns: int = 0
var pumps: int = 0
var turn_in: String = ""; var turned_at: int = -1

func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var arg: Dictionary = {}
	for a: String in OS.get_cmdline_user_args(): if a.contains("="): arg[a.get_slice("=",0)] = a.get_slice("=",1)
	main = Main.instantiate(); root.add_child(main); for i in 3: await process_frame
	main.set_physics_process(false)
	for i in 3: main.journeys.delete_slot(i)
	main.economy.reset_career()
	main._save_and_apply({"steering_assist":arg.get("assist","1")=="1","auto_optimize":false,"invert_steering":false,"steering_sensitivity":1.0,"accelerator_sensitivity":1.0,"brake_sensitivity":1.0,"driving_style":int(arg.get("style","1"))})
	for i in main.economy.owned.size(): main.economy.owned[i] = true
	main.economy.coins = 5000
	if arg.has("trouble"): trouble = Array(str(arg.trouble).split(",")); expected = trouble.size()
	turn_in = "1" if arg.get("turn","0")=="1" else ""
	var rng := RandomNumberGenerator.new(); rng.seed = int(arg.get("seed","1"))
	var mine: Array = main.economy.garage() # truck=8: only that one
	if arg.has("truck"): mine = mine.filter(func(g: Dictionary) -> bool: return int(g.truck)==int(arg.truck))
	for type: String in arg.get("types",",".join(M.TYPES.keys())).split(","):
		for r: String in arg.get("regions","0").split(","):
			var job: Dictionary = {}
			for t in 3000:
				job = M.make(int(r),{"level":int(arg.get("level","6")),"trucks":mine,"recent":[]},rng,arg.get("quick","0")=="1",true,[],[],arg.get("over","0")=="1")
				if not job.is_empty() and job.type==type: break
				job = {}
			if job.is_empty(): print("PLAY %s region %s: no such job here"%[type,r]); continue
			if arg.has("truck"): main.economy.selected_truck = int(arg.truck)
			save_at = 0.5 if arg.get("save","0")=="1" else -1.0
			Engine.max_fps = 0
			await play(job)
	print("PLAYED, %d with a problem"%bad); quit(1 if bad>0 else 0)

func play(job: Dictionary) -> void:
	Engine.max_fps = 0; notes_turns = 0; hurt.clear(); trail.clear(); stood = 0.0; notes.clear(); said.clear(); signature = ""; route.clear()
	var e = main.economy; var purse: int = e.coins
	for i in e.truck_fuel.size(): e.truck_fuel[i] = 100.0; e.truck_damage[i] = 0.0; e.truck_wear[i] = {}
	main._menu_request("start_contract",{"job":job})
	var label: String = "%s region %d, %.1f km, %d stops, %s %d kg, truck %d"%[job.type,job.region,job.distance/1000.0,job.stops.size(),job.cargo,job.cargo_kg,e.selected_truck]
	if not main.delivery_phase in ["pickup","drive"]: _end(label,"did not start: "+str(main.front.get("feedback_text") if "feedback_text" in main.front else "")); return
	var t: Node = main.truck; var n: int = 0; var still: float = 0.0; var hits: int = t.hits; var recovers: int = 0; var worst: float = 0.0; var saved: bool = false; var most: float = 0.0
	var was: Vector3 = t.global_position; var helped: int = 0; var dock_wait: float = 0.0; var limit: float = job.distance/4.0+600.0
	while main.delivery_phase!="complete" and float(n)*DT<limit:
		if main.menu_page=="help_call" and main.paused: main._menu_request("call_help",{}) if helped<3 else null; helped += 1; print("   help came: coins ",e.coins," fuel ",roundf(t.fuel)," damage ",roundf(t.damage)); if helped>expected: notes.append("called help fuel %.0f damage %.0f"%[t.fuel,t.damage])
		if helped>3: break
		if not trouble.is_empty() and main.delivery_phase=="drive" and helped<=2-trouble.size() and main._whole_left()<job.distance*(0.35+0.25*trouble.size()):
			print("   trouble: ",trouble[0]," coins ",e.coins); if trouble.pop_front()=="fuel": t.fuel = 0.0
			else: t.damage = 100.0
		var stand: bool = _drive()
		most = maxf(most,absf(t.speed_mps)*3.6)
		if main.tunnels._task>=0: OS.delay_msec(20) # the next region is made in real time
		var dmg: float = t.damage; var c: int = Time.get_ticks_usec(); main._physics_process(DT); worst = maxf(worst,(Time.get_ticks_usec()-c)/1000.0); n += 1; _each(n)
		if t.damage-dmg>0.8: hurt.append("%.0f s road %d s %.0f lat %.1f v %.1f %s: +%.1f %s"%[n*DT,t.road_id,t.distance_m,t.lateral_m,t.speed_mps,_who(),t.damage-dmg,str(t.last_hit.get("what",""))])
		if n%6==0: await process_frame
		if main.message!="" and not said.has(main.message): said[main.message] = n*DT
		stood = stood+DT if absf(t.speed_mps)<0.25 and not main.dock.busy() else 0.0
		if stood>=120.0 and stood<120.0+DT: notes.append("stood 120 s at road %d %.0f m, block '%s', message '%s', page %s paused %s need '%s'"%[t.road_id,t.distance_m,main._dock_block(),main.message,main.menu_page,main.paused,main._cargo_need()]); _near()
		if stand: still = 0.0
		elif absf(t.speed_mps)<0.25: still += DT
		else: still = 0.0
		if n%600==0 and OS.get_cmdline_user_args().has("say"): print("   . ",n*DT," s road ",t.road_id," s ",roundf(t.distance_m)," v ",snappedf(t.speed_mps*3.6,1)," left ",roundf(main._way_left())," stop ",main.stop_index," ",main.delivery_phase," ",main.traffic.status," clock ",Time.get_ticks_msec()/1000)
		if n%15==0:
			trail.append("%.1f s: road %d s %.1f lat %.2f head %.2f v %.2f | gas %.1f brake %.1f steer %.2f | route %d/%d want %.1f | stop %.1f limit %.1f force %.0f/%.0f ready %s dmg %.0f"%[n*DT,t.road_id,t.distance_m,t.lateral_m,t.heading_error,t.speed_mps,main.ui.throttle,main.ui.brake,main.ui.steering,at,route.size(),route[at][1] if at<route.size() else -1.0,t._traffic_stop_s,t._traffic_limit_mps,t.engine_tractive_force,t.tractive_force_limit,t.engine_on if "engine_on" in t else "?",t.damage])
			if trail.size()>44: trail.pop_front()
		if still>=4.0 and still<4.0+DT:
			for line in trail: print("   > ",line)
			_near()
		if still>75.0:
			still = 0.0; recovers += 1; notes.append("stuck at road %d %.0f m lat %.1f heading %.1f, status '%s'"%[t.road_id,t.distance_m,t.lateral_m,t.heading_error,main.traffic.status])
			_near()
			if recovers>2: break
			main._recover(); signature = ""
		if save_at>0.0 and not saved and main.delivery_phase=="drive" and main._whole_left()<job.distance*save_at and absf(t.speed_mps)>5.0:
			saved = true; var before: Array = [t.road_id,roundf(t.distance_m),main.stop_index,main.cargo_manifest.remaining(),roundf(t.fuel),main.happenings.done,snappedf(main.elapsed,1.0)]
			main._save_journey(main.journey_slot,false,true); main._return_to_menu(); for i in 3: await process_frame
			main._menu_request("continue",{"slot":main.journey_slot}); signature = ""
			var after: Array = [t.road_id,roundf(t.distance_m),main.stop_index,main.cargo_manifest.remaining(),roundf(t.fuel),main.happenings.done,snappedf(main.elapsed,1.0)]
			if before!=after or main.delivery_phase!="drive": notes.append("save differs %s %s"%[before,after])
	label += " | tunnels %d, filled up %d"%[main.tunnels.crossings,pumps]; pumps = 0
	var problem: String = "" if main.delivery_phase=="complete" and main.failure_reason=="" else "NOT finished, phase %s stop %d of %d, page %s"%[main.delivery_phase,main.stop_index,main.stops.size(),main.menu_page]
	if main.delivery_phase=="complete" and main.last_reward<=0: problem += " no pay"
	var late: String = " limit %d s"%int(job.time_limit_s) if job.fast else ""
	label += " | %d s%s, top %d km/h, turned round %d, hits %d, damage %.0f, cargo %.0f %%, fuel %.0f, pay %d of %d, coins %+d, fines %d, event %s, step at most %.0f ms"%[main.elapsed,late,most,notes_turns,t.hits-hits,t.damage,t.cargo_condition,t.fuel,main.last_reward,job.reward,e.coins-purse,main.trip_fines,str(main.happenings.event.get("kind","none"))+", sky "+str(main.weather.NAMES[main.weather.target]),worst]
	_end(label,problem)
	main._return_to_menu(); for i in 3: await process_frame

func _who() -> String:
	var tr: Node = main.traffic; var best: float = 12.0; var name: String = "nobody near"
	for i in tr.active_count:
		if tr.waiting[i]<=0.0 and tr.actors[i].position.distance_to(main.truck.position)<best: best = tr.actors[i].position.distance_to(main.truck.position); name = "%s dir %d lane %.1f v %.1f"%[tr.kinds[i],tr.directions[i],tr.lanes[i],tr.speeds[i]]
	return name

func _each(_n: int) -> void: pass # for play_city.gd

func _near() -> void:
	var t: Node = main.truck; var tr: Node = main.traffic
	for i in tr.active_count:
		if tr.waiting[i]<=0.0 and tr.actors[i].position.distance_to(t.position)<40.0: print("   near: %s road %d dir %d s %.1f lane %.2f v %.1f pass %s way %.1f blend %.2f turn %s asked %.0f at %.1f m"%[tr.kinds[i],tr.roads[i],tr.directions[i],tr.positions[i],tr.lanes[i],tr.speeds[i],tr.passing[i],tr.give_way[i],tr._blend[i],tr.turning[i],tr.asked[i],tr.actors[i].position.distance_to(t.position)])
	print("   locks %s hold %s wait %s gate %d event %s bridge '%s' heavy %s"%[tr.bridge_locks,tr._bridge_hold,tr._bridge_wait,main.guide.gate,main.happenings.event.get("kind",""),t.bridge_status,_too_heavy()])
	for i in tr.active_count:
		var br: Dictionary = tr._bridge(tr.positions[i],tr.roads[i])
		if not br.is_empty() and tr.waiting[i]<=0.0 and tr._inside_bridge(tr.positions[i],br,40.0): print("   by bridge: ",tr.kinds[i]," road ",tr.roads[i]," dir ",tr.directions[i]," s ",snappedf(tr.positions[i],0.1)," v ",snappedf(tr.speeds[i],0.1))
	print("   truck s %.1f lat %.2f road %d long %.1f mouths %s"%[t.distance_m,t.lateral_m,t.road_id,t.get_vehicle_length(),str(main._road().mouth_near(t.distance_m,120.0))])

func _end(label: String, problem: String) -> void:
	if problem!="" or not notes.is_empty(): bad += 1
	print("PLAY ",label," ","OK" if problem=="" and notes.is_empty() else "PROBLEM "+problem+" "+str(notes))
	for line in hurt.slice(0,25): print("   hurt ",line)
	if problem!="" or OS.get_cmdline_user_args().has("say"): print("   said ",said)

## One look at the road: sets gas, brake and steering. True when it stands on purpose.
func _drive() -> bool:
	var t: Node = main.truck; var ui = main.ui
	ui.throttle = 0.0; ui.brake = 0.0; ui.steering = 0.0
	if main.dock.busy() or not main.cargo_work.is_empty(): ui.brake = 1.0; return true
	if main.paused:
		if main.menu_page=="load_plan": main._menu_request("start_loading",{})
		return true
	if main.delivery_phase=="drive" and absf(t.speed_mps)<0.1 and main._cargo_need()!="" : main._action(); return true
	var target: Dictionary = main._target_spot()
	var here: bool = int(target.road)==int(t.road_id) and int(target.region)==int(main.world.region_id)
	if here and absf(float(target.s)-t.distance_m)<5.0 and absf(t.speed_mps)<0.15:
		ui.brake = 1.0
		var block: String = main._dock_block()
		if block=="": main._action(); return true
		if not notes.has("yard says "+block): notes.append("yard says "+block)
	if t.can_choose_detour() and _too_heavy(): main._action()
	if turn_in!="" and _wander(): return false
	main._way_left(); _plan(target)
	if route.is_empty(): return false
	var p: Vector3 = t.global_position
	var near: float = 1.0e9; var best: int = at
	for k in range(at,mini(at+60,route.size())):
		var away: float = Vector2(route[k][0].x-p.x,route[k][0].z-p.z).length()
		if away<near: near = away; best = k
	at = best
	while at<route.size()-1 and Vector2(route[at][0].x-p.x,route[at][0].z-p.z).length()<6.0+absf(t.speed_mps)*0.35: at += 1
	# Next stop behind the truck: stop and press the turn round button, as the screen says.
	if main.guide.behind(t.heading_error) and t.branch_id==0:
		if not main._can_turn_round(): ui.brake = 1.0; return false
		main._action()
		if main.guide.behind(t.heading_error): ui.brake = 1.0; return true
		notes_turns += 1; signature = ""; return false
	var aim: Vector3 = route[at][0]-p; var bend: float = 2.0*aim.dot(t.global_basis.x)/maxf(9.0,Vector2(aim.x,aim.z).length_squared())
	ui.steering = clampf(atan(bend*float(t._spec.base))/0.52,-1.0,1.0)
	var want: float = float(route[at][1]); var far: float = 0.0
	for k in range(at,mini(at+30,route.size()-1)):
		far += route[k][0].distance_to(route[k+1][0]); want = minf(want,sqrt(float(route[k+1][1])*float(route[k+1][1])+2.0*1.6*far))
	# Come to rest at the place, a check post line or behind a broken-down truck.
	var gap: float = 1.0e9
	if here: gap = (float(target.s)-t.distance_m)*signf(cos(t.heading_error))
	# Low on fuel: fills up at a pump it passes, like any player.
	if main.filling>=0.0: ui.brake = 1.0; return true
	if t.fuel<50.0 and t.branch_id==0:
		for p2: Dictionary in main.world.map.place_on(int(t.road_id)):
			var to: float = (float(p2.s)-t.distance_m)*signf(cos(t.heading_error))
			if str(p2.kind)!="pump" or to<-3.0 or to>gap or t.lateral_m*float(p2.side)<-1.8: continue
			gap = to
			if absf(to)<4.0 and absf(t.speed_mps)<0.3 and main._at_pump(): main._action(); pumps += 1; return true
	var ev: Dictionary = main.happenings.event
	if ev.get("kind","")=="check" and not main.happenings.done and main.happenings.here(t):
		var line: float = main.happenings.ahead(t)-t.get_vehicle_length()*0.5-1.5
		if line>-6.0: gap = minf(gap,line)
	if gap>-3.0 and gap<120.0: want = minf(want,sqrt(2.0*1.5*maxf(0.0,gap-0.6)))
	var v: float = t.speed_mps
	if want<0.3 and v<0.6: ui.brake = 1.0; return ev.get("kind","")=="check" and not main.happenings.done
	ui.throttle = clampf((want-v)*0.8,0.0,1.0); ui.brake = clampf((v-want-0.4)*0.45,0.0,1.0)
	return false

## turn=1: past the middle of each tunnel it turns round as the player would, drives back until the
## region it came from is there again, then follows the guide once more.
func _wander() -> bool:
	var t: Node = main.truck; var deep: float = main.tunnels.depth(); var here: int = main.world.region_id
	if deep<0.0 or deep>TunnelShape.LENGTH: turned_at = -1; return false
	if turned_at==-1 and deep<400.0 and deep>300.0 and main.tunnels.way<0 and main.tunnels.crossings>0:
		main.ui.brake = 1.0
		if absf(t.speed_mps)<0.3:
			var facing: float = cos(t.heading_error); main._turn_round() # traffic may ask it to wait
			if facing*cos(t.heading_error)<0.0: turned_at = here; signature = ""
		return true
	if turned_at!=here: return false # not yet turned, or back in the old region: the guide leads again
	var dir: float = 1.0 if cos(t.heading_error)>0.0 else -1.0; var road: Node = t.road_world(); var bend: float = wrapf(t.heading_error-(0.0 if dir>0.0 else PI),-PI,PI)
	var a: Vector3 = road.pose(t.distance_m).forward; var b: Vector3 = road.pose(t.distance_m+dir*12.0).forward
	bend -= Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))
	main.ui.steering = clampf((-dir*2.0-t.lateral_m)*dir*0.12-bend*2.2,-1.0,1.0); main.ui.throttle = 0.8 if t.speed_mps<13.0 else 0.0
	return true

func _too_heavy() -> bool:
	var b: Dictionary = main.world.branch_info(main.truck.distance_m) if int(main.truck.road_id)==0 else {}
	return not b.is_empty() and main.truck.get_gross_mass_kg()>float(b.get("max_mass_kg",1.0e9))

func _plan(_target: Dictionary) -> void:
	var legs: Array = main.guide.way.get("legs",[])
	var now: String = "%d %d "%[main.world.region_id,main.truck.branch_id]+",".join(legs.map(func(l: Dictionary) -> String: return "%d>%d"%[l.road,roundi(l.to)]))
	if now==signature: return
	signature = now; route.clear(); at = 0
	var w: Node = main.world; var ev: Dictionary = main.happenings.event
	for i in legs.size():
		var leg: Dictionary = legs[i]; var road: Node = w.road(int(leg.road)); var dir: float = 1.0 if float(leg.to)>=float(leg.from) else -1.0
		var a: float = float(leg.from)+(0.0 if i==0 else dir*14.0); var b: float = float(leg.to)-(0.0 if i==legs.size()-1 else dir*14.0)
		if (b-a)*dir<0.0: b = a+dir*2.0 if i==legs.size()-1 else a
		if int(main.guide.gate)>=0 and i==legs.size()-1: b += dir*40.0
		for k in int(absf(b-a)/4.0)+1:
			var s: float = clampf(a+dir*4.0*k,0.0,road.total_length); var pose: Dictionary = road.pose(s)
			var side: float = minf(float(pose.width)*0.25,2.2); var fast: float = minf(top,float(M.Map.SPEEDS.get(str(w.network().roads[int(leg.road)].surface),40.0))*1.1)/3.6
			# In the middle through a turn, as a careful driver takes the round mouth.
			var turn: float = minf(1.0e9 if i==0 else absf(s-a),1.0e9 if i==legs.size()-1 else absf(b-s)); side *= smoothstep(6.0,40.0,turn)
			if int(ev.get("road",-1))==int(leg.road) and ev.get("kind","")=="breakdown" and int(ev.region)==int(w.region_id) and absf(float(ev.s)-s)<34.0: side = -minf(float(pose.width)*0.25,1.9) if float(ev.dir)==dir else side; fast = 5.5
			var id: int = int(main.truck.branch_id) if i==0 and int(leg.road)==0 else 0
			if id>0 and w._branch_at(s).get("id",0)!=id: id = 0
			if id>0: side = 1.2
			if i==legs.size()-1 and int(main.guide.gate)<0 and float(_target.get("side",0.0))!=0.0: side = lerpf(-dir*float(_target.side)*1.2,side,smoothstep(8.0,30.0,absf(b-s)))
			var bend: float = absf(float(pose.get("curvature",0.0))); if bend>0.002: fast = minf(fast,sqrt(1.9/bend))
			if i>0 and k<6 or i<legs.size()-1 and absf(b-s)<10.0: fast = minf(fast,4.6)
			route.append([road._point(s,-dir*side,0.0,id),fast])
