extends GutTest
## Checks every hand-written night in data/nights against the rules its routes must follow.
## It runs on the shipped data/balance.tres on purpose: a failure after tuning means the tune
## broke one of these rules. Change the tune, or agree a SPEC change with the user.

const BALANCE: Balance = preload("res://data/balance.tres")
const DAY1_NIGHT: NightSchedule = preload("res://data/nights/night_day1.tres")
const HARDER_NIGHT: NightSchedule = preload("res://data/nights/night_harder.tres")
const LIGHTHOUSE_SCENE: PackedScene = preload("res://scenes/night/lighthouse.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const NIGHTS_DIR: String = "res://data/nights"
## Everything any supported screen can show: 3:4 sets the width and 9:21 the height.
const LARGEST_VISIBLE_AREA: Rect2 = Rect2(-180.0, -300.0, 1440.0, 2520.0)
const DELTA: float = 1.0 / 60.0
## Distance between the points checked along a route.
const SAMPLE_STEP_PX: float = 4.0
## Viewport sizes in world pixels for 9:16 and 9:21 phones and a 3:4 tablet.
const PHONE_VIEWS: Array[Vector2] = [Vector2(1080.0, 1920.0), Vector2(1080.0, 2520.0)]
const TABLET_VIEW: Vector2 = Vector2(1440.0, 1920.0)
## The shortest time with two ships in danger that counts as a moment for the player.
const MIN_PAIR_WINDOW_S: float = 3.0


func _nights() -> Array[NightSchedule]:
	var nights: Array[NightSchedule] = []
	for file: String in DirAccess.get_files_at(NIGHTS_DIR):
		if file.ends_with(".tres"):
			nights.append(load(NIGHTS_DIR.path_join(file)))
	return nights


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


func _is_in_any_zone(point: Vector2, night: NightSchedule, type: ShipType) -> bool:
	return night.rocks.any(
		func(rock: RockData) -> bool:
			return NightRules.is_near_rock(point, rock, type.length_px, BALANCE)
	)


func _seconds_in_zones(night: NightSchedule, spawn: ShipSpawn) -> float:
	var inside: int = 0
	for at: Transform2D in _samples(spawn.route):
		if _is_in_any_zone(at.origin, night, spawn.ship_type):
			inside += 1
	return inside * SAMPLE_STEP_PX / spawn.ship_type.speed


func _all_views() -> Array[Vector2]:
	return PHONE_VIEWS + ([TABLET_VIEW] as Array[Vector2])


## Sideways offsets a ship can have from avoiding rocks, including none.
func _offsets() -> Array[float]:
	var most: float = BALANCE.avoid_offset_max_px
	return [-most, -most * 0.5, 0.0, most * 0.5, most]


## Whether each sample of a route shows on a screen, with the ship held at one offset.
func _visibility(spawn: ShipSpawn, view_size: Vector2, offset: float) -> Array[bool]:
	var screen: Rect2 = NightRules.view_rect(view_size, NightRules.base_size())
	var view: Rect2 = NightRules.view_with_rise(screen, BALANCE.ship_rise_margin_px)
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


## Where an unlit ship is at a time of night, if it is inside a rock zone then, else INF.
func _point_in_zone_at(night: NightSchedule, spawn: ShipSpawn, time_s: float) -> Vector2:
	var sailed_s: float = time_s - BALANCE.first_ship_delay_s - spawn.delay_after_first_s
	var distance: float = sailed_s * spawn.ship_type.speed
	if distance < 0.0 or distance > spawn.route.get_baked_length():
		return Vector2.INF
	var point: Vector2 = spawn.route.sample_baked(distance, true)
	return point if _is_in_any_zone(point, night, spawn.ship_type) else Vector2.INF


## True when two ships are in danger too far apart for one aim of the beam to cover.
func _needs_two_aims(night: NightSchedule, time_s: float) -> bool:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var bearings: Array[float] = []
	for spawn: ShipSpawn in night.ships:
		var point: Vector2 = _point_in_zone_at(night, spawn, time_s)
		if point == Vector2.INF:
			continue
		var bearing: float = (point - lamp).angle()
		for other: float in bearings:
			if absf(angle_difference(other, bearing)) > deg_to_rad(BALANCE.beam_angle_deg):
				return true
		bearings.append(bearing)
	return false


## Spans of the night, as (start, end), with two ships in danger on different bearings.
func _pair_windows(night: NightSchedule) -> Array[Vector2]:
	var windows: Array[Vector2] = []
	var start: float = -1.0
	for i: int in roundi(BALANCE.night_duration_s / DELTA) + 1:
		var time_s: float = i * DELTA
		var paired: bool = time_s < BALANCE.night_duration_s and _needs_two_aims(night, time_s)
		if paired and start < 0.0:
			start = time_s
		elif not paired and start >= 0.0:
			windows.append(Vector2(start, time_s))
			start = -1.0
	return windows


## Sails a ship that is never lit with the game's own steps. Returns the time of night at
## which its danger meter fills, or INF if it leaves first.
func _unlit_wreck_time_s(night: NightSchedule, spawn: ShipSpawn) -> float:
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
		ship.step_night(DELTA, false, night.rocks)
		time_s += DELTA
		if ship.is_wrecked():
			return time_s
	return INF


func test_day1_has_four_ships_and_the_first_comes_after_the_delay() -> void:
	assert_eq(DAY1_NIGHT.ships.size(), 4)
	var first: float = INF
	for spawn: ShipSpawn in DAY1_NIGHT.ships:
		assert_eq(spawn.ship_type.id, "fishing_boat")
		first = minf(first, BALANCE.first_ship_delay_s + spawn.delay_after_first_s)
	assert_eq(first, BALANCE.first_ship_delay_s)


func test_routes_start_and_end_off_every_screen() -> void:
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var risen: Rect2 = NightRules.view_with_rise(
				LARGEST_VISIBLE_AREA, BALANCE.ship_rise_margin_px
			)
			var area: Rect2 = risen.grow(_drawn(spawn.ship_type).x * 0.5)
			var route: Curve2D = spawn.route
			var label: String = "%s ship %d" % [night.id, i]
			assert_false(area.has_point(route.get_point_position(0)), label + " start")
			var last: Vector2 = route.get_point_position(route.point_count - 1)
			assert_false(area.has_point(last), label + " end")


func test_no_route_crosses_a_rock_or_the_island() -> void:
	var outlines: Array[PackedVector2Array] = _lighthouse_outlines()
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var rock_gap: float = INF
			var island_gap: float = INF
			for at: Transform2D in _samples(spawn.route):
				for point: Vector2 in _spine(at, spawn.ship_type):
					for rock: RockData in night.rocks:
						rock_gap = minf(rock_gap, point.distance_to(rock.position) - rock.radius)
					for outline: PackedVector2Array in outlines:
						island_gap = minf(island_gap, _distance_to_outline(point, outline))
			var half_width: float = _drawn(spawn.ship_type).y * 0.5
			assert_gt(rock_gap, half_width, "%s ship %d and a rock" % [night.id, i])
			assert_gt(island_gap, half_width, "%s ship %d and the island" % [night.id, i])


func test_every_unlit_ship_would_wreck() -> void:
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var rise: float = BALANCE.danger_rise_per_s * spawn.ship_type.danger_rate_multiplier
			var seconds: float = _seconds_in_zones(night, spawn)
			gut.p("%s ship %d: %.1f s in a rock zone" % [night.id, i, seconds])
			assert_gt(seconds, NightRules.DANGER_MAX / rise, "%s ship %d" % [night.id, i])


func test_rock_zones_on_routes_are_within_beam_range() -> void:
	var lamp: Vector2 = NightRules.lighthouse_position(BALANCE, NightRules.base_size())
	var range_px: float = BALANCE.beam_range_ratio * NightRules.base_size().y
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var farthest: float = 0.0
			for at: Transform2D in _samples(spawn.route):
				if _is_in_any_zone(at.origin, night, spawn.ship_type):
					farthest = maxf(farthest, at.origin.distance_to(lamp))
			assert_between(farthest, 1.0, range_px, "%s ship %d" % [night.id, i])


func test_every_ship_leaves_a_phone_screen_before_the_night_ends() -> void:
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var last: float = 0.0
			for view_size: Vector2 in PHONE_VIEWS:
				for offset: float in _offsets():
					last = maxf(last, _left_screen_at_s(night.ships[i], view_size, offset))
			gut.p("%s ship %d: off a phone screen by %.1f s" % [night.id, i, last])
			assert_lt(last, BALANCE.night_duration_s, "%s ship %d" % [night.id, i])


func test_no_route_leaves_a_screen_and_comes_back() -> void:
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			for view_size: Vector2 in _all_views():
				for offset: float in _offsets():
					var shown: Array[bool] = _visibility(night.ships[i], view_size, offset)
					var first: int = shown.find(true)
					var last: int = shown.rfind(true)
					var label: String = "%s ship %d %s %d" % [night.id, i, view_size, offset]
					assert_gte(first, 0, label + " never shows")
					assert_false(false in shown.slice(first, last + 1), label)


func test_no_ship_can_leave_a_screen_from_inside_a_rock_zone() -> void:
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var spawn: ShipSpawn = night.ships[i]
			var samples: Array[Transform2D] = _samples(spawn.route)
			for view_size: Vector2 in _all_views():
				var hidden: int = 0
				for offset: float in _offsets():
					var shown: Array[bool] = _visibility(spawn, view_size, offset)
					for n: int in samples.size():
						var at: Vector2 = samples[n].origin
						if not shown[n] and _is_in_any_zone(at, night, spawn.ship_type):
							hidden += 1
				assert_eq(hidden, 0, "%s ship %d %s" % [night.id, i, view_size])


func test_harder_night_has_more_ships_on_the_day1_rocks() -> void:
	var ids: Array = HARDER_NIGHT.ships.map(
		func(spawn: ShipSpawn) -> String: return spawn.ship_type.id
	)
	assert_eq(ids.count("fishing_boat"), 4)
	assert_eq(ids.count("cargo_ship"), 2)
	assert_eq(HARDER_NIGHT.rocks.size(), DAY1_NIGHT.rocks.size())
	for i: int in DAY1_NIGHT.rocks.size():
		assert_eq(HARDER_NIGHT.rocks[i].position, DAY1_NIGHT.rocks[i].position)
		assert_eq(HARDER_NIGHT.rocks[i].radius, DAY1_NIGHT.rocks[i].radius)


func test_harder_night_twice_puts_two_ships_in_danger_on_different_bearings() -> void:
	var long_ones: int = 0
	for window: Vector2 in _pair_windows(HARDER_NIGHT):
		gut.p("two ships in danger from %.1f to %.1f s" % [window.x, window.y])
		if window.y - window.x >= MIN_PAIR_WINDOW_S:
			long_ones += 1
	assert_gte(long_ones, 2)


func test_every_unlit_ship_fills_its_danger_meter_before_the_night_ends() -> void:
	for night: NightSchedule in _nights():
		for i: int in night.ships.size():
			var wreck_s: float = _unlit_wreck_time_s(night, night.ships[i])
			gut.p("%s ship %d: aground at %.1f s" % [night.id, i, wreck_s])
			assert_lt(wreck_s, BALANCE.night_duration_s, "%s ship %d" % [night.id, i])
