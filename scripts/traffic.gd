extends Node3D
class_name MountainTraffic
## Two lightweight route-coordinate oncoming cars. No rigid body solve.
var world: Node
var actors: Array[Node3D] = []
var positions: Array[float] = []
var cooldown: Array[float] = []
var density: int = 2
var car_body := BoxMesh.new()
var cabin := BoxMesh.new()
var wheels := BoxMesh.new()
var tint := StandardMaterial3D.new()
var glass := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()

func setup(w: Node) -> void:
	world = w
	car_body.size = Vector3(1.6,0.75,3.6)
	cabin.size = Vector3(1.38,0.62,1.9)
	wheels.size = Vector3(1.7,0.42,0.48)
	tint.albedo_color = Color("#788f9e")
	glass.albedo_color = Color("#35454b")
	dark.albedo_color = Color("#262e31")
	for i in range(3):
		var actor := Node3D.new()
		actor.name = "OncomingCar%d" % i
		add_child(actor)
		_add_part(actor,car_body,tint,Vector3(0,0.65,0))
		_add_part(actor,cabin,glass,Vector3(0,1.3,0.20))
		_add_part(actor,wheels,dark,Vector3(0,0.25,1.12))
		_add_part(actor,wheels,dark,Vector3(0,0.25,-1.12))
		actors.append(actor)
		positions.append(400.0 + i*310.0)
		cooldown.append(0.0)
		actor.visible = false

func _add_part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> void:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = material
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)

func reset(s: float) -> void:
	for i in range(actors.size()):
		positions[i] = s + 430.0 + i*320.0
		cooldown[i] = 0.0
		actors[i].visible = false

func step(dt: float, truck: Node, quality: int) -> void:
	for i in range(actors.size()):
		var car: Node3D = actors[i]
		if i >= density:
			car.visible = false
			continue
		positions[i] -= (11.5 + float(i)*1.5)*dt
		if positions[i] < float(truck.distance_m)-100.0:
			positions[i] = float(truck.distance_m)+450.0+float(i)*320.0
			cooldown[i] = 0.0
		if positions[i] > float(world.total_length) or positions[i] < 0.0 or absf(positions[i]-float(truck.distance_m)) > 370.0:
			car.visible = false
			continue
		var p: Dictionary = world.pose(positions[i])
		var lane: float = minf(float(p.width)*0.5-0.85,2.45)
		var fwd: Vector3 = p.forward
		car.position = Vector3(p.position) + Vector3(p.right)*lane
		car.look_at(car.position-fwd,Vector3.UP)
		car.visible = true
		cooldown[i] = maxf(0.0,cooldown[i]-dt)
		if absf(positions[i]-float(truck.distance_m)) < 4.3 and absf(float(truck.lateral_m)-lane) < 1.75 and cooldown[i] <= 0.0:
			cooldown[i] = 4.0
			truck.damage = minf(100.0,float(truck.damage)+5.0+absf(float(truck.speed_mps))*0.12)
			truck.cargo_condition = maxf(0.0,float(truck.cargo_condition)-4.0)
			truck.speed_mps *= 0.35
