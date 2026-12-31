extends "res://tests/off_road_base.gd"
## City footpaths: on both sides instead of barriers, a truck can climb the kerb, the wall behind stops it.
func _run()->void:
	w=W.new();root.add_child(w);w.configure_region(2);w.update_stream(0.0)
	var walk:=0;var edge:=0;var wrong:=[]
	for r in w.map.roads.size():
		var q=w.road(r);var b=q.roadside
		for i in q._positions.size()-1:
			for side in [-1.0,1.0]:
				var on:bool=b.is_open(i,side) and b.strip_at(i,side).walk
				if on:walk+=1
				elif b.has_edge(i,side):edge+=1
				if on and (q._is_bridge(float(i)*5.0) or b.is_steep(i,side)):wrong.append([r,i])
	check(walk*5>50000 and edge*8<walk and wrong.is_empty(),"%d m of footpath, %d m of barrier or wall at the road, none on bridges or steep drops"%[walk*5,edge*5])
	var b=w.roadside;var strip=b.strips.filter(func(x):return x.walk and x.last-x.first>40)[0];var s:float=float(strip.first+strip.last)*2.5;var half:float=float(w.pose(s).width)*0.5
	check(b.ground(s,strip.side*(half+0.1)).h==0.0 and absf(b.ground(s,strip.side*(half+1.5)).h-0.15)<0.001 and str(b.ground(s,strip.side*(half+1.5)).kind)=="paving","the path lies 15 cm higher and is paved")
	check(b.kerb_height(strip.first,strip.side)<0.05 or b.reach_at(strip.first,strip.side)<0.7,"let down at a junction, or closed beside a barrier")
	for m in [0,2,8]:
		var t=make(m,3000.0 if m>0 else 300.0);put(t,s-40.0,strip.side*(half-1.6),strip.side*0.05,6.0);var high:=0.0;var far:=-9.0
		for i in 240:
			var aim:float=clampf((strip.side*(half+0.6)-t.lateral_m)*0.09,-0.3,0.3);t.step(DT,0.4 if t.speed_mps<6.0 else 0.0,0,clampf((aim-t.heading_error)*2.6,-1,1),false);high=maxf(high,t.off_road);far=maxf(far,corners_out(t))
		check(high>0.0 and t.damage<6.0 and not t.rolled_over and far<0.35 and t.speed_mps>3.0,"truck %d drives along the footpath: damage %.1f, corner %.2f m past the wall, %.1f m/s"%[m,t.damage,far,t.speed_mps])
		put(t,s-40.0,strip.side*(half-1.0),strip.side*0.35,12.0)
		for i in 60:t.step(DT,0,0,0,false);far=maxf(far,corners_out(t))
		check(far<0.35 and t.hits>0,"truck %d is stopped by the wall behind the footpath (%.2f m past it, damage %.1f)"%[m,far,t.damage]);t.free()
	w.configure_region(0);check(not w.roadside.has_walks(),"other regions keep their road edges")
	print("FOOTPATHS RESULT failures=%d"%failures);quit(1 if failures else 0)
