# gdlint: disable=max-public-methods
extends GutTest
## Tests for upgrade maths, buying upgrades and what bought levels do to the tank and beam.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const TANK_FIXTURE: Upgrade = preload("res://tests/fixtures/upgrade_tank.tres")
const WICK_FIXTURE: Upgrade = preload("res://tests/fixtures/upgrade_wick.tres")
const BOAT_FIXTURE: Upgrade = preload("res://tests/fixtures/upgrade_driftwood.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const EPSILON: float = 0.001

var _shipped_balance: Balance
var _shipped_upgrades: Array[Upgrade]


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_upgrades = GameState.upgrades
	GameState.balance = BALANCE
	GameState.upgrades = []
	GameState.from_dict({})


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.upgrades = _shipped_upgrades
	GameState.selected_night = null
	GameState.night_layout = null
	GameState.last_night_result = null
	GameState.from_dict({})


func _upgrade(id: String, stat: String, per_level: float, costs: Array[int]) -> Upgrade:
	var u: Upgrade = Upgrade.new()
	u.id = id
	u.stat = stat
	u.value_per_level = per_level
	u.max_level = costs.size()
	u.coin_costs = costs
	return u


func _lens() -> Upgrade:
	var costs: Array[int] = [80, 200, 450]
	return _upgrade("lens", "beam_angle_deg", 7.0, costs)


func _gears() -> Upgrade:
	var costs: Array[int] = [120, 300]
	return _upgrade("gears", "beam_rotation_deg_s", 45.0, costs)


func _apply(upgrades: Array[Upgrade], levels: Dictionary) -> Balance:
	return UpgradeRules.apply(BALANCE, upgrades, levels)


# the rules


func test_level_zero_equals_the_base() -> void:
	var result: Balance = _apply([_lens(), _gears()], {})
	assert_almost_eq(result.beam_angle_deg, BALANCE.beam_angle_deg, EPSILON)
	assert_almost_eq(result.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s, EPSILON)
	assert_almost_eq(result.tank_size, BALANCE.tank_size, EPSILON)


func test_each_level_adds_its_value() -> void:
	for level: int in [1, 2, 3]:
		var result: Balance = _apply([_lens()], {"lens": level})
		assert_almost_eq(result.beam_angle_deg, BALANCE.beam_angle_deg + 7.0 * level, EPSILON)


func test_upgrades_change_only_their_own_stat() -> void:
	var result: Balance = _apply([_lens(), _gears()], {"lens": 2})
	assert_almost_eq(result.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s, EPSILON)


func test_several_upgrades_stack() -> void:
	var result: Balance = _apply([_lens(), _gears()], {"lens": 1, "gears": 2})
	assert_almost_eq(result.beam_angle_deg, BALANCE.beam_angle_deg + 7.0, EPSILON)
	assert_almost_eq(result.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s + 90.0, EPSILON)


func test_a_negative_value_lowers_the_stat() -> void:
	var costs: Array[int] = [10]
	var wick: Upgrade = _upgrade("wick", "oil_use_per_s", -0.2, costs)
	var result: Balance = _apply([wick], {"wick": 1})
	assert_almost_eq(result.oil_use_per_s, BALANCE.oil_use_per_s - 0.2, EPSILON)


func test_the_base_is_never_changed() -> void:
	var before_angle: float = BALANCE.beam_angle_deg
	var result: Balance = _apply([_lens()], {"lens": 3})
	assert_ne(result, BALANCE)
	assert_eq(BALANCE.beam_angle_deg, before_angle)


func test_a_level_above_the_max_counts_as_the_max() -> void:
	var result: Balance = _apply([_lens()], {"lens": 9})
	assert_almost_eq(result.beam_angle_deg, BALANCE.beam_angle_deg + 21.0, EPSILON)


func test_a_negative_level_counts_as_zero() -> void:
	var result: Balance = _apply([_lens()], {"lens": -2})
	assert_almost_eq(result.beam_angle_deg, BALANCE.beam_angle_deg, EPSILON)


func test_an_unknown_stat_changes_nothing() -> void:
	var costs: Array[int] = [10]
	var odd: Upgrade = _upgrade("odd", "no_such_stat", 5.0, costs)
	var result: Balance = _apply([odd], {"odd": 1})
	assert_push_warning("no_such_stat")
	assert_almost_eq(result.beam_angle_deg, BALANCE.beam_angle_deg, EPSILON)
	assert_almost_eq(result.tank_size, BALANCE.tank_size, EPSILON)


func test_stat_value_adds_per_level_to_the_base() -> void:
	assert_almost_eq(UpgradeRules.stat_value(_lens(), BALANCE, 2), 30.0 + 14.0, EPSILON)
	assert_almost_eq(UpgradeRules.stat_value(_gears(), BALANCE, 1), 180.0 + 45.0, EPSILON)


func test_a_tank_upgrade_bought_three_times_grows_the_tank() -> void:
	var tank: Upgrade = TANK_FIXTURE
	var result: Balance = _apply([tank], {tank.id: 3})
	assert_almost_eq(result.tank_size, BALANCE.tank_size + 3.0 * tank.value_per_level, EPSILON)
	assert_almost_eq(result.tank_size, 120.0, EPSILON)


func test_a_wick_upgrade_bought_twice_lowers_the_oil_use() -> void:
	var wick: Upgrade = WICK_FIXTURE
	var result: Balance = _apply([wick], {wick.id: 2})
	assert_almost_eq(
		result.oil_use_per_s, BALANCE.oil_use_per_s + 2.0 * wick.value_per_level, EPSILON
	)
	assert_almost_eq(result.oil_use_per_s, 0.6, EPSILON)


func test_an_upgrade_that_only_raises_a_stat_starts_from_zero() -> void:
	var boat: Upgrade = BOAT_FIXTURE
	assert_almost_eq(_apply([boat], {}).wreck_reward_ratio, 0.0, EPSILON)
	assert_almost_eq(_apply([boat], {boat.id: 1}).wreck_reward_ratio, 0.5, EPSILON)


# buying


func test_buy_upgrade_charges_the_cost_of_the_next_level() -> void:
	var lens: Upgrade = _lens()
	GameState.upgrades = [lens]
	GameState.coins = 1000
	assert_true(GameState.buy_upgrade(lens))
	assert_eq(GameState.coins, 920)
	assert_eq(GameState.get_upgrade_level("lens"), 1)
	assert_true(GameState.buy_upgrade(lens))
	assert_eq(GameState.coins, 720)
	assert_eq(GameState.get_upgrade_level("lens"), 2)
	assert_true(GameState.buy_upgrade(lens))
	assert_eq(GameState.coins, 270)
	assert_eq(GameState.get_upgrade_level("lens"), 3)


func test_buy_upgrade_refuses_at_the_max_level() -> void:
	var lens: Upgrade = _lens()
	GameState.upgrades = [lens]
	GameState.coins = 5000
	GameState.upgrade_levels = {"lens": 3}
	assert_false(GameState.buy_upgrade(lens))
	assert_eq(GameState.coins, 5000)
	assert_eq(GameState.get_upgrade_level("lens"), 3)


func test_buy_upgrade_refuses_when_too_poor() -> void:
	var lens: Upgrade = _lens()
	GameState.upgrades = [lens]
	GameState.coins = 79
	assert_false(GameState.buy_upgrade(lens))
	assert_eq(GameState.coins, 79)
	assert_eq(GameState.get_upgrade_level("lens"), 0)


func test_buy_upgrade_with_exactly_the_cost_works() -> void:
	var lens: Upgrade = _lens()
	GameState.upgrades = [lens]
	GameState.coins = 80
	assert_true(GameState.buy_upgrade(lens))
	assert_eq(GameState.coins, 0)


func test_buy_upgrade_emits_purchase_made() -> void:
	var lens: Upgrade = _lens()
	GameState.upgrades = [lens]
	GameState.coins = 100
	watch_signals(GameState)
	GameState.buy_upgrade(lens)
	assert_signal_emit_count(GameState, "purchase_made", 1)


func test_refused_upgrade_emits_nothing() -> void:
	var lens: Upgrade = _lens()
	GameState.upgrades = [lens]
	GameState.coins = 10
	watch_signals(GameState)
	GameState.buy_upgrade(lens)
	assert_signal_not_emitted(GameState, "purchase_made")


func _wood_upgrade() -> Upgrade:
	var boat: Upgrade = BOAT_FIXTURE
	GameState.upgrades = [boat]
	return boat


func test_buy_with_coins_but_too_little_driftwood_changes_nothing() -> void:
	var boat: Upgrade = _wood_upgrade()
	GameState.coins = 1000
	GameState.driftwood = 9
	watch_signals(GameState)
	assert_false(GameState.can_buy_upgrade(boat))
	assert_false(GameState.buy_upgrade(boat))
	assert_eq(GameState.coins, 1000)
	assert_eq(GameState.driftwood, 9)
	assert_eq(GameState.get_upgrade_level(boat.id), 0)
	assert_signal_not_emitted(GameState, "purchase_made")
	assert_signal_not_emitted(GameState, "coins_changed")
	assert_signal_not_emitted(GameState, "driftwood_changed")


func test_buy_with_driftwood_but_too_few_coins_changes_nothing() -> void:
	var boat: Upgrade = _wood_upgrade()
	GameState.coins = 299
	GameState.driftwood = 50
	assert_false(GameState.can_buy_upgrade(boat))
	assert_false(GameState.buy_upgrade(boat))
	assert_eq(GameState.coins, 299)
	assert_eq(GameState.driftwood, 50)
	assert_eq(GameState.get_upgrade_level(boat.id), 0)


func test_buy_with_enough_coins_and_driftwood_spends_both() -> void:
	var boat: Upgrade = _wood_upgrade()
	GameState.coins = 350
	GameState.driftwood = 12
	watch_signals(GameState)
	assert_true(GameState.can_buy_upgrade(boat))
	assert_true(GameState.buy_upgrade(boat))
	assert_eq(GameState.coins, 50)
	assert_eq(GameState.driftwood, 2)
	assert_eq(GameState.get_upgrade_level(boat.id), 1)
	assert_signal_emit_count(GameState, "purchase_made", 1)
	assert_signal_emitted_with_parameters(GameState, "driftwood_changed", [2])


func test_buy_with_exactly_the_driftwood_works() -> void:
	var boat: Upgrade = _wood_upgrade()
	GameState.coins = 300
	GameState.driftwood = 10
	assert_true(GameState.buy_upgrade(boat))
	assert_eq(GameState.driftwood, 0)
	assert_eq(GameState.coins, 0)


func test_a_level_that_needs_no_driftwood_keeps_the_driftwood() -> void:
	var boat: Upgrade = _wood_upgrade()
	GameState.upgrade_levels = {boat.id: 1}
	GameState.coins = 600
	GameState.driftwood = 0
	watch_signals(GameState)
	assert_true(GameState.can_buy_upgrade(boat))
	assert_true(GameState.buy_upgrade(boat))
	assert_eq(GameState.driftwood, 0)
	assert_signal_not_emitted(GameState, "driftwood_changed")


func test_cannot_buy_a_maxed_upgrade_even_when_rich() -> void:
	var boat: Upgrade = _wood_upgrade()
	GameState.upgrade_levels = {boat.id: 2}
	GameState.coins = 5000
	GameState.driftwood = 500
	assert_false(GameState.can_buy_upgrade(boat))
	assert_false(GameState.buy_upgrade(boat))
	assert_eq(GameState.coins, 5000)
	assert_eq(GameState.driftwood, 500)


# what bought levels do


func test_an_upgraded_tank_grows_the_tank_size() -> void:
	var costs: Array[int] = [100, 250]
	var tank: Upgrade = _upgrade("tank", "tank_size", 15.0, costs)
	GameState.upgrades = [tank]
	assert_almost_eq(GameState.tank_size(), BALANCE.tank_size, EPSILON)
	GameState.upgrade_levels = {"tank": 2}
	assert_almost_eq(GameState.tank_size(), BALANCE.tank_size + 30.0, EPSILON)


func test_tank_space_uses_the_upgraded_tank() -> void:
	var costs: Array[int] = [100]
	var tank: Upgrade = _upgrade("tank", "tank_size", 15.0, costs)
	GameState.upgrades = [tank]
	GameState.upgrade_levels = {"tank": 1}
	GameState.oil = BALANCE.tank_size
	assert_almost_eq(GameState.tank_space(), 15.0, EPSILON)


func test_upgraded_balance_leaves_the_shipped_balance_alone() -> void:
	GameState.upgrades = [_lens()]
	GameState.upgrade_levels = {"lens": 3}
	var upgraded: Balance = GameState.upgraded_balance()
	assert_almost_eq(upgraded.beam_angle_deg, BALANCE.beam_angle_deg + 21.0, EPSILON)
	assert_almost_eq(GameState.balance.beam_angle_deg, BALANCE.beam_angle_deg, EPSILON)


func _add_night() -> Node2D:
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	return night


## The widest point of the beam's cone, measured across its two edge points.
func _cone_width(night: Node2D) -> float:
	var shape: CollisionPolygon2D = night.get_node("Lighthouse/Beam/Cone/Shape")
	var points: PackedVector2Array = shape.polygon
	return points[1].distance_to(points[points.size() - 1])


func test_a_night_without_upgrades_uses_the_base_beam() -> void:
	var night: Node2D = _add_night()
	var beam: Beam = night.get_node("Lighthouse/Beam")
	assert_almost_eq(beam._balance.beam_angle_deg, BALANCE.beam_angle_deg, EPSILON)
	assert_almost_eq(beam._balance.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s, EPSILON)


func test_a_night_with_upgrades_has_a_wider_beam_that_turns_faster() -> void:
	GameState.upgrades = [_lens(), _gears()]
	var plain: Node2D = _add_night()
	var plain_width: float = _cone_width(plain)
	GameState.upgrade_levels = {"lens": 2, "gears": 1}
	var upgraded: Node2D = _add_night()
	var beam: Beam = upgraded.get_node("Lighthouse/Beam")
	assert_almost_eq(beam._balance.beam_angle_deg, BALANCE.beam_angle_deg + 14.0, EPSILON)
	assert_almost_eq(beam._balance.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s + 45.0, EPSILON)
	assert_gt(_cone_width(upgraded), plain_width)
