class_name TunnelShape
extends RefCounted
## The one line every tunnel between two regions follows, in metres. Pure numbers, no nodes.
## It is the same seen from either end: straight, a bend to the right, straight, a bend to the
## left, straight. So metre u from one end is metre LENGTH - u from the other, and both regions
## can hold the whole tunnel. region_swap.gd uses that to change the region round the truck.
## Local axes at a mouth: x to the right, y up, -z into the tunnel.

const LENGTH: float = 900.0
const STEP: float = 5.0
const MOUTH: float = 60.0 # straight part at each end
const BEND: float = 240.0 # length of each bend
const RADIUS: float = 250.0
const HALF: float = 4.5 # half the paved width
const BAY: float = 11.0 # half the paved width of the turning bay in the middle
const BAY_FLAT: float = 28.0 # the bay is full width this far from the middle
const BAY_END: float = 62.0
const WALL: float = 0.65 # from the paving to the wall
const HEIGHT: float = 6.9
## Nobody deeper than this sees the mouth behind, or the land outside it (test_region_tunnels.gd).
const HIDDEN: float = 210.0

static var _points: PackedVector3Array = _line()

static func points() -> PackedVector3Array: return _points

static func _line() -> PackedVector3Array:
	# The first half is stepped along the bend, the second is the first turned round the middle.
	var half := PackedVector3Array([Vector3.ZERO]); var at := Vector3.ZERO; var fine: int = 10
	var n: int = roundi(LENGTH*0.5/STEP)
	for i in n:
		for k in fine:
			var u: float = (float(i)+(float(k)+0.5)/float(fine))*STEP
			var turn: float = clampf(u-MOUTH,0.0,BEND)/RADIUS
			at += Vector3(sin(turn),0.0,-cos(turn))*STEP/float(fine)
		half.append(at)
	var out: PackedVector3Array = half.duplicate(); var mid: Vector3 = half[n]
	for i in range(n-1,-1,-1): out.append(mid*2.0-half[i])
	return out

## Where a tunnel lies whose mouth is at p, for a road that arrives there along f.
static func at(p: Vector3, f: Vector3) -> Transform3D:
	var ahead := Vector3(f.x,0.0,f.z).normalized()
	return Transform3D(Basis(Vector3(-ahead.z,0.0,ahead.x),Vector3.UP,-ahead),p)

## Turns the tunnel round its middle, onto itself: metre u comes to lie on metre LENGTH - u.
static func turned() -> Transform3D:
	var mid: Vector3 = _points[_points.size()/2]
	return Transform3D(Basis(Vector3.UP,PI),mid*2.0)

## Half the paved width at u metres.
static func half_width(u: float) -> float:
	return lerpf(BAY,HALF,smoothstep(BAY_FLAT,BAY_END,absf(u-LENGTH*0.5)))
