class_name SideRoad
extends MountainWorld
## One of the ten new roads of a region. Same samples, edges, strips and drawing as the main
## road, but its line comes from the region map and its ends can open into other roads.
## The junction mouth belongs to this road: two round edges from the other road's edge to its own.

const Surfaces = preload("res://scripts/road_surface.gd")
const Tunnel = preload("res://scripts/tunnel_shape.gd")
const PAINT := {"asphalt":"#3d4142","concrete":"#85898a","dirt":"#7d6243","gravel":"#8a8376","mud":"#5f4a33","rocky":"#7b6a58","sand":"#b69a6c","snow":"#b3c3ca","wet":"#39433f"}
const PAD: float = 45.0 # half length of a junction pad on this road

var info: Dictionary = {}
var _bridge: Dictionary = {}

func open(main: MountainWorld, id: int) -> void:
	main_world = main; road_id = id; region_id = main.region_id; name = "Road%d"%id
	map = main.map; land = main.land; info = map.roads[id]
	_region = main._region.duplicate(true)
	_region.surface = info.surface; _region.friction = float(Surfaces.PROFILES[info.surface][0])
	_region.width = maxf(6.4,float(_region.width)*(0.88 if str(info.surface) in ["dirt","mud","rocky","sand","snow"] else 0.95))
	_region.road = Color(PAINT[info.surface])
	total_length = float(info.length); _chunk_count = ceili(drawn_length()/CHUNK_LENGTH)
	_quality_index = main._quality_index; _density_override = main._density_override
	main.add_child(self)
	_ensure_route()

func _ready() -> void: pass

func _is_paved() -> bool: return str(info.surface) in ["asphalt","concrete","wet"]

## The road beyond this metre is a tunnel to the next region: smooth, paved and drawn by tunnel_tube.gd.
func drawn_length() -> float: return float(info.portal) if float(info.portal)>0.0 else total_length

func _main_pose(s: float) -> Dictionary:
	var p: Dictionary = super._main_pose(s)
	if _is_tunnel(s): p.surface = "asphalt"; p.friction = 0.92
	return p

func _road_edges(s: float) -> float:
	var open: float = super._road_edges(s)
	if not info.start.is_empty(): open = minf(open,clampf((s-18.0)/12.0,0.0,1.0))
	if not info.end.is_empty(): open = minf(open,clampf((total_length-18.0-s)/12.0,0.0,1.0))
	return open

func has_start_wall() -> bool: return info.start.is_empty()
func has_end_wall() -> bool: return info.end.is_empty()

func yard_spans() -> Array:
	return map.place_on(road_id).filter(func(p: Dictionary) -> bool: return str(p.kind)!="gate").map(yard_of)

func _ensure_route() -> void:
	if not _positions.is_empty(): return
	_tunnel = Vector2(-100.0,-100.0)
	mouths.assign(map.joins(road_id))
	for m: Dictionary in mouths: _add_pad(float(m.s),PAD,24.0)
	if float(info.portal)>0.0:
		# A lay-by in front of the tunnel, and a bay to turn round in its middle.
		var mouth: float = info.portal; var mid: float = mouth+Tunnel.LENGTH*0.5
		_tunnel = Vector2(mouth,total_length)
		_turning_bays.append({"id":_turning_bays.size()+1,"center":mouth-85.0,"start":mouth-140.0,"end":mouth-20.0,"flat_start":mouth-110.0,"flat_end":mouth-65.0,"width":TURN_BAY_WIDTH,"heading":0.0})
		_turning_bays.append({"id":_turning_bays.size()+1,"center":mid,"start":mid-Tunnel.BAY_END,"end":mid+Tunnel.BAY_END,"flat_start":mid-Tunnel.BAY_FLAT,"flat_end":mid+Tunnel.BAY_FLAT,"width":Tunnel.BAY*2.0,"heading":0.0})
	if float(info.bridge)>0.0:
		_bridge = {"id":0,"start":float(info.bridge)-15.0,"end":float(info.bridge)+15.0,"width":float(_region.width),"detour_side":1.0}
	_positions = map.line(road_id).duplicate()
	var count: int = _positions.size()
	for i in count:
		var f: Vector3 = _positions[mini(i+1,count-1)]-_positions[maxi(i-1,0)]
		var flat: float = maxf(0.001,Vector2(f.x,f.z).length())
		_forwards.append(f.normalized()); _slopes.append(f.y/flat)
		_widths.append(_road_width(float(i)*SAMPLE_STEP))
	for i in count:
		var a: Vector3 = _forwards[i]; var b: Vector3 = _forwards[mini(i+1,count-1)]
		_curves.append(Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))/SAMPLE_STEP)
	roadside = RoadsideScript.new(self); roadside.build()

