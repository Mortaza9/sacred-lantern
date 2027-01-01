class_name EconomyRules
extends RefCounted
## Pure economy maths: oil prices, the dawn ration, upgrade costs and the dawn driftwood.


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
## discount is the share a sale takes off, from 0 to 1, rounded to whole coins.
static func upgrade_cost(u: Upgrade, level: int, discount: float = 0.0) -> int:
	if level >= u.max_level or level < 0 or level >= u.coin_costs.size():
		return -1
	if discount <= 0.0:
		return u.coin_costs[level]
	return maxi(roundi(u.coin_costs[level] * (1.0 - minf(discount, 1.0))), 0)


## Driftwood for the next level of an upgrade at this level: 0 when that level needs none,
## -1 when it is at its top level.
static func upgrade_driftwood_cost(u: Upgrade, level: int) -> int:
	if level >= u.max_level or level < 0:
		return -1
	if level >= u.driftwood_costs.size():
		return 0
	return maxi(u.driftwood_costs[level], 0)


## Driftwood washed up by dawn: some from each wreck, and a roll in the weather's
## driftwood_found range (none for weathers without one). The same seed gives the same roll.
static func dawn_driftwood(wrecked: int, w: Weather, rng_seed: int, b: Balance) -> int:
	var wood: int = maxi(wrecked, 0) * b.driftwood_per_wreck
	if w == null or w.driftwood_found.y <= 0:
		return wood
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = rng_seed
	var low: int = maxi(w.driftwood_found.x, 0)
	return wood + rng.randi_range(low, maxi(w.driftwood_found.y, low))
