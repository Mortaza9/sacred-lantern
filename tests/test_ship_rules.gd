extends GutTest
## Tests for the ship rules beyond danger: the smuggler that flees when lit, ships that do not
## fear rocks, visitors that never count towards the night, and the storm's sway.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const FERRY: ShipType = preload("res://tests/fixtures/ferry.tres")
const SMUGGLER: ShipType = preload("res://tests/fixtures/smuggler.tres")
const GHOST_SHIP: ShipType = preload("res://tests/fixtures/ghost_ship.tres")
const STORM: Weather = preload("res://tests/fixtures/weather_storm.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const DELTA: float = 1.0 / 60.0
const ROCK_POSITION: Vector2 = Vector2(400.0, 500.0)
const ROCK_RADIUS: float = 70.0
## Upstream of the rock and just below it, so a dark fishing boat would wreck here.
const DANGER_START: Vector2 = ROCK_POSITION + Vector2(-145.0, 95.0)
const CLEAR_START: Vector2 = Vector2(0.0, 1500.0)
const ENDLESS_PX: float = 8000.0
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


func _rocks() -> Array[RockData]:
	return [IslandData.circle(ROCK_POSITION, ROCK_RADIUS)]


func _route(from: Vector2, length: float) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	curve.add_point(from)
	curve.add_point(from + Vector2(length, 0.0))
	return curve


func _add_ship(type: ShipType, from: Vector2 = DANGER_START) -> Ship:
	var path: Path2D = Path2D.new()
	path.curve = _route(from, ENDLESS_PX)
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(type, BALANCE)
	ship.set_physics_process(false)
	return ship


## The night's step followed by the ship's own, as the game runs them.
func _sail(ship: Ship, seconds: float, lit: bool) -> void:
	var rocks: Array[RockData] = _rocks()
	for i: int in roundi(seconds / DELTA):
		ship.step_night(DELTA, lit, rocks)
		ship._physics_process(DELTA)


func _paid(ship: Ship) -> int:
	watch_signals(ship)
	ship.count_as_saved()
	return get_signal_parameters(ship, "passed_safely")[1]


func test_exit_reward_follows_each_ships_rule() -> void:
	assert_eq(ShipRules.exit_reward(SMUGGLER, 0.0, true, BALANCE), -10)
	assert_eq(ShipRules.exit_reward(SMUGGLER, 0.0, false, BALANCE), 25, "No safe bonus")
	assert_eq(ShipRules.exit_reward(FERRY, 0.0, false, BALANCE), 18, "15 plus 20%")
	assert_eq(ShipRules.exit_reward(FERRY, 80.0, false, BALANCE), 15)
	assert_eq(ShipRules.exit_reward(GHOST_SHIP, 0.0, false, BALANCE), 0)


func test_only_ships_with_no_danger_rate_are_rock_immune() -> void:
	assert_true(ShipRules.is_rock_immune(SMUGGLER))
	assert_true(ShipRules.is_rock_immune(GHOST_SHIP))
	assert_false(ShipRules.is_rock_immune(FISHING_BOAT))
	assert_false(ShipRules.is_rock_immune(FERRY))


func test_smuggler_lit_for_0_3_s_flees_once_speeds_up_and_takes_10_coins() -> void:
	var ship: Ship = _add_ship(SMUGGLER)
	watch_signals(ship)
	_sail(ship, BALANCE.flee_after_lit_s + DELTA, true)
	assert_true(ship.has_fled())
	_sail(ship, 1.0, true)
	assert_signal_emit_count(ship, "fled", 1)
	var before: float = ship.progress
	ship._physics_process(1.0)
	var expected: float = SMUGGLER.speed * BALANCE.flee_speed_ratio
	assert_almost_eq(ship.progress - before, expected, 0.01)
	assert_eq(_paid(ship), SMUGGLER.lit_reward)


func test_a_0_2_s_sweep_does_not_scare_it_but_lit_time_adds_up() -> void:
	var ship: Ship = _add_ship(SMUGGLER)
	_sail(ship, 0.2, true)
	_sail(ship, 1.0, false)
	assert_false(ship.has_fled())
	assert_almost_eq(ship.get_lit_time_s(), 0.2, DELTA)
	_sail(ship, 0.15, true)
	assert_true(ship.has_fled(), "0.35 s in the beam in all")


func test_dark_smuggler_pays_25_without_the_safe_bonus() -> void:
	var ship: Ship = _add_ship(SMUGGLER)
	_sail(ship, 3.0, false)
	assert_false(ship.has_fled())
	assert_eq(_paid(ship), 25)


func test_rock_immune_ship_never_gains_danger_or_eases_aside() -> void:
	var ship: Ship = _add_ship(GHOST_SHIP)
	_sail(ship, 10.0, false)
	assert_eq(ship.get_danger(), 0.0)
	assert_false(ship.is_wrecked())
	var lit: Ship = _add_ship(GHOST_SHIP)
	_sail(lit, 3.0, true)
	assert_eq(lit.get_avoid_offset(), 0.0)


func test_is_lit_follows_the_last_step() -> void:
	var ship: Ship = _add_ship(GHOST_SHIP)
	_sail(ship, 0.5, true)
	assert_true(ship.is_lit())
	_sail(ship, 0.5, false)
	assert_false(ship.is_lit())
	assert_almost_eq(ship.get_lit_time_s(), 0.5, DELTA)


func test_speed_scale_multiplies_the_sailing_speed() -> void:
	var ship: Ship = _add_ship(FERRY, CLEAR_START)
	ship.set_speed_scale(0.5)
	ship._physics_process(1.0)
	assert_almost_eq(ship.progress, FERRY.speed * 0.5, 0.01)


func _spawn(type: ShipType, length: float) -> ShipSpawn:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = type
	spawn.route = _route(CLEAR_START, length)
	return spawn


## A dark night with one bare island that only steps when the test says so.
func _add_night(spawns: Array[ShipSpawn]) -> Node2D:
	GameState.night_layout = HazardLayout.one_island(ROCK_POSITION, ROCK_RADIUS)
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = spawns
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(NightRules.rect_view(ENDLESS_VIEW))
	night.get_node("Lighthouse").set_lamp_on(false)
	return night


func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)
		for route: Node in night.get_node("Routes").get_children():
			for ship: Ship in route.get_children():
				ship.set_physics_process(false)
				if not ship.is_queued_for_deletion() and ship.can_process():
					ship._physics_process(DELTA)


