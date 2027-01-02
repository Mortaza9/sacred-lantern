# gdlint: disable=max-public-methods
extends GutTest
## Checks every hand-written night in data/nights against the rules its routes must follow,
## with the islands of many random layouts. It runs on the shipped data/balance.tres on
## purpose: a failure after tuning means the tune broke one of these rules. Change the tune,
## or agree a SPEC change with the user.

const BALANCE: Balance = preload("res://data/balance.tres")
const LOOK: Visuals = preload("res://data/visuals.tres")
const DAY1_NIGHT: NightSchedule = preload("res://data/nights/night_day1.tres")
const HARDER_NIGHT: NightSchedule = preload("res://data/nights/night_harder.tres")
const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const NIGHTS_DIR: String = "res://data/nights"
const WEATHER_DIR: String = "res://data/weather"
const REPAIRS_DIR: String = "res://data/repairs"
const SHIPS_DIR: String = "res://data/ships"
## Ships an event sends sail only on the nights it comes, not in the written nights.
const EVENTS_DIR: String = "res://data/events"
const FERRY: ShipType = preload("res://data/ships/ferry.tres")
## Ferries come in pairs: each sails a few seconds from another ferry on the same or a
## neighbouring route (SPEC ship types).
const PAIR_MIN_GAP_S: float = 2.0
const PAIR_MAX_GAP_S: float = 4.0
## How far apart the two ferries of a pair may start.
const PAIR_START_PX: float = 200.0
## The last day the content is checked for: past the difficulty cap every day repeats it.
const LAST_DAY: int = 40
const DELTA: float = 1.0 / 60.0
## Distance between the points checked along a route.
const SAMPLE_STEP_PX: float = 4.0
## Viewport sizes in world pixels for 9:16 and 9:21 phones and a 3:4 tablet.
const PHONE_VIEWS: Array[Vector2] = [Vector2(1080.0, 1920.0), Vector2(1080.0, 2520.0)]
const TABLET_VIEW: Vector2 = Vector2(1440.0, 1920.0)
## The shortest time with two ships in danger that counts as a moment for the player.
const MIN_PAIR_WINDOW_S: float = 3.0
## Layout seeds for the quick geometry checks, and for the slower ones that sail ships.
const SEEDS: Array[int] = [
	0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24
]
const FEW_SEEDS: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
## Layout seeds for the pacing check of every night.
const PAIR_SEEDS: Array[int] = [0, 1, 2]
## Step for sailing swaying ships: coarser than DELTA, as it sails every ship of a night.
const SWAY_DELTA: float = 1.0 / 30.0

## Layouts already made, by night id, beam reach and seed, as making one takes a few
## milliseconds. A layout depends on the beam's reach and nothing else a weather or a
## damaged part changes, so a storm night shares the clear night's layouts.
var _layouts: Dictionary = {}


## A weather, maybe with a damaged part on top, as a night can be played: the tuning its
## islands are placed for, and the first day it can come.
class Condition:
	var label: String = ""
	var balance: Balance
	var first_day: int = 1
	var weather: Weather


func _nights() -> Array[NightSchedule]:
	var nights: Array[NightSchedule] = []
	for file: String in DirAccess.get_files_at(NIGHTS_DIR):
		if file.ends_with(".tres"):
			nights.append(load(NIGHTS_DIR.path_join(file)))
	return nights


## Every night as it can be played: as written, and mirrored when it may be.
func _variants() -> Array[NightSchedule]:
	var width_px: float = 2.0 * NightRules.lighthouse_position(BALANCE, NightRules.base_size()).x
	var found: Array[NightSchedule] = []
	for night: NightSchedule in _nights():
		found.append(night)
		if night.can_mirror:
			found.append(NightVariants.mirrored(night, width_px))
	return found


## Layout seeds a night is checked with: fewer for a mirrored copy, whose routes are the same
## shape, so the checks do not take twice as long.
func _seeds(night: NightSchedule) -> Array[int]:
	return FEW_SEEDS if night.id.ends_with(NightVariants.MIRROR_SUFFIX) else SEEDS


## A night's layout for a seed and tuning, as the game would place it.
func _layout(night: NightSchedule, layout_seed: int, b: Balance = BALANCE) -> HazardLayout:
	var key: String = "%s/%.5f/%d" % [night.id, b.beam_range_ratio, layout_seed]
	if not _layouts.has(key):
		_layouts[key] = HazardGenerator.generate(night, b, layout_seed)
	return _layouts[key]


## Every island and rock of a night's layout for a seed, as the game would place them.
func _obstacles(night: NightSchedule, layout_seed: int) -> Array[RockData]:
	return _layout(night, layout_seed).obstacles()


## False for a ship that rocks cannot harm, such as a smuggler: it needs no island.
func _fears_rocks(spawn: ShipSpawn) -> bool:
	return not ShipRules.is_rock_immune(spawn.ship_type)


