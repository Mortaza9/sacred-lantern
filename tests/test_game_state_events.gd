# gdlint: disable=max-public-methods
extends GutTest
## Tests for GameState's events: each is given once at dawn, saved with the new day, never
## given again by loading, and a sale lasts the day. The events are made here, so tuning
## data/events changes nothing.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const CLEAR: Weather = preload("res://tests/fixtures/weather_clear.tres")
const TANK: Upgrade = preload("res://tests/fixtures/upgrade_tank.tres")
const WICK: Upgrade = preload("res://tests/fixtures/upgrade_wick.tres")
const NIGHT: NightSchedule = preload("res://tests/fixtures/night_hazards.tres")
const FISHING: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const EPSILON: float = 0.0001
## A day events can come on, with the game's run seed.
const DAY: int = 5
const RUN_SEED: int = 4242

var _shipped_balance: Balance
var _shipped_events: Array[GameEvent] = []
var _shipped_upgrades: Array[Upgrade] = []
var _shipped_nights: Array[NightSchedule] = []
var _shipped_weathers: Array[Weather] = []


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_events = GameState.events.duplicate()
	_shipped_upgrades = GameState.upgrades.duplicate()
	_shipped_nights = GameState.nights.duplicate()
	_shipped_weathers = GameState.weathers.duplicate()
	GameState.balance = BALANCE
	GameState.events.assign([])
	GameState.upgrades.assign([TANK, WICK])
	GameState.nights.assign([NIGHT])
	GameState.weathers.assign([CLEAR])
	GameState.from_dict({})
	SaveManager.delete_save()


func after_each() -> void:
	SaveManager.delete_save()
	GameState.balance = _shipped_balance
	GameState.events.assign(_shipped_events)
	GameState.upgrades.assign(_shipped_upgrades)
	GameState.nights.assign(_shipped_nights)
	GameState.weathers.assign(_shipped_weathers)
	GameState.selected_weather = null
	GameState.selected_night = null
	GameState.night_layout = null
	GameState.from_dict({})


## An event that comes on every day events can come on, as it is always overdue.
func _sure(id: String) -> GameEvent:
	var event: GameEvent = GameEvent.new()
	event.id = id
	event.guaranteed_by_day = 1
	return event


## Only these events can come.
func _only(events: Array[GameEvent]) -> void:
	GameState.events.assign(events)


## Finishes the night before this day, so this day dawns.
func _dawn(day: int = DAY, result: NightResult = null) -> NightResult:
	GameState.day = day - 1
	GameState.run_seed = RUN_SEED
	GameState.selected_weather = CLEAR
	var played: NightResult = result if result != null else NightResult.new(2, 0, 0, 0.5)
	GameState.finish_night(played)
	return played


func test_a_day_without_events_brings_none() -> void:
	_dawn()
	assert_null(GameState.today_event())
	assert_eq(GameState.today_event_id, "")


func test_no_event_comes_before_the_first_event_day() -> void:
	_only([_sure("bottle")])
	_dawn(BALANCE.event_first_day - 1)
	assert_null(GameState.today_event())
	_dawn(BALANCE.event_first_day)
	assert_eq(GameState.today_event_id, "bottle")


func test_a_bottle_brings_its_coins_once() -> void:
	var bottle: GameEvent = _sure("bottle")
	bottle.coins = 20
	_only([bottle])
	GameState.coins = 7
	_dawn()
	assert_eq(GameState.coins, 27)
	assert_eq(GameState.today_event(), bottle)
	assert_eq(GameState.events_seen, ["bottle"] as Array[String])


func test_the_event_arrives_with_its_id() -> void:
	_only([_sure("bottle")])
	watch_signals(GameState)
	_dawn()
	assert_signal_emitted_with_parameters(GameState, "event_arrived", ["bottle"])


func test_a_seagull_leaves_its_shell_only_the_first_time() -> void:
	var seagull: GameEvent = _sure("seagull")
	seagull.coins = 5
	seagull.decoration_id = "shell"
	_only([seagull])
	_dawn(DAY)
	_dawn(DAY + 1)
	assert_eq(GameState.coins, 10)
	assert_eq(GameState.decorations, ["shell"] as Array[String])
	assert_eq(GameState.events_seen, ["seagull"] as Array[String])


