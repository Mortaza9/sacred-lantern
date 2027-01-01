extends GutTest
## Checks every shipped weather's visitor (the ghost ship in fog) against the nights it can
## join: it must never stop their islands from being laid out, keep its hull clear of them,
## sail from off screen to off screen, come before the last real ship, and pass within the
## beam's reach so it can be seen. It reads data/ on purpose, as the other content tests do.

const BALANCE: Balance = preload("res://data/balance.tres")
const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const NIGHTS_DIR: String = "res://data/nights"
const WEATHER_DIR: String = "res://data/weather"
const REPAIRS_DIR: String = "res://data/repairs"
## Layout seeds checked for each night the visitor joins, as the nights' own content tests
## check mirrored nights.
const FEW_SEEDS: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
## Fewer with a damaged lens on top, as it adds a full set of layouts.
const DAMAGED_SEEDS: Array[int] = [0, 1, 2, 3]
## The visitor appears at least this long before the last real ship, so it is on the sea
## while the night still runs.
const LEAD_S: float = 10.0
## Viewport sizes in world pixels for 9:16 and 9:21 phones.
const PHONE_VIEWS: Array[Vector2] = [Vector2(1080.0, 1920.0), Vector2(1080.0, 2520.0)]
const SAMPLE_STEP_PX: float = 8.0


func _visitor_weathers() -> Array[Weather]:
	var found: Array[Weather] = []
	for resource: Resource in ContentLoader.load_all(WEATHER_DIR):
		var weather: Weather = resource as Weather
		if weather != null and weather.visitor != null:
			found.append(weather)
	return found


## Every written night that can be played on a day the weather's visitor can come, with the
## visitor added, as written and mirrored when it may be, as GameState.tonight() makes them.
func _nights_with(weather: Weather) -> Array[NightSchedule]:
	var width_px: float = 2.0 * NightRules.lighthouse_position(BALANCE, NightRules.base_size()).x
	var first: int = maxi(weather.first_day, weather.visitor_first_day)
	var found: Array[NightSchedule] = []
	for resource: Resource in ContentLoader.load_all(NIGHTS_DIR):
		var night: NightSchedule = resource as NightSchedule
		if night == null or not _covers_from(night, first):
			continue
		var with_visitor: NightSchedule = NightVariants.with_extras(night, [weather.visitor])
		found.append(with_visitor)
		if night.can_mirror:
			found.append(NightVariants.mirrored(with_visitor, width_px))
	return found


## True when the night can be played on some day from first_day on. Days past the cap play
## the cap day's nights.
func _covers_from(night: NightSchedule, first_day: int) -> bool:
	for day: int in range(first_day, maxi(first_day, BALANCE.difficulty_cap_day) + 1):
		if night.covers_day(day):
			return true
	return false


## The weather's tuning, and the same with every part that shortens the beam damaged.
func _damaged(weather: Weather) -> Balance:
	var parts: Array[RepairPart] = []
	var ids: Array[String] = []
	for resource: Resource in ContentLoader.load_all(REPAIRS_DIR):
		var part: RepairPart = resource as RepairPart
		if part != null and part.stat == "beam_range_ratio":
			parts.append(part)
			ids.append(part.id)
	return WeatherRules.apply(RepairRules.apply(BALANCE, parts, ids), weather)


func _visitor_of(night: NightSchedule) -> ShipSpawn:
	return night.ships[night.ships.size() - 1]


func _screen(view_size: Vector2) -> PackedVector2Array:
	var camera: NightCamera = NightCamera.fit(view_size, NightRules.base_size(), BALANCE)
	return NightRules.view_with_rise(camera.view_polygon(), BALANCE.ship_rise_margin_px)


func _points(route: Curve2D) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var length: float = route.get_baked_length()
	for i: int in ceili(length / SAMPLE_STEP_PX) + 1:
		points.append(route.sample_baked(minf(i * SAMPLE_STEP_PX, length), true))
	return points


func test_some_weather_brings_a_visitor_that_is_one() -> void:
	var weathers: Array[Weather] = _visitor_weathers()
	assert_false(weathers.is_empty(), "the ghost ship visits in fog")
	for weather: Weather in weathers:
		var type: ShipType = weather.visitor.ship_type
		assert_true(type.is_visitor, "%s brings %s" % [weather.id, type.id])
		assert_true(ShipRules.is_rock_immune(type), type.id)
		assert_false(type.sighting_decoration.is_empty(), type.id)
		assert_not_null(type.look.sighted_sound, "%s has a sound when sighted" % type.id)
		assert_false(_nights_with(weather).is_empty(), "%s joins some night" % weather.id)


