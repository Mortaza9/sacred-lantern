extends GutTest
## Plays the real GameState from a new game on day 1 to day 40, the way the day hub, the night
## and the results card drive it, with made-up night results, and checks what must hold on the
## way: every day has a night and a weather, saving and loading changes nothing, no stock goes
## negative, the tank never overflows, upgrades stay within their levels, the cat arrives,
## events come at most once a day, the island follows the ships saved, and the letters arrive.
##
## It reads data/ on purpose (a content test, like test_economy_curve.gd): it runs the shipped
## nights, weather, events, upgrades, repairs and letters, and a failure means the content or
## the flow between the days broke a rule, not that a number was tuned. No night is sailed; each
## one is finished with a result made from its ship list. The keeper is simple: it fixes what
## the storms broke, buys oil when the tank is low, then buys the cheapest upgrade it can afford
## until nothing is left to buy, and reads every new letter.
##
## The game is saved to the test save file (tests/pre_run.gd), never the player's.

const TRANSLATIONS_PATH: String = "res://localization/translations.csv"
const SHIPS_DIR: String = "res://data/ships"
const LAST_DAY: int = 40
## Each game has its own run_seed: its own nights, mirroring, weather and events.
const RUN_SEEDS: Array[int] = [1111, 2222, 3333]
## The spec's ship counts (min, max) by first day of each band, not counting extras.
const SHIP_BANDS: Array[Vector3i] = [
	Vector3i(1, 4, 4), Vector3i(4, 5, 6), Vector3i(11, 6, 7), Vector3i(21, 7, 8)
]
## The days the spec names a weather for.
const RAIN_DAY: int = 4
const FOG_DAY: int = 12
const STORM_DAY: int = 22
const CAT_BY_DAY: int = 10
## A wreck every few nights, starting on the first day that is one (day 3).
const WRECK_EVERY_DAYS: int = 9
const WRECK_DAY_REMAINDER: int = 3
const COINS_PER_SAVED_SHIP: int = 12
## The night burns this share of the oil the tank holds at dusk.
const OIL_BURNT_RATIO: float = 0.5
## The keeper buys oil when the tank is below this share of it, in at most this many steps.
const LOW_OIL_RATIO: float = 0.3
const MOST_OIL_STEPS: int = 2
const EPSILON: float = 0.001
## A letter's text keys: every property of a content Resource that ends with this is one.
const KEY_SUFFIX: String = "_key"

## One game per run seed, each a Dictionary from _play().
var _games: Array[Dictionary] = []
## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	_read_translations()
	for run_seed: int in RUN_SEEDS:
		_games.append(_play(run_seed))
	_reset_game_state()


func after_all() -> void:
	_reset_game_state()


func _reset_game_state() -> void:
	SaveManager.delete_save()
	GameState.selected_night = null
	GameState.selected_weather = null
	GameState.night_layout = null
	GameState.last_night_result = null
	GameState.from_dict({})


func _read_translations() -> void:
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


# --- Playing one game ---


## Plays days 1 to LAST_DAY. The game's record: one Dictionary per day (what the day started
## with), and "problems", a list of messages per kind of rule broken while playing.
func _play(run_seed: int) -> Dictionary:
	SaveManager.delete_save()
	GameState.new_game()
	GameState.run_seed = run_seed
	var game: Dictionary = {"run_seed": run_seed, "days": [], "problems": {}, "sighted": 0}
	game["total_ships"] = 0
	watch_signals(GameState)
	for day: int in range(1, LAST_DAY + 1):
		if GameState.day != day:
			_problem(game, "flow", "day %d: the game is on day %d" % [day, GameState.day])
			break
		var record: Dictionary = _start_of_day(game)
		(game["days"] as Array).append(record)
		_shop(game)
		_sail_night(game, record)
	var levels: int = 0
	for upgrade: Upgrade in GameState.upgrades:
		levels += GameState.get_upgrade_level(upgrade.id)
	game["levels_total"] = levels
	return game


func _problem(game: Dictionary, kind: String, message: String) -> void:
	var problems: Dictionary = game["problems"]
	if not problems.has(kind):
		problems[kind] = []
	(problems[kind] as Array).append(message)