func _add_pad(at: float, reach: float, wide: float) -> void:
	_turning_bays.append({"id":_turning_bays.size()+1,"center":at,"start":at-reach,"end":at+reach,"flat_start":at-26.0,"flat_end":at+26.0,"width":wide,"heading":0.0})

func _road_width(s: float) -> float:
	if float(info.portal)>0.0 and s>=float(info.portal): return Tunnel.half_width(s-float(info.portal))*2.0
	var base: float = float(_region.width)+0.35*sin(s/210.0+float(road_id))
	# The road takes the tunnel's width inside the lay-by, so it never pinches between lay-by and mouth.
	if float(info.portal)>0.0: base = lerpf(base,Tunnel.HALF*2.0,smoothstep(float(info.portal)-110.0,float(info.portal)-70.0,s))
	var bay: Dictionary = _turning_bay_at(s)
	return base if bay.is_empty() else lerpf(base,float(bay.width),_bay_blend(s,bay))

func _bridge_at(s: float) -> Dictionary:
	return _bridge if not _bridge.is_empty() and s>=float(_bridge.start) and s<float(_bridge.end) else {}

func hazard_at(s: float) -> Dictionary:
	var h: Dictionary = SurfaceProfile.hazard(s+float(road_id)*37.0,region_id)
	if h.is_empty(): return {}
	h.center = float(h.center)-float(road_id)*37.0
	var c: float = h.center
	if c<90.0 or c>drawn_length()-130.0-(45.0 if float(info.portal)>0.0 else 0.0) or not mouth_near(c,75.0).is_empty(): return {}
	if not _bridge.is_empty() and absf(c-float(info.bridge))<35.0: return {}
	for p: Dictionary in map.place_on(road_id):
		if absf(float(p.s)-c)<45.0: return {}
	return h

# ---------------------------------------------------------------- the mouths of this road's own ends

func in_junction(s: float) -> bool:
	return (not has_start_wall() and s<42.0) or (not has_end_wall() and s>total_length-42.0) or super.in_junction(s)

func mouth_lines(s: float) -> Array:
	if not has_start_wall() and s<70.0: return own_mouth_lines(false)
	if not has_end_wall() and s>total_length-70.0: return own_mouth_lines(true)
	return super.mouth_lines(s)

func _turn_off(s: float, lat: float) -> Dictionary:
	for tail in 2:
		var at: Array = info.end if tail==1 else info.start
		if at.is_empty(): continue
		var on: MountainWorld = road(int(at[0]))
		if (total_length-s if tail==1 else s)<on._mouth_edge(float(at[1]))-1.6: return _cross(s,lat,on,float(at[1]))
	return super._turn_off(s,lat)

## Left and right edge of a mouth, seen along this road: six points each from the other
## road's edge to this road's own edge. out = metres beyond the paving.
func wings(tail: bool, out: float) -> Array:
	var key := Vector2(out,1.0 if tail else 0.0)
	if _mouth_cache.has(key): return _mouth_cache[key]
	var at: Array = info.end if tail else info.start
	var on: MountainWorld = road(int(at[0]))
	var span: Vector2i = on.mouth_span({"s":float(at[1])})
	var i: int = _positions.size()-1-NECK if tail else NECK
	var s: float = float(i)*SAMPLE_STEP
	var a: Array[Vector3] = []
	# out below 0: the solid line itself, behind the footpath where there is one.
	for k: int in [span.x,span.y]: a.append(on._point(float(k)*SAMPLE_STEP,float(at[2])*(on._widths[k]*0.5+(out if out>=0.0 else on.roadside.reach_at(k,float(at[2]))))))
	var made: Array = []
	for side: float in [-1.0,1.0]:
		var b: Vector3 = _point(s,side*(_widths[i]*0.5+(out if out>=0.0 else roadside.reach_at(i,side))))
		var f: Vector3 = _forwards[i]*(1.0 if tail else -1.0)
		var from: Vector3 = a[0] if (a[0]-_point(s,0.0)).dot(_point(s,side)-_point(s,0.0))>0.0 else a[1]
		var corner: Vector3 = b+f*(Vector2(from.x-b.x,from.z-b.z).dot(Vector2(f.x,f.z).normalized())-0.6)
		var points := PackedVector3Array()
		for k in 7:
			var t: float = float(k)/6.0
			points.append(from.lerp(corner,t).lerp(corner.lerp(b,t),t))
		made.append(points)
	_mouth_cache[key] = made
	return made

