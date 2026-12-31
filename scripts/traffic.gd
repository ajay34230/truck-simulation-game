extends Node3D
class_name MountainTraffic
## Bounded traffic pool. Route-coordinate car following, bridge reservation and
## two-body momentum impulses share the truck's lightweight road sampler.

const POOL: int = 6
const CAR_MASS: float = 1450.0
const CAR_LENGTH: float = 3.80
const CAR_WIDTH: float = 1.65
const COUNTS: Array[int] = [0,2,4,6]
var world: Node
var actors: Array[Node3D] = []
var positions: Array[float] = []
var cooldown: Array[float] = []
var speeds: Array[float] = []
var directions: Array[int] = []
var lanes: Array[float] = []
var lane_rates: Array[float] = []
var density: int = 2
var status: String = ""
var upcoming_bridge_status: String = ""
var bridge_locks: Dictionary = {}
var active_count: int = 0
## Automatic graphics lowers this share. The chosen density and the pay stay as they are.
var share: float = 1.0
var _full: int = -1
var car_body := BoxMesh.new()
var cabin := BoxMesh.new()
var wheels := BoxMesh.new()
var tint := StandardMaterial3D.new()
var glass := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()

func setup(w: Node) -> void:
	world=w
	for actor: Node3D in actors:
		if is_instance_valid(actor): remove_child(actor); actor.queue_free()
	actors.clear(); positions.clear(); cooldown.clear(); speeds.clear(); directions.clear(); lanes.clear(); lane_rates.clear()
	bridge_locks.clear()
	car_body.size=Vector3(CAR_WIDTH,0.74,CAR_LENGTH)
	cabin.size=Vector3(1.38,0.61,1.88)
	wheels.size=Vector3(1.73,0.42,0.50)
	glass.albedo_color=Color("#35454b")
	dark.albedo_color=Color("#262e31")
	var colors: Array[Color]=[Color("#7896a8"),Color("#b69d6a"),Color("#8f665f"),Color("#78967a"),Color("#d4d6d0"),Color("#656b79")]
	for i in range(POOL):
		var actor:=Node3D.new()
		actor.name="TrafficCar%d"%i
		add_child(actor)
		var paint:=StandardMaterial3D.new()
		paint.albedo_color=colors[i]
		_add_part(actor,car_body,paint,Vector3(0,0.65,0))
		_add_part(actor,cabin,glass,Vector3(0,1.30,0.20))
		_add_part(actor,wheels,dark,Vector3(0,0.25,1.14))
		_add_part(actor,wheels,dark,Vector3(0,0.25,-1.14))
		actors.append(actor)
		positions.append(0.0)
		cooldown.append(0.0)
		speeds.append(0.0)
		directions.append(-1 if i%2==0 else 1)
		lanes.append(0.0)
		lane_rates.append(0.0)
		actor.visible=false
	reset(0.0)

func _add_part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> void:
	var p:=MeshInstance3D.new()
	p.mesh=mesh
	p.material_override=material
	p.position=at
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)

func _bridge(s: float) -> Dictionary:
	if is_instance_valid(world) and world.has_method("bridge_info"):
		return world.call("bridge_info",s)
	return {}

func _inside_bridge(s: float, b: Dictionary, margin: float = 0.0) -> bool:
	return not b.is_empty() and s>=float(b.get("start",0.0))-margin and s<=float(b.get("end",0.0))+margin

func _lane_at(s: float, direction: int) -> float:
	var p: Dictionary=world.pose(clampf(s,0.0,float(world.total_length)))
	if _inside_bridge(s,_bridge(s),1.0): return 0.0
	return float(-direction)*clampf(float(p.get("width",7.0))*0.5-0.90,0.50,2.30)

func reset(s: float) -> void:
	bridge_locks.clear()
	_full=-1
	status=""
	upcoming_bridge_status=""
	for i in range(actors.size()):
		directions[i]=-1 if i%2==0 else 1
		var candidate: float=s+135.0+float(i)*83.0
		if directions[i]==1: candidate=s+65.0+float(i)*94.0
		_spawn(i,candidate)

