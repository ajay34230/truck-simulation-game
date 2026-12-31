class_name SolidContact
extends RefCounted
## Truck box against flat solid shapes. Pure functions in the truck's own axes:
## x forward, y right, metres, origin at the truck centre. A contact is
## {"n": unit push direction for the truck, "depth": m, "at": contact point}, or {}.

## A wall from a to b. The truck is pushed to the side its centre is on.
static func line(a: Vector2, b: Vector2, half: Vector2) -> Dictionary:
	# Part of the wall inside the box (Liang-Barsky clipping).
	var d: Vector2 = b-a
	var t0: float = 0.0; var t1: float = 1.0
	for k in 2:
		if absf(d[k])<0.000001:
			if absf(a[k])>half[k]: return {}
			continue
		var u: float = (-half[k]-a[k])/d[k]; var v: float = (half[k]-a[k])/d[k]
		t0 = maxf(t0,minf(u,v)); t1 = minf(t1,maxf(u,v))
	if t0>=t1: return {}
	var length: float = d.length()
	var along: Vector2 = d/maxf(length,0.0001)
	var n := Vector2(-along.y,along.x)
	if (-a).dot(n)<0.0: n = -n
	# Deepest corner behind the wall, if it lies along this piece of wall.
	var corner := Vector2(-signf(n.x)*half.x if absf(n.x)>0.02 else clampf((a+d*(t0+t1)*0.5).x,-half.x,half.x),-signf(n.y)*half.y if absf(n.y)>0.02 else clampf((a+d*(t0+t1)*0.5).y,-half.y,half.y))
	var place: float = (corner-a).dot(along)
	var depth: float = -(corner-a).dot(n)
	if place>=-0.01 and place<=length+0.01: return {"n":n,"depth":depth,"at":corner} if depth>0.0 else {}
	# The corner is past the end: an end of the wall pokes into the side of the truck.
	var inside: Vector2 = a+d*(t0 if place<0.0 else t1)
	var leave: float = 1.0e9
	for k in 2:
		if absf(n[k])>0.02: leave = minf(leave,(half[k]+signf(n[k])*inside[k])/absf(n[k]))
	return {"n":n,"depth":leave,"at":inside} if leave<1.0e8 and leave>0.0 else {}

## A round post at c. travel = metres the truck moved this step, own axes: a post deep in the
## nose came through the front, not through the nearer side.
static func post(c: Vector2, r: float, half: Vector2, travel: Vector2) -> Dictionary:
	var q := Vector2(clampf(c.x,-half.x,half.x),clampf(c.y,-half.y,half.y))
	var gap: Vector2 = q-c
	var dist: float = gap.length()
	if dist>0.0001:
		return {"n":gap/dist,"depth":r-dist,"at":q} if dist<r else {}
	var x: float = half.x-absf(c.x); var y: float = half.y-absf(c.y)
	if x<=y or (absf(travel.x)>absf(travel.y) and x<=absf(travel.x)+0.15):
		return {"n":Vector2(-signf(c.x),0.0),"depth":x+r,"at":Vector2(signf(c.x)*half.x,c.y)}
	return {"n":Vector2(0.0,-signf(c.y)),"depth":y+r,"at":Vector2(c.x,signf(c.y)*half.y)}

## Impulse per contact on a body of mass m that can turn. v = velocity (x forward, y right),
## spin = rad/s to the right. strength > 0 is the energy in joules after which the thing
## gives way. Returns the change of velocity and spin, and what the hit was worth.
static func hit(contact: Dictionary, v: Vector2, spin: float, m: float, half: Vector2, bounce: float, friction: float, strength: float = -1.0) -> Dictionary:
	var n: Vector2 = contact.n; var at: Vector2 = contact.at
	var inertia: float = m*(half.x*half.x+half.y*half.y)/3.0
	var lever: float = at.x*n.y-at.y*n.x
	var point: Vector2 = v+Vector2(-spin*at.y,spin*at.x)
	var into: float = -point.dot(n)
	if into<=0.0: return {}
	var soft: float = 1.0/m+lever*lever/inertia # inverse effective mass
	var broke: bool = strength>0.0 and 0.5*into*into/soft>strength
	var push: float = (into-sqrt(maxf(0.0,into*into-2.0*strength*soft)))/soft if broke else (1.0+bounce)*into/soft
	var t := Vector2(-n.y,n.x)
	var lever_t: float = at.x*t.y-at.y*t.x
	var soft_t: float = 1.0/m+lever_t*lever_t/inertia
	var rub: float = clampf(-point.dot(t)/soft_t,-friction*push,friction*push)
	var impulse: Vector2 = n*push+t*rub
	return {"dv":impulse/m,"spin":(at.x*impulse.y-at.y*impulse.x)/inertia,"into":into,"worth":(push/(1.0+bounce) if not broke else push)/m*sqrt(soft*m),"slide":absf(point.dot(t)),"broke":broke}