## Every shipped weather that shortens the beam or sways ships.
func _weathers() -> Array[Weather]:
	var found: Array[Weather] = []
	for resource: Resource in ContentLoader.load_all(WEATHER_DIR):
		var weather: Weather = resource as Weather
		if weather == null:
			continue
		if weather.beam_range_multiplier < 1.0 or weather.sway_px > 0.0:
			found.append(weather)
	return found


## Every shipped weather that sways ships.
func _swaying_weathers() -> Array[Weather]:
	var found: Array[Weather] = []
	for weather: Weather in _weathers():
		if weather.sway_px > 0.0:
			found.append(weather)
	return found


## The nights that can be played on a day when this weather may come, as the planner picks
## them: days past the cap play the cap day's nights.
func _nights_in(weather: Weather) -> Array[NightSchedule]:
	return _nights_from(weather.first_day)


## The nights, as they can be played, that cover some day from first_day on.
func _nights_from(first_day: int) -> Array[NightSchedule]:
	var found: Array[NightSchedule] = []
	for night: NightSchedule in _variants():
		for day: int in range(first_day, BALANCE.difficulty_cap_day + 1):
			if night.covers_day(day) and not night in found:
				found.append(night)
	return found


## The first day a part can be damaged: the day after the first storm can come.
func _first_damage_day() -> int:
	var first: int = 0
	for resource: Resource in ContentLoader.load_all(WEATHER_DIR):
		var weather: Weather = resource as Weather
		if weather != null and weather.damage_count.y > 0:
			first = weather.first_day + 1 if first == 0 else mini(first, weather.first_day + 1)
	return first


## Every shipped part whose damage shortens the beam.
func _beam_parts() -> Array[RepairPart]:
	var found: Array[RepairPart] = []
	for resource: Resource in ContentLoader.load_all(REPAIRS_DIR):
		var part: RepairPart = resource as RepairPart
		if part != null and part.stat == "beam_range_ratio":
			found.append(part)
	return found


func _condition(label: String, b: Balance, first_day: int, w: Weather) -> Condition:
	var condition: Condition = Condition.new()
	condition.label = label
	condition.balance = b
	condition.first_day = first_day
	condition.weather = w
	return condition


## Every way a night can be played with a shorter beam or swaying ships: each such weather,
## and from the first day storms can damage the lighthouse, each part that shortens the beam
## on its own and under each weather that shortens it too. With every_combination false, only
## the shortest beam a damaged part can give is kept: islands that fit it fit the others.
func _conditions(every_combination: bool = true) -> Array[Condition]:
	var found: Array[Condition] = []
	var weathers: Array[Weather] = _weathers()
	for weather: Weather in weathers:
		found.append(
			_condition(weather.id, WeatherRules.apply(BALANCE, weather), weather.first_day, weather)
		)
	var damage_day: int = _first_damage_day()
	if damage_day == 0:
		return found
	var damaged: Array[Condition] = []
	for part: RepairPart in _beam_parts():
		var weak: Balance = RepairRules.apply(BALANCE, _beam_parts(), [part.id])
		damaged.append(_condition(part.id, weak, damage_day, null))
		for weather: Weather in weathers:
			if weather.beam_range_multiplier >= 1.0:
				continue
			var label: String = "%s with damaged %s" % [weather.id, part.id]
			var first_day: int = maxi(weather.first_day, damage_day)
			damaged.append(_condition(label, WeatherRules.apply(weak, weather), first_day, weather))
	if every_combination or damaged.is_empty():
		found.append_array(damaged)
		return found
	var shortest: Condition = damaged[0]
	for condition: Condition in damaged:
		if condition.balance.beam_range_ratio < shortest.balance.beam_range_ratio:
			shortest = condition
	found.append(shortest)
	return found


## The nights, as they can be played, that can come in this condition.
func _nights_for(condition: Condition) -> Array[NightSchedule]:
	return _nights_from(condition.first_day)


## Every island and rock of a night's layout for a seed, placed for the condition's beam as
## GameState.begin_night does.
func _condition_obstacles(
	night: NightSchedule, condition: Condition, layout_seed: int
) -> Array[RockData]:
	return _layout(night, layout_seed, condition.balance).obstacles()


## Every island and rock of a night's layout for a seed, placed for the weather's beam as
## GameState.begin_night does.
func _weather_obstacles(
	night: NightSchedule, weather: Weather, layout_seed: int
) -> Array[RockData]:
	return _layout(night, layout_seed, WeatherRules.apply(BALANCE, weather)).obstacles()


func _label(night: NightSchedule, layout_seed: int, i: int) -> String:
	return "%s seed %d ship %d" % [night.id, layout_seed, i]


