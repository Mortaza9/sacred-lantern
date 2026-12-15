extends GutTest
## Tests for the danger meter, rock avoidance and the danger ring.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const CARGO_SHIP: ShipType = preload("res://tests/fixtures/cargo_ship.tres")
const DELTA: float = 1.0 / 60.0
const EPSILON: float = 0.001
const ROCK_POSITION: Vector2 = Vector2(400.0, 500.0)
## How far below the rock's centre the test route passes.
const ROUTE_GAP_PX: float = 95.0


func _rock(position: Vector2 = ROCK_POSITION) -> RockData:
	var rock: RockData = RockData.new()
	rock.position = position
	rock.radius = 70.0
	return rock


## A fishing boat on a straight route heading right.
func _add_ship(from: Vector2) -> Ship:
	var path: Path2D = Path2D.new()
	path.curve = Curve2D.new()
	path.curve.add_point(from)
	path.curve.add_point(from + Vector2(1200.0, 0.0))
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(FISHING_BOAT, BALANCE)
	ship.set_physics_process(false)
	return ship


func _ship_beside_the_rock() -> Ship:
	return _add_ship(Vector2(ROCK_POSITION.x, ROCK_POSITION.y + ROUTE_GAP_PX))


func _point(ship: Ship) -> Vector2:
	var body: Node2D = ship.get_node("Body")
	return ship.transform * body.position


func _is_in_reach(ship: Ship) -> bool:
	return NightRules.is_near_rock(_point(ship), _rock(), FISHING_BOAT.length_px, BALANCE)


func _step(ship: Ship, seconds: float, lit: bool) -> void:
	var rocks: Array[RockData] = [_rock()]
	for i: int in roundi(seconds / DELTA):
		ship.step_night(DELTA, lit, rocks)


func test_unlit_near_a_rock_rises_at_the_base_rate() -> void:
	var danger: float = NightRules.step_danger(10.0, 1.0, false, true, 1.0, BALANCE)
	assert_almost_eq(danger, 35.0, EPSILON)


func test_fishing_boat_rises_thirty_percent_slower() -> void:
	var rise: float = FISHING_BOAT.danger_rate_multiplier
	var danger: float = NightRules.step_danger(10.0, 1.0, false, true, rise, BALANCE)
	assert_almost_eq(danger, 27.5, EPSILON)


func test_lit_falls_even_near_a_rock() -> void:
	for near_rock: bool in [false, true]:
		var danger: float = NightRules.step_danger(90.0, 1.0, true, near_rock, 1.0, BALANCE)
		assert_almost_eq(danger, 50.0, EPSILON)


func test_unlit_and_clear_holds() -> void:
	assert_eq(NightRules.step_danger(63.0, 1.0, false, false, 1.0, BALANCE), 63.0)


func test_danger_stays_between_zero_and_max() -> void:
	assert_eq(NightRules.step_danger(99.0, 1.0, false, true, 1.0, BALANCE), 100.0)
	assert_eq(NightRules.step_danger(1.0, 1.0, true, false, 1.0, BALANCE), 0.0)


func test_fishing_boat_wrecks_after_about_5_71_s_at_60_hz() -> void:
	var danger: float = 0.0
	var frames: int = 0
	while danger < NightRules.DANGER_MAX and frames < 600:
		danger = NightRules.step_danger(
			danger, DELTA, false, true, FISHING_BOAT.danger_rate_multiplier, BALANCE
		)
		frames += 1
	assert_almost_eq(frames * DELTA, 5.71, DELTA)


func test_near_rock_ends_1_5_ship_lengths_from_the_edge() -> void:
	var rock: RockData = _rock()
	var reach: float = rock.radius + 1.5 * FISHING_BOAT.length_px
	var inside: Vector2 = rock.position + Vector2(reach, 0.0)
	var outside: Vector2 = rock.position + Vector2(reach + 0.01, 0.0)
	assert_true(NightRules.is_near_rock(inside, rock, FISHING_BOAT.length_px, BALANCE))
	assert_false(NightRules.is_near_rock(outside, rock, FISHING_BOAT.length_px, BALANCE))


## 250 px from the rock's centre is past a fishing boat's reach of 175 and within a cargo
## ship's reach of 295.
func test_a_longer_ship_is_in_danger_from_further_out() -> void:
	var from: Vector2 = ROCK_POSITION + Vector2(0.0, 250.0)
	var small: Ship = _add_ship(from)
	var large: Ship = _add_ship(from)
	large.setup(CARGO_SHIP, BALANCE)
	large.set_physics_process(false)
	_step(small, 1.0, false)
	_step(large, 1.0, false)
	assert_eq(small.get_danger(), 0.0)
	assert_almost_eq(large.get_danger(), 25.0, EPSILON)


func test_nearest_rock_in_reach_is_chosen() -> void:
	var far: RockData = _rock(Vector2(0.0, 160.0))
	var close: RockData = _rock(Vector2(0.0, -120.0))
	var rocks: Array[RockData] = [far, close]
	var length_px: float = FISHING_BOAT.length_px
	assert_same(NightRules.find_near_rock(Vector2.ZERO, rocks, length_px, BALANCE), close)
	assert_null(NightRules.find_near_rock(Vector2(900.0, 0.0), rocks, length_px, BALANCE))


func test_avoid_side_points_away_from_the_rock() -> void:
	var starboard: Vector2 = Vector2.DOWN
	assert_eq(NightRules.avoid_side(Vector2.ZERO, Vector2(20.0, -90.0), starboard, 0.0), 1.0)
	assert_eq(NightRules.avoid_side(Vector2.ZERO, Vector2(20.0, 90.0), starboard, 0.0), -1.0)
	assert_eq(NightRules.avoid_side(Vector2.ZERO, Vector2(90.0, 0.0), starboard, -5.0), -1.0)


