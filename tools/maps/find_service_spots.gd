extends SceneTree
## Finds level, straight stretches for the service centres and writes scripts/maps/service_spots.gd.
## Run it again when roads or places change (delete nothing: it overwrites the file).
##   godot --headless --path . --script res://tools/maps/find_service_spots.gd
const WANT: Array[int] = [3,3,5,2,3,3,4,3,5,3] # by region: more in the city and industry, few in the wild
const YARD: int = 9 # stations each way from the middle

func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var text: String = "extends RefCounted\n## Service centres by region: [road, metres along it, side]. Made by tools/maps/find_service_spots.gd.\nconst SPOTS: Array[Array] = [\n"
	for r in WANT.size():
		var world: Node = load("res://scripts/mountain_world.gd").new(); root.add_child(world); world.configure_region(r)
		var found: Array = []
		for id in 11:
			var road: Node = world.road(id); road._ensure_route()
			if int(world.map.roads[id].gate) >= 0: continue
			for i in range(24,road._positions.size()-28,2):
				for side: float in [-1.0,1.0]:
					var cost: float = _cost(world,road,i,side)
					if cost >= 0.0: found.append([cost,id,float(i)*5.0,side,road._positions[i]])
		# Far apart first, then the best ground.
		var chosen: Array = []
		while chosen.size() < WANT[r] and not found.is_empty():
			var best: Array = []; var top: float = -1.0e9
			for f: Array in found:
				var gap: float = 9000.0
				for c: Array in chosen: gap = minf(gap,(f[4] as Vector3).distance_to(c[4]))
				var worth: float = minf(gap,4500.0)-float(f[0])*900.0+(700.0 if int(f[1]) == 0 else 0.0)
				if not chosen.is_empty() and gap < (900.0 if WANT[r] > 3 else 1500.0): continue
				if worth > top: top = worth; best = f
			if best.is_empty(): break
			chosen.append(best)
		chosen.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if a[1] != b[1] else a[2] < b[2])
		text += "\t["+",".join(chosen.map(func(c: Array) -> String: return "[%d,%.1f,%.1f]" % [c[1],c[2],c[3]]))+"],\n"
		print(r," candidates ",found.size()," chosen ",chosen.map(func(c: Array) -> String: return "road %d s %.0f side %d cost %.2f" % [c[1],c[2],c[3],c[0]]))
		root.remove_child(world); world.free()
	var f := FileAccess.open("res://scripts/maps/service_spots.gd",FileAccess.WRITE); f.store_string(text+"]\n"); f.close()
	quit()

func id_is_main(road: Node) -> bool: return int(road.road_id) == 0

## 0 is perfect ground, below 0 means no.
func _cost(world: Node, road: Node, i: int, side: float) -> float:
	var s: float = float(i)*5.0; var here: Vector3 = road._positions[i]
	for p: Dictionary in world.map.places:
		if int(p.road) == int(road.road_id) and str(p.kind) != "service" and absf(float(p.s)-s) < 125.0: return -1.0
	if not road.mouth_near(s,112.0).is_empty(): return -1.0
	var bend: float = 0.0; var f0: Vector3 = road._forwards[i]
	for k in range(i-YARD-2,i+YARD+3):
		var at: float = float(k)*5.0
		bend = maxf(bend,absf(float(road._curves[k])))
		if bend > 0.0085 or (road._forwards[k] as Vector3).angle_to(f0) > 0.34: return -1.0
		if road._is_tunnel(at) or not road._turning_bay_at(at).is_empty(): return -1.0
		if not road.bridge_info(at).is_empty() or road.roadside._bridge_of.has(k): return -1.0
		if id_is_main(road) and not road.hazard_at(at).is_empty(): return -1.0 # a side road moves its own
		for c: float in road._checkpoints: if absf(c-at) < 12.0: return -1.0
	var fall: float = absf(road._positions[i+YARD].y-road._positions[i-YARD].y)/(YARD*10.0)
	if fall > 0.05: return -1.0
	var uneven: float = 0.0
	for k: int in [i-6,i-3,i,i+3,i+6]:
		if not road.roadside._clear_of_other_roads(k,side,road._widths[k]*0.5+14.0): return -1.0
		for d: float in [8.0,14.0,22.0]:
			var q: Vector3 = road._point(float(k)*5.0,side*(road._widths[k]*0.5+d)); var h: float = world.land.height(q.x,q.z)-here.y
			uneven = maxf(uneven,absf(h) if h < 0.0 else h*1.6)
			for w: Array in world.land.water: if Vector2(q.x-float(w[0]),q.z-float(w[1])).length() < maxf(float(w[2]),float(w[3]))+12.0: return -1.0
	if uneven > 9.0: return -1.0
	for other in 11:
		if other == int(road.road_id): continue
		var line: PackedVector3Array = world.map.line(other); var q: Vector3 = road._point(s,side*20.0)
		for j in range(0,line.size(),6): if Vector2(line[j].x-q.x,line[j].z-q.z).length() < 60.0: return -1.0
	return uneven*0.2+fall*24.0+bend*90.0
