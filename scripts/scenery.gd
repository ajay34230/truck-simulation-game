class_name Scenery
extends RefCounted
## What stands along each new road. A recipe is [chance per 25 m and side, nearest metres,
## farthest metres, shape]. Shapes are plain low-poly pieces from scene_kit.gd.

const LEAF := ["#2e5931","#3b6b34","#507a3c"]
const RECIPES: Dictionary = {
	"pines":[[0.9,9,30,"pine"],[0.8,14,45,"pine"],[0.25,9,20,"boulder"]],
	"meadow":[[0.35,12,40,"round"],[0.4,9,24,"bush"],[0.22,14,34,"cows"],[0.18,8,9,"fence"]],
	"cliffs":[[0.75,12,24,"slab"],[0.4,9,16,"boulder"],[0.25,16,36,"pine"]],
	"orchard":[[0.85,10,14,"fruit row"],[0.7,19,24,"fruit row"],[0.12,24,34,"farmhouse"]],
	"ruins":[[0.4,10,24,"broken wall"],[0.10,20,34,"fort"],[0.3,9,28,"boulder"],[0.2,12,30,"dead tree"]],
	"terraces":[[0.7,12,16,"terrace"],[0.25,24,40,"round"],[0.12,22,32,"farmhouse"]],
	"waterfall":[[0.16,18,30,"waterfall"],[0.5,9,26,"boulder"],[0.6,12,36,"pine"]],
	"snowline":[[0.5,10,34,"snow pine"],[0.4,9,24,"snow rock"],[0.10,16,28,"wood cabin"]],
	"quarry":[[0.5,12,26,"gravel heap"],[0.14,18,28,"crusher"],[0.4,9,24,"boulder"],[0.12,14,22,"digger"]],
	"prayer":[[0.3,9,14,"flags"],[0.12,18,28,"stupa"],[0.4,14,36,"pine"],[0.05,30,40,"monastery"]],
	"dunes":[[0.55,18,48,"dune"],[0.2,9,22,"dry bush"],[0.10,10,22,"boulder"]],
	"oasis":[[0.7,9,30,"palm"],[0.4,9,18,"bush"],[0.12,16,28,"mud house"]],
	"saltflat":[[0.3,14,40,"salt heap"],[0.12,9,14,"marker"]],
	"scrub":[[0.6,9,34,"dry bush"],[0.25,10,30,"cactus"],[0.12,16,34,"camels"]],
	"solar":[[0.85,14,22,"solar"],[0.5,30,40,"solar"]],
	"mudtown":[[0.6,11,18,"mud house"],[0.35,22,34,"mud house"],[0.15,9,11,"small shop"],[0.04,18,28,"temple"]],
	"windfarm":[[0.22,30,60,"turbine"],[0.3,9,24,"dry bush"]],
	"palmgrove":[[0.8,9,26,"palm"],[0.5,18,44,"palm"],[0.10,18,30,"hut"]],
	"highstreet":[[0.85,12,14,"shop"],[0.4,28,40,"flat block"],[0.3,8,9,"lamp"]],
	"towers":[[0.7,16,22,"tower"],[0.4,36,52,"tower"],[0.4,8,9,"lamp"]],
	"park":[[0.8,9,34,"round"],[0.5,9,24,"bush"],[0.25,9,12,"bench"],[0.35,8,9,"lamp"]],
	"building":[[0.5,16,26,"half built"],[0.2,18,30,"crane"],[0.3,10,18,"pipes"]],
	"oldtown":[[0.9,10,12,"old house"],[0.4,24,32,"old house"],[0.06,28,38,"dome"],[0.03,12,18,"temple"],[0.10,8,9,"small shop"]],
	"suburb":[[0.65,12,18,"villa"],[0.5,9,28,"round"],[0.3,8,9,"lamp"],[0.05,9,11,"small shop"],[0.05,10,14,"bus stand"]],
	"containers":[[0.75,13,22,"containers"],[0.15,24,32,"gantry"],[0.25,8,9,"lamp"]],
	"jungle":[[0.95,8,24,"jungle tree"],[0.9,16,44,"jungle tree"],[0.8,8,18,"fern"]],
	"bamboo":[[0.95,8,20,"bamboo"],[0.8,16,34,"bamboo"]],
	"logging":[[0.35,10,20,"log pile"],[0.5,10,34,"stump"],[0.4,18,42,"pine"],[0.08,18,28,"wood cabin"]],
	"swamp":[[0.6,9,34,"dead tree"],[0.7,8,22,"reeds"],[0.3,14,36,"jungle tree"]],
	"lake":[[0.5,9,36,"round"],[0.4,8,18,"reeds"],[0.10,14,20,"boat"]],
	"huts":[[0.5,11,22,"hut"],[0.6,14,40,"jungle tree"],[0.15,10,14,"campfire"]],
	"frozenlake":[[0.5,10,30,"snow pine"],[0.3,9,22,"snow rock"],[0.10,14,22,"ice hut"]],
	"icefield":[[0.6,10,34,"ice block"],[0.3,9,24,"snow rock"]],
	"skitown":[[0.55,12,20,"ski house"],[0.4,14,38,"snow pine"],[0.14,20,30,"lift"]],
	"fields":[[0.9,9,11,"crop"],[0.7,24,28,"crop"],[0.10,26,38,"farmhouse"],[0.12,12,18,"hay"]],
	"mustard":[[0.95,9,11,"mustard crop"],[0.8,24,28,"mustard crop"],[0.10,24,36,"farmhouse"]],
	"cane":[[0.95,8,10,"cane crop"],[0.8,22,26,"cane crop"]],
	"village":[[0.6,10,16,"village house"],[0.35,22,32,"village house"],[0.35,9,30,"round"],[0.06,14,18,"well"],[0.04,16,26,"temple"],[0.07,9,12,"small shop"],[0.04,10,14,"bus stand"]],
	"canal":[[0.5,9,20,"round"],[0.6,8,12,"reeds"],[0.6,24,28,"crop"]],
	"kilns":[[0.22,16,26,"kiln"],[0.5,10,18,"brick stack"],[0.08,22,30,"tall chimney"]],
	"dairyland":[[0.4,14,34,"cows"],[0.35,8,9,"fence"],[0.14,18,28,"barn"],[0.2,14,26,"hay"]],
	"fair":[[0.35,11,16,"stall"],[0.06,28,38,"big wheel"],[0.4,8,9,"lamp"],[0.3,12,30,"tent"]],
	"fishing":[[0.45,10,14,"boat"],[0.35,12,20,"fish house"],[0.4,9,26,"palm"]],
	"headland":[[0.10,20,32,"lighthouse"],[0.4,9,26,"boulder"],[0.4,9,28,"bush"],[0.03,18,28,"temple"]],
	"docks":[[0.5,13,20,"containers"],[0.14,24,30,"gantry"],[0.25,12,18,"warehouse"]],
	"refinery":[[0.45,14,24,"tank"],[0.18,20,32,"tall chimney"],[0.4,10,14,"pipes"]],
	"mesas":[[0.4,24,52,"mesa"],[0.5,9,26,"boulder"],[0.2,9,24,"dry bush"]],
	"arches":[[0.18,18,34,"arch"],[0.5,9,28,"boulder"],[0.25,26,50,"mesa"]],
	"slot":[[0.9,10,15,"slab"],[0.6,18,30,"slab"]],
	"mine":[[0.4,12,24,"gravel heap"],[0.12,18,28,"headframe"],[0.3,10,18,"rail cart"]],
	"cactus":[[0.8,9,34,"cactus"],[0.3,9,28,"boulder"]],
	"drybed":[[0.7,9,30,"boulder"],[0.35,10,30,"dead tree"],[0.3,9,24,"dry bush"]],
	"masts":[[0.16,16,30,"mast"],[0.4,9,30,"boulder"],[0.3,9,26,"dry bush"]],
	"dam":[[0.05,20,26,"dam wall"],[0.3,12,24,"pipes"],[0.5,9,30,"round"]],
	"warehouses":[[0.7,14,20,"warehouse"],[0.35,30,40,"warehouse"],[0.3,8,9,"lamp"]],
	"railyard":[[0.75,12,14,"wagons"],[0.5,20,24,"wagons"],[0.3,8,9,"lamp"]],
	"mills":[[0.5,16,24,"mill hall"],[0.25,20,30,"tall chimney"],[0.4,9,24,"round"]],
	"scrap":[[0.6,10,22,"scrap heap"],[0.12,18,26,"crane"]],
	"powerplant":[[0.12,34,50,"cooling tower"],[0.3,14,24,"tank"],[0.3,10,18,"pylon"]],
	"tea":[[0.95,9,11,"tea rows"],[0.8,24,28,"tea rows"],[0.2,14,34,"round"]],
	"banana":[[0.9,8,18,"banana"],[0.7,16,32,"banana"],[0.08,20,30,"hut"]]
}

