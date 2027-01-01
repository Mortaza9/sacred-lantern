# gdlint: disable=max-public-methods
extends GutTest
## Tests for placing each night's islands and rocks at random, and for the rules that keep
## every layout fair. The same seed always gives the same layout.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const NIGHT: NightSchedule = preload("res://tests/fixtures/night_hazards.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const RAIN: Weather = preload("res://tests/fixtures/weather_rain.tres")
const STORM: Weather = preload("res://tests/fixtures/weather_storm.tres")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
## Seeds the storm tests sail ships through: fewer, as sailing takes longer.
const STORM_SEEDS: Array[int] = [1, 2, 3, 4]
const SAIL_DELTA: float = 1.0 / 30.0
## Seeds the layout tests run over.
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const EPSILON: float = 0.01

## One layout per seed in SEEDS, made once for the whole file.
var _layouts: Dictionary = {}
var _routes: Array[HazardGenerator.SampledRoute] = []
## The tuning of a rainy night, and one layout per seed made with it.
var _rain_balance: Balance
var _rain_layouts: Dictionary = {}


func before_all() -> void:
	_routes = HazardGenerator.sample_routes(NIGHT, BALANCE)
	for layout_seed: int in SEEDS:
		_layouts[layout_seed] = HazardGenerator.try_generate(NIGHT, BALANCE, layout_seed)
	_rain_balance = WeatherRules.apply(BALANCE, RAIN)
	for layout_seed: int in SEEDS:
		_rain_layouts[layout_seed] = HazardGenerator.generate(NIGHT, _rain_balance, layout_seed)


