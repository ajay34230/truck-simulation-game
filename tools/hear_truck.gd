extends SceneTree
## Records what the game itself plays, to listen without a phone build:
##   godot --headless --path . --script res://tools/hear_truck.gd -- FOLDER name ...
## Names: truck_0 to truck_7 (new trucks), new, service, broken (one truck in three states), echo_0 to echo_3.
const SET: Dictionary = {"master_volume":1.0,"engine_volume":0.9,"cabin_volume":0.9,"traffic_volume":0.8,"ambience_volume":0.6,"music_volume":0.0,"horn_volume":0.8}
const WEAR: Dictionary = {"service":{"engine":62.0,"brakes":70.0,"bodywork":50.0,"tyres":60.0,"suspension":55.0,"transmission":45.0},
	"broken":{"engine":97.0,"brakes":95.0,"bodywork":95.0,"tyres":80.0,"suspension":90.0,"transmission":92.0,"fuel_system":90.0}}
const ECHO: Array = [[0.0,0.0],[0.45,0.25],[0.85,0.38],[1.0,0.55]]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args(); var rec := AudioEffectRecord.new(); rec.format = AudioStreamWAV.FORMAT_16_BITS
	var g := GameAudio.new(); root.add_child(g); await process_frame
	g.silent = false; g.road.silent = false; AudioServer.add_bus_effect(0,rec)
	for n in range(1,args.size()):
		var what: String = args[n]; rec.set_recording_active(true); await _drive(g,what); rec.set_recording_active(false)
		var wav: AudioStreamWAV = rec.get_recording()
		print(what," ",error_string(wav.save_to_wav(args[0].path_join(what+".wav"))) if wav!=null else " nothing recorded")
		g.stop_engine(); for i in 20: g.update(0.05,SET,false,0.0,0)
	quit()

func _drive(g: GameAudio, what: String) -> void:
	var truck: int = int(what.get_slice("_",1)) if what.begins_with("truck_") else 2
	var p: Dictionary = TruckPowertrain.profile(Fleet.frame(truck)); var echo: bool = what.begins_with("echo_")
	var s: Dictionary = {"truck":truck,"idle":float(p.idle),"redline":float(p.redline),"wear":WEAR.get(what,{}),"damage":70.0 if what=="broken" else 0.0,"heavy":Fleet.frame(truck)>0,"gear":"N","gravel":0.0}
	g.state = s; g.prepare(truck,1)
	if echo:
		var fx: AudioEffectReverb = AudioServer.get_bus_effect(AudioServer.get_bus_index("Truck"),1); fx.room_size = maxf(0.1,float(ECHO[int(what.right(1))][0]))
		g._engine_on = true
	else: g.start_engine(SET)
	var t: float = 0.0; var last: int = Time.get_ticks_usec(); var horned: int = 0; var v: float = 0.0; var gear: int = 0; var length: float = 6.0 if echo else 15.0
	while t<length:
		await process_frame
		var now: int = Time.get_ticks_usec(); var dt: float = (now-last)/1000000.0; last = now; t += dt
		var gas: float = 0.0; var brake: float = 0.0
		if echo: gas = 0.6; v = 10.0; gear = 3
		elif t>4.5 and t<11.0: gas = 0.85
		elif t>=11.0 and t<13.2: brake = 0.7
		var rpm: float = float(p.idle)
		if gear>0: rpm = TruckPowertrain.running_rpm(Fleet.frame(truck),gear,v,float(Fleet.SPECS[truck].wheel),gas)
		if not echo:
			v = maxf(0.0,v+(2.1*gas-5.5*brake)*dt)
			if gas>0.0 and gear==0: gear = 1
			if gas>0.0 and gear<5 and rpm>float(p.redline)*0.78: gear += 1
			if v<0.3 and brake>0.0: gear = 0
		s.rpm = lerpf(float(s.get("rpm",p.idle)),rpm,1.0-exp(-7.0*dt)); s.throttle = gas; s.brake = brake; s.speed = v; s.running = true; s.gear = "N" if gear==0 else str(gear)
		s.bump = 0.5*absf(sin(t*2.7))*float(v>3.0)
		if t>(2.0 if echo else 13.9) and horned==0: horned = 1; g.blow(truck,"plain",SET)
		if echo: g.in_tunnel = 1.0
		g.update(dt,SET,true,v,0)
		if echo:
			var at: int = AudioServer.get_bus_index("Truck"); (AudioServer.get_bus_effect(at,1) as AudioEffectReverb).wet = float(ECHO[int(what.right(1))][1])
