extends GutTest
## Tests for burning oil, the lamp going out at empty, the nightly refill and the gauge.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const DELTA: float = 1.0 / 60.0
const EPSILON: float = 0.001

## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE
	GameState.from_dict({})


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.last_night_result = null
	GameState.from_dict({})


## A night that only steps when the test says so.
func _add_night() -> Node2D:
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	return night


func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)


func _burn(oil: float, seconds: float, lamp_on: bool) -> float:
	for i: int in roundi(seconds / DELTA):
		oil = NightRules.step_oil(oil, DELTA, lamp_on, BALANCE)
	return oil


func _tap(lighthouse: Lighthouse) -> void:
	for pressed: bool in [true, false]:
		var touch: InputEventScreenTouch = InputEventScreenTouch.new()
		touch.position = lighthouse.get_global_transform_with_canvas().origin
		touch.pressed = pressed
		lighthouse._unhandled_input(touch)


func test_oil_burns_at_the_shipped_rate_only_while_the_lamp_is_on() -> void:
	assert_almost_eq(_burn(75.0, 1.0, true), 74.0, EPSILON)
	assert_eq(_burn(75.0, 1.0, false), 75.0)


func test_oil_never_goes_below_zero() -> void:
	assert_eq(NightRules.step_oil(0.5, 2.0, true, BALANCE), 0.0)
	assert_eq(NightRules.step_oil(0.0, DELTA, true, BALANCE), 0.0)


func test_a_full_tank_lasts_75_seconds() -> void:
	assert_gt(_burn(BALANCE.tank_size, 74.9, true), 0.0)
	assert_almost_eq(_burn(BALANCE.tank_size, 75.0, true), 0.0, EPSILON)


func test_night_refills_a_partly_empty_tank() -> void:
	GameState.from_dict({"oil": 12.0})
	_add_night()
	assert_eq(GameState.oil, BALANCE.tank_size)
	assert_not_null(GameState.selected_night, "The default night is started properly")


func test_night_burns_oil_only_while_the_lamp_is_on() -> void:
	var night: Node2D = _add_night()
	_run_night(night, 2.0)
	assert_almost_eq(GameState.oil, BALANCE.tank_size - 2.0, EPSILON)
	(night.get_node("Lighthouse") as Lighthouse).set_lamp_on(false)
	_run_night(night, 2.0)
	assert_almost_eq(GameState.oil, BALANCE.tank_size - 2.0, EPSILON)


func test_empty_tank_locks_the_lamp_off() -> void:
	var night: Node2D = _add_night()
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	_tap(lighthouse)
	assert_false(lighthouse.is_lamp_on(), "The tap reaches the lamp while there is oil")
	_tap(lighthouse)
	GameState.set_oil(1.0)
	_run_night(night, 0.9)
	assert_true(lighthouse.is_lamp_on())
	_run_night(night, 0.2)
	assert_eq(GameState.oil, 0.0)
	assert_false(lighthouse.is_lamp_on())
	_tap(lighthouse)
	assert_false(lighthouse.is_lamp_on())


## The tank is 15 s short of the night, counted from its start and not from the first ship.
func test_a_lamp_left_on_goes_out_at_75_s_and_the_night_carries_on() -> void:
	var night: Node2D = _add_night()
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	_run_night(night, 74.9)
	assert_true(lighthouse.is_lamp_on())
	_run_night(night, 0.2)
	assert_false(lighthouse.is_lamp_on())
	assert_null(night.get_node_or_null("Results"))
	_run_night(night, BALANCE.night_duration_s - 75.0)
	assert_not_null(night.get_node_or_null("Results"))
	assert_eq(GameState.last_night_result.oil_left_ratio, 0.0)


func test_gauge_follows_the_tank() -> void:
	var night: Node2D = _add_night()
	var gauge: OilGauge = night.get_node("Hud/Root/SafeArea/Oil")
	assert_false(gauge.is_low())
	assert_false(gauge.is_empty())
	GameState.set_oil(BALANCE.tank_size * BALANCE.oil_low_ratio + 1.0)
	assert_false(gauge.is_low())
	GameState.set_oil(BALANCE.tank_size * BALANCE.oil_low_ratio)
	assert_true(gauge.is_low())
	assert_true(gauge.is_processing(), "A low tank pulses")
	GameState.set_oil(0.0)
	assert_true(gauge.is_empty())
	assert_false(gauge.is_processing())


func test_gauge_redraws_only_when_the_level_changes() -> void:
	var night: Node2D = _add_night()
	var gauge: OilGauge = night.get_node("Hud/Root/SafeArea/Oil")
	await wait_process_frames(2)
	watch_signals(gauge)
	GameState.set_oil(GameState.oil)
	await wait_process_frames(2)
	assert_signal_not_emitted(gauge, "draw")
	GameState.set_oil(BALANCE.tank_size * 0.5)
	await wait_process_frames(2)
	assert_signal_emit_count(gauge, "draw", 1)


## Shown before setup, it has drawn nothing, and a full tank is also what it starts from.
func test_a_new_gauge_draws_once_set_up() -> void:
	var gauge: OilGauge = OilGauge.new()
	gauge.track_style = StyleBoxEmpty.new()
	gauge.fill_style = StyleBoxEmpty.new()
	gauge.size = Vector2(400.0, 100.0)
	add_child_autofree(gauge)
	await wait_process_frames(2)
	watch_signals(gauge)
	gauge.setup(BALANCE)
	gauge.set_oil(BALANCE.tank_size)
	await wait_process_frames(2)
	assert_signal_emit_count(gauge, "draw", 1)
	assert_false(gauge.is_low())
	assert_false(gauge.is_empty())
