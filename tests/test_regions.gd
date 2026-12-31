extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Regions = preload("res://scripts/region_catalog.gd")
const E = preload("res://scripts/economy.gd")
const J = preload("res://scripts/journey_store.gd")
var failures: int = 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures += 1
func _run() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	await process_frame
	main.set_physics_process(false); main.set_process(false)
	check(Regions.REGIONS.size()==10,"ten selectable regions")
	var total: float=0.0
	for i in range(Regions.REGIONS.size()):
		var region: Dictionary=Regions.REGIONS[i]
		total+=float(region.length)
		main._menu_request("quick_start",{"truck":0,"region":i,"start":0.0,"cargo_kg":0,"traffic":0,"fuel":false,"damage":false})
		check(main.delivery_phase=="quick" and int(main.world.region_id)==i and absf(float(main.destination)-float(region.length))<0.01,"Quick Drive loads "+str(region.name))
		check(main.world.active_chunk_count()<=6,"bounded chunks "+str(region.name))
		check(main._save_journey(main.journey_slot,false),"save region "+str(region.name))
		var slot: int=main.journey_slot
		var snapshot: Dictionary=main.journeys.load_snapshot(slot)
		check(not snapshot.is_empty() and int(snapshot.get("region_id",-1))==i,"region ID persists "+str(region.name))
		main._menu_request("main_menu",{})
		main._load_journey(slot)
		check(main.delivery_phase=="quick" and int(main.world.region_id)==i,"resume region "+str(region.name))
		main._menu_request("abandon",{})
		await process_frame
	check(absf(total-73000.0)<0.01,"73 km total main corridors")
	check(E.CONTRACTS.size()==13,"13 delivery contracts (original 4 plus 9 regions)")
	for i in range(4,E.CONTRACTS.size()):
		var contract: Dictionary=E.CONTRACTS[i]
		var rid: int=int(contract.region)
		check(absf(float(contract.distance)-float(Regions.REGIONS[rid].length))<0.01,"contract region length "+str(contract.name))
	main._start_quick({"truck":0,"region":1,"start":1000.0,"traffic":0})
	var snap: Dictionary=main._snapshot()
	snap["region_id"]=9;snap.erase("road_id") # an old save knows no road, so it can't be in another region
	check(J.validate_snapshot(snap).is_empty(),"reject mismatched saved region")
	main._return_to_menu()
	main.free()
	print("REGION RESULT failures=%d" % failures)
	quit(1 if failures>0 else 0)
