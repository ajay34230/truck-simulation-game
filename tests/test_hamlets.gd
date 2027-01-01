extends SceneTree
## The settlements beside the roads: there are enough, they keep off roads, bridges, junctions and water, and they stay light.
var passed := 0
var failed := 0
func check(ok: bool, text: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print(("PASS " if ok else "FAIL ")+text)

func _initialize() -> void: _run()
func _run() -> void:
	var main: Node3D = (load("res://scenes/main.tscn") as PackedScene).instantiate(); root.add_child(main)
	for i in 3: await process_frame
	main.set_physics_process(false); main.set_process(false)
	for region in 10:
		for i in 3: main.journeys.delete_slot(i)
		main._start_quick({"truck":0,"region":region,"start":300.0,"traffic":0,"weather":0,"time_of_day":0}); main.set_physics_process(false); main.set_process(false)
		var count := 0; var bad := ""; var things := 0; var on_road := 0; var nearest := 99.0; var folk := 0; var where := ""; var kinds := {}
		for road in main.world.map.roads.size():
			main.world.follow(road,200.0,true); var w = main.world.road(road); var list: Array = w.hamlets(); count += list.size(); var was := -999.0
			for h in list:
				if float(h.s)-was<250.0 or w._is_bridge(h.s) or w._is_tunnel(h.s) or not w.mouth_near(h.s,70.0).is_empty(): bad = "road %d at %d"%[road,int(h.s)]
				was = h.s; folk += Hamlets.people(w,h).size(); kinds[h.left] = 1; kinds[h.right] = 1
			for h in list.slice(0,2):
				main.world.follow(road,h.s,true)
				for chunk: Node in w.get_children():
					for q: Vector3 in chunk.get_meta("hamlet",[]):
						things += 1
						for r in main.world.map.roads.size():
							var other = main.world.road(r); if other==null or other._positions.is_empty(): continue
							for k in range(0,other._positions.size(),2):
								var d: Vector3 = other._positions[k]; if absf(d.x-q.x)>30.0 or absf(d.z-q.z)>30.0: continue
								var gap: float = Vector2(d.x-q.x,d.z-q.z).length()-float(other._widths[k])*0.5-q.y*0.6; nearest = minf(nearest,gap)
								if gap<1.5: on_road += 1; where = "road %d beside road %d at %d"%[r,road,int(h.s)]
		check(count>=35 and bad=="" and kinds.size()>=3,"region %d: %d settlements of %d kinds, none on a bridge, in a tunnel or at a junction %s"%[region,count,kinds.size(),bad])
		check(things>150 and on_road==0 and folk>count,"and nothing stands on the road (%d things, nearest %.1f m, places for %d people) %s"%[things,nearest,folk,where])
		main._return_to_menu(); await process_frame
	print("RESULT: %d pass, %d fail"%[passed,failed]); main.queue_free(); await process_frame; quit(1 if failed>0 else 0)
