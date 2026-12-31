class_name CargoManifest
extends RefCounted
## Bounded aggregated ledger. Damage categories are exclusive.
## Also the load's own physics: tie-down tension, sliding, liquid surge and rain.
## Deterministic, no nodes. Values are game estimates; sources in RESEARCH_NOTES.md.
const SECURING := {"unsecured":0.0,"rope":0.14,"straps":0.36,"chains":0.48,"net":0.24,"container":0.8}
# Tie-downs that work loose: [how fast, tension left when fully settled].
const STRETCH := {"rope":[1.7,0.35],"straps":[1.0,0.50],"chains":[0.5,0.70],"net":[1.2,0.45]}
# item kg, fragility, friction on the deck, usual tie-down, harm from rain 0..1, centre of gravity above the usual height (m)
const PROFILES := {
	"Food supplies":[25.0,0.48,0.42,"straps",0.70,0.0],"Medical supplies":[20.0,0.8,0.39,"straps",0.90,0.0],"Vegetables and fruits":[20.0,0.72,0.42,"net",0.20,0.0],"Agricultural products":[30.0,0.36,0.56,"rope",0.50,-0.05],"Construction materials":[50.0,0.22,0.55,"straps",0.40,-0.10],"Industrial machinery":[240.0,0.32,0.28,"chains",0.15,-0.08],"Industrial components":[50.0,0.52,0.32,"chains",0.35,-0.05],"Furniture":[50.0,0.52,0.38,"straps",0.70,0.12],"Glass products":[20.0,1.0,0.38,"straps",0.0,0.05],"Wooden logs":[90.0,0.22,0.31,"chains",0.05,0.0],"Water containers":[30.0,0.25,0.35,"straps",0.0,0.0],"Electronics":[20.0,0.9,0.42,"container",0.95,0.0],"Liquid tankers":[200.0,0.12,0.42,"container",0.0,0.05],"Drinking water":[50.0,0.12,0.42,"container",0.0,0.05],
	# Goods of the missions.
	"Milk":[100.0,0.15,0.42,"container",0.0,0.05],"Fuel":[100.0,0.10,0.42,"container",0.0,0.05],"Animal feed":[40.0,0.20,0.55,"rope",0.70,-0.05],"Logs":[90.0,0.20,0.31,"chains",0.05,0.0],"Grass":[15.0,0.10,0.60,"net",0.30,0.15],"Fertiliser":[50.0,0.20,0.55,"rope",0.80,-0.05],"Firewood":[20.0,0.12,0.50,"net",0.30,0.0],"Books":[12.0,0.30,0.45,"straps",0.95,0.0],"Cement":[50.0,0.25,0.55,"straps",0.95,-0.10],"Bricks":[40.0,0.35,0.60,"net",0.05,-0.10],
	"Coal":[60.0,0.05,0.70,"container",0.05,-0.05],"Stone":[80.0,0.05,0.65,"container",0.0,-0.08],"Sand":[60.0,0.05,0.70,"container",0.10,-0.08],"Seeds":[25.0,0.25,0.50,"straps",0.90,0.0],"Steel":[120.0,0.10,0.25,"chains",0.10,-0.12],"Wood":[45.0,0.15,0.35,"straps",0.35,0.0],"Fish":[20.0,0.60,0.35,"straps",0.10,0.0],"Grain":[50.0,0.20,0.55,"rope",0.85,0.0],"Vegetables":[20.0,0.72,0.42,"net",0.20,0.0],"Fresh fruit":[15.0,0.80,0.40,"net",0.25,0.0],
	"Household goods":[30.0,0.55,0.40,"straps",0.70,0.05],"Machinery":[240.0,0.32,0.28,"chains",0.15,-0.08],"Tents and blankets":[15.0,0.12,0.50,"rope",0.60,0.10]
}
const TANKS := ["Liquid tankers","Drinking water","Milk","Fuel"]
const QUICK_LOADS := ["Food supplies","Furniture","Industrial machinery","Drinking water"]
const G := 9.81
const LOOSE := 0.70 # tension below this asks for tightening
const HAND_KG := 50.0 # heaviest item a driver can put back by hand
const SOAK_SECONDS := 300.0 # fully rain-sensitive goods in heavy rain
const SOAK_START := 0.10 # packing keeps the first rain out
const SIDE_LIMIT := 1.15
const FALL_SIDE := 0.83
const SPILLS := 3 # loads thrown out in one rollover before the rest lies still
const END_GAP := 0.35 # free deck in front of and behind solid goods, m
const TANK_REACH := Vector2(0.45,0.80) # furthest the liquid's centre moves, m
const TANK_GAIN := Vector2(0.40,0.90) # m per g, half full
const TANK_RATE := Vector2(3.8,2.2) # rad/s: about 0.6 Hz sideways
const TANK_DAMPING := Vector2(0.08,0.35) # cross baffles calm only the fore-aft surge
var cargo_type: String=""
var original: int=0
var unit_mass: float=0.0
var good: int=0
var partial: int=0
var ruined: int=0
var lost: int=0
var recovered: int=0
# A trip with several stops: goods already given to someone, and goods still waiting.
var handed_good: int=0
var handed_partial: int=0
var handed_ruined: int=0
var pending: int=0
var securement: String="straps"
var shift: float=0.0
var slide_velocity: float=0.0
var shift_long: float=0.0 # m, positive toward the cab; shift is positive to the right
var slide_long: float=0.0
var tension: float=1.0 # 1 = just tightened
var tightened: int=0 # a load that was tightened again has settled and holds longer
var covered: bool=false
var soak: float=0.0 # 0 dry, 1 soaked through, 2 ruined
var rain_accumulator: float=0.0
var rain_damaged: int=0 # good items that rain damaged
var tank_kg: float=0.0 # set by the game from the truck; not saved
var damage_accumulator: float=0.0
var packets: Array=[]
var _spills: int=0
var _fragility: float=0.5
var _friction: float=0.4
var warning: String=""

