class_name HazardGenerator
extends RefCounted
## Places a night's islands and their small rocks at random. Pure: the same night, Balance
## and seed always give the same layout, so it can be unit tested.
##
## Each route that no island covers yet gets one beside it, inside its spawn's hazard window,
## close enough that the ship wrecks if it is never lit; a ship that does not fear rocks needs
## none, though islands still keep clear of its hull. No route is ever in danger outside
## its own window, so a night keeps the pacing it was written with. Then extra islands go
## anywhere in Balance.hazard_area_px, up to a count rolled from the night's island_count.
## They too must keep every route's danger inside its window. Every island
## must keep clear of every hull, the lighthouse and the other islands, and every danger it
## makes must show on every screen, within beam range, and push ships one way only.
## A storm's sway needs nothing here: it dies away near rocks (ShipRules.sway_shelter), so
## every ship sails near them just as these checks expect.

# These three set how finely the checks look, not how the game plays: tuning numbers that
# change outcomes are in Balance.
## Distance between the points checked along a route.
const SAMPLE_STEP_PX: float = 8.0
## Tries at fitting one small rock beside an island before it is left out.
const ROCK_ATTEMPTS: int = 12
## Sideways offsets, as shares of the most a ship can ease aside, checked for being in view.
const OFFSET_SHARES: Array[float] = [-1.0, 0.0, 1.0]
## Points along a sinking wreck's drift, as shares of the whole drift, checked for room.
const DRIFT_SHARES: Array[float] = [0.5, 1.0]


## One route sampled once, with what the checks need to know about its ship.
class SampledRoute:
	var spawn: ShipSpawn
	var type: ShipType
	var points: PackedVector2Array = PackedVector2Array()
	## Unit vector to starboard at each point.
	var sides: PackedVector2Array = PackedVector2Array()
	## Unit heading at each point.
	var headings: PackedVector2Array = PackedVector2Array()
	## Time of night at which the ship appears.
	var spawn_s: float = 0.0
	## The first and last point of the hazard window, the only stretch where it may be in danger.
	var first_i: int = 0
	var last_i: int = 0
	## Every point, grown by how far a ship there can reach.
	var bounds: Rect2
	## How far a wreck on this route drifts as it sinks.
	var drift_px: float = 0.0
	## Where the lamp is, how far the beam reaches, and what every screen shows.
	var lamp: Vector2
	var beam_range_px: float = 0.0
	var view: PackedVector2Array


## A layout for the night, never null. Tries the seed, then fresh seeds, then the night's
## fallback seed, and as a last resort an empty layout.
static func generate(schedule: NightSchedule, b: Balance, layout_seed: int) -> HazardLayout:
	var routes: Array[SampledRoute] = sample_routes(schedule, b)
	for restart: int in b.hazard_layout_restarts + 1:
		var attempt_seed: int = layout_seed if restart == 0 else hash(layout_seed + restart)
		var layout: HazardLayout = _try(schedule, routes, b, attempt_seed)
		if layout != null:
			return layout
	var fallback: HazardLayout = _try(schedule, routes, b, schedule.fallback_seed)
	if fallback != null:
		var note: String = "Night %s: islands for seed %d failed, using the fallback seed"
		push_warning(note % [schedule.id, layout_seed])
		fallback.used_fallback = true
		return fallback
	var problem: String = "Night %s: no island layout fits seed %d, not even the fallback seed"
	push_error(problem % [schedule.id, layout_seed])
	var empty: HazardLayout = HazardLayout.new()
	empty.layout_seed = layout_seed
	empty.night_id = schedule.id
	empty.used_fallback = true
	return empty


## One go with one seed, without restarts. Null when it fails.
static func try_generate(schedule: NightSchedule, b: Balance, layout_seed: int) -> HazardLayout:
	return _try(schedule, sample_routes(schedule, b), b, layout_seed)


## An island with its rocks, of random size, around centre.
static func make_island(centre: Vector2, rng: RandomNumberGenerator, b: Balance) -> IslandData:
	var radius: float = rng.randf_range(b.island_radius_px.x, b.island_radius_px.y)
	var island: IslandData = IslandData.new(centre, radius, rng.randi())
	island.rocks = scatter_rocks(centre, radius, rng, b)
	return island