## What the day looks like as it dawns, asked twice, and again after a save and a load.
func _start_of_day(game: Dictionary) -> Dictionary:
	var night: NightSchedule = GameState.tonight()
	var record: Dictionary = {
		"day": GameState.day,
		"has_night": night != null,
		"weather": _weather_id(GameState.tonight_weather()),
		"night": _signature(night),
		"night_again": _signature(GameState.tonight()),
		"weather_again": _weather_id(GameState.tonight_weather()),
		"extras": _extras(),
		"pet": GameState.pet_unlocked,
		"event_id": GameState.today_event_id,
		"stage": GameState.island_stage(),
		"saved_total": GameState.ships_saved_total,
		"sightings": GameState.ghost_sightings,
		"sighted": game["sighted"],
	}
	if night != null:
		var planned: NightSchedule = NightPlanner.pick(
			GameState.nights,
			GameState.day,
			GameState.run_seed,
			GameState.balance.difficulty_cap_day
		)
		record["base_ships"] = night.ships.size() - record["extras"]
		record["planned_ships"] = planned.ships.size()
	_round_trip(record)
	_record_letters(game, record)
	_check_stock(game, "dawn")
	return record


## Saves and loads the game, and records what changed and whether the night and weather of the
## day are still the same.
func _round_trip(record: Dictionary) -> void:
	var before: Dictionary = GameState.to_dict()
	SaveManager.save_game()
	GameState.from_dict({})
	# Tonight's made copy is forgotten too, so it is made again from the loaded day and seed.
	GameState._tonight = null
	GameState._tonight_key = []
	SaveManager.load_game()
	record["diff"] = _diff(before, GameState.to_dict())
	record["night_loaded"] = _signature(GameState.tonight())
	record["weather_loaded"] = _weather_id(GameState.tonight_weather())


## Extra ships tonight: the one today's event sends and the weather's visitor.
func _extras() -> int:
	var extras: int = 0
	if GameState.tonight_event_ship() != null:
		extras += 1
	if GameState.tonight_visitor() != null:
		extras += 1
	return extras


func _weather_id(weather: Weather) -> String:
	return weather.id if weather != null else ""


## A night as played, for comparing two: its id and every ship's type and route ends.
func _signature(night: NightSchedule) -> String:
	if night == null:
		return ""
	var parts: PackedStringArray = [night.id]
	for spawn: ShipSpawn in night.ships:
		var route: Curve2D = spawn.route
		var last: int = route.point_count - 1
		parts.append(
			(
				"%s %s %s %s"
				% [
					spawn.ship_type.id,
					route.get_point_position(0),
					route.get_point_position(last),
					spawn.delay_after_first_s
				]
			)
		)
	return "|".join(parts)


## What differs between two saved games, or an empty string. Numbers are compared with a small
## margin, as the file writes them as text.
func _diff(a: Dictionary, b: Dictionary) -> String:
	var found: PackedStringArray = []
	for key: Variant in a:
		if not b.has(key):
			found.append("%s missing" % key)
		elif not _same(a[key], b[key]):
			found.append("%s: %s became %s" % [key, a[key], b[key]])
	for key: Variant in b:
		if not a.has(key):
			found.append("%s appeared" % key)
	return ", ".join(found)


func _same(a: Variant, b: Variant) -> bool:
	var numbers: bool = (a is int or a is float) and (b is int or b is float)
	if numbers:
		return absf(float(a) - float(b)) < EPSILON
	return a == b


## The mailbox as it stands: a valid list, and the letters read, as the keeper opens each.
func _record_letters(game: Dictionary, record: Dictionary) -> void:
	var counters: Dictionary = {
		"day": GameState.day,
		"ships_saved": GameState.ships_saved_total,
		"wrecks": GameState.wrecks_total
	}
	var ids: Array[String] = []
	var valid: bool = true
	for letter: Letter in GameState.mailbox_letters():
		valid = valid and letter != null and not letter.id in ids
		valid = valid and LetterRules.is_unlocked(letter, counters)
		ids.append(letter.id)
	var unread: Array[String] = []
	for letter: Letter in GameState.mailbox_letters(true):
		unread.append(letter.id)
	for id: String in unread:
		valid = valid and id in ids and not id in GameState.letters_read
		GameState.mark_letter_read(id)
	record["letters"] = ids
	record["letters_valid"] = valid
	record["unread_after_reading"] = GameState.mailbox_letters(true).size()
	record["wrecks"] = GameState.wrecks_total
	game["letters_read"] = GameState.letters_read.size()


# --- The keeper's day ---


