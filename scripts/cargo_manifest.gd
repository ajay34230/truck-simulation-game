class_name CargoManifest
extends RefCounted
## Bounded aggregated ledger. Damage categories are exclusive.
const SECURING := {"unsecured":0.0,"rope":0.14,"straps":0.36,"chains":0.48,"net":0.24,"container":0.8}
const PROFILES := {
	"Food supplies":[25.0,0.48,0.42,"straps"],"Medical supplies":[20.0,0.8,0.39,"straps"],"Vegetables and fruits":[20.0,0.72,0.42,"net"],"Agricultural products":[30.0,0.36,0.56,"rope"],"Construction materials":[50.0,0.22,0.55,"straps"],"Industrial machinery":[240.0,0.32,0.28,"chains"],"Industrial components":[50.0,0.52,0.32,"chains"],"Furniture":[50.0,0.52,0.38,"straps"],"Glass products":[20.0,1.0,0.38,"straps"],"Wooden logs":[90.0,0.22,0.31,"chains"],"Water containers":[30.0,0.25,0.35,"straps"],"Electronics":[20.0,0.9,0.42,"container"],"Liquid tankers":[200.0,0.12,0.42,"container"]
}
var cargo_type: String=""
var original: int=0
var unit_mass: float=0.0
var good: int=0
var partial: int=0
var ruined: int=0
var lost: int=0
var recovered: int=0
var securement: String="straps"
var shift: float=0.0
var slide_velocity: float=0.0
var damage_accumulator: float=0.0
var packets: Array=[]
var _fragility: float=0.5
var _friction: float=0.4
var warning: String=""

func setup(name: String,weight: float,condition: float=100.0) -> void:
	cargo_type=name
	var p: Array=PROFILES.get(name,[25.0,0.5,0.42,"straps"])
	original=clampi(ceili(weight/float(p[0])),0,240)
	unit_mass=weight/float(original) if original>0 else 0.0
	_fragility=float(p[1]); _friction=float(p[2])
	good=original; partial=0; ruined=0; lost=0; recovered=0
	securement=str(p[3]); shift=0.0; slide_velocity=0.0; damage_accumulator=0.0; packets.clear(); warning=""
	if condition<100.0:
		partial=mini(original,roundi((1.0-clampf(condition/100.0,0,1))*float(original)/0.6))
		good-=partial
		if condition<40.0:
			ruined=mini(partial,roundi((40.0-condition)/40.0*float(original)));partial-=ruined
func remaining() -> int:return good+partial+ruined
func loaded_mass() -> float:return float(remaining())*unit_mass
func quality() -> float:return 100.0*(float(good)+float(partial)*0.4)/float(remaining()) if remaining()>0 else 0.0
func value_factor() -> float:return (float(good)+float(partial)*0.4)/float(original) if original>0 else 0.0
func cycle_securement() -> String:
	var methods:=SECURING.keys()
	securement=str(methods[(methods.find(securement)+1)%methods.size()])
	shift=0.0;slide_velocity=0.0
	return securement
func apply_damage(severity: float) -> void:
	damage_accumulator+=maxf(0.0,severity)*_fragility*float(remaining())/80.0
	var items:=mini(floori(damage_accumulator),remaining())
	damage_accumulator=minf(0.999,damage_accumulator-float(items))
	for i in range(items):
		if partial>0 and (good==0 or i%3==2):partial-=1;ruined+=1
		elif good>0:good-=1;partial+=1
func step(dt: float,ax: float,ay: float,bump_g: float,collision: float,s: float,branch: int,rolled: bool,enabled: bool,difficulty: float=1.0) -> void:
	warning=""
	if not enabled or remaining()<=0:return
	if collision>0.03:apply_damage(collision*difficulty)
	var g_eff:=9.81*clampf(1.0-bump_g*0.38,0.18,1.0)
	var restraint:=float(SECURING.get(securement,0.36))*9.81
	var excess:=maxf(0.0,Vector2(ax,ay).length()-_friction*g_eff-restraint)
	if rolled:excess=maxf(excess,6.0)
	var motion_sign:=signf(ay) if absf(ay)>0.25 else signf(ax)
	if rolled and motion_sign==0.0:motion_sign=1.0
	if excess>0.0:slide_velocity=clampf(slide_velocity+motion_sign*excess*dt,-3.0,3.0)
	else:slide_velocity=move_toward(slide_velocity,0.0,dt*(2.0+restraint))
	shift=clampf(shift+slide_velocity*dt,-1.15,1.15)
	if absf(shift)>0.36:warning="Cargo shifting — slow down"
	if absf(shift)>0.83 and securement!="container":
		var count:=mini(remaining(),maxi(1,ceili(float(remaining())*0.12)))
		lose_items(count,s,branch)
		shift*=0.32;slide_velocity*=0.18
		warning="%d cargo items fell — stop nearby to recover" % count
