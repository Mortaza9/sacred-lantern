class_name EconomyRules
extends RefCounted
## Pure economy maths: oil prices, the dawn ration and upgrade costs.


## Coins for this much oil, rounded up so a sliver is never free.
static func oil_cost(units: float, b: Balance) -> int:
	if units <= 0.0:
		return 0
	return ceili(units * b.oil_price_per_10_units / 10.0 - 0.0001)


## The most oil these coins buy, up to the room left in the tank.
static func affordable_units(coins: int, space: float, b: Balance) -> float:
	if b.oil_price_per_10_units <= 0:
		return maxf(space, 0.0)
	var units: float = float(coins) * 10.0 / b.oil_price_per_10_units
	return clampf(units, 0.0, maxf(space, 0.0))


## Oil after the supply boat's dawn ration, never above the tank.
static func dawn_oil(oil: float, tank: float, b: Balance) -> float:
	return minf(oil + b.oil_ration_per_day, maxf(tank, oil))


## Coins for the next level of an upgrade at this level, or -1 when it is at its top level.
static func upgrade_cost(u: Upgrade, level: int) -> int:
	if level >= u.max_level or level < 0 or level >= u.coin_costs.size():
		return -1
	return u.coin_costs[level]
