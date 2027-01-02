extends Node3D
class_name MountainWorld
## Deterministic, asset-free mountain corridor. Physics uses pose() rather than
## costly collision meshes: the road visual and vehicle model share this path.
## This object is the region's old main road (road 0) and owns the whole map: road(id)
## gives any other road, with the same functions, metres and sides. See docs/ROAD_NETWORK.md.

const Catalog = preload("res://scripts/region_catalog.gd")
const SurfaceProfile = preload("res://scripts/road_surface.gd")
const Suspension = preload("res://scripts/truck_suspension.gd")
const RoadsideScript = preload("res://scripts/roadside.gd")
const TOTAL_LENGTH: float = 10000.0
const SAMPLE_STEP: float = 5.0
const CHUNK_LENGTH: float = 250.0
const CHUNK_COUNT: int = 40
const STREAM_BEHIND: int = 2
const STREAM_AHEAD: int = 3
const SEED_VALUE: int = 452109
const CAMERA_COLLISION_LAYER: int = 1024
const TURN_BAY_WIDTH: float = 24.0
const TURN_BAY_HALF: float = 55.0
const TURN_BAY_CORE_HALF: float = 30.0
const BRIDGES: Array[Vector2] = [Vector2(3320.0, 3420.0), Vector2(7710.0, 7810.0)]
const TUNNEL: Vector2 = Vector2(6020.0, 6140.0)
const CHECKPOINTS: Array[float] = [1000.0, 2450.0, 4000.0, 5500.0, 7200.0, 8700.0]
# Heading controls are in degrees. Smooth reversals create deliberate, broad
# mountain hairpins while the remaining legs are relaxed delivery roads.
const HEADING_KEYS: Array[Vector2] = [
	Vector2(0, 0), Vector2(170, 0), Vector2(450, 43), Vector2(680, 22),
	Vector2(950, 68), Vector2(1240, 68), Vector2(1400, -73), Vector2(1730, -73),
	Vector2(1890, 70), Vector2(2210, 70), Vector2(2370, -68), Vector2(2640, -68),
	Vector2(2850, -20), Vector2(3100, 18), Vector2(3350, 18), Vector2(3570, -27),
	Vector2(3950, -36), Vector2(4190, 65), Vector2(4470, 65), Vector2(4630, -75),
	Vector2(4920, -75), Vector2(5095, 55), Vector2(5370, 55), Vector2(5650, 14),
	Vector2(5900, -20), Vector2(6250, -20), Vector2(6650, 30), Vector2(7000, 69),
	Vector2(7230, 69), Vector2(7420, -48), Vector2(7650, -48), Vector2(7900, -16),
	Vector2(8200, 61), Vector2(8480, 61), Vector2(8650, -70), Vector2(8860, -70),
	Vector2(9060, 30), Vector2(9400, 14), Vector2(9750, 0), Vector2(10000, 0)
]

const NECK: int = 5 # stations at a joined road end that belong to the junction mouth
const MOUTH_HALF: float = 16.0 # m of the other road's edge that opens on each side of the middle
const NEAR_ROAD: float = 230.0 # other roads are drawn in detail inside this distance

var region_id: int = 0
var road_id: int = 0
var main_world: MountainWorld = null # null on road 0 itself
var map: RoadMap = null
var land: RegionLand = null
var view: LandView = null
var mouths: Array[Dictionary] = [] # {"s","side","other","tail"}: roads that join this one here
var _others: Dictionary = {} # road id -> SideRoad, made when first needed
var _mouth_cache: Dictionary = {}
var _stream_at := Vector3(1.0e9,0.0,0.0)
var _stream_wanted: Array[Vector2i] = []
var total_length: float = TOTAL_LENGTH
var _region: Dictionary = Catalog.get_region(0)
var _headings: Array[Vector2] = []
var _bridges: Array[Dictionary] = []
var _tunnel: Vector2 = TUNNEL
var _checkpoints: Array[float] = []
var _turning_bays: Array[Dictionary] = []
var _chunk_count: int = CHUNK_COUNT
var _positions: PackedVector3Array = PackedVector3Array()
var _forwards: PackedVector3Array = PackedVector3Array()
var _widths: PackedFloat32Array = PackedFloat32Array()
var _slopes: PackedFloat32Array = PackedFloat32Array()
var _curves: PackedFloat32Array = PackedFloat32Array() # rad/m, right turn positive
var roadside: Roadside = null # road edges, open strips and everything solid
var _falling: Array[Dictionary] = []
var _frames: Dictionary = {} # bypass position and right vector by (s, id)
var _rows: Dictionary = {} # drawn cross-sections of the strips by (station, side)
var _hills: Dictionary = {}
var _crate_mesh: BoxMesh
var _tuft_mesh: ArrayMesh
var _active_chunks: Dictionary = {}
var _stream_center: int = -100
## While driving, a new chunk is built in pieces of about SLICE_USEC per frame (main.gd switches this on).
const SLICE_USEC: int = 2000
signal _slice
var build_in_pieces: bool = false
var slowest_slice_usec: int = 0
var _slice_start: int = 0
var _building: Dictionary = {}
var _quality_index: int = 1
var _rock_light: Mesh # the same stone for the lowest level; null: there is none
var _density_override: int = -1
var _geometry_material: Material
var _road_material: Material
var _pine_impostor: ArrayMesh
var _foliage_mesh: Mesh
var _trunk_mesh: CylinderMesh
var _rock_mesh: Mesh
var _post_mesh: Mesh
var _peak_mesh: ArrayMesh
var _wood_material: StandardMaterial3D
var _leaf_material: StandardMaterial3D
var _rock_material: StandardMaterial3D
var _post_material: StandardMaterial3D
var _peak_material: StandardMaterial3D
var _building_material: StandardMaterial3D
var _roof_material: StandardMaterial3D
var _sign_material: StandardMaterial3D
var _prop_mesh: BoxMesh
var _end_mesh: Mesh
var _real_road: bool = false # rails, posts and boards from photo surfaces (real_models.gd)
var _roof_mesh: BoxMesh
var _water_material: Material

func _ready() -> void:
	_ensure_route()
	_ensure_resources()

## For a race the roads of its way are built with two lanes each way: region and roads, set by main.gd before the region is laid out.
const RACE_WIDTH: float = 12.5
static var wide: Dictionary = {} # {"region","roads"}
var race_road: bool = false

func _is_race_road(id: int) -> bool: return not wide.is_empty() and int(wide.region)==region_id and (wide.roads as Array).has(id)

func get_region_info() -> Dictionary:
	return _region.duplicate(true)

func configure_region(id: int) -> void:
	if clampi(id,0,Catalog.REGIONS.size()-1)!=region_id: SceneKit.forget() # models and painted walls of the region that is left
	region_id = clampi(id,0,Catalog.REGIONS.size()-1)
	if main_world==null: RealModels.region = region_id
	_region = Catalog.get_region(region_id); race_road = _is_race_road(0)
	if race_road: _region.width = maxf(float(_region.width),RACE_WIDTH)
	total_length = float(_region.length)
	for other: Node in _others.values(): other.queue_free()
	_others.clear(); _mouth_cache.clear(); mouths.clear(); map = null; land = null
	if is_instance_valid(view): view.queue_free()
	view = null; _stream_at = Vector3(1.0e9,0.0,0.0); _stream_wanted.clear()
	_chunk_count = ceili(total_length / CHUNK_LENGTH)
	for chunk in _active_chunks.values():
		remove_child(chunk)
		chunk.queue_free()
	_active_chunks.clear(); _building.clear()
	_stream_center = -100
	_positions.clear(); _forwards.clear(); _widths.clear(); _slopes.clear(); _curves.clear()
	_hamlets = [-1]; roadside = null; _falling.clear(); _frames.clear(); _rows.clear(); _hills.clear()
	_headings.clear(); _bridges.clear(); _checkpoints.clear(); _turning_bays.clear()
	_geometry_material = null
	_ensure_route()
	_ensure_resources()

## Sets the region up away from the game, on another core. Labels and camera shapes ask the
## drawing server for answers, so they are left for take_late().
func prepare(id: int, look: Array) -> void:
	region_id = clampi(id,0,Catalog.REGIONS.size()-1); _region = Catalog.get_region(region_id); race_road = _is_race_road(0)
	if race_road: _region.width = maxf(float(_region.width),RACE_WIDTH)
	total_length = float(_region.length); _chunk_count = ceili(total_length/CHUNK_LENGTH)
	map = RoadMap.fresh(region_id); land = RegionLand.fresh(region_id,map)
	_quality_index = look[0]; _density_override = look[1]; _thinning = look[2]
	_apart = true
	_ensure_route(); _ensure_resources()

var _apart: bool = false
var _late: Array[Callable] = []

func _put_off(job: Callable) -> bool:
	var top: MountainWorld = self if main_world==null else main_world
	if top._apart: top._late.append(job)
	return top._apart

## The small jobs left over by prepare(): the caller does them one at a time.
func take_late() -> Array[Callable]:
	var jobs: Array[Callable] = _late; _late = []; _apart = false
	return jobs

## Takes the drawn land away, a few pieces a call. True when nothing is left; roads stay drivable.
func fold_up(pieces: int) -> bool:
	_stream_wanted.clear(); _stream_at = Vector3(1.0e9,0.0,0.0); _stream_center = -100; _to_thin.clear()
	for w: MountainWorld in [self]+_others.values():
		w._to_thin.clear()
		for c: int in w._active_chunks.keys():
			if pieces<=0: return false
			w._drop_chunk(c); pieces -= 1
	if not is_instance_valid(view): return true
	view._wanted.clear()
	for key: Vector2i in view.tiles.keys():
		if pieces<=0: return false
		view.tiles[key].node.queue_free(); view.tiles.erase(key); pieces -= 1
	if pieces<=0: return false
	view.queue_free(); view = null
	return true

func _make_bridge(id: int, start: float, end: float, speed: float, limit_kg: float, single: bool, side: float, offset_value: float, width_value: float) -> Dictionary:
	return {"id":id,"start":start,"end":end,"speed_kmh":speed,"max_mass_kg":limit_kg,"single_lane":single,"width":width_value,"branch_id":id,"branch_start":start-220.0,"branch_end":end+220.0,"detour_side":side,"branch_speed_kmh":40.0,"branch_length":0.0,"branch_offset":offset_value}

func _prepare_region() -> void:
	if not _bridges.is_empty(): return
	if region_id == 0:
		_bridges = [_make_bridge(1,3320.0,3420.0,22.0,8000.0,true,1.0,76.0,4.9),_make_bridge(2,7710.0,7810.0,30.0,12000.0,true,-1.0,72.0,5.4)]
		_headings = HEADING_KEYS.duplicate()
		_tunnel = TUNNEL
		_checkpoints = CHECKPOINTS.duplicate()
	else:
		var center: float = snappedf(total_length * 0.43,SAMPLE_STEP)
		var span: float = 80.0 if region_id in [2,5,8] else 100.0
		var heavy: float = 9500.0 if region_id in [2,8] else 7600.0
		var one_lane: bool = region_id not in [2,8]
		_bridges = [_make_bridge(1,center-span*0.5,center+span*0.5,24.0 if one_lane else 38.0,heavy,one_lane,-1.0 if region_id%2==1 else 1.0,68.0 if region_id in [2,5,8] else 76.0,5.1 if one_lane else 8.4)]
		_tunnel = Vector2(-1.0,-1.0)
		if region_id in [4,7,9]:
			var tunnel_start: float = snappedf(total_length*0.71,SAMPLE_STEP)
			_tunnel = Vector2(tunnel_start,tunnel_start+90.0)
		for k in range(1000,int(total_length),1000): _checkpoints.append(float(k))
		# Alternating broad heading targets; longitudinal progress remains positive.
		var rng := RandomNumberGenerator.new(); rng.seed = SEED_VALUE + region_id*104729
		_headings.append(Vector2(0.0,0.0)); _headings.append(Vector2(150.0,0.0))
		var spacing: float = float(_region.turn_spacing)
		var heading_max: float = float(_region.turn)
		var s: float = 150.0
		var side: float = 1.0 if region_id%2==0 else -1.0
		while s < total_length - 340.0:
			var heading_next: float = s+spacing*rng.randf_range(0.9,1.2)
			if heading_next>total_length-315.0: break
			s = heading_next
			_headings.append(Vector2(s,side*heading_max*rng.randf_range(0.48,1.0)))
			# Holding a leg between reversals makes curves feel deliberate.
			if s+70.0 < total_length-315.0:
				s += spacing*0.26
				_headings.append(Vector2(s,_headings[-1].y))
			side *= -1.0
		_headings.append(Vector2(total_length-160.0,0.0)); _headings.append(Vector2(total_length,0.0))

func _ensure_route() -> void:
	if not _positions.is_empty(): return
	_prepare_region()
	_prepare_turning_bays()
	_join_map()
	var count: int = int(total_length / SAMPLE_STEP) + 1
	var position_value := Vector3(0.0, float(_region.base_y), 0.0)
	for i in range(count):
		var s: float = float(i) * SAMPLE_STEP
		var heading: float = _heading(s)
		var slope: float = _grade(s)
		var f := Vector3(sin(heading), slope, -cos(heading)).normalized()
		_positions.append(position_value)
		_forwards.append(f)
		_widths.append(_road_width(s))
		_slopes.append(slope)
		if i < count - 1:
			var next_s: float = s + SAMPLE_STEP * 0.5
			var next_heading: float = _heading(next_s)
			var next_grade: float = _grade(next_s)
			var next_f := Vector3(sin(next_heading), next_grade, -cos(next_heading)).normalized()
			position_value += next_f * SAMPLE_STEP
	for i in range(count):
		var a: Vector3 = _forwards[i]; var b: Vector3 = _forwards[mini(i+1,count-1)]
		_curves.append(Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))/SAMPLE_STEP)
	for bridge: Dictionary in _bridges:
		var length_m: float = 0.0
		var last: Vector3 = _branch_position(float(bridge.branch_start),bridge)
		for j in range(int(bridge.branch_start)+5,int(bridge.branch_end)+1,5):
			var current: Vector3 = _branch_position(float(j),bridge)
			length_m += last.distance_to(current); last = current
		bridge.branch_length = length_m
	roadside = RoadsideScript.new(self)
	roadside.build()

func _join_map() -> void:
	if map==null: map = RoadMap.of(region_id); land = RegionLand.of(region_id)
	mouths.clear()
	for j: Dictionary in map.joins(road_id): mouths.append(j)

## Any road of this region. Road 0 is the main road; 1 to 10 are made on first use.
func road(id: int) -> MountainWorld:
	if main_world!=null: return main_world.road(id)
	if id<=0: return self
	if not _others.has(id):
		_ensure_route()
		var made: MountainWorld = load("res://scripts/side_road.gd").new()
		made.open(self,id); _others[id] = made
		made._thinning = _thinning
	return _others[id]

func network() -> RoadMap:
	_ensure_route()
	return map

## The nearest speed breaker or pothole, or {}.
func hazard_at(s: float) -> Dictionary:
	return SurfaceProfile.hazard(s,region_id)

## Metres up to which this road is drawn: a road into a tunnel ends at its mouth.
func drawn_length() -> float: return total_length

func has_start_wall() -> bool: return true
func has_end_wall() -> bool: return true

## Yards beside the road: [side, first station, last station].
func yard_spans() -> Array:
	var out: Array = [[1.0,3,12],[1.0,_positions.size()-1-15,_positions.size()-1-6]]
	for p: Dictionary in map.place_on(road_id): out.append(yard_of(p))
	return out

## The yard of one place; a service centre needs a longer and deeper one to drive in and out.
static func yard_of(p: Dictionary) -> Array:
	var i: int = int(float(p.s)/SAMPLE_STEP)
	return [float(p.side),i-ServiceHall.YARD,i+ServiceHall.YARD,ServiceHall.DEPTH] if str(p.kind)=="service" else [float(p.side),i-4,i+5]

func _base_heading(s: float) -> float:
	var value: float = 0.0
	for i in range(_headings.size() - 1):
		var a: Vector2 = _headings[i]
		var b: Vector2 = _headings[i + 1]
		if s <= b.x:
			var u: float = clampf((s - a.x) / maxf(b.x - a.x,0.001), 0.0, 1.0)
			u = u*u*(3.0-2.0*u)
			value = deg_to_rad(lerpf(a.y,b.y,u)); break
	# The non-Himalayan bypasses occupy broad, nearly-straight approaches.
	if region_id != 0:
		for bridge: Dictionary in _bridges:
			var flatten: float = smoothstep(float(bridge.branch_start)-170.0,float(bridge.branch_start),s)*(1.0-smoothstep(float(bridge.branch_end),float(bridge.branch_end)+170.0,s))
			value = lerpf(value,0.0,flatten)
	return value