func test_a_shooting_star_fills_the_tank_and_no_more() -> void:
	var star: GameEvent = _sure("star")
	star.fill_tank = true
	_only([star])
	GameState.upgrade_levels = {"tank": 1}
	GameState.set_oil(3.0)
	_dawn()
	assert_almost_eq(GameState.oil, GameState.tank_size(), EPSILON)
	assert_almost_eq(GameState.tank_size(), BALANCE.tank_size + TANK.value_per_level, EPSILON)


func test_the_ration_is_still_told_on_a_shooting_star_day() -> void:
	var star: GameEvent = _sure("star")
	star.fill_tank = true
	_only([star])
	GameState.set_oil(0.0)
	_dawn()
	assert_almost_eq(GameState.last_ration, BALANCE.oil_ration_per_day, EPSILON)


func test_a_stray_cat_unlocks_the_pet_once() -> void:
	var cat: GameEvent = _sure("cat")
	cat.once = true
	cat.unlocks_pet = true
	_only([cat])
	_dawn(DAY)
	assert_true(GameState.pet_unlocked)
	_dawn(DAY + 1)
	assert_null(GameState.today_event(), "a once-only event never comes again")
	assert_true(GameState.pet_unlocked)


func _sale() -> GameEvent:
	var sale: GameEvent = _sure("sale")
	sale.sale_ratio = 0.2
	return sale


func test_a_sale_takes_its_share_off_one_upgrade_today() -> void:
	_only([_sale()])
	_dawn()
	assert_has(["tank", "wick"], GameState.sale_upgrade_id)
	for u: Upgrade in [TANK, WICK]:
		var full: int = u.coin_costs[0]
		var on_sale: bool = u.id == GameState.sale_upgrade_id
		var expected: int = roundi(full * 0.8) if on_sale else full
		assert_eq(GameState.upgrade_price(u), expected, u.id)
		assert_eq(GameState.is_on_sale(u), on_sale, u.id)


func test_a_sale_ends_with_the_day() -> void:
	_only([_sale()])
	_dawn()
	var on_sale: String = GameState.sale_upgrade_id
	_only([])
	_dawn(DAY + 1)
	assert_eq(GameState.sale_upgrade_id, "")
	for u: Upgrade in [TANK, WICK]:
		assert_eq(GameState.upgrade_price(u), u.coin_costs[0], on_sale)


func test_the_sale_price_is_what_buying_costs_and_buying_ends_the_sale() -> void:
	_only([_sale()])
	GameState.upgrade_levels = {"tank": TANK.max_level}
	_dawn()
	assert_eq(GameState.sale_upgrade_id, "wick", "the only upgrade not at its top level")
	GameState.coins = roundi(WICK.coin_costs[0] * 0.8)
	assert_true(GameState.can_buy_upgrade(WICK))
	assert_true(GameState.buy_upgrade(WICK))
	assert_eq(GameState.coins, 0)
	assert_eq(GameState.sale_upgrade_id, "")
	assert_eq(GameState.upgrade_price(WICK), WICK.coin_costs[1])


func test_no_sale_comes_when_every_upgrade_is_at_its_top_level() -> void:
	_only([_sale()])
	GameState.upgrade_levels = {"tank": TANK.max_level, "wick": WICK.max_level}
	_dawn()
	assert_null(GameState.today_event())
	assert_eq(GameState.sale_upgrade_id, "")


func test_the_dawn_save_keeps_the_event_and_loading_never_gives_it_again() -> void:
	var bottle: GameEvent = _sure("bottle")
	bottle.coins = 20
	_only([bottle])
	_dawn()
	var coins: int = GameState.coins
	GameState.from_dict({})
	assert_true(SaveManager.load_game())
	assert_eq(GameState.coins, coins)
	assert_eq(GameState.today_event_id, "bottle")
	assert_true(SaveManager.load_game())
	assert_eq(GameState.coins, coins)


func test_a_night_cut_short_replays_the_day_with_its_event_given_once() -> void:
	var bottle: GameEvent = _sure("bottle")
	bottle.coins = 20
	_only([bottle])
	_dawn()
	var coins: int = GameState.coins
	GameState.begin_night(NIGHT)
	GameState.from_dict(GameState.to_save_dict())
	assert_eq(GameState.coins, coins)
	assert_eq(GameState.today_event_id, "bottle")
	assert_eq(GameState.day, DAY)