func own_mouth_lines(tail: bool) -> Array:
	var key: String = "lines%d"%int(tail)
	if _mouth_cache.has(key): return _mouth_cache[key]
	var out: Array = []
	for points: PackedVector3Array in wings(tail,-1.0):
		for k in points.size()-1: out.append([Vector2(points[k].x,points[k].z),Vector2(points[k+1].x,points[k+1].z),"edge"])
	var at: Array = info.end if tail else info.start
	var on: MountainWorld = road(int(at[0])); var c: int = int(float(at[1])/SAMPLE_STEP)
	for i in range(c-9,c+10): out.append_array(on.roadside.solids(i).lines)
	var n: int = _positions.size()-1
	for i in range(NECK,NECK+9): out.append_array(roadside.solids(n-1-i if tail else i).lines)
	_mouth_cache[key] = out
	return out

func _add_mouth(st: SurfaceTool, top: SurfaceTool, posts: Array[Transform3D], tail: bool) -> void:
	var paved: Array = wings(tail,0.0); var edge: Array = wings(tail,-1.0)
	var at: Array = info.end if tail else info.start
	var on: MountainWorld = road(int(at[0])); var span: Vector2i = on.mouth_span({"s":float(at[1])})
	var ramp: Color = on._region.road; var own: Color = _region.road
	var side_road_left: PackedVector3Array = paved[0]; var right: PackedVector3Array = paved[1]
	for k in side_road_left.size()-1:
		_quad(top,side_road_left[k],right[k],side_road_left[k+1],right[k+1],ramp.lerp(own,float(k)/5.0)*0.98)
	var i: int = _positions.size()-1-NECK if tail else NECK
	for n in 2:
		var side: float = -1.0 if n==0 else 1.0
		var a: PackedVector3Array = paved[n]; var b: PackedVector3Array = edge[n]
		# Ground behind the round edge, out to where the two roads' own land begins.
		var far: Vector3 = _point(float(i)*SAMPLE_STEP,side*(_widths[i]*0.5+LAYERS[5]))
		var k0: int = span.x if a[0].distance_squared_to(on._point(float(span.x)*SAMPLE_STEP,float(at[2])*on._widths[span.x]*0.5))<1.0 else span.y
		var reach: Vector3 = on._point(float(k0)*SAMPLE_STEP,float(at[2])*(on._widths[k0]*0.5+LAYERS[2]))
		var corner := Vector3(reach.x,b[3].y-0.22,reach.z)
		if a[0].distance_to(b[0])>2.0 and a[6].distance_to(b[6])>2.0: # a footpath goes round the corner
			_walk_corner(st,a,b); 
			for k in a.size()-1: _triangle(st,b[k]+Vector3.DOWN*0.06,b[k+1]+Vector3.DOWN*0.06,corner,GroundLook.land(Color(_region.earth)))
			_triangle(st,b[6]+Vector3.DOWN*0.06,Vector3(far.x,b[6].y-0.3,far.z),corner,GroundLook.land(Color(_region.earth))); continue
		for k in a.size()-1:
			_quad(st,a[k],b[k]+Vector3.DOWN*0.16,a[k+1],b[k+1]+Vector3.DOWN*0.16,GroundLook.land(Color(_region.shoulder)))
			_triangle(st,b[k]+Vector3.DOWN*0.16,b[k+1]+Vector3.DOWN*0.16,corner,GroundLook.land(Color(_region.earth)))
			_mouth_edge_piece(st,posts,b[k],b[k+1],side)
		_triangle(st,b[6]+Vector3.DOWN*0.16,Vector3(far.x,b[6].y-0.3,far.z),corner,GroundLook.land(Color(_region.earth)))

## The footpath round the corner of a junction, let down almost to the road. a = edge of the paving, b = the wall.
func _walk_corner(st: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array) -> void:
	var up := Vector3.UP*Roadside.KERB_LOW
	for k in a.size()-1:
		var o0: Vector3 = (b[k]-a[k]).normalized(); var o1: Vector3 = (b[k+1]-a[k+1]).normalized(); var d: Vector2 = Roadside.KERB_D
		_quad(st,a[k],a[k]+o0*d.x,a[k+1],a[k+1]+o1*d.x,Color("#8f8d88")); _quad(st,a[k]+o0*d.x,a[k]+o0*d.y+up,a[k+1]+o1*d.x,a[k+1]+o1*d.y+up,KERB_PAINT[k%2])
		var tone: Color = Color("#b4aca0")*(0.96+0.05*float(k%2)); tone.a = 1.0
		_quad(st,a[k]+o0*d.y+up,b[k]+up,a[k+1]+o1*d.y+up,b[k+1]+up,tone); _add_wall(st,b[k],b[k+1],b[k]-a[k],posmod(road_id*5+k/3,6))