func _bay_clear(center: float) -> bool:
	var lo: float = center-TURN_BAY_HALF
	var hi: float = center+TURN_BAY_HALF
	if lo<205.0 or hi>total_length-180.0: return false
	for b: Dictionary in _bridges:
		if hi>=float(b.branch_start)-90.0 and lo<=float(b.branch_end)+90.0: return false
	if _tunnel.x>=0.0 and hi>=_tunnel.x-90.0 and lo<=_tunnel.y+90.0: return false
	for b: Dictionary in _turning_bays:
		if absf(center-float(b.center))<440.0: return false
	# Keep the flat pad free of the regular potholes/speed-breakers.
	var hazard: Dictionary=SurfaceProfile.hazard(center,region_id)
	if not hazard.is_empty() and absf(center-float(hazard.center))<TURN_BAY_HALF+12.0: return false
	return true

func _prepare_turning_bays() -> void:
	if not _turning_bays.is_empty(): return
	# Plan distributed pads on genuinely straight/near-straight existing legs.
	# The candidate scan examines original heading controls, never a modified pad.
	for target_raw in range(800,int(total_length)-250,1100):
		var target: float=float(target_raw)
		var best: float=-1.0
		var best_score: float=1.0e9
		for c_raw in range(maxi(260,target_raw-510),mini(int(total_length)-230,target_raw+511),5):
			var center: float=float(c_raw)
			if not _bay_clear(center): continue
			var heading: float=_base_heading(center)
			var max_dev: float=0.0
			var core_dev: float=0.0
			for d in range(-55,56,10):
				var deviation: float=absf(_base_heading(center+float(d))-heading)
				max_dev=maxf(max_dev,deviation)
				if abs(d)<=30: core_dev=maxf(core_dev,deviation)
			if max_dev>deg_to_rad(14.0) or core_dev>deg_to_rad(5.0): continue
			var score: float=max_dev*100.0+core_dev*100.0+absf(center-target)*0.012
			if score<best_score: best_score=score; best=center
		if best>=0.0:
			_turning_bays.append({"id":_turning_bays.size()+1,"center":best,"start":best-TURN_BAY_HALF,"end":best+TURN_BAY_HALF,"flat_start":best-TURN_BAY_CORE_HALF,"flat_end":best+TURN_BAY_CORE_HALF,"width":TURN_BAY_WIDTH,"heading":_base_heading(best)})

func _turning_bay_at(s: float) -> Dictionary:
	for bay: Dictionary in _turning_bays:
		if s>=float(bay.start) and s<=float(bay.end): return bay
	return {}

func _bay_blend(s: float,bay: Dictionary) -> float:
	return smoothstep(float(bay.start),float(bay.flat_start),s)*(1.0-smoothstep(float(bay.flat_end),float(bay.end),s))

## First and last station of the opening in this road's edge at a mouth.
func mouth_span(m: Dictionary) -> Vector2i:
	return Vector2i(floori((float(m.s)-MOUTH_HALF)/SAMPLE_STEP),ceili((float(m.s)+MOUTH_HALF)/SAMPLE_STEP))

func mouth_near(s: float, reach: float) -> Dictionary:
	for m: Dictionary in mouths:
		if absf(float(m.s)-s)<reach: return m
	return {}

## True where the driver may turn off, so steering is free and the road edge is open.
func in_junction(s: float) -> bool:
	return not mouth_near(s,26.0).is_empty()

## Solid edges round the junction near s, flat (x,z), whichever of its roads the truck is on.
func mouth_lines(s: float) -> Array:
	var out: Array = []
	for m: Dictionary in mouths:
		if absf(float(m.s)-s)<45.0: out.append_array(road(int(m.other)).own_mouth_lines(bool(m.tail)))
	return out

func turning_bays() -> Array[Dictionary]:
	_ensure_route()
	return _turning_bays.duplicate(true)

func turning_bay_info(s: float) -> Dictionary:
	_ensure_route()
	return _turning_bay_at(s).duplicate()

func _heading(s: float) -> float:
	var value: float=_base_heading(s)
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): value=lerpf(value,float(bay.heading),_bay_blend(s,bay))
	return value

func _grade(s: float) -> float:
	var blend_value: float = smoothstep(0.0, 180.0, s) * (1.0 - smoothstep(total_length-200.0,total_length,s))
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): blend_value*=1.0-_bay_blend(s,bay)
	if region_id == 0:
		var rise: float = 0.021 + 0.057 * sin(s / 490.0) + 0.024 * sin(s / 119.0) + 0.012 * sin(s / 310.0)
		return clampf(rise, -0.079, 0.095) * blend_value
	var max_grade: float = float(_region.grade)
	var shape: float = 0.13 + 0.66*sin(s/440.0+float(region_id)*0.75)+0.23*sin(s/147.0)+0.10*sin(s/85.0)
	return max_grade * clampf(shape,-0.92,1.0)*blend_value

func _bridge_at(s: float) -> Dictionary:
	for b: Dictionary in _bridges:
		if s >= float(b.start) and s < float(b.end): return b
	return {}

func _branch_at(s: float) -> Dictionary:
	for b: Dictionary in _bridges:
		if s >= float(b.branch_start) and s <= float(b.branch_end): return b
	return {}

func bridge_info(s: float) -> Dictionary:
	_ensure_route()
	for b: Dictionary in _bridges:
		if s >= float(b.branch_start)-100.0 and s <= float(b.branch_end)+100.0: return b.duplicate()
	return {}

func branch_info(s: float) -> Dictionary:
	return bridge_info(s)

func bridges() -> Array[Dictionary]:
	_ensure_route()
	return _bridges.duplicate(true)

func _road_width(s: float) -> float:
	var base: float = float(_region.width) + 0.65*sin(s/340.0)
	var pad: float = maxf(1.0-smoothstep(90.0,160.0,s),smoothstep(total_length-175.0,total_length-105.0,s))
	base = lerpf(base,maxf(9.5,float(_region.width)),pad)
	for bridge: Dictionary in _bridges:
		# Spacious graded junctions provide room to choose the bypass or turn back.
		var start_dist: float = absf(s-float(bridge.branch_start))
		var end_dist: float = absf(s-float(bridge.branch_end))
		var junction: float = maxf(1.0-smoothstep(22.0,75.0,start_dist),1.0-smoothstep(22.0,75.0,end_dist))
		base = lerpf(base,maxf(base,14.0),junction)
		var narrow: float = smoothstep(float(bridge.start)-25.0,float(bridge.start),s)*(1.0-smoothstep(float(bridge.end),float(bridge.end)+25.0,s))
		base = lerpf(base,float(bridge.width),narrow)
	if _is_tunnel(s): return maxf(base,7.8)
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): base=lerpf(base,float(bay.width),_bay_blend(s,bay))
	return Cliffs.width(region_id,road_id,s,maxf(base,4.7),race_road)

func _main_pose(s: float) -> Dictionary:
	var past: float = s-clampf(s,0.0,total_length) # the yard behind each end wall is straight
	var q: float = clampf(s,0.0,total_length)/SAMPLE_STEP
	var i: int = mini(int(floor(q)),_positions.size()-2)
	var blend: float = q-float(i)
	var f: Vector3 = _forwards[i].lerp(_forwards[i+1],blend).normalized()
	var p: Vector3 = _positions[i].lerp(_positions[i+1],blend)+f*past
	var surface: String = str(_region.surface)
	var friction: float = float(_region.friction)
	var variation: float = sin(s/87.0)+0.6*sin(s/31.0)
	if region_id == 4 and variation > 0.88: surface="ice"; friction=0.46
	elif region_id == 3 and variation > 0.8: surface="mud"; friction=0.69
	elif region_id == 1 and variation > 0.92: friction=0.64
	elif region_id == 9 and variation > 0.88: friction=0.74
	elif region_id == 0 and ice_at(s)>0.0: surface="ice"; friction=0.52
	return {"position":p,"forward":f,"right":f.cross(Vector3.UP).normalized(),"slope":lerpf(_slopes[i],_slopes[i+1],blend),"width":lerpf(_widths[i],_widths[i+1],blend),"progress_scale":1.0,"curvature":_curves[i],"surface":surface,"friction":friction,"turning_bay":not _turning_bay_at(s).is_empty()}

func _branch_offset(s: float, bridge: Dictionary) -> float:
	var t: float = clampf((s-float(bridge.branch_start))/maxf(1.0,float(bridge.branch_end)-float(bridge.branch_start)),0.0,1.0)
	return pow(sin(PI*t),2.0)*float(bridge.branch_offset)*float(bridge.detour_side)

func _branch_position(s: float, bridge: Dictionary) -> Vector3:
	var p: Dictionary = _main_pose(s)
	var center: Vector3 = p.position
	var right: Vector3 = p.right
	var offset: float = _branch_offset(s,bridge)
	return center+right*offset+Vector3.UP*(maxf(0.0,absf(offset)-16.0)*0.055)

func pose(s: float, branch_id: int = 0) -> Dictionary:
	_ensure_route()
	var p: Dictionary = _main_pose(s)
	if branch_id > 0:
		var bridge: Dictionary = _branch_at(s)
		if not bridge.is_empty() and int(bridge.id)==branch_id:
			var before: float = maxf(0.0,s-0.5)
			var after: float = minf(total_length,s+0.5)
			var delta: Vector3 = _branch_position(after,bridge)-_branch_position(before,bridge)
			var f: Vector3 = delta.normalized()
			p.position = _branch_position(s,bridge); p.forward=f; p.right=f.cross(Vector3.UP).normalized()
			p.slope = f.y/maxf(Vector2(f.x,f.z).length(),0.01)
			p.progress_scale = maxf(0.15,delta.length()/maxf(after-before,0.001))
			p.width = lerpf(maxf(float(_region.width),7.4),14.0,1.0-smoothstep(0.0,17.0,absf(_branch_offset(s,bridge))))
			p.curvature = 0.0
			p.surface = "gravel"; p.friction = minf(float(_region.friction),0.89)
			return p
	if not _bridge_at(s).is_empty():
		p.surface = "bridge"
		p.friction = minf(float(_region.friction),0.90)
	return p

## How far the land beside the road rises (1) or falls away (-1).
func _hill(s: float, side: float) -> float:
	if land==null: return 0.0
	var key := Vector2(snappedf(s,SAMPLE_STEP),side)
	if not _hills.has(key):
		if _hills.size()>400: _hills.clear()
		var at: Vector3 = _point(s,side*24.0)
		_hills[key] = clampf((land.height(at.x,at.z)-at.y)/9.0,-1.0,1.0)
	return _hills[key]

## Limits of the road and its strips for a vehicle centre, before its own width.
func edge_limits(s: float) -> Vector2:
	_ensure_route()
	return roadside.limits(s)

## Which road carries a vehicle: near a fork the wheels decide, without a button.
## Returns {} when nothing changes, else the same place on the other road.
func change_road(s: float, lat: float, branch_id: int, margin: float) -> Dictionary:
	var b: Dictionary = _branch_at(s)
	if b.is_empty(): return _turn_off(s,lat)
	var off: float = absf(_branch_offset(s,b))
	if off<0.4 or off>24.0: return {}
	var here: Dictionary = pose(s,branch_id)
	var other: int = int(b.id) if branch_id==0 else 0
	var toward: float = float(b.detour_side) if branch_id==0 else -float(b.detour_side)
	if lat*toward<=float(here.width)*0.5-margin: return {}
	var at: Vector3 = Vector3(here.position)+Vector3(here.right)*lat
	var s2: float = s; var q: Dictionary = {}
	for k in 4:
		q = pose(s2,other)
		var f: Vector3 = q.forward
		s2 += Vector2(at.x-q.position.x,at.z-q.position.z).dot(Vector2(f.x,f.z).normalized())/float(q.progress_scale)
	q = pose(s2,other)
	if (_branch_at(s2)).is_empty(): return {}
	var r: Vector3 = q.right
	var lat2: float = Vector2(at.x-q.position.x,at.z-q.position.z).dot(Vector2(r.x,r.z).normalized())
	if absf(lat2)>=absf(lat) or absf(lat2)>float(q.width)*0.5: return {}
	var f0: Vector3 = here.forward; var f1: Vector3 = q.forward
	return {"branch_id":other,"s":s2,"lateral":lat2,"turn":Vector2(f0.x,f0.z).angle_to(Vector2(f1.x,f1.z))}

## Driving through a mouth: the same place and heading on the road that joins here.
func _turn_off(s: float, lat: float) -> Dictionary:
	for m: Dictionary in mouths:
		if absf(float(m.s)-s)>24.0 or lat*float(m.side)<=_mouth_edge(float(m.s)): continue
		var other: MountainWorld = road(int(m.other))
		return _cross(s,lat,other,other.total_length-absf(lat) if m.tail else absf(lat))
	return {}

func _mouth_edge(s: float) -> float: return _widths[clampi(roundi(s/SAMPLE_STEP),0,_widths.size()-1)]*0.5

func _cross(s: float, lat: float, other: MountainWorld, guess: float) -> Dictionary:
	var here: Dictionary = pose(s)
	var at: Vector3 = Vector3(here.position)+Vector3(here.right)*lat
	var s2: float = guess; var q: Dictionary = {}
	for k in 4:
		q = other.pose(s2)
		s2 += Vector2(at.x-q.position.x,at.z-q.position.z).dot(Vector2(q.forward.x,q.forward.z).normalized())
	q = other.pose(s2)
	var r: Vector3 = q.right
	return {"road":other.road_id,"branch_id":0,"s":s2,"lateral":Vector2(at.x-q.position.x,at.z-q.position.z).dot(Vector2(r.x,r.z).normalized()),
		"turn":Vector2(here.forward.x,here.forward.z).angle_to(Vector2(q.forward.x,q.forward.z))}

func active_chunk_count() -> int:
	return _active_chunks.size()

func update_stream(s: float) -> void:
	_ensure_route()
	_ensure_resources()
	var center: int = clampi(int(floor(clampf(s, 0.0, total_length) / CHUNK_LENGTH)), 0, _chunk_count - 1)
	if center == _stream_center:
		return
	var spread: bool = build_in_pieces and is_inside_tree() and absi(center-_stream_center)==1
	_stream_center = center
	var first: int = maxi(0, center - STREAM_BEHIND)
	var last: int = mini(_chunk_count - 1, center + STREAM_AHEAD)
	for old_key in _active_chunks.keys():
		var old: int = int(old_key)
		if old < first or old > last:
			var old_node: Node3D = _active_chunks[old]
			_active_chunks.erase(old)
			_building.erase(old_node.get_instance_id())
			remove_child(old_node)
			old_node.queue_free()
	for chunk_index in range(first, last + 1):
		if not _active_chunks.has(chunk_index):
			var chunk: Node3D = _new_chunk(chunk_index)
			_active_chunks[chunk_index] = chunk
			add_child(chunk)
			if spread: _building[chunk.get_instance_id()] = true; _slice_start = Time.get_ticks_usec()-SLICE_USEC
			_fill_chunk(chunk_index,chunk,spread)
			if not spread: _apply_chunk_quality(chunk)

## Chunks of this road that are still being built, piece by piece. Every road counts its own.
func pieces_waiting() -> int: return _building.size()

func _build_next_piece() -> void:
	if _building.is_empty():
		# One road at a time shares the frame's budget.
		for other: MountainWorld in _others.values():
			if not other._building.is_empty(): other._build_next_piece(); slowest_slice_usec = maxi(slowest_slice_usec,other.slowest_slice_usec); return
		return
	_slice_start = Time.get_ticks_usec()
	_slice.emit()
	slowest_slice_usec = maxi(slowest_slice_usec,Time.get_ticks_usec()-_slice_start)

## True when this frame has used its share. The builder then waits for the next frame.
func _slice_used() -> bool:
	return Time.get_ticks_usec()-_slice_start >= SLICE_USEC

