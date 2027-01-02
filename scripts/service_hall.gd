class_name ServiceHall
extends RefCounted
## The building of a service centre as numbers: where it stands, its solid walls, its two doors and
## its drawing. The truck drives in at one end and out at the other, so a truck with a trailer fits too.
## Own metres: x along the road (forward on a right-hand centre), y up, z away from the paved edge.
const YARD: int = 9 # road stations (5 m) of yard each way from the middle
const DEPTH: float = 9.6 # m of yard beside the paving
const BOARD := Vector3(14.4,8.7,0.35) # x, z and yaw of the signboard
const HALF: float = 9.4 # m from the middle to each door
const LANE: Vector2 = Vector2(1.95,5.97) # the doorway, from and to
const MIDDLE: float = 3.96 # middle of the lane
const WALL_NEAR: float = 0.95
const WALL_FAR: float = 8.8
const KERB: float = 6.35 # end of the lane inside, the workshop floor lies behind it
const DOOR_HEIGHT: float = 4.34

## The building's own metres in the world. The floor follows the slope of the road.
static func frame(world: Node, place: Dictionary) -> Transform3D:
	var s: float = float(place.s); var side: float = float(place.side); var pose: Dictionary = world._main_pose(s)
	var z: Vector3 = Vector3(pose.right.x,0,pose.right.z).normalized()*side
	var x: Vector3 = Vector3(pose.forward).normalized()*side
	x = (x-z*x.dot(z)).normalized()
	return Transform3D(Basis(x,z.cross(x),z),world._point(s,side*world._half_at(s)))

## Place of a point of the building on the road: metres along it and to the side.
static func on_road(world: Node, place: Dictionary, x: float, z: float) -> Vector2:
	var s: float = float(place.s)
	return Vector2(s+x*float(place.side),float(place.side)*(world._half_at(s)+z))

## Which door (0 = lower metres of the road, 1 = higher) stands at x = +HALF or -HALF.
static func door_x(place: Dictionary, which: int) -> float: return HALF*float(place.side)*(1.0 if which==1 else -1.0)

static func solids(world: Node, place: Dictionary) -> Dictionary:
	var at: Transform3D = frame(world,place); var walls: Dictionary = {} # station -> lines
	var add := func(x0: float, z0: float, x1: float, z1: float, kind: String) -> void:
		var parts: int = maxi(1,ceili(absf(x1-x0)/4.7))
		for k in parts:
			var a := Vector2(lerpf(x0,x1,float(k)/parts),lerpf(z0,z1,float(k)/parts)); var b := Vector2(lerpf(x0,x1,float(k+1)/parts),lerpf(z0,z1,float(k+1)/parts))
			var i: int = floori((float(place.s)+(a.x+b.x)*0.5*float(place.side))/5.0)
			if not walls.has(i): walls[i] = []
			walls[i].append([_flat(at,a),_flat(at,b),kind])
	add.call(-HALF,WALL_NEAR,HALF,WALL_NEAR,"wall"); add.call(-HALF,KERB,HALF,KERB,"wall"); add.call(-HALF,WALL_FAR,HALF,WALL_FAR,"wall")
	for e: float in [-HALF,HALF]:
		add.call(e,WALL_NEAR,e,LANE.x,"wall"); add.call(e,LANE.y,e,WALL_FAR,"wall")
	var doors: Array = []
	for which in 2:
		var x: float = door_x(place,which)
		doors.append([_flat(at,Vector2(x,LANE.x)),_flat(at,Vector2(x,LANE.y)),"door"])
	return {"s":float(place.s),"walls":walls,"doors":doors,"shut":[false,false],"door_at":[floori((float(place.s)-HALF)/5.0),floori((float(place.s)+HALF)/5.0)]}

static func _flat(at: Transform3D, p: Vector2) -> Vector2:
	var q: Vector3 = at*Vector3(p.x,0,p.y); return Vector2(q.x,q.z)

## What never moves is drawn with the road. Doors, people and light: service_centre.gd.
static func build(k: SceneKit) -> void:
	k.model("workshop/service_hall",0,0,0,PI)
	var mid: float = (LANE.x+LANE.y)*0.5
	k.box(0,-0.115,(WALL_NEAR+WALL_FAR)*0.5,HALF*2.0-0.1,0.13,WALL_FAR-WALL_NEAR,Color("#a7a59d")) # floor
	for q: float in [LANE.x+0.1,LANE.y-0.1]: k.box(0,0.02,q,HALF*2.0+9.0,0.02,0.12,Color("#e8b93a"))
	k.box(0,0,KERB+0.08,HALF*2.0-0.6,0.16,0.16,Color("#d9a92f"))
	for e: float in [-1.0,1.0]:
		k.box(e*(HALF+3.2),0.02,mid,0.16,0.02,2.4,Color("#e8b93a"))
		for q: float in [LANE.x-0.22,LANE.y+0.22]: k.pole(e*(HALF+0.45),0,q,0.16,1.05,Color("#e8b93a")); k.pole(e*(HALF+0.45),0.45,q,0.165,0.2,Color("#26292c"))
	# The workshop side, against the far wall.
	k.model("workshop/workbench",-3.4,0.03,WALL_FAR-0.75); k.model("workshop/workbench",1.1,0.03,WALL_FAR-0.75)
	k.model("workshop/tyre_pile",-6.4,0.03,WALL_FAR-0.6); k.model("workshop/tyre_pile",-7.3,0.03,WALL_FAR-0.65,0.7); k.model("workshop/tyre_pile",-6.85,0.03,WALL_FAR-1.45,1.9)
	k.model("workshop/engine_hoist",-1.15,0.03,WALL_FAR-0.7,1.57)
	for i in 3: k.model("workshop/oil_drum",6.7+float(i)*0.72,0.03,WALL_FAR-0.55,float(i)*1.3)
	k.model("workshop/gas_cylinder",3.0,0.03,WALL_FAR-0.35); k.model("workshop/gas_cylinder",3.42,0.03,WALL_FAR-0.35,1.0)
	# Outside: tyres and drums beside the small door, cones on the way in.
	for e: float in [-1.0,1.0]:
		k.model("workshop/tyre_pile",e*(HALF+0.8),0,WALL_FAR-0.4,e); k.model("roadside/traffic_cone",e*(HALF+7.5),0,LANE.y+1.0)
	k.model("workshop/signboard",BOARD.x,0.0,BOARD.y,BOARD.z)
	k.standing("shop_truck_repair",-15.5,WALL_NEAR+0.6,5.2); k.standing("shop_tyre",-21.5,WALL_NEAR+0.6,5.2)