func _mouth_edge_piece(st: SurfaceTool, posts: Array[Transform3D], a: Vector3, b: Vector3, side: float) -> void:
	# Same look as the straight edges: a low solid block or a rail on posts.
	var out: Vector3 = (b-a).cross(Vector3.UP).normalized()
	if out.dot(b-_point(_near_s(b),0.0))<0.0: out = -out
	var solid: bool = str(roadside.style.edge) in ["concrete","stone"]
	var tint: Color = Color("#b9b6ac") if str(roadside.style.edge)=="concrete" else (Color(_region.rock) if solid else (Color("#7a5a38") if str(roadside.style.edge)=="log" else Color(0.70,0.71,0.68)))
	var low: float = -0.2 if solid else 0.44
	var u := Vector3.UP
	_quad(st,a+u*low,a+u*0.84,b+u*low,b+u*0.84,tint)
	_quad(st,a+u*0.84,a+u*0.84+out*0.34*(1.0 if solid else 0.4),b+u*0.84,b+u*0.84+out*0.34*(1.0 if solid else 0.4),tint.lightened(0.12))
	if solid: _quad(st,a+u*0.84+out*0.34,a+out*0.34-u*0.3,b+u*0.84+out*0.34,b+out*0.34-u*0.3,tint.darkened(0.15))
	else: posts.append(Transform3D(Basis.IDENTITY,a+out*0.14+u*0.40))

func _near_s(p: Vector3) -> float:
	return 25.0 if p.distance_squared_to(_positions[NECK])<p.distance_squared_to(_positions[-1-NECK]) else total_length-25.0

# ---------------------------------------------------------------- surroundings

func _scatter(_i: int, _s0: float, _mid: float, _out: Dictionary, _rng: RandomNumberGenerator) -> void: pass

func _surroundings(chunk: Node3D, start: float, end: float) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = SEED_VALUE+road_id*7717+int(start)*13+region_id*99991
	var kit := SceneKit.new(); kit.ground = _geometry_material if GroundLook.has(region_id) else null; kit.real = RealModels.table(region_id); var others: Array[Vector3] = _roads_near(start,end)
	var clear: Callable = func(s: float, x: float, z: float, reach: float) -> bool:
		if _near_picture(s): return false
		if s>drawn_length()-6.0 or not _bridge.is_empty() and absf(s-float(info.bridge))<34.0: return false
		for q: Vector3 in others:
			if Vector2(q.x-x,q.z-z).length()<q.y+reach: return false
		for w: Array in land.water:
			var d := Vector2(x-float(w[0]),z-float(w[1])).rotated(-float(w[4]))
			if absf(d.y)<float(w[2])*0.9+reach*0.5 and absf(d.x)<float(w[3])*0.9+reach*0.5: return false
		return true
	var s: float = start; var step: float = 11.0 if str(info.scenery) in ["jungle","bamboo","pines","banana","palmgrove","swamp"] else 19.0
	while s<end:
		Scenery.beside(kit,self,str(info.scenery),s,rng,clear); s += step
	kit.flush(chunk,"Scene",420.0)

## Points (x, keep-out, z) of every road and stop that things here must stay clear of.
func _roads_near(start: float, end: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a: Vector3 = _point(start,0.0); var b: Vector3 = _point(end,0.0); var mid: Vector3 = (a+b)*0.5; var far: float = a.distance_to(b)*0.5+190.0
	for r in map.roads.size():
		var line: PackedVector3Array = main_world._positions if r==0 else map.line(r)
		var wide: float = float(_region.width)*0.5+5.0
		for i in range(0,line.size(),3):
			if absf(line[i].x-mid.x)<far and absf(line[i].z-mid.z)<far: out.append(Vector3(line[i].x,wide,line[i].z))
		for p: Dictionary in map.place_on(r):
			var w: MountainWorld = main_world if r==0 else self
			if r!=0 and r!=road_id: continue
			var at: Vector3 = w._point(float(p.s),float(p.side)*(w._half_at(float(p.s))+17.0))
			if absf(at.x-mid.x)<far and absf(at.z-mid.z)<far: out.append(Vector3(at.x,30.0 if str(p.kind) in ["mine","quarry","power","dairy","milk_plant","fuel_co"] else 19.0,at.z))
	return out