## Draws the map round a truck on any road: the road it is on as update_stream() does, other
## roads that come near, and the land between them. One new chunk a call, unless it is close.
func follow(id: int, s: float, all_now: bool = false) -> void:
	_ensure_route()
	var on: MountainWorld = road(id)
	s = clampf(s,0.0,on.drawn_length())
	var at: Vector3 = on._point(s,0.0)
	if not is_instance_valid(view):
		var lines: Array[PackedVector3Array] = [_positions]
		for k in range(1,map.roads.size()): lines.append(map.line(k))
		_ensure_resources()
		view = LandView.new(); view.name = "Land"; add_child(view); view.setup(land,_region,map,lines,_geometry_material)
		_add_far_mountains(); all_now = true
	# Opening a road takes time, so all of them open while the trip loads and none on the way.
	if all_now:
		for r in range(1,map.roads.size()): road(r)
	if at.distance_squared_to(_stream_at)>225.0 or all_now:
		_stream_at = at; _stream_wanted.clear()
		var gaps: Dictionary = {}
		var here: int = clampi(int(s/CHUNK_LENGTH),0,on._chunk_count-1)
		for r in map.roads.size():
			var line: PackedVector3Array = view.lines[r]; var count: int = road(r)._chunk_count if r==0 or _others.has(r) else ceili(float(line.size()-1)/50.0)
			for c in count:
				var gap: float = 1.0e9
				var along: bool = r==id and c>=here-STREAM_BEHIND+1 and c<=here+STREAM_AHEAD
				if along: gap = absf(float(c-here))*CHUNK_LENGTH*0.7
				for i: int in [c*50,c*50+12,c*50+25,c*50+38,mini(c*50+50,line.size()-1)]: gap = minf(gap,at.distance_to(line[mini(i,line.size()-1)])-30.0)
				if gap<NEAR_ROAD or along: gaps[Vector2i(r,c)] = gap
		for r in map.roads.size():
			if r>0 and not _others.has(r): continue
			var w: MountainWorld = road(r)
			for c: int in w._active_chunks.keys():
				if not gaps.has(Vector2i(r,c)) and w._chunk_gap(c,at)>NEAR_ROAD+70.0: w._drop_chunk(c)
		for key: Vector2i in gaps:
			if key.x>0 and not _others.has(key.x) or not road(key.x)._active_chunks.has(key.y): _stream_wanted.append(key)
		_stream_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return float(gaps[a])<float(gaps[b]))
	var made: int = 0
	var pieces: bool = build_in_pieces and not all_now
	while not _stream_wanted.is_empty() and (all_now or made<1):
		# In pieces only one chunk is under way at a time, unless the truck is already close to it.
		var key: Vector2i = _stream_wanted.front()
		var close: bool = view.lines[key.x][mini(key.y*50+25,view.lines[key.x].size()-1)].distance_to(at)<190.0
		if pieces and not close and _anything_waiting(): break
		_stream_wanted.pop_front()
		road(key.x)._load_chunk(key.y,pieces and not close); made += 1
	var loaded: Dictionary = {}
	for r in map.roads.size():
		if r==0 or _others.has(r):
			var w: MountainWorld = road(r)
			for c: int in w._active_chunks:
				if not w._building.has(w._active_chunks[c].get_instance_id()): loaded[Vector2i(r,c)] = true
	view.follow(at,loaded,all_now)

func _chunk_gap(c: int, at: Vector3) -> float:
	var gap: float = 1.0e9
	for i: int in [c*50,c*50+12,c*50+25,c*50+38,c*50+50]: gap = minf(gap,at.distance_to(_positions[mini(i,_positions.size()-1)])-30.0)
	return gap

func _anything_waiting() -> bool:
	if not _building.is_empty(): return true
	for other: MountainWorld in _others.values():
		if not other._building.is_empty(): return true
	return false

func _load_chunk(c: int, spread: bool = false) -> void:
	_ensure_route(); _ensure_resources()
	if _active_chunks.has(c) or c<0 or c>=_chunk_count: return
	var chunk: Node3D = _new_chunk(c)
	_active_chunks[c] = chunk; add_child(chunk)
	spread = spread and is_inside_tree()
	if spread: _building[chunk.get_instance_id()] = true; _slice_start = Time.get_ticks_usec()-SLICE_USEC
	_fill_chunk(c,chunk,spread)
	if not spread: _apply_chunk_quality(chunk)

func _drop_chunk(c: int) -> void:
	var old: Node3D = _active_chunks.get(c)
	if old==null: return
	_active_chunks.erase(c); _building.erase(old.get_instance_id()); remove_child(old); old.queue_free()

func _add_far_mountains() -> void:
	# A ring of outer hills past the edge of the map hides where the land ends.
	if region_id in [2,8]: return
	var rng := RandomNumberGenerator.new(); rng.seed = SEED_VALUE+region_id*77
	var list: Array[Transform3D] = []
	var c := Vector2(land.x0+land.w*10.0,land.z0+land.h*10.0); var span := Vector2(land.w*10.0,land.h*10.0)
	var n: int = 34
	for k in n:
		var a: float = TAU*(float(k)+rng.randf()*0.6)/float(n)
		if region_id==6 and cos(a)>0.2: continue
		var q: Vector2 = c+Vector2(cos(a),sin(a))*1.42*span+Vector2(cos(a),sin(a))*rng.randf_range(60.0,260.0)
		q = Vector2(clampf(q.x,c.x-span.x-330.0,c.x+span.x+330.0),clampf(q.y,c.y-span.y-330.0,c.y+span.y+330.0))
		var size := Vector3(rng.randf_range(260,420),rng.randf_range(120,300)*maxf(0.18,float(_region.roughness)),rng.randf_range(260,420))
		list.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(size),Vector3(q.x,land.height(q.x,q.y)-25.0,q.y)))
	_add_multimesh(view,"OuterMountains",_peak_mesh,list)

func set_quality(index: int) -> void:
	for other: MountainWorld in _others.values(): other.set_quality(index)
	_quality_index = clampi(index,0,3)
	if main_world==null: OwnPicture.set_small(_quality_index==0); RealModels.set_small(_quality_index==0)
	for chunk in _active_chunks.values():
		_apply_chunk_quality(chunk)

func set_vegetation_density(index: int) -> void:
	_density_override = clampi(index,0,2)
	for other: MountainWorld in _others.values(): other.set_vegetation_density(index)
	for chunk in _active_chunks.values(): _apply_chunk_quality(chunk)

## Automatic graphics: 1 fewer small plants, 2 fewer trees and rocks as well. One chunk per frame.
var _thinning: int = 0
var _to_thin: Array = []
func set_thinning(step: int) -> void:
	if step == _thinning: return
	_thinning = step
	for other: MountainWorld in _others.values(): other.set_thinning(step)
	_to_thin = _active_chunks.values()

func _thin_next() -> void:
	if _to_thin.is_empty(): return
	var chunk: Variant = _to_thin.pop_front()
	if is_instance_valid(chunk) and not _building.has(chunk.get_instance_id()) and not chunk.is_queued_for_deletion(): _apply_chunk_quality(chunk)

func _plant_share() -> float:
	var share: float = [0.38,0.68,1.0,1.0][_quality_index]
	if _density_override >= 0: share = float([0.0,0.45,1.0][_density_override])
	return share*[1.0,0.8,0.5][_thinning]

func _apply_chunk_quality(chunk: Node3D) -> void:
	if is_instance_valid(view): view.set_plants(_plant_share())
	var density: float = [0.38,0.68,1.0,1.0][_quality_index]
	if _density_override >= 0: density = float([0.0,0.45,1.0][_density_override])
	for node in chunk.get_children():
		if node.has_meta("lean"): # RealModels.LEAN
			if str(node.get_meta("lean"))=="near": node.visible = _quality_index>0
			else: node.visibility_range_begin = RealModels.FAR if _quality_index>0 else 0.0
		if _rock_light!=null and str(node.name) in ["StripRocks","RockInstances"]: node.multimesh.mesh = _rock_mesh if _quality_index>0 else _rock_light
		if str(node.name).begins_with("Small_") or str(node.name)=="SmallBoxes": node.visibility_range_end = 120.0 if _quality_index>0 else 65.0 # small things of a settlement
		if node is MultiMeshInstance3D and str(node.name) in ["Trees","TreeTrunks","RockInstances","PineImpostors","GrassTufts"] or node is MultiMeshInstance3D and str(node.name).begins_with("Fill"):
			node.multimesh.visible_instance_count = ceili(node.multimesh.instance_count*density*(RealModels.TUFTS if str(node.name)=="GrassTufts" and RealModels.STRIP.has(region_id) else 1.0)*([1.0,0.35,0.2][_thinning] if str(node.name)=="GrassTufts" or str(node.name).begins_with("Fill") else [1.0,1.0,0.55][_thinning]))
	_update_chunk_camera_collider(chunk)

## Ray-only collision for the camera: one shape for terrain, road, barriers and boxes, one for
## the scenery batches. Distant peaks, impostors and text are left out, and scenery that the
## graphics setting hides cannot block the camera. The truck never queries this layer.
const CAMERA_BATCHES: Array[String]=["GuardPosts","Trees","TreeTrunks","RockInstances","RegionalStructures","StructureRoofs","StripRocks"]

func _update_chunk_camera_collider(chunk: Node3D) -> void:
	if (main_world._apart if main_world!=null else _apart):
		_put_off(_late_shape.bind(chunk,true)); _put_off(_late_shape.bind(chunk,false)); return
	if chunk.get_node_or_null("CameraCollision/GroundShape")==null: _add_ground_shape(chunk)
	_add_scenery_shape(chunk)

func _late_shape(chunk: Variant, ground: bool) -> void:
	if not is_instance_valid(chunk) or chunk.is_queued_for_deletion(): return
	if ground: _add_ground_shape(chunk)
	else: _add_scenery_shape(chunk)

func _add_ground_shape(chunk: Node3D) -> void:
	var faces := PackedVector3Array()
	for node: Node in chunk.get_children():
		if node is MeshInstance3D and node.mesh!=null: faces.append_array(node.transform*node.mesh.get_faces())
	_set_camera_shape(chunk,"GroundShape",faces)

func _add_scenery_shape(chunk: Node3D) -> void:
	var signature: Array[int]=[]
	var shown: Array[MultiMeshInstance3D]=[]
	for node: Node in chunk.get_children():
		if node is MultiMeshInstance3D and str(node.name) in CAMERA_BATCHES:
			var batch: MultiMesh=node.multimesh
			signature.append(batch.instance_count if batch.visible_instance_count<0 else mini(batch.visible_instance_count,batch.instance_count))
			shown.append(node)
	if chunk.get_meta("camera_counts",[-1])==signature: return
	var faces := PackedVector3Array()
	for k in shown.size():
		var source: PackedVector3Array=shown[k].multimesh.mesh.get_faces()
		for i in signature[k]: faces.append_array((shown[k].transform*shown[k].multimesh.get_instance_transform(i))*source)
	_set_camera_shape(chunk,"SceneryShape",faces)
	chunk.set_meta("camera_counts",signature)

func _set_camera_shape(chunk: Node3D, name_value: String, faces: PackedVector3Array) -> void:
	var body: StaticBody3D=chunk.get_node_or_null("CameraCollision")
	if body==null:
		body=StaticBody3D.new(); body.name="CameraCollision"
		body.collision_layer=CAMERA_COLLISION_LAYER; body.collision_mask=0
		chunk.add_child(body)
	var collision: CollisionShape3D=body.get_node_or_null(name_value)
	if collision==null:
		if faces.is_empty(): return
		collision=CollisionShape3D.new(); collision.name=name_value; body.add_child(collision)
	collision.disabled=faces.is_empty()
	if faces.is_empty(): collision.shape=null; return
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	collision.shape=shape

func _material(color_value: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_value
	mat.roughness = 1.0
	return mat

func _ensure_resources() -> void:
	if _geometry_material != null:
		return
	if GroundLook.has(region_id):
		_geometry_material = GroundLook.material(region_id); _road_material = GroundLook.material(region_id,str(_region.surface))
	else:
		var plain: StandardMaterial3D = _material(Color.WHITE)
		plain.vertex_color_use_as_albedo = true
		plain.vertex_color_is_srgb = true
		plain.cull_mode = BaseMaterial3D.CULL_DISABLED
		_geometry_material = plain; _road_material = GroundLook.plain_road()
	_wood_material = _material(Color(0.23, 0.16, 0.10))
	_leaf_material = _material(Color(_region.leaf))
	_rock_material = _material(Color(_region.rock))
	_post_material = _material(Color(0.77, 0.76, 0.67))
	_peak_material = _material(Color(_region.peak))
	_building_material = _material(Color("#7e99a1") if region_id == 2 else (Color("#858b84") if region_id == 8 else Color("#b4a182")))
	_roof_material = _material(Color("#485c64") if region_id in [2,8] else Color("#735647"))
	_sign_material = _material(Color(0.12, 0.47, 0.33))
	var crown := CylinderMesh.new(); _foliage_mesh = crown
	crown.top_radius = 0.55 if region_id in [6,9] else 0.05
	crown.bottom_radius = 1.4 if region_id in [6,9] else 0.9
	crown.height = 1.8 if region_id in [6,9] else 3.3
	crown.radial_segments = 5
	crown.rings = 1
	crown.material = _leaf_material
	if region_id==0: _pine_impostor=_make_pine_impostor()
	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.10
	_trunk_mesh.bottom_radius = 0.16
	_trunk_mesh.height = 1.8
	_trunk_mesh.radial_segments = 5
	_trunk_mesh.rings = 1
	_trunk_mesh.material = _wood_material
	var stone := SphereMesh.new(); _rock_mesh = stone
	stone.radius = 1.0
	stone.height = 2.0
	stone.radial_segments = 6
	stone.rings = 2
	stone.material = _rock_material
	var post := BoxMesh.new(); post.size = Vector3(0.11,0.91,0.12); post.material = _post_material; _post_mesh = post
	_peak_mesh = _make_peak_mesh()
	_real_road = RealModels.REGIONS.has(region_id)
	_prop_mesh = BoxMesh.new(); _prop_mesh.size=Vector3.ONE; _prop_mesh.material=_building_material
	_end_mesh = _prop_mesh
	_roof_mesh = BoxMesh.new(); _roof_mesh.size=Vector3.ONE; _roof_mesh.material=_roof_material
	_water_material = WaterLook.material(0)
	_crate_mesh = BoxMesh.new(); _crate_mesh.size=Vector3.ONE; _crate_mesh.material=_material(Color("#b98a4e"))
	_tuft_mesh = _make_tuft_mesh()
	if _real_road:
		_post_mesh = RealModels.blocks("post",[[Vector3(0.11,0.91,0.12),Vector3.ZERO,Color("#9c9f9c"),RealModels.STEEL,3]])
		_end_mesh = RealModels.blocks("end",[[Vector3.ONE,Vector3.ZERO,Color("#d9a93c"),RealModels.CONCRETE,2]])
	if RealModels.STRIP.has(region_id): _rock_mesh = RealModels.strip(region_id,"rock"); _rock_light = RealModels.strip(region_id,"rock_light"); _tuft_mesh = RealModels.strip(region_id,"tuft"); _foliage_mesh = RealModels.strip(region_id,"tree")

func _make_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade: Color = Color(_region.leaf).lerp(Color(_region.earth),0.35).lightened(0.12)
	for k in 3:
		var a: float = TAU*float(k)/3.0; var out := Vector3(cos(a),0,sin(a))
		var across := Vector3(-out.z,0,out.x)*0.10
		_triangle(st,out*0.05-across,out*0.05+across,out*0.22+Vector3.UP*(0.34+0.07*float(k)),shade.darkened(0.06*float(k)))
	st.generate_normals(); st.set_material(_geometry_material)
	return st.commit()

func set_wetness(wet: float) -> void:
	for other: MountainWorld in _others.values(): other.set_wetness(wet)
	if not is_instance_valid(_road_material): return
	var value:float=clampf(wet,0.0,1.0)
	if _road_material is ShaderMaterial:
		_road_material.set_shader_parameter("wet",value)
		if _geometry_material is ShaderMaterial: _geometry_material.set_shader_parameter("wet",value)
		else: _geometry_material.albedo_color=Color.WHITE.lerp(Color(0.80,0.83,0.86),value)

func _make_pine_impostor() -> ArrayMesh:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://assets/environment/pine_cutout.png")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold=0.48
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=1.0
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Crossed quads face two axes and preserve silhouette during camera rotation.
	for angle in [0.0,PI*0.5]:
		var axis:=Vector3(cos(angle),0,sin(angle))*1.55
		var corners:Array[Vector3]=[-axis+Vector3.DOWN*2.45,axis+Vector3.DOWN*2.45,-axis+Vector3.UP*2.65,axis+Vector3.UP*2.65]
		var uv:Array[Vector2]=[Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,0)]
		for k in [0,1,2,2,1,3]:
			st.set_uv(uv[k]); st.add_vertex(corners[k])
	st.generate_normals()
	st.set_material(mat)
	return st.commit()

