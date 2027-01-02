extends GutTest
## Checks the shipped events: names and files, their text in English and French, the one that
## brings the cat, and the ship an event sends, against every night it can join: it must
## find a lane to trail, keep the islands laid out without the fallback, keep its hull clear
## of them and leave before the night ends. It reads data/ on purpose, as the other content
## tests do.

const BALANCE: Balance = preload("res://data/balance.tres")
const EVENTS_DIR: String = "res://data/events"
const NIGHTS_DIR: String = "res://data/nights"
const WEATHER_DIR: String = "res://data/weather"
const REPAIRS_DIR: String = "res://data/repairs"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"
## Layout seeds checked for each night an event ship joins, in each beam it may meet.
const FEW_SEEDS: Array[int] = [0, 1, 2, 3]
const SAMPLE_STEP_PX: float = 8.0

var _texts: Dictionary = {}


func before_all() -> void:
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


func _events() -> Array[GameEvent]:
	var found: Array[GameEvent] = []
	for resource: Resource in ContentLoader.load_all(EVENTS_DIR):
		found.append(resource as GameEvent)
	return found


func _ship_events() -> Array[GameEvent]:
	return _events().filter(func(e: GameEvent) -> bool: return e.night_spawn != null)


func test_there_are_the_six_spec_events() -> void:
	var ids: Array[String] = []
	for event: GameEvent in _events():
		ids.append(event.id)
	ids.sort()
	var spec: Array[String] = [
		"bottle", "lost_rowboat", "seagull", "shooting_star", "stray_cat", "supply_sale"
	]
	assert_eq(ids, spec)


func test_event_ids_are_unique_and_match_their_files() -> void:
	var seen: Dictionary = {}
	for file: String in DirAccess.get_files_at(EVENTS_DIR):
		if not file.ends_with(".tres"):
			continue
		var event: GameEvent = load(EVENTS_DIR.path_join(file))
		assert_eq(event.id + ".tres", file)
		assert_false(seen.has(event.id), event.id)
		seen[event.id] = true


func test_every_event_has_a_title_and_a_body_in_english_and_french() -> void:
	for event: GameEvent in _events():
		for key: String in [event.title_key, event.body_key]:
			assert_true(_texts.has(key), "%s: %s in translations.csv" % [event.id, key])
			if _texts.has(key):
				assert_ne((_texts[key] as Array)[0], "", "%s en" % key)
				assert_ne((_texts[key] as Array)[1], "", "%s fr" % key)


func test_every_event_has_a_smooth_vector_icon() -> void:
	for event: GameEvent in _events():
		assert_not_null(event.icon, event.id)
		if event.icon != null:
			assert_string_ends_with(event.icon.resource_path, ".svg", event.id)


func test_exactly_one_event_brings_the_cat_and_it_comes_once_for_sure() -> void:
	var cats: Array[GameEvent] = _events().filter(func(e: GameEvent) -> bool: return e.unlocks_pet)
	assert_eq(cats.size(), 1)
	for cat: GameEvent in cats:
		assert_true(cat.once, cat.id)
		assert_gt(cat.guaranteed_by_day, 0, cat.id)


func test_every_event_brings_something_and_can_be_picked() -> void:
	for event: GameEvent in _events():
		var brings: bool = (
			event.coins > 0
			or event.driftwood > 0
			or event.fill_tank
			or event.sale_ratio > 0.0
			or event.night_spawn != null
			or event.unlocks_pet
			or not event.decoration_id.is_empty()
		)
		assert_true(brings, event.id)
		assert_gt(event.weight, 0.0, event.id)


func test_an_event_ship_is_guided_home_for_driftwood_and_no_coins() -> void:
	assert_false(_ship_events().is_empty(), "the lost rowboat")
	for event: GameEvent in _ship_events():
		var type: ShipType = event.night_spawn.ship_type
		assert_true(ShipRules.counts_for_night(type), type.id)
		assert_false(ShipRules.is_rock_immune(type), "%s needs guiding past rocks" % type.id)
		assert_eq(ShipRules.exit_reward(type, 0.0, false, BALANCE), 0, type.id)
		assert_gt(type.driftwood_reward, 0, type.id)
		assert_lte(type.first_day, BALANCE.event_first_day, type.id)


