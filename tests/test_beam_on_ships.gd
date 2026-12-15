extends GutTest
## Tests for what the real beam does to a ship's danger meter: inside a night, with the lamp
## switched or running dry, and at the edges of the cone.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const DELTA: float = 1.0 / 60.0
const EPSILON: float = 0.001
## Straight up the beam from the lamp, with the rock close enough to endanger the ship.
const SHIP_START: Vector2 = Vector2(540.0, 800.0)
const ROCK_POSITION: Vector2 = Vector2(540.0, 680.0)
## Wide enough that no ship here leaves it.
const ENDLESS_VIEW: Rect2 = Rect2(-10000.0, -10000.0, 20000.0, 20000.0)

## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE
	GameState.from_dict({})
	GameState.last_night_result = null


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.night_layout = null
	GameState.last_night_result = null
	GameState.from_dict({})


func _route(from: Vector2) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	curve.add_point(from)
	curve.add_point(from + Vector2(1200.0, 0.0))
	return curve


## A night, lamp off, with one ship that has just appeared beside a rock and holds still.
## It only steps when the test says so.
func _add_night_with_ship_by_a_rock() -> Node2D:
	GameState.night_layout = HazardLayout.one_island(ROCK_POSITION, 70.0)
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = _route(SHIP_START)
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = [spawn]
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(NightRules.rect_view(ENDLESS_VIEW))
	_lamp(night).set_lamp_on(false)
	night._elapsed_s = BALANCE.first_ship_delay_s
	night._physics_process(0.0)
	_ship(night).set_physics_process(false)
	return night


func _lamp(night: Node2D) -> Lighthouse:
	return night.get_node("Lighthouse")


func _ship(night: Node2D) -> Ship:
	return night.get_node("Routes").get_child(0).get_child(0)


func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)


func _rise_per_s() -> float:
	return BALANCE.danger_rise_per_s * FISHING_BOAT.danger_rate_multiplier


func test_switching_the_lamp_off_and_on_during_danger_turns_the_meter_both_ways() -> void:
	var night: Node2D = _add_night_with_ship_by_a_rock()
	await wait_physics_frames(3)
	var ship: Ship = _ship(night)
	_run_night(night, 2.0)
	assert_almost_eq(ship.get_danger(), 2.0 * _rise_per_s(), EPSILON, "Rises in the dark")
	_lamp(night).set_lamp_on(true)
	_run_night(night, 0.5)
	var lit: float = 2.0 * _rise_per_s() - 0.5 * BALANCE.danger_fall_per_s
	assert_almost_eq(ship.get_danger(), lit, EPSILON, "Falls inside the beam")
	_lamp(night).set_lamp_on(false)
	_run_night(night, 1.0)
	assert_almost_eq(ship.get_danger(), lit + _rise_per_s(), EPSILON, "Rises again")
	_lamp(night).set_lamp_on(true)
	_run_night(night, 1.0)
	assert_almost_eq(ship.get_danger(), maxf(lit + _rise_per_s() - 40.0, 0.0), EPSILON)


func test_oil_running_out_partway_through_a_step_leaves_the_ship_unlit_from_that_step() -> void:
	var night: Node2D = _add_night_with_ship_by_a_rock()
	await wait_physics_frames(3)
	var ship: Ship = _ship(night)
	_run_night(night, 2.0)
	var before: float = ship.get_danger()
	_lamp(night).set_lamp_on(true)
	assert_true(_lamp(night).is_area_lit(ship.get_hit_box()), "The beam is on the ship")
	GameState.set_oil(BALANCE.oil_use_per_s * DELTA * 0.5)
	night._physics_process(DELTA)
	assert_eq(GameState.oil, 0.0)
	assert_false(_lamp(night).is_lamp_on())
	assert_almost_eq(ship.get_danger(), before + _rise_per_s() * DELTA, EPSILON)
	_lamp(night).set_lamp_on(true)
	_run_night(night, 1.0)
	assert_almost_eq(ship.get_danger(), before + _rise_per_s() * (1.0 + DELTA), EPSILON)


## A fishing boat heading across the beam, at this place relative to the lamp.
func _add_ship_at(at: Vector2) -> Ship:
	var path: Path2D = Path2D.new()
	path.curve = _route(at)
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(FISHING_BOAT, BALANCE)
	ship.set_physics_process(false)
	return ship


func _add_lighthouse() -> Lighthouse:
	var lighthouse: Lighthouse = LIGHTHOUSE_SCENE.instantiate()
	add_child_autofree(lighthouse)
	lighthouse.setup(BALANCE)
	return lighthouse


func test_a_ship_is_lit_when_only_part_of_it_touches_the_cone() -> void:
	var lighthouse: Lighthouse = _add_lighthouse()
	# At 448 px up, the 30 degree cone reaches 120 px to each side.
	var touching: Ship = _add_ship_at(Vector2(140.0, -448.0))
	var clear: Ship = _add_ship_at(Vector2(200.0, -448.0))
	var off_axis: float = absf(angle_difference(touching.position.angle(), -PI * 0.5))
	assert_gt(off_axis, deg_to_rad(BALANCE.beam_angle_deg * 0.5), "Its centre is outside")
	await wait_physics_frames(3)
	assert_true(lighthouse.is_area_lit(touching.get_hit_box()))
	assert_false(lighthouse.is_area_lit(clear.get_hit_box()))


func test_beam_reaches_60_percent_of_the_screen_height_and_no_further() -> void:
	var lighthouse: Lighthouse = _add_lighthouse()
	var range_px: float = 0.6 * NightRules.base_size().y
	var within: Ship = _add_ship_at(Vector2(0.0, -range_px + 30.0))
	var beyond: Ship = _add_ship_at(Vector2(0.0, -range_px - 30.0))
	await wait_physics_frames(3)
	assert_true(lighthouse.is_area_lit(within.get_hit_box()))
	assert_false(lighthouse.is_area_lit(beyond.get_hit_box()))
