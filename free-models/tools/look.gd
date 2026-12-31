extends SceneTree
var root3:Node3D; var tris:=0
func put(n:String,x:float,z:float,ry:=0.0,s:=1.0)->Node3D:
	var d:=GLTFDocument.new(); var st:=GLTFState.new(); var e:=d.append_from_file(ProjectSettings.globalize_path("res://"+(n if n.contains("/") else "m/"+n)+".glb"),st)
	if e!=OK: print("FAIL ",n,e); return null
	var o:Node3D=d.generate_scene(st); o.position=Vector3(x,0,z); o.rotation_degrees.y=ry; o.scale=Vector3.ONE*s; root3.add_child(o)
	for m in o.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count(): tris+=m.mesh.surface_get_array_index_len(i)/3
	return o
func plane(w:float,l:float,y:float,t:String,uv:Vector3,c:=Color.WHITE)->MeshInstance3D:
	var m:=MeshInstance3D.new(); var p:=PlaneMesh.new(); p.size=Vector2(w,l); m.mesh=p; var a:=StandardMaterial3D.new(); var im:=Image.load_from_file(ProjectSettings.globalize_path("res://"+t)); im.generate_mipmaps(); a.albedo_texture=ImageTexture.create_from_image(im); a.albedo_color=c; a.uv1_scale=uv; a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.material_override=a; m.position=Vector3(0,y,-60); root3.add_child(m); return m
func water(y:float):
	var m:=MeshInstance3D.new(); var p:=PlaneMesh.new(); p.size=Vector2(600,600); m.mesh=p; var a:=StandardMaterial3D.new(); a.albedo_color=Color(.10,.17,.16); a.roughness=.12; a.metallic=.2; m.material_override=a; m.position.y=y; root3.add_child(m)
func bank(z0:float,z1:float,y:float,w:=300.0):
	var m:=MeshInstance3D.new(); var p:=BoxMesh.new(); p.size=Vector3(w,12,z1-z0); m.mesh=p; var a:=StandardMaterial3D.new(); var im:=Image.load_from_file(ProjectSettings.globalize_path("res://aerial_mud_1.jpg")); im.generate_mipmaps(); a.albedo_texture=ImageTexture.create_from_image(im); a.albedo_color=Color(.8,.86,.62); a.uv1_triplanar=true; a.uv1_scale=Vector3(.12,.12,.12); m.material_override=a; m.position=Vector3(0,y-6,(z0+z1)/2); root3.add_child(m)
func dark(o:Node,f:float):
	for m in o.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var a=m.mesh.surface_get_material(i)
			if a is BaseMaterial3D and a.albedo_texture:
				var im:Image=a.albedo_texture.get_image(); if im.is_compressed(): im.decompress()
				im.convert(Image.FORMAT_RGB8); im.adjust_bcs(f,1.0,0.0); im.generate_mipmaps(); a.albedo_texture=ImageTexture.create_from_image(im); a.metallic=0.0
func arm(w:Node3D,side:String,pose:String):
	var j=JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://wrist_places.json")))[pose][side]["wrist_in_wheel"]
	var o:=put("c/arm_"+side+"_driving",0,0); var c=func(k,s): return Vector3(j[0][k],j[1][k],j[2][k])*s
	o.get_parent().remove_child(o); w.add_child(o); o.transform=Transform3D(Basis(c.call(0,1.0),c.call(2,1.0),c.call(1,-1.0)),c.call(3,1.0))
	var p:AnimationPlayer=o.find_children("*","AnimationPlayer",true,false)[0]; p.play(pose); p.seek(0,true); p.pause()
