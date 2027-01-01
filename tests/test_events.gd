extends GutTest
## Tests for the event rules: which event a day brings, and which upgrade a sale is on. The
## events are made here, so tuning data/events changes nothing.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const TANK: Upgrade = preload("res://tests/fixtures/upgrade_tank.tres")
const WICK: Upgrade = preload("res://tests/fixtures/upgrade_wick.tres")
const WOOD: Upgrade = preload("res://tests/fixtures/upgrade_driftwood.tres")
const RUN_SEEDS: int = 400
const LAST_DAY: int = 40
## How far the share of days with an event may stray from the chance over RUN_SEEDS games.
const CHANCE_TOLERANCE: float = 0.03


func _event(id: String, weight: float = 1.0) -> GameEvent:
	var event: GameEvent = GameEvent.new()
	event.id = id
	event.weight = weight
	return event


func _cat() -> GameEvent:
	var cat: GameEvent = _event("cat")
	cat.once = true
	cat.guaranteed_by_day = 10
	cat.unlocks_pet = true
	return cat


func _events() -> Array[GameEvent]:
	return [_event("bottle"), _event("star"), _cat()]


## The events of one game, day after day, each day's seen list growing as GameState's does.
func _game(events: Array[GameEvent], run_seed: int, last_day: int = LAST_DAY) -> Array[String]:
	var seen: Array[String] = []
	var days: Array[String] = []
	for day: int in range(1, last_day + 1):
		var event: GameEvent = EventRules.pick(events, day, run_seed, seen, BALANCE)
		days.append(event.id if event != null else "")
		if event != null and not event.id in seen:
			seen.append(event.id)
	return days


func test_nothing_comes_before_the_first_event_day() -> void:
	for run_seed: int in RUN_SEEDS:
		for day: int in range(1, BALANCE.event_first_day):
			assert_null(EventRules.pick(_events(), day, run_seed, [], BALANCE), "day %d" % day)


func test_an_event_keeps_to_its_own_first_day() -> void:
	var late: GameEvent = _event("late")
	late.first_day = 8
	for run_seed: int in RUN_SEEDS:
		for day: int in range(1, 8):
			assert_null(EventRules.pick([late], day, run_seed, [], BALANCE))


func test_the_same_day_of_the_same_game_brings_the_same_event() -> void:
	var events: Array[GameEvent] = _events()
	for run_seed: int in [0, 7, 4242]:
		assert_eq(_game(events, run_seed), _game(events, run_seed), "seed %d" % run_seed)


func test_different_games_bring_different_events() -> void:
	var events: Array[GameEvent] = _events()
	assert_ne(_game(events, 1), _game(events, 2))


func test_an_event_that_comes_once_never_comes_again() -> void:
	for run_seed: int in RUN_SEEDS:
		var days: Array[String] = _game(_events(), run_seed)
		assert_eq(days.count("cat"), 1, "seed %d" % run_seed)


func test_the_cat_always_comes_by_day_10() -> void:
	for run_seed: int in RUN_SEEDS:
		var days: Array[String] = _game(_events(), run_seed, 10)
		assert_true("cat" in days, "seed %d" % run_seed)


func test_an_overdue_event_comes_before_any_roll() -> void:
	var cat: GameEvent = _cat()
	for run_seed: int in RUN_SEEDS:
		assert_eq(EventRules.pick([_event("bottle"), cat], 12, run_seed, [], BALANCE), cat)


func test_about_the_chance_of_days_bring_an_event() -> void:
	var events: Array[GameEvent] = [_event("bottle"), _event("star")]
	var with_event: int = 0
	var days: int = 0
	for run_seed: int in RUN_SEEDS:
		for day: int in range(BALANCE.event_first_day, 20):
			days += 1
			if EventRules.pick(events, day, run_seed, [], BALANCE) != null:
				with_event += 1
	var share: float = float(with_event) / days
	assert_almost_eq(share, BALANCE.event_chance_per_day, CHANCE_TOLERANCE)


func test_events_are_picked_by_weight() -> void:
	var common: GameEvent = _event("common", 3.0)
	var rare: GameEvent = _event("rare", 1.0)
	var never: GameEvent = _event("never", 0.0)
	var counts: Dictionary = {"common": 0, "rare": 0, "never": 0}
	for run_seed: int in RUN_SEEDS:
		for day: int in range(BALANCE.event_first_day, 20):
			var event: GameEvent = EventRules.pick(
				[common, rare, never], day, run_seed, [], BALANCE
			)
			if event != null:
				counts[event.id] += 1
	assert_eq(counts["never"], 0)
	var share: float = float(counts["common"]) / (counts["common"] + counts["rare"])
	assert_almost_eq(share, 0.75, 0.04)


func test_no_events_bring_nothing() -> void:
	for day: int in range(1, LAST_DAY):
		assert_null(EventRules.pick([], day, 3, [], BALANCE))


func test_a_sale_is_on_an_upgrade_not_at_its_top_level() -> void:
	var levels: Dictionary = {TANK.id: TANK.max_level, WOOD.id: WOOD.max_level}
	for day: int in range(1, LAST_DAY):
		var target: Upgrade = EventRules.sale_target([TANK, WICK, WOOD], levels, day, 11)
		assert_eq(target, WICK, "day %d" % day)


func test_a_sale_picks_among_the_upgrades_and_keeps_to_its_day() -> void:
	var picked: Dictionary = {}
	for day: int in range(1, LAST_DAY):
		var target: Upgrade = EventRules.sale_target([TANK, WICK, WOOD], {}, day, 5)
		assert_eq(target, EventRules.sale_target([TANK, WICK, WOOD], {}, day, 5))
		picked[target.id] = true
	assert_eq(picked.size(), 3)


func test_there_is_no_sale_when_every_upgrade_is_at_its_top_level() -> void:
	var levels: Dictionary = {TANK.id: TANK.max_level, WICK.id: WICK.max_level}
	assert_null(EventRules.sale_target([TANK, WICK], levels, 5, 1))
	assert_null(EventRules.sale_target([], {}, 5, 1))


func test_a_sale_never_comes_with_nothing_to_sell() -> void:
	var sale: GameEvent = _event("sale")
	sale.sale_ratio = 0.2
	var bottle: GameEvent = _event("bottle")
	var maxed: Dictionary = {TANK.id: TANK.max_level}
	assert_eq(EventRules.possible([sale, bottle], [TANK], maxed), [bottle] as Array[GameEvent])
	assert_eq(EventRules.possible([sale, bottle], [TANK], {}), [sale, bottle] as Array[GameEvent])
