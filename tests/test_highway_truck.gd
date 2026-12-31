extends SceneTree
## The highway truck and its bending trailer: follows, cuts corners, folds when backed, stops at walls, weighs and brakes for both.
const DT: float = 1.0/60.0
const Trailer = preload("res://scripts/trailer.gd")
var checks: int = 0
var bad: int = 0

class Flat extends Node:
	var total_length: float = 9000.0
	var bend: float = 0.0
	func pose(s: float, _b: int = 0) -> Dictionary:
		var f := Vector3(0,0,-1); var at := Vector3(0,0,-s)
		if bend!=0.0 and s>200.0:
			var a: float=(s-200.0)*bend; f=Vector3(sin(a),0,-cos(a)); at=Vector3((1.0-cos(a))/bend,0,-200.0-sin(a)/bend)
		return {"position":at,"forward":f,"right":Vector3(-f.z,0,f.x),"width":9.0,"grade":0.0,"bank":0.0,"curvature":bend if s>200.0 else 0.0,"surface":"asphalt","progress_scale":1.0}
	func surface_mu(_s: float, _b: int = 0) -> float: return 0.8

func ok(yes: bool, what: String) -> void:
	checks+=1
	if not yes: bad+=1; print("BAD ",what)

func make(world: Node, index: int, kg: float) -> Node3D:
	var t: Node3D=load("res://scripts/truck.gd").new(); root.add_child(t); t.setup(world,index,{},kg); return t

func run(t: Node3D, seconds: float, throttle: float, brake: float, steer: float) -> void:
	for n in int(seconds/DT): t.step(DT,throttle,brake,steer,false)