## Small rocks around an island, each its own random gap from the shore. None overlaps the
## island or another rock; a rock that finds no room is left out.
static func scatter_rocks(
	centre: Vector2, island_radius: float, rng: RandomNumberGenerator, b: Balance
) -> Array[RockData]:
	var rocks: Array[RockData] = []
	var count: int = rng.randi_range(b.rocks_per_island.x, b.rocks_per_island.y)
	for n: int in count:
		for attempt: int in ROCK_ATTEMPTS:
			var radius: float = rng.randf_range(b.rock_radius_px.x, b.rock_radius_px.y)
			var gap: float = rng.randf_range(b.rock_gap_px.x, b.rock_gap_px.y)
			var direction: Vector2 = Vector2.from_angle(rng.randf() * TAU)
			var at: Vector2 = centre + direction * (island_radius + gap + radius)
			if _has_room(at, radius, rocks, b.rock_spacing_px):
				rocks.append(IslandData.circle(at, radius))
				break
	return rocks


## Seconds after a ship appears at which an unlit ship on the route has reached a danger of
## DANGER_MAX plus extra_s more of rising, or INF if it never does.
static func unlit_fill_time_s(
	route: SampledRoute, obstacles: Array[RockData], b: Balance, extra_s: float = 0.0
) -> float:
	var rise: float = b.danger_rise_per_s * route.type.danger_rate_multiplier
	var needed: float = NightRules.DANGER_MAX + rise * extra_s
	var step_s: float = SAMPLE_STEP_PX / route.type.speed
	var danger: float = 0.0
	for i: int in route.points.size():
		if NightRules.find_near_rock(route.points[i], obstacles, route.type.length_px, b) != null:
			danger += rise * step_s
			if danger >= needed:
				return i * step_s
	return INF


## Every route of the night, sampled once.
static func sample_routes(schedule: NightSchedule, b: Balance) -> Array[SampledRoute]:
	var routes: Array[SampledRoute] = []
	for spawn: ShipSpawn in schedule.ships:
		var route: SampledRoute = SampledRoute.new()
		route.spawn = spawn
		route.type = spawn.ship_type
		route.spawn_s = b.first_ship_delay_s + spawn.delay_after_first_s
		var length: float = spawn.route.get_baked_length()
		var bounds: Rect2 = Rect2(spawn.route.sample_baked(0.0), Vector2.ZERO)
		for i: int in ceili(length / SAMPLE_STEP_PX) + 1:
			var distance: float = minf(i * SAMPLE_STEP_PX, length)
			var at: Transform2D = spawn.route.sample_baked_with_rotation(distance, true)
			route.points.append(at.origin)
			route.sides.append(at.y.normalized())
			route.headings.append(at.x.normalized())
			bounds = bounds.expand(at.origin)
		route.bounds = bounds.grow(_near_px(route.type, b))
		route.drift_px = NightRules.wreck_drift_px(route.type.speed, INF, b)
		var base: Vector2 = NightRules.base_size()
		route.lamp = NightRules.lighthouse_position(b, base)
		route.beam_range_px = b.beam_range_ratio * base.y
		var screen: NightCamera = NightCamera.fit(base, base, b)
		route.view = NightRules.view_with_rise(screen.view_polygon(), b.ship_rise_margin_px)
		var last: int = route.points.size() - 1
		route.first_i = clampi(roundi(spawn.hazard_window.x * last), 0, last)
		route.last_i = clampi(roundi(spawn.hazard_window.y * last), route.first_i, last)
		routes.append(route)
	return routes