func _make_peak_mesh(tint:Color=Color.TRANSPARENT) -> ArrayMesh:
	# One reusable faceted mountain silhouette for all far scenery.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boundary: Array[Vector3] = [
		Vector3(-0.9, 0, -0.7), Vector3(0.1, 0, -1.0), Vector3(1, 0, -0.65),
		Vector3(0.95, 0, 0.55), Vector3(-0.15, 0, 1.0), Vector3(-1, 0, 0.35)
	]
	var mid: Array[Vector3] = [
		Vector3(-0.54, 0.46, -0.38), Vector3(0.04, 0.63, -0.43), Vector3(0.50, 0.42, -0.26),
		Vector3(0.42, 0.58, 0.28), Vector3(-0.1, 0.40, 0.45), Vector3(-0.52, 0.65, 0.13)
	]
	var tip := Vector3(-0.17, 1.0, 0.08)
	var ridge_color:Color=Color(_region.peak) if tint.a==0.0 else tint
	for i in range(boundary.size()):
		var j: int = (i + 1) % boundary.size()
		var shade_value: float = 0.83 + (float(i % 3) * 0.09)
		var base_color: Color = ridge_color * shade_value
		base_color.a = 1.0
		_quad(st, boundary[i], boundary[j], mid[i], mid[j], base_color)
		_triangle(st, mid[i], mid[j], tip, ridge_color.lightened(0.12) * shade_value)
	st.generate_normals()
	st.set_material(_geometry_material)
	return st.commit()

## Frozen melt water in the shade of the rock wall: one patch in each dangerous part. 0 to 1.
func ice_at(s: float) -> float:
	if region_id!=0: return 0.0
	var c: Dictionary = Cliffs.at(region_id,road_id,s)
	if c.is_empty(): return 0.0
	var mid: float = lerpf(float(c.from)+70.0,float(c.to)-70.0,fposmod(float(c.from)*0.0137+float(road_id)*0.31,1.0)); return clampf((11.0-absf(s-mid))/4.0,0.0,1.0)

func near_cliff(s: float) -> bool: return not Cliffs.at(region_id,road_id,s).is_empty()

func _is_bridge(s: float) -> bool:
	return not _bridge_at(s).is_empty()

func _is_tunnel(s: float) -> bool:
	return s >= _tunnel.x and s < _tunnel.y

func _point(s: float, offset: float, dy: float = 0.0, branch_id: int = 0) -> Vector3:
	if branch_id!=0:
		var frame: Array = _branch_frame(s,branch_id)
		return Vector3(frame[0])+Vector3(frame[1])*offset+Vector3.UP*dy
	# Same numbers as _main_pose without building a Dictionary: drawing calls this thousands of times.
	var past: float = s-clampf(s,0.0,total_length)
	var q: float = clampf(s,0.0,total_length)/SAMPLE_STEP
	var i: int = mini(int(q),_positions.size()-2); var u: float = q-float(i)
	var f: Vector3 = _forwards[i].lerp(_forwards[i+1],u).normalized()
	return _positions[i].lerp(_positions[i+1],u)+f*past+f.cross(Vector3.UP).normalized()*offset+Vector3.UP*dy

func _branch_frame(s: float, branch_id: int) -> Array:
	var key := Vector2(s,branch_id)
	if not _frames.has(key):
		if _frames.size()>600: _frames.clear()
		var p: Dictionary = pose(s,branch_id)
		_frames[key] = [p.position,p.right]
	return _frames[key]

func _terrain_point(s: float, side: float, distance_index: int) -> Vector3:
	var p: Dictionary = _main_pose(s)
	var station: int = roundi(s/SAMPLE_STEP)
	if absf(s-float(station)*SAMPLE_STEP)<0.01 and roadside.has_row(station,side):
		var point: Vector2 = _strip_row(station,side)[distance_index]
		return Vector3(p.position)+Vector3(p.right)*side*(float(p.width)*0.5+point.x)+Vector3.UP*point.y
	return _natural_point(p,s,side,distance_index)

func _strip_row(station: int, side: float) -> PackedVector2Array:
	var key := Vector2(station,side)
	if _rows.has(key): return _rows[key]
	if _rows.size()>200: _rows.clear()
	var s: float = float(station)*SAMPLE_STEP
	var p: Dictionary = _main_pose(s)
	var y: float = Vector3(p.position).y
	_rows[key] = roadside.row(station,side,_natural_point(p,s,side,3).y-y,_natural_point(p,s,side,5).y-y)
	return _rows[key]

## Rows of land beside the road, metres beyond the paved edge. The last two run under the land tiles.
const LAYERS: Array[float] = [0.8,3.2,9.5,20.0,30.0,42.0]

func _natural_point(p: Dictionary, s: float, side: float, distance_index: int) -> Vector3:
	var distance: float = LAYERS[distance_index]
	# The first rows of a cliff stand close together: the rim, then the face.
	var cliff: Dictionary = Cliffs.at(region_id,road_id,s) if Cliffs.LIST.has(region_id) and distance_index<3 else {}
	var falls: bool = not cliff.is_empty() and side==float(cliff.side)
	if not cliff.is_empty():
		if distance_index<2: distance = lerpf(distance,([0.8,1.7] if falls else [0.62,1.5])[distance_index],float(cliff.share))
		if falls: distance -= roadside.bite(roundi(s/SAMPLE_STEP),side)*(1.0 if distance_index<2 else 0.0)
	var at: Vector3 = Vector3(p.position)+Vector3(p.right)*side*(float(p.width)*0.5+distance)
	var level: float = Vector3(p.position).y
	if distance_index==0: at.y = level-0.18; return at
	if not cliff.is_empty(): cliff.y = level+Cliffs.height(Cliffs.DROP if falls else Cliffs.WALL,LAYERS[2] if distance_index==2 else (1.7 if falls else 1.5))+(1.1*sin(s*0.31)+0.7*sin(s*0.83) if distance_index==2 or not falls else 0.5*sin(s*0.9))
	var y: float = land.height(at.x,at.z)-[0.0,0.0,0.0,0.15,0.7,2.2][distance_index]
	at.y = lerpf(level-0.18,y+0.10*sin(s/18.6+side*2.5+distance),smoothstep(0.8,13.0,distance))
	if not cliff.is_empty(): at.y = lerpf(at.y,float(cliff.y),float(cliff.share)); return at
	if _is_bridge(s): at.y = level-14.0-distance*0.20
	if GroundLook.has(region_id):
		# Sand slides: at both ends of a bridge the land runs down to the river in a slope, without a cut.
		for b: Dictionary in _bridges:
			var inside: float = minf(s-float(b.start),float(b.end)-s)
			if inside>0.0: at.y = level-lerpf(1.2,14.0+distance*0.20,smoothstep(0.0,20.0,inside+distance*0.35))
			elif inside>-28.0: at.y = lerpf(at.y,minf(at.y,level-7.0-distance*0.12),smoothstep(-28.0,0.0,inside)*smoothstep(2.0,16.0,distance))
	# Keep the hillside underneath the alternate road corridor rather than
	# letting the main terrain cross through its rendered road surface.
	var branch: Dictionary = _branch_at(s)
	if not branch.is_empty() and side==float(branch.detour_side) and absf(_branch_offset(s,branch))>7.0: at.y = minf(at.y,level-0.45)
	return at

func _strip_color(strip: Roadside.Strip, layer: int, mid: float) -> Color:
	# Layers: 0 and 1 the ground a truck drives on, 2 the solid face, 3 and 4 the land behind.
	if strip.yard: return Color(_region.road).lightened(0.10) if layer<2 else Color("#8d8b84")
	var ground: Color = Color(_region.earth)
	match region_id:
		2,8: ground = Color(_region.road).lightened(0.16)
		3: ground = Color("#5f6b3c")
		6: ground = Color("#d3bf8c")
		7: ground = Color(_region.shoulder)
	if strip.water and layer<2: return ground.darkened(0.18 if layer==1 else 0.05)
	if layer<2: return ground.lightened(0.05 if (int(mid/10.0)+layer)%2==0 else 0.0)
	if layer==2:
		match str(roadside.style.face):
			"wall": return Color("#a39a8d") if region_id==2 else Color("#8f8d86")
			"stone": return Color("#a59a80")
			"bank": return Color("#6d5638") if region_id==3 else Color("#5b5a34")
		return Color(_region.rock).darkened(0.10)
	return Color(_region.rock).lerp(Color(_region.earth),0.35) if layer==3 and str(roadside.style.face)=="rock" else Color(_region.earth)

## Ditches and rivers that are part of the land mesh: brown-green beside real ground.
func _painted_water(plain: Color) -> Color: return Color("#718b80") if GroundLook.has(region_id) else plain

func _road_color(s: float) -> Color:
	var color_value: Color = Color(_region.road)
	var variation: float = sin(s/87.0)+0.6*sin(s/31.0)
	if region_id==4 and variation>0.88: color_value=color_value.lightened(0.18)
	elif region_id in [3,9] and variation>0.8: color_value=color_value.darkened(0.14)
	elif region_id==1 and variation>0.92: color_value=color_value.lightened(0.12)
	if _is_bridge(s):
		if region_id==3: color_value=Color("#795b3f").lightened(0.06 if int(s/5.0)%2==0 else 0.0)
		else: color_value=Color("#656762")
	var bay: Dictionary=_turning_bay_at(s)
	if not bay.is_empty(): color_value=color_value.lightened(0.10*_bay_blend(s,bay))
	return color_value*(0.98+0.025*sin(s/20.0))

func _terrain_color(s: float, side: float, layer: int) -> Color:
	if layer==0: return Color(_region.shoulder)
	if region_id==0 and near_cliff(s): return Color(_region.rock)
	if region_id==5 and layer>1:
		return Color("#b2a65e") if (int(s/35.0)+layer)%3==0 else Color("#76974c")
	if region_id in [2,8]: return Color(_region.earth).darkened(0.04 if layer==1 else 0.0)
	if region_id==6 and side>0 and layer>=3: return Color("#818878")
	if absf(_hill(s,side))>0.65 and layer>1: return Color(_region.rock)
	return Color(_region.earth)

func _add_bypass_section(st: SurfaceTool,land: SurfaceTool,s0: float,s1: float,bridge: Dictionary) -> void:
	var id: int=int(bridge.id)
	var p0: Dictionary=pose(s0,id); var p1: Dictionary=pose(s1,id)
	var w0: float=float(p0.width)*0.5; var w1: float=float(p1.width)*0.5
	var offset0: float=absf(_branch_offset(s0,bridge)); var offset1: float=absf(_branch_offset(s1,bridge))
	if maxf(offset0,offset1)<0.25: return
	var road_color: Color=Color(_region.road).lerp(Color(_region.shoulder),0.3)
	_quad(st,_point(s0,-w0,0.04,id),_point(s0,w0,0.04,id),_point(s1,-w1,0.04,id),_point(s1,w1,0.04,id),road_color)
	if int(s0/SAMPLE_STEP)%2==0 and maxf(offset0,offset1)>8.0:
		_quad(st,_point(s0,-0.08,0.07,id),_point(s0,0.08,0.07,id),_point(s1-1.2,-0.08,0.07,id),_point(s1-1.2,0.08,0.07,id),Color("#dfcf9a"))
	for side_value in [-1.0,1.0]:
		var side: float=float(side_value)
		_quad(st,_point(s0,side*w0,0.04,id),_point(s0,side*(w0+0.9),-0.12,id),_point(s1,side*w1,0.04,id),_point(s1,side*(w1+0.9),-0.12,id),Color(_region.shoulder))
		# Graded embankments under the separated route. At the merge, blend
		# into the same widened junction without a wall across its surface.
		if minf(offset0,offset1)>11.0:
			var bank_depth: float=12.0 if _is_bridge((s0+s1)*0.5) else 4.0
			var real: bool = GroundLook.has(region_id)
			_quad(land if real else st,_point(s0,side*(w0+0.9),-0.12,id),_point(s0,side*(w0+8.0),-bank_depth,id),_point(s1,side*(w1+0.9),-0.12,id),_point(s1,side*(w1+8.0),-bank_depth,id),GroundLook.land(Color(_region.shoulder)) if real else Color(_region.earth).darkened(0.12))

func _add_river_section(st: SurfaceTool,s0: float,s1: float,bridge: Dictionary) -> void:
	# Turquoise water between steep banks. The bypass bends around a short
	# channel end/embankment rather than crossing the restricted deck.
	var side: float=float(bridge.detour_side)
	var water_y: float=-11.8 if region_id in [2,5,8] else -17.0
	var a: float=-side*92.0; var b: float=side*52.0
	var bank: Color = Color(_region.rock)
	if GroundLook.has(region_id): bank = GroundLook.land(Color(_region.shoulder))
	_quad(st,_point(s0,a,water_y),_point(s0,b,water_y),_point(s1,a,water_y),_point(s1,b,water_y),_painted_water(Color("#467e94")))
	_quad(st,_point(s0,a,water_y),_point(s0,a*1.2,-5.0),_point(s1,a,water_y),_point(s1,a*1.2,-5.0),bank)
	_quad(st,_point(s0,b,water_y),_point(s0,b+side*16.0,-5.0),_point(s1,b,water_y),_point(s1,b+side*16.0,-5.0),bank)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color_value: Color) -> void:
	var safe_color := color_value
	safe_color.a = color_value.a if color_value.a in [0.0,GroundLook.YARD] else 1.0 # land and yards, see GroundLook
	st.set_color(safe_color); st.add_vertex(a)
	st.set_color(safe_color); st.add_vertex(b)
	st.set_color(safe_color); st.add_vertex(c)

## A piece of land: a real surface where the region has one (GroundLook), the plain colour elsewhere.
func _land_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color) -> void:
	_quad(st,a,b,c,d,GroundLook.land(color_value))

## The cut bank behind a strip: a and c are its foot. The surface knows how high it is, for the sand on it.
## Bare rock of a cliff: its own slope decides, not the soft shading, and the picture is laid on from the side.
func _rock_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color) -> void:
	st.set_uv(Vector2(1.0,0.5)); _quad(st,a,b,c,d,GroundLook.land(color_value)); st.set_uv(Vector2.ZERO)

func _bank_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color) -> void:
	st.set_color(color_value)
	for v: Array in [[a,0.0],[c,0.0],[b,1.0],[b,1.0],[c,0.0],[d,1.0]]: st.set_uv(Vector2(1.0,v[1])); st.add_vertex(v[0])
	st.set_uv(Vector2.ZERO)

## Trodden ground of a yard; at both ends of the yard it runs out into the land without a line.
func _yard_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color, strip: Roadside.Strip, i: int) -> void:
	var one := Color(color_value.r,color_value.g,color_value.b,GroundLook.YARD if i>strip.first else 0.0); var two := Color(one.r,one.g,one.b,GroundLook.YARD if i+1<strip.last else 0.0)
	if not GroundLook.has(region_id): one.a = GroundLook.YARD; two.a = GroundLook.YARD
	for v: Array in [[a,one],[c,two],[b,one],[b,one],[c,two],[d,two]]: st.set_color(v[1]); st.add_vertex(v[0])

## 1 where the road has edges to gather sand at, 0 in a crossing.
func _road_edges(s: float) -> float:
	var open: float = 1.0
	for m: Dictionary in mouths: open = minf(open,clampf((absf(s-float(m.s))-22.0)/12.0,0.0,1.0))
	return open

## How broken the road looks: the same places where RoadSurface makes it feel broken.
func _road_worn(s: float) -> float:
	return 1.0 if GroundLook.has(region_id) and str(SurfaceProfile.sample(_main_pose(s),s,region_id,0).name)=="damaged_asphalt" else 0.0