## The shortest beam a night may be played with: the weathers of the days it covers, and
## a damaged lens from the day after the first storm can come.
func _shortest_beam(night: NightSchedule) -> Balance:
	var last_day: int = night.last_day if night.last_day > 0 else BALANCE.difficulty_cap_day
	var shortest: Balance = BALANCE
	var damage_day: int = 0
	for resource: Resource in ContentLoader.load_all(WEATHER_DIR):
		var weather: Weather = resource as Weather
		if weather.first_day > last_day:
			continue
		var b: Balance = WeatherRules.apply(BALANCE, weather)
		if b.beam_range_ratio < shortest.beam_range_ratio:
			shortest = b
		if weather.damage_count.y > 0:
			damage_day = weather.first_day + 1
	if damage_day == 0 or damage_day > last_day:
		return shortest
	var parts: Array[RepairPart] = []
	var ids: Array[String] = []
	for resource: Resource in ContentLoader.load_all(REPAIRS_DIR):
		var part: RepairPart = resource as RepairPart
		if part.stat == "beam_range_ratio":
			parts.append(part)
			ids.append(part.id)
	return RepairRules.apply(shortest, parts, ids)


## Every written night the event can come on, as written and mirrored when it may be, with
## the event's ship, as GameState.tonight() makes them, each with the shortest beam it meets.
func _nights_with(event: GameEvent) -> Dictionary:
	var width_px: float = 2.0 * NightRules.lighthouse_position(BALANCE, NightRules.base_size()).x
	var first: int = maxi(event.first_day, BALANCE.event_first_day)
	var found: Dictionary = {}
	for resource: Resource in ContentLoader.load_all(NIGHTS_DIR):
		var night: NightSchedule = resource as NightSchedule
		var last_day: int = night.last_day if night.last_day > 0 else BALANCE.difficulty_cap_day
		if last_day < first:
			continue
		var lead: ShipSpawn = NightVariants.follow_lead(night, event.night_spawn, BALANCE)
		assert_not_null(lead, "%s finds a lane to trail in %s" % [event.id, night.id])
		if lead == null:
			continue
		var with_ship: NightSchedule = NightVariants.with_follower(
			night, event.night_spawn, BALANCE
		)
		found[with_ship] = _shortest_beam(night)
		if night.can_mirror:
			found[NightVariants.mirrored(with_ship, width_px)] = found[with_ship]
	return found


func test_nights_with_an_event_ship_are_laid_out_without_the_fallback() -> void:
	for event: GameEvent in _ship_events():
		var nights: Dictionary = _nights_with(event)
		assert_false(nights.is_empty(), event.id)
		for night: NightSchedule in nights:
			for b: Balance in [BALANCE, nights[night] as Balance]:
				for layout_seed: int in FEW_SEEDS:
					var layout: HazardLayout = HazardGenerator.generate(night, b, layout_seed)
					var label: String = (
						"%s seed %d range %.3f" % [night.id, layout_seed, b.beam_range_ratio]
					)
					assert_false(layout.used_fallback, label)
					_assert_hull_clear(night, layout, label)


func _assert_hull_clear(night: NightSchedule, layout: HazardLayout, label: String) -> void:
	var follower: ShipSpawn = night.ships[night.ships.size() - 1]
	var half_width: float = follower.ship_type.width_px * BALANCE.ship_size_scale * 0.5
	var route: Curve2D = follower.route
	var length: float = route.get_baked_length()
	var gap: float = INF
	for i: int in ceili(length / SAMPLE_STEP_PX) + 1:
		var point: Vector2 = route.sample_baked(minf(i * SAMPLE_STEP_PX, length), true)
		for rock: RockData in layout.obstacles():
			gap = minf(gap, point.distance_to(rock.position) - rock.radius)
	assert_gt(gap, half_width, label + " event ship hull")


func test_an_event_ship_crosses_its_route_well_before_the_night_ends() -> void:
	for event: GameEvent in _ship_events():
		var type: ShipType = event.night_spawn.ship_type
		for night: NightSchedule in _nights_with(event):
			var follower: ShipSpawn = night.ships[night.ships.size() - 1]
			var end_s: float = BALANCE.first_ship_delay_s + follower.delay_after_first_s
			end_s += follower.route.get_baked_length() / type.speed
			# The fog horn holds every ship back for a while, once a night.
			end_s += BALANCE.fog_horn_duration_s * (1.0 - BALANCE.fog_horn_speed_ratio)
			assert_lt(end_s, BALANCE.night_duration_s, night.id)