## Puts things beside road s0..s0+25 on both sides. free(x, z, reach) tells if a spot is clear.
static func beside(kit: SceneKit, w: Node, kind: String, s0: float, rng: RandomNumberGenerator, free: Callable) -> void:
	for side: float in [-1.0,1.0]:
		for r: Array in RECIPES.get(kind,[]):
			var go: float = rng.randf(); var s: float = s0+rng.randf_range(2.0,18.0); var d: float = rng.randf_range(float(r[1]),float(r[2]))
			var tint: float = rng.randf_range(0.90,1.08); var pick: float = rng.randf()
			if go>float(r[0]): continue
			var size: float = REACH.get(r[3],3.0)
			if str(r[3])=="shop" and pick<0.3: size = 9.0 # the long row of shops
			if str(r[3])=="lamp" and w.roadside!=null and w.roadside.has_walks(): continue # they stand on the footpath, mountain_world.gd _add_walk_things
			var at: Vector3 = w._point(s,side*(w._half_at(s)+d+size)); var house: bool = str(r[3]) in HOUSES
			if house: # never two houses in each other: look for room a little further along
				var spare: int = 4
				while spare>0 and kit.taken.any(func(q: Vector3) -> bool: return Vector2(q.x-at.x,q.z-at.z).length()<(q.y+size)*0.94): spare -= 1; s += 4.0; at = w._point(s,side*(w._half_at(s)+d+size))
				if spare==0: continue
			if not free.call(s,at.x,at.z,size): continue
			if str(r[3])=="boat" and w.land.height(at.x,at.z)>14.0: continue # boats lie near the sea, not on a hill
			if house: kit.taken.append(Vector3(at.x,size,at.z))
			at.y = w.land.height(at.x,at.z)-0.15
			var p: Dictionary = w._main_pose(s)
			kit.spot(at,Vector3(p.right)*side); kit.shade = tint
			shape(kit,str(r[3]),pick,rng)
	kit.shade = 1.0