static func _try(
	schedule: NightSchedule, routes: Array[SampledRoute], b: Balance, layout_seed: int
) -> HazardLayout:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed
	var layout: HazardLayout = HazardLayout.new()
	layout.layout_seed = layout_seed
	layout.night_id = schedule.id
	if schedule.island_count.y <= 0:
		return layout
	var wanted: int = rng.randi_range(schedule.island_count.x, schedule.island_count.y)
	# A route with no room for an island of its own, such as a cargo lane beside a fishing
	# route, may still be covered by its neighbour's island. It fails only if it is not.
	for route: SampledRoute in routes:
		if _is_covered(route, layout.obstacles(), b):
			continue
		if layout.islands.size() >= schedule.island_count.y:
			return null
		var island: IslandData = _place_beside(route, routes, layout, rng, b)
		if island != null:
			layout.islands.append(island)
	for route: SampledRoute in routes:
		if not _is_covered(route, layout.obstacles(), b):
			return null
	while layout.islands.size() < wanted:
		var extra: IslandData = _place_anywhere(routes, layout, rng, b)
		if extra == null:
			break
		layout.islands.append(extra)
	return layout


## An island inside the route's hazard window that makes an unlit ship on it wreck.
static func _place_beside(
	route: SampledRoute,
	routes: Array[SampledRoute],
	layout: HazardLayout,
	rng: RandomNumberGenerator,
	b: Balance
) -> IslandData:
	var half_width: float = route.type.width_px * b.ship_size_scale * 0.5
	for attempt: int in b.hazard_attempts_per_island:
		var i: int = rng.randi_range(route.first_i, route.last_i)
		var away: Vector2 = route.sides[i] * (-1.0 if rng.randf() < 0.5 else 1.0)
		var island: IslandData = make_island(Vector2.ZERO, rng, b)
		var gap: float = rng.randf_range(b.hazard_pass_gap_px.x, b.hazard_pass_gap_px.y)
		# The nearest edge, measured towards the route, ends up gap clear of the hull.
		var nearest: float = INF
		for obstacle: RockData in island.obstacles():
			nearest = minf(nearest, obstacle.position.dot(away) - obstacle.radius)
		island.move_by(route.points[i] + away * (half_width + gap - nearest))
		if not _fits(island, routes, layout, b):
			continue
		var with_it: Array[RockData] = layout.obstacles()
		with_it.append_array(island.obstacles())
		if _is_covered(route, with_it, b):
			return island
	return null


static func _place_anywhere(
	routes: Array[SampledRoute], layout: HazardLayout, rng: RandomNumberGenerator, b: Balance
) -> IslandData:
	var area: Rect2 = b.hazard_area_px
	for attempt: int in b.hazard_attempts_per_island:
		var centre: Vector2 = Vector2(
			rng.randf_range(area.position.x, area.end.x),
			rng.randf_range(area.position.y, area.end.y)
		)
		var island: IslandData = make_island(centre, rng, b)
		if _fits(island, routes, layout, b):
			return island
	return null


## True when an unlit ship on the route surely wrecks before the night ends, or when its
## ship does not fear rocks and so needs no island.
static func _is_covered(route: SampledRoute, obstacles: Array[RockData], b: Balance) -> bool:
	if ShipRules.is_rock_immune(route.type):
		return true
	var fill_s: float = unlit_fill_time_s(route, obstacles, b, b.hazard_danger_margin_s)
	return route.spawn_s + fill_s < b.night_duration_s


static func _fits(
	island: IslandData, routes: Array[SampledRoute], layout: HazardLayout, b: Balance
) -> bool:
	if not b.hazard_area_px.has_point(island.land.position):
		return false
	if not _clears_lighthouse(island, b):
		return false
	for other: IslandData in layout.islands:
		var room: float = island.extent() + other.extent() + b.hazard_island_gap_px
		if island.land.position.distance_to(other.land.position) < room:
			return false
	var all: Array[RockData] = layout.obstacles()
	all.append_array(island.obstacles())
	for route: SampledRoute in routes:
		if not _fits_route(island, route, all, b):
			return false
	return true


static func _clears_lighthouse(island: IslandData, b: Balance) -> bool:
	var lamp: Vector2 = NightRules.lighthouse_position(b, NightRules.base_size())
	for obstacle: RockData in island.obstacles():
		var gap: float = lamp.distance_to(obstacle.position) - obstacle.radius
		if gap < b.hazard_lighthouse_clearance_px:
			return false
	return true


