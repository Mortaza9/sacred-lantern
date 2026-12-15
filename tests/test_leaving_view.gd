extends GutTest
## Tests for the rule that a ship is gone once it has left the screen.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const DELTA: float = 1.0 / 60.0
## A small stand-in for the screen, so ships cross it quickly.
const VIEW: PackedVector2Array = [
	Vector2(0.0, 0.0), Vector2(400.0, 0.0), Vector2(400.0, 1920.0), Vector2(0.0, 1920.0)
]
## What a perspective screen shows: wider far away, at the top.
const TRAPEZOID: PackedVector2Array = [
	Vector2(-200.0, 0.0), Vector2(600.0, 0.0), Vector2(400.0, 1000.0), Vector2(0.0, 1000.0)
]
## Well off the left of the view.
const OFF_SCREEN: Vector2 = Vector2(-200.0, 1000.0)
## Carries a ship far past the right of the view.
const ROUTE_PX: float = 2000.0
const ROCK_POSITION: Vector2 = Vector2(200.0, 500.0)
## Upstream of the rock and just below it, so a dark fishing boat wrecks.
const DANGER_START: Vector2 = ROCK_POSITION + Vector2(-145.0, 95.0)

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


func _spawn(from: Vector2, length: float, delay_s: float = 0.0) -> ShipSpawn:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = Curve2D.new()
	spawn.route.add_point(from)
	spawn.route.add_point(from + Vector2(length, 0.0))
	spawn.delay_after_first_s = delay_s
	return spawn


## A dark night with one bare island that only steps when the test says so.
func _add_night(spawns: Array[ShipSpawn]) -> Node2D:
	GameState.night_layout = HazardLayout.one_island(ROCK_POSITION, 70.0)
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = spawns
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(VIEW)
	night.get_node("Lighthouse").set_lamp_on(false)
	return night


func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)
		for ship: Ship in _ships(night):
			ship.set_physics_process(false)
			if not ship.is_queued_for_deletion() and ship.can_process():
				ship._physics_process(DELTA)


func _ships(night: Node2D) -> Array[Ship]:
	var ships: Array[Ship] = []
	for route: Node in night.get_node("Routes").get_children():
		for ship: Node in route.get_children():
			if not ship.is_queued_for_deletion():
				ships.append(ship as Ship)
	return ships


func _card(night: Node2D) -> Results:
	return night.get_node_or_null("Results") as Results


func test_a_ship_is_in_view_while_any_of_it_can_show() -> void:
	assert_true(NightRules.is_in_view(Vector2(-59.0, 100.0), 60.0, VIEW))
	assert_false(NightRules.is_in_view(Vector2(-61.0, 100.0), 60.0, VIEW))
	assert_true(NightRules.is_in_view(Vector2(459.0, 100.0), 60.0, VIEW))
	assert_false(NightRules.is_in_view(Vector2(461.0, 100.0), 60.0, VIEW))


func test_a_perspective_view_is_wider_far_away() -> void:
	assert_true(NightRules.is_in_view(Vector2(-150.0, 50.0), 0.0, TRAPEZOID), "far left")
	assert_false(NightRules.is_in_view(Vector2(-150.0, 950.0), 0.0, TRAPEZOID), "near left")
	assert_true(NightRules.is_in_view(Vector2(-150.0, 950.0), 160.0, TRAPEZOID), "reaches in")
	assert_false(NightRules.is_in_view(Vector2(200.0, 1100.0), 60.0, TRAPEZOID), "below")


func test_rise_grows_only_the_bottom_edge() -> void:
	var risen: PackedVector2Array = NightRules.view_with_rise(TRAPEZOID, 50.0)
	assert_eq(risen[0], TRAPEZOID[0])
	assert_eq(risen[1], TRAPEZOID[1])
	assert_eq(risen[2], TRAPEZOID[2] + Vector2(0.0, 50.0))
	assert_eq(risen[3], TRAPEZOID[3] + Vector2(0.0, 50.0))


func test_a_ship_still_on_its_way_has_not_left() -> void:
	var night: Node2D = _add_night([_spawn(OFF_SCREEN, ROUTE_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + 1.0)
	assert_eq(_ships(night).size(), 1)
	assert_eq(night.get_saved_count(), 0)
	assert_null(_card(night))


func test_a_ship_is_paid_once_as_it_leaves_and_the_night_ends() -> void:
	var night: Node2D = _add_night([_spawn(OFF_SCREEN, ROUTE_PX)])
	# Wholly off the far side after 657 px of its 2000 px route, about 16 s at 40 px/s.
	_run_night(night, BALANCE.first_ship_delay_s + 16.0)
	assert_eq(night.get_saved_count(), 0, "Its stern still shows")
	var ship: Ship = _ships(night)[0]
	_run_night(night, 1.0)
	assert_eq(night.get_saved_count(), 1)
	assert_not_null(_card(night), "Nothing is left in view or to come")
	ship.count_as_saved()
	ship.step_view(VIEW)
	assert_eq(night.get_saved_count(), 1)
	assert_eq(night.get_night_coins(), 10)


func test_the_night_waits_for_a_ship_still_to_come() -> void:
	var spawns: Array[ShipSpawn] = [
		_spawn(OFF_SCREEN, ROUTE_PX), _spawn(OFF_SCREEN, ROUTE_PX, 30.0)
	]
	var night: Node2D = _add_night(spawns)
	_run_night(night, BALANCE.first_ship_delay_s + 20.0)
	assert_eq(night.get_saved_count(), 1)
	assert_null(_card(night))


func test_a_ship_pushed_out_of_view_sideways_has_left() -> void:
	var night: Node2D = _add_night([_spawn(Vector2(200.0, 1900.0), ROUTE_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + 0.5)
	var ship: Ship = _ships(night)[0]
	(ship.get_node("Body") as Node2D).position.y = 90.0
	ship.step_view(VIEW)
	assert_eq(night.get_saved_count(), 1)


func test_a_wreck_out_of_view_still_finishes_before_an_early_end() -> void:
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0)])
	while night.get_wrecked_count() == 0:
		_run_night(night, DELTA)
	night.set_view(NightRules.rect_view(Rect2(5000.0, 5000.0, 10.0, 10.0)))
	_run_night(night, BALANCE.wreck_sink_duration_s - 3.0 * DELTA)
	assert_null(_card(night))
	assert_eq(_ships(night).size(), 1)
	_run_night(night, 6.0 * DELTA)
	assert_not_null(_card(night))
	assert_eq(GameState.last_night_result.saved, 0)


func test_time_up_does_not_wait_for_a_wreck() -> void:
	# Starts 6.5 s before the end, so it runs aground in the last second or so.
	var delay_s: float = BALANCE.night_duration_s - BALANCE.first_ship_delay_s - 6.5
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0, delay_s)])
	_run_night(night, BALANCE.night_duration_s - 2.0 * DELTA)
	assert_eq(night.get_wrecked_count(), 1)
	assert_null(_card(night))
	_run_night(night, 4.0 * DELTA)
	assert_not_null(_card(night))
	assert_eq(_ships(night).size(), 1, "The wreck had not finished")