## Fixes the storms' damage, buys oil when low, then the cheapest upgrade it can afford.
func _shop(game: Dictionary) -> void:
	for part: RepairPart in GameState.damaged_repair_parts():
		if GameState.can_repair(part):
			GameState.repair(part)
	for part: RepairPart in GameState.damaged_repair_parts():
		if GameState.can_repair(part):
			_problem(game, "repair", "day %d: %s is still broken" % [GameState.day, part.id])
	_check_stock(game, "repair")
	var steps: int = 0
	var step: float = GameState.balance.oil_buy_step_units
	while GameState.oil < LOW_OIL_RATIO * GameState.tank_size() and steps < MOST_OIL_STEPS:
		if not GameState.buy_oil(step):
			break
		steps += 1
	_check_stock(game, "oil")
	var upgrade: Upgrade = _cheapest_affordable()
	while upgrade != null:
		var coins: int = GameState.coins
		var price: int = GameState.upgrade_price(upgrade)
		var level: int = GameState.get_upgrade_level(upgrade.id)
		GameState.buy_upgrade(upgrade)
		if GameState.coins != coins - price or GameState.get_upgrade_level(upgrade.id) != level + 1:
			_problem(game, "purchase", "%s at day %d" % [upgrade.id, GameState.day])
			break
		_check_stock(game, "upgrade")
		upgrade = _cheapest_affordable()


func _cheapest_affordable() -> Upgrade:
	var best: Upgrade = null
	for upgrade: Upgrade in GameState.upgrades:
		if not GameState.can_buy_upgrade(upgrade):
			continue
		if best == null or GameState.upgrade_price(upgrade) < GameState.upgrade_price(best):
			best = upgrade
	return best


## Nothing is negative, the tank holds at most its size, and no upgrade is past its top level.
func _check_stock(game: Dictionary, when: String) -> void:
	var where: String = "day %d %s" % [GameState.day, when]
	if GameState.coins < 0 or GameState.driftwood < 0 or GameState.oil < 0.0:
		_problem(
			game,
			"negative",
			(
				"%s: coins %d, driftwood %d, oil %f"
				% [where, GameState.coins, GameState.driftwood, GameState.oil]
			)
		)
	if GameState.oil > GameState.tank_size() + EPSILON:
		_problem(
			game, "overflow", "%s: oil %f, tank %f" % [where, GameState.oil, GameState.tank_size()]
		)
	for upgrade: Upgrade in GameState.upgrades:
		var level: int = GameState.get_upgrade_level(upgrade.id)
		if level < 0 or level > upgrade.max_level:
			_problem(game, "levels", "%s: %s is level %d" % [where, upgrade.id, level])


## Lights the lamp as the day hub does, plays a night that burns half the oil, and finishes it
## with a result made from the night's ships, as the night does at its end.
func _sail_night(game: Dictionary, record: Dictionary) -> void:
	var day: int = GameState.day
	var night: NightSchedule = GameState.tonight()
	if night == null:
		_problem(game, "flow", "day %d has no night" % day)
		return
	GameState.selected_night = night
	GameState.selected_weather = GameState.tonight_weather()
	var visited: bool = GameState.tonight_visitor() != null
	GameState.begin_night(night)
	if GameState.phase != GameState.Phase.NIGHT or GameState.night_layout == null:
		_problem(game, "flow", "day %d: the night did not begin" % day)
	GameState.set_oil(GameState.oil * (1.0 - OIL_BURNT_RATIO))
	var result: NightResult = _result_for(record)
	var events_before: int = get_signal_emit_count(GameState, "event_arrived")
	GameState.finish_night(result)
	var arrived: int = get_signal_emit_count(GameState, "event_arrived") - events_before
	record["events_at_dawn"] = arrived
	var has_event: bool = not GameState.today_event_id.is_empty()
	record["dawn_event_matches"] = (arrived == 1) == has_event
	if GameState.day != day + 1 or GameState.phase != GameState.Phase.DAY:
		_problem(game, "flow", "day %d did not end in the next day" % day)
	game["total_ships"] = int(game["total_ships"]) + night.ships.size()
	if visited:
		game["sighted"] = int(game["sighted"]) + 1
	_check_stock(game, "dawn after night")


## A made-up night: every ship saved but one on a wreck day, a visitor sighted and a rowboat
## guided home when the night has them.
func _result_for(record: Dictionary) -> NightResult:
	var ships: int = int(record["base_ships"]) + int(record["extras"])
	var wrecked: int = 1 if GameState.day % WRECK_EVERY_DAYS == WRECK_DAY_REMAINDER else 0
	var saved: int = ships - wrecked
	var result: NightResult = NightResult.new(
		saved, wrecked, saved * COINS_PER_SAVED_SHIP, 1.0 - OIL_BURNT_RATIO
	)
	var visitor: ShipSpawn = GameState.tonight_visitor()
	var rowboat: ShipSpawn = GameState.tonight_event_ship()
	if visitor != null:
		result.sighted_visitor = visitor.ship_type
	if rowboat != null:
		result.guided_driftwood = 5
	return result


