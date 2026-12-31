class_name RegionSwap
extends Node
## Drives the change from one region to the next inside a tunnel, without a jump or a loading screen.
## main.gd calls step() once per physics step in place of world.follow(), and light() once per
## picture. One region at a time is in memory: once the truck is so deep in the tunnel that no
## land can be seen (TunnelShape.HIDDEN) and drives on, the land behind is taken away piece by
## piece; then the next region is made beside the game (another processor core); then truck,
## cars, camera and tunnel move over to it in one step, each keeping its place in the tunnel.
## Turning round does the same the other way. docs/ROAD_NETWORK.md, "Tunnels between regions".

## The hook for looks: sky, light, sounds. Sent inside the tunnel, where no sky is seen.
signal region_changed(region: int, weather: int, hour: int)
## The land and models of this region have just left memory; free your own things of it now.
signal region_left(region: int)

const Tunnel = preload("res://scripts/tunnel_shape.gd")
const RoadMapScript = preload("res://scripts/road_map.gd")
const NEAR: float = 420.0 # the tube is made this far in front of the mouth
const SHADE: float = 110.0 # m from the mouth until daylight is gone
const GATE_SPEED: float = 0.8

var cover: float = 0.0 ## 0 in the open, 1 deep in a tunnel. Other parts may read it.
var outside: bool = true # the land of the present region is there
var way: int = 1 # +1 away from the mouth of the present region, -1 towards it
var tube: TunnelTube
var crossings: int = 0
var last: Dictionary = {} # times of the last change, for tests and measurements
var _main: Node
var _end: int = 0 # end of the tube that lies in the present region
var _turning: float = 0.0
var _task: int = -1
var _box: Dictionary = {} # what the other core made: "world", "region"
var _wanted: int = -1
var _later: Array[Callable] = [] # small jobs after a change, one per step
var _was_cover: float = 0.0
var _lights_on: bool = false
var _told: float = 0.0
var _fresh: bool = true
var _echo: AudioEffectReverb

static var slow_ms: int = 0 # tests only: behave like a very slow phone

func setup(main: Node) -> void: _main = main; name = "RegionSwap"

func _exit_tree() -> void: _drop_made(true)

## Metres past the mouth on a road to another region; far below zero anywhere else.
func depth() -> float:
	var mouth: float = _main.world.map.portal(int(_main.truck.road_id))
	return float(_main.truck.distance_m)-mouth if mouth>0.0 else -1.0e6

func next_region() -> int: return int(_main.world.map.roads[int(_main.truck.road_id)].gate)

## The trip starts somewhere new, or the menu opens.
func reset() -> void:
	_wanted = -1; _later.clear(); outside = true; _turning = 0.0; _told = 0.0
	if is_instance_valid(tube): tube.queue_free()
	tube = null
	light(); _fresh = true
	if depth()>-NEAR: _raise(true)

func step(delta: float) -> void:
	if not _later.is_empty(): (_later.pop_front() as Callable).call()
	_collect()
	var truck: Node = _main.truck; var u: float = depth()
	if u<-NEAR-60.0 and is_instance_valid(tube): tube.queue_free(); tube = null
	if u<-NEAR or not is_instance_valid(tube):
		if u<-NEAR: cover = 0.0; _main.world.follow(int(truck.road_id),float(truck.distance_m)); return
		_raise(u>-90.0)
	tube.build(u>-90.0 and not tube.complete())
	if _fresh: _fresh = false; way = 1 if cos(float(truck.heading_error))>=0.0 else -1
	_feel_way(delta); cover = _covered(u)
	var going_on: bool = way>0 and u>Tunnel.HIDDEN
	if outside and not going_on: _main.world.follow(int(truck.road_id),float(truck.distance_m))
	else: _change(next_region() if going_on else int(_main.world.region_id))
	_gates(delta); _hold_back(delta)
	tube.show_near(depth(),_end)

func _raise(all_now: bool) -> void:
	tube = TunnelTube.new(); _end = 0; _main.add_child(tube); _put_tube()
	tube.set_open(0,1.0 if outside else 0.0); tube.set_open(1,0.0); tube.build(all_now)

func _put_tube() -> void: tube.transform = _place_of(_main.world,int(_main.truck.road_id))

static func _place_of(world: MountainWorld, road: int) -> Transform3D:
	var line: PackedVector3Array = world.map.line(road); var k: int = int(world.map.portal(road)/5.0)
	return Tunnel.at(line[k],line[k]-line[k-1])

