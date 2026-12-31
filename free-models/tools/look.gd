extends SceneTree
var root3:Node3D; var tris:=0
func put(n:String,x:float,z:float,ry:=0.0,s:=1.0)->Node3D:
	var d:=GLTFDocument.new(); var st:=GLTFState.new(); var e:=d.append_from_file(ProjectSettings.globalize_path("res://m/"+n+".glb"),st)
	if e!=OK: print("FAIL ",n,e); return null
	var o:Node3D=d.generate_scene(st); o.position=Vector3(x,0,z); o.rotation_degrees.y=ry; o.scale=Vector3.ONE*s; root3.add_child(o)
	for m in o.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count(): tris+=m.mesh.surface_get_array_index_len(i)/3
	return o
func plane(w:float,l:float,y:float,t:String,uv:Vector3,c:=Color.WHITE):
	var m:=MeshInstance3D.new(); var p:=PlaneMesh.new(); p.size=Vector2(w,l); m.mesh=p; var a:=StandardMaterial3D.new(); var im:=Image.load_from_file(ProjectSettings.globalize_path("res://"+t)); im.generate_mipmaps(); a.albedo_texture=ImageTexture.create_from_image(im); a.albedo_color=c; a.uv1_scale=uv; a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.material_override=a; m.position=Vector3(0,y,-60); root3.add_child(m)
func _initialize(): go()
func go():
	var a:=OS.get_cmdline_user_args(); root3=Node3D.new(); root.add_child(root3)
	var env:=Environment.new(); var sky:=Sky.new(); var pm:=PanoramaSkyMaterial.new(); pm.panorama=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://sky.hdr"))); sky.sky_material=pm; env.background_mode=Environment.BG_SKY; env.sky=sky; env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY; env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.15; env.ambient_light_energy=1.0
	var we:=WorldEnvironment.new(); we.environment=env; root3.add_child(we); var su:=DirectionalLight3D.new(); su.rotation_degrees=Vector3(-46,-130 if a[0]!="trees" else -30,0); su.light_energy=1.5; su.light_color=Color(1,.95,.86); su.shadow_enabled=true; su.directional_shadow_max_distance=90; root3.add_child(su)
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
	else:
		c.position=Vector3(0,3.2,19); c.rotation_degrees=Vector3(5,0,0); c.fov=60; var x:=-24.0
		for q in [["jacaranda_tree",-17,-9,0,1],["fir_tree_01_a",-7,-9,0,1],["pine_tree_01_a",0,-9,0,1],["fir_tree_01_b",6,-9,0,1],["pine_tree_01_c",12.5,-9,0,1],["jacaranda_tree_far",26,-14,30,1],["pine_tree_01_a_far",34,-30,0,1],["tree_small_02",-8,4,0,1],["island_tree_01",-3.4,4,0,1],["island_tree_02",1.6,4,0,1],["searsia_lucida_a",4.8,6,0,1],["searsia_lucida_b",6.6,6,0,1],["didelta_spinosa_a",8.6,6,0,1],["didelta_spinosa_b",10.4,6,0,1],["wild_rooibos_bush_a",4.6,10,0,1.5],["wild_rooibos_bush_b",5.8,10,0,1.5],["indian_farmer_character",-5.6,7,0,1],["mountainside",18,-2,-20,1],["namaqualand_boulder_04",-10.5,7,0,1],["rock_moss_set_01",-1,12,0,.4],["dead_tree_trunk_02",2.5,9.5,20,.7]]: put(q[0],q[1],q[2],q[3],q[4])
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://"+a[0]+".jpg"),.9); print(a[0]," triangles ",tris," draw calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); quit()