func test_the_card_is_due_once_a_day_and_again_after_loading() -> void:
	_only([_sure("bottle")])
	_dawn()
	assert_true(GameState.event_card_due())
	GameState.mark_event_card_shown()
	assert_false(GameState.event_card_due())
	GameState.from_dict(GameState.to_dict())
	assert_true(GameState.event_card_due(), "a loaded day shows its event again")


func test_no_card_is_due_on_a_day_without_an_event() -> void:
	_dawn()
	assert_false(GameState.event_card_due())


func test_events_round_trip_through_a_version_three_save() -> void:
	_only([_sure("bottle"), _sale()])
	GameState.from_dict({})
	GameState.today_event_id = "sale"
	GameState.events_seen.assign(["bottle", "sale"])
	GameState.sale_upgrade_id = "wick"
	GameState.pet_unlocked = true
	assert_true(SaveManager.save_game())
	GameState.from_dict({})
	assert_true(SaveManager.load_game())
	assert_eq(GameState.today_event_id, "sale")
	assert_eq(GameState.events_seen, ["bottle", "sale"] as Array[String])
	assert_eq(GameState.sale_upgrade_id, "wick")
	assert_true(GameState.pet_unlocked)


func test_a_save_from_before_events_loads_with_none() -> void:
	_only([_sure("bottle")])
	GameState.pet_unlocked = true
	GameState.from_dict({"version": 3, "day": 8, "coins": 40})
	assert_eq(GameState.today_event_id, "")
	assert_eq(GameState.events_seen.size(), 0)
	assert_eq(GameState.sale_upgrade_id, "")
	assert_false(GameState.pet_unlocked)
	assert_eq(GameState.day, 8)


func test_unknown_or_damaged_event_values_are_dropped_on_load() -> void:
	_only([_sure("bottle"), _sale()])
	(
		GameState
		. from_dict(
			{
				"today_event_id": "comet",
				"events_seen": ["bottle", "comet", 3, "bottle"],
				"sale_upgrade_id": "wick",
				"pet_unlocked": "yes",
			}
		)
	)
	assert_eq(GameState.today_event_id, "")
	assert_eq(GameState.events_seen, ["bottle"] as Array[String])
	assert_eq(GameState.sale_upgrade_id, "", "no sale on a day whose event is not one")
	assert_false(GameState.pet_unlocked)
	GameState.from_dict({"today_event_id": "sale", "sale_upgrade_id": "sails"})
	assert_eq(GameState.sale_upgrade_id, "", "an upgrade no longer in data/ is dropped")


func _rowboat_event() -> GameEvent:
	var rowboat: ShipType = FISHING.duplicate() as ShipType
	rowboat.id = "rowboat"
	rowboat.speed = 30.0
	rowboat.reward = 0
	rowboat.driftwood_reward = 5
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = rowboat
	spawn.delay_after_first_s = 6.0
	var event: GameEvent = _sure("rowboat")
	event.night_spawn = spawn
	return event


func test_a_lost_rowboat_sails_tonight_only() -> void:
	var event: GameEvent = _rowboat_event()
	_only([event])
	_dawn()
	var tonight: NightSchedule = GameState.tonight()
	assert_eq(tonight.ships.size(), NIGHT.ships.size() + 1)
	var last: ShipSpawn = tonight.ships[tonight.ships.size() - 1]
	assert_eq(last.ship_type, event.night_spawn.ship_type)
	assert_not_null(last.route, "it trails a lane of the night")
	assert_eq(NIGHT.ships.size(), 3, "the written night is untouched")
	_only([])
	_dawn(DAY + 1)
	assert_eq(GameState.tonight().ships.size(), NIGHT.ships.size())


func test_guiding_a_ship_home_brings_its_driftwood() -> void:
	var result: NightResult = NightResult.new(3, 0, 20, 0.5)
	result.guided_driftwood = 5
	_dawn(DAY, result)
	assert_eq(result.driftwood, 5)
	assert_eq(GameState.driftwood, 5)
