extends SceneTree
## Traffic on the road network: vehicles, density, following, overtaking, bridges, signals,
## junctions, the horn and the small fines.
const World=preload("res://scripts/mountain_world.gd")
const Truck=preload("res://scripts/truck.gd")
const Traffic=preload("res://scripts/traffic.gd")
const Fleet=preload("res://scripts/traffic_fleet.gd")
const DT:=1.0/30.0
var failures:=0
var w:Node;var t:Node;var c:Node
func check(ok:bool,what:String)->void:
	print(("PASS " if ok else "FAIL ")+what)
	if not ok: failures+=1
func _initialize()->void:call_deferred("_run")
func _open(region:int)->void:
	if is_instance_valid(c): c.free();t.free();w.free()
	w=World.new();root.add_child(w);w.configure_region(region)
	t=Truck.new();root.add_child(t);t.setup(w,0,{},300.0)
	c=Traffic.new();root.add_child(c);c.setup(w)
func _run()->void:
	_fleet();_rules();_flow();_bridge();_glance();_meet();_passing();_horn();_lights()
	print("traffic failures=%d"%failures);quit(1 if failures else 0)
func _fleet()->void:
	var f:=Fleet.new();var bad:=[];var most:=0
	for kind:String in Fleet.TYPES:
		var n:Node3D=f.build(kind);root.add_child(n);var box:AABB=n.get_node("Far").transform*n.get_node("Far").mesh.get_aabb()
		var tris:int=n.get_node("Far").mesh.get_faces().size()/3;most=maxi(most,tris)
		if Fleet.SEATS.has(kind) and n.get_node_or_null("Rider")==null: bad.append([kind,"nobody drives it"])
		if absf(box.size.z-Fleet.TYPES[kind].length)>0.35 or absf(box.position.y)>0.12 or n.get_meta("wheels").size()<2: bad.append([kind,box])
		n.free()
	check(bad.is_empty(),"%d kinds stand on the road, have wheels and their real length %s"%[Fleet.TYPES.size(),str(bad)])
	check(most<4000,"every far version is light (%d triangles at most)"%most)
	# Colours: only the body paint, set per vehicle, so all colours share one shape and one material.
	var shapes:={};var looks:={};var materials:={};var sets:=0
	for kind:String in Fleet.TYPES:
		for k in Fleet.colours(kind):
			var n:Node3D=f.build(kind,k);var far:MeshInstance3D=n.get_node("Far");sets+=1
			shapes[far.mesh]=true;materials[far.material_override]=true
			looks["%s %s %s"%[kind,far.get_instance_shader_parameter("paint_1"),far.get_instance_shader_parameter("paint_2")]]=true
			var body:MeshInstance3D=n.find_child("body",true,false)
			if body.get_instance_shader_parameter("paint_1")!=far.get_instance_shader_parameter("paint_1"): bad.append(kind)
			n.free()
	check(looks.size()==sets and sets>150,"%d colour versions, all different"%sets)
	check(shapes.size()==Fleet.TYPES.size(),"one shape per kind for every colour (%d)"%shapes.size())
	check(materials.size()<=40 and bad.is_empty(),"one material per picture and painting for all of them (%d)"%materials.size())
	var marks:=true
	for kind:String in Fleet.TYPES:
		var n:Node3D=f.build(kind);var arrays:Array=n.get_node("Far").mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_COLOR]!=null and Fleet.colours(kind)>1:
			var body:=0;var kept:=0
			for col:Color in arrays[Mesh.ARRAY_COLOR]:
				if col.a>0.95: kept+=1
				else: body+=1
			if body==0 or kept==0: marks=false;print("   no paint area: ",kind)
		n.free()
	check(marks,"glass, tyres and lamps are never painted, also far away")
	# Lamps: a small mesh that is drawn only when something shines, and shows what the vehicle does.
	var dark:=[]
	for kind:String in Fleet.TYPES:
		var n:Node3D=f.build(kind);root.add_child(n);var l:MeshInstance3D=n.get_node("Lamps")
		if l.visible or l.mesh.get_faces().size()/3>20: dark.append(kind)
		Fleet.shine(n,1.0,false,0);if not l.visible or l.get_instance_shader_parameter("state")!=Vector4(1,0,0,0): dark.append(kind)
		Fleet.shine(n,0.0,true,-1);if l.get_instance_shader_parameter("state")!=Vector4(0,1,1,0): dark.append(kind)
		Fleet.shine(n,0.0,false,0);if l.visible: dark.append(kind)
		n.free()
	check(dark.is_empty(),"every vehicle has head, tail and brake lamps and indicators; by day at rest they cost nothing %s"%str(dark))
	# A painting from Ajay: one more material, shared by the vehicles that carry it.
	var sheet:=ImageTexture.create_from_image(Image.create(8,8,true,Image.FORMAT_RGBA8));f.paintings["city_bus"]=[sheet]
	var carried:={}
	for i in 30:
		var n:Node3D=f.build("city_bus",i);carried[(n.get_node("Far").material_override as ShaderMaterial).get_shader_parameter("art")]=true;n.free()
	check(carried.has(sheet) and carried.size()==2,"some buses carry a painting, others only paint")
	var seen:={}
	for i in 400: seen[Fleet.pick("city",i/400.0)]=seen.get(Fleet.pick("city",i/400.0),0)+1
	check(seen.has("auto_rickshaw") and seen.has("city_bus") and seen.auto_rickshaw>=seen.city_bus,"auto-rickshaws and buses in the city")
	var heavy:=false
	for i in 200: heavy=heavy or Fleet.TYPES[Fleet.pick("open",i/200.0,8000.0)].mass>8000.0
	check(not heavy,"heavy vehicles stay off roads with a weak bridge")