func setup(name: String,weight: float,condition: float=100.0) -> void:
	cargo_type=name
	var p: Array=PROFILES.get(name,[25.0,0.5,0.42,"straps"])
	original=clampi(ceili(weight/float(p[0])),0,240)
	unit_mass=weight/float(original) if original>0 else 0.0
	_fragility=float(p[1]); _friction=float(p[2])
	good=original; partial=0; ruined=0; lost=0; recovered=0; handed_good=0; handed_partial=0; handed_ruined=0; pending=0
	securement=str(p[3]); recentre(); tension=1.0; tightened=0; covered=false; soak=0.0; rain_accumulator=0.0; rain_damaged=0; damage_accumulator=0.0; packets.clear(); warning=""
	if condition<100.0:
		partial=mini(original,roundi((1.0-clampf(condition/100.0,0,1))*float(original)/0.6))
		good-=partial
		if condition<40.0:
			ruined=mini(partial,roundi((40.0-condition)/40.0*float(original)));partial-=ruined
func remaining() -> int:return good+partial+ruined
func loaded_mass() -> float:return float(remaining())*unit_mass
func quality() -> float:return 100.0*(float(good)+float(partial)*0.4)/float(remaining()) if remaining()>0 else (100.0 if pending+handed_good+handed_partial>0 else 0.0)
func value_factor() -> float:return (float(good)+float(partial)*0.4)/float(original) if original>0 else 0.0
func begin_collecting() -> void:
	pending=remaining(); good=0; partial=0; ruined=0
## Puts waiting goods aboard, untied. Returns how many.
func collect(count: int) -> int:
	var n:=clampi(count,0,pending)
	if n<=0:return 0
	var before:=remaining(); pending-=n; good+=n
	if STRETCH.has(securement):tension=(tension*float(before)+0.4*float(n))/float(before+n)
	return n
## Gives goods to one receiver, the good ones first.
func hand_over(count: int) -> Dictionary:
	var left:=maxi(0,count)
	var g:=mini(good,left); left-=g
	var p:=mini(partial,left); left-=p
	var r:=mini(ruined,left); left-=r
	good-=g; partial-=p; ruined-=r; handed_good+=g; handed_partial+=p; handed_ruined+=r
	return {"good":g,"partial":p,"ruined":r,"short":left}
## The bill: everything handed over on the way and everything still aboard.
func totals() -> Dictionary:
	var out:=receipt()
	out.good=good+handed_good; out.partial=partial+handed_partial; out.ruined=ruined+handed_ruined; out.lost=lost+pending
	out.delivered_kg=float(out.good+out.partial+out.ruined)*unit_mass
	out.value_factor=(float(out.good)+float(out.partial)*0.4)/float(original) if original>0 else 0.0
	return out
func total_quality() -> float:
	var t:=totals(); var n:int=t.good+t.partial+t.ruined
	return 100.0*(float(t.good)+float(t.partial)*0.4)/float(n) if n>0 else 0.0