func _spawn(i: int, candidate: float) -> void:
	var length: float=float(world.total_length)
	var s: float=clampf(candidate,0.0,length)
	var b: Dictionary=_bridge(s)
	if _inside_bridge(s,b,7.0):
		s=clampf(float(b.end)+10.0 if directions[i]<0 else float(b.start)-10.0,0.0,length)
	positions[i]=s
	lanes[i]=_lane_at(s,directions[i])
	lane_rates[i]=0.0
	speeds[i]=10.0+float(i%3)*1.4
	cooldown[i]=0.0
	actors[i].visible=false

func _collect_bridge_locks(truck: Node, count: int, truck_on_branch: bool) -> Dictionary:
	var bridges: Dictionary={}
	var tr_s: float=float(truck.distance_m)
	var player_bridge: Dictionary=_bridge(tr_s)
	if not player_bridge.is_empty(): bridges[int(player_bridge.id)]=player_bridge
	for i in range(count):
		var b: Dictionary=_bridge(positions[i])
		if not b.is_empty(): bridges[int(b.id)]=b
	var next_locks: Dictionary={}
	for id in bridges:
		var b: Dictionary=bridges[id]
		if not bool(b.get("single_lane",true)): continue
		var a: float=float(b.start)
		var z: float=float(b.end)
		var owner: int=0
		# Vehicles already crossing retain priority. Occupancy extends to body ends.
		var tr_dir: int=int(truck.travel_direction())
		var half_truck: float=float(truck.get_vehicle_length())*0.5
		var player_crossing: bool=(tr_s>=a-half_truck and tr_s<=z+12.0) if tr_dir>0 else (tr_s>=a-12.0 and tr_s<=z+half_truck)
		if not truck_on_branch and player_crossing: owner=tr_dir
		for i in range(count):
			if _inside_bridge(positions[i],b,9.0) and owner==0: owner=directions[i]
		if owner==0:
			var nearest: float=34.0
			var player_eligible: bool=not truck_on_branch and float(truck.get_gross_mass_kg())<=float(b.max_mass_kg)+0.1
			if player_eligible and tr_s<a and tr_dir>0:
				var gap: float=a-tr_s-float(truck.get_vehicle_length())*0.5
				if gap>=0.0 and gap<nearest: nearest=gap; owner=1
			elif player_eligible and tr_s>z and tr_dir<0:
				var gap: float=tr_s-z-float(truck.get_vehicle_length())*0.5
				if gap>=0.0 and gap<nearest: nearest=gap; owner=-1
			for i in range(count):
				var gap: float=(a-positions[i]) if directions[i]>0 else (positions[i]-z)
				if gap>=0.0 and gap<nearest:
					nearest=gap
					owner=directions[i]
		next_locks[id]=owner
	bridge_locks=next_locks
	return bridges

func _speed_to_stop(gap: float, decel: float = 3.3) -> float:
	return sqrt(maxf(0.0,2.0*decel*gap))