## The island leaves room for the route's hull, and every point where it puts that ship in
## danger shows on every screen, is in beam range and has all danger on one side.
static func _fits_route(
	island: IslandData, route: SampledRoute, all: Array[RockData], b: Balance
) -> bool:
	var centre: Vector2 = island.land.position
	var extent: float = island.extent()
	if not route.bounds.grow(extent).has_point(centre):
		return true
	var own: Array[RockData] = island.obstacles()
	var near_px: float = extent + _near_px(route.type, b)
	for i: int in route.points.size():
		var point: Vector2 = route.points[i]
		if point.distance_to(centre) > near_px:
			continue
		if not _hull_clears(route.points[i], route.headings[i], route.type, own, b):
			return false
		# A ship that does not fear rocks is never in danger, so only its hull matters.
		if ShipRules.is_rock_immune(route.type):
			continue
		# A wreck in danger anywhere here drifts on in a straight line: it must not slide onto
		# this island or any other.
		var in_danger: bool = NightRules.find_near_rock(point, all, route.type.length_px, b) != null
		if in_danger and not _drift_clears(route, i, all, b):
			return false
		if NightRules.find_near_rock(point, own, route.type.length_px, b) == null:
			continue
		if not _danger_point_is_fair(route, i, all, b):
			return false
	return true


## The ship's centre line, half a width inside the hull, keeps the margin from every circle.
static func _hull_clears(
	point: Vector2, heading: Vector2, type: ShipType, obstacles: Array[RockData], b: Balance
) -> bool:
	var length: float = type.length_px * b.ship_size_scale
	var width: float = type.width_px * b.ship_size_scale
	var reach: Vector2 = heading * (length - width) * 0.5
	var room: float = width * 0.5 + b.hazard_hull_margin_px
	for obstacle: RockData in obstacles:
		var edge: float = obstacle.radius + room
		if (point - reach).distance_to(obstacle.position) <= edge:
			return false
		if point.distance_to(obstacle.position) <= edge:
			return false
		if (point + reach).distance_to(obstacle.position) <= edge:
			return false
	return true


## A wreck sinking from this point keeps its hull clear the whole way.
static func _drift_clears(
	route: SampledRoute, i: int, obstacles: Array[RockData], b: Balance
) -> bool:
	var heading: Vector2 = route.headings[i]
	for share: float in DRIFT_SHARES:
		var at: Vector2 = route.points[i] + heading * route.drift_px * share
		if not _hull_clears(at, heading, route.type, obstacles, b):
			return false
	return true


static func _danger_point_is_fair(
	route: SampledRoute, i: int, all: Array[RockData], b: Balance
) -> bool:
	if i < route.first_i or i > route.last_i:
		return false
	var point: Vector2 = route.points[i]
	# Half a step of room: danger can reach that far past the last point checked.
	if point.distance_to(route.lamp) > route.beam_range_px - SAMPLE_STEP_PX * 0.5:
		return false
	var reach: float = _ship_reach(route.type, b)
	for share: float in OFFSET_SHARES:
		var moved: Vector2 = point + route.sides[i] * share * b.avoid_offset_max_px
		if not NightRules.is_in_view(moved, reach, route.view):
			return false
	# Danger on both sides would push the ship one way, then the other.
	var side: float = 0.0
	for obstacle: RockData in all:
		if not NightRules.is_near_rock(point, obstacle, route.type.length_px, b):
			continue
		var this_side: float = signf((obstacle.position - point).dot(route.sides[i]))
		if side != 0.0 and this_side != side:
			return false
		side = this_side
	return true


## How far beyond an island's or rock's edge it can matter to a ship: its hull, or its danger.
static func _near_px(type: ShipType, b: Balance) -> float:
	return maxf(_ship_reach(type, b), b.danger_radius_ship_lengths * type.length_px)


## How far from its centre a ship draws anything: its ring is the widest part.
static func _ship_reach(type: ShipType, b: Balance) -> float:
	return type.length_px * b.ship_size_scale * 0.5 + b.ring_padding_px


static func _has_room(at: Vector2, radius: float, rocks: Array[RockData], spacing: float) -> bool:
	for rock: RockData in rocks:
		if at.distance_to(rock.position) < rock.radius + radius + spacing:
			return false
	return true