## A piece of road from edge to edge: the surface knows how far it is to the side, -1 to 1, and how worn it is.
func _road_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color, s0: float, s1: float) -> void:
	st.set_color(color_value)
	var e0: float = _road_edges(s0); var e1: float = _road_edges(s1); var w0: float = _road_worn(s0); var w1: float = _road_worn(s1)
	var sides: Array[float] = [-1.0,-1.0,1.0,1.0,-1.0,1.0]; var k: int = 0
	for p: Vector3 in [a,c,b,b,c,d]: var start: bool = k in [0,2,3]; st.set_uv(Vector2(sides[k]*(e0 if start else e1),w0 if start else w1)); st.add_vertex(p); k += 1
	st.set_uv(Vector2.ZERO)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color_value: Color) -> void:
	# Godot's front-face winding is clockwise. Culling is intentionally off
	# to keep both sides of mountain cut faces visible.
	_triangle(st, a, c, b, color_value)
	_triangle(st, b, c, d, color_value)

func _offset_range_quad(st: SurfaceTool, s0: float, s1: float, side0: float, side1: float, height: float, color_value: Color) -> void:
	_quad(st, _point(s0, side0, height), _point(s0, side1, height), _point(s1, side0, height), _point(s1, side1, height), color_value)

func _new_chunk(chunk_index: int) -> Node3D:
	var chunk := Node3D.new()
	chunk.name = "RoadChunk_%02d" % chunk_index
	return chunk

## A whole chunk at once.
func _build_chunk(chunk_index: int) -> Node3D:
	var chunk: Node3D = _new_chunk(chunk_index)
	_fill_chunk(chunk_index,chunk,false)
	return chunk

## With spread the work stops after each piece and goes on in the next frame. Every stop checks
## _building: a chunk that was dropped in the meantime is no longer in it.
func _fill_chunk(chunk_index: int, chunk: Node3D, spread: bool) -> void:
	var ticket: int = chunk.get_instance_id()
	var start: float = float(chunk_index) * CHUNK_LENGTH
	var end: float = minf(start + CHUNK_LENGTH, drawn_length())
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_VALUE + chunk_index * 1931 + region_id * 105563
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES); geometry.set_uv(Vector2.ZERO)
	var road_top:=SurfaceTool.new()
	road_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var structures: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var homes := SceneKit.new(); homes.real = RealModels.table(region_id)
	var near_batches: Dictionary = {"trees":trees,"trunks":trunks,"rocks":rocks,"structures":structures,"roofs":roofs,"homes":homes}
	var ends: Array[Transform3D] = []
	var edges: SurfaceTool = geometry
	if _real_road: edges = SurfaceTool.new(); edges.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tufts: Array[Transform3D] = []
	var sections: int = int(round((end - start) / SAMPLE_STEP))
	for i in range(sections):
		if spread and _slice_used():
			await _slice
			if not _building.has(ticket): return
		var s0: float = start + float(i) * SAMPLE_STEP
		var s1: float = s0 + SAMPLE_STEP
		var mid: float = (s0 + s1) * 0.5
		var i0: int = roundi(s0/SAMPLE_STEP)
		var p0: Dictionary = pose(s0)
		var p1: Dictionary = pose(s1)
		var w0: float = float(p0["width"]) * 0.5
		var w1: float = float(p1["width"]) * 0.5
		# A broken edge: paving is missing on the side of the drop.
		var l0: float = w0-roadside.bite(i0,-1.0); var l1: float = w1-roadside.bite(i0+1,-1.0); var r0: float = w0-roadside.bite(i0,1.0); var r1: float = w1-roadside.bite(i0+1,1.0)
		_road_quad(road_top, _point(s0, -l0), _point(s0, r0), _point(s1, -l1), _point(s1, r1), _road_color(mid), s0, s1)
		if region_id==0 and ice_at(mid)>0.0:
			# A thin sheet with ragged edges, grey like the road under it.
			for k in 8:
				var u0: float = lerpf(s0,s1,float(k)*0.125); var u1: float = u0+SAMPLE_STEP*0.125; var x: Array[float] = []
				for u: float in [u0,u1]: for side: float in [-1.0,1.0]: x.append(side*w0*minf(0.93,pow(ice_at(u),0.6)*(0.78+0.13*sin(u*1.7+side)+0.09*sin(u*4.3+side*2.0))))
				_quad(geometry,_point(u0,x[0],0.022),_point(u0,x[1],0.022),_point(u1,x[2],0.022),_point(u1,x[3],0.022),Color(0.58,0.63,0.66)*(0.96+0.05*sin(u0*2.1)))
		var hazard:Dictionary=hazard_at(mid)
		if not hazard.is_empty() and float(hazard.center)>=s0 and float(hazard.center)<s1 and not _is_bridge(float(hazard.center)):
			var hs:float=float(hazard.center)
			var half:float=float(hazard.width)*0.5
			var hw:float=float(pose(hs).width)*0.5-0.3
			if str(hazard.kind)=="speed breaker":
				_offset_range_quad(geometry,hs-half,hs+half,-hw,hw,0.029,Color("554b42"))
				for stripe in range(6):
					var left:float=lerpf(-hw,hw,float(stripe)/6.0)
					_offset_range_quad(geometry,hs-half,hs+half,left,left+hw/7.0,0.033,Color("dbbd62"))
			else:
				# Drawn where the wheels feel it: one side of the road, so it can be avoided.
				var hole:float=Suspension.pothole_lateral(hazard)
				var reach:float=Suspension.POTHOLE_HALF_WIDTH
				_offset_range_quad(geometry,hs-half,hs+half,maxf(-hw,hole-reach),minf(hw,hole+reach),0.027,Color("373b3b"))
				_offset_range_quad(geometry,hs-half*0.6,hs+half*0.6,maxf(-hw,hole-reach*0.72),minf(hw,hole+reach*0.72),0.032,Color("1f2325"))
		# Compact dashed centreline (one dash for every two samples).
		var turning_bay: Dictionary=_turning_bay_at(mid)
		if int(s0 / SAMPLE_STEP) % 2 == 0 and _is_paved() and (turning_bay.is_empty() or _bay_blend(mid,turning_bay)<0.98):
			_offset_range_quad(geometry, s0 + 0.6, s1 - 1.0, -0.07, 0.07, 0.023, Color(0.91, 0.80, 0.40))
			if race_road and minf(w0,w1)>5.2: for lane: float in [-0.49,0.49]: _offset_range_quad(geometry,s0+0.9,s1-1.3,lane*w0-0.06,lane*w0+0.06,0.023,Color(0.84,0.85,0.80))
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			if roadside.is_mouth(i0,side): continue
			var edge0: float = side * (w0 - 0.13)
			var edge1: float = side * (w1 - 0.13)
			var lost: float = maxf(roadside.bite(i0,side),roadside.bite(i0+1,side))
			if _is_paved() and lost<=0.0: _quad(geometry, _point(s0, edge0 - 0.045, 0.021), _point(s0, edge0 + 0.045, 0.021), _point(s1, edge1 - 0.045, 0.021), _point(s1, edge1 + 0.045, 0.021), Color(0.84, 0.85, 0.80))
			# Shoulder and layered low-poly terrain. Bridge shoulders stay on the deck.
			var near_strip: Roadside.Strip = roadside.strip_at(i0,side) if roadside.strip_at(i0,side)!=null else roadside.strip_at(i0+1,side)
			if near_strip==null:
				if roadside.is_cliff(i0): _land_quad(geometry,_point(s0,side*(w0-roadside.bite(i0,side))),_terrain_point(s0,side,0),_point(s1,side*(w1-roadside.bite(i0+1,side))),_terrain_point(s1,side,0),Color(_region.shoulder))
				else: _land_quad(geometry, _point(s0, side * w0), _point(s0, side * (w0 + 0.8), -0.18), _point(s1, side * w1), _point(s1, side * (w1 + 0.8), -0.18), Color(_region.shoulder))
			else:
				var e0: Vector3 = _terrain_point(s0,side,0); var e1: Vector3 = _terrain_point(s1,side,0)
				if near_strip.yard: _yard_quad(geometry,_point(s0,side*w0),e0,_point(s1,side*w1),e1,_strip_color(near_strip,0,mid),near_strip,i0)
				elif near_strip.walk: _quad(geometry,_point(s0,side*w0),e0,_point(s1,side*w1),e1,Color("#8f8d88"))
				else: _land_quad(geometry,_point(s0,side*w0),e0,_point(s1,side*w1),e1,Color(_region.shoulder))
			if not _is_bridge(mid):
				for layer_index in range(5):
					var a: Vector3 = _terrain_point(s0, side, layer_index)
					var b: Vector3 = _terrain_point(s0, side, layer_index + 1)
					var c: Vector3 = _terrain_point(s1, side, layer_index)
					var d: Vector3 = _terrain_point(s1, side, layer_index + 1)
					var noise: float = 0.91 + 0.13 * rng.randf()
					var terrain_color: Color = _terrain_color(mid,side,layer_index)
					if near_strip!=null: terrain_color = _strip_color(near_strip,layer_index,mid)
					if near_strip!=null and near_strip.yard and layer_index<2: _yard_quad(geometry,a,b,c,d,terrain_color*noise,near_strip,i0)
					elif near_strip!=null and near_strip.walk and layer_index<2 and roadside.is_open(i0,side): pass # _add_walk draws it
					elif near_strip!=null and near_strip.walk: _land_quad(geometry,a,b,c,d,_terrain_color(mid,side,layer_index)*noise)
					elif near_strip!=null and layer_index==2: _bank_quad(geometry,a,b,c,d,GroundLook.land(terrain_color*noise))
					elif layer_index<4 and GroundLook.has(region_id) and roadside.is_cliff(i0): _rock_quad(geometry,a,b,c,d,terrain_color*noise)
					else: _land_quad(geometry, a, b, c, d, terrain_color * noise)
			else:
				# Visible deck side / structure without collision overhead.
				_quad(geometry, _point(s0, side * (w0 + 0.8), -0.18), _point(s0, side * (w0 + 0.8), -0.9), _point(s1, side * (w1 + 0.8), -0.18), _point(s1, side * (w1 + 0.8), -0.9), Color(0.5, 0.49, 0.44))
			if roadside.has_edge(i0,side) and not roadside.on_wall(i0,side) and not _is_tunnel(mid):
				if roadside.has_walks() and not _is_bridge(mid) and not roadside.is_steep(i0,side): _add_wall(geometry,_point(s0,side*(w0+Roadside.EDGE)),_point(s1,side*(w1+Roadside.EDGE)),Vector3(p0.right)*side,roadside.wall_kind(i0,side))
				else: _add_edge(edges,posts,s0,s1,side*(w0+Roadside.EDGE),side*(w1+Roadside.EDGE),side,0)
			if near_strip!=null: _add_strip_details(geometry,ends,tufts,near_strip,i0,side,rng)
		if _is_tunnel(mid):
			_add_tunnel_section(geometry, s0, s1, w0, w1)
		var bridge: Dictionary = _bridge_at(mid)
		if not bridge.is_empty():
			_add_river_section(geometry,s0,s1,bridge)
			if RealModels.BRIDGES.has(region_id):
				if absf(s0-float(bridge.start))<SAMPLE_STEP*0.5: chunk.add_child(RealModels.bridge(region_id,_point(float(bridge.start),0.0),_point(float(bridge.end),0.0)))
			elif int(s0)%20==0:
				_add_box(chunk,Vector3(float(bridge.width)+1.0,17.0,1.3),_point(s0,0,-8.7),_wood_material if region_id==3 else _rock_material,float(atan2(Vector3(p0.forward).x,-Vector3(p0.forward).z)))
		var branch: Dictionary = _branch_at(mid)
		if not branch.is_empty():
			_add_bypass_section(road_top,geometry,s0,s1,branch)
			for side: float in [-1.0,1.0]:
				if roadside.bypass_edge(i0,side):
					var id: int=int(branch.id)
					_add_edge(edges,posts,s0,s1,side*(float(pose(s0,id).width)*0.5+Roadside.EDGE),side*(float(pose(s1,id).width)*0.5+Roadside.EDGE),side,id)
		# Urban lane mouths and crosswalks provide visual context without extra
		# physics nodes. Main route and true bypasses remain the driveable graph.
		# A crossing in front of every settlement, where people go over (road_life.gd).
		if _is_paved(): for h: Dictionary in hamlets():
			var across: float = float(h.s)+RoadLife.ZEBRA+0.5
			if across>=s0 and across<s1:
				for k in int(w0*2.0/0.95):
					var x: float = -w0+0.3+float(k)*0.95
					_quad(geometry,_point(across-1.7,x,0.024),_point(across-1.7,x+0.48,0.024),_point(across+1.7,x,0.024),_point(across+1.7,x+0.48,0.024),Color("#cbcfcb"))
		if road_id==0 and region_id in [2,8] and int(s0)%400==0 and branch.is_empty() and turning_bay.is_empty():
			for k in range(5):
				var stripe: float=-w0+0.4+float(k)*w0*0.4
				_quad(geometry,_point(s0,stripe,0.04),_point(s0,stripe+0.45,0.04),_point(s1,stripe,0.04),_point(s1,stripe+0.45,0.04),Color("#cbcfcb"))
			for side_value in ([] if _real_road else [-1.0,1.0]): # a painted lane that led nowhere
				var side: float=float(side_value)
				if roadside.strip_at(i0,side)!=null or roadside.strip_at(i0+1,side)!=null: continue
				_quad(geometry,_point(s0,side*w0,-0.01),_point(s0,side*(w0+27.0),-0.14),_point(s1+4.0,side*w1,-0.01),_point(s1+4.0,side*(w1+27.0),-0.14),Color(_region.road))
		_scatter(i,s0,mid,near_batches,rng)
	if chunk_index==0:
		if has_start_wall(): _add_end_yard(geometry,road_top,0.0,-1.0)
		else: _add_mouth(geometry,road_top,posts,false)
	if chunk_index==_chunk_count-1 and drawn_length()==total_length:
		if has_end_wall(): _add_end_yard(geometry,road_top,total_length,1.0)
		else: _add_mouth(geometry,road_top,posts,true)
	for g: Dictionary in roadside._gores:
		var gs: float = float(g.station)*SAMPLE_STEP
		if gs>=start and gs<end: _add_gore(geometry,g,gs)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	geometry.generate_normals()
	geometry.set_material(_geometry_material)
	var road := MeshInstance3D.new()
	road.name = "RoadTerrainMarkings"
	road.mesh = geometry.commit()
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(road)
	if _real_road and edges.commit_to_arrays()[Mesh.ARRAY_VERTEX]!=null and not (edges.commit_to_arrays()[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		edges.generate_normals(); edges.generate_tangents(); edges.set_material(RealModels.road_stuff())
		var rail := MeshInstance3D.new(); rail.name = "RoadEdges"; rail.mesh = edges.commit(); rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if rail.mesh.get_surface_count()>0: chunk.add_child(rail)
		else: rail.free()
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	road_top.generate_normals()
	road_top.set_material(_road_material)
	var surface_mesh:=MeshInstance3D.new()
	surface_mesh.name="WeatherReactiveRoad"
	surface_mesh.mesh=road_top.commit()
	surface_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(surface_mesh)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_multimesh(chunk, "GuardPosts", _post_mesh, posts)
	_add_multimesh(chunk, "Trees", _foliage_mesh, trees)
	if not RealModels.STRIP.has(region_id): _add_multimesh(chunk, "TreeTrunks", _trunk_mesh, trunks) # real trees bring their own
	if region_id==0 and not trees.is_empty():
		_add_multimesh(chunk,"PineImpostors",_pine_impostor,trees)
		# Chunk-local visibility ranges avoid per-tree processing.
		for name_value in ["Trees","TreeTrunks"]:
			var near_batch:GeometryInstance3D=chunk.get_node_or_null(name_value)
			if near_batch: near_batch.visibility_range_end=145.0
		var medium_batch:GeometryInstance3D=chunk.get_node_or_null("PineImpostors")
		if medium_batch:
			medium_batch.visibility_range_begin=145.0
			medium_batch.visibility_range_end=490.0
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_multimesh(chunk, "RockInstances", _rock_mesh, rocks)
	_add_multimesh(chunk,"EdgeEnds",_end_mesh,ends)
	_add_multimesh(chunk,"GrassTufts",_tuft_mesh,mixed(tufts))
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_strip_things(chunk,int(start/SAMPLE_STEP),int(end/SAMPLE_STEP))
	_surroundings(chunk,start,end)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	_add_multimesh(chunk,"RegionalStructures",_prop_mesh,structures)
	_add_multimesh(chunk,"StructureRoofs",_roof_mesh,roofs); homes.flush(chunk,"Homes",360.0)
	for bridge: Dictionary in _bridges:
		for mark in [float(bridge.branch_start)-45.0,float(bridge.start)-45.0,float(bridge.branch_end)-35.0]:
			if float(mark)>=start and float(mark)<end: _add_bridge_sign(chunk,float(mark),bridge)
	for bay: Dictionary in _turning_bays:
		if not mouth_near(float(bay.center),60.0).is_empty(): continue # a junction has its own signs
		for mark in [float(bay.start)-24.0,float(bay.end)+24.0]:
			if float(mark)>=start and float(mark)<end: _add_turning_bay_sign(chunk,float(mark),bay)
	for checkpoint: float in _checkpoints:
		if checkpoint >= start and checkpoint < end:
			_add_checkpoint(chunk, checkpoint)
	if road_id==0 and chunk_index == 0:
		_add_depot(chunk, 38.0, false)
	if road_id==0 and chunk_index == _chunk_count - 1:
		_add_depot(chunk, total_length-55.0, true)
	_add_small_signs(chunk,start,end)
	_add_pictures(chunk,start,end)
	if spread and _slice_used():
		await _slice
		if not _building.has(ticket): return
	Hamlets.build(self,chunk,start,end)
	for place: Dictionary in map.place_on(road_id):
		if float(place.s)>=start and float(place.s)<end: _add_place(chunk,place)
	for m: Dictionary in mouths:
		for way: float in [-1.0,1.0]:
			var mark: float = float(m.s)+way*62.0
			if mark>=start and mark<end: _add_junction_sign(chunk,mark,m,-way)
	if spread:
		# These two are the heaviest single pieces, so each gets a frame of its own.
		await _slice
		if not _building.has(ticket): return
		_add_ground_shape(chunk)
		await _slice
		if not _building.has(ticket): return
		_apply_chunk_quality(chunk)
		_building.erase(ticket)

func _add_mouth(_st: SurfaceTool, _top: SurfaceTool, _posts: Array[Transform3D], _tail: bool) -> void: pass

func _is_paved() -> bool: return true

func _surroundings(_chunk: Node3D, _start: float, _end: float) -> void: pass

func _half_at(s: float) -> float:
	return _widths[clampi(roundi(s/SAMPLE_STEP),0,_widths.size()-1)]*0.5

## The building and the yard goods of a stop, and its name on a board.
## Everything of one place hangs under its own node, named by the id of the place, so that it can be changed alone.
func _add_place(chunk: Node3D, place: Dictionary) -> void:
	var s: float = float(place.s); var side: float = float(place.side)
	if str(place.kind)=="gate": _add_gate(chunk,s); return
	var own := Node3D.new(); own.name = "Place_%d"%int(place.id); own.set_meta("place",int(place.id)); chunk.add_child(own); chunk = own
	var kit := SceneKit.new(); kit.ground = _geometry_material if GroundLook.has(region_id) else null; kit.real = RealModels.table(region_id); kit.spot(_point(s,side*_half_at(s)),Vector3(_main_pose(s).right)*side)
	if str(place.kind)=="service": kit.basis = ServiceHall.frame(self,place).basis
	Places.build(kit,place); kit.flush(chunk,"Place",520.0)
	if str(place.kind)=="pump":
		_add_fuel_prices(chunk,s,side)
		if RealModels.table(region_id).has("buildings/fuel_station"): chunk.add_child(PumpLight.make(kit.origin,kit.basis))
	_add_place_sign(chunk,s,side,Places.title(str(place.kind)))

## Takes one place away and, unless `gone`, builds it again. False when its piece of road is not drawn now.
func rebuild_place(id: int, gone: bool = false) -> bool:
	var place: Dictionary = map.places[id]; var chunk: Node = _active_chunks.get(int(float(place.s)/CHUNK_LENGTH)) if int(place.road)==road_id else null
	var old: Node = chunk.get_node_or_null("Place_%d"%id) if chunk!=null else null
	if old==null: return false
	chunk.remove_child(old); old.free()
	if not gone: _add_place(chunk,place)
	return true

## Prices in the three dark windows of the owner's fuel sign, in rupees as beside a real road. The pump itself takes coins (MountainEconomy.LITRE_PRICE).
func _add_fuel_prices(parent: Node3D, s: float, side: float) -> void:
	if OwnPicture.path("fuel_station_sign")=="": return
	var away: Vector3 = Vector3(_main_pose(s).right)*side; away.y = 0.0; away = away.normalized(); var along: Vector3 = Vector3.UP.cross(away); var at: Vector3 = _point(s,side*_half_at(s))
	var label := Label3D.new(); label.text = "₹%.2f\n₹%.2f\nFREE" % [101.4+0.37*float(region_id),88.6+0.29*float(region_id)]; label.font = RoadSign._letters(); label.font_size = 64; label.outline_size = 0; label.modulate = Color("#ffb52e"); label.double_sided = false; label.shaded = false
	var pitch: float = Places.FUEL_BOARD.w*0.2266; label.pixel_size = pitch*0.46/64.0; label.line_spacing = pitch/label.pixel_size-label.font.get_height(64); label.visibility_range_end = 90.0
	label.rotation.y = atan2(-away.x,-away.z); label.position = at+along*(Places.FUEL_BOARD.x-Places.FUEL_BOARD.w*0.23)+Vector3.UP*(Places.FUEL_BOARD.y-Places.FUEL_BOARD.w*0.127)+away*(Places.FUEL_BOARD.z-0.03); parent.add_child(label)

## The board over the mouth of a tunnel, with the region that lies behind it, and one on the way there.
func _add_gate(chunk: Node3D, _s: float) -> void:
	var mouth: float = drawn_length(); var p: Dictionary = pose(mouth)
	var name_value: String = str(Catalog.REGIONS[int(map.roads[road_id].gate)].name)
	_add_sign(chunk,_point(mouth-0.75,0.0,TunnelPortal.SIGN_Y),atan2(-Vector3(p.forward).x,-Vector3(p.forward).z),"tunnel",Vector2(17.2,2.1),[["",name_value,""]],[],0.0,400.0)
	var s: float = mouth-150.0; var q: Dictionary = pose(s); var side: float = -(float(q.width)*0.5+3.4)
	_add_sign(chunk,_point(s,side,3.1),atan2(-Vector3(q.forward).x,-Vector3(q.forward).z),"direction",Vector2(4.4,1.9),[["",name_value,""],["","150 m",""]],[-1.5,1.5],3.4)

## A written board; yaw turns its front to the reader. All of them go through road_sign.gd, which makes the words fit.
func _add_sign(parent: Node3D, at: Vector3, yaw: float, kind: String, size: Vector2, words: Array, legs: Array, foot: float, reach: float = 300.0) -> void:
	if _put_off(_add_sign.bind(parent,at,yaw,kind,size,words,legs,foot,reach)): return
	var board: RoadSign = RoadSign.make(kind,size,words,legs,foot,reach); board.position = at; board.rotation.y = yaw; parent.add_child(board)

## The name of a stop beside the road, just before its yard, readable from both ways.
func _add_place_sign(parent: Node3D, s: float, side: float, name_value: String) -> void:
	var at: float = s
	for y: Array in yard_spans():
		if signf(float(y[0]))==signf(side) and s>=float(y[1])*SAMPLE_STEP-1.0 and s<=float(y[2])*SAMPLE_STEP+1.0: at = float(y[1])*SAMPLE_STEP-3.0
	at = clampf(at,2.0,total_length-2.0); var f: Vector3 = pose(at).forward
	_add_sign(parent,_point(at,side*(_half_at(at)+2.3),2.35),atan2(-f.x,-f.z),"place",Vector2(3.2,0.8),[["",name_value,""]],[-1.65,1.65],2.7,220.0)

## A green board before a junction with the name of the road that turns off there.
func _add_junction_sign(chunk: Node3D, s: float, mouth: Dictionary, way: float) -> void:
	# way: +1 for a truck that drives with rising metres. A crossing has both roads on one board.
	var both: Array = mouths.filter(func(m: Dictionary) -> bool: return absf(float(m.s)-float(mouth.s))<14.0)
	if both[0]!=mouth: return
	var side: float = way; var p: Dictionary = pose(s); var f: Vector3 = p.forward
	var lat: float = -side*(_half_at(s)+2.6) if roadside.strip_at(roundi(s/SAMPLE_STEP),side)!=null else side*(_half_at(s)+2.6)
	var yaw: float = atan2(-f.x,-f.z)
	var words: Array = []
	for m: Dictionary in both:
		var road_name: String = str(map.roads[int(m.other)].name)
		words.append(["",road_name,"  →"] if float(m.side)*way>0.0 else ["←  ",road_name,""])
	_add_sign(chunk,_point(s,lat,3.3),yaw if way>0.0 else yaw+PI,"direction",Vector2(4.6,1.5 if both.size()==1 else 1.9),words,[-1.6,1.6],3.6)

## Trees, rocks and houses beside one 5 m piece of road.
func _scatter(i: int, s0: float, mid: float, out: Dictionary, rng: RandomNumberGenerator) -> void:
	var trees: Array[Transform3D] = out.trees; var trunks: Array[Transform3D] = out.trunks; var rocks: Array[Transform3D] = out.rocks
	var homes: SceneKit = out.homes; var structures: Array[Transform3D] = out.structures; var roofs: Array[Transform3D] = out.roofs
	var i0: int = roundi(s0/SAMPLE_STEP); var p0: Dictionary = pose(s0)
	var turning_bay: Dictionary = _turning_bay_at(mid); var branch: Dictionary = _branch_at(mid)
	# Sparse deterministic scenery instance batches; no individual scene nodes.
	if i % (2 if region_id in [3,9] else 4) == 0 and not near_hamlet(mid) and not near_cliff(mid) and not _near_picture(mid) and not _is_bridge(mid) and not _is_tunnel(mid) and turning_bay.is_empty():
		for side_value in [-1.0, 1.0]:
			var side: float = float(side_value)
			var layer: int = rng.randi_range(1, 3)
			var strip_here: Roadside.Strip = roadside.strip_at(i0,side) if roadside.strip_at(i0,side)!=null else roadside.strip_at(i0+1,side)
			var tpos: Vector3 = _terrain_point(mid, side, layer)
			if strip_here!=null:
				if strip_here.yard: continue
				tpos = _terrain_point(s0,side,3).lerp(_terrain_point(s0,side,4),0.12+0.25*float(layer-1))
			if not branch.is_empty() and side==float(branch.detour_side): continue
			if region_id==6 and side>0.0: continue
			if region_id in [2,8,5] and i%(4 if region_id!=5 else 8)==0:
				if _near_picture(mid,24.0): continue
				var building_pos: Vector3=_natural_point(_main_pose(mid),mid,side,3)
				var dims: Vector3=Vector3(rng.randf_range(8,15),rng.randf_range(14,32) if region_id==2 else rng.randf_range(5,10),rng.randf_range(8,19))
				if region_id==5: dims=Vector3(5.5,3.7,6.5)
				if region_id==8: dims=Vector3(13.0,5.5,19.0)
				if region_id==5 and _real_road:
					homes.spot(building_pos,Vector3(p0.right)*side); homes.model("buildings/indian_village_house",rng.randf_range(-3.0,3.0),0,0,rng.randf_range(-0.25,0.25)); homes.model("nature/broadleaf_tree",7.5,0,2.0); continue
				if _real_road:
					homes.spot(building_pos-Vector3.UP*0.6,Vector3(p0.right)*side); homes.model("shape:tower" if region_id==2 else "shape:warehouse",rng.randf_range(-2.0,2.0),0,5.0); continue
				var angle: float=atan2(-Vector3(p0.forward).x,-Vector3(p0.forward).z)
				structures.append(Transform3D(Basis(Vector3.UP,angle).scaled(dims),building_pos+Vector3.UP*dims.y*0.48))
				roofs.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(dims.x*1.08,0.4,dims.z*1.08)),building_pos+Vector3.UP*dims.y))
				continue
			if rng.randf() < float(_region.tree_density) and absf(tpos.y - Vector3(p0["position"]).y) < 13.0:
				var scale_value: float = rng.randf_range(0.75, 1.65)
				var angle: float = rng.randf_range(0.0, TAU)
				var tree_basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE * scale_value)
				trees.append(Transform3D(tree_basis, tpos + Vector3.UP * 2.45 * scale_value))
				trunks.append(Transform3D(tree_basis, tpos + Vector3.UP * 0.78 * scale_value))
			else:
				var rock_scale := Vector3(rng.randf_range(0.55, 1.5), rng.randf_range(0.35, 0.95), rng.randf_range(0.45, 1.7))
				if region_id in [1,7]: rock_scale*=1.8
				rocks.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(rock_scale), tpos + Vector3.UP * 0.31))

