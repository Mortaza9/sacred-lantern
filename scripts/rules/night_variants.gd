class_name NightVariants
extends RefCounted
## Pure rules for the ways a hand-written night can be played: mirrored left to right, or with
## extra ships added, such as one following a lane of the night. Each returns a copy and never
## changes the night it is given. Copies share the ship types, as those are content.

## Added to a mirrored night's id, so a layout made for one side is never reused on the other.
const MIRROR_SUFFIX: String = "~mirror"


## A copy of the night with every route flipped left to right about x = width_px / 2.
static func mirrored(s: NightSchedule, width_px: float) -> NightSchedule:
	var copy: NightSchedule = s.duplicate(false) as NightSchedule
	copy.id = s.id + MIRROR_SUFFIX
	var ships: Array[ShipSpawn] = []
	for spawn: ShipSpawn in s.ships:
		var flipped: ShipSpawn = spawn.duplicate(false) as ShipSpawn
		flipped.route = mirror_curve(spawn.route, width_px)
		ships.append(flipped)
	copy.ships = ships
	return copy


## A copy of the curve flipped left to right about x = width_px / 2: points and handles.
static func mirror_curve(c: Curve2D, width_px: float) -> Curve2D:
	if c == null:
		return null
	var flipped: Curve2D = c.duplicate() as Curve2D
	var flip: Vector2 = Vector2(-1.0, 1.0)
	for i: int in c.point_count:
		var at: Vector2 = c.get_point_position(i)
		flipped.set_point_position(i, Vector2(width_px - at.x, at.y))
		flipped.set_point_in(i, c.get_point_in(i) * flip)
		flipped.set_point_out(i, c.get_point_out(i) * flip)
	return flipped


## A copy of the night with these ships added after its own. Its ships are copies too, so
## nothing done to the result reaches the night it came from.
static func with_extras(s: NightSchedule, extras: Array[ShipSpawn]) -> NightSchedule:
	var copy: NightSchedule = s.duplicate(false) as NightSchedule
	var ships: Array[ShipSpawn] = []
	for spawn: ShipSpawn in s.ships:
		ships.append(_copy_spawn(spawn))
	for spawn: ShipSpawn in extras:
		ships.append(_copy_spawn(spawn))
	copy.ships = ships
	return copy


## A copy of the night with the follower added on the lane of one of its own ships, the lead
## (follow_lead): same route and hazard window, starting the follower's delay_after_first_s
## after the lead. Sailing a lane the night was laid out for, it passes the lead's island,
## and the islands that fit the lead fit it too. The night itself when no ship can lead.
static func with_follower(s: NightSchedule, follower: ShipSpawn, b: Balance) -> NightSchedule:
	var lead: ShipSpawn = follow_lead(s, follower, b)
	if lead == null:
		return s
	var trailing: ShipSpawn = follower.duplicate(false) as ShipSpawn
	trailing.route = lead.route
	trailing.hazard_window = lead.hazard_window
	trailing.delay_after_first_s = lead.delay_after_first_s + follower.delay_after_first_s
	return with_extras(s, [trailing])


## The ship of the night the follower trails: the first to sail of those the same size that
## fear rocks and count towards the night, behind which the follower crosses its whole route
## before the night ends and keeps Balance.follow_lane_apart_px from every ship on its lane.
## Null when none can.
static func follow_lead(s: NightSchedule, follower: ShipSpawn, b: Balance) -> ShipSpawn:
	var type: ShipType = follower.ship_type
	var lead: ShipSpawn = null
	for spawn: ShipSpawn in s.ships:
		var other: ShipType = spawn.ship_type
		if other.size != type.size or ShipRules.is_rock_immune(other):
			continue
		if not ShipRules.counts_for_night(other) or spawn.route == null:
			continue
		if lead != null and spawn.delay_after_first_s >= lead.delay_after_first_s:
			continue
		var start_s: float = spawn.delay_after_first_s + follower.delay_after_first_s
		var end_s: float = start_s + spawn.route.get_baked_length() / type.speed
		if b.first_ship_delay_s + end_s >= b.night_duration_s:
			continue
		if _keeps_apart(s, spawn, start_s, type.speed, b):
			lead = spawn
	return lead


## The same day of the same game is always mirrored or always not. Its own seed, so it never
## moves in step with the night NightPlanner picks or the weather.
static func is_mirrored(day: int, run_seed: int, b: Balance) -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, day, "mirror"])
	return rng.randf() < b.night_mirror_chance


## True when a follower starting start_s after the first ship on the lead's lane at speed_px_s
## never comes within Balance.follow_lane_apart_px of a ship of the night on the same lane
## (one that starts and ends that close to where the lead does), nor passes one.
static func _keeps_apart(
	s: NightSchedule, lead: ShipSpawn, start_s: float, speed_px_s: float, b: Balance
) -> bool:
	var length: float = lead.route.get_baked_length()
	for spawn: ShipSpawn in s.ships:
		if not _shares_lane(spawn.route, lead.route, b.follow_lane_apart_px):
			continue
		var other_speed: float = spawn.ship_type.speed
		var other_start: float = spawn.delay_after_first_s
		var from_s: float = maxf(start_s, other_start)
		var to_s: float = minf(start_s + length / speed_px_s, other_start + length / other_speed)
		if from_s > to_s:
			continue
		# Both sail the lane at a steady speed, so how far apart they are changes steadily:
		# checking when both are on it is enough.
		var apart_from: float = _apart_px(from_s, other_start, other_speed, start_s, speed_px_s)
		var apart_to: float = _apart_px(to_s, other_start, other_speed, start_s, speed_px_s)
		if signf(apart_from) != signf(apart_to):
			return false
		if minf(absf(apart_from), absf(apart_to)) < b.follow_lane_apart_px:
			return false
	return true


## How far ahead along the lane the first ship is of the second at time_s.
static func _apart_px(
	time_s: float, first_start_s: float, first_speed: float, start_s: float, speed: float
) -> float:
	return (time_s - first_start_s) * first_speed - (time_s - start_s) * speed


## True when both routes start and end within near_px of each other.
static func _shares_lane(a: Curve2D, c: Curve2D, near_px: float) -> bool:
	if a == null or c == null:
		return false
	var a_end: Vector2 = a.get_point_position(a.point_count - 1)
	var c_end: Vector2 = c.get_point_position(c.point_count - 1)
	var starts: float = a.get_point_position(0).distance_to(c.get_point_position(0))
	return starts < near_px and a_end.distance_to(c_end) < near_px


static func _copy_spawn(spawn: ShipSpawn) -> ShipSpawn:
	var copy: ShipSpawn = spawn.duplicate(false) as ShipSpawn
	if spawn.route != null:
		copy.route = spawn.route.duplicate() as Curve2D
	return copy
