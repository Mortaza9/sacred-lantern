extends GutTest
## Tests for the lamp switch and for what counts as lit.

const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const SHIPS_LAYER: int = 2
const SHIP_RADIUS_PX: float = 20.0
const SHIP_DISTANCE_PX: float = 400.0

var _lighthouse: Lighthouse


func before_each() -> void:
	_lighthouse = LIGHTHOUSE_SCENE.instantiate()
	add_child_autofree(_lighthouse)
	_lighthouse.setup(GameState.balance)


## A ship-like area at the given angle from the lamp.
func _add_ship(angle_deg: float) -> Area2D:
	var area: Area2D = Area2D.new()
	area.collision_layer = SHIPS_LAYER
	area.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = SHIP_RADIUS_PX
	shape.shape = circle
	area.add_child(shape)
	area.position = Vector2.from_angle(deg_to_rad(angle_deg)) * SHIP_DISTANCE_PX
	add_child_autofree(area)
	return area


func test_setup_turns_the_lamp_on() -> void:
	assert_true(_lighthouse.is_lamp_on())


func test_set_lamp_on_emits_only_on_change() -> void:
	watch_signals(_lighthouse)
	_lighthouse.set_lamp_on(true)
	assert_signal_not_emitted(_lighthouse, "lamp_toggled")
	_lighthouse.set_lamp_on(false)
	assert_signal_emitted_with_parameters(_lighthouse, "lamp_toggled", [false])
	assert_false(_lighthouse.is_lamp_on())


func test_locked_lamp_stays_off_until_next_setup() -> void:
	_lighthouse.lock_off()
	_lighthouse.set_lamp_on(true)
	assert_false(_lighthouse.is_lamp_on())
	_lighthouse.setup(GameState.balance)
	assert_true(_lighthouse.is_lamp_on())


func test_locking_off_twice_says_so_and_switches_off_once() -> void:
	watch_signals(_lighthouse)
	_lighthouse.lock_off()
	_lighthouse.lock_off()
	assert_signal_emit_count(_lighthouse, "lamp_locked_off", 1)
	assert_signal_emit_count(_lighthouse, "lamp_toggled", 1)
	assert_signal_emitted_with_parameters(_lighthouse, "lamp_toggled", [false])
	assert_true(_lighthouse.is_locked_off())


func test_setup_unlocks_the_lamp() -> void:
	_lighthouse.lock_off()
	_lighthouse.setup(GameState.balance)
	assert_false(_lighthouse.is_locked_off())


func test_a_lamp_that_is_not_locked_off_says_so() -> void:
	assert_false(_lighthouse.is_locked_off())


func _press_space() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	_lighthouse._unhandled_input(key)


func test_space_switches_the_lamp_but_not_back_on_once_locked_off() -> void:
	_press_space()
	assert_false(_lighthouse.is_lamp_on())
	_press_space()
	assert_true(_lighthouse.is_lamp_on())
	_lighthouse.lock_off()
	_press_space()
	assert_false(_lighthouse.is_lamp_on())


func test_only_areas_in_the_cone_are_lit_and_only_with_the_lamp_on() -> void:
	var start_deg: float = GameState.balance.beam_start_angle_deg
	var ahead: Area2D = _add_ship(start_deg)
	var behind: Area2D = _add_ship(start_deg + 180.0)
	await wait_physics_frames(3)
	assert_true(_lighthouse.is_area_lit(ahead))
	assert_false(_lighthouse.is_area_lit(behind))
	_lighthouse.set_lamp_on(false)
	assert_false(_lighthouse.is_area_lit(ahead))


func test_circles_in_the_cone_are_lit_and_only_with_the_lamp_on() -> void:
	var start: float = deg_to_rad(GameState.balance.beam_start_angle_deg)
	var ahead: Vector2 = Vector2.from_angle(start) * SHIP_DISTANCE_PX
	assert_true(_lighthouse.is_circle_lit(ahead, SHIP_RADIUS_PX))
	assert_false(_lighthouse.is_circle_lit(-ahead, SHIP_RADIUS_PX), "Behind the lamp")
	_lighthouse.set_lamp_on(false)
	assert_false(_lighthouse.is_circle_lit(ahead, SHIP_RADIUS_PX), "Nothing is lit with it off")


func test_circles_are_lit_by_the_same_cone_as_ships() -> void:
	var b: Balance = GameState.balance
	var range_px: float = b.beam_range_ratio * NightRules.base_size().y
	var start: float = deg_to_rad(b.beam_start_angle_deg)
	var just_in: Vector2 = Vector2.from_angle(start) * (range_px + SHIP_RADIUS_PX - 2.0)
	var just_out: Vector2 = Vector2.from_angle(start) * (range_px + SHIP_RADIUS_PX + 2.0)
	assert_true(_lighthouse.is_circle_lit(just_in, SHIP_RADIUS_PX))
	assert_false(_lighthouse.is_circle_lit(just_out, SHIP_RADIUS_PX))
	var side: float = start + deg_to_rad(b.beam_angle_deg) * 0.5
	var on_edge: Vector2 = Vector2.from_angle(side) * SHIP_DISTANCE_PX
	var outward: Vector2 = Vector2.from_angle(side + PI * 0.5)
	assert_true(
		_lighthouse.is_circle_lit(on_edge + outward * (SHIP_RADIUS_PX - 2.0), SHIP_RADIUS_PX)
	)
	assert_false(
		_lighthouse.is_circle_lit(on_edge + outward * (SHIP_RADIUS_PX + 2.0), SHIP_RADIUS_PX)
	)