func lose_items(count: int,s: float,branch: int) -> void:
	count=clampi(count,0,remaining())
	if count<=0:return
	var r:=mini(ruined,count);ruined-=r
	var p:=mini(partial,count-r);partial-=p
	good-=count-r-p;lost+=count
	if packets.size()>=16:packets.pop_front()
	packets.append({"s":s,"branch":branch,"qty":count,"ruined":r})
func can_recover(s: float,branch: int) -> bool:
	for packet in packets:
		if int(packet.branch)==branch and absf(float(packet.s)-s)<=14.0:return true
	return false
func recover(s: float,branch: int) -> int:
	for i in range(packets.size()):
		var packet: Dictionary=packets[i]
		if int(packet.branch)!=branch or absf(float(packet.s)-s)>14.0:continue
		var n:=int(packet.qty);var r:=int(packet.ruined)
		partial+=n-r;ruined+=r;lost-=n;recovered+=n;packets.remove_at(i)
		return n
	return 0
func snapshot() -> Dictionary:
	return {"type":cargo_type,"original":original,"unit_mass":unit_mass,"good":good,"partial":partial,"ruined":ruined,"lost":lost,"recovered":recovered,"securement":securement,"shift":shift,"slide_velocity":slide_velocity,"damage_accumulator":damage_accumulator,"packets":packets.duplicate(true)}
static func validate(data: Variant,name: String,weight: float,route_length: float) -> Dictionary:
	if not data is Dictionary:return {}
	var check:=CargoManifest.new();check.setup(name,weight)
	if str(data.get("type",""))!=name or data.get("original",-1)!=check.original:return {}
	var unit: Variant=data.get("unit_mass",null)
	if not (unit is float or unit is int) or not is_finite(float(unit)) or absf(float(unit)-check.unit_mass)>0.01:return {}
	var output:=check.snapshot()
	var total:=0
	for key in ["good","partial","ruined","lost","recovered"]:
		var v: Variant=data.get(key,null)
		if not (v is int or v is float) or not is_finite(float(v)) or float(v)!=floor(float(v)) or float(v)<0.0 or float(v)>(2400.0 if key=="recovered" else float(check.original)):return {}
		output[key]=int(v)
		if key!="recovered":total+=int(v)
	if total!=check.original or not SECURING.has(data.get("securement","")):return {}
	output.securement=data.securement
	for key in ["shift","slide_velocity","damage_accumulator"]:
		var val: Variant=data.get(key,0.0)
		if not (val is float or val is int) or not is_finite(float(val)):return {}
		var limit: float=1.15 if key=="shift" else (3.0 if key=="slide_velocity" else 1.0)
		if absf(float(val))>limit+0.001 or (key=="damage_accumulator" and float(val)<0.0):return {}
		output[key]=float(val)
	var entries: Variant=data.get("packets",[])
	if not entries is Array or entries.size()>16:return {}
	var sum:=0
	for p in entries:
		if not p is Dictionary:return {}
		for key in ["s","branch","qty","ruined"]:
			var val: Variant=p.get(key,null)
			if not (val is int or val is float) or not is_finite(float(val)):return {}
		if float(p.s)<0.0 or float(p.s)>route_length or float(p.branch)!=floor(float(p.branch)) or int(p.branch)<0 or int(p.branch)>32 or float(p.qty)!=floor(float(p.qty)) or int(p.qty)<=0 or int(p.qty)>240 or float(p.ruined)!=floor(float(p.ruined)) or int(p.ruined)<0 or int(p.ruined)>int(p.qty):return {}
		sum+=int(p.qty)
	if sum>int(output.lost):return {}
	output.packets=entries.duplicate(true)
	return output
func restore(data: Dictionary) -> void:
	setup(str(data.type),float(data.unit_mass)*float(data.original))
	original=int(data.original);unit_mass=float(data.unit_mass)
	for key in ["good","partial","ruined","lost","recovered","securement","shift","slide_velocity","damage_accumulator","packets"]:set(key,data[key])
func receipt() -> Dictionary:
	return {"original":original,"good":good,"partial":partial,"ruined":ruined,"lost":lost,"recovered":recovered,"unit_mass":unit_mass,"delivered_kg":loaded_mass(),"value_factor":value_factor(),"type":cargo_type,"securement":securement}
