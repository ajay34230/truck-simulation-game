class_name TestTools
extends RefCounted
## Things only the tester's build has: unlimited test money and pretend adverts.
## One switch decides, and it can't be turned on by a player: a build exported for release never
## has them, and PUBLIC = true takes them out of a debug build that is handed to the public.
const PUBLIC: bool = false
const FLAG_PATH: String = "user://test_tools.cfg"
const MONEY: int = 50000000

static var pretend_public: bool = false # tests only: behave like a public build

static var packed: bool = OS.has_feature("template") # an exported app, not the editor or the tests

static func on() -> bool: return OS.is_debug_build() and not PUBLIC and not pretend_public

## The tester's choice from last time; a fresh test app starts with the money on. Never in a public build.
static func money_wanted() -> bool:
	if not on(): return false
	if not FileAccess.file_exists(FLAG_PATH): return packed
	var f := ConfigFile.new()
	return f.load(FLAG_PATH)==OK and f.get_value("test","money",false)==true

static func want_money(yes: bool) -> void:
	if not on(): return
	var f := ConfigFile.new(); f.set_value("test","money",yes); f.save(FLAG_PATH)