func _rules()->void:
	var r:=TrafficRules.new();var out:=[]
	for i in 300: var e:=r.speed(DT,70.0,50.0);if e!="":out.append(e)
	check(out==["warn","fine"],"too fast: a warning, then one fine (%s)"%str(out))
	r=TrafficRules.new();out=[]
	for i in 300: var e:=r.speed(DT,56.0,50.0);if e!="":out.append(e)
	check(out.is_empty(),"a few km/h over the limit is fine")
	var both:=0
	for i in 2800: if TrafficRules.light(i*0.01,0.0,false)!="red" and TrafficRules.light(i*0.01,0.0,true)!="red":both+=1
	check(both==0,"the two roads never have green together")
## Far away or behind the truck, where a vehicle may be used again.
func _unseen(at:Vector3)->bool:return at.distance_to(t.position)>170.0 or (at-t.position).dot(-t.global_basis.z)<-60.0
func _sim(seconds:float,kmh:float)->Dictionary:
	# The truck drives along in its own lane. Watches every vehicle.
	var out:={"popped":0,"crash":0,"jump":0.0,"off":0,"turned":0,"still":0.0,"most":0,"twins":0,"usec":0}
	var was:={};var road_was:={};var stand:={}
	for n in int(seconds/DT):
		var free:=true
		for i in c.active_count: if c.waiting[i]<=0.0 and c.roads[i]==0 and c.positions[i]>t.distance_m and c.positions[i]<t.distance_m+15.0 and absf(c.lanes[i]-t.lateral_m)<2.4: free=false
		t.speed_mps=kmh/3.6 if free else 0.0;t.distance_m+=t.speed_mps*DT;t.lateral_m=c._lane_at(t.distance_m,1);t.heading_error=0.0
		if t.distance_m>w.total_length-400.0: t.distance_m=400.0;c.reset(400.0);was.clear()
		t._place(t._pose(t.distance_m))
		var at:=Time.get_ticks_usec();c.step(DT,t,1);out.usec+=Time.get_ticks_usec()-at
		var shown:=0
		for i in c.active_count:
			var car:Node3D=c.actors[i];if not car.visible: was.erase(car);continue
			shown+=1
			if was.has(car) and car.position.distance_to(was[car])>5.0 and _unseen(car.position) and _unseen(was[car]): was.erase(car) # used again out of sight
			if was.has(car): out.jump=maxf(out.jump,car.position.distance_to(was[car])-c.speeds[i]*DT)
			elif n>3 and (car.position-t.position).dot(-t.global_basis.z)>0.0 and car.position.distance_to(t.position)<300.0 and c._blend[i]>=1.0: out.popped+=1
			was[car]=car.position
			if road_was.get(car,c.roads[i])!=c.roads[i]: out.turned+=1
			road_was[car]=c.roads[i]
			stand[car]=0.0 if c.speeds[i]>0.2 else stand.get(car,0.0)+DT;out.still=maxf(out.still,stand[car])
			for j in range(i+1,c.active_count):
				if c.waiting[j]>0.0 or c.roads[j]!=c.roads[i] or c._blend[i]<1.0 or c._blend[j]<1.0: continue
				if absf(c.positions[i]-c.positions[j])<(c.lengths[i]+c.lengths[j])*0.5-0.3 and absf(c.lanes[i]-c.lanes[j])<(c.widths[i]+c.widths[j])*0.5-0.15: out.crash+=1
			for j in range(i+1,c.active_count):
				if c.waiting[j]<=0.0 and c.actors[j].visible and c.kinds[i]==c.kinds[j] and c.colours[i]==c.colours[j]: out.twins+=1
		out.most=maxi(out.most,shown)
	out.usec=out.usec/int(seconds/DT)
	return out