func _actor_target(i: int, count: int, truck: Node, truck_on_branch: bool) -> Dictionary:
	var s: float=positions[i]
	var dir: int=directions[i]
	var p: Dictionary=world.pose(s)
	var grip: float=clampf(float(p.get("friction",1.0)),0.3,1.0)
	var target: float=(10.0+1.4*float(i%3))*sqrt(grip)
	var stop_s: float=-1.0
	var b: Dictionary=_bridge(s)
	var preferred_lane: float=_lane_at(s,dir)
	if not b.is_empty():
		var a: float=float(b.start)
		var z: float=float(b.end)
		var gap_to_entry: float=(a-s) if dir>0 else (s-z)
		var crossing: bool=_inside_bridge(s,b,2.0)
		if crossing or gap_to_entry>=0.0 and gap_to_entry<65.0:
			var allowed: float=float(b.get("speed_kmh",30.0))/3.6
			var remain: float=maxf(0.0,gap_to_entry-2.0)
			target=minf(target,sqrt(allowed*allowed+2.0*2.0*remain))
			# Blend toward a shared centerline before reaching the deck.
			preferred_lane*=clampf(gap_to_entry/13.0,0.0,1.0) if not crossing else 0.0
			var owner: int=int(bridge_locks.get(int(b.id),0))
			if not crossing and gap_to_entry>=0.0 and bool(b.get("single_lane",true)) and owner!=0 and owner!=dir:
				stop_s=a-14.0 if dir>0 else z+14.0
				preferred_lane=_lane_at(s,dir)
				target=minf(target,_speed_to_stop((stop_s-s)*float(dir)))
	# Conservative car following: safe gap includes reaction time plus braking
	# distance relative to the slower lead. It applies to NPCs and stationary trucks.
	for j in range(count):
		if i==j or directions[j]!=dir: continue
		var gap: float=(positions[j]-s)*float(dir)-CAR_LENGTH
		if gap>=-0.8 and gap<85.0:
			var safe_gap: float=maxf(0.0,gap-3.0-speeds[i]*0.50)
			target=minf(target,sqrt(maxf(0.0,speeds[j]*speeds[j]+2.0*2.0*safe_gap)))
			if gap<2.5: target=minf(target,maxf(0.0,speeds[j]-2.0))
	if not truck_on_branch:
		var tr_s: float=float(truck.distance_m)
		var gap: float=(tr_s-s)*float(dir)-(CAR_LENGTH+float(truck.get_vehicle_length()))*0.5
		var lateral_distance: float=absf(float(truck.lateral_m)-lanes[i])
		if gap>=-0.7 and gap<90.0 and lateral_distance<(CAR_WIDTH+float(truck.get_vehicle_width()))*0.5+0.50:
			var tr_v: Vector2=truck.route_velocity()
			var lead_speed: float=maxf(0.0,tr_v.x*float(dir))
			var safe_gap: float=maxf(0.0,gap-3.5-speeds[i]*0.55)
			target=minf(target,sqrt(maxf(0.0,lead_speed*lead_speed+2.0*2.1*safe_gap)))
			if gap<3.0: target=minf(target,maxf(0.0,lead_speed-2.0))
	return {"speed":target,"lane":preferred_lane,"stop":stop_s}

func _player_constraint(truck: Node, count: int, on_branch: bool) -> void:
	status=""
	upcoming_bridge_status=""
	var limit: float=-1.0
	var hard_stop: float=-1.0
	var tr_s: float=float(truck.distance_m)
	var direction: int = int(truck.travel_direction())
	if not on_branch:
		var b: Dictionary=_bridge(tr_s)
		if not b.is_empty() and bool(b.get("single_lane",true)):
			var a: float=float(b.start)
			var owner: int=int(bridge_locks.get(int(b.id),0))
			if tr_s<a and owner<0 and direction>0:
				hard_stop=a-float(truck.get_vehicle_length())*0.5-13.0
				limit=_speed_to_stop(hard_stop-tr_s,2.3)
				upcoming_bridge_status="Yield • oncoming traffic crossing the bridge"
				status=upcoming_bridge_status
			elif tr_s>float(b.end) and owner>0 and direction<0:
				hard_stop=float(b.end)+float(truck.get_vehicle_length())*0.5+13.0
				limit=_speed_to_stop(tr_s-hard_stop,2.3)
				upcoming_bridge_status="Yield • oncoming traffic crossing the bridge"
				status=upcoming_bridge_status
			elif owner==direction:
				upcoming_bridge_status="Bridge clear in your direction • proceed cautiously"
		for i in range(count):
			if directions[i]!=direction: continue
			var gap: float=(positions[i]-tr_s)*float(direction)-(CAR_LENGTH+float(truck.get_vehicle_length()))*0.5
			var side_gap: float=absf(float(truck.lateral_m)-lanes[i])
			if gap>=-0.5 and gap<65.0 and side_gap<(CAR_WIDTH+float(truck.get_vehicle_width()))*0.5+0.42:
				var safe_gap: float=maxf(0.0,gap-4.0-absf(float(truck.route_velocity().x))*0.60)
				var safe_speed: float=sqrt(maxf(0.0,speeds[i]*speeds[i]+2.0*2.2*safe_gap))
				if gap<3.0: safe_speed=minf(safe_speed,maxf(0.0,speeds[i]-2.0))
				if bool(truck.steering_assist):
					limit=safe_speed if limit<0.0 else minf(limit,safe_speed)
				if status.is_empty(): status="Slower vehicle ahead • maintain a safe gap"
	truck.set_traffic_constraint(limit,status,hard_stop)