# --- What every game must show ---


func _problems(game: Dictionary, kind: String) -> Array:
	return (game["problems"] as Dictionary).get(kind, [])


func _each_day(check: Callable) -> void:
	for game: Dictionary in _games:
		for record: Dictionary in game["days"]:
			check.call(game, record)


func test_every_game_reaches_day_40() -> void:
	for game: Dictionary in _games:
		assert_eq((game["days"] as Array).size(), LAST_DAY, "seed %d" % game["run_seed"])
		assert_eq(_problems(game, "flow"), [], "seed %d" % game["run_seed"])


func test_every_day_has_a_night_and_a_weather() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_true(r["has_night"], "%s: a night" % where)
			assert_ne(r["weather"], "", "%s: a weather" % where)
	)


func test_every_night_has_the_spec_ship_count_for_its_day() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var band: Vector3i = _band(r["day"])
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_between(r["base_ships"], band.y, band.z, "%s: ships" % where)
			assert_eq(r["planned_ships"], r["base_ships"], "%s: extras counted apart" % where)
	)


## The band a day falls in: first day, fewest ships, most ships.
func _band(day: int) -> Vector3i:
	var found: Vector3i = SHIP_BANDS[0]
	for band: Vector3i in SHIP_BANDS:
		if day >= band.x:
			found = band
	return found


func test_the_spec_names_the_weather_of_days_4_12_and_22() -> void:
	var expected: Dictionary = {RAIN_DAY: "rain", FOG_DAY: "fog", STORM_DAY: "storm"}
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			if expected.has(r["day"]):
				assert_eq(r["weather"], expected[r["day"]], "seed %d" % game["run_seed"])
	)


func test_a_day_keeps_its_night_and_weather_when_asked_again() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_eq(r["night_again"], r["night"], "%s: night" % where)
			assert_eq(r["weather_again"], r["weather"], "%s: weather" % where)
	)


func test_a_day_keeps_its_night_and_weather_after_saving_and_loading() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_eq(r["night_loaded"], r["night"], "%s: night" % where)
			assert_eq(r["weather_loaded"], r["weather"], "%s: weather" % where)
	)


func test_saving_and_loading_changes_no_state() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_eq(r["diff"], "", "%s: what changed" % where)
	)


func test_a_save_holds_every_piece_of_state_the_game_keeps() -> void:
	var saved: Dictionary = GameState.to_dict()
	var wanted: Array[String] = [
		"day",
		"coins",
		"driftwood",
		"oil",
		"upgrade_levels",
		"damaged_parts",
		"events_seen",
		"today_event_id",
		"sale_upgrade_id",
		"pet_unlocked",
		"decorations",
		"ghost_sightings",
		"letters_read",
		"ships_saved_total",
		"wrecks_total",
		"run_seed",
	]
	for key: String in wanted:
		assert_true(saved.has(key), "%s is saved" % key)


func test_nothing_ever_goes_negative_or_overflows_and_upgrades_stay_in_range() -> void:
	for game: Dictionary in _games:
		var where: String = "seed %d" % game["run_seed"]
		assert_eq(_problems(game, "negative"), [], "%s: negative" % where)
		assert_eq(_problems(game, "overflow"), [], "%s: the tank" % where)
		assert_eq(_problems(game, "levels"), [], "%s: upgrade levels" % where)
		assert_eq(_problems(game, "purchase"), [], "%s: purchases" % where)


func test_the_keeper_buys_upgrades_and_fixes_damage_over_the_game() -> void:
	for game: Dictionary in _games:
		var where: String = "seed %d" % game["run_seed"]
		assert_gt(game["levels_total"], 0, "%s: upgrades bought" % where)
		assert_eq(_problems(game, "repair"), [], "%s: damage left when affordable" % where)


func test_the_cat_has_arrived_by_day_10() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			if r["day"] >= CAT_BY_DAY:
				assert_true(r["pet"], "seed %d day %d: the cat" % [game["run_seed"], r["day"]])
	)


func test_at_most_one_event_a_day_and_it_matches_the_day() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			if not r.has("events_at_dawn"):
				return
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_lte(r["events_at_dawn"], 1, "%s: events" % where)
			assert_true(r["dawn_event_matches"], "%s: event and today's event" % where)
	)