func _flow()->void:
	var turned:=0
	for region in [2,8]:
		_open(region);t.reset_at(1700.0);c.density=3;c.reset(1700.0);var over:=_sim(110.0,30.0)
		check(over.crash==0 and over.still<60.0 and t.distance_m>2300.0,"both lanes of the city bridge flow, region %d: the truck got to %.0f m, %s"%[region,t.distance_m,str(over)])
	_open(0);c._rng.seed=39*77+1;t.reset_at(500.0);c.density=3;c.reset(500.0);var pass_over:=_sim(100.0,30.0)
	check(pass_over.crash==0,"overtaking is finished when it is too late to go back (%d)"%pass_over.crash)
	for seed in [3,4,5]:
		_open(2);c._rng.seed=seed;t.reset_at(500.0);c.density=3;c.reset(500.0);var more:=_sim(100.0,34.0);turned+=more.turned
		check(more.crash==0 and more.twins==0 and more.jump<0.45 and more.popped==0 and more.still<60.0,"city again, other vehicles %d: %s"%[seed,str(more)])
	_open(2);t.reset_at(500.0);c.density=3;c.reset(500.0);var city:=_sim(150.0,30.0);print("   city ",city)
	check(c._full==20 and city.most>=11,"busy in the city (%d in sight)"%city.most)
	check(city.popped==0,"nobody appears out of nothing in the city (%d)"%city.popped)
	check(city.twins==0,"never the same vehicle in the same colour twice (%d)"%city.twins)
	check(city.crash==0,"city vehicles never drive into each other (%d)"%city.crash)
	check(city.jump<0.45,"no vehicle jumps, corners included (%.2f m)"%city.jump)
	turned+=city.turned;check(turned>0,"some turn off or join at junctions (%d)"%turned)
	check(city.still<45.0,"nobody waits for ever (%.0f s)"%city.still)
	# The road is now nearly empty, now busy, and some vehicles come in a line.
	var moods:={};var last:=0.0;var far:=0.0;_open(0);c.density=3;c.reset(500.0);c._mood_s=0.0
	for n in 4000:
		c._mood_left-=10.0
		if c._mood_left<=0.0: last=c.mood;c._change_mood();moods[c.mood]=int(moods.get(c.mood,0))+1;far+=1.0;if last==c.mood: far=-9999.0
	check(moods.size()==c.MOODS.size() and far>40.0,"traffic changes from stretch to stretch, never the same twice: %s"%str(moods))
	_open(0);t.reset_at(500.0);c.density=3;c.reset(500.0);var open:=_sim(120.0,45.0);print("   mountain ",open)
	check(c._full==9 and open.most>=3 and open.most<=17,"more than the four of before elsewhere, and less than in the city (%d in sight)"%open.most)
	check(open.popped==0 and open.crash==0 and open.jump<0.45,"and just as orderly (%d, %d, %.2f m)"%[open.popped,open.crash,open.jump])
	check(city.usec<1500 and open.usec<900,"cheap: %d and %d microseconds a step on this computer"%[city.usec,open.usec])
