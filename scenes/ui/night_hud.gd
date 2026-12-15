class_name NightHud
extends CanvasLayer
## The night screen's overlay: the oil gauge at the top left and this night's coins at the top
## right, inside the safe area. No control here takes input, so every touch reaches the lighthouse.

## Space between the HUD and the edge of the safe area, in base resolution pixels.
const EDGE_MARGIN_PX: float = 32.0

@onready var _safe_area: MarginContainer = $Root/SafeArea
@onready var _amount: Label = $Root/SafeArea/Coins/Amount
@onready var _oil: OilGauge = $Root/SafeArea/Oil


func _ready() -> void:
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()
	_oil.setup(GameState.balance)
	_oil.set_oil(GameState.oil)
	GameState.oil_changed.connect(_oil.set_oil)


func set_coins(coins: int) -> void:
	_amount.text = str(coins)


## How far the safe area is from the left, top, right and bottom edges of the window, in
## view pixels. safe and window are in screen pixels.
static func safe_insets(safe: Rect2, window: Vector2, view: Vector2) -> Vector4:
	if window.x <= 0.0 or window.y <= 0.0:
		return Vector4.ZERO
	var to_view: Vector2 = view / window
	var near: Vector2 = safe.position.max(Vector2.ZERO) * to_view
	var far: Vector2 = (window - safe.end).max(Vector2.ZERO) * to_view
	return Vector4(near.x, near.y, far.x, far.y)


func _apply_safe_area() -> void:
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
	_safe_area.add_theme_constant_override(margin, roundi(EDGE_MARGIN_PX + inset))
