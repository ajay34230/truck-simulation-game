class_name ExtraCoins
extends RefCounted
## Coins from outside the driving: a watched advert, later also a bought pack. This is only the
## place where a real provider can be joined later. There is no advert program, no shop, no
## network and no payment in the game. The pretend provider exists only in the tester's build,
## so players see none of these buttons.
const Tools = preload("res://scripts/test_tools.gd")
const PRETEND_SECONDS: float = 3.0
const AFTER_DELIVERY: float = 0.5 # share of the pay, once for each delivery
const IN_GARAGE: int = 250 # once after every delivery
const PACKS: Array[Dictionary] = [{"id":"coins_small","name":"Small coin pack","coins":5000},{"id":"coins_big","name":"Big coin pack","coins":20000}]
## Later real-money items, asked for by the owner and hidden until a real shop exists.
const LATER: Array[String] = ["remove_ads","paint_set"]

## A real provider sets this: an object with ready() -> bool and show(place, done: Callable).
static var provider: Object = null

static func available() -> bool: return Tools.on() or (provider!=null and provider.has_method("ready") and provider.call("ready"))

## What one advert is worth: "delivery", "garage" or "fuel" (0 = help comes free instead of coins).
static func worth(place: String, pay: int = 0) -> int:
	match place:
		"delivery": return roundi(float(pay)*AFTER_DELIVERY/5.0)*5
		"garage": return IN_GARAGE
	return 0

static func pack(id: String) -> int:
	for p: Dictionary in PACKS:
		if p.id==id: return int(p.coins)
	return 0
