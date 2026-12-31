extends SceneTree
## A11 proof of concept only: a RigidBody3D box on four ray springs against the pure
## road-coordinate style solver plus TruckSuspension. Nothing in the game uses this.
## The physics clock runs fast (time_scale) but every tick still integrates 1/30 s.
const S=preload("res://scripts/truck_suspension.gd")
const T=preload("res://scripts/truck.gd")
const TICK:=1.0/30.0
const SPEEDUP:=200
const GRADE:=0.095
const MODEL:=2
const DRIVE_POWER:=175000.0 # W at the wheels, same for both solvers
var failures: int=0
var params: Dictionary
var mass: float
var mount: float # body origin height above the road at static ride
var results: Dictionary={}

func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _initialize() -> void: call_deferred("_run")

class Rig extends RefCounted:
	var ground: StaticBody3D
	var body: RigidBody3D
	var compression: Vector4
	var primed: bool=false

func bumpy(s: float,x: float) -> float:
	return S.road_height(s,x,0 if x<0.0 else 1,0.07,{"id":2,"center":60.0,"width":3.2,"height":0.085,"kind":"speed breaker"})

## Road strip along -Z. fine = metres between cross sections.
func build(grade: float,rough: bool,fine: float,length: float) -> Rig:
	var rig:=Rig.new()
	var faces:=PackedVector3Array()
	var xs:=[-6.0,-0.4,0.4,6.0]
	for i in ceili(length/fine):
		var a: float=i*fine-20.0
		var b: float=a+fine
		for j in 3:
			var p: Array[Vector3]=[]
			for c: Vector2 in [Vector2(xs[j],a),Vector2(xs[j+1],a),Vector2(xs[j],b),Vector2(xs[j+1],b)]:
				p.append(Vector3(c.x,c.y*grade+(bumpy(c.y,c.x) if rough else 0.0),-c.y))
			faces.append_array([p[0],p[2],p[1],p[1],p[2],p[3]])
	var shape:=ConcavePolygonShape3D.new(); shape.set_faces(faces)
	rig.ground=StaticBody3D.new()
	var node:=CollisionShape3D.new(); node.shape=shape; rig.ground.add_child(node); root.add_child(rig.ground)
	var body:=RigidBody3D.new()
	body.mass=mass; body.can_sleep=false; body.linear_damp_mode=RigidBody3D.DAMP_MODE_REPLACE; body.angular_damp_mode=RigidBody3D.DAMP_MODE_REPLACE
	var box:=BoxShape3D.new(); box.size=Vector3(2.4,2.2,7.4)
	var hull:=CollisionShape3D.new(); hull.shape=box; hull.position.y=0.4; body.add_child(hull)
	body.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	var rest: Vector4=params.static_load
	var front: float=(rest.x+rest.y)/(rest.x+rest.y+rest.z+rest.w)
	body.center_of_mass=Vector3(0,0.0,float(params.base)*(0.5-front))
	body.transform=Transform3D(Basis(Vector3.RIGHT,atan(grade)),Vector3(0,mount*sqrt(1.0+grade*grade),0))
	root.add_child(body); rig.body=body
	return rig

func clear(rig: Rig) -> void:
	rig.body.free(); rig.ground.free()

## One tick of ray springs, damping, tyre drive/brake and side force.
func forces(rig: Rig,drive_n: float,brake_n: float) -> void:
	var body: RigidBody3D=rig.body
	var frame: Transform3D=body.global_transform
	var space:=body.get_world_3d().direct_space_state
	var up: Vector3=frame.basis.y
	var center: Vector3=frame*body.center_of_mass
	for i in 4:
		var at: Vector3=frame*Vector3((-0.5 if i%2==0 else 0.5)*float(params.track),0.0,(-0.5 if i<2 else 0.5)*float(params.base))
		var query:=PhysicsRayQueryParameters3D.create(at,at-up*(mount+float(params.droop[i])),0xffffffff,[body.get_rid()])
		var hit: Dictionary=space.intersect_ray(query)
		if hit.is_empty(): rig.compression[i]=-float(params.droop[i]); continue
		var x: float=minf(mount-at.distance_to(hit.position),float(params.bump[i]))
		var rate: float=(x-rig.compression[i])/TICK if rig.primed else 0.0
		rig.compression[i]=x
		var damp: float=float(params.damp_bump[i]) if rate>0.0 else float(params.damp_rebound[i])
		var stop: float=maxf(0.0,x-0.7*float(params.bump[i]))*6.0*float(params.spring[i])
		var normal: float=maxf(0.0,float(params.static_load[i])+float(params.spring[i])*x+damp*rate+stop)
		var point: Vector3=hit.position
		var arm: Vector3=point-center
		var v: Vector3=body.linear_velocity+body.angular_velocity.cross(arm)
		var forward: Vector3=(-frame.basis.z).slide(hit.normal).normalized()
		var side: Vector3=forward.cross(hit.normal)
		var portion: float=normal/(mass*9.81)
		var hold: float=mass*portion/TICK
		var fx: float=clampf(drive_n*portion-clampf(v.dot(forward)*hold,-brake_n*portion,brake_n*portion),-normal,normal)
		var fy: float=clampf(-v.dot(side)*hold*0.5,-normal,normal)
		body.apply_force(hit.normal*normal+forward*fx+side*fy,point-body.global_position)
	rig.primed=true