func cabin(steer:float)->Node3D:
	var h:=Node3D.new(); root3.add_child(h); h.position=Vector3(1.9,1.25,0)
	var P=func(n,x,y,z,ry=0.0,s=Vector3.ONE): var o=put(n,0,0); root3.remove_child(o); h.add_child(o); o.position=Vector3(x,y,z); o.rotation_degrees.y=ry; o.scale=s; return o
	P.call("c/cabin_shell",0,0,0)
	var d=P.call("c/car-dashboard",0,.35,-.47,0,Vector3(-1.36,1.12,1.0))
	for q in d.find_children("*steering_wheel*","",true,false): q.queue_free()
	dark(d,1.25); var pe=P.call("c/car-pedals",.5,.06,-.5); dark(pe,.7)
	P.call("c/driver_seat",.5,.12,.4); P.call("c/driver_seat",-.52,.12,.4); P.call("c/gear_lever",.12,.42,.02)
	var b:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=Vector3(.26,.4,.55); b.mesh=bm; var ma:=StandardMaterial3D.new(); ma.albedo_color=Color(.055,.055,.06); ma.roughness=.8; b.material_override=ma; b.position=Vector3(.12,.215,.02); h.add_child(b)
	var w=P.call("c/steering_wheel",.5,.86,-.1); w.rotation_degrees=Vector3(-40,0,0)
	arm(w,"r","drive"); arm(w,"l",OS.get_cmdline_user_args()[0].replace("cab_wide","drive").replace("cab_","").replace("cab","drive")); return h
func eyecam(name:String,h:Node3D,box:Node3D,at:Vector3,yaw:float,pitch:float,fov:float,size:Vector2i,mats:Dictionary):
	# a small second camera whose picture goes on a mirror glass or on the dashboard screen
	var v:=SubViewport.new(); v.size=size; v.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root3.add_child(v); var c:=Camera3D.new(); v.add_child(c); c.fov=fov; c.cull_mask=1
	c.transform=Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch),deg_to_rad(180+yaw),0)),h.position+at); c.current=true
	var m:MeshInstance3D=box.find_children(name,"MeshInstance3D",true,false)[0]; var ma:=StandardMaterial3D.new(); ma.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; ma.albedo_texture=v.get_texture(); ma.albedo_color=Color(.9,.93,.96); m.material_override=ma
func cabset(side:String)->Node3D:
	var h:=Node3D.new(); root3.add_child(h); h.position=Vector3(1.9,1.25,0); var o:=put("c/truck_cabin_"+side+"_drive",0,0); root3.remove_child(o); h.add_child(o); o.position=Vector3.ZERO
	for m in o.find_children("*","MeshInstance3D",true,false): m.layers=2
	var w:Node3D=o.find_children("steering_wheel","",true,false)[0]; arm(w,"r","drive"); arm(w,"l","drive")
	for m in w.find_children("*","MeshInstance3D",true,false): m.layers=2
	var t:=put("semi_box_trailer",1.9,8.4,180); dark(t,1.0)
	eyecam("mirror_glass_right",h,o,Vector3(1.45,1.2,-.5),9,-5,34,Vector2i(256,420),{}); eyecam("mirror_glass_left",h,o,Vector3(-1.45,1.2,-.5),-9,-5,34,Vector2i(256,420),{}); eyecam("rear_screen",h,o,Vector3(0,1.6,13.6),0,-14,52,Vector2i(512,218),{})
	return h
