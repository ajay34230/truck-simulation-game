extends SceneTree
## The owner's pictures: all of them are there in phone size, every one is used somewhere, they stand clear of the road and
## upright, and no stretch of road needs many more draws because of them.
var failed: int = 0
var checks: int = 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print(("PASS " if ok else "FAIL ")+label)
func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var names: Array[String] = []
	for start: String in ["shop_","hoarding_","wall_","poster_","fuel_station_sign"]: names.append_array(OwnPicture.named(start))
	check(names.size()>=17 and OwnPicture.named("shop_").size()>=8,"%d boards, hoardings, walls and posters found by their names"%names.size())
	var wide: Array = names.filter(func(n: String) -> bool: return maxi(OwnPicture.get_picture(n).get_width(),OwnPicture.get_picture(n).get_height())>2048)
	check(wide.is_empty(),"no picture of the road is wider than 2048: %s"%[wide])
	var all: Dictionary = {}
	for id in 10:
		var here: Array[String] = OwnPicture.near("wall_",id); var sheets: Array[String] = OwnPicture.near("poster_",id)
		for n: String in here+sheets: all[n] = true
		check(here.size() in [3,4,5] and sheets.size() in [2,3],"region %d has its own %d walls and %d posters"%[id,here.size(),sheets.size()])
	check(all.size()==OwnPicture.named("wall_").size()+OwnPicture.named("poster_").size(),"every wall and poster hangs somewhere: %d"%all.size())
	for one: String in ["sign_direction_green","sign_place_name","sign_km_stone","sign_small","menu_background"]: check(OwnPicture.get_picture(one)!=null,one+" is there")
	for id: String in ["peacock","sunrise","tigers"]: check(Fleet.art(id)!=null and Fleet.extra_price("art",id)>0,"truck painting "+id)
	check(Fleet.art("plain")==null and Fleet.extras_for("open").has("art") and Fleet.extras_for("trailer").has("art"),"every truck can wear a painting: cab, roof and the board over the windscreen")
	var bank: RefCounted = load("res://scripts/economy.gd").new(); bank.save_path="user://own_pictures_test.cfg"; var money: int = bank.coins
	check(bank.extra(0,"art")=="elephants" and bank.fit_extra(0,"art","plain") and bank.extra(0,"art")=="plain" and bank.fit_extra(0,"art","elephants") and bank.coins==money,"the painting a truck comes with can be taken off and put back for free")
	check(not bank.has_extra("art","elephants",1),"another truck has to buy that painting")
	var traffic: RefCounted = load("res://scripts/traffic_fleet.gd").new()
	check(traffic._sheets("city_bus").size()==4 and traffic._sheets("box_truck_small").size()==14,"four painted buses and fourteen painted trucks drive in the traffic")
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.set_process(false); main.set_physics_process(false)
	for index: int in [5,8]:
		main.truck.setup(main.world,index,{"color":"#c43a2f","look":{"art":"tigers"}},50.0); var on: Node = main.truck.trailer if index==8 else main.truck
		var painted: bool = on.find_children("*","MeshInstance3D",true,false).any(func(m: Node) -> bool: return m.material_override is ShaderMaterial and (m.material_override.get_shader_parameter("painting")==Fleet.art("tigers") or m.material_override.get_shader_parameter("art")==Fleet.art("tigers")))
		check(painted,"%s wears its painting"%Fleet.TRUCKS[index].name)
	var used: Dictionary = {}; var signs: Dictionary = {}
	for id in 10:
		main._set_region(id); var net: RoadMap = main.world.map; var here: Dictionary = {}; var bad: Array = []; var most: int = 0
		for road: int in range(0,net.roads.size(),1 if id in [1,2,5] else 2):
			var end: float = float(net.roads[road].length); var s: float = 130.0
			while s<end:
				main.world.follow(road,s,true); var w: Node = main.world.road(road); var draws: int = 0
				for item: MultiMeshInstance3D in main.world.find_children("*_picture_*","MultiMeshInstance3D",true,false):
					if item.is_queued_for_deletion(): continue
					var name: String = str(item.name).get_slice("_picture_",1); here[name] = true; used[name] = true; draws += 1
					if item.has_meta("seen"): continue
					item.set_meta("seen",true)
					for i in (item.get_meta("places") as Array).size():
						var x: Transform3D = item.get_meta("places")[i]
						if absf(x.basis.y.normalized().y-1.0)>0.01 or x.basis.determinant()<=0.0: bad.append([name,"turned"])
						if name.begins_with("hoarding") or name.begins_with("wall"):
							var p: Dictionary = w.pose(s); var near: float = 1.0e9
							for q in range(-26,27): near = minf(near,Vector2(Vector3(w.pose(clampf(s+float(q)*10.0,1.0,end-1.0)).position).x-x.origin.x,Vector3(w.pose(clampf(s+float(q)*10.0,1.0,end-1.0)).position).z-x.origin.z).length())
							if near<float(p.width)*0.5+2.0: bad.append([name,"on the road",near])
				for small: Node in get_nodes_in_group("small_signs"): signs[small.get_meta("sign")] = true
				most = maxi(most,draws); s += 500.0
			await process_frame
		check(here.size()>=(4 if id in [3,4] else 6) and bad.is_empty(),"region %d: %d different pictures, all upright and beside the road: %s"%[id,here.size(),bad.slice(0,3)])
		check(most<=90,"region %d: at most %d picture draws in all loaded road"%[id,most])
	check(names.all(func(n: String) -> bool: return used.has(n)),"every picture is used: missing %s"%[names.filter(func(n: String) -> bool: return not used.has(n))])
	check(RoadSign.SMALL.all(func(n: String) -> bool: return signs.has(n)),"every small sign is used: missing %s"%[RoadSign.SMALL.filter(func(n: String) -> bool: return not signs.has(n))])
	# The lowest level has the walls in half size, every other one in full, and a region that is left takes its walls along.
	var full: int = OwnPicture.get_picture("wall_neel_chai").get_width(); var skin: ShaderMaterial = OwnPicture.material("wall_neel_chai")
	OwnPicture.set_small(false); check(skin.get_shader_parameter("pic").get_width()==full,"walls are full size on the normal levels")
	OwnPicture.set_small(true); check(skin.get_shader_parameter("pic").get_width()*2==full and OwnPicture.material("hoarding_tea").albedo_texture==OwnPicture.get_picture("hoarding_tea"),"and half size on the lowest, other pictures stay as they are")
	OwnPicture.set_small(false); check(skin.get_shader_parameter("pic").get_width()==full,"and full again afterwards")
	check(OwnPicture.named("wall_").filter(func(n: String) -> bool: return OwnPicture.get_picture(n).get_width()>1024 and not ResourceLoader.exists(OwnPicture.FOLDER+"small/"+n+".webp")).is_empty(),"every large wall has its small copy")
	check(OwnPicture.material("poster_circus") is ShaderMaterial and OwnPicture.material("hoarding_tea") is StandardMaterial3D and OldWall.mesh().get_aabb().end.y<2.7,"posters and wall paintings are part of an old wall, hoardings are not")
	main._set_region(4 if int(main.world.region_id)!=4 else 5); OwnPicture.forget(); check(not OwnPicture._stuff.keys().any(func(k: String) -> bool: return k.begins_with("wall_")),"painted walls leave memory with their region")
	main.free(); print("own_pictures: %d checks, %d failures"%[checks,failed]); quit(1 if failed else 0)