## Only the named vehicles are on the road, everything else waits.
func _alone(cars:Array)->void:
	c.density=3;c.reset(t.distance_m);c.active_count=c.actors.size();c._full=c.active_count;c.share=3.0
	for i in c.actors.size(): c._hide(i,9999.0)
	for i in cars.size():
		var a:Dictionary=cars[i];c._dress(i,a.kind);c.roads[i]=0;c.directions[i]=a.dir;c.positions[i]=a.s;c.waiting[i]=0.0;c.lanes[i]=c._lane_at(a.s,a.dir,i);c.cruise[i]=a.v;c.speeds[i]=a.get("at",a.v);c.passing[i]=false;c.give_way[i]=0.0;c._blend[i]=1.0;c.asked[i]=-1.0;c.turning[i]={}
func _bridge()->void:
	_open(0);t.reset_at(3000.0)
	_alone([{"kind":"car_sedan","dir":1,"s":3290.0,"v":12.0},{"kind":"car_sedan","dir":1,"s":3265.0,"v":12.0},{"kind":"car_sedan","dir":1,"s":3240.0,"v":12.0},{"kind":"car_sedan","dir":1,"s":3215.0,"v":12.0},{"kind":"car_sedan","dir":1,"s":3190.0,"v":12.0},{"kind":"car_sedan","dir":1,"s":3165.0,"v":12.0},{"kind":"taxi","dir":-1,"s":3440.0,"v":12.0}])
	var last:=false;var met:=0;var through:=-1.0;var order:=0
	for n in 3600:
		c.step(DT,t,1);var ways:={}
		for i in 7: if c.positions[i]>3321.0 and c.positions[i]<3419.0: ways[c.directions[i]]=true
		if ways.size()>1: met+=1
		last=last or c.positions[5]>3421.0
		if through<0.0 and c.positions[6]<3315.0: through=n*DT;for i in 6: order+=int(c.positions[i]>3320.0)
	check(met==0,"nobody meets on the narrow bridge")
	check(through>0.0 and order<6,"the other side gets its turn (after %.0f s, %d of 6 had gone)"%[through,order])
	check(last,"and then the rest goes on")
	# A vehicle that comes into play right at the far end lets the one on the bridge get off first.
	_open(0);t.reset_at(2900.0)
	_alone([{"kind":"car_sedan","dir":-1,"s":c._off_bridge(3432.0,0,-1),"v":13.0},{"kind":"car_sedan","dir":-1,"s":c._off_bridge(3452.0,0,-1)+14.0,"v":13.0},{"kind":"car_estate","dir":1,"s":3380.0,"v":12.0,"at":6.0}])
	met=0;var off:=false
	for n in 1500:
		c.step(DT,t,1);off=off or c.positions[2]>3440.0;var ways:={}
		for i in 3: if c.positions[i]>3321.0 and c.positions[i]<3419.0: ways[c.directions[i]]=true
		if ways.size()>1: met+=1
	check(met==0 and off and c.positions[0]<3300.0,"the one on the bridge drives off it first, then the others come (%d, %s)"%[met,str(c.positions.slice(0,3))])
	_alone([{"kind":"car_sedan","dir":-1,"s":3428.0,"v":0.0},{"kind":"car_estate","dir":1,"s":3380.0,"v":12.0,"at":6.0}]);c.step(DT,t,1)
	check(int(c.bridge_locks.get(1,0))==1,"the bridge belongs to the one on it %s"%str(c.bridge_locks))
	check(c._off_bridge(3432.0,0,-1)>=3485.0 and c._off_bridge(3300.0,0,1)<=3255.0,"nobody starts too close to a narrow bridge to stop for it")
## Two that touch at the corner only slide past each other, they do not hook on for minutes.
func _glance()->void:
	var slow:=[]
	for part in [0.3,0.6,0.85]:
		_open(5);t.reset_at(1200.0);t.steering_assist=false
		_alone([{"kind":"truck_red_white" if Fleet.TYPES.has("truck_red_white") else "indian_truck","dir":-1,"s":1212.0,"v":0.0}])
		t.lateral_m=c.lanes[0]-(c.widths[0]+t.get_vehicle_width())*0.5+part;t._place(t._pose(1200.0))
		var past:=-1.0;var jump:=0.0
		for n in 600:
			c.speeds[0]=0.0;var was:float=t.lateral_m
			t.step(DT,1.0,0.0,0.0,false);t.heading_error=clampf(t.heading_error,-0.02,0.02);c.step(DT,t,1);jump=maxf(jump,absf(t.lateral_m-was))
			if t.distance_m>1212.0+c.lengths[0]+4.0: past=n*DT;break
		if past<0.0 or past>12.0 or jump>0.15: slow.append([part,past,jump,t.distance_m,t.speed_mps])
	check(slow.is_empty(),"a corner that only grazes slides past %s"%str(slow))
