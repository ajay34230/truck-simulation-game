class_name ServiceOrders
extends RefCounted
## What a service centre does to a truck, what it costs, and doing it once. Prices, upgrades and
## looks are those of economy.gd, so the menu garage and the service centres always agree.
## order = {"body":bool, "parts":[wear keys], "levels":[upgrade names], "color":"#hex", "looks":{part:id}}
## state = {"damage", "wear", "free"}: the truck as it stands here. free = free driving, where
## repairs cost nothing and change nothing in the garage; upgrades and looks are bought for real.
const Parts = preload("res://scripts/part_service.gd")

const MUD: float = 0.05 # less dirt than this is not worth a wash
static func wash_price(truck: int, state: Dictionary) -> int: return 0 if bool(state.get("free",false)) or float(state.get("dirt",0.0)) <= MUD else int([15,25,40][Fleet.frame(truck)])

static func empty() -> Dictionary: return {"wash":false,"body":false,"parts":[],"levels":[],"color":"","looks":{}}

## Everything that is not as new.
static func repair_all(state: Dictionary) -> Dictionary:
	var out: Dictionary = empty(); out.body = float(state.damage) > 0.01; out.wash = float(state.get("dirt",0.0)) > MUD
	for key: String in state.wear: if float(state.wear[key]) > 0.01: out.parts.append(key)
	return out

static func is_empty(order: Dictionary) -> bool:
	return not bool(order.get("wash",false)) and not bool(order.body) and order.parts.is_empty() and order.levels.is_empty() and str(order.color).is_empty() and order.looks.is_empty()

static func body_price(truck: int, state: Dictionary) -> int:
	if bool(state.get("free",false)) or float(state.damage) <= 0.01: return 0
	return maxi(10,ceili(Fleet.care_value(truck)*0.28*clampf(float(state.damage),0.0,100.0)/100.0))

static func part_price(truck: int, state: Dictionary, key: String) -> int:
	return 0 if bool(state.get("free",false)) else Parts.price(float(state.wear.get(key,0.0)),Fleet.care_value(truck))

## [name for the player, price, kind, new level for an upgrade] of every piece of work in the order.
static func lines(economy: MountainEconomy, truck: int, order: Dictionary, state: Dictionary) -> Array:
	var out: Array = []
	if bool(order.get("wash",false)) and float(state.get("dirt",0.0)) > MUD: out.append(["Wash",wash_price(truck,state),"wash"])
	if bool(order.body) and float(state.damage) > 0.01: out.append(["Body repair",body_price(truck,state),"weld"])
	for key: String in order.parts:
		if float(state.wear.get(key,0.0)) > 0.01: out.append([Parts.part_name(key),part_price(truck,state,key),"wheel" if key == "tyres" else "tool"])
	for c: String in order.levels:
		if MountainEconomy.COMPONENTS.has(c) and economy.component_level(truck,c) < MountainEconomy.MAX_LEVEL: out.append([str(MountainEconomy.COMPONENT_NAMES[c]),economy.component_price(truck,c),"wheel" if c == "tyres" else "tool",economy.component_level(truck,c)+1])
	for part: String in order.looks:
		var id: String = str(order.looks[part]); var price: int = Fleet.extra_price(part,id)
		if price >= 0 and economy.extra(truck,part) != id: out.append([Fleet.extra_name(part,id),0 if economy.has_extra(part,id,truck) else price,"paint" if part in ["stripe","art","finish"] else "tool"])
	if not str(order.color).is_empty() and str(order.color) != str(economy.truck_colors[truck]): out.append(["Paint",0,"paint"])
	return out

static func price(economy: MountainEconomy, truck: int, order: Dictionary, state: Dictionary) -> int:
	return lines(economy,truck,order,state).reduce(func(sum: int, l: Array) -> int: return sum+int(l[1]),0)

## Does the whole order or nothing. The coins, the repairs and the stamp go into one save, so
## closing the game in the middle can neither take the money twice nor lose the work.
## trip = id of the trip, count = how many orders that trip has had, this one included.
static func run(economy: MountainEconomy, truck: int, order: Dictionary, state: Dictionary, trip: String, count: int) -> Dictionary:
	var cost: int = price(economy,truck,order,state)
	if not economy.owned[truck] or cost > economy.coins or lines(economy,truck,order,state).is_empty(): return {}
	var free: bool = bool(state.get("free",false)); var damage: float = float(state.damage); var wear: Dictionary = state.wear.duplicate()
	economy.hold_saves = true
	var repairs: int = 0; var paid: int = 0; var wash: bool = bool(order.get("wash",false)) and float(state.get("dirt",0.0)) > MUD
	if wash: paid += wash_price(truck,state)
	if bool(order.body) and damage > 0.01: paid += body_price(truck,state); damage = 0.0; repairs += 1
	for key: String in order.parts:
		if float(wear.get(key,0.0)) > 0.01: paid += part_price(truck,state,key); wear[key] = 0.0; repairs += 1
	economy._spend(paid)
	if not free:
		economy.truck_damage[truck] = damage; economy.truck_wear[truck] = wear.duplicate()
		if wash: economy.truck_dirt[truck] = 0.0
		economy.stats["total_repairs"] = int(economy.stats.get("total_repairs",0))+repairs
	for c: String in order.levels: economy.upgrade_component(truck,c)
	for part: String in order.looks: economy.fit_extra(truck,part,str(order.looks[part]))
	if not str(order.color).is_empty(): economy.set_color(truck,str(order.color))
	if not free: economy.service_stamps[truck] = {"trip":trip,"count":count}
	economy.hold_saves = false
	economy.save_progress()
	return {"paid":cost,"damage":damage,"wear":wear}

## A trip saved before its last order was written comes back with the old dents and worn parts.
## The garage knows better: {"damage","wear"} to use, or {} when the trip is up to date.
static func missed(economy: MountainEconomy, truck: int, trip: String, count: int) -> Dictionary:
	var stamp: Dictionary = economy.service_stamps[truck]
	if str(stamp.get("trip","")) != trip or trip.is_empty() or int(stamp.get("count",0)) <= count: return {}
	return {"damage":float(economy.truck_damage[truck]),"wear":economy.truck_wear[truck].duplicate(),"count":int(stamp.count)}
