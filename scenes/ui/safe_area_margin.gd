class_name SafeAreaMargin
extends MarginContainer
## Keeps its children inside the phone's safe area (clear of notches and rounded corners),
## plus a small margin, again whenever the window changes size.

## Space between the children and the edge of the safe area, in base resolution pixels.
@export var edge_margin_px: float = 32.0


func _ready() -> void:
	get_viewport().size_changed.connect(apply_safe_area)
	apply_safe_area()


## How far the safe area is from the left, top, right and bottom edges of the window, in
## view pixels. safe and window are in screen pixels.
static func safe_insets(safe: Rect2, window: Vector2, view: Vector2) -> Vector4:
	if window.x <= 0.0 or window.y <= 0.0:
		return Vector4.ZERO
	var to_view: Vector2 = view / window
	var near: Vector2 = safe.position.max(Vector2.ZERO) * to_view
	var far: Vector2 = (window - safe.end).max(Vector2.ZERO) * to_view
	return Vector4(near.x, near.y, far.x, far.y)


func apply_safe_area() -> void:
	var window: Vector2 = Vector2(DisplayServer.window_get_size())
	var safe: Rect2 = Rect2(Vector2.ZERO, window)
	# On desktop the safe area describes the whole screen, not the game's window.
	if OS.has_feature("mobile"):
		safe = Rect2(DisplayServer.get_display_safe_area())
	var insets: Vector4 = safe_insets(safe, window, get_viewport().get_visible_rect().size)
	_set_margin("margin_left", insets.x)
	_set_margin("margin_top", insets.y)
	_set_margin("margin_right", insets.z)
	_set_margin("margin_bottom", insets.w)


func _set_margin(margin: StringName, inset: float) -> void:
	add_theme_constant_override(margin, roundi(edge_margin_px + inset))
