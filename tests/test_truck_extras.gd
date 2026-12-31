extends SceneTree
## Horns, lights, stripes and dashboard items; hit and loading sounds; own songs; outside mirrors.
var fails: int = 0
func check(ok: bool, what: String) -> void: print(("PASS " if ok else "FAIL ")+what); fails += 0 if ok else 1
func _init() -> void: _run()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	for i in 3: main.journeys.delete_slot(i)
	var e = main.economy; e.reset_career(); e.coins = 5000
	check(e.extra(0,"horn")=="plain" and not e.has_extra("horn","deep"),"a new truck is plain")
	main._menu_request("extra",{"index":0,"part":"horn","id":"deep"}); main._menu_request("extra",{"index":0,"part":"stripe","id":"marigold"})
	main._menu_request("extra",{"index":0,"part":"lamp","id":"bright"}); main._menu_request("extra",{"index":0,"part":"dash","id":"taxi"})
	check(e.coins==5000-600-600-1200-400,"each is paid once: %d coins left"%e.coins)
	main._menu_request("extra",{"index":0,"part":"horn","id":"plain"}); main._menu_request("extra",{"index":0,"part":"horn","id":"deep"}); check(e.coins==2200,"changing back and forth is free")
	check(not e.fit_extra(0,"horn","siren") and not e.fit_extra(5,"horn","deep"),"nothing unknown, nothing for a truck that is not owned")
	main._horn(); check(main.horn_audio.stream==main.sounds.horn_stream(0,"deep"),"the horn button plays the new horn")
	check(main.truck._visual.find_children("Stripe*","",true,false).size()+main.truck._visual.get_children().filter(func(n: Node) -> bool: return str(n.name).contains("MeshInstance") and (n as Node3D).scale.x<0.02).size()>=4,"two stripes on each side")
	check(float(main.truck._head_lights[0].spot_range)>30.0,"bright lights reach further")
	var again = load("res://scripts/economy.gd").new(); again.save_path = e.save_path; again.load_progress()
	check(again.extra(0,"stripe")=="marigold" and again.has_extra("dash","taxi"),"the save keeps them")
	main.cockpit._ensure_views(main.camera); main.cockpit._build_interior(main.truck); check(main.cockpit._interior.has_node("DashToy"),"the toy stands on the dashboard")
	main.cockpit.outside = true; main.cockpit.update_view(false,main.truck,main.camera,false,2); check(main.cockpit._outside_box.visible,"side mirrors in the outside view")
	main.cockpit.outside = false; main.cockpit.update_view(false,main.truck,main.camera,false,2); check(not main.cockpit._outside_box.visible,"and off when switched off")
	# Sounds.
	main._start_quick({"region":0,"truck":0,"traffic":0}); main.sounds.played.clear()
	main.truck._take_impact(1.0,Vector2(-1,0)); main._step_sounds(); main.truck._take_impact(12.0,Vector2(-1,0)); main._step_sounds()
	check(main.sounds.played.get("hit_light",0)==1 and main.sounds.played.get("hit_heavy",0)==1,"a bump is dull, a crash is metal")
	var side: Vector2 = main.world.edge_limits(400.0); main.truck.reset_at(400.0); main.truck.lateral_m = side.y-0.7; main.truck.heading_error = 0.06; main.truck.speed_mps = 9.0
	for i in 5: main.truck.step(1.0/60.0,0.3,0.0,0.0,false)
	main._step_sounds(); check(main.sounds.rubbing>0.2,"along a rail it scrapes (%.2f)"%main.sounds.rubbing)
	# Own songs.
	OwnMusic.remove_all(); var from: String = ProjectSettings.globalize_path("res://assets/audio/work/paid.ogg")
	check(OwnMusic.add(PackedStringArray([from,ProjectSettings.globalize_path("res://project.godot")]))==1,"a song is added, another file is not")
	check(OwnMusic.add(PackedStringArray([from]))==0,"the same song only once")
	main.sounds.choose_music(1); check(main.sounds.song_count()==1 and main.sounds.music.stream!=main.sounds._road_music,"it plays instead of the game's music")
	main.sounds.choose_music(2); main.sounds.update(0.1,{"music_volume":1.0},true,5.0,0); check(float(main.sounds.levels.music)==0.0,"with the music app the game stays quiet")
	OwnMusic.remove_all(); main.sounds.choose_music(0); check(main.sounds.music.stream==main.sounds._road_music and OwnMusic.list().is_empty(),"all removed again")
	e.reset_career(); for i in 3: main.journeys.delete_slot(i)
	print("%d failed"%fails); quit(1 if fails>0 else 0)