func is_fragile() -> bool:return _fragility>=0.7
func recentre() -> void:shift=0.0;slide_velocity=0.0;shift_long=0.0;slide_long=0.0
func offset() -> Vector2:return Vector2(shift,shift_long)
func is_tank() -> bool:return TANKS.has(cargo_type)
func _profile() -> Array:return PROFILES.get(cargo_type,PROFILES["Food supplies"])
func rain_harm() -> float:return float(_profile()[4])
func height_offset() -> float:return float(_profile()[5])
func hired_container() -> bool:return securement=="container" and str(_profile()[3])!="container"
func can_cover() -> bool:return original>0 and not is_tank() and securement!="container"
func cover_effect() -> float:
	# A cover tied down by loose straps lifts and lets more rain in.
	if is_tank() or securement=="container":return 1.0
	return lerpf(0.75,0.97,tension) if covered else 0.0
func can_tighten() -> bool:return remaining()>0 and not is_tank() and ((STRETCH.has(securement) and tension<0.95) or (_by_hand() and offset().length()>0.05))
func needs_tightening() -> bool:return can_tighten() and ((STRETCH.has(securement) and tension<LOOSE) or (_by_hand() and offset().length()>0.20))
func _by_hand() -> bool:return unit_mass<=HAND_KG+0.01
func tighten() -> void:
	# Small items are stacked back in the middle; heavy ones stay where they slid.
	if not can_tighten():return
	if STRETCH.has(securement):tension=1.0;tightened=mini(tightened+1,3)
	slide_velocity=0.0;slide_long=0.0
	if _by_hand():recentre()
func secure_with(method: String) -> void:
	securement=method;tension=1.0;tightened=0;recentre()
	if method=="container":covered=false
func holding_g(rain: float=0.0) -> float:
	# Sideways or forward push, in g, that the load withstands on a smooth road.
	return _friction*(1.0-0.15*clampf(rain,0.0,1.0)*(1.0-cover_effect()))+float(SECURING.get(securement,0.36))*(tension if STRETCH.has(securement) else 1.0)
func tank_fill() -> float:return clampf(loaded_mass()/maxf(tank_kg,maxf(loaded_mass(),1.0)),0.0,1.0)
func cycle_securement() -> String:
	var methods:=SECURING.keys()
	secure_with(str(methods[(methods.find(securement)+1)%methods.size()]))
	return securement
func apply_damage(severity: float) -> void:
	if is_tank():
		# Liquid does not bruise; a hard hit opens a leak.
		if severity>=6.0:lose_items(mini(remaining(),ceili(float(remaining())*0.01*severity)),0.0,0,false)
		return
	damage_accumulator+=maxf(0.0,severity)*_fragility*float(remaining())/80.0
	var items:=mini(floori(damage_accumulator),remaining())
	damage_accumulator=minf(0.999,damage_accumulator-float(items))
	for i in range(items):
		if partial>0 and (good==0 or i%3==2):partial-=1;ruined+=1
		elif good>0:good-=1;partial+=1
func step(dt: float,ax: float,ay: float,bump_g: float,collision: float,s: float,branch: int,rolled: bool,enabled: bool,difficulty: float=1.0,metres: float=0.0,roughness: float=0.025,rain: float=0.0) -> void:
	# ax, ay = what the truck body does to the load, m/s2: forward and right positive.
	warning=""
	if not enabled or remaining()<=0:return
	if collision>0.03:apply_damage(collision*difficulty)
	_step_rain(dt,rain)
	if is_tank():_step_liquid(dt,ax,ay,rolled);return
	_step_tension(dt,metres,roughness,bump_g)
	_step_slide(dt,ax,ay,bump_g,rolled,rain)
	if absf(shift)>0.36 and absf(slide_velocity)>0.05:warning="Cargo shifting — slow down"
	if not rolled:_spills=0
	if absf(shift)>FALL_SIDE and securement!="container" and _spills<SPILLS:
		if rolled:_spills+=1
		var share: float=0.06 if securement=="net" else 0.12
		var count:=mini(remaining(),maxi(1,ceili(float(remaining())*share)))
		lose_items(count,s,branch)
		shift*=0.32;slide_velocity*=0.18
		warning="%d cargo items fell — stop nearby to recover" % count