## The truck waits in front of a narrow bridge while each kind of vehicle comes over it, then drives on.
func _meet()->void:
	var stuck:=[]
	_open(0);var b:Dictionary={}
	for x:Dictionary in w.bridges(): if bool(x.get("single_lane",true)) and b.is_empty(): b=x
	for model in 3:
		t.setup(w,model,{},300.0);t.steering_assist=true
		if t.get_gross_mass_kg()>float(b.get("max_mass_kg",1.0e9)): continue # takes the other way
		for kind:String in Fleet.TYPES:
			if Fleet.TYPES[kind].mass>float(b.get("max_mass_kg",1.0e9)): continue
			t.reset_at(float(b.start)-45.0);_alone([{"kind":kind,"dir":-1,"s":float(b.end)-4.0,"v":Fleet.TYPES[kind].speed}]);c.lanes[0]=0.0;t.damage=0.0
			var done:=false
			for n in 2400:
				if t.distance_m<float(b.start)-12.0: t.lateral_m=minf(t.lateral_m,-0.95) # the player keeps left
				t.step(DT,1.0,0.0,0.0,false);c.step(DT,t,1)
				if t.distance_m>float(b.end)+3.0: done=true;break
			if not done or t.damage>0.1: stuck.append([model,kind,snappedf(t.distance_m-float(b.start),0.1),snappedf(c.positions[0]-float(b.start),0.1),t.damage])
	check(stuck.is_empty(),"every vehicle gets past the waiting truck at a narrow bridge %s"%str(stuck))
	stuck=[]
	for kind:String in Fleet.TYPES:
		if Fleet.TYPES[kind].mass>float(b.get("max_mass_kg",1.0e9)): continue
		for other:String in ["city_bus","mini_truck_orange","car_sedan"]:
			if Fleet.TYPES[other].mass>float(b.get("max_mass_kg",1.0e9)): continue
			t.reset_at(float(b.start)-250.0);t.speed_mps=0.0
			_alone([{"kind":kind,"dir":-1,"s":float(b.end)-4.0,"v":Fleet.TYPES[kind].speed},{"kind":other,"dir":1,"s":float(b.start)-60.0,"v":Fleet.TYPES[other].speed}]);c.lanes[0]=0.0
			var over:=false
			for n in 2400:
				c.step(DT,t,1)
				if c.positions[1]>float(b.end)+3.0: over=true;break
			if not over: stuck.append([kind,other,snappedf(c.positions[0]-float(b.start),0.1),snappedf(c.positions[1]-float(b.start),0.1)])
	check(stuck.is_empty(),"and past each other %s"%str(stuck))
func _passing()->void:
	var straight:=-1.0
	_open(1);t.reset_at(100.0)
	for s in range(600,int(w.total_length)-900,25):
		var ok:=true;var f0:Vector3=w.pose(s).forward
		for k in 15:
			var p:Dictionary=w.pose(s+k*20.0);if absf(Vector2(f0.x,f0.z).angle_to(Vector2(p.forward.x,p.forward.z)))>0.28 or not w.bridge_info(s+k*20.0).is_empty() or w.in_junction(s+k*20.0) or float(p.width)<6.6: ok=false;break
		if ok: straight=s;break
	check(straight>0.0,"a straight piece of road exists (%d m)"%int(straight))
	t.reset_at(straight-100.0)
	var pair:=[{"kind":"tractor_cane_trailer","dir":1,"s":straight+40.0,"v":6.0},{"kind":"car_sedan","dir":1,"s":straight+15.0,"v":15.0}]
	_alone(pair);var out:=false;var touched:=false
	for n in 700:
		c.step(DT,t,1);out=out or c.passing[1]
		if absf(c.positions[0]-c.positions[1])<(c.lengths[0]+c.lengths[1])*0.5 and absf(c.lanes[0]-c.lanes[1])<(c.widths[0]+c.widths[1])*0.5: touched=true
	check(out and c.positions[1]>c.positions[0]+10.0 and not touched,"a car overtakes a slow tractor without touching it")
	check(not c.passing[1] and signf(c.lanes[1])<0.0,"and goes back to its lane")
	_alone(pair+[{"kind":"city_bus","dir":-1,"s":straight+190.0,"v":12.0}]);var early:=false
	for n in 200:
		c.step(DT,t,1);early=early or (c.passing[1] and c.positions[2]>c.positions[1])
	check(not early,"it waits while a bus comes the other way")
