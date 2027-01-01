class_name Lighthouse
extends Node2D
## The lighthouse and its lamp. This node's origin is the lamp. Turns touches into
## beam aiming and lamp switching.

signal lamp_toggled(is_on: bool)
## The tank ran dry and put the lamp out. Once per night.
signal lamp_locked_off

## No finger holds this role.
const NO_FINGER: int = -1

var _balance: Balance
var _lamp_on: bool = true
var _locked_off: bool = false
## Touch index of the finger aiming the beam, and of the one that went down on the lamp. The
## mouse emulates finger 0.
var _aim_finger: int = NO_FINGER
var _lamp_finger: int = NO_FINGER
## True while the lamp finger could still be a lamp tap.
var _lamp_can_tap: bool = false
## True while no finger went down to aim after the lamp finger did.
var _lamp_is_latest: bool = false
var _press_start: Vector2 = Vector2.ZERO
var _press_start_ms: int = 0

var _view: LighthouseView
## The night's camera, which turns touches into sea points. Without one, as in tests of the
## lighthouse alone, the canvas transform does.
var _camera: NightCamera

@onready var _beam: Beam = $Beam
## The island's outline, which the 3D island is built on. Not drawn itself.
@onready var _island: Polygon2D = $Island


func _unhandled_input(event: InputEvent) -> void:
	if _balance == null:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventKey and event.keycode == KEY_SPACE:
		if event.pressed and not event.echo:
			set_lamp_on(not _lamp_on)


## Prepares the lamp for a new night: on, unlocked, with the beam at its start angle.
## Without a projection nothing is drawn.
func setup(b: Balance, projection: SeaProjection = null) -> void:
	_balance = b
	_locked_off = false
	release_fingers()
	_beam.setup(b, projection)
	if projection != null and _view == null:
		_view = LighthouseView.new()
		add_child(_view)
		_view.setup(projection, global_position, _island.polygon)
	set_lamp_on(true)


## The screen's camera, again whenever the screen's size changes. Moves the tower so its lamp
## shows right over the lamp's point.
func set_camera(camera: NightCamera) -> void:
	_camera = camera
	if _view != null:
		_view.fit(camera)


## Where a point offset from the lamp shows on the screen: what a finger must touch.
func screen_point(offset: Vector2) -> Vector2:
	if _camera != null:
		return _camera.plane_to_screen(global_position + offset)
	return get_global_transform_with_canvas() * offset


## Forgets every finger, for when their releases will not arrive. The beam stays where it is.
func release_fingers() -> void:
	_aim_finger = NO_FINGER
	_lamp_finger = NO_FINGER


func set_lamp_on(on: bool) -> void:
	if on and _locked_off:
		return
	var changed: bool = on != _lamp_on
	_lamp_on = on
	_beam.set_light_on(on)
	if _view != null:
		_view.set_lamp_on(on)
	if changed:
		lamp_toggled.emit(on)


## Switches the lamp off until the next setup(), for when the oil runs out.
func lock_off() -> void:
	if _locked_off:
		return
	_locked_off = true
	set_lamp_on(false)
	lamp_locked_off.emit()


func is_locked_off() -> bool:
	return _locked_off


func is_lamp_on() -> bool:
	return _lamp_on


func is_area_lit(area: Area2D) -> bool:
	return _lamp_on and _beam.is_area_lit(area)


## True when the lamp is on and its cone touches any part of the circle, in the play world.
func is_circle_lit(centre: Vector2, radius: float) -> bool:
	return _lamp_on and _beam.is_circle_lit(centre, radius)


func _handle_touch(event: InputEventScreenTouch) -> void:
	var point: Vector2 = _to_world(event.position)
	if event.pressed:
		_press(event.index, point)
	else:
		_release(event.index, point, event.canceled)


## A press on the lamp claims the lamp finger. Any other press takes over aiming.
func _press(index: int, point: Vector2) -> void:
	_forget_finger(index)
	if point.distance_to(global_position) <= _balance.lamp_tap_radius_px:
		_lamp_finger = index
		_lamp_can_tap = true
		_lamp_is_latest = true
		_press_start = point
		_press_start_ms = Time.get_ticks_msec()
		return
	_aim_finger = index
	_lamp_is_latest = false
	_aim_at(point)


func _release(index: int, point: Vector2, canceled: bool) -> void:
	if index == _lamp_finger and _lamp_can_tap and not canceled:
		var duration_s: float = (Time.get_ticks_msec() - _press_start_ms) / 1000.0
		if NightRules.is_lamp_tap(_press_start, point, duration_s, global_position, _balance):
			set_lamp_on(not _lamp_on)
	_forget_finger(index)


func _forget_finger(index: int) -> void:
	if index == _aim_finger:
		_aim_finger = NO_FINGER
	if index == _lamp_finger:
		_lamp_finger = NO_FINGER


## A lamp finger that moves away can no longer tap. It aims instead, unless a finger that
## went down after it is aiming.
func _handle_drag(event: InputEventScreenDrag) -> void:
	var point: Vector2 = _to_world(event.position)
	if event.index == _lamp_finger:
		if point.distance_to(_press_start) > _balance.tap_max_move_px:
			_lamp_can_tap = false
		if not _lamp_can_tap and (_lamp_is_latest or _aim_finger == NO_FINGER):
			_aim_finger = _lamp_finger
			_lamp_finger = NO_FINGER
	if event.index == _aim_finger:
		_aim_at(point)


func _aim_at(point: Vector2) -> void:
	var direction: Vector2 = point - global_position
	if not direction.is_zero_approx():
		_beam.set_target_angle(direction.angle())


func _to_world(screen_position: Vector2) -> Vector2:
	if _camera != null:
		return _camera.screen_to_plane(screen_position)
	return get_canvas_transform().affine_inverse() * screen_position
