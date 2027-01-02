extends GutTest
## Tests for NightVariants: mirrored nights, nights with extra ships, and which days mirror.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const NIGHT: NightSchedule = preload("res://tests/fixtures/night_hazards.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const WIDTH_PX: float = 1080.0
const EPSILON: float = 0.001
const MANY_SEEDS: int = 2000


func _curve() -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	curve.add_point(Vector2(-60.0, 900.0), Vector2.ZERO, Vector2(120.0, -40.0))
	curve.add_point(Vector2(300.0, 700.0), Vector2(-80.0, 30.0), Vector2(90.0, -20.0))
	curve.add_point(Vector2(1140.0, 500.0), Vector2(-50.0, 10.0), Vector2.ZERO)
	return curve


func _points(curve: Curve2D) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i: int in curve.point_count:
		found.append(curve.get_point_position(i))
		found.append(curve.get_point_in(i))
		found.append(curve.get_point_out(i))
	return found


func test_mirror_curve_flips_points_and_handles() -> void:
	var curve: Curve2D = _curve()
	var flipped: Curve2D = NightVariants.mirror_curve(curve, WIDTH_PX)
	assert_eq(flipped.point_count, curve.point_count)
	for i: int in curve.point_count:
		var at: Vector2 = curve.get_point_position(i)
		assert_almost_eq(
			flipped.get_point_position(i), Vector2(WIDTH_PX - at.x, at.y), Vector2.ONE * EPSILON
		)
		var handle_in: Vector2 = curve.get_point_in(i)
		var handle_out: Vector2 = curve.get_point_out(i)
		assert_almost_eq(
			flipped.get_point_in(i), Vector2(-handle_in.x, handle_in.y), Vector2.ONE * EPSILON
		)
		assert_almost_eq(
			flipped.get_point_out(i), Vector2(-handle_out.x, handle_out.y), Vector2.ONE * EPSILON
		)


func test_a_mirrored_route_is_the_same_shape_on_the_other_side() -> void:
	var curve: Curve2D = _curve()
	var flipped: Curve2D = NightVariants.mirror_curve(curve, WIDTH_PX)
	assert_almost_eq(flipped.get_baked_length(), curve.get_baked_length(), 1.0)
	var half: float = curve.get_baked_length() * 0.5
	var original: Vector2 = curve.sample_baked(half, true)
	var mirrored: Vector2 = flipped.sample_baked(half, true)
	assert_almost_eq(mirrored, Vector2(WIDTH_PX - original.x, original.y), Vector2.ONE)


func test_mirroring_twice_gives_the_original_points() -> void:
	var curve: Curve2D = _curve()
	var twice: Curve2D = NightVariants.mirror_curve(
		NightVariants.mirror_curve(curve, WIDTH_PX), WIDTH_PX
	)
	var expected: Array[Vector2] = _points(curve)
	var got: Array[Vector2] = _points(twice)
	for i: int in expected.size():
		assert_almost_eq(got[i], expected[i], Vector2.ONE * EPSILON)


func test_a_mirrored_night_keeps_its_ships_and_windows_and_gets_its_own_id() -> void:
	var mirrored: NightSchedule = NightVariants.mirrored(NIGHT, WIDTH_PX)
	assert_eq(mirrored.id, NIGHT.id + "~mirror")
	assert_eq(mirrored.ships.size(), NIGHT.ships.size())
	assert_eq(mirrored.island_count, NIGHT.island_count)
	assert_eq(mirrored.fallback_seed, NIGHT.fallback_seed)
	assert_eq(mirrored.first_day, NIGHT.first_day)
	assert_eq(mirrored.last_day, NIGHT.last_day)
	for i: int in NIGHT.ships.size():
		var spawn: ShipSpawn = NIGHT.ships[i]
		var flipped: ShipSpawn = mirrored.ships[i]
		assert_same(flipped.ship_type, spawn.ship_type, "ship types are shared content")
		assert_eq(flipped.hazard_window, spawn.hazard_window)
		assert_eq(flipped.delay_after_first_s, spawn.delay_after_first_s)
		var start: Vector2 = spawn.route.get_point_position(0)
		assert_almost_eq(
			flipped.route.get_point_position(0),
			Vector2(WIDTH_PX - start.x, start.y),
			Vector2.ONE * EPSILON
		)


func test_mirroring_leaves_the_original_night_untouched() -> void:
	var before: Array = []
	for spawn: ShipSpawn in NIGHT.ships:
		before.append(_points(spawn.route))
	var id_before: String = NIGHT.id
	var mirrored: NightSchedule = NightVariants.mirrored(NIGHT, WIDTH_PX)
	mirrored.ships[0].route.set_point_position(0, Vector2(12345.0, 0.0))
	mirrored.ships[0].hazard_window = Vector2(0.0, 1.0)
	assert_eq(NIGHT.id, id_before)
	assert_ne(mirrored.ships, NIGHT.ships)
	for i: int in NIGHT.ships.size():
		assert_ne(mirrored.ships[i], NIGHT.ships[i])
		assert_ne(mirrored.ships[i].route, NIGHT.ships[i].route)
		assert_eq(_points(NIGHT.ships[i].route), before[i])
	assert_ne(NIGHT.ships[0].hazard_window, Vector2(0.0, 1.0))