func _feel_way(delta: float) -> void:
	var along: float = float(_main.truck.route_velocity().x)
	var now: int = (1 if along>0.0 else -1) if absf(along)>1.0 else (1 if cos(float(_main.truck.heading_error))>=0.0 else -1)
	_turning = _turning+delta if now!=way else 0.0
	if _turning>0.7: way = now; _turning = 0.0

# ---------------------------------------------------------------- one region out, the other in

## A little of the change, once per step. Nothing here waits for anything.
func _change(to: int) -> void:
	_wanted = to
	if outside:
		if not _main.world.fold_up(3): return
		outside = false; last = {"folded":Time.get_ticks_msec()}
		SceneKit.forget(); region_left.emit(int(_main.world.region_id))
	if _task>=0: return
	if _box.has("world"):
		if int(_box.region)==to: _cross()
		else: _drop_made()
		return
	_box = {"region":to}
	var w: MountainWorld = _main.world
	var other: int = int(w.region_id) if to!=int(w.region_id) else next_region() # what lies at the other end
	_task = WorkerThreadPool.add_task(_prepare.bind(to,other,[w._quality_index,w._density_override,w._thinning],_box),false,"next region")

## Runs beside the game. It touches nothing the game uses: own map, own land, own nodes.
func _prepare(to: int, other: int, look: Array, box: Dictionary) -> void:
	var began: int = Time.get_ticks_usec()
	var made := MountainWorld.new()
	made.prepare(to,look)
	if slow_ms>0: OS.delay_msec(slow_ms)
	var road: int = int(made.map.gate_to(other).road)
	made.follow(road,made.map.portal(road),true)
	box["usec"] = Time.get_ticks_usec()-began
	box["world"] = made

func _collect() -> void:
	if _task>=0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		if _wanted<0: _drop_made()

func _drop_made(wait: bool = false) -> void:
	if _task>=0 and wait: WorkerThreadPool.wait_for_task_completion(_task); _task = -1
	if _task<0 and _box.has("world"): (_box.world as Node).free()
	if _task<0: _box = {}

func _cross() -> void:
	var began: int = Time.get_ticks_usec(); var truck: Node = _main.truck
	var old: MountainWorld = _main.world; var new: MountainWorld = _box.world; var to: int = int(_box.region); var from: int = int(old.region_id)
	var road: int = int(truck.road_id); var u: float = depth(); var over: bool = to!=from
	last["made_ms"] = float(_box.usec)/1000.0; _box = {}; _wanted = -1
	# The same place in the tunnel, seen from the other region.
	var there: int = int(new.map.gate_to(from).road) if over else road
	var here_place: Transform3D = _place_of(old,road); var place: Transform3D = _place_of(new,there)
	var move: Transform3D = place*(Tunnel.turned() if over else Transform3D.IDENTITY)*here_place.affine_inverse()
	RoadMapScript.keep(to,new.map); RegionLand.keep(to,new.land)
	if over: RoadMapScript.forget(from); RegionLand.forget(from)
	if new._quality_index!=old._quality_index: new.set_quality(old._quality_index)
	if new._density_override!=old._density_override and old._density_override>=0: new.set_vegetation_density(old._density_override)
	new.set_thinning(old._thinning)
	new.build_in_pieces = old.build_in_pieces; new.name = "MountainWorld"
	_main.remove_child(old); _main.add_child(new); _main.world = new
	truck.move_over(new,there,new.map.portal(there)+(Tunnel.LENGTH-u if over else u),over)
	_main.traffic.move_over(new,road,there,old.map.portal(road),new.map.portal(there),over,move)
	_main.weather._world = new; _main.happenings._world = new; _main.cargo_visuals._world = new
	_main.life.move_over(new)
	_main.camera.global_transform = move*_main.camera.global_transform
	tube.global_transform = move*tube.global_transform
	old.queue_free()
	outside = true; new.set_wetness(0.0)
	if over: _end = 1-_end; way = -way; _turning = 0.0; crossings += 1; _main.arrived_in(to,from)
	# What the other core must not do, and what takes a moment, goes one by one.
	for job: Callable in new.take_late(): _later.append(job)
	last["cross_ms"] = float(Time.get_ticks_usec()-began)/1000.0; last["steps"] = _later.size()

## Jobs of the game after a change; they go before the rest.
func soon(jobs: Array[Callable]) -> void: _later = jobs+_later

# ---------------------------------------------------------------- gates