## Position and heading every few pixels along a route.
func _samples(route: Curve2D) -> Array[Transform2D]:
	var samples: Array[Transform2D] = []
	var length: float = route.get_baked_length()
	for i: int in ceili(length / SAMPLE_STEP_PX) + 1:
		samples.append(route.sample_baked_with_rotation(minf(i * SAMPLE_STEP_PX, length), true))
	return samples


## The island and tower outlines in play world coordinates.
func _lighthouse_outlines() -> Array[PackedVector2Array]:
	var lighthouse: Node2D = LIGHTHOUSE_SCENE.instantiate()
	var origin: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var outlines: Array[PackedVector2Array] = []
	for node_name: String in ["Island", "Tower"]:
		var shape: Polygon2D = lighthouse.get_node(node_name)
		outlines.append(Transform2D(0.0, origin) * shape.polygon)
	lighthouse.free()
	return outlines


## Length and width of the hull as it is drawn and as the beam detects it.
func _drawn(type: ShipType) -> Vector2:
	return Vector2(type.length_px, type.width_px) * BALANCE.ship_size_scale


## The two ends and the middle of the ship's centre line, which is half a width inside the hull.
func _spine(at: Transform2D, type: ShipType) -> PackedVector2Array:
	var reach: Vector2 = at.x * (_drawn(type).x - _drawn(type).y) * 0.5
	return PackedVector2Array([at.origin - reach, at.origin, at.origin + reach])


