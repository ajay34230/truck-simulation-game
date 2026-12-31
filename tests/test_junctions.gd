extends SceneTree
## Drives trucks through the junctions of the region maps: from the main road into side
## roads and back, both ways, straight on, reversing out and after a U-turn. The truck must
## never jump, never touch an edge and end on the road it was steered to.
const DT: float = 1.0/30.0
var fails: int = 0
var passes: int = 0
func check(ok: bool, text: String) -> void:
	if ok: passes += 1; print("PASS "+text)
	else: fails += 1; print("FAIL "+text)

func _initialize() -> void: call_deferred("_run")

## Follows world points at a held speed. Returns the worst jump, turn and the hits.
func drive(t: Node, path: Array, kmh: float, seconds: float, back: bool = false) -> Dictionary:
	var out := {"jump":0.0,"turn":0.0,"hits":0,"done":false,"time":0.0,"switches":0}
	var i: int = 0; var before: int = t.hits; var was: Vector3 = t.global_position; var f0: Vector3 = -t.global_basis.z; var road: int = t.road_id
	for n in int(seconds/DT):
		var at: Vector3 = t.global_position
		var ahead: float = 7.0
		while i<path.size()-1 and Vector2(path[i].x-at.x,path[i].z-at.z).length()<ahead: i += 1
		if i==path.size()-1 and Vector2(path[i].x-at.x,path[i].z-at.z).length()<ahead: out.done = true; break
		var aim: Vector3 = path[i]-at; var f: Vector3 = -t.global_basis.z*(-1.0 if back else 1.0); var r: Vector3 = t.global_basis.x*(-1.0 if back else 1.0)
		var bend: float = 2.0*aim.dot(r)/maxf(9.0,Vector2(aim.x,aim.z).length_squared())
		var steer: float = clampf(atan(bend*float(t._spec.base))/0.52*(-1.0 if back else 1.0),-1.0,1.0)
		var v: float = t.speed_mps*(-1.0 if back else 1.0); var want: float = kmh/3.6
		var push: float = clampf((want-v)*0.8,0.0,1.0); var stop: float = clampf((v-want-0.5)*0.5,0.0,1.0)
		t.step(DT,stop if back else push,push if back else stop,steer,false)
		var moved: float = t.global_position.distance_to(was); var f1: Vector3 = -t.global_basis.z
		out.jump = maxf(out.jump,moved-absf(t.speed_mps)*DT); out.turn = maxf(out.turn,f0.angle_to(f1))
		was = t.global_position; f0 = f1; out.time += DT
		if t.road_id!=road: out.switches += 1; road = t.road_id
	out.hits = t.hits-before
	return out

func points(w: Node, a: float, b: float, lat: float = 0.0) -> Array:
	var out: Array = []; var n: int = maxi(1,int(absf(b-a)/4.0))
	for k in n+1: out.append(w._point(lerpf(a,b,float(k)/float(n)),lat))
	return out

func put(t: Node, id: int, s: float, way: float, kg: float) -> void:
	t.set_road(id); t.branch_id = 0; t.reset_at(s); t.cargo_kg = kg; t.damage = 0.0; t.fuel = 100.0
	t.heading_error = 0.0 if way>0.0 else PI; t._place(t._pose(t.distance_m))

