extends SceneTree
## The quarry tipper (9) and the off-road truck (10): bodies, tipping bed, sounds, old saves.
const Main = preload("res://scenes/main.tscn")
var passed: int = 0
var failed: int = 0
func check(ok: bool, what: String) -> void:
	if ok: passed += 1; print("PASS ",what)
	else: failed += 1; print("FAIL ",what)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var main = Main.instantiate(); root.add_child(main); await process_frame
	var e = main.economy
	check(Fleet.count()==11 and Fleet.SPECS.size()==11 and e.owned.size()==11,"eleven trucks, each with its numbers and a place in the garage")
	check(not Fleet.can_change(9) and not Fleet.can_change(10) and Fleet.can_change(2),"the two new trucks keep their bodies")
	check(Fleet.carries("open","Sand") and not Fleet.carries("open","Milk"),"they carry goods, not liquids")
	for i in e.owned.size(): e.owned[i] = true
	main._start_quick({"truck":9,"region":8,"traffic":0}); var t = main.truck; t.set_cargo(5000.0)
	check(t.can_tip() and t._wheel_pivots.size()==3 and t._front_axle_pivots.size()==2,"the tipper has its bed, two front wheels and a rear axle")
	var bed: Node3D = t._tip.node; var gate: Node3D = t._tip.gate; var low: AABB = bed.transform*(bed as MeshInstance3D).mesh.get_aabb(); var goods: Vector3 = t._cargo_visual.position
	t.tip(1.0,0.4); var high: AABB = bed.transform*(bed as MeshInstance3D).mesh.get_aabb()
	check(high.end.y>low.end.y+1.5 and high.position.y>0.2,"it tips: top from %.1f to %.1f m, and nothing digs into the ground (%.2f m)"%[low.end.y,high.end.y,high.position.y])
	check(t._cargo_visual.position.y>goods.y+0.5,"the goods go up with the bed")
	check(absf(rad_to_deg(gate.transform.basis.get_euler().x))<8.0,"the flap hangs down and lets them out")
	t.tip(0.0); check(bed.transform.is_equal_approx(t._tip.rest) and t._cargo_visual.position.is_equal_approx(goods),"and everything comes back down")
	# In the yard: up while it unloads, down when that ends.
	main.dock.begin("unload",50,4000.0); main.dock.done = main.dock.total*0.7
	for n in 20000:
		main._tip_bed(true)
		if t.tipped>0.95: break
	check(t.tipped>0.95,"the bed is up at the end of the unloading (%.2f)"%t.tipped)
	for n in 20000:
		main._tip_bed(false)
		if t.tipped<=0.0: break
	check(t.tipped==0.0,"and down afterwards")
	main.delivery_phase = "menu"; main._start_quick({"truck":10,"region":4,"traffic":0}); t = main.truck
	check(not t.can_tip() and t._wheel_pivots.size()==4 and not t._cargo_visual.visible,"the off-road truck: three axles, goods under the canvas")
	check(bool(Fleet.SPECS[10].front_driven) and not bool(Fleet.SPECS[9].front_driven),"and its front wheels are driven too")
	t.tip(1.0); check(t.tipped==0.0,"other trucks do not tip")
	print("%d passed, %d failed"%[passed,failed]); quit(1 if failed>0 else 0)
