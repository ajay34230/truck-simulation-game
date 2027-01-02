extends SceneTree
## Files of the realistic look (P02.8) and what loads them (P02.6, P03.1): licence listed, small enough, right
## names, no master pictures, one sky and only used surfaces in memory, a sky for every case.
const FOLDER := "res://assets/realism/"
const LIST := "res://docs/realism/PHONE_COPIES.csv"
## Most bytes a file may have in the app, by folder.
const MOST := {"life":320_000,"surfaces":1_300_000,"ground":3_200_000,"far":700_000,"fx":500_000,"trees":1_500_000,"skies":800_000,"trucks":6_000_000,"cabin":6_000_000,"models":3_000_000,"pictures":5_000_000}
const ENDINGS := {"ground":["_c.webp","_n.webp","_orm.webp"],"surface":["_c.webp","_n.webp","_orm.webp"],"sky":[".webp",".json"],"plants":[".webp",".json"]}
const MAY_BE_SOLD := ["Own work", "CC0","his own","Public domain"]
var failed: int = 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else: failed += 1; print("FAIL ",label)
## On its own, so that nothing here still holds the last surface.
func _open_all() -> Array:
	return RealismKit.SURFACES.keys().filter(func(n: String) -> bool: return not RealismKit.has(n) or RealismKit.surface(n)==null)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var listed: Dictionary = {}; var bad: Array = []; var gone: Array = []
	var file := FileAccess.open(LIST,FileAccess.READ); var head: PackedStringArray = file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size()<head.size(): continue
		var d: Dictionary = {}
		for i in head.size(): d[head[i]] = row[i]
		if str(d.maker).is_empty() or str(d.page).is_empty() or not MAY_BE_SOLD.any(func(l: String) -> bool: return str(d.licence).begins_with(l)): bad.append(d.file)
		for ending: String in ENDINGS.get(d.kind,[str(d.file).get_extension().insert(0,".") if not str(d.file).get_extension().is_empty() else ".webp"]):
			var path: String = str(d.file).trim_suffix(ending)+ending; listed[path] = true
			if not FileAccess.file_exists(FOLDER+path): gone.append(path)
	check(listed.size()>50 and bad.is_empty(),"every copy names maker, page and a licence that allows a paid game: %s"%[bad])
	check(gone.is_empty(),"every listed copy is there: %s"%[gone])
	var stray: Array = []; var heavy: Array = []; var names: Array = []; var wide: Array = []; var total: int = 0
	var right := RegEx.create_from_string("^[A-Za-z0-9_]+(\\.[a-z0-9]+)+$")
	for folder: String in DirAccess.get_directories_at(FOLDER):
		for f: String in DirAccess.get_files_at(FOLDER+folder):
			if f.ends_with(".import") or f.ends_with(".uid"): continue
			var path: String = folder+"/"+f; var size: int = FileAccess.get_file_as_bytes(FOLDER+path).size(); total += size
			# Godot unpacks the pictures of a listed model beside it, under its name.
			if not listed.has(path) and not listed.keys().any(func(l: String) -> bool: return l.ends_with(".glb") and path.begins_with(l.trim_suffix(".glb")+"_")) and not (folder=="pictures" and listed.keys().any(func(l: String) -> bool: return l.get_basename()==path.get_basename())): stray.append(path)
			if size>int(MOST.get(folder,0)): heavy.append([path,size])
			if right.search(f)==null: names.append(path)
			if f.ends_with(".webp") and folder!="ground":
				var pic: Texture2D = load(FOLDER+path)
				if pic==null or maxi(pic.get_width(),pic.get_height())>(4096 if folder=="far" or f.ends_with("_ring.webp") else 2048): wide.append(path)
	check(stray.is_empty(),"no file without a line in the list: %s"%[stray])
	check(heavy.is_empty(),"no file over the size for its kind: %s"%[heavy])
	check(names.is_empty(),"plain file names: %s"%[names])
	check(wide.is_empty(),"no master-size picture inside the app: %s"%[wide])
	check(total<255_000_000,"all copies together %d MB, under 255, 25 of them (surfaces) stay out of the app (77 of it are the full-size PNG files the owner wants kept as they are)"%(total/1_000_000))
	# A sky for every region, hour and weather, the same one for the same mission.
	var none: Array = []; var wrong: Array = []
	for region in 10:
		for hour in 4:
			for weather in LookCatalogue.WEATHER.size():
				var skies: Array[String] = LookCatalogue.skies_for(region,hour,weather)
				if skies.is_empty() or skies.any(func(n: String) -> bool: return not RealSky.there(n)): none.append([region,hour,weather])
				if LookCatalogue.pick(skies,"trip 7")!=LookCatalogue.pick(skies,"trip 7"): wrong.append([region,hour,weather])
	check(none.is_empty(),"a sky for all 480 cases: %s"%[none])
	check(wrong.is_empty(),"the same mission keeps its sky")
	var seen: Dictionary = {}
	for i in 40: seen[LookCatalogue.pick(LookCatalogue.skies_for(1,0,0),"trip %d"%i)] = true
	check(seen.size()>1,"other missions get other skies (%d)"%seen.size())
	var two: Array[String] = ["a","b"]
	check(LookCatalogue.pick(two,"x",["a"])=="b" and LookCatalogue.pick(two,"x",["a","b"]) in two,"the last skies are skipped while another fits")
	# One sky in memory.
	var sky := RealSky.new(); check(sky.show("TharSunset") and sky.on,"a sky shows"); var first: WeakRef = weakref(sky.in_memory())
	check(sky.show("qwantani_noon") and first.get_ref()==null,"the old sky leaves the memory")
	first = weakref(sky.in_memory()); sky.ask("AmberCanyon",true,1.0); check(first.get_ref()==null and sky.waiting(),"a sky fetched in a tunnel frees the old one first")
	for i in 300:
		if sky.take(): break
		await process_frame
	check(sky.name=="AmberCanyon" and sky.in_memory()!=null and sky.in_memory().get_width()<=1024,"and is there soon after, small when small was chosen")
	check(not sky.show("no_such_sky") and not sky.on and sky.in_memory()==null,"without a picture the painted sky stays")
	for name: String in LookCatalogue.SKIES:
		sky.show(name); var to: Vector3 = sky.sun_direction()
		if to.y<=0.1 or absf(to.length()-1.0)>0.01: wrong.append(name)
	check(wrong.is_empty(),"the sun stands over the land in every sky: %s"%[wrong]); sky.drop()
	# Surfaces: shared, lighter on demand, gone when unused.
	wrong = _open_all()
	check(wrong.is_empty(),"every surface has its pictures: %s"%[wrong])
	check(RealismKit.in_memory().is_empty(),"unused surfaces leave the memory: %s"%[RealismKit.in_memory()])
	var a: ORMMaterial3D = RealismKit.surface("sand"); check(a==RealismKit.surface("sand"),"one material for every use of a surface")
	RealismKit.set_detail(RealismKit.COLOUR); check(a.normal_texture==null and a.orm_texture==null and a.albedo_texture!=null,"least detail is colour alone")
	RealismKit.set_detail(RealismKit.BUMPS); check(a.normal_texture!=null and a.orm_texture==null,"middle detail adds bumps")
	RealismKit.set_detail(RealismKit.FULL); check(a.normal_texture!=null and a.orm_texture!=null,"full detail adds shine")
	check(RealismKit.surface("no_such_surface")==null,"no surface of that name, no material")
	# Land and road of a region: seven layers in one picture, less of it on demand.
	for region: int in GroundLook.SETS:
		var set: Dictionary = GroundLook.SETS[region]; var stack: TextureLayered = load(GroundLook.FOLDER+str(set.file)+"_c.webp")
		check(GroundLook.has(region) and stack.get_layers()==set.layers.size() and stack.get_width()==1024,"region %d has its ground, %d layers"%[region,stack.get_layers()])
		var layers: Array = set.layers.map(func(l: Array) -> String: return l[0])
		check(set.land.all(func(n: String) -> bool: return n in layers) and GroundLook.ROADS.values().all(func(r: Array) -> bool: return r[0] in layers),"every land and road look has its layer")
		check(RoadMap.of(region).roads.all(func(r: Dictionary) -> bool: return GroundLook.ROADS.has(str(r.surface)) and RoadSurface.PROFILES.has(str(r.surface))),"every road there has a grip and a look")
		var mat: ShaderMaterial = GroundLook.material(region,"asphalt"); GroundLook.set_detail(0)
		check(mat.get_shader_parameter("pic_n")==null and mat.get_shader_parameter("pic_orm")==null and mat.get_shader_parameter("pic_c")!=null,"plain land needs one picture"); GroundLook.set_detail(2)
		check(mat.get_shader_parameter("pic_n")!=null and mat.get_shader_parameter("pic_orm")!=null,"full land has bumps and shine")
	# Approved models in place of the plain ones: every name leads to a file, near and far.
	var lost: Array = []
	for region: int in RealModels.REGIONS:
		for old: String in RealModels.REGIONS[region]:
			for v: Array in RealModels.REGIONS[region][old]:
				if SceneKit.parts("real:"+str(v[0])).is_empty(): lost.append(v[0])
			if not old.begins_with("shape:") and old!="bulb" and not ResourceLoader.exists("res://assets/models/%s.glb"%old): lost.append(old)
		for what: String in RealModels.STRIP[region]: if RealModels.strip(region,what)==null: lost.append(what)
	check(lost.is_empty(),"every plain model that is replaced has its realistic one: %s"%[lost]); SceneKit.forget()
	# What the game shows must be in the app: nothing that is used may stand in the list of files left out.
	var preset := ConfigFile.new(); preset.load("res://export_presets.cfg"); var left_out: PackedStringArray = str(preset.get_value("preset.0","exclude_filter","")).split(","); var missing: Array = []
	for used: String in ["assets/realism/trees/gulmohar.webp","assets/realism/trees/wheat.webp","assets/realism/trees/small/coconut.webp","assets/realism/fx/rain_glass_A.webp","assets/realism/fx/dust_smoke_1.webp","assets/realism/ground/snow_c.webp","assets/realism/models/pine_tree_01_a_far.glb"]:
		for rule: String in left_out: if used.match(rule.strip_edges()): missing.append(used)
	check(missing.is_empty() and str(preset.get_value("preset.0","include_filter","")).contains(".json"),"trees, rain and ground are part of the app: %s"%[missing])
	check(GroundLook.SETS.size()==10 and RealModels.REGIONS.size()==10 and GroundLook.land(Color.RED).a==0.0,"all ten regions have real ground and models, land is marked")
	print("RESULT %d failed"%failed); quit(1 if failed>0 else 0)
