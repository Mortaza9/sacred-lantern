# gdlint: disable=max-public-methods
extends GutTest
## Tests for the oil price, the dawn ration, upgrade costs and the GameState purchases and
## night end that use them.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const TANK_FIXTURE: Upgrade = preload("res://tests/fixtures/upgrade_tank.tres")
const BOAT_FIXTURE: Upgrade = preload("res://tests/fixtures/upgrade_driftwood.tres")
const STARTING_COINS: int = 25

## The game's own tuning and upgrades, put back after each test.
var _shipped_balance: Balance
var _shipped_upgrades: Array[Upgrade]
var _shipped_nights: Array[NightSchedule]


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_upgrades = GameState.upgrades
	_shipped_nights = GameState.nights
	GameState.balance = BALANCE
	GameState.upgrades = []
	GameState.from_dict({})


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.upgrades = _shipped_upgrades
	GameState.nights = _shipped_nights
	GameState.from_dict({})


func _upgrade(id: String, stat: String, per_level: float, costs: Array[int]) -> Upgrade:
	var u: Upgrade = Upgrade.new()
	u.id = id
	u.stat = stat
	u.value_per_level = per_level
	u.max_level = costs.size()
	u.coin_costs = costs
	return u


func _tank_upgrade() -> Upgrade:
	var costs: Array[int] = [100, 250]
	var u: Upgrade = _upgrade("tank", "tank_size", 15.0, costs)
	GameState.upgrades = [u]
	return u


# EconomyRules


func test_ten_units_cost_the_price_of_ten() -> void:
	assert_eq(EconomyRules.oil_cost(10.0, BALANCE), 10)


func test_five_units_cost_half() -> void:
	assert_eq(EconomyRules.oil_cost(5.0, BALANCE), 5)


func test_a_sliver_of_oil_rounds_up_to_one_coin() -> void:
	assert_eq(EconomyRules.oil_cost(0.5, BALANCE), 1)


func test_no_oil_costs_nothing() -> void:
	assert_eq(EconomyRules.oil_cost(0.0, BALANCE), 0)
	assert_eq(EconomyRules.oil_cost(-3.0, BALANCE), 0)


func test_oil_cost_follows_the_price() -> void:
	var dear: Balance = BALANCE.duplicate() as Balance
	dear.oil_price_per_10_units = 25
	assert_eq(EconomyRules.oil_cost(10.0, dear), 25)
	assert_eq(EconomyRules.oil_cost(4.0, dear), 10)


func test_affordable_units_follow_the_coins() -> void:
	assert_almost_eq(EconomyRules.affordable_units(30, 100.0, BALANCE), 30.0, 0.001)


func test_affordable_units_stop_at_the_tank_space() -> void:
	assert_almost_eq(EconomyRules.affordable_units(100, 20.0, BALANCE), 20.0, 0.001)


func test_affordable_units_are_zero_without_coins_or_space() -> void:
	assert_eq(EconomyRules.affordable_units(0, 50.0, BALANCE), 0.0)
	assert_eq(EconomyRules.affordable_units(50, 0.0, BALANCE), 0.0)
	assert_eq(EconomyRules.affordable_units(50, -5.0, BALANCE), 0.0)


func test_dawn_oil_adds_the_ration() -> void:
	var expected: float = 20.0 + BALANCE.oil_ration_per_day
	assert_almost_eq(EconomyRules.dawn_oil(20.0, 200.0, BALANCE), expected, 0.001)


func test_dawn_oil_stops_at_the_tank() -> void:
	assert_almost_eq(EconomyRules.dawn_oil(60.0, 75.0, BALANCE), 75.0, 0.001)


func test_dawn_oil_never_lowers_oil_above_the_tank() -> void:
	assert_almost_eq(EconomyRules.dawn_oil(100.0, 75.0, BALANCE), 100.0, 0.001)


func test_upgrade_cost_is_the_next_level_cost() -> void:
	var costs: Array[int] = [80, 200, 450]
	var u: Upgrade = _upgrade("x", "tank_size", 1.0, costs)
	assert_eq(EconomyRules.upgrade_cost(u, 0), 80)
	assert_eq(EconomyRules.upgrade_cost(u, 1), 200)
	assert_eq(EconomyRules.upgrade_cost(u, 2), 450)


func test_upgrade_cost_is_minus_one_at_max_level() -> void:
	var costs: Array[int] = [80, 200]
	var u: Upgrade = _upgrade("x", "tank_size", 1.0, costs)
	assert_eq(EconomyRules.upgrade_cost(u, 2), -1)
	assert_eq(EconomyRules.upgrade_cost(u, 5), -1)


func test_upgrade_cost_is_minus_one_without_a_listed_cost() -> void:
	var costs: Array[int] = [80]
	var u: Upgrade = _upgrade("x", "tank_size", 1.0, costs)
	u.max_level = 3
	assert_eq(EconomyRules.upgrade_cost(u, 1), -1)
	assert_eq(EconomyRules.upgrade_cost(u, -1), -1)


func test_driftwood_cost_is_zero_for_a_coin_only_upgrade() -> void:
	var tank: Upgrade = TANK_FIXTURE
	for level: int in [0, 1, 2]:
		assert_eq(EconomyRules.upgrade_driftwood_cost(tank, level), 0)


func test_driftwood_cost_is_the_next_level_cost() -> void:
	var boat: Upgrade = BOAT_FIXTURE
	assert_eq(EconomyRules.upgrade_driftwood_cost(boat, 0), 10)
	assert_eq(EconomyRules.upgrade_driftwood_cost(boat, 1), 0)


