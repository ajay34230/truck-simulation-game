extends SceneTree
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var w = load("res://scripts/mountain_world.gd").new()
	root.add_child(w)
	var sum: float=0.0
	var problems: Array=[]
	for id in range(10):
		w.configure_region(id)
		var total: float=w.total_length; sum+=total
		var last: Vector3=w.pose(0.0).position; var last_f: Vector3=w.pose(0.0).forward
		var length: float=0.0; var max_grade: float=0.0; var max_curve: float=0.0; var min_width: float=100.0
		for i in range(5,int(total)+1,5):
			var p: Dictionary=w.pose(float(i)); var pos: Vector3=p.position; var f: Vector3=p.forward
			length+=last.distance_to(pos); max_grade=maxf(max_grade,absf(float(p.slope))); min_width=minf(min_width,float(p.width)); max_curve=maxf(max_curve,last_f.angle_to(f)/5.0)
			last=pos; last_f=f
		if absf(length-total)>0.5 or max_grade>0.105 or max_curve>0.04: problems.append([id,"main path",length,max_grade,max_curve])
		w.update_stream(0.0)
		for b: Dictionary in w.bridges():
			var min_scale: float=999.0; var max_scale: float=0.0; var max_branch_grade: float=0.0; var max_branch_curve: float=0.0
			var prev: Vector3=w.pose(float(b.branch_start),b.id).forward
			for i in range(int(b.branch_start),int(b.branch_end)+1,5):
				var q: Dictionary=w.pose(float(i),b.id); var f: Vector3=q.forward
				min_scale=minf(min_scale,float(q.progress_scale)); max_scale=maxf(max_scale,float(q.progress_scale)); max_branch_grade=maxf(max_branch_grade,absf(float(q.slope))); max_branch_curve=maxf(max_branch_curve,prev.angle_to(f)/5.0); prev=f
			var mid: float=(float(b.start)+float(b.end))*0.5; var main: Vector3=w.pose(mid).position; var branch: Vector3=w.pose(mid,b.id).position
			var start: Vector3=w.pose(float(b.branch_start)).position; var branch_start: Vector3=w.pose(float(b.branch_start),b.id).position
			var end: Vector3=w.pose(float(b.branch_end)).position; var branch_end: Vector3=w.pose(float(b.branch_end),b.id).position
			if main.distance_to(branch)<45.0 or start.distance_to(branch_start)>0.01 or end.distance_to(branch_end)>0.01 or min_scale<0.50 or max_branch_grade>0.18 or max_branch_curve>0.06: problems.append([id,"branch geometry",b.id,min_scale,max_branch_grade,max_branch_curve])
			print("  B%d len %.1f main %.1f sep %.1f scale %.2f..%.2f grade %.3f curvature %.3f" % [b.id,b.branch_length,float(b.branch_end)-float(b.branch_start),main.distance_to(branch),min_scale,max_scale,max_branch_grade,max_branch_curve])
			w.update_stream(mid); if w.active_chunk_count()>6: problems.append([id,"stream"])
		w.update_stream(total)
		print("Region %d %s %.1fm grade %.3f curve %.3f width %.1f chunks %d" % [id,w.get_region_info().name,length,max_grade,max_curve,min_width,w.active_chunk_count()])
		await process_frame
	print("TOTAL ",sum," PROBLEMS ",problems)
	quit(1 if not problems.is_empty() else 0)