func _horn()->void:
	t.reset_at(700.0);t.lateral_m=c._lane_at(700.0,1);_alone([{"kind":"auto_rickshaw","dir":1,"s":730.0,"v":8.0},{"kind":"taxi","dir":-1,"s":760.0,"v":8.0}])
	var lane:float=c.lanes[0]
	check(c.horn(t)==1,"the horn reaches the vehicle ahead, not the one coming towards us")
	for n in 100: t.speed_mps=8.0;t.distance_m+=0.1;c.step(DT,t,1)
	check(c.lanes[0]<lane-0.25 and c.speeds[0]<6.5,"it moves to the edge and slows down (%.1f to %.1f m)"%[lane,c.lanes[0]])
	for n in 400: c.step(DT,t,1)
	check(absf(c.lanes[0]-c._lane_at(c.positions[0],1,0))<0.3,"and comes back later")
func _until(light:String,s:float)->void:
	while TrafficRules.light(c.clock,s,false)!=light: c.clock+=0.05
func _lights()->void:
	_open(2);var m:Dictionary=w.mouths[1];var s:float=m.s;t.reset_at(s-200.0)
	_alone([{"kind":"taxi","dir":1,"s":s-70.0,"v":11.0}]);c.turning[0]={};c.asked[0]=s;_until("red",s);var line:float=s-15.0
	for n in 200: c.step(DT,t,1)
	check(c.positions[0]<=line+0.1 and c.speeds[0]<0.5,"traffic stops at a red light (%.1f m before the junction)"%(s-c.positions[0]))
	for n in 420: c.step(DT,t,1);c.asked[0]=s
	check(c.positions[0]>s+20.0,"and goes on at green")
	check(c._signals.size()==3,"three signal posts stand at a city junction")
	var lit:=[]
	for post:Node3D in c._signals:
		var on:=post.find_children("lit_*","Node3D",true,false).filter(func(l:Node):return l.visible)
		lit.append(str(on[0].name) if on.size()==1 else "%d lamps"%on.size())
	check(lit[0]==lit[1] and lit[0].begins_with("lit_") and lit[2].begins_with("lit_") and not (lit[0]=="lit_green" and lit[2]=="lit_green"),"one lamp is lit on each post, never green for both roads %s"%str(lit))
	check(c._signals.all(func(post:Node3D)->bool:return post.find_child("Model",true,false)!=null),"the posts are the downloaded models")
	for light in ["red","green"]:
		_alone([]);t.reset_at(line-12.0);t.speed_mps=9.0;c.events.clear();c.rules.reset();_until(light,s)
		for n in 60: t.distance_m+=0.3;c.step(DT,t,1)
		var fined:bool=c.events.any(func(e):return e.kind=="signal")
		check(fined==(light=="red"),"driving over the line at %s: %s"%[light,"a fine" if light=="red" else "no fine"])
	_alone([{"kind":"taxi","dir":1,"s":1500.0,"v":0.0}]);t.reset_at(1493.0);t.lateral_m=c.lanes[0];t.speed_mps=10.0;c.events.clear();c.rules.reset()
	for n in 10: t.step(DT,0.0,0.0,0.0,false);c.step(DT,t,1)
	check(c.events.any(func(e):return e.kind=="crash"),"driving into somebody costs a fine")
	_alone([{"kind":"taxi","dir":1,"s":1486.0,"v":12.0}]);t.reset_at(1493.0);t.lateral_m=c.lanes[0];c.events.clear();c.rules.reset()
	for n in 10: c.positions[0]+=0.4;c.speeds[0]=12.0;c.step(DT,t,1)
	check(not c.events.any(func(e):return e.kind=="crash"),"being hit from behind does not")
	check(c.speed_limit(0)==50.0,"50 in the city")
