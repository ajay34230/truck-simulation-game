class_name RoadSurface
extends RefCounted
## Provisional game surface properties: estimates, not road measurements.
## Sources for drag: docs/ROADS_AND_HEAT.md. Deep loose ground beside the road is not here.
const Suspension = preload("res://scripts/truck_suspension.gd")
## grip, rolling drag (share of weight), roughness, sensible speed km/h, share of grip
## left when soaked, tyre wear against asphalt, dust when dry (0 to 1).
const PROFILES := {
	"asphalt":[1.0,0.012,0.025,80.0,0.74,1.0,0.0],
	"damaged_asphalt":[0.88,0.018,0.055,45.0,0.70,1.15,0.1],
	"concrete":[0.97,0.012,0.022,65.0,0.76,1.1,0.05],
	"gravel":[0.89,0.028,0.06,40.0,0.86,1.5,0.6],
	"dirt":[0.87,0.036,0.07,35.0,0.66,1.1,0.85],
	"mud":[0.78,0.055,0.08,30.0,0.58,0.7,0.0],
	"sand":[0.72,0.046,0.065,35.0,0.95,1.15,1.0],
	"wet":[0.83,0.014,0.03,55.0,0.88,0.75,0.0],
	"snow":[0.58,0.034,0.04,35.0,0.80,0.6,0.0],
	"ice":[0.46,0.012,0.015,20.0,0.70,0.5,0.0],
	"rocky":[0.78,0.040,0.10,25.0,0.82,1.8,0.5],
	"bridge":[0.90,0.014,0.025,25.0,0.76,1.0,0.0],
	"wood":[0.83,0.020,0.045,20.0,0.62,0.9,0.0],
}
## Ground beside the road (the kinds of roadside.gd GROUND, which holds its grip and drag):
## share of grip left when soaked, tyre wear, dust.
const BESIDE := {
	"gravel":[0.86,1.5,0.6], "grass":[0.72,0.7,0.1], "field":[0.62,0.8,0.7], "sand":[0.95,1.15,1.0],
	"forest":[0.66,0.9,0.1], "snow":[0.80,0.6,0.0], "rocky":[0.82,1.8,0.5], "paving":[0.76,1.1,0.05],
	"wet grass":[0.85,0.7,0.0], "beach":[0.95,1.1,0.6], "water":[1.0,0.7,0.0],
}
static func beside(kind: String) -> Dictionary:
	var p: Array=BESIDE.get(kind,BESIDE.gravel)
	return {"name":kind,"wet_grip":p[0],"tyre_wear":p[1],"dust":p[2]}
const SPACING:=420.0
const OFFSET:=190.0
static func hazard(s: float,region: int) -> Dictionary:
	var i:=roundi((s-OFFSET)/SPACING)
	if i<0:return {}
	var breaker:=region in [2,5,8] and i%2==0
	var deep:=i%3==1
	return {"id":i,"center":OFFSET+float(i)*SPACING,"width":3.2 if breaker else (1.65 if deep else 2.1),"height":0.085 if breaker else (0.095 if deep else 0.055),"kind":"speed breaker" if breaker else "pothole","speed":18 if deep else 25}
static func sample(pose: Dictionary,s: float,region: int,branch: int) -> Dictionary:
	var surface:=str(pose.get("surface","asphalt"))
	if surface=="bridge" and region==3:surface="wood"
	if surface=="asphalt" and region==8:surface="concrete"
	if surface=="dirt" and region==7:surface="rocky"
	if surface=="asphalt" and posmod(floori(s/110.0),7)==4:surface="damaged_asphalt"
	var p: Array=PROFILES.get(surface,PROFILES.asphalt)
	var h:=hazard(s,region)
	if branch!=0 or surface in ["bridge","wood"] or h.is_empty() or absf(float(h.center)-s)>42.0:h={}
	return {"name":surface,"grip":minf(float(p[0]),float(pose.get("friction",1.0))),"rolling":p[1],"roughness":p[2],"speed":p[3],"wet_grip":p[4],"tyre_wear":p[5],"dust":p[6],"hazard":h}
static func impact_g(speed: float,height: float,width: float) -> float:
	# Half cosine road profile curvature, attenuated by tyre compliance.
	return minf(10.0,2.0*PI*PI*maxf(0.0,height)*speed*speed/maxf(0.25,width*width)/9.81*0.32)

## Wheels (0 FL, 1 FR, 2 RL, 3 RR) whose contact passed the middle of the hazard between
## two truck positions, with the share of the tyre that met it. facing -1 = driving back.
static func wheel_hits(s0: float, s1: float, lateral: float, track: float, base: float, facing: float, hazard: Dictionary) -> Array[Dictionary]:
	var hits: Array[Dictionary]=[]
	if hazard.is_empty() or s0==s1: return hits
	var centre: float=float(hazard.center)
	var turn: float=-1.0 if facing<0.0 else 1.0
	for wheel: int in 4:
		var along: float=base*0.5*turn*(1.0 if wheel<2 else -1.0)
		var before: float=s0+along-centre
		var after: float=s1+along-centre
		# Half-open interval: a wheel that stops exactly on the middle counts once.
		if not ((before<0.0 and after>=0.0) or (before>0.0 and after<=0.0)): continue
		var cover: float=1.0
		if str(hazard.kind)!="speed breaker":
			var across: float=lateral+track*0.5*turn*(1.0 if wheel&1 else -1.0)
			cover=smoothstep(0.0,1.0,(Suspension.POTHOLE_HALF_WIDTH-absf(across-Suspension.pothole_lateral(hazard)))/Suspension.POTHOLE_EDGE)
		if cover>0.0: hits.append({"wheel":wheel,"cover":cover})
	return hits

## Harm from one wheel hit: zero below what the tyre and spring swallow, then growing with
## speed squared. load = this wheel's load / its share when the truck is evenly loaded.
## A whole axle pair on a breaker, or both wheels of one side in a hole, add up to one hit.
const SWALLOWED_G := {"speed breaker":0.35,"pothole":1.1}
static func wheel_impact(speed: float, hazard: Dictionary, cover: float, load: float) -> float:
	var kind: String=str(hazard.kind)
	var g: float=impact_g(speed,float(hazard.height),float(hazard.width))*clampf(cover,0.0,1.0)
	return maxf(0.0,g-float(SWALLOWED_G.get(kind,1.1)))*clampf(load,0.3,2.0)*(0.25 if kind=="speed breaker" else 0.5)
