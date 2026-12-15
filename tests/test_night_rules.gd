extends GutTest
## Tests for the pure night shift rules.

const BASE_SIZE: Vector2 = Vector2(1080.0, 1920.0)
const TOLERANCE: Vector2 = Vector2(0.001, 0.001)
const DELTA: float = 1.0 / 60.0
const EPSILON: float = 0.0001
const LAMP: Vector2 = Vector2(540.0, 1248.0)


func test_lighthouse_position_with_shipped_balance() -> void:
	var balance: Balance = load("res://data/balance.tres")
	var position: Vector2 = NightRules.lighthouse_position(balance, BASE_SIZE)
	assert_almost_eq(position, Vector2(540.0, 1248.0), TOLERANCE)


func test_lighthouse_position_follows_ratio_and_size() -> void:
	var balance: Balance = Balance.new()
	balance.lighthouse_pos_ratio = Vector2(0.25, 0.5)
	var position: Vector2 = NightRules.lighthouse_position(balance, Vector2(800.0, 600.0))
	assert_almost_eq(position, Vector2(200.0, 300.0), TOLERANCE)


func test_beam_never_turns_faster_than_cap() -> void:
	var balance: Balance = Balance.new()
	var cap: float = deg_to_rad(balance.beam_rotation_deg_s) * DELTA
	var fastest: float = 0.0
	for target_deg: float in [0.0, 5.0, 90.0, 179.0, -135.0, 720.0]:
		var angle: float = deg_to_rad(-90.0)
		for i: int in 120:
			var next: float = NightRules.step_beam_angle(
				angle, deg_to_rad(target_deg), DELTA, balance
			)
			fastest = maxf(fastest, absf(angle_difference(angle, next)))
			angle = next
	assert_almost_eq(fastest, cap, EPSILON)


func test_beam_takes_short_way_across_180() -> void:
	var balance: Balance = Balance.new()
	var from: float = deg_to_rad(170.0)
	var up: float = NightRules.step_beam_angle(from, deg_to_rad(-170.0), DELTA, balance)
	assert_gt(angle_difference(from, up), 0.0)
	var down: float = NightRules.step_beam_angle(-from, deg_to_rad(170.0), DELTA, balance)
	assert_lt(angle_difference(-from, down), 0.0)


func test_beam_settles_on_target() -> void:
	var balance: Balance = Balance.new()
	var target: float = deg_to_rad(-170.0)
	var angle: float = deg_to_rad(10.0)
	for i: int in 120:
		angle = NightRules.step_beam_angle(angle, target, DELTA, balance)
	assert_almost_eq(angle, target, EPSILON)
	assert_almost_eq(NightRules.step_beam_angle(angle, target, DELTA, balance), target, EPSILON)


func test_beam_slows_near_target() -> void:
	var balance: Balance = Balance.new()
	var near: float = deg_to_rad(balance.beam_ease_deg * 0.5)
	var step: float = NightRules.step_beam_angle(0.0, near, DELTA, balance)
	var full_step: float = deg_to_rad(balance.beam_rotation_deg_s) * DELTA
	assert_almost_eq(step, full_step * 0.5, EPSILON)


func test_short_tap_on_lamp_is_a_lamp_tap() -> void:
	var balance: Balance = Balance.new()
	var start: Vector2 = LAMP + Vector2(balance.lamp_tap_radius_px - 1.0, 0.0)
	var end: Vector2 = start + Vector2(0.0, balance.tap_max_move_px - 1.0)
	assert_true(NightRules.is_lamp_tap(start, end, balance.tap_max_duration_s, LAMP, balance))


func test_long_press_on_lamp_is_not_a_lamp_tap() -> void:
	var balance: Balance = Balance.new()
	var duration: float = balance.tap_max_duration_s + 0.01
	assert_false(NightRules.is_lamp_tap(LAMP, LAMP, duration, LAMP, balance))


func test_moved_touch_on_lamp_is_not_a_lamp_tap() -> void:
	var balance: Balance = Balance.new()
	var end: Vector2 = LAMP + Vector2(balance.tap_max_move_px + 1.0, 0.0)
	assert_false(NightRules.is_lamp_tap(LAMP, end, 0.1, LAMP, balance))


func test_tap_away_from_lamp_is_not_a_lamp_tap() -> void:
	var balance: Balance = Balance.new()
	var away: Vector2 = LAMP + Vector2(0.0, -balance.lamp_tap_radius_px - 1.0)
	assert_false(NightRules.is_lamp_tap(away, away, 0.1, LAMP, balance))


func test_cone_polygon_point_count_and_reach() -> void:
	var points: PackedVector2Array = NightRules.cone_polygon(30.0, 1000.0, 8)
	assert_eq(points.size(), 10)
	assert_eq(points[0], Vector2.ZERO)
	for i: int in range(1, points.size()):
		assert_almost_eq(points[i].length(), 1000.0, 0.01)
	assert_almost_eq(rad_to_deg(points[1].angle()), -15.0, 0.01)
	assert_almost_eq(rad_to_deg(points[points.size() - 1].angle()), 15.0, 0.01)


func _wreck_balance() -> Balance:
	var balance: Balance = Balance.new()
	balance.wreck_sink_duration_s = 2.0
	balance.wreck_drift_speed_ratio = 0.5
	return balance


## Starts at 20 px/s and slows evenly to 0 over 2 s, so it covers 20 px in all.
func test_wreck_drift_slows_evenly_to_a_stop() -> void:
	var balance: Balance = _wreck_balance()
	assert_almost_eq(NightRules.wreck_drift_px(40.0, 0.0, balance), 0.0, EPSILON)
	assert_almost_eq(NightRules.wreck_drift_px(40.0, 1.0, balance), 15.0, EPSILON)
	assert_almost_eq(NightRules.wreck_drift_px(40.0, 2.0, balance), 20.0, EPSILON)
	assert_almost_eq(NightRules.wreck_drift_px(40.0, 9.0, balance), 20.0, EPSILON)
	var start_speed: float = NightRules.wreck_drift_px(40.0, DELTA, balance) / DELTA
	assert_almost_eq(start_speed, 20.0, 0.1)


func test_wreck_sinks_over_its_duration() -> void:
	var balance: Balance = _wreck_balance()
	assert_eq(NightRules.wreck_sunk_ratio(0.0, balance), 0.0)
	assert_almost_eq(NightRules.wreck_sunk_ratio(0.5, balance), 0.25, EPSILON)
	assert_eq(NightRules.wreck_sunk_ratio(5.0, balance), 1.0)
	balance.wreck_sink_duration_s = 0.0
	assert_eq(NightRules.wreck_sunk_ratio(0.0, balance), 1.0)
	assert_eq(NightRules.wreck_drift_px(40.0, 1.0, balance), 0.0)


func test_danger_reach_is_the_radius_plus_ship_lengths() -> void:
	var balance: Balance = Balance.new()
	balance.danger_radius_ship_lengths = 1.5
	assert_almost_eq(NightRules.danger_reach(50.0, 70.0, balance), 155.0, EPSILON)