func _vehicle_contact(i: int, truck: Node) -> void:
	var truck_length: float=float(truck.get_vehicle_length())
	var truck_width: float=float(truck.get_vehicle_width())
	var ds: float=float(truck.distance_m)-positions[i]
	var dl: float=float(truck.lateral_m)-lanes[i]
	var heading: float=float(truck.heading_error)
	var projected_length: float=truck_length*absf(cos(heading))+truck_width*absf(sin(heading))
	var projected_width: float=truck_width*absf(cos(heading))+truck_length*absf(sin(heading))
	var long_overlap: float=(projected_length+CAR_LENGTH)*0.5-absf(ds)
	var side_overlap: float=(projected_width+CAR_WIDTH)*0.5-absf(dl)
	if long_overlap<=0.0 or side_overlap<=0.0: return
	var truck_v: Vector2=truck.route_velocity()
	var car_v:=Vector2(float(directions[i])*speeds[i],lane_rates[i])
	var relative: Vector2=truck_v-car_v
	var normal: Vector2
	var penetration: float
	# Longitudinal closing dominates a nose/tail impact; otherwise use the
	# minimum penetration axis for a side scrape. Prevents the two shapes tunneling.
	var long_closing: float=-relative.x*signf(ds) if absf(ds)>0.01 else absf(relative.x)
	if (long_closing>0.8 and absf(relative.x)>absf(relative.y)*1.35) or long_overlap<=side_overlap:
		normal=Vector2(signf(ds) if absf(ds)>0.01 else -signf(relative.x),0.0)
		if normal.x==0.0: normal.x=1.0
		penetration=long_overlap
	else:
		normal=Vector2(0.0,signf(dl) if absf(dl)>0.01 else -signf(relative.y))
		if normal.y==0.0: normal.y=1.0
		penetration=side_overlap
	var mass_truck: float=float(truck.get_gross_mass_kg())
	var inv_sum: float=1.0/mass_truck+1.0/CAR_MASS
	var closing: float=maxf(0.0,-relative.dot(normal))
	var impulse: float=(1.0+0.12)*closing/inv_sum
	var correction: Vector2=normal*(penetration+0.03)
	var truck_share: float=(1.0/mass_truck)/inv_sum
	var car_share: float=(1.0/CAR_MASS)/inv_sum
	var truck_dv: Vector2=normal*(impulse/mass_truck)
	var car_dv: Vector2=-normal*(impulse/CAR_MASS)
	var energy: float=0.5*(1.0/inv_sum)*closing*closing
	var impact_speed: float=closing if cooldown[i]<=0.0 else 0.0
	truck.apply_collision_impulse(truck_dv,correction*truck_share,impact_speed,energy)
	positions[i]=clampf(positions[i]-correction.x*car_share,0.0,float(world.total_length))
	lanes[i]-=correction.y*car_share
	if world.has_method("edge_limits"):
		# A pushed car stops at the same road edges as the truck.
		var free: Vector2=world.edge_limits(positions[i])
		lanes[i]=clampf(lanes[i],free.x+CAR_WIDTH*0.5,free.y-CAR_WIDTH*0.5)
	speeds[i]=clampf((car_v.x+car_dv.x)*float(directions[i]),0.0,15.0)
	if closing>0.8 and cooldown[i]<=0.0:
		cooldown[i]=0.55
		status="Vehicle contact • slow down"