func test_nights_with_the_visitor_are_laid_out_without_the_fallback() -> void:
	for weather: Weather in _visitor_weathers():
		var plain: Balance = WeatherRules.apply(BALANCE, weather)
		var damaged: Balance = _damaged(weather)
		for night: NightSchedule in _nights_with(weather):
			for b: Balance in [plain, damaged]:
				var layout: HazardLayout = HazardGenerator.try_generate(
					night, b, night.fallback_seed
				)
				assert_not_null(layout, "%s fallback seed in %s" % [night.id, weather.id])
			for layout_seed: int in FEW_SEEDS:
				var layout: HazardLayout = HazardGenerator.generate(night, plain, layout_seed)
				assert_false(layout.used_fallback, "%s seed %d" % [night.id, layout_seed])
				_assert_hull_clear(night, layout, "%s seed %d" % [night.id, layout_seed])
			for layout_seed: int in DAMAGED_SEEDS:
				var weak: HazardLayout = HazardGenerator.generate(night, damaged, layout_seed)
				assert_false(weak.used_fallback, "%s seed %d, lens" % [night.id, layout_seed])


func _assert_hull_clear(night: NightSchedule, layout: HazardLayout, label: String) -> void:
	var visitor: ShipSpawn = _visitor_of(night)
	var half_width: float = visitor.ship_type.width_px * BALANCE.ship_size_scale * 0.5
	var gap: float = INF
	for point: Vector2 in _points(visitor.route):
		for rock: RockData in layout.obstacles():
			gap = minf(gap, point.distance_to(rock.position) - rock.radius)
	assert_gt(gap, half_width, label + " visitor hull")


func test_the_visitor_comes_well_before_the_last_real_ship() -> void:
	for weather: Weather in _visitor_weathers():
		for night: NightSchedule in _nights_with(weather):
			var last: float = 0.0
			for spawn: ShipSpawn in night.ships:
				if ShipRules.counts_for_night(spawn.ship_type):
					last = maxf(last, spawn.delay_after_first_s)
			var visit: float = weather.visitor.delay_after_first_s
			assert_lte(visit + LEAD_S, last, "%s in %s" % [weather.id, night.id])


func test_the_visitor_sails_from_off_screen_to_off_screen_below_the_horizon() -> void:
	for weather: Weather in _visitor_weathers():
		var visitor: ShipSpawn = weather.visitor
		var reach: float = visitor.ship_type.length_px * BALANCE.ship_size_scale * 0.5
		var route: Curve2D = visitor.route
		var ends: Array[Vector2] = [
			route.get_point_position(0), route.get_point_position(route.point_count - 1)
		]
		for view_size: Vector2 in PHONE_VIEWS:
			for at: Vector2 in ends:
				var label: String = "%s %s at %s" % [weather.id, view_size, at]
				assert_false(NightRules.is_in_view(at, reach, _screen(view_size)), label)
		for point: Vector2 in _points(route):
			assert_gte(point.y, BALANCE.horizon_px, weather.id)


func test_the_visitor_keeps_clear_of_the_lighthouse() -> void:
	var lighthouse: Node2D = LIGHTHOUSE_SCENE.instantiate()
	var origin: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var outlines: Array[PackedVector2Array] = []
	for node_name: String in ["Island", "Tower"]:
		var shape: Polygon2D = lighthouse.get_node(node_name)
		outlines.append(Transform2D(0.0, origin) * shape.polygon)
	lighthouse.free()
	for weather: Weather in _visitor_weathers():
		for point: Vector2 in _points(weather.visitor.route):
			for outline: PackedVector2Array in outlines:
				assert_false(Geometry2D.is_point_in_polygon(point, outline), weather.id)


## The beam in this weather reaches the visitor's hull somewhere on its route, so it can be
## sighted.
func test_the_visitor_passes_within_the_weather_beam_reach() -> void:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	for weather: Weather in _visitor_weathers():
		var range_px: float = WeatherRules.apply(BALANCE, weather).beam_range_ratio
		range_px *= NightRules.base_size().y
		var half_width: float = weather.visitor.ship_type.width_px * BALANCE.ship_size_scale * 0.5
		var nearest: float = INF
		for point: Vector2 in _points(weather.visitor.route):
			nearest = minf(nearest, point.distance_to(lamp) - half_width)
		assert_lt(nearest, range_px, weather.id)