func _gates(delta: float) -> void:
	# The own end opens as soon as the land outside is there; at once when nobody sees it.
	var ready: bool = outside and _later.is_empty()
	var share: float = tube.open[_end]
	if not outside: share = 0.0
	elif ready: share = 1.0 if absf(depth())>Tunnel.HIDDEN+20.0 else share+delta*GATE_SPEED
	if share!=tube.open[_end]: tube.set_open(_end,share)
	if tube.open[1-_end]!=0.0: tube.set_open(1-_end,0.0)

## Only a very slow phone gets here: the truck rolls to a stop before a gate that is still shut.
func _hold_back(delta: float) -> void:
	var truck: Node = _main.truck; var along: float = float(truck.route_velocity().x); _told -= delta
	if absf(along)<0.2 or depth()<0.0: return
	var gap: float = Tunnel.LENGTH-depth() if along>0.0 else depth()
	if tube.open[_end if along<0.0 else 1-_end]>0.95: return
	gap -= 18.0+float(truck.get_vehicle_length())*0.5
	var most: float = sqrt(4.4*maxf(0.0,gap))
	if absf(float(truck.speed_mps))<=most: return
	truck.speed_mps = signf(float(truck.speed_mps))*most
	if _told<=0.0 and gap<60.0: _told = 8.0; _main._notify("The tunnel gate opens in a moment.",3.0)

# ---------------------------------------------------------------- light and echo

func _covered(u: float) -> float:
	return smoothstep(0.0,1.0,clampf(minf(u,Tunnel.LENGTH-u)/SHADE,0.0,1.0)) if u>0.0 and is_instance_valid(tube) else 0.0

## Rain, snow, sand and wind stay outside: called after the weather has set the grip.
func shelter() -> void:
	if cover<=0.0: return
	var truck: Node = _main.truck
	truck.weather_grip = lerpf(float(truck.weather_grip),1.0,cover)
	for part: String in ["weather_wind","weather_headwind","weather_drag","weather_dust"]: truck.set(part,float(truck.get(part))*(1.0-cover))

## Called last in every picture. weather_manager.gd sets the outside; this takes daylight, sun,
## fog and rain away as the truck goes in, and puts the lamps' light in their place.
func light() -> void:
	var now: float = _covered(depth())
	cover = now
	if now<=0.0 and _was_cover<=0.0: return
	var weather: Node = _main.weather; var env: Environment = weather._env; var sun: DirectionalLight3D = _main.sun
	weather._apply_visuals()
	if env!=null and now>0.0:
		var share: float = weather.lamp_share() # with a real sky all light is drawn at a smaller share
		env.ambient_light_energy = lerpf(env.ambient_light_energy,0.62,now); env.ambient_light_sky_contribution *= 1.0-now
		env.ambient_light_color = env.ambient_light_color.lerp(weather._spared(Color("f3e2bf")),now) if share<1.0 else Color("cadbd9").lerp(Color("f3e2bf"),now)
		if env.fog_mode==Environment.FOG_MODE_EXPONENTIAL: env.fog_density *= 1.0-now
		elif now>0.9: env.fog_enabled = false
	elif env!=null and weather.lamp_share()>=1.0: env.ambient_light_color = Color("cadbd9")
	if sun!=null: sun.light_energy *= 1.0-now
	if is_instance_valid(weather._particles): weather._particles.layers = 0 if now>0.05 else 1
	if is_instance_valid(tube): tube.fogged(now<0.25); tube.exposed(weather._spared(Color.WHITE))
	# Dipped lights come on by themselves; the player's own switch is left alone.
	if (now>0.35)!=_lights_on: _lights_on = now>0.35; _main.truck.set_headlights(_lights_on or bool(_main.headlights))
	if _echo!=null: _echo.wet = 0.30*now
	_was_cover = now

## The sounds of the road echo in a tunnel; music does not. Call once.
func add_echo(players: Array) -> void:
	if AudioServer.get_bus_index("Road")<0:
		AudioServer.add_bus(); var bus: int = AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Road"); AudioServer.set_bus_send(bus,"Master")
		var echo := AudioEffectReverb.new(); echo.room_size = 0.72; echo.damping = 0.35; echo.wet = 0.0; echo.dry = 1.0
		AudioServer.add_bus_effect(bus,echo)
	_echo = AudioServer.get_bus_effect(AudioServer.get_bus_index("Road"),0)
	for p: AudioStreamPlayer in players: p.bus = "Road"