func _rng(layout_seed: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed
	return rng


## Every circle of a layout as (x, y, radius), to compare layouts.
func _signature(layout: HazardLayout) -> Array[Vector3]:
	var signature: Array[Vector3] = []
	for obstacle: RockData in layout.obstacles():
		signature.append(Vector3(obstacle.position.x, obstacle.position.y, obstacle.radius))
	return signature


## A schedule with one ship on one straight route.
func _straight_night(from: Vector2, to: Vector2, window: Vector2) -> NightSchedule:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = Curve2D.new()
	spawn.route.add_point(from)
	spawn.route.add_point(to)
	spawn.hazard_window = window
	var schedule: NightSchedule = NightSchedule.new()
	schedule.island_count = Vector2i(1, 2)
	schedule.ships = [spawn]
	return schedule


func _island_at(centre: Vector2, radius: float) -> Array[RockData]:
	var obstacles: Array[RockData] = [IslandData.circle(centre, radius)]
	return obstacles


## The seconds an unlit boat takes on a straight route along y = 500 to fill its danger
## meter beside one island whose centre is offset_px below the route.
func _fill_time(offset_px: float, extra_s: float = 0.0) -> float:
	var schedule: NightSchedule = _straight_night(
		Vector2(0.0, 500.0), Vector2(800.0, 500.0), Vector2(0.2, 0.8)
	)
	var route: HazardGenerator.SampledRoute = HazardGenerator.sample_routes(schedule, BALANCE)[0]
	var island: Array[RockData] = _island_at(Vector2(400.0, 500.0 + offset_px), 50.0)
	return HazardGenerator.unlit_fill_time_s(route, island, BALANCE, extra_s)


## What the sampled fill time should be: the ship drives to the edge of the danger reach,
## then the meter rises from empty to full.
func _expected_fill_time(offset_px: float, extra_s: float = 0.0) -> float:
	var reach: float = NightRules.danger_reach(50.0, FISHING_BOAT.length_px, BALANCE)
	var entry_px: float = 400.0 - sqrt(reach * reach - offset_px * offset_px)
	var rise: float = BALANCE.danger_rise_per_s * FISHING_BOAT.danger_rate_multiplier
	var full: float = NightRules.DANGER_MAX / rise
	return entry_px / FISHING_BOAT.speed + full + extra_s


# --- Seeds ---


func test_same_seed_gives_same_layout() -> void:
	for layout_seed: int in SEEDS:
		var again: HazardLayout = HazardGenerator.try_generate(NIGHT, BALANCE, layout_seed)
		assert_eq(_signature(again), _signature(_layouts[layout_seed]), "seed %d" % layout_seed)


func test_same_seed_gives_same_shape_seeds() -> void:
	var first: HazardLayout = _layouts[SEEDS[0]]
	var again: HazardLayout = HazardGenerator.try_generate(NIGHT, BALANCE, SEEDS[0])
	for i: int in first.islands.size():
		assert_eq(again.islands[i].shape_seed, first.islands[i].shape_seed)


func test_same_seed_gives_same_rock_counts() -> void:
	for layout_seed: int in SEEDS:
		var again: HazardLayout = HazardGenerator.try_generate(NIGHT, BALANCE, layout_seed)
		var counts: Array[int] = []
		var expected: Array[int] = []
		for island: IslandData in again.islands:
			counts.append(island.rocks.size())
		for island: IslandData in _layouts[layout_seed].islands:
			expected.append(island.rocks.size())
		assert_eq(counts, expected, "seed %d" % layout_seed)


func test_different_seeds_give_different_layouts() -> void:
	var seen: Array = []
	for layout_seed: int in SEEDS:
		var signature: Array[Vector3] = _signature(_layouts[layout_seed])
		assert_false(seen.has(signature), "seed %d repeats an earlier layout" % layout_seed)
		seen.append(signature)


func test_layout_remembers_its_seed() -> void:
	for layout_seed: int in SEEDS:
		assert_eq(_layouts[layout_seed].layout_seed, layout_seed)


func test_generate_gives_the_same_layout_when_the_seed_works() -> void:
	var layout: HazardLayout = HazardGenerator.generate(NIGHT, BALANCE, SEEDS[0])
	assert_false(layout.used_fallback)
	assert_eq(layout.layout_seed, SEEDS[0])
	assert_eq(_signature(layout), _signature(_layouts[SEEDS[0]]))


func test_fixture_fallback_seed_works() -> void:
	var layout: HazardLayout = HazardGenerator.try_generate(NIGHT, BALANCE, NIGHT.fallback_seed)
	assert_not_null(layout)


# --- Counts and sizes ---


func test_island_count_stays_within_the_night_maximum() -> void:
	for layout_seed: int in SEEDS:
		var count: int = _layouts[layout_seed].islands.size()
		assert_between(count, 1, NIGHT.island_count.y, "seed %d" % layout_seed)


func test_island_radius_is_within_range() -> void:
	for layout_seed: int in SEEDS:
		for island: IslandData in _layouts[layout_seed].islands:
			assert_between(
				island.land.radius, BALANCE.island_radius_px.x, BALANCE.island_radius_px.y
			)


func test_rocks_per_island_do_not_exceed_the_most() -> void:
	for layout_seed: int in SEEDS:
		for island: IslandData in _layouts[layout_seed].islands:
			assert_lte(island.rocks.size(), BALANCE.rocks_per_island.y)


func test_rock_radius_is_within_range() -> void:
	for layout_seed: int in SEEDS:
		for island: IslandData in _layouts[layout_seed].islands:
			for rock: RockData in island.rocks:
				assert_between(rock.radius, BALANCE.rock_radius_px.x, BALANCE.rock_radius_px.y)


func test_rock_edge_gap_from_island_is_within_range() -> void:
	for layout_seed: int in SEEDS:
		for island: IslandData in _layouts[layout_seed].islands:
			for rock: RockData in island.rocks:
				var gap: float = (
					island.land.position.distance_to(rock.position)
					- island.land.radius
					- rock.radius
				)
				assert_between(
					gap, BALANCE.rock_gap_px.x - EPSILON, BALANCE.rock_gap_px.y + EPSILON
				)


func test_rocks_keep_spacing_from_each_other() -> void:
	for layout_seed: int in SEEDS:
		for island: IslandData in _layouts[layout_seed].islands:
			_assert_rocks_spaced(island.rocks)


func _assert_rocks_spaced(rocks: Array[RockData]) -> void:
	for i: int in rocks.size():
		for j: int in range(i + 1, rocks.size()):
			var gap: float = (
				rocks[i].position.distance_to(rocks[j].position) - rocks[i].radius - rocks[j].radius
			)
			assert_gte(gap, BALANCE.rock_spacing_px - EPSILON)


# --- Fairness of a layout ---


func test_every_route_is_covered_before_the_night_ends() -> void:
	for layout_seed: int in SEEDS:
		var obstacles: Array[RockData] = _layouts[layout_seed].obstacles()
		for route: HazardGenerator.SampledRoute in _routes:
			var fill_s: float = HazardGenerator.unlit_fill_time_s(route, obstacles, BALANCE)
			assert_lt(route.spawn_s + fill_s, BALANCE.night_duration_s, "seed %d" % layout_seed)


## The farthest from the lamp a ship on this route is in danger, or 0 when it never is.
func _farthest_danger_px(route: HazardGenerator.SampledRoute, obstacles: Array[RockData]) -> float:
	var farthest: float = 0.0
	for point: Vector2 in route.points:
		if NightRules.find_near_rock(point, obstacles, route.type.length_px, BALANCE) != null:
			farthest = maxf(farthest, point.distance_to(route.lamp))
	return farthest


func test_rain_shortens_the_range_the_layout_is_checked_against() -> void:
	var rainy: Array[HazardGenerator.SampledRoute] = HazardGenerator.sample_routes(
		NIGHT, _rain_balance
	)
	for i: int in rainy.size():
		assert_lt(rainy[i].beam_range_px, _routes[i].beam_range_px, "route %d" % i)


func test_a_rainy_layout_keeps_every_danger_point_within_the_rain_range() -> void:
	var rainy: Array[HazardGenerator.SampledRoute] = HazardGenerator.sample_routes(
		NIGHT, _rain_balance
	)
	for layout_seed: int in SEEDS:
		var layout: HazardLayout = _rain_layouts[layout_seed]
		for i: int in rainy.size():
			var farthest: float = _farthest_danger_px(rainy[i], layout.obstacles())
			var label: String = "seed %d route %d" % [layout_seed, i]
			assert_between(farthest, 1.0, rainy[i].beam_range_px, label)


func test_a_rainy_layout_still_covers_every_route_with_the_rain_beam() -> void:
	var rainy: Array[HazardGenerator.SampledRoute] = HazardGenerator.sample_routes(
		NIGHT, _rain_balance
	)
	for layout_seed: int in SEEDS:
		var obstacles: Array[RockData] = _rain_layouts[layout_seed].obstacles()
		for route: HazardGenerator.SampledRoute in rainy:
			var fill_s: float = HazardGenerator.unlit_fill_time_s(route, obstacles, _rain_balance)
			assert_lt(route.spawn_s + fill_s, BALANCE.night_duration_s, "seed %d" % layout_seed)


func test_the_fixture_fallback_seed_works_in_the_rain_too() -> void:
	var layout: HazardLayout = HazardGenerator.try_generate(
		NIGHT, _rain_balance, NIGHT.fallback_seed
	)
	assert_not_null(layout)


func test_no_hull_touches_an_island_or_rock() -> void:
	for layout_seed: int in SEEDS:
		var obstacles: Array[RockData] = _layouts[layout_seed].obstacles()
		for route: HazardGenerator.SampledRoute in _routes:
			_assert_hull_clear(route, obstacles, layout_seed)


func _assert_hull_clear(
	route: HazardGenerator.SampledRoute, obstacles: Array[RockData], layout_seed: int
) -> void:
	var length: float = route.type.length_px * BALANCE.ship_size_scale
	var width: float = route.type.width_px * BALANCE.ship_size_scale
	var tightest: float = INF
	for i: int in route.points.size():
		var reach: Vector2 = route.headings[i] * (length - width) * 0.5
		for spine: Vector2 in [route.points[i] - reach, route.points[i], route.points[i] + reach]:
			for obstacle: RockData in obstacles:
				var gap: float = spine.distance_to(obstacle.position) - obstacle.radius
				tightest = minf(tightest, gap)
	assert_gt(tightest, width * 0.5, "seed %d: hull spine too close" % layout_seed)


func test_every_obstacle_keeps_clear_of_the_lighthouse() -> void:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	for layout_seed: int in SEEDS:
		for obstacle: RockData in _layouts[layout_seed].obstacles():
			var gap: float = lamp.distance_to(obstacle.position) - obstacle.radius
			assert_gte(gap, BALANCE.hazard_lighthouse_clearance_px, "seed %d" % layout_seed)


func test_islands_keep_their_gap() -> void:
	for layout_seed: int in SEEDS:
		var islands: Array[IslandData] = _layouts[layout_seed].islands
		for i: int in islands.size():
			for j: int in range(i + 1, islands.size()):
				var apart: float = islands[i].land.position.distance_to(islands[j].land.position)
				var room: float = islands[i].extent() + islands[j].extent()
				assert_gte(apart, room + BALANCE.hazard_island_gap_px, "seed %d" % layout_seed)


func test_island_centres_are_inside_the_hazard_area() -> void:
	for layout_seed: int in SEEDS:
		for island: IslandData in _layouts[layout_seed].islands:
			assert_true(BALANCE.hazard_area_px.has_point(island.land.position))


# --- Nights that cannot be made fair ---


func test_route_off_screen_gives_no_layout() -> void:
	var schedule: NightSchedule = _straight_night(
		Vector2(-700.0, 0.0), Vector2(-700.0, 2000.0), Vector2(0.2, 0.8)
	)
	assert_null(HazardGenerator.try_generate(schedule, BALANCE, 1))


func test_window_on_an_off_screen_stretch_gives_no_layout() -> void:
	var schedule: NightSchedule = _straight_night(
		Vector2(-900.0, 900.0), Vector2(1500.0, 900.0), Vector2(0.0, 0.1)
	)
	assert_null(HazardGenerator.try_generate(schedule, BALANCE, 1))


func test_generate_gives_an_empty_fallback_layout_for_an_impossible_night() -> void:
	var schedule: NightSchedule = _straight_night(
		Vector2(-700.0, 0.0), Vector2(-700.0, 2000.0), Vector2(0.2, 0.8)
	)
	var layout: HazardLayout = HazardGenerator.generate(schedule, BALANCE, 7)
	assert_push_error("no island layout fits")
	assert_true(layout.used_fallback)
	assert_eq(layout.islands.size(), 0)
	assert_eq(layout.layout_seed, 7)


func test_generate_uses_the_fallback_seed_when_random_seeds_fail() -> void:
	# Three islands are too few for many seeds of this night, so those fail.
	var tight: Balance = BALANCE.duplicate()
	tight.hazard_layout_restarts = 0
	var schedule: NightSchedule = NIGHT.duplicate()
	schedule.island_count = Vector2i(3, 3)
	var failing: int = _find_seed(schedule, tight, false)
	var working: int = _find_seed(schedule, tight, true)
	assert_ne(failing, -1, "no failing seed found")
	assert_ne(working, -1, "no working seed found")
	schedule.fallback_seed = working
	var layout: HazardLayout = HazardGenerator.generate(schedule, tight, failing)
	assert_true(layout.used_fallback)
	assert_eq(layout.layout_seed, working)
	var direct: HazardLayout = HazardGenerator.try_generate(schedule, tight, working)
	assert_eq(_signature(layout), _signature(direct))


## The first seed from 1 up that does (or does not) give the night a layout, or -1.
func _find_seed(schedule: NightSchedule, b: Balance, wanted_to_work: bool) -> int:
	for layout_seed: int in range(1, 200):
		var works: bool = HazardGenerator.try_generate(schedule, b, layout_seed) != null
		if works == wanted_to_work:
			return layout_seed
	return -1


# --- Small rocks and single islands ---


func test_scatter_rocks_are_deterministic() -> void:
	var first: Array[RockData] = HazardGenerator.scatter_rocks(
		Vector2(300.0, 400.0), 60.0, _rng(5), BALANCE
	)
	var second: Array[RockData] = HazardGenerator.scatter_rocks(
		Vector2(300.0, 400.0), 60.0, _rng(5), BALANCE
	)
	assert_eq(first.size(), second.size())
	for i: int in first.size():
		assert_eq(first[i].position, second[i].position)
		assert_eq(first[i].radius, second[i].radius)


func test_scatter_rocks_ring_the_island_without_overlap() -> void:
	var centre: Vector2 = Vector2(300.0, 400.0)
	for layout_seed: int in SEEDS:
		var rocks: Array[RockData] = HazardGenerator.scatter_rocks(
			centre, 60.0, _rng(layout_seed), BALANCE
		)
		assert_lte(rocks.size(), BALANCE.rocks_per_island.y)
		_assert_rocks_spaced(rocks)
		for rock: RockData in rocks:
			var gap: float = centre.distance_to(rock.position) - 60.0 - rock.radius
			assert_between(gap, BALANCE.rock_gap_px.x - EPSILON, BALANCE.rock_gap_px.y + EPSILON)


func test_scatter_rocks_places_the_rolled_count_when_there_is_room() -> void:
	var roomy: Balance = BALANCE.duplicate()
	roomy.rocks_per_island = Vector2i(3, 3)
	roomy.rock_radius_px = Vector2(14.0, 14.0)
	roomy.rock_gap_px = Vector2(10.0, 10.0)
	var rocks: Array[RockData] = HazardGenerator.scatter_rocks(Vector2.ZERO, 60.0, _rng(3), roomy)
	assert_eq(rocks.size(), 3)


func test_scatter_rocks_leaves_out_rocks_that_find_no_room() -> void:
	var crowded: Balance = BALANCE.duplicate()
	crowded.rocks_per_island = Vector2i(50, 50)
	crowded.rock_radius_px = Vector2(24.0, 24.0)
	crowded.rock_gap_px = Vector2(8.0, 8.0)
	var rocks: Array[RockData] = HazardGenerator.scatter_rocks(Vector2.ZERO, 10.0, _rng(3), crowded)
	assert_between(rocks.size(), 1, 49)
	_assert_rocks_spaced(rocks)


func test_scatter_rocks_gives_none_when_none_are_wanted() -> void:
	var bare: Balance = BALANCE.duplicate()
	bare.rocks_per_island = Vector2i(0, 0)
	var rocks: Array[RockData] = HazardGenerator.scatter_rocks(Vector2.ZERO, 60.0, _rng(3), bare)
	assert_eq(rocks.size(), 0)


func test_make_island_is_centred_and_sized_from_balance() -> void:
	var centre: Vector2 = Vector2(500.0, 900.0)
	for layout_seed: int in SEEDS:
		var island: IslandData = HazardGenerator.make_island(centre, _rng(layout_seed), BALANCE)
		assert_eq(island.land.position, centre)
		assert_between(island.land.radius, BALANCE.island_radius_px.x, BALANCE.island_radius_px.y)
		assert_lte(island.rocks.size(), BALANCE.rocks_per_island.y)
		for rock: RockData in island.rocks:
			assert_gt(centre.distance_to(rock.position), island.land.radius + rock.radius)


func test_make_island_is_deterministic() -> void:
	var first: IslandData = HazardGenerator.make_island(Vector2.ZERO, _rng(9), BALANCE)
	var second: IslandData = HazardGenerator.make_island(Vector2.ZERO, _rng(9), BALANCE)
	assert_eq(first.land.radius, second.land.radius)
	assert_eq(first.shape_seed, second.shape_seed)
	assert_eq(first.rocks.size(), second.rocks.size())


func test_make_island_varies_with_the_seed() -> void:
	var shape_seeds: Dictionary = {}
	for layout_seed: int in SEEDS:
		var island: IslandData = HazardGenerator.make_island(
			Vector2.ZERO, _rng(layout_seed), BALANCE
		)
		shape_seeds[island.shape_seed] = true
	assert_gt(shape_seeds.size(), 1)


# --- Island and layout data ---


func test_move_by_moves_the_island_and_its_rocks_together() -> void:
	var island: IslandData = HazardGenerator.make_island(Vector2(100.0, 100.0), _rng(2), BALANCE)
	var before: Array[Vector2] = []
	for obstacle: RockData in island.obstacles():
		before.append(obstacle.position)
	island.move_by(Vector2(30.0, -20.0))
	var moved: Array[RockData] = island.obstacles()
	for i: int in moved.size():
		assert_eq(moved[i].position, before[i] + Vector2(30.0, -20.0))


func test_obstacles_list_the_island_first() -> void:
	var island: IslandData = HazardGenerator.make_island(Vector2.ZERO, _rng(2), BALANCE)
	assert_eq(island.obstacles().size(), island.rocks.size() + 1)
	assert_same(island.obstacles()[0], island.land)


func test_extent_reaches_the_farthest_rock_edge() -> void:
	var island: IslandData = IslandData.new(Vector2.ZERO, 50.0)
	assert_almost_eq(island.extent(), 50.0, EPSILON)
	island.rocks = [IslandData.circle(Vector2(80.0, 0.0), 20.0)]
	assert_almost_eq(island.extent(), 100.0, EPSILON)
	island.rocks = [IslandData.circle(Vector2(60.0, 0.0), 5.0)]
	assert_almost_eq(island.extent(), 65.0, EPSILON)


func test_layout_obstacles_gather_every_island_and_rock() -> void:
	for layout_seed: int in SEEDS:
		var layout: HazardLayout = _layouts[layout_seed]
		var expected: int = 0
		for island: IslandData in layout.islands:
			expected += 1 + island.rocks.size()
		assert_eq(layout.obstacles().size(), expected)


func test_one_island_layout_holds_one_bare_island() -> void:
	var layout: HazardLayout = HazardLayout.one_island(Vector2(10.0, 20.0), 40.0)
	assert_eq(layout.islands.size(), 1)
	assert_eq(layout.obstacles().size(), 1)
	assert_eq(layout.obstacles()[0].position, Vector2(10.0, 20.0))
	assert_eq(layout.obstacles()[0].radius, 40.0)
	assert_false(layout.used_fallback)


# --- Time for an unlit ship to wreck ---


func test_unlit_fill_time_is_infinite_without_obstacles() -> void:
	var schedule: NightSchedule = _straight_night(
		Vector2(0.0, 500.0), Vector2(800.0, 500.0), Vector2(0.2, 0.8)
	)
	var route: HazardGenerator.SampledRoute = HazardGenerator.sample_routes(schedule, BALANCE)[0]
	var none: Array[RockData] = []
	assert_eq(HazardGenerator.unlit_fill_time_s(route, none, BALANCE), INF)


func test_unlit_fill_time_past_an_island_matches_the_drive_plus_the_rise() -> void:
	var step_s: float = HazardGenerator.SAMPLE_STEP_PX / FISHING_BOAT.speed
	assert_almost_eq(_fill_time(60.0), _expected_fill_time(60.0), step_s)


func test_unlit_fill_time_grows_by_the_extra_seconds() -> void:
	var step_s: float = HazardGenerator.SAMPLE_STEP_PX / FISHING_BOAT.speed
	assert_almost_eq(_fill_time(60.0, 0.5), _expected_fill_time(60.0, 0.5), step_s)
	assert_gt(_fill_time(60.0, 0.5), _fill_time(60.0))


func test_unlit_fill_time_is_infinite_when_the_extra_seconds_outlast_the_island() -> void:
	assert_eq(_fill_time(60.0, 2.0), INF)


func test_unlit_fill_time_is_infinite_when_the_island_is_only_grazed() -> void:
	assert_eq(_fill_time(146.0), INF)


func test_unlit_fill_time_is_infinite_when_the_island_is_out_of_reach() -> void:
	assert_eq(_fill_time(400.0), INF)


func test_unlit_fill_time_counts_from_the_ship_appearing() -> void:
	var schedule: NightSchedule = _straight_night(
		Vector2(0.0, 500.0), Vector2(800.0, 500.0), Vector2(0.2, 0.8)
	)
	var route: HazardGenerator.SampledRoute = HazardGenerator.sample_routes(schedule, BALANCE)[0]
	assert_almost_eq(route.spawn_s, BALANCE.first_ship_delay_s, EPSILON)
	assert_eq(route.points.size(), 101)


# --- Storm sway ---


func test_a_storm_lays_out_the_same_islands_as_a_calm_night() -> void:
	var stormy: Balance = WeatherRules.apply(BALANCE, STORM)
	for layout_seed: int in STORM_SEEDS:
		var calm: HazardLayout = HazardGenerator.generate(NIGHT, BALANCE, layout_seed)
		var storm: HazardLayout = HazardGenerator.generate(NIGHT, stormy, layout_seed)
		assert_eq(_signature(storm), _signature(calm), "seed %d" % layout_seed)


## Sails every ship of the fixture night unlit, swaying as in a storm, through a layout.
## Returns the smallest gap any hull spine kept from a rock edge, as a share of half its
## width, and fails if a ship did not wreck before the night ended.
func _sail_swaying(obstacles: Array[RockData], b: Balance, layout_seed: int) -> float:
	var tightest: float = INF
	for index: int in NIGHT.ships.size():
		var spawn: ShipSpawn = NIGHT.ships[index]
		var path: Path2D = Path2D.new()
		path.curve = spawn.route
		add_child_autofree(path)
		var ship: Ship = SHIP_SCENE.instantiate()
		path.add_child(ship)
		ship.setup(spawn.ship_type, b, null, ShipRules.sway_phase(index))
		ship.set_physics_process(false)
		var body: Node2D = ship.get_node("Body")
		var half_width: float = spawn.ship_type.width_px * b.ship_size_scale * 0.5
		var spine: float = (spawn.ship_type.length_px * b.ship_size_scale - half_width * 2.0) * 0.5
		var time_s: float = b.first_ship_delay_s + spawn.delay_after_first_s
		while not ship.is_wrecked() and not ship.is_queued_for_deletion():
			ship.step_night(SAIL_DELTA, false, obstacles)
			ship._physics_process(SAIL_DELTA)
			time_s += SAIL_DELTA
			var centre: Vector2 = ship.transform * body.position
			var along: Vector2 = ship.transform.x.normalized() * spine
			for point: Vector2 in [centre - along, centre, centre + along]:
				for obstacle: RockData in obstacles:
					var gap: float = point.distance_to(obstacle.position) - obstacle.radius
					tightest = minf(tightest, gap / half_width)
		assert_true(ship.is_wrecked(), "seed %d ship %d wrecks" % [layout_seed, index])
		assert_lt(time_s, b.night_duration_s, "seed %d ship %d in time" % [layout_seed, index])
	return tightest


func test_a_swaying_unlit_ship_keeps_its_hull_clear_and_still_wrecks() -> void:
	var stormy: Balance = WeatherRules.apply(BALANCE, STORM)
	for layout_seed: int in STORM_SEEDS:
		var obstacles: Array[RockData] = (
			HazardGenerator.generate(NIGHT, stormy, layout_seed).obstacles()
		)
		assert_gt(_sail_swaying(obstacles, stormy, layout_seed), 1.0, "seed %d" % layout_seed)
