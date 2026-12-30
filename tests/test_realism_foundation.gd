extends SceneTree
const Cargo=preload("res://scripts/cargo_manifest.gd")
const Surface=preload("res://scripts/road_surface.gd")
var passed:=0
var failed:=0

func check(b: bool,msg: String) -> void:
	if b:passed+=1;print("PASS ",msg)
	else:failed+=1;push_error(msg)

func _initialize() -> void:
	var slow:=Surface.impact_g(3.0,0.095,1.65)
	var fast:=Surface.impact_g(16.0,0.095,1.65)
	check(slow<0.4 and fast>3.0,"pothole impact grows with speed squared: %.3f vs %.3f g"%[slow,fast])
	var h:=Surface.hazard(190.0,2)
	check(h.kind=="speed breaker" and h.center==190.0,"deterministic city speed breaker")
	var p:=Surface.sample({"surface":"bridge","friction":0.9},190.0,3,0)
	check(p.name=="wood" and p.hazard.is_empty(),"wood bridge profile excludes road hazard")
	var a:=Surface.sample({"surface":"asphalt","friction":1.0},0.0,0,0)
	var m:=Surface.sample({"surface":"mud","friction":0.78},0.0,3,0)
	check(m.rolling>a.rolling and m.grip<a.grip,"mud raises rolling resistance and lowers grip")
	var ledger:=Cargo.new()
	ledger.setup("Vegetables and fruits",2000.0)
	check(ledger.original==100 and ledger.loaded_mass()==2000.0,"100 item manifest")
	ledger.good=80;ledger.partial=10;ledger.lost=10
	check(is_equal_approx(ledger.value_factor(),0.84),"80 intact, 10 partial at 40%, 10 lost = 84% item value")
	check(ledger.loaded_mass()==1800,"lost cargo reduces actual mass")
	var s:=Cargo.validate(ledger.snapshot(),"Vegetables and fruits",2000.0,10000.0)
	check(not s.is_empty(),"valid ledger round trip")
	var bad:=ledger.snapshot();bad.good=95
	check(Cargo.validate(bad,"Vegetables and fruits",2000.0,10000.0).is_empty(),"invalid quantity rejected")
	ledger.setup("Food supplies",500.0);ledger.securement="rope"
	for i in range(90): ledger.step(1.0/30.0,0.0,8.0,1.6,0.0,100.0,0,false,true)
	var rope_loss:=ledger.lost
	check(rope_loss>0 and ledger.loaded_mass()<500,"sustained severe lateral load causes actual unsecured loss")
	var recovered:=ledger.recover(100.0,0)
	check(recovered>0 and ledger.recovered==recovered,"stationary recovery restores damaged items")
	check(ledger.remaining()+ledger.lost==ledger.original,"quantity conservation")
	ledger.setup("Food supplies",500.0);ledger.securement="chains"
	for i in range(90): ledger.step(1.0/30.0,0.0,8.0,1.6,0.0,100.0,0,false,true)
	check(ledger.lost<rope_loss,"chains reduce cargo loss relative to rope")
	ledger.setup("Glass products",500.0);ledger.apply_damage(40.0)
	check(ledger.partial>0,"fragile shipment suffers impact damage")
	print("REALISM CHECKS ",passed," passed ",failed," failed")
	quit(0 if failed==0 else 1)
