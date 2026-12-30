extends RefCounted
class_name MobileSafeArea
## Translate mobile display insets into the project's stretched canvas coordinates.
static func apply(control: Control) -> void:
	if not OS.has_feature("mobile"): return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var display_size: Vector2i = DisplayServer.screen_get_size()
	if safe.size.x <= 0 or safe.size.y <= 0 or display_size.x <= 0 or display_size.y <= 0: return
	var visible_size: Vector2 = control.get_viewport().get_visible_rect().size
	var factor: Vector2 = visible_size/Vector2(display_size)
	control.offset_left = maxf(0.0,float(safe.position.x)*factor.x)
	control.offset_top = maxf(0.0,float(safe.position.y)*factor.y)
	control.offset_right = -maxf(0.0,float(display_size.x-safe.end.x)*factor.x)
	control.offset_bottom = -maxf(0.0,float(display_size.y-safe.end.y)*factor.y)