func _distance_to_outline(point: Vector2, outline: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(point, outline):
		return 0.0
	var nearest: float = INF
	for i: int in outline.size():
		var on_edge: Vector2 = Geometry2D.get_closest_point_to_segment(
			point, outline[i], outline[(i + 1) % outline.size()]
		)
		nearest = minf(nearest, point.distance_to(on_edge))
	return nearest


func _is_in_any_zone(point: Vector2, obstacles: Array[RockData], type: ShipType) -> bool:
	return NightRules.find_near_rock(point, obstacles, type.length_px, BALANCE) != null


func _seconds_in_zones(obstacles: Array[RockData], spawn: ShipSpawn) -> float:
	var inside: int = 0
	for at: Transform2D in _samples(spawn.route):
		if _is_in_any_zone(at.origin, obstacles, spawn.ship_type):
			inside += 1
	return inside * SAMPLE_STEP_PX / spawn.ship_type.speed


func _all_views() -> Array[Vector2]:
	return PHONE_VIEWS + ([TABLET_VIEW] as Array[Vector2])


## Sideways offsets a ship can have from avoiding rocks, including none.
func _offsets() -> Array[float]:
	var most: float = BALANCE.avoid_offset_max_px
	return [-most, -most * 0.5, 0.0, most * 0.5, most]


## What a screen of this size shows, grown for tall ships sinking past its bottom edge.
func _screen(view_size: Vector2) -> PackedVector2Array:
	var camera: NightCamera = NightCamera.fit(view_size, NightRules.base_size(), BALANCE)
	return NightRules.view_with_rise(camera.view_polygon(), BALANCE.ship_rise_margin_px)


## Whether each sample of a route shows on a screen, with the ship held at one offset.
func _visibility(spawn: ShipSpawn, view_size: Vector2, offset: float) -> Array[bool]:
	var view: PackedVector2Array = _screen(view_size)
	var reach: float = _drawn(spawn.ship_type).x * 0.5 + BALANCE.ring_padding_px
	var shown: Array[bool] = []
	for at: Transform2D in _samples(spawn.route):
		shown.append(NightRules.is_in_view(at.origin + at.y * offset, reach, view))
	return shown


## The time of night at which a ship on its route has left the screen.
func _left_screen_at_s(spawn: ShipSpawn, view_size: Vector2, offset: float) -> float:
	var shown: Array[bool] = _visibility(spawn, view_size, offset)
	var gone: int = shown.rfind(true) + 1
	var distance: float = minf(gone * SAMPLE_STEP_PX, spawn.route.get_baked_length())
	var spawn_s: float = BALANCE.first_ship_delay_s + spawn.delay_after_first_s
	return spawn_s + distance / spawn.ship_type.speed


## Where an unlit ship is at a time of night, if it is inside a danger zone then, else INF.
## A ship that rocks cannot harm is never in danger.
func _point_in_zone_at(obstacles: Array[RockData], spawn: ShipSpawn, time_s: float) -> Vector2:
	var sailed_s: float = time_s - BALANCE.first_ship_delay_s - spawn.delay_after_first_s
	var distance: float = sailed_s * spawn.ship_type.speed
	if not _fears_rocks(spawn) or distance < 0.0 or distance > spawn.route.get_baked_length():
		return Vector2.INF
	var point: Vector2 = spawn.route.sample_baked(distance, true)
	return point if _is_in_any_zone(point, obstacles, spawn.ship_type) else Vector2.INF


## True when two ships are in danger too far apart for one aim of the beam to cover.
func _needs_two_aims(night: NightSchedule, obstacles: Array[RockData], time_s: float) -> bool:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var bearings: Array[float] = []
	for spawn: ShipSpawn in night.ships:
		var point: Vector2 = _point_in_zone_at(obstacles, spawn, time_s)
		if point == Vector2.INF:
			continue
		var bearing: float = (point - lamp).angle()
		for other: float in bearings:
			if absf(angle_difference(other, bearing)) > deg_to_rad(BALANCE.beam_angle_deg):
				return true
		bearings.append(bearing)
	return false


## Spans of the night, as (start, end), with two ships in danger on different bearings.
func _pair_windows(night: NightSchedule, obstacles: Array[RockData]) -> Array[Vector2]:
	var windows: Array[Vector2] = []
	var start: float = -1.0
	for i: int in roundi(BALANCE.night_duration_s / DELTA) + 1:
		var time_s: float = i * DELTA
		var paired: bool = (
			time_s < BALANCE.night_duration_s and _needs_two_aims(night, obstacles, time_s)
		)
		if paired and start < 0.0:
			start = time_s
		elif not paired and start >= 0.0:
			windows.append(Vector2(start, time_s))
			start = -1.0
	return windows


## Sails a ship that is never lit with the game's own steps. Returns the time of night at
## which its danger meter fills, or INF if it leaves first. Fails the test if the wreck drifts
## onto an island or rock as it sinks.
func _unlit_wreck_time_s(obstacles: Array[RockData], spawn: ShipSpawn, label: String) -> float:
	var path: Path2D = Path2D.new()
	path.curve = spawn.route
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(spawn.ship_type, BALANCE)
	ship.set_physics_process(false)
	var time_s: float = BALANCE.first_ship_delay_s + spawn.delay_after_first_s
	while not ship.is_queued_for_deletion():
		ship._physics_process(DELTA)
		ship.step_night(DELTA, false, obstacles)
		time_s += DELTA
		if ship.is_wrecked():
			_assert_drift_clear(ship, spawn.ship_type, obstacles, label)
			return time_s
	return INF


## Where the wreck stops, its centre line keeps half a hull's width from every edge.
func _assert_drift_clear(
	ship: Ship, type: ShipType, obstacles: Array[RockData], label: String
) -> void:
	var body: Node2D = ship.get_node("Body")
	var heading: Vector2 = body.global_transform.x.normalized()
	var drift: float = NightRules.wreck_drift_px(type.speed, INF, BALANCE)
	var rest: Vector2 = ship.transform * body.position + heading * drift
	var at: Transform2D = Transform2D(heading.angle(), rest)
	var gap: float = INF
	for point: Vector2 in _spine(at, type):
		for obstacle: RockData in obstacles:
			gap = minf(gap, point.distance_to(obstacle.position) - obstacle.radius)
	assert_gt(gap, _drawn(type).y * 0.5, label + " drifts onto an island")


func test_day1_has_four_ships_and_the_first_comes_after_the_delay() -> void:
	assert_eq(DAY1_NIGHT.ships.size(), 4)
	var first: float = INF
	for spawn: ShipSpawn in DAY1_NIGHT.ships:
		assert_eq(spawn.ship_type.id, "fishing_boat")
		first = minf(first, BALANCE.first_ship_delay_s + spawn.delay_after_first_s)
	assert_eq(first, BALANCE.first_ship_delay_s)


## Phones only: the perspective view widens towards the horizon, and on a 3:4 tablet it reaches
## past where the routes start, so ships would appear out of nowhere there. Tablets need their
## own framing or wider routes before they are supported.
func test_routes_start_and_end_off_every_phone_screen() -> void:
	for night: NightSchedule in _variants():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var reach: float = _drawn(spawn.ship_type).x * 0.5
			var route: Curve2D = spawn.route
			var first: Vector2 = route.get_point_position(0)
			var last: Vector2 = route.get_point_position(route.point_count - 1)
			for view_size: Vector2 in PHONE_VIEWS:
				var view: PackedVector2Array = _screen(view_size)
				var label: String = "%s ship %d %s" % [night.id, i, view_size]
				assert_false(NightRules.is_in_view(first, reach, view), label + " start")
				assert_false(NightRules.is_in_view(last, reach, view), label + " end")


func test_no_route_crosses_an_island_a_rock_or_the_lighthouse() -> void:
	var outlines: Array[PackedVector2Array] = _lighthouse_outlines()
	for night: NightSchedule in _variants():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var island_gap: float = INF
			for at: Transform2D in _samples(spawn.route):
				for point: Vector2 in _spine(at, spawn.ship_type):
					for outline: PackedVector2Array in outlines:
						island_gap = minf(island_gap, _distance_to_outline(point, outline))
			var half_width: float = _drawn(spawn.ship_type).y * 0.5
			assert_gt(island_gap, half_width, "%s ship %d and the lighthouse" % [night.id, i])
			for layout_seed: int in _seeds(night):
				var obstacles: Array[RockData] = _obstacles(night, layout_seed)
				var rock_gap: float = INF
				for at: Transform2D in _samples(spawn.route):
					for point: Vector2 in _spine(at, spawn.ship_type):
						for rock: RockData in obstacles:
							rock_gap = minf(
								rock_gap, point.distance_to(rock.position) - rock.radius
							)
				assert_gt(rock_gap, half_width, _label(night, layout_seed, i))


func test_no_island_or_rock_sits_on_the_lighthouse_island() -> void:
	var outlines: Array[PackedVector2Array] = _lighthouse_outlines()
	for night: NightSchedule in _variants():
		for layout_seed: int in _seeds(night):
			for rock: RockData in _obstacles(night, layout_seed):
				for outline: PackedVector2Array in outlines:
					var gap: float = _distance_to_outline(rock.position, outline) - rock.radius
					assert_gt(gap, 0.0, "%s seed %d at %s" % [night.id, layout_seed, rock.position])


## The sky hides everything beyond the horizon, so no rock, surf or route may reach past it.
func test_nothing_that_matters_lies_beyond_the_horizon() -> void:
	var lowest: float = BALANCE.horizon_px
	var surf: float = 1.0 + LOOK.foam_width_ratio
	# The farthest any rock's surf can reach above the highest island centre allowed.
	var reach: float = maxf(
		BALANCE.island_radius_px.y * surf,
		(
			BALANCE.island_radius_px.y
			+ BALANCE.rock_gap_px.y
			+ BALANCE.rock_radius_px.y
			+ BALANCE.rock_radius_px.y * surf
		)
	)
	assert_gte(BALANCE.hazard_area_px.position.y - reach, lowest, "highest surf")
	for night: NightSchedule in _variants():
		for i: int in night.ships.size():
			for at: Transform2D in _samples(night.ships[i].route):
				assert_gte(at.origin.y, lowest, "%s ship %d" % [night.id, i])


func test_shipped_layouts_need_no_fallback_and_the_fallback_seed_works() -> void:
	for night: NightSchedule in _variants():
		var fallback: HazardLayout = HazardGenerator.try_generate(
			night, BALANCE, night.fallback_seed
		)
		assert_not_null(fallback, "%s fallback seed" % night.id)
		for layout_seed: int in _seeds(night):
			var layout: HazardLayout = _layout(night, layout_seed)
			assert_false(layout.used_fallback, "%s seed %d" % [night.id, layout_seed])
			assert_lte(layout.islands.size(), night.island_count.y)


func test_every_unlit_ship_would_wreck() -> void:
	for night: NightSchedule in _variants():
		for layout_seed: int in _seeds(night):
			var obstacles: Array[RockData] = _obstacles(night, layout_seed)
			for i: int in night.ships.size():
				var spawn: ShipSpawn = night.ships[i]
				if not _fears_rocks(spawn):
					continue
				var rise: float = BALANCE.danger_rise_per_s * spawn.ship_type.danger_rate_multiplier
				var seconds: float = _seconds_in_zones(obstacles, spawn)
				assert_gt(seconds, NightRules.DANGER_MAX / rise, _label(night, layout_seed, i))


func test_danger_zones_on_routes_are_within_beam_range() -> void:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var range_px: float = BALANCE.beam_range_ratio * NightRules.base_size().y
	for night: NightSchedule in _variants():
		for layout_seed: int in _seeds(night):
			var obstacles: Array[RockData] = _obstacles(night, layout_seed)
			for i: int in night.ships.size():
				var spawn: ShipSpawn = night.ships[i]
				if not _fears_rocks(spawn):
					continue
				var farthest: float = 0.0
				for at: Transform2D in _samples(spawn.route):
					if _is_in_any_zone(at.origin, obstacles, spawn.ship_type):
						farthest = maxf(farthest, at.origin.distance_to(lamp))
				assert_between(farthest, 1.0, range_px, _label(night, layout_seed, i))


func test_a_shortening_or_swaying_weather_can_come_on_some_shipped_night() -> void:
	var weathers: Array[Weather] = _weathers()
	assert_false(weathers.is_empty(), "no weather shortens the beam or sways ships")
	for weather: Weather in weathers:
		assert_false(_nights_in(weather).is_empty(), weather.id)


## A storm can damage the lens and fog can come the next day, so the fallback seed must work
## with every shortened beam a night can meet.
func test_every_night_has_a_fallback_seed_that_works_with_every_shortened_beam() -> void:
	var conditions: Array[Condition] = _conditions()
	assert_gt(conditions.size(), _weathers().size(), "no part shortens the beam")
	for condition: Condition in conditions:
		for night: NightSchedule in _nights_for(condition):
			var layout: HazardLayout = HazardGenerator.try_generate(
				night, condition.balance, night.fallback_seed
			)
			assert_not_null(layout, "%s fallback seed in %s" % [night.id, condition.label])


## Layout seeds are few here: each weather adds a full set of layouts for every night.
func test_rainy_nights_are_laid_out_without_the_fallback() -> void:
	for condition: Condition in _conditions(false):
		for night: NightSchedule in _nights_for(condition):
			for layout_seed: int in FEW_SEEDS:
				var layout: HazardLayout = _layout(night, layout_seed, condition.balance)
				var label: String = "%s seed %d in %s" % [night.id, layout_seed, condition.label]
				assert_false(layout.used_fallback, label)


func test_danger_zones_on_routes_are_within_the_weather_beam_range() -> void:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	for condition: Condition in _conditions(false):
		var range_px: float = condition.balance.beam_range_ratio * NightRules.base_size().y
		for night: NightSchedule in _nights_for(condition):
			for layout_seed: int in FEW_SEEDS:
				var obstacles: Array[RockData] = _condition_obstacles(night, condition, layout_seed)
				for i: int in night.ships.size():
					var spawn: ShipSpawn = night.ships[i]
					if not _fears_rocks(spawn):
						continue
					var farthest: float = 0.0
					for at: Transform2D in _samples(spawn.route):
						if _is_in_any_zone(at.origin, obstacles, spawn.ship_type):
							farthest = maxf(farthest, at.origin.distance_to(lamp))
					var label: String = (
						"%s in %s" % [_label(night, layout_seed, i), condition.label]
					)
					assert_between(farthest, 1.0, range_px, label)


func test_every_unlit_ship_would_still_wreck_in_the_rain() -> void:
	for condition: Condition in _conditions(false):
		for night: NightSchedule in _nights_for(condition):
			for layout_seed: int in FEW_SEEDS:
				var obstacles: Array[RockData] = _condition_obstacles(night, condition, layout_seed)
				for i: int in night.ships.size():
					var spawn: ShipSpawn = night.ships[i]
					if not _fears_rocks(spawn):
						continue
					var rise: float = (
						BALANCE.danger_rise_per_s * spawn.ship_type.danger_rate_multiplier
					)
					var seconds: float = _seconds_in_zones(obstacles, spawn)
					var label: String = (
						"%s in %s" % [_label(night, layout_seed, i), condition.label]
					)
					assert_gt(seconds, NightRules.DANGER_MAX / rise, label)


func test_every_ship_leaves_a_phone_screen_before_the_night_ends() -> void:
	for night: NightSchedule in _variants():
		for i: int in night.ships.size():
			var last: float = 0.0
			for view_size: Vector2 in PHONE_VIEWS:
				for offset: float in _offsets():
					last = maxf(last, _left_screen_at_s(night.ships[i], view_size, offset))
			gut.p("%s ship %d: off a phone screen by %.1f s" % [night.id, i, last])
			assert_lt(last, BALANCE.night_duration_s, "%s ship %d" % [night.id, i])


func test_no_route_leaves_a_screen_and_comes_back() -> void:
	for night: NightSchedule in _variants():
		for i: int in night.ships.size():
			for view_size: Vector2 in _all_views():
				for offset: float in _offsets():
					var shown: Array[bool] = _visibility(night.ships[i], view_size, offset)
					var first: int = shown.find(true)
					var last: int = shown.rfind(true)
					var label: String = "%s ship %d %s %d" % [night.id, i, view_size, offset]
					assert_gte(first, 0, label + " never shows")
					assert_false(false in shown.slice(first, last + 1), label)


func test_no_ship_can_leave_a_screen_from_inside_a_danger_zone() -> void:
	for night: NightSchedule in _variants():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			if not _fears_rocks(spawn):
				continue
			var samples: Array[Transform2D] = _samples(spawn.route)
			var shown_everywhere: Array[bool] = []
			shown_everywhere.resize(samples.size())
			shown_everywhere.fill(true)
			for view_size: Vector2 in _all_views():
				for offset: float in _offsets():
					var shown: Array[bool] = _visibility(spawn, view_size, offset)
					for n: int in samples.size():
						shown_everywhere[n] = shown_everywhere[n] and shown[n]
			for layout_seed: int in _seeds(night):
				var obstacles: Array[RockData] = _obstacles(night, layout_seed)
				var hidden: int = 0
				for n: int in samples.size():
					var at: Vector2 = samples[n].origin
					if not shown_everywhere[n] and _is_in_any_zone(at, obstacles, spawn.ship_type):
						hidden += 1
				assert_eq(hidden, 0, _label(night, layout_seed, i))


func test_harder_night_has_four_fishing_boats_and_two_cargo_ships() -> void:
	var ids: Array = HARDER_NIGHT.ships.map(
		func(spawn: ShipSpawn) -> String: return spawn.ship_type.id
	)
	assert_eq(ids.count("fishing_boat"), 4)
	assert_eq(ids.count("cargo_ship"), 2)


func test_harder_night_twice_puts_two_ships_in_danger_on_different_bearings() -> void:
	var width_px: float = 2.0 * NightRules.lighthouse_position(BALANCE, NightRules.base_size()).x
	var nights: Array[NightSchedule] = [HARDER_NIGHT]
	if HARDER_NIGHT.can_mirror:
		nights.append(NightVariants.mirrored(HARDER_NIGHT, width_px))
	for night: NightSchedule in nights:
		for layout_seed: int in FEW_SEEDS:
			var long_ones: int = 0
			var obstacles: Array[RockData] = _obstacles(night, layout_seed)
			for window: Vector2 in _pair_windows(night, obstacles):
				if window.y - window.x >= MIN_PAIR_WINDOW_S:
					long_ones += 1
			assert_gte(long_ones, 2, "%s seed %d" % [night.id, layout_seed])


func test_every_night_that_may_mirror_is_checked_mirrored_too() -> void:
	var ids: Array[String] = []
	for night: NightSchedule in _variants():
		assert_false(night.id in ids, "%s is checked once" % night.id)
		ids.append(night.id)
	for night: NightSchedule in _nights():
		assert_false(night.id.ends_with(NightVariants.MIRROR_SUFFIX), night.id)
		var mirrored: bool = (night.id + NightVariants.MIRROR_SUFFIX) in ids
		assert_eq(mirrored, night.can_mirror, night.id)


func test_every_unlit_ship_fills_its_danger_meter_before_the_night_ends() -> void:
	for night: NightSchedule in _variants():
		for layout_seed: int in _seeds(night):
			var obstacles: Array[RockData] = _obstacles(night, layout_seed)
			for i: int in night.ships.size():
				if not _fears_rocks(night.ships[i]):
					continue
				var label: String = _label(night, layout_seed, i)
				var wreck_s: float = _unlit_wreck_time_s(obstacles, night.ships[i], label)
				assert_lt(wreck_s, BALANCE.night_duration_s, label)


## SPEC "Difficulty curve": the fewest and most ships for a day.
func _ships_band(day: int) -> Vector2i:
	if day <= 3:
		return Vector2i(4, 4)
	if day <= 10:
		return Vector2i(5, 6)
	if day <= 20:
		return Vector2i(6, 7)
	return Vector2i(7, 8)


## Days past the cap play the cap day's nights, which keep the last band's ship count.
func test_every_day_to_day_40_has_a_night_with_the_spec_ship_count() -> void:
	var nights: Array[NightSchedule] = _nights()
	for day: int in range(1, LAST_DAY + 1):
		var options: Array[NightSchedule] = NightPlanner.nights_for_day(
			nights, day, BALANCE.difficulty_cap_day
		)
		assert_false(options.is_empty(), "day %d has a night" % day)
		var band: Vector2i = _ships_band(day)
		for night: NightSchedule in options:
			var label: String = "%s on day %d" % [night.id, day]
			assert_between(night.ships.size(), band.x, band.y, label)


func test_no_ship_sails_before_its_type_first_appears() -> void:
	for night: NightSchedule in _nights():
		for spawn: ShipSpawn in night.ships:
			var label: String = "%s in %s" % [spawn.ship_type.id, night.id]
			assert_lte(spawn.ship_type.first_day, night.first_day, label)


## Sails every ship of a night unlit with the weather's tuning, swaying from its own place as
## in the game. Fails if a hull touches an island or rock, or a ship does not wreck in time.
func _assert_swaying_ships_wreck_clear(
	night: NightSchedule, weather: Weather, obstacles: Array[RockData], label: String
) -> void:
	var b: Balance = WeatherRules.apply(BALANCE, weather)
	for index: int in night.ships.size():
		var spawn: ShipSpawn = night.ships[index]
		var path: Path2D = Path2D.new()
		path.curve = spawn.route
		add_child_autofree(path)
		var ship: Ship = SHIP_SCENE.instantiate()
		path.add_child(ship)
		ship.setup(spawn.ship_type, b, null, ShipRules.sway_phase(index))
		ship.set_physics_process(false)
		var body: Node2D = ship.get_node("Body")
		var half_width: float = _drawn(spawn.ship_type).y * 0.5
		var time_s: float = b.first_ship_delay_s + spawn.delay_after_first_s
		var gap: float = INF
		while not ship.is_wrecked() and not ship.is_queued_for_deletion():
			ship._physics_process(SWAY_DELTA)
			ship.step_night(SWAY_DELTA, false, obstacles)
			time_s += SWAY_DELTA
			var at: Transform2D = Transform2D(ship.rotation, ship.transform * body.position)
			for point: Vector2 in _spine(at, spawn.ship_type):
				for rock: RockData in obstacles:
					gap = minf(gap, point.distance_to(rock.position) - rock.radius)
		var ship_label: String = "%s ship %d" % [label, index]
		assert_gt(gap, half_width, ship_label + " hull")
		if (
			ShipRules.counts_for_night(spawn.ship_type)
			and not ShipRules.is_rock_immune(spawn.ship_type)
		):
			assert_true(ship.is_wrecked(), ship_label + " wrecks")
			assert_lt(time_s, b.night_duration_s, ship_label + " in time")


func test_unlit_ships_swaying_in_a_storm_keep_clear_of_rocks_and_still_wreck() -> void:
	var weathers: Array[Weather] = _swaying_weathers()
	assert_false(weathers.is_empty(), "no weather sways ships")
	for weather: Weather in weathers:
		for night: NightSchedule in _nights_in(weather):
			for layout_seed: int in FEW_SEEDS:
				var obstacles: Array[RockData] = _weather_obstacles(night, weather, layout_seed)
				var label: String = "%s seed %d in %s" % [night.id, layout_seed, weather.id]
				_assert_swaying_ships_wreck_clear(night, weather, obstacles, label)


## Every ship type that sails in nights, that is every type but visitors, which weather
## brings on its own, and ships events send.
func _scheduled_types() -> Array[ShipType]:
	var sent: Array[String] = []
	for resource: Resource in ContentLoader.load_all(EVENTS_DIR):
		var event: GameEvent = resource as GameEvent
		if event != null and event.night_spawn != null:
			sent.append(event.night_spawn.ship_type.id)
	var found: Array[ShipType] = []
	for resource: Resource in ContentLoader.load_all(SHIPS_DIR):
		var type: ShipType = resource as ShipType
		if type != null and ShipRules.counts_for_night(type) and not type.id in sent:
			found.append(type)
	return found


func _sails_in(night: NightSchedule, type: ShipType) -> bool:
	for spawn: ShipSpawn in night.ships:
		if spawn.ship_type.id == type.id:
			return true
	return false


func test_every_ship_type_sails_on_a_night_of_the_day_it_first_appears() -> void:
	var types: Array[ShipType] = _scheduled_types()
	assert_gte(types.size(), 4, "fishing boat, cargo ship, ferry and smuggler")
	for type: ShipType in types:
		var options: Array[NightSchedule] = NightPlanner.nights_for_day(
			_nights(), type.first_day, BALANCE.difficulty_cap_day
		)
		var sailing: Array[NightSchedule] = options.filter(
			func(night: NightSchedule) -> bool: return _sails_in(night, type)
		)
		assert_false(sailing.is_empty(), "%s on day %d" % [type.id, type.first_day])


## From the cap day on, every night brings every ship type a keeper has met.
func test_every_night_of_the_last_band_carries_every_ship_type() -> void:
	var options: Array[NightSchedule] = NightPlanner.nights_for_day(
		_nights(), BALANCE.difficulty_cap_day, BALANCE.difficulty_cap_day
	)
	assert_false(options.is_empty())
	for night: NightSchedule in options:
		for type: ShipType in _scheduled_types():
			assert_true(_sails_in(night, type), "%s in %s" % [type.id, night.id])


## SPEC ship types: ferries come in pairs, a few seconds apart on the same or a neighbouring
## route.
func test_every_ferry_sails_with_a_partner() -> void:
	var ferries: int = 0
	for night: NightSchedule in _nights():
		for spawn: ShipSpawn in night.ships:
			if spawn.ship_type.id != FERRY.id:
				continue
			ferries += 1
			var start: Vector2 = spawn.route.get_point_position(0)
			var partnered: bool = false
			for other: ShipSpawn in night.ships:
				if other == spawn or other.ship_type.id != FERRY.id:
					continue
				var gap_s: float = absf(other.delay_after_first_s - spawn.delay_after_first_s)
				var near: bool = (
					other.route.get_point_position(0).distance_to(start) <= PAIR_START_PX
				)
				if near and gap_s >= PAIR_MIN_GAP_S and gap_s <= PAIR_MAX_GAP_S:
					partnered = true
			var label: String = "ferry at %.1f s in %s" % [spawn.delay_after_first_s, night.id]
			assert_true(partnered, label)
	assert_gt(ferries, 0, "no night has ferries")


## SPEC difficulty: from the cargo ships' band on, a night has a moment with two ships in
## danger too far apart for one aim of the beam.
func test_every_night_from_day_4_puts_two_ships_in_danger_on_different_bearings() -> void:
	for night: NightSchedule in _nights():
		if night.last_day != 0 and night.last_day < 4:
			continue
		for layout_seed: int in PAIR_SEEDS:
			var long_ones: int = 0
			for window: Vector2 in _pair_windows(night, _obstacles(night, layout_seed)):
				if window.y - window.x >= MIN_PAIR_WINDOW_S:
					long_ones += 1
			assert_gte(long_ones, 1, "%s seed %d" % [night.id, layout_seed])
