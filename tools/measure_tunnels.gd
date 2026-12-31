extends SceneTree
## Many tunnels in a row round the ring of regions, some of them with a turn in the middle:
## memory after each one and the longest single frame, with and without a change of region.
##   godot --headless --path . --script res://tools/measure_tunnels.gd -- count=22
## With a picture (video memory too): xvfb-run ... --rendering-driver opengl3, as in shoot_tunnel.gd.
const Tunnel = preload("res://scripts/tunnel_shape.gd")
const DT: float = 1.0/30.0
var main: Node
var _n: int = 0
var frames: Array = [[],[]] # ms of one step and its frame: plain, during a change
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var count: int = 22
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("count="): count = int(a.get_slice("=",1))
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_physics_process(false); for i in 3: main.journeys.delete_slot(i)
	main._save_and_apply({"auto_optimize":false}); main._start_quick({"region":3,"truck":0,"traffic":2}); Engine.max_fps = 0
	var t: Node = main.truck; var first: int = 3; var real: bool = DisplayServer.get_name()!="headless"
	for n in count:
		var to: int = posmod(first+1,10); var road: int = int(main.world.map.gate_to(to).road)
		# From one end of the region to the other in one go: only the tunnels are measured.
		t.set_road(road); t.reset_at(main.world.map.portal(road)-70.0); t.speed_mps = 14.0; main.traffic.reset(t.distance_m,road)
		main.world.follow(road,t.distance_m,true); main.tunnels.reset(); t.fuel = 100.0; t.damage = 0.0
		await _pause(); var before: Array = _memory()
		var back: bool = n%5==4; var inside: Array = []; var crossed: int = main.tunnels.crossings; var turned: int = 0
		for k in 9000:
			await _step()
			if not main.tunnels.outside and inside.is_empty(): inside = _memory()
			if back and main.world.region_id==to and turned<2 and main.tunnels.depth()<460.0+20.0*turned and main.tunnels.crossings==crossed+1+turned*2: turned += 1; _turn()
			elif back and turned>0 and main.world.region_id==first and main.tunnels.depth()<430.0: _turn(); turned += 1
			if main.tunnels.crossings>crossed and main.tunnels.depth()<-60.0: break
		await _pause(); var after: Array = _memory()
		print("%2d region %d to %d%s: before %s | between %s | after %s | next region made in %.0f ms, change %.1f ms"%[n+1,first,main.world.region_id,", turned round" if turned>0 else "",_text(before),_text(inside),_text(after),main.tunnels.last.get("made_ms",0.0),main.tunnels.last.get("cross_ms",0.0)])
		first = main.world.region_id
	for k in 2:
		if frames[k].is_empty(): continue
		frames[k].sort(); var f: Array = frames[k]
		print("%s: %d frames, middle %.1f ms, 99 of 100 under %.1f ms, longest %.1f ms"%[["plain driving","while the region changes"][k],f.size(),f[f.size()/2],f[int(f.size()*0.99)],f[-1]])
	main._return_to_menu(); for i in 3: main.journeys.delete_slot(i)
	quit()

func _turn() -> void:
	var t: Node = main.truck; t.heading_error = wrapf(t.heading_error+PI,-PI,PI); t.lateral_m = -t.lateral_m; t.speed_mps = 4.0; t.settle(t.road_world().pose(t.distance_m))

func _pause() -> void: for i in 3: await process_frame

func _step() -> void:
	var t: Node = main.truck; var dir: float = 1.0 if cos(t.heading_error)>0.0 else -1.0; var bend: float = wrapf(t.heading_error-(0.0 if dir>0.0 else PI),-PI,PI)
	main.ui.steering = clampf((-dir*2.0-t.lateral_m)*dir*0.12-bend*2.2,-1.0,1.0); main.ui.throttle = 0.9 if t.speed_mps<17.0 else 0.0; main.ui.brake = 0.0
	var change: bool = main.tunnels._task>=0 or not main.tunnels.outside or not main.tunnels._later.is_empty()
	_n += 1
	if not change and _n%8!=0: main._physics_process(DT); return # plain driving: one frame in eight is enough
	var began: int = Time.get_ticks_usec(); main._physics_process(DT); await process_frame
	var ms: float = float(Time.get_ticks_usec()-began)/1000.0
	frames[1 if change else 0].append(ms)
	if main.tunnels._task>=0: OS.delay_msec(maxi(0,int(33.0-ms)))

func _memory() -> Array: return [Performance.get_monitor(Performance.MEMORY_STATIC)/1.0e6,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1.0e6,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
func _text(m: Array) -> String: return "-" if m.is_empty() else "%.1f + %.1f MB, %d nodes"%m