func test_driftwood_cost_is_minus_one_at_max_level() -> void:
	var boat: Upgrade = BOAT_FIXTURE
	var tank: Upgrade = TANK_FIXTURE
	assert_eq(EconomyRules.upgrade_driftwood_cost(boat, 2), -1)
	assert_eq(EconomyRules.upgrade_driftwood_cost(tank, 3), -1)
	assert_eq(EconomyRules.upgrade_driftwood_cost(tank, -1), -1)


# buying oil


func test_buy_oil_charges_and_fills() -> void:
	GameState.coins = 100
	GameState.set_oil(20.0)
	assert_true(GameState.buy_oil(10.0))
	assert_eq(GameState.coins, 90)
	assert_almost_eq(GameState.oil, 30.0, 0.001)


func test_buy_oil_stops_at_the_tank_space() -> void:
	GameState.coins = 500
	GameState.set_oil(BALANCE.tank_size - 12.0)
	assert_true(GameState.buy_oil(100.0))
	assert_almost_eq(GameState.oil, BALANCE.tank_size, 0.001)
	assert_eq(GameState.coins, 500 - 12)


func test_buy_oil_fails_and_changes_nothing_when_too_poor() -> void:
	GameState.coins = 4
	GameState.set_oil(20.0)
	assert_false(GameState.buy_oil(10.0))
	assert_eq(GameState.coins, 4)
	assert_almost_eq(GameState.oil, 20.0, 0.001)


func test_buy_oil_fails_and_changes_nothing_when_the_tank_is_full() -> void:
	GameState.coins = 100
	GameState.set_oil(BALANCE.tank_size)
	assert_false(GameState.buy_oil(10.0))
	assert_eq(GameState.coins, 100)
	assert_almost_eq(GameState.oil, BALANCE.tank_size, 0.001)


func test_buy_oil_emits_purchase_made() -> void:
	GameState.coins = 100
	GameState.set_oil(20.0)
	watch_signals(GameState)
	GameState.buy_oil(10.0)
	assert_signal_emit_count(GameState, "purchase_made", 1)


func test_failed_buy_oil_emits_nothing() -> void:
	GameState.coins = 0
	GameState.set_oil(20.0)
	watch_signals(GameState)
	GameState.buy_oil(10.0)
	assert_signal_not_emitted(GameState, "purchase_made")


func test_fill_tank_cost_covers_the_space_left() -> void:
	GameState.set_oil(BALANCE.tank_size - 30.0)
	assert_eq(GameState.fill_tank_cost(), 30)
	GameState.set_oil(BALANCE.tank_size)
	assert_eq(GameState.fill_tank_cost(), 0)


# the night's end and a new game


func test_finish_night_keeps_coins_and_counts_saved_ships() -> void:
	GameState.coins = 10
	GameState.ships_saved_total = 3
	GameState.finish_night(NightResult.new(2, 1, 17, 0.5))
	assert_eq(GameState.coins, 27)
	assert_eq(GameState.ships_saved_total, 5)


func test_finish_night_starts_the_next_day() -> void:
	GameState.day = 4
	GameState.finish_night(NightResult.new(1, 0, 8, 0.5))
	assert_eq(GameState.day, 5)


func test_finish_night_gives_the_ration() -> void:
	GameState.set_oil(10.0)
	GameState.finish_night(NightResult.new())
	var expected: float = 10.0 + BALANCE.oil_ration_per_day
	assert_almost_eq(GameState.oil, expected, 0.001)
	assert_almost_eq(GameState.last_ration, BALANCE.oil_ration_per_day, 0.001)


func test_finish_night_caps_the_ration_at_the_tank() -> void:
	GameState.set_oil(BALANCE.tank_size - 5.0)
	GameState.finish_night(NightResult.new())
	assert_almost_eq(GameState.oil, BALANCE.tank_size, 0.001)
	assert_almost_eq(GameState.last_ration, 5.0, 0.001)


func test_finish_night_caps_the_ration_at_the_upgraded_tank() -> void:
	var u: Upgrade = _tank_upgrade()
	GameState.upgrade_levels = {u.id: 2}
	var bigger: float = BALANCE.tank_size + 30.0
	GameState.set_oil(bigger - 5.0)
	GameState.finish_night(NightResult.new())
	assert_almost_eq(GameState.oil, bigger, 0.001)
	assert_almost_eq(GameState.last_ration, 5.0, 0.001)


func test_finish_night_gives_no_ration_to_a_tank_already_full() -> void:
	GameState.set_oil(BALANCE.tank_size)
	GameState.finish_night(NightResult.new())
	assert_almost_eq(GameState.oil, BALANCE.tank_size, 0.001)
	assert_eq(GameState.last_ration, 0.0)


func test_finish_night_returns_to_the_day() -> void:
	GameState.phase = GameState.Phase.NIGHT
	GameState.finish_night(NightResult.new())
	assert_eq(GameState.phase, GameState.Phase.DAY)


func test_new_game_resets_to_the_starting_purse_and_a_full_tank() -> void:
	var rich: Balance = BALANCE.duplicate() as Balance
	rich.starting_coins = STARTING_COINS
	GameState.balance = rich
	GameState.day = 9
	GameState.coins = 999
	GameState.ships_saved_total = 40
	GameState.upgrade_levels = {"tank": 2}
	GameState.set_oil(3.0)
	GameState.new_game()
	assert_eq(GameState.coins, STARTING_COINS)
	assert_eq(GameState.day, 1)
	assert_eq(GameState.ships_saved_total, 0)
	assert_eq(GameState.upgrade_levels, {})
	assert_almost_eq(GameState.oil, rich.tank_size, 0.001)


func test_new_game_gives_a_new_run_seed() -> void:
	GameState.new_game()
	var first: int = GameState.run_seed
	GameState.new_game()
	assert_ne(GameState.run_seed, first)