## One 5 m piece of road edge. Its road side stands exactly on the solid line of roadside.gd.
func _add_edge(st: SurfaceTool, posts: Array[Transform3D], s0: float, s1: float, lat0: float, lat1: float, side: float, branch: int) -> void:
	var origin: Array[Vector3] = [_point(s0,lat0,0.0,branch),_point(s1,lat1,0.0,branch)]
	var out: Array[Vector3] = [(_point(s0,lat0+side,0.0,branch)-origin[0]),(_point(s1,lat1+side,0.0,branch)-origin[1])]
	var look: String = str(roadside.style.edge)
	if branch==0 and _is_bridge((s0+s1)*0.5):
		if RealModels.BRIDGES.has(region_id): return # the wall of the bridge model stands there
		look = "log" if region_id==3 else "rail"
	match look:
		"concrete": # sloped concrete block, with a yellow band in every second piece
			var body: Color = Color("#b9b6ac")
			_edge_band(st,origin,out,0.0,-0.2,0.09,0.86,body)
			_edge_band(st,origin,out,0.09,0.86,0.36,0.86,body.lightened(0.08))
			_edge_band(st,origin,out,0.36,0.86,0.52,-0.2,body.darkened(0.12))
			if int(s0/SAMPLE_STEP)%2==0: _edge_band(st,[origin[0].lerp(origin[1],0.12),origin[0].lerp(origin[1],0.88)],out,0.045,0.50,0.062,0.70,Color("#d9a93c"))
		"stone": # low stone wall
			var stone: Color = Color(_region.rock).lerp(Color("#8d8674"),0.5)*(0.92+0.10*sin(s0*1.7)); stone.a=1.0
			_edge_band(st,origin,out,0.0,-0.25,0.05,0.80,stone)
			_edge_band(st,origin,out,0.05,0.80,0.45,0.80,stone.lightened(0.14))
			_edge_band(st,origin,out,0.45,0.80,0.50,-0.4,stone.darkened(0.12))
		"log": # two thick logs on posts
			for y: float in [0.26,0.66]:
				var wood: Color = Color("#7a5a38") if y<0.5 else Color("#8d6a43")
				_edge_band(st,origin,out,0.0,y,0.0,y+0.22,wood)
				_edge_band(st,origin,out,0.0,y+0.22,0.18,y+0.22,wood.lightened(0.12))
				_edge_band(st,origin,out,0.18,y+0.22,0.18,y,wood.darkened(0.15))
			_edge_post(posts,s0,lat0+side*0.09,branch,1.75)
		_: # steel guard rail
			var steel: Color = Color(0.70,0.71,0.68)
			if _real_road: # pressed steel with two waves
				var wave: Array[Vector2] = [Vector2(0.05,0.44),Vector2(0.0,0.52),Vector2(0.07,0.63),Vector2(0.0,0.74),Vector2(0.05,0.82)]
				for k in 4: _edge_band(st,origin,out,wave[k].x,wave[k].y,wave[k+1].x,wave[k+1].y,steel,RealModels.STEEL,2)
				_edge_post(posts,s0,lat0+side*0.14,branch,1.0); return
			_edge_band(st,origin,out,0.0,0.44,0.05,0.62,steel.darkened(0.10))
			_edge_band(st,origin,out,0.05,0.62,0.0,0.82,steel)
			_edge_band(st,origin,out,0.0,0.82,0.12,0.82,steel.lightened(0.10))
			_edge_post(posts,s0,lat0+side*0.14,branch,1.0)

