extends SceneTree
## Every truck without and with all visible upgrades: ... --script res://tools/shoot_parts.gd -- out.png [levels] [wheels] [first] [count]
const Truck = preload("res://scripts/truck.gd")
class Flat extends Node:
	var total_length: float = 1000.0
	var region_id: int = 0
	func pose(s: float, _b: int = 0) -> Dictionary: return {"position":Vector3(0,0,-s),"forward":Vector3.FORWARD,"right":Vector3.RIGHT,"slope":0.0,"width":60.0,"surface":"asphalt","friction":1.0}
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args(); var n: float = float(a[1]) if a.size()>1 else 5.0; var rim: String = a[2] if a.size()>2 else "spoke"
	var first: int = int(a[3]) if a.size()>3 else 0; var count: int = int(a[4]) if a.size()>4 else 8
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new(); e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.environment = e; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8,2.6,0); root.add_child(sun)
	var ground := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(200,200); ground.mesh = plane; var g := StandardMaterial3D.new(); g.albedo_color = Color("#8d8b84"); ground.material_override = g; root.add_child(ground)
	var road := Flat.new(); root.add_child(road)
	var cam := Camera3D.new(); cam.fov = 40; root.add_child(cam); if a.size()>5: cam.fov = float(a[5])
	await process_frame
	var pics: Array[Image] = []
	for i in range(first,mini(8,first+count)):
		for full in [false,true]:
			var up: Dictionary = {"color":str(Fleet.TRUCKS[i].color)}
			if full: for c: String in TruckParts.SHOWN: up[c] = n
			if full: up.look = {"wheels":rim,"roof":"four","visor":"chrome","flaps":"red","horn":"tune"}
			var t: Node3D = Truck.new(); root.add_child(t); t.setup(road,i,up,0.0)
			var l: float = t.get_vehicle_length()
			for view in 2:
				cam.position = (Vector3(l*0.95,l*0.42,-l*1.05) if view==0 else Vector3(-l*1.05,l*0.38,l*0.95))+t.position; cam.look_at(t.position+Vector3(0,l*0.17,0))
				if a.size()>6: cam.look_at(t.position+Vector3(0,l*0.1,l*float(a[6])))
				await process_frame; await process_frame; await process_frame
				pics.append(root.get_texture().get_image())
			t.free()
	var w: int = pics[0].get_width(); var h: int = pics[0].get_height(); var sheet := Image.create(w*4,h*(pics.size()/4),false,pics[0].get_format())
	for i in pics.size(): sheet.blit_rect(pics[i],Rect2i(0,0,w,h),Vector2i((i%4)*w,(i/4)*h))
	sheet.save_jpg(a[0],0.85); quit()
