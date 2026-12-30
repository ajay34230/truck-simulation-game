class_name RoadSurface
extends RefCounted
## Provisional calibrated game surface properties.
const PROFILES := {
	"asphalt":[1.0,0.012,0.025,80.0], "damaged_asphalt":[0.88,0.018,0.055,45.0], "concrete":[0.97,0.013,0.022,65.0], "gravel":[0.89,0.027,0.06,40.0], "dirt":[0.87,0.031,0.07,35.0], "mud":[0.78,0.04,0.08,30.0], "sand":[0.72,0.045,0.065,35.0], "wet":[0.83,0.014,0.03,55.0], "snow":[0.58,0.025,0.04,35.0], "ice":[0.46,0.012,0.015,20.0], "rocky":[0.78,0.035,0.10,25.0], "bridge":[0.90,0.014,0.025,25.0], "wood":[0.83,0.018,0.045,20.0]
}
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
	return {"name":surface,"grip":minf(float(p[0]),float(pose.get("friction",1.0))),"rolling":p[1],"roughness":p[2],"speed":p[3],"hazard":h}
static func impact_g(speed: float,height: float,width: float) -> float:
	# Half cosine road profile curvature, attenuated by tyre compliance.
	return minf(10.0,2.0*PI*PI*maxf(0.0,height)*speed*speed/maxf(0.25,width*width)/9.81*0.32)