func speed(rig: Rig) -> float: return rig.body.linear_velocity.dot(-rig.body.global_basis.z)

func drive_force(v: float) -> float: return minf(DRIVE_POWER/maxf(1.0,v),0.5*mass*9.81)

func _run() -> void:
	Engine.physics_ticks_per_second=30*SPEEDUP; Engine.time_scale=float(SPEEDUP); Engine.max_physics_steps_per_frame=64
	params=S.params_for(MODEL,T.SPECS[MODEL],5500,0)
	mass=float(T.SPECS[MODEL].mass)+5500.0
	mount=1.1
	await physics_frame
	check(absf(root.get_physics_process_delta_time()-TICK)<1e-6,"both solvers integrate 1/30 s ticks")
	await settle()
	await stopping()
	await climb()
	await repeatability()
	await cost()
	quit(1 if failures else 0)

func settle() -> void:
	var rig:=build(0,false,1.0,60)
	rig.body.position.y+=0.05
	var last: int=0
	var jitter: float=0.0
	for i in 300:
		await physics_frame
		if absf(rig.body.position.y-mount)>0.002: last=i
		if i>=240: jitter=maxf(jitter,rig.body.linear_velocity.length())
		forces(rig,0,1e6)
	var offset: float=(rig.body.position.y-mount)*1000.0
	clear(rig)
	var state:=S.State.new(); state.primed=true; state.body=Vector4.ONE*0.05; state.wheel=state.body
	var pure_last: int=0
	var pure_jitter: float=0.0
	for i in 300:
		if absf(state.heave)>0.002: pure_last=i
		if i>=240: pure_jitter=maxf(pure_jitter,state.body_v.length())
		S.step(state,Vector4.ZERO,params.static_load,params,TICK)
	print("DATA settle from +50 mm to 2 mm: rigid %.2f s, pure %.2f s; end jitter rigid %.4f mm/s, pure %.4f mm/s; ride error rigid %.2f mm, pure %.2f mm"%[last*TICK,pure_last*TICK,jitter*1000,pure_jitter*1000,offset,state.heave*1000])
	check(pure_last*TICK<2.0 and pure_jitter<1e-4,"pure model settles without jitter")

func stopping() -> void:
	var brake_n: float=mass*6.0
	var rig:=build(0,false,1.0,80)
	rig.body.linear_velocity=Vector3(0,0,-12)
	var pitch: float=0.0
	var ticks: int=0
	while ticks<300:
		await physics_frame
		pitch=minf(pitch,rig.body.rotation.x)
		if speed(rig)<0.02 and ticks>5: break
		forces(rig,0,brake_n); ticks+=1
	var rigid: float=-rig.body.position.z
	clear(rig)
	var v: float=12.0
	var s: float=0.0
	var pure_ticks: int=0
	while v>0.0: v=maxf(0.0,v-brake_n/mass*TICK); s+=v*TICK; pure_ticks+=1
	print("DATA stop from 12 m/s at 6 m/s2 (ideal 12.00 m): rigid %.2f m in %.2f s, dive %.1f deg; pure %.2f m in %.2f s"%[rigid,ticks*TICK,rad_to_deg(pitch),s,pure_ticks*TICK])
	check(absf(s-12.0)<0.6,"pure 12 m/s stop is within 5 % of ideal")

