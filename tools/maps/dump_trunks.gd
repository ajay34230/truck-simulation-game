extends SceneTree
## Writes the ten existing main roads as JSON, input for build_maps.py.
##   godot --headless --path . --script res://tools/maps/dump_trunks.gd -- /tmp/trunks.json
func _init() -> void:
	var out: Array = []
	for r in 10:
		var w: Node = load("res://scripts/mountain_world.gd").new(); w.configure_region(r)
		var pts: Array = []
		for p: Vector3 in w._positions: pts.append([p.x,p.z,p.y])
		var info: Dictionary = w.get_region_info()
		out.append({"region":r,"length":w.total_length,"grade":info.grade,"width":info.width,"pts":pts,
			"bays":w.turning_bays().map(func(b: Dictionary) -> Array: return [b.center,b.heading]),
			"bridges":w.bridges().map(func(b: Dictionary) -> Array: return [b.branch_start,b.branch_end,b.detour_side]),
			"spans":w.bridges().map(func(b: Dictionary) -> Array: return [b.start,b.end]),
			"bypass":w.bridges().map(func(b: Dictionary) -> Array:
				var line: Array = []
				for s in range(int(b.branch_start),int(b.branch_end)+1,5):
					var q: Vector3 = w.pose(float(s),int(b.id)).position; line.append([q.x,q.z,q.y])
				return line),
			"tunnel":[w._tunnel.x,w._tunnel.y]})
		w.free()
	var f := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify(out)); f.close()
	quit()