func _edge_band(st: SurfaceTool, origin: Array[Vector3], out: Array[Vector3], in0: float, y0: float, in1: float, y1: float, color_value: Color, layer: int = -1, wear: int = 1) -> void:
	var a: Vector3 = out[0]*in0+Vector3.UP*y0; var b: Vector3 = out[0]*in1+Vector3.UP*y1
	var c: Vector3 = out[1]*in0+Vector3.UP*y0; var d: Vector3 = out[1]*in1+Vector3.UP*y1
	if not _real_road: _quad(st,origin[0]+a,origin[0]+b,origin[1]+c,origin[1]+d,color_value); return
	if layer<0: layer = {"concrete":RealModels.CONCRETE,"stone":RealModels.STONE,"log":RealModels.WOOD}.get(str(roadside.style.edge),RealModels.WOOD)
	# Metres along the road and across it, so the photo keeps its size.
	var paint: Color = RealModels.coat(color_value,layer,wear); var v: float = y0+in0; var tall: float = absf(y1-y0)+absf(in1-in0); var long: float = (origin[1]-origin[0]).length()
	var p: Array[Vector3] = [origin[0]+a,origin[0]+b,origin[1]+c,origin[1]+d]; var uv: Array[Vector2] = [Vector2(0,v),Vector2(0,v+tall),Vector2(long,v),Vector2(long,v+tall)]
	for k: int in [0,2,1,1,2,3]: st.set_color(paint); st.set_uv(uv[k]); st.set_uv2(-Vector2.ONE); st.add_vertex(p[k])

func _edge_post(posts: Array[Transform3D], s: float, lat: float, branch: int, thick: float) -> void:
	posts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(thick,1.0,thick)),_point(s,lat,0.40,branch)))

func _add_strip_details(st: SurfaceTool, ends: Array[Transform3D], tufts: Array[Transform3D], strip: Roadside.Strip, i: int, side: float, rng: RandomNumberGenerator) -> void:
	var s0: float = float(i)*SAMPLE_STEP; var s1: float = s0+SAMPLE_STEP
	if strip.walk: _add_walk(st,strip,i,side); return
	if i==strip.first or i==strip.last:
		# A solid end block where the road edge stops, easy to see from the cab.
		var p: Dictionary = _main_pose(s0); var f: Vector3 = p.forward
		ends.append(Transform3D(Basis(Vector3.UP,atan2(-f.x,-f.z)).scaled(Vector3(0.30,1.15,0.30)),_point(s0,side*(float(p.width)*0.5+Roadside.EDGE),0.40)))
	if not roadside.is_open(i,side): return
	var a: PackedVector2Array = _strip_row(i,side); var b: PackedVector2Array = _strip_row(i+1,side)
	var w0: float = _widths[i]*0.5; var w1: float = _widths[i+1]*0.5
	if str(roadside.style.face) in ["wall","stone"] or strip.yard:
		# Top of the wall, so it reads as a block and not as a sheet.
		var cap: Color = _strip_color(strip,2,s0).lightened(0.16)
		_quad(st,_point(s0,side*(w0+a[3].x-0.02),a[3].y),_point(s0,side*(w0+a[3].x+0.32),a[3].y),_point(s1,side*(w1+b[3].x-0.02),b[3].y),_point(s1,side*(w1+b[3].x+0.32),b[3].y),cap)
		_quad(st,_point(s0,side*(w0+a[3].x+0.32),a[3].y),_point(s0,side*(w0+a[3].x+0.32),a[3].y-2.8),_point(s1,side*(w1+b[3].x+0.32),b[3].y),_point(s1,side*(w1+b[3].x+0.32),b[3].y-2.8),cap.darkened(0.25))
	if strip.water and minf(a[2].y,b[2].y)<Roadside.WATER_LEVEL:
		var y: float = Roadside.WATER_LEVEL
		_quad(st,_point(s0,side*(w0+0.8),y),_point(s0,side*(w0+a[2].x),y),_point(s1,side*(w1+0.8),y),_point(s1,side*(w1+b[2].x),y),_painted_water(Color("#4f93a8")))
	elif not strip.yard and region_id not in [2,8]:
		for k in (2 if region_id in [1,4,7] else 6):
			var u: float = rng.randf(); var s: float = s0+u*SAMPLE_STEP*0.98
			var d: float = lerpf(1.0,lerpf(a[2].x,b[2].x,u)-0.25,rng.randf())
			if d<1.0: continue
			var lat: float = side*(lerpf(w0,w1,u)+d)
			tufts.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled(Vector3.ONE*rng.randf_range(0.8,1.7)),_point(s,lat,float(roadside.ground(s,lat).h)-0.02)))

const KERB_PAINT: Array[Color] = [Color("#e0b02c"),Color("#2b2b2c")]
const WALLS_PAINT: Array[Color] = [Color("#d8cfb8"),Color("#c9a794"),Color("#c9d2cf"),Color("#d9c6a0"),Color("#bcc4b2"),Color("#b9b4aa")]

## One 5 m piece of a city footpath: painted kerb stones, slabs and the compound wall behind them.
func _add_walk(st: SurfaceTool, _strip: Roadside.Strip, i: int, side: float) -> void:
	if not roadside.is_open(i,side): return
	var a: PackedVector2Array = _strip_row(i,side); var b: PackedVector2Array = _strip_row(i+1,side); var s0: float = float(i)*SAMPLE_STEP
	var at: Callable = func(u: float, row: int, far: float) -> Vector3: # row 0 kerb foot, 1 kerb top, 2 wall
		var p: Vector2 = a[row].lerp(b[row],u); var q: Vector2 = a[1].lerp(b[1],u); return _point(s0+u*SAMPLE_STEP,side*(lerpf(_widths[i],_widths[i+1],u)*0.5+lerpf(q.x,p.x,far)),p.y)
	for k in 5: # kerb stones of a metre, yellow and black
		_quad(st,at.call(float(k)*0.2,0,1.0),at.call(float(k)*0.2,1,1.0),at.call(float(k+1)*0.2,0,1.0),at.call(float(k+1)*0.2,1,1.0),KERB_PAINT[(i*5+k)%2])
	for k in 2: # slabs, and a joint between them
		var tone: Color = Color("#b4aca0")*(0.95+0.07*sin(float(i*2+k)*2.7)); tone.a = 1.0; var u0: float = float(k)*0.5; var u1: float = u0+0.5
		_quad(st,at.call(u0,1,1.0),at.call(u0,2,1.0),at.call(u1,1,1.0),at.call(u1,2,1.0),tone)
		_quad(st,at.call(u0,2,0.0)+Vector3.UP*0.004,at.call(u0,2,1.0)+Vector3.UP*0.004,at.call(u0+0.012,2,0.0)+Vector3.UP*0.004,at.call(u0+0.012,2,1.0)+Vector3.UP*0.004,Color("#77716a"))
	_add_wall(st,at.call(0.0,2,1.0),at.call(1.0,2,1.0),Vector3(_main_pose(s0).right)*side,roadside.wall_kind(i,side))

## A low compound wall with a coping, as behind most Indian footpaths. Its road side is the solid line.
func _add_wall(st: SurfaceTool, a: Vector3, b: Vector3, away: Vector3, kind: int) -> void:
	var out: Vector3 = (b-a).cross(Vector3.UP).normalized()
	if out.dot(away)<0.0: out = -out
	var tall: Vector3 = Vector3.UP*(1.05+0.12*float(kind%3)); var body: Color = WALLS_PAINT[kind]; var deep: Vector3 = out*0.22; var low: Vector3 = Vector3.DOWN*0.5
	_quad(st,a,a+Vector3.UP*0.28,b,b+Vector3.UP*0.28,body.darkened(0.32)); _quad(st,a+Vector3.UP*0.28,a+tall,b+Vector3.UP*0.28,b+tall,body)
	_quad(st,a+tall-out*0.05,a+tall+deep+out*0.05,b+tall-out*0.05,b+tall+deep+out*0.05,body.lightened(0.25)); _quad(st,a+tall+deep,a+deep+low,b+tall+deep,b+deep+low,body.darkened(0.15))

## Trees, rocks and crates that stand inside a strip. They are solid, so every graphics
## setting shows all of them; fallen ones stay down until the next drive.
func _add_strip_things(chunk: Node3D, first: int, last: int) -> void:
	var crowns: Array[Transform3D] = []; var trunks: Array[Transform3D] = []; var rocks: Array[Transform3D] = []; var crates: Array[Transform3D] = []
	var where: Dictionary = {}
	for strip: Roadside.Strip in roadside.strips:
		if strip.last<first or strip.first>=last: continue
		for thing: Dictionary in strip.things:
			if int(thing.station)<first or int(thing.station)>=last: continue
			var id: int = int(thing.id)
			var push: Variant = roadside.broken.get(id)
			var parts: Array = _thing_parts(thing,push,1.0)
			match str(thing.kind):
				"tree": where[id]=trunks.size(); trunks.append(parts[0]); crowns.append(parts[1])
				"crate": where[id]=crates.size(); crates.append(parts[0])
				_: where[id]=rocks.size(); rocks.append(parts[0])
	if not RealModels.STRIP.has(region_id): _add_multimesh(chunk,"StripTrunks",_trunk_mesh,trunks)
	_add_multimesh(chunk,"StripCrowns",_foliage_mesh,crowns)
	_add_multimesh(chunk,"StripRocks",_rock_mesh,rocks); _add_multimesh(chunk,"StripCrates",_crate_mesh,crates)
	chunk.set_meta("things",where)

func _thing_parts(thing: Dictionary, push: Variant, fall: float) -> Array:
	var at: Vector3 = roadside.thing_position(thing); var size: float = float(thing.size)
	var turn := Basis(Vector3.UP,float(thing.yaw))
	var lean := Transform3D(Basis.IDENTITY,at)
	if push!=null:
		var dir := Vector3(push.x,0,push.y)
		var axis: Vector3 = Vector3.UP.cross(dir).normalized()
		if str(thing.kind)=="crate": lean = Transform3D(Basis(axis,fall*PI),at+dir*fall*2.6+Vector3.UP*(0.9*size*sin(PI*fall)))
		else: lean = Transform3D(Basis(axis,fall*deg_to_rad(84.0)),at)
	match str(thing.kind):
		"tree": return [lean*Transform3D(turn.scaled(Vector3.ONE*size),Vector3.UP*0.78*size),lean*Transform3D(turn.scaled(Vector3.ONE*size),Vector3.UP*2.45*size)]
		"crate": return [lean*Transform3D(turn.scaled(Vector3.ONE*0.95*size),Vector3.UP*0.47*size if push==null or fall<0.5 else Vector3.DOWN*0.47*size)]
	return [Transform3D(turn.scaled(Vector3(size,size*0.95,size)),at+Vector3.UP*0.34*size)]

## A truck hit something that gives way: it falls in the push direction and stays down.
func knock_down(id: int, push: Vector2) -> void:
	if id<0 or roadside.broken.has(id): return
	roadside.knock_down(id,push)
	_falling.append({"thing":roadside.strips[id/100].things[id%100],"push":push.normalized(),"t":0.0})

func _process(delta: float) -> void:
	if main_world==null: _build_next_piece()
	_thin_next()
	for n in range(_falling.size()-1,-1,-1):
		var f: Dictionary = _falling[n]
		f.t = minf(1.0,float(f.t)+delta*1.7)
		_show_fall(f.thing,f.push,float(f.t)*float(f.t))
		if float(f.t)>=1.0: _falling.remove_at(n)

func _show_fall(thing: Dictionary, push: Variant, fall: float) -> void:
	var chunk: Node3D = _active_chunks.get(int(float(thing.station)*SAMPLE_STEP/CHUNK_LENGTH))
	if not is_instance_valid(chunk): return
	var where: Dictionary = chunk.get_meta("things",{})
	if not where.has(int(thing.id)): return
	var parts: Array = _thing_parts(thing,push,fall)
	var names: Array = ["StripTrunks","StripCrowns"] if str(thing.kind)=="tree" else ["StripCrates"]
	for k in names.size():
		var batch: MultiMeshInstance3D = chunk.get_node_or_null(str(names[k]))
		if batch: batch.multimesh.set_instance_transform(int(where[int(thing.id)]),parts[k])

## Everything stands again at the start of a drive.
func stand_up_all() -> void:
	_ensure_route()
	_falling.clear()
	var fallen: Array = roadside.broken.keys()
	roadside.stand_up_all()
	for id: int in fallen: _show_fall(roadside.strips[id/100].things[id%100],null,0.0)

func _add_end_yard(st: SurfaceTool, road_top: SurfaceTool, at: float, way: float) -> void:
	var out: float = at+way*Roadside.END_WALL
	var w: float = float(_main_pose(at).width)*0.5
	var a: float = minf(at,out); var b: float = maxf(at,out)
	_quad(road_top,_point(a,-w),_point(a,w),_point(b,-w),_point(b,w),_road_color(at))
	for side: float in [-1.0,1.0]:
		_quad(st,_point(a,side*w),_point(a,side*(w+0.8),-0.18),_point(b,side*w),_point(b,side*(w+0.8),-0.18),Color(_region.shoulder))
		var lat: float = side*(w+Roadside.EDGE)
		_quad(st,_point(a,lat,-0.2),_point(a,lat,1.15),_point(b,lat,-0.2),_point(b,lat,1.15),Color("#9b988e"))
	# Striped wall across the end of the road.
	for k in 8:
		var x0: float = lerpf(-w-Roadside.EDGE,w+Roadside.EDGE,float(k)/8.0); var x1: float = lerpf(-w-Roadside.EDGE,w+Roadside.EDGE,float(k+1)/8.0)
		var paint: Color = Color("#d9a93c") if k%2==0 else Color("#3a3d3f")
		_quad(st,_point(out,x0,-0.3),_point(out,x0,1.15),_point(out,x1,-0.3),_point(out,x1,1.15),paint)
		_quad(st,_point(out,x0,1.15),_point(out+way*0.4,x0,1.15),_point(out,x1,1.15),_point(out+way*0.4,x1,1.15),paint.lightened(0.15))
		_quad(st,_point(out+way*0.4,x0,1.15),_point(out+way*0.4,x0,-6.0),_point(out+way*0.4,x1,1.15),_point(out+way*0.4,x1,-6.0),Color("#8d8b84"))

func _add_gore(st: SurfaceTool, g: Dictionary, s: float) -> void:
	# Round yellow cushion where the bypass and the main road part.
	var at: Vector2 = roadside.gore_point(g); var y: float = Vector3(_main_pose(s).position).y
	for k in 8:
		var a: float = TAU*float(k)/8.0; var b: float = TAU*float(k+1)/8.0
		var p := Vector3(at.x+cos(a)*0.55,y-0.3,at.y+sin(a)*0.55); var q := Vector3(at.x+cos(b)*0.55,y-0.3,at.y+sin(b)*0.55)
		_quad(st,p,p+Vector3.UP*1.4,q,q+Vector3.UP*1.4,Color("#e0ad35") if k%2==0 else Color("#34383a"))
		_triangle(st,p+Vector3.UP*1.4,q+Vector3.UP*1.4,Vector3(at.x,y+1.1,at.y),Color("#e9c25c"))

func _add_tunnel_section(st: SurfaceTool, s0: float, s1: float, w0: float, w1: float) -> void:
	# Polygonal arch with clear inner road space and open portals on both ends.
	var ends0: Array[Vector2] = [Vector2(-w0 - 0.65, 0.0), Vector2(-w0 - 0.65, 4.3), Vector2(-w0 * 0.55, 5.7), Vector2(w0 * 0.55, 5.7), Vector2(w0 + 0.65, 4.3), Vector2(w0 + 0.65, 0.0)]
	var ends1: Array[Vector2] = [Vector2(-w1 - 0.65, 0.0), Vector2(-w1 - 0.65, 4.3), Vector2(-w1 * 0.55, 5.7), Vector2(w1 * 0.55, 5.7), Vector2(w1 + 0.65, 4.3), Vector2(w1 + 0.65, 0.0)]
	for i in range(ends0.size() - 1):
		_quad(st, _point(s0, ends0[i].x, ends0[i].y), _point(s0, ends0[i + 1].x, ends0[i + 1].y), _point(s1, ends1[i].x, ends1[i].y), _point(s1, ends1[i + 1].x, ends1[i + 1].y), Color(0.30, 0.31, 0.30))

