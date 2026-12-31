extends SceneTree
## Every written board of every region, in English and Hindi: the words stay inside the board, and stand upright for the reader.
const Regions = preload("res://scripts/region_catalog.gd")
const Kit = preload("res://scripts/menu_kit.gd")
var failed: int = 0
var checks: int = 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print(("PASS " if ok else "FAIL ")+label)
func _initialize() -> void: call_deferred("_run")

## How far the words of a board reach out of the room inside its border (0 = they fit).
func out_of(board: RoadSign) -> float:
	var most: float = 0.0
	for label: Label3D in board._labels:
		var need: Vector2 = RoadSign.measure(label.text)*label.pixel_size; var room: Vector2 = board.room()
		most = maxf(most,maxf(need.x-room.x,need.y-room.y))
	return most

func _run() -> void:
	HindiText.install()
	# The longest names there are, on the smallest boards.
	var names: Array[String] = ["Main road"]
	for id in 10:
		names.append(str(Regions.REGIONS[id].name))
		for road: Dictionary in RoadMap.of(id).roads: names.append(str(road.name))
	for kind: String in Places.KINDS: names.append(str(Places.KINDS[kind].name))
	for language: String in ["en","hi"]:
		TranslationServer.set_locale(language)
		names.sort_custom(func(a: String, b: String) -> bool: return RoadSign.measure(Kit.t(a)).x>RoadSign.measure(Kit.t(b)).x)
		var bad: Array = []; var least: float = 9.0
		for text: String in names:
			for board: RoadSign in [RoadSign.make("place",Vector2(3.2,0.8),[["",text,""]]),RoadSign.make("direction",Vector2(4.6,1.5),[["←  ",text,""]]),RoadSign.make("direction",Vector2(4.6,1.9),[["",text,"  →"],["←  ",names[0],""]]),RoadSign.make("tunnel",Vector2(17.2,2.1),[["",text,""]])]:
				if out_of(board)>0.001: bad.append(text)
				least = minf(least,board._labels[0].pixel_size*float(RoadSign.SIZE)); board.free()
		check(bad.is_empty(),"%s: all %d names fit on every board, longest '%s': %s"%[language,names.size(),Kit.t(names[0]),bad])
		check(least>0.17,"%s: the smallest letters are %.2f m high"%[language,least])
	# The boards that really stand along the roads, on every road of every region.
	TranslationServer.set_locale("en")
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	var kinds: Dictionary = {}
	for id in 10:
		main._set_region(id); var net: RoadMap = main.world.map; var count: int = 0; var bad: Array = []; var none: Array = []; var under: Array = []
		for road: int in range(0,net.roads.size(),1 if id<3 else 3):
			var end: float = float(net.roads[road].length); var marks: Array = [end-80.0]
			for place: Dictionary in net.place_on(road): marks.append(float(place.s))
			for s: float in marks.slice(0,3):
				main.world.follow(road,clampf(s,20.0,maxf(20.0,end-20.0)),true)
				for language: String in ["en","hi"]:
					TranslationServer.set_locale(language); root.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
					for board: RoadSign in get_nodes_in_group("road_signs"):
						if board.is_queued_for_deletion(): continue
						count += 1; kinds[board.kind] = true
						if out_of(board)>0.001: bad.append([language,board.words])
						if board.global_basis.y.y<0.99: under.append(board.words)
						if language=="hi" and board.words.any(func(w: Array) -> bool: return Kit.t(str(w[1]))==str(w[1]) and not str(w[1]).ends_with("km/h")): none.append(board.words)
				await process_frame
		check(count>20 and bad.is_empty() and under.is_empty(),"region %d: %d boards read, all words inside, all upright: %s %s"%[id,count,bad.slice(0,4),under.slice(0,2)])
		check(none.is_empty(),"region %d: every board has Hindi: %s"%[id,none.slice(0,4)])
	main.free()
	check(kinds.size()==RoadSign.KINDS.size(),"kinds seen on the roads: %s"%[kinds.keys()])
	print("road_signs: %d checks, %d failures"%[checks,failed]); quit(1 if failed else 0)
