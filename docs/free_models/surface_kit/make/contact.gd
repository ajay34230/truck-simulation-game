extends SceneTree
# contact: --script shot.gd -- sky.hdr out_dir name:yaw:pitch:zoom[:tx:ty] ...
var alb: Texture2DArray
var nrm: Texture2DArray
func stack(f: String) -> Texture2DArray:
	var im := Image.load_from_file(f); var w := im.get_width(); var a: Array[Image] = []
	for i in im.get_height() / w:
		var s := im.get_region(Rect2i(0, i * w, w, w)); s.convert(Image.FORMAT_RGB8); s.generate_mipmaps(); a.append(s)
	var t := Texture2DArray.new(); t.create_from_images(a); return t
func load_glb(f: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(f, s); return d.generate_scene(s)
func meshes(n: Node, o: Array) -> Array:
	if n is MeshInstance3D: o.append(n)
	for c in n.get_children(): meshes(c, o)
	return o
func dress(n: Node3D, shade: String, dust: float) -> void:
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = FileAccess.get_file_as_string("res://world_surface.gdshader")
	var im := Image.load_from_file(shade); im.generate_mipmaps()
	m.set_shader_parameter("surface_albedo", alb); m.set_shader_parameter("surface_normal_rough", nrm); m.set_shader_parameter("shade", ImageTexture.create_from_image(im)); m.set_shader_parameter("dust", dust)
	for x in meshes(n, []):
		var q := ArrayMesh.new()
		for i in x.mesh.get_surface_count():
			var st := SurfaceTool.new(); st.create_from(x.mesh, i); st.generate_tangents(); st.commit(q)
			q.surface_set_material(i, x.mesh.surface_get_material(i) if x.mesh.surface_get_material(i).resource_name == "world_glass" else m)
		x.mesh = q
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var size := "512"
	alb = stack("../lib/surfaces_albedo_%s.png" % size); nrm = stack("../lib/surfaces_normal_rough_%s.png" % size)
	var w := Node3D.new(); root.add_child(w)
	var e := WorldEnvironment.new(); var v := Environment.new(); var sk := Sky.new(); var pm := PanoramaSkyMaterial.new()
	pm.panorama = ImageTexture.create_from_image(Image.load_from_file(a[0])); sk.sky_material = pm; v.sky = sk; v.background_mode = Environment.BG_SKY
	v.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; v.background_energy_multiplier = 1.0; v.ambient_light_energy = 0.62; v.tonemap_mode = Environment.TONE_MAPPER_LINEAR; v.tonemap_exposure = 1.0; e.environment = v; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 12, 0); l.light_energy = 0.6; l.light_color = Color(1, 0.95, 0.87); l.shadow_enabled = true; l.directional_shadow_max_distance = 120; w.add_child(l)
	var g := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(400, 400); g.mesh = pl; var gm := StandardMaterial3D.new(); gm.roughness = 1.0; gm.uv1_scale = Vector3(100, 100, 1); gm.normal_enabled = true; gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for q in ["diff", "nor_gl"]:
		var im := Image.load_from_file("/mnt/project-files/truck-game/free-assets/surfaces/sandy_gravel_02/sandy_gravel_02_%s_1k.jpg" % q); im.generate_mipmaps()
		if q == "diff": gm.albedo_texture = ImageTexture.create_from_image(im)
		else: gm.normal_texture = ImageTexture.create_from_image(im)
	g.material_override = gm; g.position.y = -0.02; w.add_child(g)
	var cam := Camera3D.new(); cam.fov = 32; w.add_child(cam); cam.current = true
	for line in FileAccess.get_file_as_string(a[1]).split("\n", false):
		var p := line.split("|")   # glb, shade or -, dust, out, yaw, pitch, zoom
		var n := load_glb(p[0]); w.add_child(n)
		if p[1] != "-": dress(n, p[1], float(p[2]))
		for q in n.find_children("*", "AnimationPlayer", true, false):
			if q.get_animation_list().size() > 0: q.play(q.get_animation_list()[0]); q.seek(0.4, true); q.pause()
		for i in 2: await process_frame
		var bb := AABB(); var first := true
		for k in n.find_children("*", "Skeleton3D", true, false):
			for i in k.get_bone_count():
				var o: Vector3 = (k.global_transform * k.get_bone_global_pose(i)).origin; var b := AABB(o, Vector3.ZERO).grow(0.12); bb = b if first else bb.merge(b); first = false
		var bony := not first
		for x in ([] if bony else meshes(n, [])):
			var b: AABB = x.global_transform * x.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		var c := bb.get_center(); var r := bb.size.length() / 2.0 / sin(deg_to_rad(16)) * float(p[6]); var y := deg_to_rad(float(p[4])); var t := deg_to_rad(float(p[5]))
		cam.near = r * 0.02; cam.far = 1000; cam.position = c + Vector3(sin(y) * cos(t), sin(t), cos(y) * cos(t)) * r; cam.look_at(c)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(p[3], 0.9)
		n.queue_free(); await process_frame
	quit()
