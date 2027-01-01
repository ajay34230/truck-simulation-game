extends "res://tests/off_road_base.gd"
## Driving on the strips, hits by speed, weight and angle, soft ground, water, forks, ends.
func _run()->void:
	w=W.new();root.add_child(w)
	# Driving into every limit in every region: nothing gets out and nothing is unseen.
	var worst:float=-9.0;var runs:int=0;var hurt:int=0;var stuck:int=0
	for id in 10:
		w.configure_region(id)
		var list:Array=w.roadside.strips.filter(func(q):return q.first%5!=2)
		for n in list.size():
			var x=list[n];var m:int=n%3
			var t=make(m,float(T.SPECS[m].capacity)*float(n%2))
			for angle in [18.0,50.0]:
				put(t,float(x.first+x.last)*2.5-14.0,x.side*1.0,deg_to_rad(angle)*x.side,14.0)
				for i in 150:
					t.step(DT,0.6,0,x.side*0.5,false);worst=maxf(worst,corners_out(t))
					if t.rolled_over:break
				runs+=1;hurt+=1 if t.damage>0.5 else 0
				if not is_finite(t.lateral_m) or not is_finite(t.lift):worst=99.0
			t.free()
	check(worst<0.35,"%d runs into the limits of all strips: no truck corner more than %.2f m past the drawn face"%[runs,worst])
	check(hurt>runs*0.9,"%d of %d of those hits damaged the truck"%[hurt,runs])
	# Closed edges, all trucks, empty and loaded, from gentle to straight on.
	w.configure_region(0);worst=-9.0;var steep_damage:Array=[]
	var shut:int=60 # a stretch of 60 m with a road edge on both sides, no lay-by
	while not range(shut-3,shut+10).all(func(i:int)->bool:return w.roadside.has_edge(i,1.0) and w.roadside.has_edge(i,-1.0)):shut+=1
	w.update_stream(float(shut)*5.0)
	for m in 3:
		for kg in [0.0,float(T.SPECS[m].capacity)]:
			var t=make(m,kg);var row:Array=[]
			for angle in [5.0,25.0,60.0,90.0]:
				put(t,float(shut)*5.0,1.6,deg_to_rad(angle),12.0)
				var slowest:float=99.0
				for i in 90:
					t.step(DT,0.0,0,0,false);worst=maxf(worst,corners_out(t));slowest=minf(slowest,absf(t.speed_mps))
				row.append(t.damage)
				if angle==90.0:check(slowest<0.6,"model %d %s: a road edge hit straight on at 43 km/h stops it, damage %.0f"%[m,"loaded" if kg>0.0 else "empty",t.damage])
			check(row[0]<row[1] and row[1]<row[2] and row[2]<=row[3]+3.0,"model %d: damage grows with the angle %.1f, %.1f, %.1f, %.1f"%[m,row[0],row[1],row[2],row[3]])
			t.free()
	check(worst<0.35,"road edges hold every truck, deepest %.2f m"%worst)
	# No hole where a bypass begins and ends.
	worst=-9.0
	for id in 10:
		w.configure_region(id);var b:Dictionary=w.bridges()[0];var t=make(2,0.0)
		for s in [float(b.branch_start)-2.5,float(b.branch_start)+8.0,float(b.branch_end)+2.5]:
			for side in [-1.0,1.0]:
				put(t,s,side*2.0,side*PI*0.5,8.0);t.steering_assist=false
				for i in 60:t.step(DT,0.5,0,0,false)
				if t.branch_id==0:worst=maxf(worst,corners_out(t))
		t.free()
	check(worst<0.35,"both ends of every bypass are closed, deepest %.2f m"%worst)
	# A wall right after touching a car still counts, and one crash counts once.
	w.configure_region(0);var again:Array=[]
	for tap in [false,true]:
		var t=make(1,0.0);put(t,300.0,1.6,deg_to_rad(60.0),12.0)
		for i in 90:t.step(DT,0,0,0,false)
		var first:float=t.damage
		t.reset_at(300.0);t.damage=0.0;t.lateral_m=1.6;t.heading_error=deg_to_rad(60.0);t.speed_mps=9.0
		if tap:t.apply_collision_impulse(Vector2(0.01,0),Vector2.ZERO,0.9,5.0);t.damage=0.0;t.speed_mps=9.0
		for i in 60:t.step(DT,0,0,0,false)
		again.append(t.damage);t.free()
		if first<5.0:again[-1]=-1.0
	check(again[0]>5.0 and absf(again[0]-again[1])<1.5,"second crash counts with and without touching a car first: %.1f and %.1f"%again)
	# Assisted steering keeps its hands off a truck that goes back the other way.
	var home:Array=[]
	for m in 3:
		var t=make(m,0.0);t.steering_assist=true
		put(t,900.0,0.0,2.8,6.0);t.steering_assist=true
		for i in 240:t.step(DT,0.4 if t.speed_mps<8.0 else 0.0,0,0,false)
		home.append(t.distance_m<870.0 and t.damage==0.0 and absf(t.lateral_m)<2.0);t.free()
	check(home==[true,true,true],"assisted trucks drive back along the road without touching the edge")
	# Rolling free over a strip in a bend keeps a straight line in the world.
	var bend:float=0.0
	var t=make(0,0.0)
	for id in [0,7,9]:
		w.configure_region(id)
		for x in strips("dry"):
			var s:float=float(x.first)*5.0+12.0
			put(t,s,x.side*(float(w.pose(s).width)*0.5+1.4),0.0,9.0);t.road_sim_enabled=false
			var p0:Vector3=t.global_position;var f0:Vector3=-t.global_transform.basis.z;var h:int=t.hits
			for i in 40:
				t._yaw_rate=0.0;t.lateral_slip_mps=0.0;t.speed_mps=9.0;t.step(DT,0,0,0,false)
				if t.hits>h:break
			if t.hits>h:continue
			var to:Vector3=t.global_position-p0;var flat:=Vector2(f0.x,f0.z).normalized()
			bend=maxf(bend,absf(flat.cross(Vector2(to.x,to.z)))/maxf(1.0,to.length()));runs+=1
			bend=maxf(bend,absf(Vector2(to.x,to.z).length()-9.0*40.0*DT)/12.0)
	check(bend<0.035,"off the road a free truck keeps a straight line and true speed: error %.1f%%"%(bend*100.0))
	# Every region: a truck can drive off, along the strip and back on the road by itself.
	var back:int=0;var tried:int=0;var slower:int=0
	for id in 10:
		w.configure_region(id)
		for x in strips("dry").slice(0,4):
			t.setup(w,1,{},1200.0);t.steering_assist=false
			put(t,float(x.first)*5.0-6.0,x.side*0.8,0.0,7.0);tried+=1
			var been:float=0.0;var target:float
			for i in 420:
				var end:float=float(x.last)*5.0-20.0
				target=x.side*(float(w.pose(t.distance_m).width)*0.5+1.5) if t.distance_m<end-12.0 else 0.0
				var aim:float=clampf((target-t.lateral_m)*0.09,-0.42,0.42)
				t.step(DT,0.6 if t.speed_mps<7.0 else 0.0,0,clampf((aim-t.heading_error)*2.6,-1,1),false)
				been=maxf(been,t.off_road)
				if t.distance_m>float(x.last)*5.0+15.0:break
			if been>=0.5 and t.off_road==0.0 and t.distance_m>float(x.last)*5.0 and not t.rolled_over and t.lift==0.0:back+=1
			else:print("INFO region %d strip at %d: off %.2f end %.0f of %.0f lat %.1f damage %.1f over %s"%[id,x.first*5,been,t.distance_m,float(x.last)*5.0,t.lateral_m,t.damage,t.rolled_over])
	check(back>=tried-2,"%d of %d strips: drove off the road, along the strip and back on"%[back,tried])
	# Soft ground: slower than the road; a loaded truck on full gas digs in, easy gas gets it out.
	w.configure_region(1);var sand=strips("dry")[0];var ss:float=float(sand.first+sand.last)*2.5-10.0
	var lat:float=sand.side*(float(w.pose(ss).width)*0.5+2.2)
	t.setup(w,1,{},2500.0);put(t,300.0,0.0,0.0,0.0)
	for i in 60:t.step(DT,1,0,0,false)
	var on_road:float=t.speed_mps
	put(t,ss,lat,0.0,0.0);t.weather_grip=0.8
	for i in 60:t.step(DT,1,0,0,false)
	check(t.speed_mps<on_road*0.85 and t.off_road>=0.5,"loaded truck after 2 s: %.1f m/s on the road, %.1f on sand"%[on_road,t.speed_mps])
	put(t,ss,lat,0.0,0.0)
	t.weather_grip=0.55
	for i in 420:t.step(DT,1,0,0,false)
	var dug:float=t.sink;var went:float=absf(t.distance_m-ss)
	check(dug>0.6 and went<9.0,"loaded, wet sand, full gas for 14 s: digs in to %.2f after %.1f m"%[dug,went])
	for i in 150:t.step(DT,0.0,0,0,false)
	for i in 240:t.step(DT,0,1.0,0,false)
	check(t.sink<0.35 and absf(t.distance_m-ss-went)>1.5,"off the gas, then back: sink %.2f, moved back %.1f m"%[t.sink,ss+went-t.distance_m])
	for m in 3:
		t.setup(w,m,{},0.0);put(t,ss,lat,0.0,0.0);t.weather_grip=1.0
		var top:float=0.0
		for i in 180:t.step(DT,1,0,0,false);top=maxf(top,t.speed_mps)
		check(top>2.5,"model %d empty on dry sand gets away on full gas: %.1f m/s"%[m,top])
	# Water slows, wets the brakes and never hides a wall.
	w.configure_region(6);var pond=strips("water")[0];ss=float(pond.first+pond.last)*2.5-8.0
	t.setup(w,2,{},0.0);put(t,ss,pond.side*(float(w.pose(ss).width)*0.5+pond.width-1.6),0.0,9.0)
	for i in 30:t.step(DT,0,0,0,false)
	var wet:float=t.speed_mps;var depth:float=t.water_depth
	check(depth>0.1 and wet<6.5 and t.wet_brakes>0.9,"water %.2f m deep takes 9.0 m/s down to %.1f and wets the brakes"%[depth,wet])
	# Things in the strips: rock stops, small tree stops a slow truck and falls to a fast heavy one.
	var results:Dictionary={}
	for id in [3,8,7]:
		w.configure_region(id)
		for x in strips("dry"):
			for thing in x.things:
				if results.has(thing.kind) and thing.kind!="tree":continue
				if thing.kind=="tree" and (float(thing.size)<1.0 or results.has("tree")):continue
				var ts:float=float(thing.station)*5.0;var tl:float=thing.side*(w.roadside._half[thing.station]+thing.d)
				var out:Array=[]
				for v in [2.5,16.0]:
					w.stand_up_all();t.setup(w,2,{},5000.0);put(t,ts-7.5,tl-thing.side*0.2,0.0,v)
					if absf(tl)+1.25>w.edge_limits(ts-7.5)[1 if thing.side>0.0 else 0]*thing.side:continue
					for i in 45:t.step(DT,0,0,0,false)
					out.append([w.roadside.broken.has(thing.id),t.speed_mps,t.damage,t.distance_m-ts])
				if out.size()==2:results[thing.kind]=out
	print("INFO things ",results)
	check(results.has("tree") and not results.tree[0][0] and results.tree[1][0] and results.tree[1][2]>results.tree[0][2],"a tree stops a slow truck and is knocked down by a fast loaded one, with damage")
	check(results.has("rock") and not results.rock[1][0] and results.rock[1][2]>10.0,"a rock never gives way")
	check(results.has("crate") and results.crate[1][0] and results.crate[1][1]>9.0,"crates are pushed away")
	# Fall, landing and side slope.
	t.setup(w,2,{},3000.0);put(t,300.0,0.0,0.0,15.0);t.lift=0.9;var fell:int=0
	for i in 60:
		t.step(DT,0,0,0,false)
		if t.airborne:fell+=1
	check(fell>=8 and fell<=16 and t.lift==0.0 and t.damage>0.3,"dropped from 0.9 m it falls %.2f s, lands and is hurt %.1f"%[float(fell)*DT,t.damage])
	# Forks: driven onto the bypass and back without a button; the button still works.
	for id in [0,2,3]:
		w.configure_region(id);var b:Dictionary=w.bridges()[0];var out:float=float(b.detour_side)
		t.setup(w,1,{},1000.0);t.steering_assist=false;put(t,float(b.branch_start)+4.0,out*3.5,0.0,7.0)
		var jump:float=0.0;var before:Vector3=t.global_position
		for i in 3000:
			var want:float=out*6.0 if t.branch_id==0 and t.distance_m<float(b.end) else 0.0
			if t.branch_id==0 and t.distance_m>float(b.end):want=0.0
			var aim:float=clampf((want-t.lateral_m)*0.09,-0.3,0.3)
			t.step(DT,0.6 if t.speed_mps<9.0 else 0.0,0,clampf((aim-t.heading_error)*2.6,-1,1),false)
			jump=maxf(jump,before.distance_to(t.global_position));before=t.global_position
			if t.branch_id>0 and t.distance_m>float(b.start) and t.distance_m<float(b.end) and not results.has("fork%d"%id):results["fork%d"%id]=true
			if t.distance_m>float(b.branch_end)+20.0:break
		check(results.has("fork%d"%id) and t.branch_id==0 and jump<0.75 and t.damage<1.0 and t.distance_m>float(b.branch_end),"region %d: steering onto the bypass takes it, and it joins again (longest step %.2f m, damage %.1f)"%[id,jump,t.damage])
		put(t,float(b.branch_start)+4.0,-out*1.5,0.0,7.0)
		for i in 1500:
			t.step(DT,0.5 if t.speed_mps<6.0 else 0.0,0,clampf((clampf((-out*1.2-t.lateral_m)*0.09,-0.3,0.3)-t.heading_error)*2.6,-1,1),false)
			if t.distance_m>float(b.start)+10.0:break
		check(t.branch_id==0 and t.distance_m>float(b.start),"region %d: keeping to the main road crosses the bridge"%id)
	# End walls.
	w.configure_region(4)
	for m in 3:
		t.setup(w,m,{},0.0);put(t,6.0,0.0,0.0,0.0)
		for i in 200:t.step(DT,0,1.0,0,false)
		var rear:float=t.distance_m-t.get_vehicle_length()*0.5
		check(absf(rear+R.END_WALL)<0.15 and t.speed_mps>-0.4,"model %d backs up to the drawn end wall: %.2f m"%[m,rear])
		put(t,w.total_length-14.0,0.0,0.0,6.0)
		for i in 120:t.step(DT,0.5,0,0,false)
		check(absf(t.distance_m+t.get_vehicle_length()*0.5-w.total_length-R.END_WALL)<0.15 and t.damage>0.0,"model %d is stopped by the wall at the far end"%m)
	print("OFF ROAD RESULT failures=",failures);quit(1 if failures else 0)