func _init() -> void: _go.call_deferred()
func _go() -> void:
	var road := Flat.new(); root.add_child(road)
	var n: int=Fleet.TRUCKS.size()-1
	ok(Fleet.TRUCKS.size()==Fleet.SPECS.size() and str(Fleet.TRUCKS[n].body)=="trailer","ninth truck is the highway truck")
	ok(not Fleet.can_change(n) and not Fleet.bodies().has("trailer"),"trailer is no body to buy")
	ok(TruckVoice.ENGINES.size()==Fleet.TRUCKS.size(),"it has its own engine sound")
	for i in n: var o: Node3D=make(road,i,0.0); ok(o.trailer==null and is_equal_approx(o.reach(-1.0),o.get_vehicle_length()*0.5),"no trailer behind truck %d" % i); o.free()
	var t: Node3D=make(road,n,0.0); var full: Node3D=make(road,n,12000.0)
	ok(t.trailer!=null,"trailer is there")
	ok(is_equal_approx(t.get_gross_mass_kg(),15000.0) and is_equal_approx(full.get_gross_mass_kg(),27000.0),"weights add up")
	t.reset_at(100.0); full.reset_at(100.0)
	ok(absf(t.trailer.fold)<0.001 and t.reach(-1.0)>14.0 and t.reach(-1.0)<15.5 and t.reach(1.0)<4.1,"straight behind, reach %.2f %.2f" % [t.reach(-1.0),t.reach(1.0)])
	t.step(DT,0,0,0,false); full.step(DT,0,0,0,false)
	var carried: float=load("res://scripts/vehicle_loads.gd").total(full.contact_loads)+full.trailer_load
	ok(absf(carried/27000.0/9.81-1.0)<0.03,"wheels carry all of it %.3f" % (carried/27000.0/9.81))
	run(t,12.0,1.0,0.0,0.0); run(full,12.0,1.0,0.0,0.0)
	ok(t.speed_mps>full.speed_mps+1.0 and full.speed_mps>5.0,"empty pulls away quicker %.1f %.1f" % [t.speed_mps,full.speed_mps])
	ok(absf(t.trailer.fold)<0.01,"straight road, straight trailer")
	for q: Node3D in [t,full]: q.speed_mps=16.0
	var way: Array=[]
	for q: Node3D in [t,full]:
		var from: float=q.distance_m
		for k in 900: if q.speed_mps>0.2: q.step(DT,0.0,1.0,0.0,false)
		way.append(q.distance_m-from)
	var a: float=way[0]; var b: float=way[1]
	ok(a>12.0 and a<45.0 and b>=a-0.5 and b<75.0,"stops: empty %.1f m, full %.1f m" % [a,b])
	# a bend: the trailer turns in later and runs inside
	road.bend=1.0/40.0; t.reset_at(150.0); t.speed_mps=6.0
	var inside: float=0.0; var most: float=0.0
	for k in int(14.0/DT):
		t.heading_error=0.0; t.lateral_m=0.0; t.speed_mps=6.0; t.step(DT,0.2,0,0,false)
		var wheels: float=float(t.trailer.route.lat); inside=maxf(inside,wheels); most=maxf(most,absf(t.trailer.fold))
	ok(inside>0.25 and inside<2.5,"cuts the bend by %.2f m" % inside)
	ok(most>0.1 and most<0.6,"folds %.2f in the bend" % most)
	road.bend=0.0
	# backing with the wheel turned folds it until it stops
	t.reset_at(600.0); var held: bool=false; t.request_reverse(true) if t.has_method("request_reverse") else null
	for k in int(40.0/DT):
		t.speed_mps=-1.5; t.heading_error=clampf(t.heading_error+0.12*DT,-0.7,0.7); t.step(DT,0,0,1.0,false)
		if t.trailer.folded(true): held=true; break
	ok(held and absf(t.trailer.fold)<=Trailer.FOLD+0.001,"backing folds it, not further than the cab %.2f" % t.trailer.fold)
	if held: t.speed_mps=-1.0; t.step(DT,0,0,0,false); ok(t.speed_mps>=-0.05 and t.road_warning!="","it stops there and says so")
	for k in int(12.0/DT): t.speed_mps=4.0; t.heading_error=0.0; t.step(DT,0.2,0,0,false)
	ok(absf(t.trailer.fold)<0.15,"driving on pulls it straight %.2f" % t.trailer.fold)
	# a wall behind and beside
	t.reset_at(1000.0); t.step(DT,0,0,0,false)
	var tail: Vector3=t.trailer.behind(-0.2,0.0); var wall: Array=[[Vector2(tail.x-6,tail.z),Vector2(tail.x+6,tail.z)]]
	ok(bool(t.trailer.touch(wall,[],{},-1.0).stop),"a wall behind stops it")
	var mid: Vector3=t.trailer.to_global(Vector3(0,0,8.0)); var post: Dictionary=t.trailer.touch([],[{"id":7,"at":Vector2(mid.x+1.2,mid.z),"r":0.2,"strength":2.0}],{},4.0)
	ok(post.broke==[7],"a weak post falls")
	var beside: Array=[[Vector2(mid.x+1.0,mid.z-3),Vector2(mid.x+1.0,mid.z+9)]]
	var rubbed: Dictionary=t.trailer.touch(beside,[],{},3.0); t.trailer.follow(t,road.pose,0.0); ok(float(rubbed.rub)>0.0 and absf(t.trailer.fold)>0.005,"a wall beside rubs and pushes")
	# service centre: it waits outside
	t.reset_at(1200.0); t.leave_trailer(true); t.step(DT,0,0,0,false)
	ok(not t.trailer.visible and is_equal_approx(t.reach(-1.0),t.get_vehicle_length()*0.5) and is_equal_approx(t.get_gross_mass_kg(),9000.0),"waits outside")
	t.leave_trailer(false); t.step(DT,0,0,0,false); ok(t.trailer.visible and is_equal_approx(t.get_gross_mass_kg(),15000.0),"is back afterwards")
	# dirt: grows, quicker on sand, rain washes, kept in the save, gone after a repair
	t.set_dirt(0.0); t.road_profile={"name":"asphalt"}; t._get_dirty(5000.0); var clean: float=t.dirt
	t.set_dirt(0.0); t.road_profile={"name":"sand"}; t._get_dirty(5000.0); var sandy: float=t.dirt
	ok(clean>0.03 and sandy>clean*2.0 and sandy<=1.0,"dirt %.2f and %.2f" % [clean,sandy])
	t.weather_wet=1.0; t.road_profile={"name":"asphalt"}; t._get_dirty(3000.0); ok(t.dirt<sandy and t.dirt>=0.15,"rain washes some off %.2f" % t.dirt)
	var e := MountainEconomy.new(); e.reset_career(); e.owned[n]=true; e.coins=100000; e.record_component_wear(n,{"tyres":20.0},0.6)
	var again := MountainEconomy.new(); again.load_progress(); ok(absf(float(again.truck_dirt[n])-0.6)<0.01 and bool(again.owned[n]),"dirt and truck are in the save")
	ok(again.repair(n) and float(again.truck_dirt[n])==0.0,"washed with the repair")
	# another truck again
	t.setup(road,0,{},0.0); ok(t.trailer==null,"gone with the truck"); t.step(DT,0,0,0,false)
	print("highway truck: %d checks, %d failures" % [checks,bad]); quit(1 if bad>0 else 0)
