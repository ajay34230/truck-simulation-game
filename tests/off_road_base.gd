extends SceneTree
## Shared helpers of test_roadside.gd and test_off_road.gd.
const W=preload("res://scripts/mountain_world.gd")
const T=preload("res://scripts/truck.gd")
const R=preload("res://scripts/roadside.gd")
const DT:float=1.0/30.0
var failures:int=0
var w
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize()->void:call_deferred("_run")
func _run()->void:pass
func make(m:int,kg:float):
	var t:=T.new();root.add_child(t);t.setup(w,m,{},kg);return t
func put(t,s:float,lat:float,heading:float,v:float)->void:
	t.reset_at(s);t.lateral_m=lat;t.heading_error=heading;t.damage=0.0;t.fuel=100.0;t.cargo_condition=100.0;t.wear_state({});t.settle(w.pose(s));t.speed_mps=v
func corners_out(t)->float:
	# Largest distance of a truck corner past the nearest drawn limit, m. Below zero is inside.
	var worst:float=-99.0
	var hl:float=t.get_vehicle_length()*0.5;var hw:float=t.get_vehicle_width()*0.5
	for c in [Vector2(hl,hw),Vector2(hl,-hw),Vector2(-hl,hw),Vector2(-hl,-hw)]:
		var scale:float=1.0-float(w.pose(t.distance_m).curvature)*t.lateral_m
		var s:float=t.distance_m+(c.x*cos(t.heading_error)-c.y*sin(t.heading_error))/maxf(0.4,scale)
		var lat:float=t.lateral_m+c.x*sin(t.heading_error)+c.y*cos(t.heading_error)
		var free:Vector2=w.edge_limits(s)
		worst=maxf(worst,maxf(lat-free.y,free.x-lat))
	return worst
func strips(kind:String)->Array:
	return w.roadside.strips.filter(func(x):return not x.walk and x.yard==(kind=="yard") and (kind!="water" or x.water) and (kind!="dry" or not x.water))
func ray(from:Vector3,to:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(from,to,1024);q.hit_back_faces=true
	return w.get_world_3d().direct_space_state.intersect_ray(q)
func _drawn_is_solid(id:int)->void:
	# Shoots real rays at the drawn meshes and compares them with the numbers the truck uses.
	var side_err:float=0.0;var misses:int=0;var rays:int=0;var ground_err:float=0.0;var ground_rays:int=0;var steepest:float=0.0
	var spots:Array=[300.0]
	for x in strips("dry"):spots.append(float(x.first+x.last)*2.5)
	for x in strips("water"):spots.append(float(x.first+x.last)*2.5)
	for x in w.roadside.strips.filter(func(q):return q.walk and q.last-q.first>30).slice(0,4):spots.append(float(x.first+x.last)*2.5)
	spots.append(float(w.bridges()[0].start)-150.0)
	for spot in spots.slice(0,7):
		w.update_stream(spot);await physics_frame;await physics_frame
		for i in range(int(spot/5.0)-14,int(spot/5.0)+14):
			for side in [-1.0,1.0]:
				var s:float=float(i)*5.0+2.5
				if w.roadside.is_joined(i,side) or w._is_tunnel(s) or w.roadside.is_drop(i,side):continue
				var p:Dictionary=w.pose(s);var free:Vector2=w.edge_limits(s);var limit:float=free.y if side>0.0 else -free.x
				var inside:float=limit-0.45
				var y:float=float(w.roadside.ground(s,side*inside).h)
				var a:Vector3=w._point(s,side*inside,0.74 if w.roadside.has_edge(i,side) else y+0.35)
				var hit:Dictionary=ray(a,a+Vector3(p.right)*side*1.6)
				rays+=1
				if hit.is_empty():misses+=1
				else:side_err=maxf(side_err,absf(a.distance_to(hit.position)-0.45))
				if not w.roadside.is_open(i,side):continue
				var x:float=float(p.width)*0.5+0.1
				while x<limit-0.1:
					for ds in [-1.7,0.3,1.9]:
						var g:Dictionary=w.roadside.ground(s+ds,side*x)
						if absf(w.edge_limits(s+ds)[1 if side>0.0 else 0])-x<0.05:continue
						var top:Vector3=w._point(s+ds,side*x,0.5)
						var down:Dictionary=ray(top,top+Vector3.DOWN*2.2)
						if down.is_empty():ground_err=9.0
						else:
							# Water lies above its bed, so look again from just below it.
							if float(g.depth)>0.0 and absf(Vector3(down.position).y-w._point(s+ds,side*x,R.WATER_LEVEL).y)<0.03:down=ray(Vector3(down.position)+Vector3.DOWN*0.02,top+Vector3.DOWN*2.2)
							ground_err=maxf(ground_err,absf(Vector3(down.position).y-w._point(s+ds,side*x,float(g.h)).y) if not down.is_empty() else (0.0 if float(g.depth)<0.05 else 9.0))
						ground_rays+=1
					x+=0.9
	check(misses==0 and side_err<0.13 and rays>250,"region %d: %d rays, every solid edge is drawn where it stops the truck (%.0f mm)"%[id,rays,side_err*1000.0])
	check(ground_err<0.07 and ground_rays>200,"region %d: %d rays, wheels stand on the drawn ground (%.0f mm)"%[id,ground_rays,ground_err*1000.0])
func _closed_line(id:int)->void:
	# The solid line on each side has no hole from one end of the route to the other.
	var gap:float=0.0;var face:float=9.0
	for side in [-1.0,1.0]:
		var last:Variant=null
		for i in int(w.total_length/5.0):
			if w.roadside.is_joined(i,side) or w.roadside.is_drop(i,side):last=null;continue # a cliff is open on purpose (test_cliffs.gd)
			var found:Array=[]
			for l in w.roadside.solids(i).lines:
				var want:Vector2=w.roadside._flat(float(i)*5.0,side*(w.roadside._half[i]+w.roadside.reach_at(i,side)))
				if Vector2(l[0]).distance_to(want)<0.02:found=l
			if found.is_empty():gap=99.0;continue
			if last!=null:gap=maxf(gap,Vector2(last).distance_to(found[0]))
			last=found[1]
			var x=w.roadside.strip_at(i,side)
			if x!=null and not x.walk: # behind a footpath stands a wall of its own, 1.05 m and more (test_footpaths.gd)
				var row:PackedVector2Array=w._strip_row(i,side);face=minf(face,row[3].y-row[2].y)
	check(gap<0.01 and face>=0.94,"region %d: both sides closed from start to end, lowest limit %.2f m high"%[id,face])