const HOUSES := ["temple","bus stand","farmhouse","shop","small shop","flat block","tower","half built","old house","villa","village house","mud house","warehouse","mill hall","wood cabin","ski house","fish house","kiln","barn"]
## Half the room a shape needs; everything else needs 3 m.
const REACH: Dictionary = {"temple":6.0,"bus stand":5.0,"farmhouse":6.0,"fort":12.0,"terrace":10.0,"waterfall":10.0,"slab":7.0,"monastery":13.0,"dune":14.0,"mud house":5.0,"solar":9.0,"turbine":4.0,"shop":6.5,"flat block":6.5,"tower":10.0,"half built":9.0,"crane":5.0,"old house":7.0,"dome":9.0,"villa":5.0,"containers":7.5,"gantry":9.0,"wood cabin":5.0,"ski house":6.0,"crop":10.0,"mustard crop":10.0,"cane crop":9.0,"tea rows":10.0,"village house":5.0,"kiln":8.0,"barn":8.0,"big wheel":11.0,"fish house":5.0,"lighthouse":5.0,"tank":7.0,"mesa":17.0,"arch":10.0,"headframe":6.0,"dam wall":20.0,"warehouse":11.0,"wagons":9.0,"mill hall":11.0,"cooling tower":15.0,"scrap heap":6.0,"crusher":7.0,"gravel heap":6.0,"fruit row":10.0,"lift":5.0,"tall chimney":3.0,"pipes":6.0,"stupa":5.0,"fence":10.0,"lamp":0.5,"flags":6.0}

static func c(text: String) -> Color: return Color(text)
static func of(list: Array, pick: float) -> Color: return Color(str(list[mini(int(pick*list.size()),list.size()-1)]))

static func house(k: SceneKit, w: float, h: float, d: float, wall: Color, top: Color, flat: bool = false) -> void:
	k.box(0,-3,0,w+0.5,3.2,d+0.5,wall.darkened(0.35)); k.box(0,0,0,w,h,d,wall)
	if flat: k.box(0,h,0,w+0.5,0.35,d+0.5,top)
	else: k.roof(0,h,0,w*1.12,h*0.42,d*1.12,top)
	k.box(-w*0.22,0,-d*0.5,1.1,2.1,0.12,top.darkened(0.3)); k.box(w*0.2,1.1,-d*0.5,1.3,1.1,0.1,c("#5b7f92"))