func _step_tension(dt: float,metres: float,roughness: float,bump_g: float) -> void:
	# Vibration settles the load, so tie-downs lose tension toward a floor, never to zero.
	if not STRETCH.has(securement):return
	var give: Array=STRETCH[securement]
	var used: float=maxf(0.0,metres)/3000.0*(0.6+maxf(0.0,roughness)*16.0)/(1.0+0.6*float(tightened))
	used+=maxf(0.0,bump_g-0.8)*dt*0.5+Vector2(slide_velocity,slide_long).length()*dt*0.4
	tension=minf(tension,float(give[1])+maxf(0.0,tension-float(give[1]))*exp(-used*float(give[0])))
func _step_slide(dt: float,ax: float,ay: float,bump_g: float,rolled: bool,rain: float) -> void:
	# The load keeps going straight: pushed left in a right turn, forward under braking.
	var push:=Vector2(-ay,-ax).limit_length(14.0)
	var lift:=clampf(1.0-bump_g*0.38,0.18,1.0)
	var grip:=_friction*(1.0-0.15*clampf(rain,0.0,1.0)*(1.0-cover_effect()))
	var hold:=G*(grip*lift+holding_g(rain)-grip)
	if rolled:
		var side:=signf(shift) if shift!=0.0 else (signf(push.x) if absf(push.x)>0.25 else 1.0)
		push=Vector2(side*6.0,0.0);hold=0.0
	var v:=Vector2(slide_velocity,slide_long)+push*dt
	v=v.move_toward(Vector2.ZERO,hold*dt).limit_length(3.0)
	var side_limit: float=0.30 if securement=="container" else SIDE_LIMIT
	shift=clampf(shift+v.x*dt,-side_limit,side_limit)
	shift_long+=v.y*dt
	if absf(shift_long)>END_GAP:
		# The load hits the headboard or the tailgate.
		shift_long=clampf(shift_long,-END_GAP,END_GAP)
		if absf(v.y)>0.4:apply_damage(1.5*v.y*v.y)
		v.y=0.0
	slide_velocity=v.x;slide_long=v.y
func _step_liquid(dt: float,ax: float,ay: float,rolled: bool) -> void:
	if rolled:
		damage_accumulator+=float(remaining())*0.03*dt
		var out:=mini(floori(damage_accumulator),remaining())
		damage_accumulator=minf(0.999,damage_accumulator-float(out))
		if out>0:lose_items(out,0.0,0,false)
		warning="The tank is leaking"
		return
	# A full or an empty tank has no free surface, so nothing can surge.
	var fill:=tank_fill()
	var free:=4.0*fill*(1.0-fill)
	var reach:=TANK_REACH*free
	var want:=(Vector2(-ay,-ax)/G*TANK_GAIN*free).clamp(-reach,reach)
	var at:=offset()
	var v:=Vector2(slide_velocity,slide_long)
	v=(v+TANK_RATE*TANK_RATE*(want-at)*dt)/(Vector2.ONE+2.0*TANK_DAMPING*TANK_RATE*dt)
	v=v.clamp(Vector2(-3,-3),Vector2(3,3))
	at+=v*dt
	if absf(at.x)>reach.x:v.x=0.0
	if absf(at.y)>reach.y:v.y=0.0
	at=at.clamp(-reach,reach)
	shift=at.x;shift_long=at.y;slide_velocity=v.x;slide_long=v.y
	if absf(shift)>0.20:warning="Liquid is moving — steer gently"
func _step_rain(dt: float,rain: float) -> void:
	var gain:=clampf(rain,0.0,1.0)*(1.0-cover_effect())*rain_harm()*dt/SOAK_SECONDS
	if gain<=0.0 or soak>=2.0:return
	soak=minf(2.0,soak+gain)
	if soak<=SOAK_START:return
	rain_accumulator+=gain/(1.0-SOAK_START)*float(remaining())
	while rain_accumulator>=1.0:
		rain_accumulator-=1.0
		if good>0:good-=1;partial+=1;rain_damaged+=1
		elif partial>0:partial-=1;ruined+=1
