extends GutTest
## Tests for which finger aims and which one taps the lamp, and for the fog horn button,
## which keeps every touch that starts on it from any finger.

const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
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
## The screen of the night tests, and the game's own tuning to put back after them.
var _screen_view: SubViewport
var _restore_balance: Balance


func before_each() -> void:
	_lighthouse = LIGHTHOUSE_SCENE.instantiate()
	add_child_autofree(_lighthouse)
	_lighthouse.setup(BALANCE)
	_beam = _lighthouse.get_node("Beam")


func after_each() -> void:
	if _restore_balance != null:
		GameState.balance = _restore_balance
		_restore_balance = null
		GameState.selected_night = null
		GameState.night_layout = null
		GameState.last_night_result = null
		GameState.from_dict({})


func _screen(offset: Vector2) -> Vector2:
	return _lighthouse.screen_point(offset)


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
	var range_px: float = 1000.0
	var first: ArrayMesh = BeamMeshBuilder.fan(BALANCE.beam_angle_deg, range_px)
	assert_same(BeamMeshBuilder.fan(BALANCE.beam_angle_deg, range_px), first)
	var wide: ArrayMesh = BeamMeshBuilder.fan(BALANCE.beam_angle_deg * 2.0, range_px)
	assert_ne(wide, first)
	assert_gt(wide.get_aabb().size.z, first.get_aabb().size.z)


## A whole night on a screen of the base size, with the horn bought, that gets only the
## input the test pushes, as the phone sends it: through the screen, so the HUD comes first.
func _add_night_screen() -> Node2D:
	var shipped: Balance = GameState.balance
	var bought: Balance = BALANCE.duplicate()
	bought.fog_horn_charges = 1.0
	GameState.balance = bought
	GameState.from_dict({})
	var schedule: NightSchedule = NightSchedule.new()
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = Curve2D.new()
	spawn.route.add_point(Vector2(0.0, 1500.0))
	spawn.route.add_point(Vector2(8000.0, 1500.0))
	schedule.ships = [spawn] as Array[ShipSpawn]
	GameState.selected_night = schedule
	GameState.night_layout = HazardLayout.one_island(Vector2(400.0, 500.0), 70.0)
	_screen_view = SubViewport.new()
	_screen_view.size = Vector2i(NightRules.base_size())
	add_child_autofree(_screen_view)
	var night: Node2D = NIGHT_SCENE.instantiate()
	night.set_physics_process(false)
	_screen_view.add_child(night)
	_restore_balance = shipped
	return night


func _push_touch(index: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	_screen_view.push_input(event, true)


func _push_drag(index: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = index
	event.position = point
	_screen_view.push_input(event, true)


func _horn_centre(night: Node2D) -> Vector2:
	var button: HornButton = night.get_node("Hud/Root/SafeArea/Horn")
	return button.get_global_rect().get_center()


func _night_beam_angle(night: Node2D) -> float:
	return (night.get_node("Lighthouse/Beam") as Beam)._target_angle


func test_a_second_finger_sounds_the_horn_while_the_first_aims() -> void:
	var night: Node2D = _add_night_screen()
	await wait_process_frames(2)
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	var horn: FogHorn = night.get_node("FogHorn")
	var centre: Vector2 = _horn_centre(night)
	_push_touch(FIRST, lighthouse.screen_point(LEFT), true)
	assert_almost_eq(angle_difference(_night_beam_angle(night), LEFT.angle()), 0.0, EPSILON)
	_push_touch(SECOND, centre, true)
	assert_true(horn.is_sounding(), "A finger other than the first sounds it")
	_push_drag(SECOND, centre + Vector2(-300.0, -300.0))
	_push_touch(SECOND, centre + Vector2(-300.0, -300.0), false)
	assert_almost_eq(
		angle_difference(_night_beam_angle(night), LEFT.angle()), 0.0, EPSILON, "Aim kept"
	)
	assert_true(lighthouse.is_lamp_on(), "The lamp never saw it")
	_push_drag(FIRST, lighthouse.screen_point(ABOVE))
	assert_almost_eq(
		angle_difference(_night_beam_angle(night), ABOVE.angle()), 0.0, EPSILON, "Still aiming"
	)
	_push_touch(FIRST, lighthouse.screen_point(ABOVE), false)
	_assert_night_fingers_free(lighthouse)


func test_a_first_finger_on_the_horn_never_aims_the_beam() -> void:
	var night: Node2D = _add_night_screen()
	await wait_process_frames(2)
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	var start_angle: float = _night_beam_angle(night)
	var centre: Vector2 = _horn_centre(night)
	_push_touch(FIRST, centre, true)
	assert_true((night.get_node("FogHorn") as FogHorn).is_sounding())
	_push_drag(FIRST, lighthouse.screen_point(LEFT))
	_push_touch(FIRST, lighthouse.screen_point(LEFT), false)
	assert_almost_eq(_night_beam_angle(night), start_angle, EPSILON, "The beam never moved")
	assert_true(lighthouse.is_lamp_on())
	_assert_night_fingers_free(lighthouse)
	# A spent button still keeps its touches.
	_push_touch(FIRST, centre, true)
	_push_touch(FIRST, centre, false)
	assert_almost_eq(_night_beam_angle(night), start_angle, EPSILON)


func _assert_night_fingers_free(lighthouse: Lighthouse) -> void:
	assert_eq(lighthouse._aim_finger, Lighthouse.NO_FINGER)
	assert_eq(lighthouse._lamp_finger, Lighthouse.NO_FINGER)


func test_an_aiming_finger_that_crosses_the_horn_keeps_aiming_and_is_released() -> void:
	var night: Node2D = _add_night_screen()
	await wait_process_frames(2)
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	var centre: Vector2 = _horn_centre(night)
	_push_touch(FIRST, lighthouse.screen_point(LEFT), true)
	assert_almost_eq(angle_difference(_night_beam_angle(night), LEFT.angle()), 0.0, EPSILON)
	_push_drag(FIRST, centre)
	var over_horn: Vector2 = lighthouse._to_world(centre) - lighthouse.global_position
	assert_almost_eq(
		angle_difference(_night_beam_angle(night), over_horn.angle()),
		0.0,
		EPSILON,
		"The beam follows the finger over the horn"
	)
	_push_touch(FIRST, centre, false)
	assert_false((night.get_node("FogHorn") as FogHorn).is_sounding(), "Only a press sounds it")
	_assert_night_fingers_free(lighthouse)