func test_the_island_stage_follows_the_ships_saved() -> void:
	for game: Dictionary in _games:
		var last_needed: int = -1
		for record: Dictionary in game["days"]:
			var stage: IslandStage = record["stage"]
			var total: int = record["saved_total"]
			var where: String = "seed %d day %d" % [game["run_seed"], record["day"]]
			assert_not_null(stage, "%s: a stage" % where)
			if stage == null:
				continue
			assert_lte(stage.ships_saved_needed, total, "%s: reached" % where)
			for other: IslandStage in GameState.island_stages:
				if other.ships_saved_needed <= total:
					assert_lte(other.ships_saved_needed, stage.ships_saved_needed, where)
			assert_gte(stage.ships_saved_needed, last_needed, "%s: never shrinks" % where)
			last_needed = stage.ships_saved_needed


func test_ghost_sightings_are_counted_once_a_night() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_eq(r["sightings"], r["sighted"], "%s: sightings" % where)
	)


func test_the_mailbox_is_a_valid_list_every_day() -> void:
	_each_day(
		func(game: Dictionary, r: Dictionary) -> void:
			var where: String = "seed %d day %d" % [game["run_seed"], r["day"]]
			assert_true(r["letters_valid"], "%s: valid list" % where)
			assert_eq(r["unread_after_reading"], 0, "%s: all read" % where)
	)


func test_letters_only_arrive_and_never_leave() -> void:
	for game: Dictionary in _games:
		var before: Array = []
		for record: Dictionary in game["days"]:
			for id: String in before:
				assert_has(
					record["letters"], id, "seed %d day %d" % [game["run_seed"], record["day"]]
				)
			before = record["letters"]


## Every letter in data/letters arrives in a game of 40 days, and the wreck letters need no more
## wrecks than ships sailed.
## TODO (step 13): the 30 letters come with step 13; then also check the count is 30 and that
## each thread's letters arrive in the order of the story outline.
func test_every_letter_that_exists_arrives_by_day_40() -> void:
	for game: Dictionary in _games:
		var arrived: Array = (game["days"] as Array).back()["letters"]
		for letter: Letter in GameState.letters:
			var where: String = (
				"seed %d %s (%s)" % [game["run_seed"], letter.id, letter.unlock_condition]
			)
			assert_true(LetterRules.is_valid_condition(letter.unlock_condition), where)
			var parts: PackedStringArray = letter.unlock_condition.split(":")
			if parts[0] == "wrecks":
				assert_lte(parts[1].to_int(), int(game["total_ships"]), "%s: wrecks" % where)
			elif parts[0] == "day":
				assert_lte(parts[1].to_int(), LAST_DAY, "%s: day" % where)
				assert_has(_letters_at(game, LAST_DAY), letter.id, where)
			else:
				assert_has(arrived, letter.id, "%s: ships saved" % where)


## The letters in the mailbox at the start of a day.
func _letters_at(game: Dictionary, day: int) -> Array:
	for record: Dictionary in game["days"]:
		if record["day"] == day:
			return record["letters"]
	return []


# --- Texts ---


## Every text key that shipped content names, as [owner, key] pairs.
func _text_keys() -> Array[Array]:
	var found: Array[Array] = []
	var content: Array[Resource] = []
	content.append_array(ContentLoader.load_all(SHIPS_DIR))
	for list: Array in [
		GameState.upgrades,
		GameState.repair_parts,
		GameState.events,
		GameState.island_stages,
		GameState.decoration_items,
		GameState.weathers,
		GameState.nights,
		GameState.letters
	]:
		content.append_array(list)
	for res: Resource in content:
		for prop: Dictionary in res.get_script().get_script_property_list():
			var prop_name: String = prop["name"]
			if prop_name.ends_with(KEY_SUFFIX):
				found.append([res.resource_path.get_file(), prop_name, res.get(prop_name)])
	return found


func test_every_text_key_of_the_shipped_content_is_translated() -> void:
	var keys: Array[Array] = _text_keys()
	assert_gt(keys.size(), 0)
	for entry: Array in keys:
		var where: String = "%s.%s" % [entry[0], entry[1]]
		var key: String = entry[2]
		assert_ne(key, "", "%s names a key" % where)
		assert_true(_texts.has(key), "%s: %s is in translations.csv" % [where, key])
		if _texts.has(key):
			assert_ne((_texts[key] as Array)[0], "", "%s: %s has English" % [where, key])
			assert_ne((_texts[key] as Array)[1], "", "%s: %s has French" % [where, key])