## The same places in a mixed order: a lower level shows only the first part of a list, and that has to lie along the whole road piece.
static func mixed(list: Array[Transform3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []; var n: int = list.size(); var step: int = maxi(1,int(n*0.618))
	while n>1 and _common(step,n)>1: step += 1
	for i in n: out.append(list[(i*step)%n])
	return out
static func _common(a: int, b: int) -> int: return a if b==0 else _common(b,a%b)

func _add_multimesh(parent: Node3D, name_value: String, mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in range(transforms.size()):
		batch.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = name_value
	instance.multimesh = batch
	instance.layers = 1 << (CockpitView.SMALL_LAYER-1) # not in mirrors
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _add_box(parent: Node3D, size: Vector3, origin: Vector3, material: Material, yaw: float = 0.0) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.position = origin
	instance.rotation.y = yaw
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

## A kilometre stone at the edge of the road, clear of the railing (roadside.gd EDGE), the number on both sides.
func _add_checkpoint(parent: Node3D, s: float) -> void:
	var f: Vector3 = pose(s).forward
	_add_sign(parent,_point(s,_half_at(s)+1.55,1.12),atan2(-f.x,-f.z),"stone",Vector2(0.78,1.05),[["","%d km"%roundi(s/1000.0),""]],[],1.3,160.0)

func _add_bridge_sign(parent: Node3D,s: float,bridge: Dictionary) -> void:
	var f: Vector3 = pose(s).forward; var tons: int = roundi(float(bridge.max_mass_kg)/1000.0)
	var words: Array = [["","Bypass / main road",""]]
	if s<float(bridge.branch_start): words = [["","Detour",""],["","Max %d t" % tons,"  →"]] if float(bridge.detour_side)>0.0 else [["","Detour",""],["←  ","Max %d t" % tons,""]]
	elif s<float(bridge.start): words = [["","Bridge",""],["","%d km/h · max %d t" % [roundi(float(bridge.speed_kmh)),tons],""]]
	_add_sign(parent,_point(s,_half_at(s)+3.2,2.9),atan2(-f.x,-f.z),"direction",Vector2(3.8,1.5),words,[-1.3,1.3],3.2)

## Warnings and speed limits from the owner's own sheets of signs; nothing is built until his pictures are there.
func _add_small_signs(chunk: Node3D, start: float, end: float) -> void:
	if OwnPicture.path("sign_small")=="": return
	var list: Array = [] # what, metre of the danger
	for i in range(roundi(start/SAMPLE_STEP),roundi(end/SAMPLE_STEP)):
		var s: float = float(i)*SAMPLE_STEP; var hazard: Dictionary = hazard_at(s+SAMPLE_STEP*0.5)
		if not hazard.is_empty() and str(hazard.kind)=="speed breaker" and float(hazard.center)>=s and float(hazard.center)<s+SAMPLE_STEP: list.append(["breaker",s])
	for bridge: Dictionary in _bridges: if float(bridge.start)>=start and float(bridge.start)<end: list.append(["narrow",float(bridge.start)])
	var from: float = ceilf(start/120.0)*120.0
	while from<end:
		if from>60.0 and from<total_length-60.0:
			var turn: float = angle_difference(atan2(pose(from-25.0).forward.x,pose(from-25.0).forward.z),atan2(pose(from+25.0).forward.x,pose(from+25.0).forward.z))
			if absf(turn)>0.5: list.append(["curve left" if turn>0.0 else "curve right",from-25.0])
			if absf(turn)>0.75: list.append(["40",from-55.0]) # a sharp one: slow down first
			elif absf(turn)<=0.5 and (Vector3(pose(from+30.0).position).y-Vector3(pose(from-30.0).position).y)/60.0<-0.07: list.append(["steep",from-30.0])
			elif absf(turn)<=0.5 and int(from/120.0)%4==1 and maxf(_natural_point(_main_pose(from),from,1.0,3).y,_natural_point(_main_pose(from),from,-1.0,3).y)>Vector3(pose(from).position).y+4.0: list.append(["rocks",from])
		from += 120.0
	for place: Dictionary in map.place_on(road_id):
		if float(place.s)<start or float(place.s)>=end: continue
		var kind: String = {"school":"school","clinic":"no horn","dairy":"cattle","farm":"cattle"}.get(str(place.kind),"")
		if kind!="": list.append([kind,float(place.s)-40.0])
		if kind=="school": list.append(["no horn",float(place.s)-10.0]); list.append(["40",float(place.s)-25.0])
	if str(map.roads[road_id].scenery) in ["dairyland","fields","scrub"] and start<total_length*0.4 and end>=total_length*0.4: list.append(["cattle",total_length*0.4])
	for item: Array in list:
		_small_sign(chunk,str(item[0]),float(item[1])-45.0,1.0)
		var back: String = str({"breaker":"breaker","narrow":"narrow","school":"school","cattle":"cattle","curve left":"curve right","curve right":"curve left"}.get(item[0],""))
		if back!="": _small_sign(chunk,back,float(item[1])+(95.0 if back.begins_with("curve") else 45.0),-1.0)
	var limit: int = roundi(TrafficRules.limit(preload("res://scripts/traffic_fleet.gd").area(region_id,str(map.roads[road_id].scenery)),str(_region.surface) in ["asphalt","wet","concrete"]))
	if limit in [40,60,80] and floorf(start/2000.0)!=floorf(end/2000.0): _small_sign(chunk,str(limit),floorf(end/2000.0)*2000.0-20.0,1.0)
	elif limit in [40,60,80] and road_id>0 and start<80.0: _small_sign(chunk,str(limit),80.0,1.0)

func _small_sign(chunk: Node3D, what: String, s: float, way: float) -> void:
	if _put_off(_small_sign.bind(chunk,what,s,way)): return
	for k in 4: # earlier, not in front of a painting or a hoarding
		if _near_picture(s,3.0): s -= way*13.0
	while near_cliff(s): s -= way*10.0 # in front of it, not on the rim
	if s<15.0 or s>total_length-15.0 or _is_bridge(s) or _is_tunnel(s) or not mouth_near(s,14.0).is_empty(): return
	var it: Node3D = RoadSign.small(what)
	if it==null: return
	var f: Vector3 = pose(s).forward*way; it.position = _point(s,-way*(_half_at(s)+1.5),2.1); it.rotation.y = atan2(-f.x,-f.z); chunk.add_child(it)

## The owner's hoardings along the road, and painted walls with posters where people live. The same place always shows the same one.
const HOARDING_STEP: float = 420.0
const WALLS := ["village","mudtown","oldtown","fields","mustard","cane","dairyland","canal","kilns","fishing","tea","terraces","fair","suburb","mills","warehouses","railyard","highstreet","building","palmgrove","banana"]
func _add_pictures(chunk: Node3D, start: float, end: float) -> void:
	if _put_off(_add_pictures.bind(chunk,start,end)): return
	var boards: Array[String] = OwnPicture.named("hoarding_"); var walls: Array[String] = OwnPicture.near("wall_",region_id); var posters: Array[String] = OwnPicture.near("poster_",region_id)
	var kit := SceneKit.new(); kit.real = RealModels.table(region_id); var shift: int = region_id*3+road_id*5
	if not boards.is_empty():
		for n in range(ceili((start-130.0)/HOARDING_STEP),ceili((end-130.0)/HOARDING_STEP)):
			var at: Dictionary = _picture_place(130.0+HOARDING_STEP*float(n),n+shift,8.5 if road_id>0 or region_id==2 else 13.0,3.5)
			if at.is_empty(): continue
			# Turned to the drivers who come towards it, every third one to those of the other way.
			var name: String = boards[posmod(n+shift,boards.size())]; var yaw: float = 1.0*float(at.turn)*(-1.0 if posmod(n,3)==0 else 1.0); var way := Basis(Vector3.UP,yaw)*Vector3(HOARDING.x,0,-HOARDING.z)
			kit.spot(at.at,at.away); kit.model("real:highway_billboard_blank",0,0,0,yaw); kit.picture(name,way.x,HOARDING.y,way.z,7.1,3.55,yaw)
	var scenery: String = str(map.roads[road_id].scenery)
	if not walls.is_empty() and (WALLS.has(scenery) or road_id==0 and region_id in [1,5,8]):
		for n in range(ceili((start-290.0)/360.0),ceili((end-290.0)/360.0)):
			var at: Dictionary = _picture_place(290.0+360.0*float(n),n+shift+1,8.5,4.5)
			if at.is_empty(): continue
			var high: float = _lift(290.0+360.0*float(n),float(at.turn),8.5,Vector3(at.at).y+0.05)
			if high>1.7: # hidden behind a bank on this side: the other one, or none
				at = _picture_place(290.0+360.0*float(n),n+shift,8.5,4.5)
				if at.is_empty(): continue
				high = _lift(290.0+360.0*float(n),float(at.turn),8.5,Vector3(at.at).y+0.05)
				if high>1.7: continue
			# Behind a footpath's compound wall the paintings stand higher, so that the driver sees all of them.
			var path: Roadside.Strip = roadside.strip_at(int((290.0+360.0*float(n))/SAMPLE_STEP),float(at.turn)); var up: float = maxf(1.15 if path!=null and path.walk else 0.0,high)
			kit.spot(at.at+Vector3.UP*up,at.away); kit.old_wall(); var p: Rect2 = OldWall.PAINTING
			kit.picture(walls[posmod(n+shift,walls.size())],p.position.x,p.position.y,0.022,p.size.x,p.size.y)
			for q in 2: # glued on by hand: never quite straight nor quite level
				if not posters.is_empty(): kit.picture(posters[posmod(n+shift+q,posters.size())],1.95+1.22*float(q),1.15+0.09*sin(float(n)*2.7+float(q)*2.1),0.020-0.004*float(q),0.95,1.42,0.0,0.05*sin(float(n)*1.9+float(q)*4.0))
	if roadside.has_walks(): _add_walk_things(kit,start,end,chunk)
	kit.flush(chunk,"Own",340.0)

## Street lamps on the footpath in turn left and right, and street trees that look over the compound walls.
func _add_walk_things(kit: SceneKit, start: float, end: float, chunk: Node3D) -> void:
	var boards: Array[Vector3] = [] # shops whose names a tree would hide
	for item: Node in chunk.find_children("*_picture_shop*","MultiMeshInstance3D",true,false): for x: Transform3D in item.get_meta("places"): boards.append(x.origin)
	for n in range(ceili(start/20.0),ceili(end/20.0)):
		for side: float in [-1.0,1.0]:
			var s: float = float(n)*20.0; var lamp: bool = posmod(n,4)==(1 if side>0.0 else 3)
			if posmod(n,2)==1 and not lamp: continue
			if not lamp: s += 6.0*sin(float(n)*2.3+side)
			var i: int = int(s/SAMPLE_STEP); var strip: Roadside.Strip = roadside.strip_at(i,side)
			if strip==null or not strip.walk or i-strip.first<2 or strip.last-i<3: continue
			var stand: Vector3 = _point(s,side*(_half_at(s)+(2.55 if lamp else 4.7)))
			var ahead: Vector3 = _main_pose(s).forward
			if boards.any(func(b: Vector3) -> bool: return Vector2(b.x-stand.x,b.z-stand.z).length()<17.0 and absf((b-stand).dot(ahead))<(5.5 if lamp else 8.0)) or lamp and _near_picture(s): continue
			if not lamp and (_near_picture(s) or absf(roadside._half[i]*2.0-float(_region.width))>2.0): continue
			kit.spot(_point(s,side*(_half_at(s)+(2.55 if lamp else 4.7)),Roadside.KERB if lamp else -0.2),Vector3(_main_pose(s).right)*side); kit.shade = 1.0
			if lamp: kit.model("roadside/street_lamp",0,0,0,PI*0.5)
			else: kit.model("nature/broadleaf_tree",0,0,0,float(n),0.75+0.2*absf(sin(float(n))))

const HOARDING := Vector3(0.28,5.12,0.74) # middle, height and front of the free model's board

## True where a hoarding or a painted wall may stand, so that no tree or rock hides it.
## `wide`: more metres each way, for buildings, which would cover a board seen from far down the road.
func _near_picture(s: float, wide: float = 0.0) -> bool: return absf(fposmod(s-130.0+HOARDING_STEP*0.5,HOARDING_STEP)-HOARDING_STEP*0.5)<11.0+wide or absf(fposmod(s-290.0+180.0,360.0)-180.0)<9.0+wide

## A free spot beside the road, or {}: away from bridges, tunnels, junctions, stops and steep land.
func _picture_place(s: float, turn: int, out: float, reach: float) -> Dictionary:
	if s<90.0 or s>drawn_length()-90.0 or _is_bridge(s) or _is_tunnel(s) or not mouth_near(s,46.0).is_empty(): return {}
	for place: Dictionary in map.place_on(road_id): if absf(float(place.s)-s)<48.0: return {}
	for bay: Dictionary in _turning_bays: if absf(float(bay.center)-s)<55.0: return {}
	for bridge: Dictionary in _bridges: if s>float(bridge.branch_start)-20.0 and s<float(bridge.branch_end)+20.0: return {}
	var p: Dictionary = pose(s); var side: float = 1.0 if turn%2==0 else -1.0
	for k in 2:
		var at: Vector3 = _point(s,side*(_half_at(s)+out)); var level: float = at.y; at.y = land.height(at.x,at.z)
		var wide: float = maxf(absf(land.height(at.x+reach,at.z)-at.y),absf(land.height(at.x,at.z+reach)-at.y))
		if at.y-level>-3.2 and at.y-level<4.5 and wide<1.8 and not _in_water(at,reach): return {"at":at,"away":Vector3(p.right)*side,"turn":side}
		side = -side
	return {}

## How far a picture `out` metres beside the road has to be lifted so that a driver sees its foot over banks, walls and the ground before it.
func _lift(s: float, side: float, out: float, foot: float) -> float:
	var need: float = 0.0
	for step: float in [-15.0,-10.0,-5.0,0.0,5.0,10.0,15.0]:
		var i: int = clampi(roundi((s+step)/SAMPLE_STEP),1,_widths.size()-2); var p: Dictionary = _main_pose(float(i)*SAMPLE_STEP); var road: float = Vector3(p.position).y; var half: float = float(p.width)*0.5
		for k in 5:
			var point: Vector3 = _terrain_point(float(i)*SAMPLE_STEP,side,k); var d: float = Vector2(point.x-Vector3(p.position).x,point.z-Vector3(p.position).z).length()
			if d>half+out-0.3: continue
			# The line from the eye, 2 m over the middle of the road, over this point to the picture.
			need = maxf(need,road+2.0+(point.y+0.06-road-2.0)*(half+out)/maxf(d,1.0)-foot)
	return need

## The settlements of this road (hamlets.gd), worked out once.
var _hamlets: Array = [-1]
func hamlets() -> Array:
	if _hamlets.size()==1 and _hamlets[0] is int: _hamlets = Hamlets.along(self)
	return _hamlets
func near_hamlet(s: float) -> bool:
	for h: Dictionary in hamlets(): if absf(float(h.s)-s)<Hamlets.HALF+3.0: return true
	return false

func _in_water(at: Vector3, reach: float) -> bool:
	for w: Array in land.water:
		var d := Vector2(at.x-float(w[0]),at.z-float(w[1])).rotated(-float(w[4]))
		if absf(d.y)<float(w[2])*0.9+reach and absf(d.x)<float(w[3])*0.9+reach: return true
	return false

func _add_turning_bay_sign(parent: Node3D,s: float,_bay: Dictionary) -> void:
	var f: Vector3 = pose(s).forward
	_add_sign(parent,_point(s,_half_at(s)+3.0,2.7),atan2(-f.x,-f.z),"direction",Vector2(3.2,1.3),[["","U-turn bay",""],["","20 km/h",""]],[-1.1,1.1],3.0)

func _add_depot(parent: Node3D, s: float, destination: bool) -> void:
	if _put_off(_add_depot.bind(parent,s,destination)): return
	var p: Dictionary = pose(s)
	var f: Vector3 = p["forward"]
	var yaw: float = atan2(-f.x, -f.z)
	var side: float = float(p["width"]) * 0.5 + 9.0
	_add_box(parent, Vector3(15.5, 0.22, 38.0), _point(s, side - 3.0, -0.08), _rock_material, yaw)
	_add_box(parent, Vector3(13.0, 4.6, 21.0), _point(s, side + 3.4, 2.3), _building_material, yaw)
	_add_box(parent, Vector3(13.6, 0.45, 21.6), _point(s, side + 3.4, 4.74), _roof_material, yaw)
	for i in range(3):
		_add_box(parent, Vector3(0.13, 3.1, 4.0), _point(s - 6.0 + float(i) * 6.0, side - 3.17, 1.56), _roof_material, yaw)
	var r: Vector3 = p.right
	_add_sign(parent,_point(s,side-3.24,3.9),atan2(-r.x,-r.z),"place",Vector2(6.4,1.1),[["","Destination" if destination else str(_region.name),""]],[],0.0,260.0)