func lose_items(count: int,s: float,branch: int,on_road: bool=true) -> void:
	count=clampi(count,0,remaining())
	if count<=0:return
	var r:=mini(ruined,count);ruined-=r
	var p:=mini(partial,count-r);partial-=p
	good-=count-r-p;lost+=count
	if not on_road:return # leaked away, nothing to pick up
	# Goods that fall in one place make one pile, so none are forgotten.
	if not packets.is_empty() and int(packets[-1].branch)==branch and absf(float(packets[-1].s)-s)<3.0:
		packets[-1].qty=int(packets[-1].qty)+count;packets[-1].ruined=int(packets[-1].ruined)+r
		return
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
	return {"type":cargo_type,"original":original,"unit_mass":unit_mass,"good":good,"partial":partial,"ruined":ruined,"lost":lost,"recovered":recovered,"securement":securement,"shift":shift,"slide_velocity":slide_velocity,"damage_accumulator":damage_accumulator,"packets":packets.duplicate(true),"shift_long":shift_long,"slide_long":slide_long,"tension":tension,"tightened":tightened,"covered":covered,"soak":soak,"rain_accumulator":rain_accumulator,"rain_damaged":rain_damaged,"handed_good":handed_good,"handed_partial":handed_partial,"handed_ruined":handed_ruined,"pending":pending}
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
	# Trips from before several stops existed lack these: nothing handed over or waiting.
	for key in ["handed_good","handed_partial","handed_ruined","pending"]:
		var v: Variant=data.get(key,0)
		if not (v is int or v is float) or not is_finite(float(v)) or float(v)!=floor(float(v)) or float(v)<0.0 or float(v)>float(check.original):return {}
		output[key]=int(v);total+=int(v)
	if total!=check.original or not SECURING.has(data.get("securement","")):return {}
	output.securement=data.securement
	for key in ["shift","slide_velocity","damage_accumulator"]:
		var val: Variant=data.get(key,0.0)
		if not (val is float or val is int) or not is_finite(float(val)):return {}
		var limit: float=1.15 if key=="shift" else (3.0 if key=="slide_velocity" else 1.0)
		if absf(float(val))>limit+0.001 or (key=="damage_accumulator" and float(val)<0.0):return {}
		output[key]=float(val)
	# Saves from before v0.7 lack these: they load tight, dry and uncovered.
	for item: Array in [["shift_long",0.0,-TANK_REACH.y,TANK_REACH.y],["slide_long",0.0,-3.0,3.0],["tension",1.0,0.0,1.0],["tightened",0,0,3],["soak",0.0,0.0,2.0],["rain_accumulator",0.0,0.0,1.0],["rain_damaged",0,0,check.original]]:
		var val: Variant=data.get(item[0],item[1])
		if not (val is float or val is int) or not is_finite(float(val)) or float(val)<float(item[2])-0.001 or float(val)>float(item[3])+0.001:return {}
		if item[1] is int:
			if float(val)!=floor(float(val)):return {}
			output[item[0]]=int(val)
		else:output[item[0]]=float(val)
	var cover: Variant=data.get("covered",false)
	if not cover is bool:return {}
	output.covered=cover
	var entries: Variant=data.get("packets",[])
	if not entries is Array or entries.size()>16:return {}
	var sum:=0
	for p in entries:
		if not p is Dictionary:return {}
		for key in ["s","branch","qty","ruined"]:
			var val: Variant=p.get(key,null)
			if not (val is int or val is float) or not is_finite(float(val)):return {}
		if float(p.s)<0.0 or float(p.s)>route_length or float(p.branch)!=floor(float(p.branch)) or int(p.branch)<0 or int(p.branch)>99999 or float(p.qty)!=floor(float(p.qty)) or int(p.qty)<=0 or int(p.qty)>240 or float(p.ruined)!=floor(float(p.ruined)) or int(p.ruined)<0 or int(p.ruined)>int(p.qty):return {}
		sum+=int(p.qty)
	if sum>int(output.lost):return {}
	output.packets=entries.duplicate(true)
	return output
func restore(data: Dictionary) -> void:
	setup(str(data.type),float(data.unit_mass)*float(data.original))
	original=int(data.original);unit_mass=float(data.unit_mass)
	for key in ["good","partial","ruined","lost","recovered","securement","shift","slide_velocity","damage_accumulator","packets","shift_long","slide_long","tension","tightened","covered","soak","rain_accumulator","rain_damaged","handed_good","handed_partial","handed_ruined","pending"]:set(key,data[key])
func receipt() -> Dictionary:
	return {"original":original,"good":good,"partial":partial,"ruined":ruined,"lost":lost,"recovered":recovered,"unit_mass":unit_mass,"delivered_kg":loaded_mass(),"value_factor":value_factor(),"type":cargo_type,"securement":securement,"tension":tension,"covered":covered,"rain_damaged":rain_damaged,"shift":shift,"shift_long":shift_long,"tank":is_tank(),"can_tighten":can_tighten(),"can_cover":can_cover(),"rain_harm":rain_harm(),"hired_container":hired_container()}
