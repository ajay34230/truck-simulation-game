extends "res://tests/off_road_base.gd"
## What is drawn beside the road is what a truck stands on and what stops it.
func _run()->void:
	w=W.new();root.add_child(w)
	var table:Array=[]
	for id in 10:
		w.configure_region(id);w.update_stream(0.0)
		var share:Vector2=w.roadside.open_share();var widest:float=0.0
		for x in strips("dry")+strips("water"):widest=maxf(widest,x.width)
		table.append("%d: %d strips, %.0f%% of the road, %.0f%% of edges open, widest %.1f m"%[id,w.roadside.strips.size()-2,share.x*100.0,share.y*100.0,widest])
		if w.roadside.has_walks(): check(share.x<0.05,"region %d: footpaths instead of open strips"%id)
		# A lay-by in front of every settlement adds up to a tenth.
		else: check(strips("dry").size()>=5 and share.x>0.10 and share.x<0.46 and share.y<0.28 and widest<8.6,"region "+table[-1])
		_closed_line(id)
		await _drawn_is_solid(id)
	var t=make(2,5000.0)
	# Graphics never change what is solid.
	w.configure_region(3);w.update_stream(700.0);var x=strips("dry")[0];w.update_stream(float(x.first)*5.0)
	var shown:Array=[]
	for density in [0,2]:
		w.set_vegetation_density(density);w.set_quality(density);var c:int=0
		for chunk in w._active_chunks.values():
			for name in ["StripTrunks","StripCrowns","StripRocks","StripCrates"]:
				var node=chunk.get_node_or_null(name)
				if node:c+=node.multimesh.instance_count if node.multimesh.visible_instance_count<0 else node.multimesh.visible_instance_count
		shown.append(c)
	check(shown[0]==shown[1] and shown[0]>0,"all %d solid trees and rocks stay visible with plants switched off"%shown[0])
	# Cost of one step on a strip, all shapes counted.
	w.configure_region(0);x=strips("dry")[0];t.setup(w,2,{},5000.0);var cost:Array=[]
	for where in [0.0,x.side*(float(w.pose(float(x.first)*5.0+30.0).width)*0.5+1.8)]:
		var us:int=0;var n:int=0
		for k in 12:
			put(t,float(x.first)*5.0+12.0,where,0.0,6.0)
			var from:int=Time.get_ticks_usec()
			for i in 60:t.step(DT,0.3,0,0,false);n+=1
			us+=Time.get_ticks_usec()-from
		cost.append(float(us)/float(n))
	print("DATA step cost on this desktop: road %.0f us, strip %.0f us"%cost)
	check(cost[1]<3000.0,"one step on a strip costs %.2f ms on this desktop"%(cost[1]/1000.0))
	for line in table:print("DATA region ",line)
	print("ROADSIDE RESULT failures=",failures);quit(1 if failures else 0)
