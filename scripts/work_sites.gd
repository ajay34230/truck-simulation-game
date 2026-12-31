class_name WorkSites
extends RefCounted
## Room kept for later (step P07.1, docs/FUTURE_WORK.md): areas beside a road where missions may one day dig, build
## or knock down. Nothing uses them yet, so every region's list is empty. One mark: [road, metre, side -1 or 1,
## length along the road, depth away from it, id of the place that stands on it or -1].
const MARKS: Array[Array] = [[],[],[],[],[],[],[],[],[],[]]
const FROM_EDGE: float = 4.0 # a site begins this far from the road, never on it
const MOST: float = 60.0 # metres along or deep: a phone rebuilds small sites only

static func read(marks: Array, roads: Array, places: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Array in marks:
		if m.size()<6 or int(m[0])<0 or int(m[0])>=roads.size() or not int(m[5]) in range(-1,places.size()): continue
		var length: float = clampf(float(m[3]),8.0,MOST); var limit: float = float(roads[int(m[0])].length)-length*0.5
		out.append({"id":out.size(),"road":int(m[0]),"s":clampf(float(m[1]),length*0.5,limit),"side":-1.0 if float(m[2])<0.0 else 1.0,"length":length,"depth":clampf(float(m[4]),8.0,MOST),"place":int(m[5])})
	return out
