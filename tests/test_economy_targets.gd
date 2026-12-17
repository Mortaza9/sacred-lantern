extends GutTest
## Checks the shipped economy against the spec's day-1 targets: a perfect early night pays
## 40 to 80 coins, and a night that burns most of the tank still ends in profit once the
## supply boat's dawn ration is counted. It reads data/ on purpose: a tune that breaks it
## has broken the early game's economy.

const BALANCE: Balance = preload("res://data/balance.tres")
const FISHING_BOAT: ShipType = preload("res://data/ships/fishing_boat.tres")
const DAY1_SHIPS: int = 4
const MIN_GROSS: int = 40
const MAX_GROSS: int = 80
## The share of the tank the spec's oil target burns: it leaves 10 to 30% of the tank.
const MIN_BURN_RATIO: float = 0.7
const MAX_BURN_RATIO: float = 0.9
const BURN_STEPS: int = 5


## A perfect night: every ship saved, none ever past the bonus danger.
func _perfect_night_coins() -> int:
	var total: int = 0
	for i: int in DAY1_SHIPS:
		total += NightRules.ship_reward(FISHING_BOAT.reward, 0.0, BALANCE)
	return total


## Coins left after buying the oil the night burned, with the dawn ration counted first.
func _net_coins(gross: int, burn_ratio: float) -> int:
	var burned: float = BALANCE.tank_size * burn_ratio
	var bought: float = maxf(0.0, burned - BALANCE.oil_ration_per_day)
	return gross - EconomyRules.oil_cost(bought, BALANCE)


func test_a_perfect_day_one_night_grosses_the_target() -> void:
	var gross: int = _perfect_night_coins()
	assert_gte(gross, MIN_GROSS, "gross %d" % gross)
	assert_lte(gross, MAX_GROSS, "gross %d" % gross)


func test_a_perfect_night_pays_more_than_one_with_a_wrecked_bonus() -> void:
	var with_bonus: int = NightRules.ship_reward(FISHING_BOAT.reward, 0.0, BALANCE)
	var without: int = NightRules.ship_reward(FISHING_BOAT.reward, 100.0, BALANCE)
	assert_gt(with_bonus, without)


func test_a_perfect_night_profits_at_every_burn_in_the_oil_target() -> void:
	var gross: int = _perfect_night_coins()
	for step: int in BURN_STEPS + 1:
		var ratio: float = lerpf(MIN_BURN_RATIO, MAX_BURN_RATIO, float(step) / BURN_STEPS)
		var net: int = _net_coins(gross, ratio)
		assert_gt(net, 0, "burning %d%% of the tank nets %d" % [roundi(ratio * 100.0), net])


func test_the_dawn_ration_covers_part_of_the_oil() -> void:
	assert_gt(BALANCE.oil_ration_per_day, 0.0)
	assert_lt(BALANCE.oil_ration_per_day, BALANCE.tank_size)
