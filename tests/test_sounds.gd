extends SceneTree
## Every truck sounds different, wear is heard and goes away after the repair, never more than 12 sounds,
## files small, loops without a click, volume switches, tunnel, cabin, workshop, traffic and people.
const Traffic = preload("res://scripts/traffic_fleet.gd")
const Main = preload("res://scenes/main.tscn")
var fails: int = 0
func check(ok: bool, text: String) -> void:
	print(("PASS " if ok else "FAIL ")+text); if not ok: fails += 1

func _state(wear: Dictionary = {}, damage: float = 0.0, more: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {"truck":1,"rpm":1400.0,"idle":750.0,"redline":3000.0,"throttle":0.6,"speed":11.0,"brake":0.0,"wear":wear,"damage":damage,"bump":0.3,"heavy":true,"running":true}
	s.merge(more,true); return s

func _initialize() -> void:
	# Files and trucks.
	var bank := SoundBank.new(); var engines: Dictionary = {}; var horns: Dictionary = {}; var heavy: int = 0
	check(TruckVoice.ENGINES.size()==Fleet.TRUCKS.size(),"a sound for each of %d trucks"%Fleet.TRUCKS.size())
	for i in Fleet.TRUCKS.size():
		bank.prepare(i,i); check(bank.missing().is_empty(),"%s: every recording is there %s"%[Fleet.TRUCKS[i].name,bank.missing()])
		engines[hash(bank.sound(str(TruckVoice.ENGINES[i].idle)).packet_sequence.packet_data)] = i; horns[hash(bank.sound(str(TruckVoice.ENGINES[i].horn)).packet_sequence.packet_data)] = i
		heavy = maxi(heavy,bank.bytes())
	check(engines.size()==Fleet.TRUCKS.size() and horns.size()==Fleet.TRUCKS.size(),"%d different engines, %d different horns"%[engines.size(),horns.size()])
	check(heavy<6*1024*1024,"a trip holds %.1f MB of sound"%(heavy/1048576.0))
	var voices: Dictionary = {}
	for kind: String in Traffic.TYPES: if SoundBank.VEHICLES.has(kind): voices[str(SoundBank.VEHICLES[kind])] = true
	check(Traffic.TYPES.keys().all(func(k: String) -> bool: return SoundBank.VEHICLES.has(k)) and voices.size()>=6,"every vehicle in traffic has a voice, %d different ones"%voices.size())
	# Loops: the end meets the beginning no harder than any other place in the sound.
	var worst: float = 0.0; var where: String = ""
	for path: String in bank.paths():
		if not SoundBank.is_loop(path): continue
		var j: float = _join(bank.sound(path)); if j>worst: worst = j; where = path
	check(worst<1.6,"no loop clicks, the hardest join is %.2f of its loudest step (%s)"%[worst,where])
	# Wear is heard.
	check(TruckVoice.faults(_state()).is_empty() and TruckVoice.complaints({},0.0).is_empty(),"a new truck has no bad sound")
	var parts: Dictionary = {"engine":"knock","brakes":"squeal","suspension":"squeak","tyres":"hum","transmission":"whine","bodywork":"rattle","fuel_system":"sputter"}
	for part: String in parts:
		var more: Dictionary = {"brake":0.7} if part=="brakes" else {}
		var at: Callable = func(w: float) -> float: return float(TruckVoice.faults(_state({part:w},0.0,more)).get(parts[part],{"level":0.0}).level)
		check(at.call(15.0)==0.0 and at.call(95.0)>0.1 and at.call(95.0)>at.call(72.0),"worn %s: %s (%.2f, %.2f)"%[part,parts[part],at.call(72.0),at.call(95.0)])
	check(TruckVoice.faults(_state({"engine":95.0,"brakes":95.0,"bodywork":95.0,"tyres":95.0,"transmission":95.0},80.0)).size()==3,"at most three worn parts at once")
	check(TruckVoice.faults(_state({},90.0)).has("rattle"),"a crashed truck rattles")
	check(TruckVoice.hard_start({"engine":60.0},0.0) and not TruckVoice.hard_start({"engine":10.0},0.0),"a worn engine starts hard")
	var low: Dictionary = TruckVoice.motor(1,_state({},0.0,{"rpm":760.0,"throttle":0.0})); var high: Dictionary = TruckVoice.motor(1,_state({},0.0,{"rpm":2700.0,"throttle":1.0}))
	check(low.idle.level>low.pull.level and high.pull.level>high.idle.level and high.pull.pitch>low.pull.pitch,"idle at the bottom, pulling above, higher with revs")
	var even: float = 0.0; var rough: float = 0.0
	for i in 40:
		even = maxf(even,absf(TruckVoice.motor(1,_state(),i*0.13).pull.pitch/TruckVoice.motor(1,_state(),0.0).pull.pitch-1.0)); rough = maxf(rough,absf(TruckVoice.motor(1,_state({"engine":100.0}),i*0.13).pull.pitch/TruckVoice.motor(1,_state(),0.0).pull.pitch-1.0))
	check(even==0.0 and rough>0.03,"a new engine turns evenly, a worn-out one does not (%.3f)"%rough)
	# In the game, with real players on the silent sound card.
	var main = Main.instantiate(); root.add_child(main); await process_frame
	var set: Dictionary = {"master_volume":1.0,"engine_volume":0.8,"cabin_volume":0.8,"traffic_volume":0.8,"ambience_volume":0.6,"music_volume":0.5}
	for i in 3: main.journeys.delete_slot(i)
	main.economy.owned[1] = true; main._start_quick({"region":2,"truck":1,"traffic":3}); var g: GameAudio = main.sounds
	g.silent = false; g.road.silent = false
	check(g._engine_on and g.idle.stream!=null,"the engine starts with the trip")
	main.truck.component_wear = {"engine":95.0,"bodywork":95.0,"tyres":95.0,"transmission":95.0}; main.truck.damage = 60.0
	var most: int = 0; var seen: Dictionary = {}
	for i in 240:
		if i%20==0: g.cue("crate",0.6,set); g.road.call_out("horn_bus",main.truck.global_position+Vector3(5,0,5)); g.blow(1,"plain",set)
		main.truck.speed_mps = 9.0; main.truck.rpm = 1700.0; g.rubbing = 0.7; g.pouring = i>100
		main._hear_truck(); g.road.step(0.05,main.truck,main.traffic,main.life,"city"); g.update(0.05,set,true,9.0,3)
		most = maxi(most,g.playing()); for f: String in g.heard: seen[f] = true
		await process_frame
	check(most<=GameAudio.MOST and most>=8,"never more than %d sounds at once (most %d)"%[GameAudio.MOST,most])
	check(seen.has("knock") and seen.has("rattle"),"the worn truck is heard: %s"%str(seen.keys()))
	main.truck.component_wear = {}; main.truck.damage = 0.0; g.rubbing = 0.0; g.pouring = false
	for i in 40: main._hear_truck(); g.update(0.05,set,true,9.0,0)
	check(g.heard.is_empty() and float(g.levels.fault0)==0.0 and float(g.levels.fault1)==0.0,"after the repair it is gone")
	# Volume switches.
	var run := func(key: String) -> Dictionary:
		var s: Dictionary = set.duplicate(); s[key] = 0.0; main.truck.component_wear = {"bodywork":95.0,"engine":95.0}
		for i in 60: main.truck.speed_mps = 12.0; main.truck.rpm = 1700.0; main._hear_truck(); g.update(0.05,s,true,12.0,2)
		var out: Dictionary = g.levels.duplicate(); out.around = g.road.level; out.horn = g.horn.volume_db; return out
	var a: Dictionary = run.call("engine_volume"); check(a.pull==0.0 and a.idle==0.0 and a.around>0.0,"Engine switches the engine off, not the rest")
	a = run.call("cabin_volume"); check(a.road==0.0 and a.pull>0.0,"Cabin and worn parts does what it says")
	a = run.call("traffic_volume"); check(a.around==0.0 and a.place==0.0 and a.pull>0.0,"Traffic and people does what it says")
	a = run.call("ambience_volume"); check(a.rain==0.0 and a.wind==0.0 and a.pull>0.0,"Wind and rain does what it says")
	# Room: cabin, tunnel.
	main.camera_mode = 1; g.tunnel(1.0)
	for i in 40: main._hear_truck(); g.update(0.05,set,true,9.0,2)
	var at: int = AudioServer.get_bus_index("Around")
	check(AudioServer.is_bus_effect_enabled(at,0) and AudioServer.get_bus_effect(at,0).cutoff_hz<3000.0 and AudioServer.get_bus_volume_db(at)<-4.0,"in the cabin the world is duller")
	check(AudioServer.is_bus_effect_enabled(at,1) and g._players.rain.stream==g.bank.sound("places/rain_roof"),"echo in the tunnel, rain on the roof")
	main.camera_mode = 0; g.tunnel(0.0)
	for i in 60: main._hear_truck(); g.update(0.05,set,true,9.0,2)
	check(not AudioServer.is_bus_effect_enabled(at,0) and not AudioServer.is_bus_effect_enabled(at,1),"outside again, clear again")
	# Things that happen once.
	g.played.clear(); g._gear_was = "2"; g.state.gear = "3"; g._happenings(0.1,set); g.state.wear = {"transmission":90.0}; g.state.gear = "4"; g._happenings(0.1,set)
	check(g.played.get("gear",0)==1 and g.played.get("gear_grind",0)==1,"a gear change clicks, a worn gearbox grinds")
	g.state.brake = 0.6; for i in 8: g._happenings(0.1,set)
	g.state.brake = 0.0; g._happenings(0.1,set); check(g.played.get("air_brake",0)==1,"air brakes breathe out when the pedal is let go")
	for what: String in ["door_down","door_up","tools","air_gun","spray","lift"]: check(g.workshop(what,set)>0.2,"workshop: %s"%what)
	check(RoadSounds.voice_of("old_woman")=="woman" and RoadSounds.voice_of("farmer")=="man" and RoadSounds.voice_of("worker_blue_shirt")=="worker" and RoadSounds.animal_of("goat_white")=="goat","men, women, workers and animals have their own voice")
	for extra: String in GameAudio.HORNS: check(g.horn_stream(0,extra)!=g.horn_stream(0,"plain") and Fleet.extra_price("horn",extra)>0,"horn to buy: %s"%extra)
	main._show_menu(); g.update(0.1,set,false,0.0,0); check(not g._engine_on,"in the menu the engine is off")
	for i in 3: main.journeys.delete_slot(i)
	print("%d failed"%fails); quit(1 if fails>0 else 0)

## Step from the last sample to the first against the loudest step inside.
func _join(s: AudioStreamOggVorbis) -> float:
	var play := s.instantiate_playback(); var was: bool = s.loop; s.loop = false
	play.start(0.0); var n: int = int(s.get_length()*AudioServer.get_mix_rate()); var x: PackedVector2Array = play.mix_audio(1.0,n); s.loop = was
	if x.size()<n-64 or n<200: return 0.0
	var steps: PackedFloat32Array = []
	for i in range(1,n-32): steps.append(absf(x[i].x-x[i-1].x))
	steps.sort(); return absf(x[0].x-x[n-32].x)/maxf(0.0001,steps[steps.size()-1])