func test_avoid_offset_speed_scales_with_turn_rate_and_is_capped() -> void:
	var offset: float = NightRules.step_avoid_offset(0.0, 1.0, 1.0, true, 0.5, BALANCE)
	assert_almost_eq(offset, 30.0, EPSILON)
	offset = NightRules.step_avoid_offset(0.0, 10.0, 1.0, true, 1.0, BALANCE)
	assert_eq(offset, BALANCE.avoid_offset_max_px)
	offset = NightRules.step_avoid_offset(0.0, 10.0, -1.0, true, 1.0, BALANCE)
	assert_eq(offset, -BALANCE.avoid_offset_max_px)


func test_avoid_offset_holds_or_returns() -> void:
	assert_eq(NightRules.step_avoid_offset(50.0, 1.0, 0.0, true, 1.0, BALANCE), 50.0)
	var back: float = NightRules.step_avoid_offset(50.0, 1.0, 0.0, false, 1.0, BALANCE)
	assert_almost_eq(back, 20.0, EPSILON)
	assert_eq(NightRules.step_avoid_offset(-10.0, 1.0, 0.0, false, 1.0, BALANCE), 0.0)


func test_rock_is_behind_only_once_out_of_reach_astern() -> void:
	var rock: RockData = _rock(Vector2.ZERO)
	var reach: float = rock.radius + 1.5 * FISHING_BOAT.length_px
	var length_px: float = FISHING_BOAT.length_px
	for x: float in [-reach, 0.0, reach - 1.0]:
		var at: Vector2 = Vector2(x, 100.0)
		assert_false(NightRules.is_rock_behind(at, Vector2.RIGHT, rock, length_px, BALANCE))
	var past: Vector2 = Vector2(reach + 1.0, 100.0)
	assert_true(NightRules.is_rock_behind(past, Vector2.RIGHT, rock, length_px, BALANCE))


func test_lit_fishing_boat_is_pushed_clear_on_the_far_side_of_the_rock() -> void:
	var ship: Ship = _ship_beside_the_rock()
	assert_true(_is_in_reach(ship))
	_step(ship, 3.0, true)
	assert_false(_is_in_reach(ship))
	# The route passes below the rock, so away from it is further down.
	assert_gt(_point(ship).y, ROCK_POSITION.y + ROUTE_GAP_PX)
	assert_between(ship.get_avoid_offset(), 1.0, BALANCE.avoid_offset_max_px)
	assert_eq(ship.get_danger(), 0.0)


func test_ship_passing_above_a_rock_eases_upwards() -> void:
	var ship: Ship = _add_ship(ROCK_POSITION + Vector2(0.0, -ROUTE_GAP_PX))
	_step(ship, 3.0, true)
	assert_lt(_point(ship).y, ROCK_POSITION.y - ROUTE_GAP_PX)
	assert_false(_is_in_reach(ship))


func test_dark_ship_holds_its_offset_while_the_rock_is_not_behind() -> void:
	var ship: Ship = _ship_beside_the_rock()
	_step(ship, 3.0, true)
	var offset: float = ship.get_avoid_offset()
	_step(ship, 3.0, false)
	assert_eq(ship.get_avoid_offset(), offset)


func test_lit_ship_stays_clear_and_returns_once_the_rock_is_behind() -> void:
	var ship: Ship = _add_ship(Vector2(100.0, ROCK_POSITION.y + ROUTE_GAP_PX))
	var rocks: Array[RockData] = [_rock()]
	var reach: float = 70.0 + 1.5 * FISHING_BOAT.length_px
	var widest: float = 0.0
	var entered: bool = false
	var left: bool = false
	var returned_early: bool = false
	for i: int in 1500:
		ship._physics_process(DELTA)
		var before: float = ship.get_avoid_offset()
		ship.step_night(DELTA, true, rocks)
		widest = maxf(widest, ship.get_avoid_offset())
		if ship.progress + 100.0 - ROCK_POSITION.x <= reach:
			returned_early = returned_early or ship.get_avoid_offset() < before
		# Riding the edge of the zone may dip a step inside it, so allow one step's push.
		var gap: float = _point(ship).distance_to(ROCK_POSITION)
		entered = entered or gap < reach - 1.0
		if ship.progress + 100.0 > ROCK_POSITION.x:
			left = left or gap > reach
	assert_gt(widest, 0.0)
	assert_false(returned_early, "drifted back while beside the rock")
	assert_true(left)
	assert_almost_eq(ship.get_avoid_offset(), 0.0, EPSILON)


func test_full_meter_wrecks_the_ship_once_and_for_good() -> void:
	var ship: Ship = _ship_beside_the_rock()
	watch_signals(ship)
	_step(ship, 8.0, false)
	assert_eq(ship.get_danger(), NightRules.DANGER_MAX)
	assert_signal_emit_count(ship, "wrecked", 1)
	_step(ship, 1.0, true)
	assert_eq(ship.get_danger(), NightRules.DANGER_MAX, "a wrecked ship cannot be helped")
	_step(ship, 8.0, false)
	assert_signal_emit_count(ship, "wrecked", 1)
	assert_true(ship.is_wrecked())


func test_ring_shows_only_with_danger_and_wobbles_above_the_threshold() -> void:
	var ship: Ship = _ship_beside_the_rock()
	var ring: DangerRing = ship.get_node("Body/DangerRing")
	assert_false(ring.visible)
	ring.set_danger(BALANCE.danger_wobble_threshold)
	assert_true(ring.visible)
	assert_false(ring.is_wobbling())
	ring.set_danger(BALANCE.danger_wobble_threshold + 1.0)
	assert_true(ring.is_wobbling())
	ring.set_danger(0.0)
	assert_false(ring.visible)
