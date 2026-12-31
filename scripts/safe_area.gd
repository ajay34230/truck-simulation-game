extends RefCounted
class_name MobileSafeArea
## Translate mobile display insets into the project's stretched canvas coordinates.
## Screens join a group, so the insets can be applied again when the phone is
## flipped: the camera cutout then moves to the other side but the window keeps
## its size, so no resize signal arrives.
const GROUP: StringName = &"safe_area_screens"
## Tests put [safe Rect2i, display Vector2i] here to stand in for a phone.
static var fake: Array = []
static var _seen: Array = []

static func _read() -> Array:
	if not fake.is_empty(): return fake
	if not OS.has_feature("mobile"): return []
	return [DisplayServer.get_display_safe_area(),DisplayServer.screen_get_size()]

static func apply(control: Control) -> void:
	if not control.is_in_group(GROUP): control.add_to_group(GROUP)
	_place(control,_read())

static func _place(control: Control, insets: Array) -> void:
	if insets.is_empty(): return
	var safe: Rect2i = insets[0]
	var display_size: Vector2i = insets[1]
	if safe.size.x <= 0 or safe.size.y <= 0 or display_size.x <= 0 or display_size.y <= 0: return
	var visible_size: Vector2 = control.get_viewport().get_visible_rect().size
	var factor: Vector2 = visible_size/Vector2(display_size)
	control.offset_left = maxf(0.0,float(safe.position.x)*factor.x)
	control.offset_top = maxf(0.0,float(safe.position.y)*factor.y)
	control.offset_right = -maxf(0.0,float(display_size.x-safe.end.x)*factor.x)
	control.offset_bottom = -maxf(0.0,float(display_size.y-safe.end.y)*factor.y)

## Call now and then. True when the insets changed, which means the phone turned.
static func refresh(tree: SceneTree) -> bool:
	var now: Array = _read()
	if now.is_empty() or now == _seen: return false
	var first: bool = _seen.is_empty()
	_seen = now.duplicate()
	for node: Node in tree.get_nodes_in_group(GROUP):
		if node is Control and node.is_inside_tree(): _place(node,now)
	return not first