func _initialize(): go()
func go():
	var a:=OS.get_cmdline_user_args(); root3=Node3D.new(); root.add_child(root3)
	var env:=Environment.new(); var sky:=Sky.new(); var pm:=PanoramaSkyMaterial.new(); pm.panorama=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://sky.hdr"))); sky.sky_material=pm; env.background_mode=Environment.BG_SKY; env.sky=sky; env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.15; env.ambient_light_energy=1.0
	var we:=WorldEnvironment.new(); we.environment=env; root3.add_child(we); var su:=DirectionalLight3D.new(); su.rotation_degrees=Vector3(-46,{"trees":-30,"truck":28,"cab":-150,"cab_wide":-150,"cab_gear":-150,"cset":-150,"cset20":-150,"csetleft":-150,"csetwide":-150,"br_river":20,"br_steel":60,"br_cable":40,"br_timber":30,"br_rope":60}.get(a[0],-130),0); su.light_energy=1.5; su.light_color=Color(1,.95,.86); su.shadow_enabled=true; su.directional_shadow_max_distance=90; root3.add_child(su)
	var c:=Camera3D.new(); root3.add_child(c); c.current=true
	plane(400,400,-.02,"aerial_mud_1.jpg",Vector3(70,70,1),Color(.92,.84,.72))
	if a[0]=="street":
		c.position=Vector3(-1.2,2.5,13); c.rotation_degrees=Vector3(-4,-3,0); c.fov=62
		plane(8,400,0,"asphalt_01.jpg",Vector3(2,100,1))
		for q in [["roadside_dhaba_restaurant",-9.5,1,90],["pakistani_village_house",-12.5,-12,90],["indian_haveli_mansion",-13,-27,90],["petrol_pump_station",12,-7,-90],["kerala_style_house",15,-26,-90],["indian_apartment_building",-14,-46,90],["5_marla_house",14,-44,-90],["cell_phone_tower",24,-60,0],["south_indian_hindu_temple",-26,-84,90]]: put(q[0],q[1],q[2],q[3])
		for q in [["pakistani_decorated_truck",2.1,-6,180],["cargo_auto_rickshaw",-2.2,-3,0],["indian_tourist_bus",2.1,-24,180],["classic_indian_sedan_car",-2.1,-14,0],["red_commuter_motorcycle",-2.6,-22,0],["mini_cargo_truck",-2.1,-34,0],["bullock_cart_with_oxen",5.6,2.5,190]]: put(q[0],q[1],q[2],q[3])
		for q in [["indian_tea_seller",-5.6,4.5,60],["indian_farmer_character",-5.2,-4,60],["indian_woman_in_salwar_kameez",5.2,-3.5,-70],["sikh_man_in_turban",-5.8,2.6,100],["indian_village_woman",5.6,-14,-60],["brahman_cow",-5.4,6.4,120],["black_crow",-3.7,8.6,30],["brown_hen",-4.4,3.6,40],["labrador_retriever_dog",4.7,6.6,-40]]: put(q[0],q[1],q[2],q[3])
		for q in [["tree_small_02",-6.5,-19,0,1.3],["jacaranda_tree",19,-14,40,.7],["island_tree_01",-9,-36,20,1.5],["jacaranda_tree",-24,-62,0,.8],["searsia_lucida_a",7.6,-1.5,0,1],["didelta_spinosa_a",-7.4,6.3,0,.8],["wild_rooibos_bush_a",6,8.6,0,1.2]]: put(q[0],q[1],q[2],q[3],q[4])
		for i in 4: put("modern_led_street_light",4.6,-10.0-i*22,90)
	elif a[0].begins_with("cab"):
		plane(8,400,0,"asphalt_01.jpg",Vector3(2,100,1)); var h:=cabin(0); root3.remove_child(c); h.add_child(c); c.near=.03
		c.position=Vector3(.5,1.36,.46); c.fov=68; c.rotation_degrees=Vector3(-13,2,0)
		if a[0]=="cab_gear": c.position=Vector3(.42,1.45,.62); c.rotation_degrees=Vector3(-27,10,0); c.fov=78
		if a[0]=="cab_left": c.rotation_degrees=Vector3(-16,48,0)
		if a[0]=="cab_wide": c.position=Vector3(-.1,1.5,.7); c.rotation_degrees=Vector3(-20,0,0); c.fov=85
		put("semi_truck_tractor",-2,-26,180); put("semi_box_trailer",-2,-36,180); put("indian_tourist_bus",2,-30,0)
		put("roadside_dhaba_restaurant",-10,-22,90); put("jacaranda_tree",13,-30,0,.7); put("island_tree_01",-8,-14,0,1.4); put("sikh_man_in_turban",-5.5,-11,90); put("petrol_pump_station",14,-46,-90)
	elif a[0].begins_with("cset"):
		plane(8,400,0,"asphalt_01.jpg",Vector3(2,100,1)); var h:=cabset("left" if a[0]=="csetleft" else "right"); root3.remove_child(c); h.add_child(c); c.near=.03; c.fov=68
		c.position=Vector3(-.5 if a[0]=="csetleft" else .5,1.36,.46); c.rotation_degrees=Vector3(-12,-5 if a[0]=="csetleft" else 5,0)
		if a[0]=="cset20": root.size=Vector2i(2000,900)
		if a[0]=="csetwide": c.position=Vector3(-.1,1.5,.72); c.rotation_degrees=Vector3(-18,0,0); c.fov=85
		put("semi_truck_tractor",-2,-26,180); put("semi_box_trailer",-2,-36,180); put("indian_tourist_bus",2,-30,0); put("cargo_lorry",-2,24,180); put("blue_hatchback_car",1.9,22,0); put("mini_cargo_truck",-2.1,12,180); put("jacaranda_tree",9,24,0,.7); put("kerala_style_house",-12,30,90)
		put("roadside_dhaba_restaurant",-10,-22,90); put("jacaranda_tree",13,-30,0,.7); put("island_tree_01",-8,-14,0,1.4); put("sikh_man_in_turban",-5.5,-11,90); put("petrol_pump_station",14,-46,-90)
	elif a[0]=="newones":
		c.position=Vector3(0,2.6,15); c.rotation_degrees=Vector3(-2,0,0); c.fov=64; plane(8,400,0,"asphalt_01.jpg",Vector3(2,100,1))
		for q in [["indian_decorated_truck",2.0,0,180],["indian_auto_rickshaw",-2.0,5,0],["indian_state_transport_bus",-2.2,-8,0],["fuel_tanker_truck",2.1,-24,180],["flatbed_truck",-2.2,-32,0],["indian_farm_tractor",6.3,6,200],["orange_dump_truck",13,-16,-60],["electric_semi_truck",11,-1,215],["day_cab_semi_truck",-15,-34,40],["indian_kirana_grocery_shop",-7.4,3,60],["indian_tea_stall",-6.4,8.2,60],["indian_village_house",-13,-6,60],["indian_house",-14,-19,90],["indian_bus_stand",14,-34,-90],["highway_truck_stop",30,-52,-90],["coconut_palm_tree",-8.6,-3,0],["coconut_palm_tree",-10,-26,70],["date_palm_tree",8.4,-9,0],["date_palm_tree",8.2,-26,50],["steel_highway_guardrail",4.6,-3,90],["steel_highway_guardrail",4.6,-5.2,90],["steel_highway_guardrail",4.6,-7.4,90],["wooden_crate",-4.6,8.6,20],["wooden_crate",-4.4,7.4,50],["flyover_bridge",0,-110,0]]: put(q[0],q[1],q[2],q[3])
	elif a[0].begins_with("br_"):
		for m in root3.get_children(): if m is MeshInstance3D: m.queue_free()
		if a[0]=="br_river":
			water(-7.5); bank(-190,-90,-.05); bank(30,90,-.05); for i in 6: put("b/river_bridge_20m",0,20-i*20)
			put("semi_truck_tractor",-2.2,-20,180); put("semi_box_trailer",-2.2,-28.6,180); put("indian_state_transport_bus",2.2,2,0); put("coconut_palm_tree",-14,-96,0); put("jacaranda_tree",16,-100,0)
			c.position=Vector3(16,3.2,34); c.rotation_degrees=Vector3(-7,27,0); c.fov=58
		if a[0]=="br_steel":
			water(-5); bank(-140,-36,-.05); bank(12,60,-.05); for i in 2: put("b/steel_bridge_24m",0,-i*24)
			put("indian_decorated_truck",-1.9,-14,180); put("jacaranda_tree",-15,-44,0); put("island_tree_01",12,-46,0,1.5); c.position=Vector3(11,3.4,24); c.rotation_degrees=Vector3(-5,25,0); c.fov=60; plane(7.5,40,-.03,"asphalt_01.jpg",Vector3(2,10,1)).position.z=32
		if a[0]=="br_cable":
			water(-20); bank(-260,-86,-.1); bank(86,190,-.1); plane(8.6,60,-.02,"asphalt_01.jpg",Vector3(2,16,1)).position.z=119; put("b/cable_bridge_180m",0,0); put("container_truck",-2,10,180); put("cargo_lorry",2,40,0); put("indian_tourist_bus",-2,-30,180)
			c.position=Vector3(46,9,104); c.rotation_degrees=Vector3(1,30,0); c.fov=70
		if a[0]=="br_ontop":
			water(-20); bank(-260,-86,-.1); bank(86,190,-.1); put("b/cable_bridge_180m",0,0); put("container_truck",-2,-20,180); put("semi_truck_tractor",2,30,0); put("semi_box_trailer",2,38.6,0)
			c.position=Vector3(-2.0,3.0,84); c.rotation_degrees=Vector3(-2,-2,0); c.fov=60
		if a[0]=="br_timber":
			water(-3.6); bank(-90,-24,-.1); bank(4,40,-.1); for i in 4: put("b/timber_bridge_7m",0,-i*7)
			put("mini_cargo_truck",0,-10,180); for q in [["tree_small_02",-8,-29,0,1.4],["jacaranda_tree",9,-34,0,.9],["island_tree_02",-13,-36,0,2],["searsia_lucida_a",-5.5,5.5,0,1.2],["didelta_spinosa_a",-3.6,-25,0,1],["wild_rooibos_bush_a",4.5,-25,0,1.5]]: put(q[0],q[1],q[2],q[3],q[4])
			c.position=Vector3(8.5,2.2,4.5); c.rotation_degrees=Vector3(-7,40,0); c.fov=60
		if a[0]=="br_rope":
			water(-8); put("b/rope_footbridge_17m",0,0); bank(-60,-7,5.6,300); bank(8.6,30,.3,40); for q in [["jacaranda_tree",-9,-16,0,.9],["tree_small_02",7,-14,0,1.4],["island_tree_01",16,-20,0,1.6]]:
				var t=put(q[0],q[1],q[2],q[3],q[4]); t.position.y=5.6
			c.position=Vector3(13,4.5,13); c.rotation_degrees=Vector3(-4,42,0); c.fov=58
	elif a[0]=="truck":
		plane(8,400,0,"asphalt_01.jpg",Vector3(2,100,1)); var tr:=put("semi_truck_tractor",-1.6,0,180); dark(put("semi_box_trailer",-1.6,-8.6,180),1.0)
		c.position=Vector3(4.2,1.9,8.6); c.rotation_degrees=Vector3(1,33,0); c.fov=52; put("jacaranda_tree",-14,-14,0,.8); put("roadside_dhaba_restaurant",-12,-2,60); put("island_tree_02",7,-16,0,1.5)
	else:
		c.position=Vector3(0,3.2,19); c.rotation_degrees=Vector3(5,0,0); c.fov=60; var x:=-24.0
		for q in [["jacaranda_tree",-17,-9,0,1],["fir_tree_01_a",-7,-9,0,1],["pine_tree_01_a",0,-9,0,1],["fir_tree_01_b",6,-9,0,1],["pine_tree_01_c",12.5,-9,0,1],["jacaranda_tree_far",26,-14,30,1],["pine_tree_01_a_far",34,-30,0,1],["tree_small_02",-8,4,0,1],["island_tree_01",-3.4,4,0,1],["island_tree_02",1.6,4,0,1],["searsia_lucida_a",4.8,6,0,1],["searsia_lucida_b",6.6,6,0,1],["didelta_spinosa_a",8.6,6,0,1],["didelta_spinosa_b",10.4,6,0,1],["wild_rooibos_bush_a",4.6,10,0,1.5],["wild_rooibos_bush_b",5.8,10,0,1.5],["indian_farmer_character",-5.6,7,0,1],["mountainside",18,-2,-20,1],["namaqualand_boulder_04",-10.5,7,0,1],["rock_moss_set_01",-1,12,0,.4],["dead_tree_trunk_02",2.5,9.5,20,.7]]: put(q[0],q[1],q[2],q[3],q[4])
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://"+a[0]+".jpg"),.9); print(a[0]," triangles ",tris," draw calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); quit()
