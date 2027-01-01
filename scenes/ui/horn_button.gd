class_name HornButton
extends Control
## The night's fog horn button: a round plate with the horn icon. Unlike a Button it answers a
## touch from any finger, so the keeper can sound the horn while another finger aims the beam.
## It keeps every touch that starts on it, so the beam and the lamp never see that finger.
## A finger that went down elsewhere and slides over it is left alone, so it keeps aiming.
## Once spent it shows dimmed and does nothing, but still keeps its touches.

## A finger went down on the button while it was not spent.
signal pressed

@export var icon: Texture2D
## Size of the icon inside the plate, in base resolution pixels.
@export var icon_size: Vector2 = Vector2(96.0, 96.0)
@export var plate_color: Color = Color(0.07, 0.11, 0.2, 0.85)
@export var rim_color: Color = Color(1.0, 0.95, 0.84, 1.0)
@export var rim_width_px: float = 4.0
## How strongly a spent button still shows, from 0 to 1.
@export var spent_alpha: float = 0.4

var _spent: bool = false
## The fingers that went down on the button and have not lifted yet.
var _held_touches: Dictionary[int, bool] = {}
## True while a mouse press that started on the button has not been released.
var _mouse_held: bool = false


func _ready() -> void:
	# Not STOP: the engine would then keep every drag over the button, even one it leaves.
	mouse_filter = Control.MOUSE_FILTER_PASS
	_translate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_translate()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch_input(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		if _held_touches.has((event as InputEventScreenDrag).index):
			accept_event()
	elif event is InputEventMouse:
		_mouse_input(event as InputEventMouse)


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - rim_width_px * 0.5
	draw_circle(centre, radius, plate_color, true, -1.0, true)
	draw_circle(centre, radius, rim_color, false, rim_width_px, true)
	if icon != null:
		draw_texture_rect(icon, Rect2(centre - icon_size * 0.5, icon_size), false)


## Dims the button for the rest of the night once the horn has no charge left.
func set_spent(spent: bool) -> void:
	_spent = spent
	modulate.a = spent_alpha if spent else 1.0


func is_spent() -> bool:
	return _spent


## Keeps a touch that starts on the button, and its release. Others pass through.
func _touch_input(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		_held_touches[touch.index] = true
		_press()
		accept_event()
	elif _held_touches.erase(touch.index):
		accept_event()


## Where touches come from the mouse, or the mouse from touches, the touch has it. Only a
## press that starts on the button, and what follows it, is kept.
func _mouse_input(event: InputEventMouse) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_mouse_held = true
			var mouse_only: bool = (
				not Input.is_emulating_touch_from_mouse()
				and not Input.is_emulating_mouse_from_touch()
			)
			if mouse_only:
				_press()
			accept_event()
			return
		if _mouse_held:
			_mouse_held = false
			accept_event()
		return
	if _mouse_held:
		accept_event()


func _press() -> void:
	if not _spent:
		pressed.emit()


func _translate() -> void:
	tooltip_text = tr("HUD_FOG_HORN")
	accessibility_name = tr("HUD_FOG_HORN")