func test_with_extras_adds_copies_of_the_ships_after_the_night_own() -> void:
	var extra: ShipSpawn = ShipSpawn.new()
	extra.ship_type = FISHING_BOAT
	extra.route = _curve()
	extra.delay_after_first_s = 30.0
	var extras: Array[ShipSpawn] = [extra]
	var size_before: int = NIGHT.ships.size()
	var bigger: NightSchedule = NightVariants.with_extras(NIGHT, extras)
	assert_eq(bigger.ships.size(), size_before + 1)
	assert_eq(NIGHT.ships.size(), size_before, "the night itself gains nothing")
	assert_eq(bigger.id, NIGHT.id)
	var added: ShipSpawn = bigger.ships[size_before]
	assert_ne(added, extra)
	assert_eq(added.delay_after_first_s, 30.0)
	assert_eq(_points(added.route), _points(extra.route))
	added.route.set_point_position(0, Vector2.ZERO)
	assert_ne(extra.route.get_point_position(0), Vector2.ZERO)
	for i: int in size_before:
		assert_ne(bigger.ships[i].route, NIGHT.ships[i].route)


func test_is_mirrored_is_the_same_for_the_same_day_and_seed() -> void:
	for run_seed: int in [0, 1, 7, 123456]:
		for day: int in range(1, 31):
			var first: bool = NightVariants.is_mirrored(day, run_seed, BALANCE)
			assert_eq(NightVariants.is_mirrored(day, run_seed, BALANCE), first)


func test_about_half_the_nights_are_mirrored() -> void:
	var mirrored: int = 0
	for run_seed: int in MANY_SEEDS:
		if NightVariants.is_mirrored(5, run_seed, BALANCE):
			mirrored += 1
	var ratio: float = float(mirrored) / MANY_SEEDS
	assert_between(ratio, BALANCE.night_mirror_chance - 0.05, BALANCE.night_mirror_chance + 0.05)


func test_no_chance_never_mirrors_and_full_chance_always_does() -> void:
	var never: Balance = BALANCE.duplicate() as Balance
	never.night_mirror_chance = 0.0
	var always: Balance = BALANCE.duplicate() as Balance
	always.night_mirror_chance = 1.0
	for day: int in range(1, 31):
		assert_false(NightVariants.is_mirrored(day, 3, never))
		assert_true(NightVariants.is_mirrored(day, 3, always))


func _spawn(type: ShipType, delay_s: float, route: Curve2D = null) -> ShipSpawn:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = type
	spawn.delay_after_first_s = delay_s
	spawn.route = route
	spawn.hazard_window = Vector2(0.3, 0.6)
	return spawn


func _slow_boat() -> ShipType:
	var boat: ShipType = FISHING_BOAT.duplicate() as ShipType
	boat.id = "slow_boat"
	boat.speed = 30.0
	return boat


func _night(ships: Array[ShipSpawn]) -> NightSchedule:
	var night: NightSchedule = NightSchedule.new()
	night.id = "lanes"
	night.ships = ships
	return night


func test_a_follower_trails_the_first_small_ship_on_its_lane() -> void:
	var lead: ShipSpawn = _spawn(FISHING_BOAT, 2.0, _curve())
	var night: NightSchedule = _night([_spawn(FISHING_BOAT, 8.0, _curve().duplicate()), lead])
	night.ships[0].route.set_point_position(0, Vector2(-60.0, 1500.0))
	var follower: ShipSpawn = _spawn(_slow_boat(), 6.0)
	assert_same(NightVariants.follow_lead(night, follower, BALANCE), lead)
	var with_follower: NightSchedule = NightVariants.with_follower(night, follower, BALANCE)
	assert_eq(with_follower.ships.size(), 3)
	assert_eq(night.ships.size(), 2, "the night itself is untouched")
	var trailing: ShipSpawn = with_follower.ships[2]
	assert_eq(_points(trailing.route), _points(lead.route))
	assert_eq(trailing.hazard_window, lead.hazard_window)
	assert_almost_eq(trailing.delay_after_first_s, 8.0, EPSILON)
	assert_null(follower.route, "the follower it was given is untouched")


func test_a_follower_never_trails_a_lane_a_faster_ship_would_catch_it_on() -> void:
	var first: ShipSpawn = _spawn(FISHING_BOAT, 0.0, _curve())
	var catching: ShipSpawn = _spawn(FISHING_BOAT, 10.0, _curve())
	var follower: ShipSpawn = _spawn(_slow_boat(), 6.0)
	var night: NightSchedule = _night([first, catching])
	assert_same(NightVariants.follow_lead(night, follower, BALANCE), catching, "not first")
	var far_behind: ShipSpawn = _spawn(FISHING_BOAT, 60.0, _curve())
	assert_same(NightVariants.follow_lead(_night([first, far_behind]), follower, BALANCE), first)


func test_a_follower_never_trails_a_ship_of_another_size_or_that_fears_no_rocks() -> void:
	var big: ShipType = FISHING_BOAT.duplicate() as ShipType
	big.size = ShipType.Size.LARGE
	var fearless: ShipType = FISHING_BOAT.duplicate() as ShipType
	fearless.danger_rate_multiplier = 0.0
	var night: NightSchedule = _night([_spawn(big, 0.0, _curve()), _spawn(fearless, 1.0, _curve())])
	var follower: ShipSpawn = _spawn(_slow_boat(), 6.0)
	assert_null(NightVariants.follow_lead(night, follower, BALANCE))
	assert_same(NightVariants.with_follower(night, follower, BALANCE), night)


func test_a_follower_never_trails_a_lane_it_could_not_finish_before_the_night_ends() -> void:
	var late: ShipSpawn = _spawn(FISHING_BOAT, BALANCE.night_duration_s - 20.0, _curve())
	var follower: ShipSpawn = _spawn(_slow_boat(), 6.0)
	assert_null(NightVariants.follow_lead(_night([late]), follower, BALANCE))
