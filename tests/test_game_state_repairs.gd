extends GutTest
## Tests for GameState's storm damage, dawn driftwood and repairs of the lighthouse.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const LENS: RepairPart = preload("res://tests/fixtures/repair_lens.tres")
const GEARS: RepairPart = preload("res://tests/fixtures/repair_gears.tres")
const STORM: Weather = preload("res://tests/fixtures/weather_storm.tres")
const CLEAR: Weather = preload("res://tests/fixtures/weather_clear.tres")
const EPSILON: float = 0.0001

var _shipped_balance: Balance
var _shipped_parts: Array[RepairPart] = []
var _shipped_upgrades: Array[Upgrade] = []


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_parts = GameState.repair_parts.duplicate()
	_shipped_upgrades = GameState.upgrades.duplicate()
	GameState.balance = BALANCE
	GameState.repair_parts.assign([LENS, GEARS])
	GameState.upgrades.assign([])
	GameState.from_dict({})


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.repair_parts.assign(_shipped_parts)
	GameState.upgrades.assign(_shipped_upgrades)
	GameState.selected_weather = null
	GameState.from_dict({})


## Shutters that stop every piece of damage, so a test can see them work on any seed.
func _shutters(block: float) -> Upgrade:
	var u: Upgrade = Upgrade.new()
	u.id = "storm_shutters"
	u.max_level = 1
	u.coin_costs = [250] as Array[int]
	u.stat = "storm_damage_block_chance"
	u.value_per_level = block
	return u


## Finishes a night of this weather on day 21 of game 4242, with this many wrecks.
func _finish_night(weather: Weather, wrecked: int = 0) -> NightResult:
	GameState.day = 21
	GameState.run_seed = 4242
	GameState.selected_weather = weather
	var result: NightResult = NightResult.new(3, wrecked, 40, 0.5)
	GameState.finish_night(result)
	return result


func test_a_storm_night_damages_one_or_two_parts() -> void:
	var result: NightResult = _finish_night(STORM)
	assert_between(GameState.damaged_parts.size(), 1, 2)
	assert_eq(result.damaged, GameState.damaged_parts)
	for part_id: String in GameState.damaged_parts:
		assert_has(["lens", "gears"], part_id)


func test_a_storm_night_brings_driftwood() -> void:
	var result: NightResult = _finish_night(STORM, 1)
	var low: int = STORM.driftwood_found.x + BALANCE.driftwood_per_wreck
	var high: int = STORM.driftwood_found.y + BALANCE.driftwood_per_wreck
	assert_between(result.driftwood, low, high)
	assert_eq(GameState.driftwood, result.driftwood)


func test_a_clear_night_damages_nothing_and_its_wrecks_bring_driftwood() -> void:
	var result: NightResult = _finish_night(CLEAR, 2)
	assert_eq(GameState.damaged_parts.size(), 0)
	assert_eq(result.damaged.size(), 0)
	assert_eq(result.driftwood, 2 * BALANCE.driftwood_per_wreck)
	assert_eq(GameState.driftwood, 2 * BALANCE.driftwood_per_wreck)


func test_a_storm_night_replayed_damages_the_same_parts() -> void:
	var first: Array[String] = _finish_night(STORM).damaged
	GameState.from_dict({})
	assert_eq(_finish_night(STORM).damaged, first)


func test_storm_shutters_can_stop_the_damage() -> void:
	GameState.upgrades.assign([_shutters(1.0)])
	GameState.upgrade_levels["storm_shutters"] = 1
	var result: NightResult = _finish_night(STORM)
	assert_eq(GameState.damaged_parts.size(), 0)
	assert_eq(result.damaged.size(), 0)


func test_a_part_damaged_again_stays_damaged_once_and_is_not_news() -> void:
	GameState.from_dict({"damaged_parts": ["lens", "gears"]})
	var result: NightResult = _finish_night(STORM)
	assert_eq(GameState.damaged_parts, ["lens", "gears"] as Array[String])
	assert_eq(result.damaged.size(), 0)


func test_damage_weakens_the_next_nights_balance() -> void:
	GameState.from_dict({"damaged_parts": ["lens"]})
	var expected: float = BALANCE.beam_range_ratio * (1.0 - LENS.penalty_ratio)
	assert_almost_eq(GameState.night_balance().beam_range_ratio, expected, EPSILON)
	assert_almost_eq(
		GameState.night_balance().beam_rotation_deg_s, BALANCE.beam_rotation_deg_s, EPSILON
	)
	assert_almost_eq(
		GameState.upgraded_balance().beam_range_ratio, BALANCE.beam_range_ratio, EPSILON
	)


func test_repair_spends_coins_and_driftwood_and_fixes_the_part() -> void:
	GameState.from_dict({"damaged_parts": ["lens", "gears"], "coins": 100, "driftwood": 10})
	watch_signals(GameState)
	assert_true(GameState.repair(LENS))
	assert_eq(GameState.coins, 100 - LENS.coin_cost)
	assert_eq(GameState.driftwood, 10 - LENS.driftwood_cost)
	assert_eq(GameState.damaged_parts, ["gears"] as Array[String])
	assert_signal_emitted(GameState, "purchase_made")
	assert_signal_emitted(GameState, "damage_changed")
	assert_almost_eq(GameState.night_balance().beam_range_ratio, BALANCE.beam_range_ratio, EPSILON)


func test_an_undamaged_part_cannot_be_repaired() -> void:
	GameState.from_dict({"damaged_parts": ["gears"], "coins": 100, "driftwood": 10})
	watch_signals(GameState)
	assert_false(GameState.can_repair(LENS))
	assert_false(GameState.repair(LENS))
	assert_eq(GameState.coins, 100)
	assert_eq(GameState.driftwood, 10)
	assert_signal_not_emitted(GameState, "purchase_made")


func test_a_repair_short_on_coins_or_driftwood_changes_nothing() -> void:
	for purse: Array in [[LENS.coin_cost - 1, 10], [100, LENS.driftwood_cost - 1]]:
		GameState.from_dict({"damaged_parts": ["lens"], "coins": purse[0], "driftwood": purse[1]})
		assert_false(GameState.repair(LENS), str(purse))
		assert_eq(GameState.coins, purse[0])
		assert_eq(GameState.driftwood, purse[1])
		assert_eq(GameState.damaged_parts, ["lens"] as Array[String])


func test_repairing_with_exactly_enough_succeeds() -> void:
	var purse: Dictionary = {
		"damaged_parts": ["lens"], "coins": LENS.coin_cost, "driftwood": LENS.driftwood_cost
	}
	GameState.from_dict(purse)
	assert_true(GameState.repair(LENS))
	assert_eq(GameState.coins, 0)
	assert_eq(GameState.driftwood, 0)