static func shape(k: SceneKit, what: String, pick: float, rng: RandomNumberGenerator) -> void:
	var u: float = 0.8+pick*0.6
	if what=="camels" and k.real.has("shape:camels"):
		for i in 3: k.model("shape:camels",-2.8+i*2.8,0,rng.randf_range(-1.6,1.6),rng.randf_range(-0.9,0.9)+pick*3.0,rng.randf_range(0.9,1.08))
		return
	if k.real.has("shape:"+what): k.model("shape:"+what,0,0,0,pick*0.9-0.45,1.0); return
	match what:
		"pine","snow pine": k.model("nature/"+("pine_tree_snowy" if what=="snow pine" else ("pine_tree" if pick<0.6 else "pine_tree_tall")),0,0,0,pick*6.0,u)
		"round": k.model("nature/"+("broadleaf_tree" if pick<0.5 else "broadleaf_tree_large"),0,0,0,pick*6.0,u)
		"jungle tree": k.model("nature/"+("tropical_tree" if pick<0.6 else "cecropia_tree"),0,0,0,pick*6.0,u)
		"bush": k.model("nature/bush_green",0,0,0,pick*6.0,u)
		"fern": 
			for q: float in [-1.3,0.2,1.4]: k.model("nature/fern",q,0.1,sin(q*4.0),q*2.0,1.3)
		"reeds":
			for i in 5: k.cone(rng.randf_range(-1.6,1.6),-0.1,rng.randf_range(-1.2,1.2),0.5,2.0*u,c("#7d8a48"))
		"dry bush": k.model("nature/bush_dry",0,0,0,pick*6.0,u)
		"dead tree": k.model("nature/dead_tree",0,0,0,pick*6.0,u)
		"stump": k.pole(0,-0.3,0,0.8*u,0.8,c("#8a6a45")); k.pole(0,0.5,0,0.74*u,0.03,c("#c9a878"))
		"palm": k.model("nature/"+("palm_tree" if pick<0.4 else "coconut_palm"),0,0,0,pick*6.0,u)
		"banana": 
			for q: float in [-1.6,1.8]: k.model("nature/banana_plant",q,0,q*0.5,pick*6.0+q,u)
		"bamboo": 
			for q: float in [-1.7,0.0,1.6]: k.model("nature/bamboo",q,0,sin(q*3.0),pick*6.0+q,u*1.15)
		"cactus": k.model("nature/cactus",0,0,0,pick*6.0,u)
		"boulder": k.model("nature/rock_large",0,-0.5,0,pick*6.0,u*0.8)
		"snow rock","ice block":
			var rock: Color = {"snow rock":c("#dfe8ea"),"ice block":c("#b7dbe8")}[what]
			k.lean(3 if what!="ice block" else 0,0,-0.6,0,Vector3(2.6*u,2.0*u,2.2*u),rock,Basis(Vector3.UP,pick*3.0)*Basis(Vector3.RIGHT,0.3)); k.ball(1.6,-0.4,0.6,1.4*u,1.1*u,1.3*u,rock.darkened(0.08))
		"slab":
			for i in 3: k.lean(0,(i-1)*4.5,-3.0,rng.randf_range(-1.0,1.5),Vector3(5.2,rng.randf_range(9.0,17.0)*u,5.0),(c("#7d7466") if RealModels.region!=7 else c("#9c5a3c")).darkened(i*0.05),Basis(Vector3.UP,rng.randf_range(-0.3,0.3))*Basis(Vector3.RIGHT,0.08))
		"mesa": k.pole(0,-6,0,30*u,16*u,c("#a5603f")); k.pole(0,-6+16*u,0,28*u,3.0,c("#b8724c")); k.cone(0,-9,0,46*u,14,c("#99583b"))
		"arch": k.box(-6,-3,0,4.5,13,4.5,c("#a9623f")); k.box(6,-3,0,4.0,12,4.0,c("#a05b3b")); k.box(0,8.4,0,17,3.4,4.2,c("#b46b45"))
		"dune": k.mound(0,-7.5,0,38*u,13,23*u,c("#d6b679"),true); k.mound(10,-5.6,5,24*u,8.6,17,c("#cfae70"),true)
		"gravel heap","salt heap":
			var heap: Color = c("#9a9184") if what=="gravel heap" else c("#eef0ec")
			if k.ground!=null: k.mound(0,-1.0,0,11*u,3.6*u,9*u,heap.darkened(0.08)); k.mound(5.0,-0.9,1.5,7*u,2.6*u,6*u,heap.darkened(0.14)); return
			k.cone(0,-0.6,0,9*u,4.4*u,heap); k.cone(4.5,-0.6,1.5,6*u,3.0*u,heap.darkened(0.06))
		"waterfall": k.model("nature/waterfall")
		"terrace":
			for i in 4: k.box(0,-3+i*1.1,-6+i*4,19,3.4,4.2,[c("#7fa04a"),c("#94ad55"),c("#6f9443"),c("#a0a758")][i])
		"broken wall": k.box(-2.4,-0.6,0,3.0,2.8*u,0.9,c("#a89a80")); k.box(0.6,-0.6,0,2.4,1.5,0.9,c("#9c8e75")); k.box(3.0,-0.6,0.2,1.6,0.9,1.1,c("#a89a80"))
		"fort":
			for q: float in [-9.0,9.0]: k.pole(q,-4,0,6,14,c("#b3a07e")); k.pole(q,10,0,7,1.2,c("#a3906f"))
			k.box(0,-4,1,14,10,2.2,c("#bda988")); k.box(0,0,-0.2,4,4.6,0.5,c("#54432f"))
		"flags":
			for q: float in [-5.5,0.0,5.5]: k.pole(q,-0.3,0,0.14,5.0,c("#7b6248"))
			for i in 10: k.box(-5.0+i*1.1,4.0-0.5*absf(sin(i*0.57)),0,0.7,0.6,0.05,of(["#2d6fb3","#f1efe6","#c43c33","#3b9150","#e6b93b"],float(i%5)/5.0+0.01))
		"stupa": k.box(0,-1.5,0,7,3.0,7,c("#e9e4d6")); k.ball(0,0.6,0,6,5.0,6,c("#f3efe4")); k.box(0,5.2,0,1.6,1.4,1.6,c("#d9b04a")); k.cone(0,6.6,0,1.4,3.4,c("#d9a93c"))
		"monastery": k.box(0,-5,3,24,11,10,c("#efe7d8")); k.box(0,6,3,25,1.2,11,c("#8a3b2c")); k.box(0,6.8,4,14,5,8,c("#efe7d8")); k.box(0,11.8,4,15,1.1,9,c("#8a3b2c")); k.roof(0,12.9,4,8,2.6,8,c("#d9b04a"))
		"farmhouse": k.model("buildings/"+("small_farmhouse" if pick<0.5 else "small_farmhouse_blue")); k.model("nature/broadleaf_tree",6.0,0,2.0,pick*5.0,0.8)
		"temple": k.model("buildings/"+("hindu_temple_striped" if pick<0.5 else "hindu_temple_white"))
		"village house": k.model("buildings/"+["mud_house","house_flat_roof","small_farmhouse","small_farmhouse_blue","mud_house","small_farmhouse","indian_village_house","indian_house"][mini(7,int(pick*8.0))])
		"old house": k.model("buildings/"+["houses_stacked","row_houses","house_roof_terrace"][mini(2,int(pick*3.0))])
		"mud house": k.model("buildings/"+("mud_house" if pick<0.75 else "indian_village_house"))
		"small shop": k.model(["roadside/indian_tea_stall","buildings/indian_grocery_shop","roadside/indian_food_cart","roadside/market_stall"][mini(3,int(pick*4.0))])
		"bus stand": k.model("roadside/indian_bus_stand")
		"hut": k.pole(0,-0.6,0,4.6,2.4,c("#a1814f")); k.cone(0,1.7,0,6.4,3.2,c("#b79a55")); k.box(0,0,-2.3,1.0,1.7,0.2,c("#4a3623"))
		"wood cabin","ski house":
			var snowy: bool = what=="ski house"
			house(k,8.5,3.4,7,c("#8a5f3c") if pick<0.5 else c("#6f4c33"),c("#eef4f6") if snowy else c("#5a4634")); k.box(2.6,3.2,1,0.9,3.0,0.9,c("#77706a"))
		"ice hut": k.ball(0,-1.6,0,5.2,4.2,5.2,c("#e6f0f3")); k.box(0,-0.3,-2.6,1.6,1.6,1.8,c("#d5e4ea"))
		"villa": k.model("buildings/"+("house_roof_terrace" if pick<0.6 else "house_flat_roof"))
		"shop" when pick<0.3: k.model("buildings/indian_shop_row") # the others stay plain, a street of these is too much for a phone
		"shop":
			var h2: float = 4.2+floorf(pick*3.0)*3.0
			house(k,11,h2,10,of(["#d9c9ad","#c6d3d8","#e0b99a","#cfcbbf"],pick),c("#6d6f72"),true)
			if k.real.has("shape:shop front") and h2>5.0: k.model("shape:shop front",0,4.2) # flats above the shop
			k.box(0,2.7,-5.6,10.6,0.25,1.6,of(["#c4463a","#2f7fa8","#d99a2b","#3f8f5a"],pick)); var tall: float = 1.48 if h2>5.0 else 1.05 # a one-storey shop has a smaller board, under its roof
			k.box(0,3.0,-5.1,tall*4.0+0.1,tall+0.04,0.2,c("#4a4d4f"))
			var shops: Array[String] = OwnPicture.named("shop_") # four kinds in one part of the city, so that few batches are drawn
			if not shops.is_empty(): k.picture(shops[posmod((floori(k.origin.x/220.0)+floori(k.origin.z/220.0))*4+k.shops%4,shops.size())],0,3.02+tall*0.5,-5.22,tall*4.0,tall); k.shops += 1
			var sheets: Array[String] = OwnPicture.near("poster_",2)
			if pick>0.7 and not sheets.is_empty(): k.picture(sheets[rng.randi()%sheets.size()],4.7,1.35,-5.03,1.0,1.5)
		"flat block": k.model("buildings/"+("flats_cream" if pick<0.5 else "flats_teal"))
		"tower":
			var h4: float = 24.0+pick*34.0
			k.box(0,-3,0,14,h4+3,14,of(["#6f8796","#8b9599","#5f7384","#9aa7ab"],pick))
			for i in int(h4/5.0): k.box(0,2.5+i*5.0,-7.05,12.4,2.0,0.12,c("#a9c8d6"))
			k.box(0,h4,0,6,2.6,6,c("#585f64"))
		"lamp": k.model("roadside/street_lamp",0,0,0,PI*0.5)
		"bench": k.box(0,0.4,0,1.9,0.12,0.6,c("#7d5a3a")); k.box(0,0.5,0.3,1.9,0.6,0.1,c("#7d5a3a")); k.box(-0.7,-0.2,0,0.12,0.6,0.5,c("#4c4f50")); k.box(0.7,-0.2,0,0.12,0.6,0.5,c("#4c4f50"))
		"half built":
			for i in 3+int(pick*3.0): k.box(0,3.2+i*3.4,0,14,0.4,12,c("#b3aea3"))
			for q: Vector2 in [Vector2(-6,-5),Vector2(6,-5),Vector2(-6,5),Vector2(6,5),Vector2(0,-5),Vector2(0,5)]: k.box(q.x,-3,q.y,0.6,7.0+(2+int(pick*3.0))*3.4,0.6,c("#a49e92"))
			k.box(-8,-0.5,-8,18,2.2,0.15,c("#d9a93c"))
		"crane": k.box(0,-1,0,1.4,30,1.4,c("#d9a02c")); k.box(6,28,0,26,1.2,1.2,c("#d9a02c")); k.box(-6,26.4,0,3,2.2,2.0,c("#6d6f70")); k.box(14,16,0,0.12,12,0.12,c("#33383a"))
		"gantry":
			for q: float in [-7.5,7.5]: k.box(q,-1,-4,0.9,13,0.9,c("#c9502f")); k.box(q,-1,4,0.9,13,0.9,c("#c9502f"))
			k.box(0,12,-4,18,1.2,1.0,c("#c9502f")); k.box(0,12,4,18,1.2,1.0,c("#c9502f")); k.box(2,11,0,2.4,1.8,9,c("#54595c"))
		"containers":
			for i in 2:
				for j in 1+int(rng.randf()*2.9): k.box(-3.4+i*6.6,j*2.6-0.2,rng.randf_range(-0.3,0.3),6.1,2.55,2.45,of(["#b5432f","#2f6f9a","#3e8a5c","#d39a2f","#8a8f92"],rng.randf()))
			k.box(0,-0.2,3.2,12.2,2.55,2.45,of(["#5a6f8c","#a8552e","#6d7b45"],pick))
		"pipes":
			for i in 3: k.log(0,0.5,-1.2+i*1.2,1.0,11,c("#8f9698"))
		"tank":
			k.pole(0,-1.5,0,12*u,9.5,c("#e3e1d8")); k.pole(0,8,0,12.3*u,0.4,c("#b9b8b0")); k.box(6.2*u,-0.5,0,0.3,8.8,0.8,c("#7d8385"))
		"tall chimney": k.pole(0,-2,0,3.0,26*u,c("#a55a44")); k.pole(0,24*u-1.5,0,3.3,1.4,c("#e9e4da"))
		"cooling tower": k.pole(0,-3,0,24,14,c("#c9c7bf")); k.pole(0,10,0,20,12,c("#d3d1c9")); k.pole(0,21,0,21.5,3,c("#bfbdb5"))
		"warehouse","mill hall":
			var wall: Color = of(["#8fa0a8","#b9ab8c","#7f9a86","#a88f7a"],pick)
			k.box(0,-3,0,20,9,14,wall)
			if what=="warehouse": k.roof(0,6,0,20.6,2.4,14.6,wall.darkened(0.3))
			else: for i in 4: k.lean(4,-7.5+i*5,6,0,Vector3(5,2.6,14.2),c("#8c5a46"),Basis.IDENTITY)
			for i in 3: k.box(-6.2+i*6.2,-0.2,-7.05,3.6,3.8,0.14,c("#54606a"))
		"wagons":
			for i in 2: k.box(-5.2+i*10.2,0.9,0,9.4,2.9,2.7,of(["#8d4a35","#4b6a57","#5a6570","#a8782f"],rng.randf())); k.box(-5.2+i*10.2,0.2,0,9.6,0.7,2.2,c("#33383a")); k.box(-5.2+i*10.2,-0.3,-0.75,10.4,0.5,0.16,c("#7b7f80")); k.box(-5.2+i*10.2,-0.3,0.75,10.4,0.5,0.16,c("#7b7f80"))
		"scrap heap":
			for i in 9: k.box(rng.randf_range(-4,4),rng.randf_range(-0.4,2.0),rng.randf_range(-3,3),rng.randf_range(1,3),rng.randf_range(0.6,1.5),rng.randf_range(1,2.4),of(["#8d5a3a","#6d7376","#a8482f","#54646e","#b08a3c"],rng.randf()),rng.randf()*3.0)
		"brick stack": k.box(0,-0.2,0,4.6,1.7,2.0,c("#b0583c")); k.box(1.0,1.5,0,2.4,0.6,1.8,c("#a5503a"))
		"kiln":
			k.box(0,-1,0,15,4.4,8,c("#a86246")); k.pole(0,3.4,0,2.4,15,c("#97543b"))
			for i in 4: k.box(-5.4+i*3.6,0,-4.1,1.6,1.9,0.3,c("#3a2a22"))
		"crusher": k.box(-3,-1,0,4,6.5,4,c("#c99a34")); k.lean(0,3,2.2,0,Vector3(10,0.8,1.4),c("#6d7274"),Basis(Vector3.BACK,-0.45)); k.cone(7.5,-0.6,0,6,3.2,c("#9a9184"))
		"digger": k.box(0,-0.1,0,3.6,0.9,2.6,c("#3a3d3f")); k.box(0,0.8,0,2.8,1.8,2.3,c("#d9a02c")); k.lean(0,2.8,1.8,0,Vector3(3.6,0.45,0.5),c("#d9a02c"),Basis(Vector3.BACK,0.5)); k.box(4.4,0.6,0,0.9,1.1,1.1,c("#54595c"))
		"headframe":
			for q: float in [-3.0,3.0]: k.lean(0,q*0.7,-1,0,Vector3(0.6,15,0.6),c("#6d5a45"),Basis(Vector3.BACK,q*0.045)); 
			k.box(0,12.5,0,4.4,0.8,2.4,c("#54483a")); k.log(0,13.6,0,3.0,0.5,c("#33383a"),true); k.box(6,-1,1,6,4.8,6,c("#8a765c"))
		"rail cart":
			for q: float in [-1.8,1.6]: k.box(q,0.3,0,2.4,1.1,1.5,c("#6d5a4a")); k.ball(q,0.9,0,2.0,1.1,1.3,c("#8f8574"))
		"mast","pylon":
			var tall: float = 26.0 if what=="mast" else 17.0
			k.box(0,-1,0,0.9,tall,0.9,c("#c9cdd0") if what=="pylon" else c("#c4463a"))
			k.box(0,tall*0.72,0,7.5 if what=="pylon" else 3.0,0.4,0.4,c("#c9cdd0")); k.box(0,tall*0.86,0,5.0 if what=="pylon" else 2.0,0.4,0.4,c("#c9cdd0"))
		"turbine":
			k.pole(0,-2,0,2.2,34,c("#eef0f0")); k.box(0,31.4,-1,1.8,1.8,4.0,c("#dfe3e4"))
			for i in 3: k.lean(0,sin(i*2.094+pick*2.0)*8.2,32.2-7.8+cos(i*2.094+pick*2.0)*8.2,-3.2,Vector3(1.1,15.6,0.25),c("#f3f5f5"),Basis(Vector3.BACK,-(i*2.094+pick*2.0)))
		"solar":
			for i in 2:
				k.lean(0,0,0.9,-3.5+i*7,Vector3(17,0.14,3.6),c("#27406e"),Basis(Vector3.RIGHT,-0.5))
				for q: float in [-7.0,0.0,7.0]: k.pole(q,-0.4,-3.5+i*7,0.2,1.7,c("#a4a8aa"))
				for q in 9: k.lean(0,-8.0+q*2.0,1.02,-3.5+i*7,Vector3(0.07,0.05,3.6),c("#c3c9cc"),Basis(Vector3.RIGHT,-0.5)) # frames between the panels
		"marker": k.pole(0,-0.3,0,0.2,3.0,c("#c4463a"))
		"lighthouse": k.pole(0,-2,0,5.4,9,c("#f1eee6")); k.pole(0,7,0,4.6,6,c("#c4463a")); k.pole(0,13,0,4.0,5,c("#f1eee6")); k.pole(0,18,0,3.0,2.4,c("#f4dc8a")); k.cone(0,20.4,0,4.0,2.0,c("#8a3b2c"))
		"boat": k.lean(3,0,-0.5,0,Vector3(6.4,1.7,2.1),of(["#2f6f9a","#c4463a","#d9a93c"],pick),Basis.IDENTITY); k.box(0.4,0.8,0,1.8,1.2,1.2,c("#efe9dc")); k.pole(-1.2,0.6,0,0.12,3.6,c("#6d5238"))
		"fish house":
			house(k,6.5,2.6,5.5,of(["#6fa3b5","#d9c27a","#c97f6a"],pick),c("#5a4a3c"))
			for i in 3: k.box(-2+i*1.4,0,-4.4,1.0,0.7,0.8,c("#a98656"))
		"barn": house(k,13,4.6,9,c("#a5402f"),c("#5b5f62")); k.pole(9,-1,1,3.4,9,c("#cfd3d4")); k.ball(9,7,1,3.4,2.4,3.4,c("#b3b8ba"))
		"cows","camels":
			for i in 3:
				var q := Vector2(-2.6+i*2.6,rng.randf_range(-1.2,1.2)); var hide: Color = of(["#6b4a33","#efeae0","#2f2b28"],rng.randf()) if what=="cows" else c("#c49a62")
				var up: float = 0.75 if what=="cows" else 1.35
				k.box(q.x,up,q.y,1.7,0.85,0.7,hide); k.box(q.x+1.05,up+0.45,q.y,0.6,0.5,0.45,hide.lightened(0.05))
				for l: Vector2 in [Vector2(-0.6,-0.2),Vector2(0.6,-0.2),Vector2(-0.6,0.2),Vector2(0.6,0.2)]: k.box(q.x+l.x,-0.1,q.y+l.y,0.16,up+0.1,0.16,hide.darkened(0.2))
				if what=="camels": k.ball(q.x,up+0.6,q.y,0.9,0.8,0.6,hide)
		"hay": 
			for i in 3: k.model("cargo/round_hay_bale",-1.9+i*1.9,0,0,PI*0.5)
		"fence": 
			for i in 7: k.box(-9+i*3,-0.3,0,0.14,1.4,0.14,c("#8a7050"))
			k.box(0,0.85,0,18.2,0.1,0.08,c("#9a7f5c")); k.box(0,0.45,0,18.2,0.1,0.08,c("#9a7f5c"))
		"crop","mustard crop","cane crop","tea rows":
			var row: Color = {"crop":c("#8aa04a"),"mustard crop":c("#d9b928"),"cane crop":c("#7f9f45"),"tea rows":c("#3b7a37")}[what]
			var tall2: float = {"crop":0.7,"mustard crop":0.9,"cane crop":2.6,"tea rows":0.85}[what]
			for i in 6: k.box(0,-0.3,-7.5+i*3.0,19,tall2+0.3,1.5 if what!="tea rows" else 2.0,row.darkened(0.05*(i%2)))
		"fruit row":
			for i in 4: k.pole(-7.5+i*5,-0.3,0,0.3,1.8,c("#5a432c")); k.ball(-7.5+i*5,1.1,0,3.2,2.7,3.2,c("#4c8038")); k.ball(-7.0+i*5,1.7,-1.3,0.5,0.5,0.5,c("#c8382e")); k.ball(-8.3+i*5,2.2,-1.1,0.45,0.45,0.45,c("#c8382e"))
		"well": k.model("roadside/village_well_windlass")
		"stall": k.model("roadside/market_stall")
		"tent": k.roof(0,-0.2,0,5.0,3.2,6.0,of(["#c4463a","#e3dcc8","#2f7fa8"],pick))
		"campfire":
			for i in 3: k.log(0,0.15,-0.4+i*0.4,0.2,1.4,c("#4a3623")); k.cone(0,0.1,0,0.8,1.0,c("#e88a2c"))
		"big wheel":
			for i in 12: k.lean(0,sin(i*0.5236)*8.5,11.0-2.2+cos(i*0.5236)*8.5,0,Vector3(4.6,0.3,0.4),c("#d9a93c"),Basis(Vector3.BACK,-i*0.5236)); k.box(sin(i*0.5236)*8.5,8.0+cos(i*0.5236)*8.5,0.8,1.3,1.2,1.3,of(["#c4463a","#2f7fa8","#3f8f5a","#e6b93b"],float(i%4)/4.0+0.01))
			for q: float in [-3.4,3.4]: k.lean(0,q*0.5,-1.5,1.4,Vector3(0.5,12.5,0.5),c("#6d7376"),Basis(Vector3.BACK,q*0.08))
		"dome":
			k.box(0,-3,0,14,8.5,14,c("#e6dcc6")); k.ball(0,2.6,0,11,10,11,c("#dfe6e2")); k.cone(0,12.2,0,0.8,2.6,c("#d9b04a"))
			for q: float in [-8.0,8.0]: k.pole(q,-2,-6,1.6,16,c("#e6dcc6")); k.cone(q,14,-6,2.2,2.4,c("#dfe6e2"))
		"lift": k.box(0,-1,0,0.8,11,0.8,c("#8f9698")); k.box(0,9.6,0,0.6,0.5,5.0,c("#8f9698")); k.box(0,6.8,-2.2,1.6,1.4,1.2,c("#c4463a")); k.box(0,8.2,-2.2,0.1,1.4,0.1,c("#33383a"))
		"log pile":
			for i in 3:
				for j in 4-i: k.log(0,0.4+i*0.75,-1.4+j*0.9+i*0.45,0.85,6.5,c("#8a6540").darkened(0.05*(j%2)))
		"dam wall":
			k.box(0,-14,4,40,18,5,c("#b9b6ac"))
			for i in 5: k.box(-14+i*7,-10,1.2,3.4,12,1.0,c("#a3a096"))