func _run() -> void:
	var script: GDScript = load("res://scripts/truck.gd")
	var clock: int = Time.get_ticks_msec()
	var loads: Array = [0.0,1.0]
	# The suite takes every third turn; "-- full 0 3 6" takes every turn of those regions.
	var args: PackedStringArray = OS.get_cmdline_user_args(); var full: bool = args.size()>1 and args[0]=="full"
	for region in 10:
		if full and not args.has(str(region)): continue
		var w: Node = load("res://scripts/mountain_world.gd").new(); root.add_child(w); w.configure_region(region); w.pose(0.0)
		var trucks: Array = []
		for m in 3: var t: Node = script.new(); root.add_child(t); t.setup(w,m); trucks.append(t)
		var worst := {"jump":0.0,"turn":0.0,"hits":0,"missed":0,"time":0.0}; var runs: int = 0; var notes: Array = []
		var map: RoadMap = w.network(); var k: int = 0
		for child in range(1,map.roads.size()):
			for tail in 2:
				var at: Array = map.roads[child].end if tail==1 else map.roads[child].start
				if at.is_empty(): continue
				var c: Node = w.road(child); var p: Node = w.road(int(at[0])); var s: float = at[1]
				var near: float = c.total_length-14.0 if tail==1 else 14.0; var far: float = c.total_length-75.0 if tail==1 else 75.0
				for way: float in [-1.0,1.0]:
					for into in 2:
						if not full and (k+region)%3!=0: k += 1; continue
						var t: Node = trucks[k%3]; var kg: float = loads[(k/3)%2]*t.get_capacity(); k += 1
						t.steering_assist = k%2==0
						if into==1:
							put(t,int(at[0]),s-way*70.0,way,kg)
							var path: Array = points(p,s-way*66.0,s-way*13.0)+points(c,near+ (4.0 if tail==0 else -4.0),far)
							var got: Dictionary = drive(t,path,16.0,60.0)
							_note(worst,got,t.road_id==child and got.done,notes,"road %d into %d way %d truck %d"%[at[0],child,int(way),t.model_id])
						else:
							put(t,child,far,1.0 if tail==1 else -1.0,kg)
							var got: Dictionary = drive(t,points(c,far,near)+points(p,s+way*13.0,s+way*70.0),16.0,60.0)
							_note(worst,got,t.road_id==int(at[0]) and got.done,notes,"road %d onto %d way %d truck %d"%[child,at[0],int(way),t.model_id])
						runs += 1
		check(worst.missed==0 and worst.hits==0 and worst.jump<0.03 and worst.turn<0.06,"region %d: %d turns, largest jump %.3f m, largest turn a step %.3f rad, %d hits, %d missed %s"%[region,runs,worst.jump,worst.turn,worst.hits,worst.missed,", ".join(notes.slice(0,4))])
		if region==0: _others(w,trucks[2],map)
		for t: Node in trucks: t.free()
		w.free()
	print("%d passed, %d failed, %d ms"%[passes,fails,Time.get_ticks_msec()-clock])
	quit(1 if fails>0 else 0)

func _note(worst: Dictionary, got: Dictionary, ok: bool, notes: Array, name: String) -> void:
	for key: String in ["jump","turn","time"]: worst[key] = maxf(worst[key],got[key])
	worst.hits += got.hits
	if not ok: worst.missed += 1
	if not ok or got.hits>0 or got.jump>0.03: notes.append(name+" jump %.2f hits %d %s"%[got.jump,got.hits,"" if ok else "MISSED"])

func _others(w: Node, t: Node, map: RoadMap) -> void:
	var at: Array = map.roads[1].start; var p: Node = w.road(0); var c: Node = w.road(1); var s: float = at[1]; var side: float = at[2]
	put(t,0,s-60.0,1.0,0.0)
	var got: Dictionary = drive(t,points(p,s-56.0,s+70.0),50.0,30.0)
	check(got.done and t.road_id==0 and got.switches==0 and got.hits==0,"straight on past a junction stays on the main road at 50 km/h")
	# Reverse out of the side road onto the main road.
	put(t,1,45.0,1.0,0.0)
	got = drive(t,points(c,42.0,16.0)+points(p,s-13.0,s-40.0),7.0,60.0,true)
	check(got.done and t.road_id==0 and got.hits==0 and got.jump<0.03,"reversing out of a side road onto the main road: jump %.3f, %d hits"%[got.jump,got.hits])
	# U-turn on the pad, then into the side road from the other direction.
	put(t,0,s-6.0,1.0,0.0); t.lateral_m = side*8.5; t._place(t._pose(t.distance_m)); t.steering_assist = false
	for n in 900:
		t.step(DT,0.5 if t.speed_mps<3.0 else 0.0,0.0,-side,false)
		if absf(t.heading_error)>2.9: break
	check(absf(t.heading_error)>2.9 and t.hits==0 or t.road_id>0,"U-turn on the junction pad without a hit (heading %.2f, road %d)"%[t.heading_error,t.road_id])
	# Hold the wheel straight at the wall opposite the mouth: the edge there is solid.
	put(t,0,s,1.0,0.0); t.heading_error = -side*PI*0.5; t._place(t._pose(t.distance_m)); var before: int = t.hits
	for n in 240: t.step(DT,0.5,0.0,0.0,false)
	check(t.road_id==0 and t.hits>before and absf(t.lateral_m)<13.0,"the edge opposite a junction is solid")
	# Into the corner between the two roads.
	put(t,0,s-34.0,1.0,0.0); t.heading_error = side*0.5; t._place(t._pose(t.distance_m)); before = t.hits
	for n in 240: t.step(DT,0.6,0.0,0.0,false)
	var place: Vector3 = t.global_position; var gap: float = 1.0e9
	for road: Node in [p,c]:
		for q: Vector3 in road._positions: gap = minf(gap,Vector2(q.x-place.x,q.z-place.z).length())
	check(gap<14.0,"cutting the corner stops at the round edge, %.1f m from the road"%gap)