## A chosen density counts at once. A lowered share lets vehicles go only when nobody can see
## them, and brings them back only far ahead or behind.
func _keep_count(tr_s: float) -> void:
	var full: int=mini(actors.size(),COUNTS[clampi(density,0,3)])
	var wanted: int=ceili(float(full)*share)
	if full!=_full:
		_full=full
		if share>=1.0: active_count=full
		else: active_count=maxi(wanted,mini(active_count,full))
	for i in range(active_count-1,-1,-1):
		if active_count<=wanted: break
		if not _out_of_view(i,tr_s): continue
		active_count-=1
		_swap(i,active_count)
		actors[active_count].visible=false
	if active_count<wanted:
		_spawn(active_count,tr_s+430.0 if directions[active_count]<0 else tr_s-120.0-float(active_count)*20.0)
		active_count+=1

func _swap(i: int, j: int) -> void:
	for list: Array in [actors,positions,cooldown,speeds,directions,lanes,lane_rates]:
		var kept: Variant=list[i]; list[i]=list[j]; list[j]=kept

func _out_of_view(i: int, tr_s: float) -> bool:
	return cooldown[i]<=0.0 and absf(positions[i]-tr_s)>60.0 and (not actors[i].visible or positions[i]<tr_s-90.0)

func step(dt: float, truck: Node, quality: int) -> void:
	if not is_instance_valid(world) or not is_instance_valid(truck): return
	var delta: float=clampf(dt,0.0,0.075)
	var tr_s: float=float(truck.distance_m)
	_keep_count(tr_s)
	var b_player: Dictionary=_bridge(tr_s)
	var truck_on_branch: bool=bool(truck.is_on_detour())
	_collect_bridge_locks(truck,active_count,truck_on_branch)
	var visible_range: float=260.0 if quality==0 else 420.0
	for i in range(actors.size()):
		var car: Node3D=actors[i]
		if i>=active_count: car.visible=false; continue
		var dir: int=directions[i]
		var length: float=float(world.total_length)
		# Bounded deterministic pool reuses cars only outside the nearby corridor.
		if (dir<0 and (positions[i]<tr_s-110.0 or positions[i]<=0.0)) or (dir>0 and (positions[i]>tr_s+550.0 or positions[i]>=length)):
			var candidate: float=tr_s+140.0+float(i)*65.0 if dir<0 else tr_s-120.0-float(i)*20.0
			if candidate<0.0 or candidate>length:
				car.visible=false
				positions[i]=clampf(candidate,0.0,length)
				speeds[i]=0.0
				continue
			_spawn(i,candidate)
		cooldown[i]=maxf(0.0,cooldown[i]-delta)
		var target: Dictionary=_actor_target(i,active_count,truck,truck_on_branch)
		var rate: float=2.0 if float(target.speed)>speeds[i] else 4.2
		speeds[i]=move_toward(speeds[i],float(target.speed),rate*delta)
		var old_lane: float=lanes[i]
		lanes[i]=move_toward(lanes[i],float(target.lane),1.6*delta)
		lane_rates[i]=(lanes[i]-old_lane)/maxf(delta,0.001)
		var prior: float=positions[i]
		positions[i]=clampf(prior+float(dir)*speeds[i]*delta,0.0,length)
		var stop_s: float=float(target.stop)
		if stop_s>=0.0 and ((dir>0 and prior<=stop_s and positions[i]>stop_s) or (dir<0 and prior>=stop_s and positions[i]<stop_s)):
			positions[i]=stop_s
			speeds[i]=0.0
		if not truck_on_branch and absf(positions[i]-tr_s)<12.0:
			_vehicle_contact(i,truck)
		if absf(positions[i]-tr_s)>visible_range or positions[i]<=0.01 or positions[i]>=length-0.01:
			car.visible=false
			continue
		var p: Dictionary=world.pose(positions[i])
		var fwd: Vector3=Vector3(p.forward)*float(dir)
		car.position=Vector3(p.position)+Vector3(p.right)*lanes[i]
		car.look_at(car.position+fwd,Vector3.UP)
		car.visible=true
	_player_constraint(truck,active_count,truck_on_branch)
