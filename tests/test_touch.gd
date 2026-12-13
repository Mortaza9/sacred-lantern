extends GutTest
## Tests for which finger aims and which one taps the lamp.

const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const BALANCE: Balance = preload("res://data/balance.tres")
const FIRST: int = 0
const SECOND: int = 1
const THIRD: int = 2
## Offsets from the lamp. The first is on it, the others are well clear of it.
const ON_LAMP: Vector2 = Vector2(10.0, 10.0)
const LEFT: Vector2 = Vector2(-400.0, 0.0)
const RIGHT: Vector2 = Vector2(400.0, 0.0)
const ABOVE: Vector2 = Vector2(0.0, -400.0)
const BELOW: Vector2 = Vector2(0.0, 400.0)
const EPSILON: float = 0.001

var _lighthouse: Lighthouse
var _beam: Beam


func before_each() -> void:
	_lighthouse = LIGHTHOUSE_SCENE.instantiate()
	add_child_autofree(_lighthouse)
	_lighthouse.setup(BALANCE)
	_beam = _lighthouse.get_node("Beam")


func _screen(offset: Vector2) -> Vector2:
	return _lighthouse.get_global_transform_with_canvas() * offset


func _touch(index: int, offset: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = _screen(offset)
	event.pressed = pressed
	event.canceled = canceled
	_lighthouse._unhandled_input(event)


func _down(index: int, offset: Vector2) -> void:
	_touch(index, offset, true)


func _up(index: int, offset: Vector2) -> void:
	_touch(index, offset, false)


func _drag(index: int, offset: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = _screen(offset)
	_lighthouse._unhandled_input(event)


func _assert_aimed_at(offset: Vector2, text: String = "") -> void:
	assert_almost_eq(angle_difference(_beam._target_angle, offset.angle()), 0.0, EPSILON, text)


func _assert_no_finger_claimed() -> void:
	assert_eq(_lighthouse._aim_finger, Lighthouse.NO_FINGER)
	assert_eq(_lighthouse._lamp_finger, Lighthouse.NO_FINGER)


func test_a_resting_finger_does_not_block_a_second_one_from_aiming() -> void:
	_down(FIRST, LEFT)
	_down(SECOND, RIGHT)
	_assert_aimed_at(RIGHT)
	_drag(SECOND, ABOVE)
	_assert_aimed_at(ABOVE)
	_drag(FIRST, BELOW)
	_assert_aimed_at(ABOVE, "The older finger no longer aims")
	_up(FIRST, BELOW)
	_drag(SECOND, LEFT)
	_assert_aimed_at(LEFT, "Lifting the older finger changes nothing")


func test_one_finger_aims_while_another_taps_the_lamp() -> void:
	_down(FIRST, LEFT)
	_down(SECOND, ON_LAMP)
	_assert_aimed_at(LEFT, "A press on the lamp does not move the beam")
	_drag(FIRST, ABOVE)
	_assert_aimed_at(ABOVE, "Aiming goes on under a lamp press")
	_up(SECOND, ON_LAMP)
	assert_false(_lighthouse.is_lamp_on())
	_drag(FIRST, RIGHT)
	_assert_aimed_at(RIGHT)
	_up(FIRST, RIGHT)
	_assert_aimed_at(RIGHT, "Lifting leaves the beam in place")
	_assert_no_finger_claimed()


func test_a_finger_resting_on_the_lamp_does_not_block_aiming() -> void:
	_down(FIRST, ON_LAMP)
	_down(SECOND, LEFT)
	_assert_aimed_at(LEFT)
	_drag(FIRST, ON_LAMP + Vector2(BALANCE.tap_max_move_px + 5.0, 0.0))
	_assert_aimed_at(LEFT, "A slipping lamp finger does not steal from a later aim")
	_up(SECOND, LEFT)
	_drag(FIRST, BELOW)
	_assert_aimed_at(BELOW, "It aims once no other finger does")
	_up(FIRST, BELOW)
	assert_true(_lighthouse.is_lamp_on(), "A finger that moved away is no tap")
	_assert_no_finger_claimed()


func test_a_drag_from_the_lamp_takes_over_from_an_earlier_aim() -> void:
	_down(FIRST, LEFT)
	_down(SECOND, ON_LAMP)
	_drag(SECOND, ON_LAMP + Vector2(5.0, 0.0))
	_assert_aimed_at(LEFT, "Too small a move to aim")
	_drag(SECOND, ABOVE)
	_assert_aimed_at(ABOVE)
	_drag(FIRST, BELOW)
	_assert_aimed_at(ABOVE)
	_up(SECOND, ABOVE)
	assert_true(_lighthouse.is_lamp_on())
	_up(FIRST, BELOW)
	_assert_no_finger_claimed()


func test_a_finger_that_left_the_lamp_and_came_back_is_no_tap() -> void:
	_down(FIRST, ON_LAMP)
	_down(SECOND, LEFT)
	_drag(FIRST, RIGHT)
	_up(FIRST, ON_LAMP)
	assert_true(_lighthouse.is_lamp_on())


func test_a_second_lamp_press_takes_over_the_lamp() -> void:
	_down(FIRST, ON_LAMP)
	_down(SECOND, ON_LAMP)
	_up(SECOND, ON_LAMP)
	assert_false(_lighthouse.is_lamp_on())
	_up(FIRST, ON_LAMP)
	assert_false(_lighthouse.is_lamp_on(), "The older press does not toggle it back")
	_assert_no_finger_claimed()


func test_a_canceled_lamp_press_does_not_toggle_and_is_released() -> void:
	_down(FIRST, ON_LAMP)
	_touch(FIRST, ON_LAMP, false, true)
	assert_true(_lighthouse.is_lamp_on())
	_assert_no_finger_claimed()


## A release can get lost, and the same index then comes back as a new finger.
func test_a_new_press_replaces_what_its_index_held() -> void:
	_down(FIRST, LEFT)
	_down(FIRST, ON_LAMP)
	assert_eq(_lighthouse._aim_finger, Lighthouse.NO_FINGER)
	_down(FIRST, RIGHT)
	assert_eq(_lighthouse._lamp_finger, Lighthouse.NO_FINGER)
	_drag(FIRST, ABOVE)
	_assert_aimed_at(ABOVE)
	_up(FIRST, ABOVE)
	_assert_no_finger_claimed()


func test_a_third_finger_that_never_pressed_does_nothing() -> void:
	_down(FIRST, LEFT)
	_drag(THIRD, RIGHT)
	_up(THIRD, RIGHT)
	_assert_aimed_at(LEFT)
	assert_true(_lighthouse.is_lamp_on())


func test_setup_forgets_every_finger() -> void:
	_down(FIRST, LEFT)
	_down(SECOND, ON_LAMP)
	_lighthouse.setup(BALANCE)
	_assert_no_finger_claimed()
	_up(SECOND, ON_LAMP)
	assert_true(_lighthouse.is_lamp_on())


func test_each_beam_shape_is_built_only_once() -> void:
	var first: Texture2D = (_beam.get_node("Light") as PointLight2D).texture
	_lighthouse.setup(BALANCE)
	assert_same((_beam.get_node("Light") as PointLight2D).texture, first)
	var wider: Balance = BALANCE.duplicate()
	wider.beam_angle_deg = BALANCE.beam_angle_deg * 2.0
	_lighthouse.setup(wider)
	var wide: Texture2D = (_beam.get_node("Light") as PointLight2D).texture
	assert_ne(wide, first)
	assert_gt(wide.get_height(), first.get_height())
	_lighthouse.setup(BALANCE)
	assert_same((_beam.get_node("Light") as PointLight2D).texture, first)