func test_visitor_is_not_counted_paid_or_waited_for() -> void:
	var boat_px: float = FISHING_BOAT.speed * 2.0
	var night: Node2D = _add_night([_spawn(FISHING_BOAT, boat_px), _spawn(GHOST_SHIP, ENDLESS_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + 3.0)
	assert_not_null(night.get_node_or_null("Results"), "Ends once the fishing boat has left")
	var result: NightResult = GameState.last_night_result
	assert_eq(result.saved, 1)
	assert_eq(result.wrecked, 0)
	assert_eq(result.coins, NightRules.ship_reward(FISHING_BOAT.reward, 0.0, BALANCE))


func test_a_night_that_takes_coins_never_leaves_the_keeper_below_zero() -> void:
	GameState.add_coins(5)
	GameState.finish_night(NightResult.new(1, 0, SMUGGLER.lit_reward, 0.5))
	assert_eq(GameState.coins, 0)


func test_smuggler_route_needs_no_island_but_keeps_its_hull_clear() -> void:
	var schedule: NightSchedule = NightSchedule.new()
	schedule.id = "smuggler_only"
	schedule.island_count = Vector2i(1, 3)
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = SMUGGLER
	spawn.route = _route(Vector2(-200.0, 700.0), 1500.0)
	schedule.ships = [spawn]
	var layout: HazardLayout = HazardGenerator.try_generate(schedule, BALANCE, 1)
	assert_not_null(layout)
	var room: float = SMUGGLER.width_px * BALANCE.ship_size_scale * 0.5
	for obstacle: RockData in layout.obstacles():
		var gap: float = absf(obstacle.position.y - 700.0) - obstacle.radius
		var beside: bool = obstacle.position.x > -200.0 and obstacle.position.x < 1300.0
		assert_true(not beside or gap > room, "Clear of the hull")


# --- Storm sway ---


func _stormy() -> Balance:
	return WeatherRules.apply(BALANCE, STORM)


func test_sway_stays_within_its_reach_either_side_and_reaches_it() -> void:
	var b: Balance = _stormy()
	var widest: float = 0.0
	for phase: float in [0.0, 0.3, 0.77]:
		for i: int in 600:
			var sway: float = ShipRules.sway_offset(i * 0.05, phase, b)
			assert_between(sway, -b.ship_sway_px, b.ship_sway_px)
			widest = maxf(widest, absf(sway))
	assert_almost_eq(widest, b.ship_sway_px, 0.5, "it does sway the whole way")


func test_sway_comes_back_after_each_period() -> void:
	var b: Balance = _stormy()
	for time_s: float in [0.0, 1.3, 2.9, 4.4]:
		var now: float = ShipRules.sway_offset(time_s, 0.4, b)
		var later: float = ShipRules.sway_offset(time_s + b.ship_sway_period_s, 0.4, b)
		assert_almost_eq(later, now, 0.001)
	var half: float = ShipRules.sway_offset(1.0 + b.ship_sway_period_s * 0.5, 0.4, b)
	assert_almost_eq(half, -ShipRules.sway_offset(1.0, 0.4, b), 0.001, "half a sway: other side")


func test_calm_water_does_not_sway() -> void:
	for time_s: float in [0.0, 1.5, 3.0]:
		assert_eq(ShipRules.sway_offset(time_s, 0.25, BALANCE), 0.0)
	var no_period: Balance = _stormy()
	no_period.ship_sway_period_s = 0.0
	assert_eq(ShipRules.sway_offset(1.5, 0.25, no_period), 0.0)


func test_each_ship_of_a_night_sways_from_its_own_place() -> void:
	var seen: Array[float] = []
	for index: int in 10:
		var phase: float = ShipRules.sway_phase(index)
		assert_between(phase, 0.0, 1.0)
		for other: float in seen:
			assert_gt(absf(phase - other), 0.02, "ship %d" % index)
		seen.append(phase)
	assert_eq(ShipRules.sway_phase(3), ShipRules.sway_phase(3))


func test_no_sway_within_the_danger_reach_and_all_of_it_well_clear() -> void:
	var b: Balance = _stormy()
	var reach: float = b.danger_radius_ship_lengths * FISHING_BOAT.length_px
	assert_eq(ShipRules.sway_shelter(0.0, FISHING_BOAT.length_px, b), 0.0)
	assert_eq(ShipRules.sway_shelter(reach, FISHING_BOAT.length_px, b), 0.0)
	var halfway: float = reach + b.ship_sway_shelter_px * 0.5
	assert_almost_eq(ShipRules.sway_shelter(halfway, FISHING_BOAT.length_px, b), 0.5, 0.001)
	var clear: float = reach + b.ship_sway_shelter_px
	assert_eq(ShipRules.sway_shelter(clear, FISHING_BOAT.length_px, b), 1.0)
	assert_eq(ShipRules.sway_shelter(INF, FISHING_BOAT.length_px, b), 1.0)


func test_sheltered_sway_never_reaches_into_the_danger_reach() -> void:
	var b: Balance = _stormy()
	var reach: float = b.danger_radius_ship_lengths * FISHING_BOAT.length_px
	for n: int in 200:
		var gap: float = reach + n * 1.0
		var most: float = b.ship_sway_px * ShipRules.sway_shelter(gap, FISHING_BOAT.length_px, b)
		assert_gte(gap - most, reach, "gap %.0f" % gap)


func test_a_short_shelter_still_keeps_the_sway_out_of_danger() -> void:
	var b: Balance = _stormy()
	b.ship_sway_shelter_px = 5.0
	var reach: float = b.danger_radius_ship_lengths * FISHING_BOAT.length_px
	var gap: float = reach + 20.0
	var most: float = b.ship_sway_px * ShipRules.sway_shelter(gap, FISHING_BOAT.length_px, b)
	assert_gte(gap - most, reach)