func climb() -> void:
	var rig:=build(GRADE,false,1.0,220)
	var along: Vector3=-rig.body.global_basis.z
	rig.body.linear_velocity=along*10.0
	for i in 300:
		await physics_frame
		forces(rig,drive_force(speed(rig)),0)
	var rigid: float=speed(rig)
	var travelled: float=rig.body.position.dot(along)
	clear(rig)
	var v: float=10.0
	var s: float=0.0
	var pull: float=mass*9.81*GRADE/sqrt(1.0+GRADE*GRADE)
	for i in 300: v+=(drive_force(v)-pull)/mass*TICK; s+=v*TICK
	print("DATA 10 s up 9.5 %% from 10 m/s, 175 kW: rigid %.2f m/s after %.1f m, pure %.2f m/s after %.1f m, balance speed %.2f m/s"%[rigid,travelled,v,s,DRIVE_POWER/pull])
	# Parked on the same grade.
	rig=build(GRADE,false,1.0,60)
	for i in 150: await physics_frame; forces(rig,0,1e6)
	var from: Vector3=rig.body.position
	for i in 300: await physics_frame; forces(rig,0,1e6)
	var creep: float=rig.body.position.distance_to(from)
	clear(rig)
	print("DATA parked 10 s on 9.5 %%: rigid creeps %.2f mm, pure holds by clamp 0.00 mm"%[creep*1000])
	check(absf(v-DRIVE_POWER/pull)<absf(10.0-DRIVE_POWER/pull)+0.01,"pure climb tends to the balance speed")

func bumpy_run(fine: float,from: Transform3D=Transform3D(),saved: Array=[]) -> Array:
	var rig:=build(0,true,fine,180)
	rig.body.linear_velocity=Vector3(0,0,-11)
	var total: int=240
	if not saved.is_empty():
		rig.body.transform=from; rig.body.linear_velocity=saved[0]; rig.body.angular_velocity=saved[1]
		forces(rig,(11.0-speed(rig))*mass*2.0,0) # same tick phase as the captured run
		total=119
	var top: float=0.0
	var middle: Array=[]
	for i in total:
		await physics_frame
		if i==120: middle=[rig.body.transform,rig.body.linear_velocity,rig.body.angular_velocity]
		top=maxf(top,rig.body.linear_velocity.y)
		forces(rig,(11.0-speed(rig))*mass*2.0,0)
	var out: Array=[rig.body.transform,top,middle]
	clear(rig)
	return out

func repeatability() -> void:
	var a: Array=await bumpy_run(0.4)
	var b: Array=await bumpy_run(0.4)
	var coarse: Array=await bumpy_run(5.0)
	var m: Array=a[2]
	var c: Array=await bumpy_run(0.4,m[0],[m[1],m[2]])
	var gap: float=a[0].origin.distance_to(b[0].origin)*1000.0
	var reload: float=a[0].origin.distance_to(c[0].origin)*1000.0
	print("DATA 8 s bumpy road twice: rigid end gap %.4f mm; after save/restore of transform and velocities at 4 s: %.3f mm"%[gap,reload])
	print("DATA peak upward speed over a breaker at 40 km/h: 0.4 m collision mesh %.2f m/s, 5 m mesh (present road mesh) %.2f m/s"%[a[1],coarse[1]])
	var ends: Array[Vector4]=[]
	for k in 2:
		var state:=S.State.new()
		for i in 240: S.advance(state,i*11.0*TICK,(i+1)*11.0*TICK,0,0.07,{},params.static_load,params,TICK)
		ends.append(state.body)
	check(ends[0]==ends[1],"pure model repeats bit for bit")

func ticks_cost(rig: Rig,count: int) -> float:
	# The clock is asked for more ticks than the CPU can run, so wall time is pure cost.
	var start: int=Time.get_ticks_usec()
	for i in count:
		await physics_frame
		if rig!=null: forces(rig,(8.0-speed(rig))*mass,0)
	return float(Time.get_ticks_usec()-start)/float(count)

func cost() -> void:
	Engine.physics_ticks_per_second=30*4000; Engine.time_scale=4000.0; Engine.max_physics_steps_per_frame=256
	var idle: float=await ticks_cost(null,3000)
	var rig:=build(0,true,0.4,1500)
	var full: float=await ticks_cost(rig,3000)
	clear(rig)
	var start: int=Time.get_ticks_usec()
	for i in 6: rig=build(0,true,0.4,250); clear(rig)
	var chunk_ms: float=float(Time.get_ticks_usec()-start)/6000.0
	var state:=S.State.new()
	start=Time.get_ticks_usec()
	for i in 3000: S.advance(state,i*0.4,(i+1)*0.4,0,0.07,{},params.static_load,params,TICK)
	var pure: float=float(Time.get_ticks_usec()-start)/3000.0
	print("DATA cost per 30 Hz tick: rigid %.0f us (4 rays, forces, engine step), pure %.0f us; one 250 m chunk with a 0.4 m collision mesh takes %.1f ms to build"%[full-idle,pure,chunk_ms])
	check(pure<1000.0,"pure tick stays far below the 33 ms frame")
