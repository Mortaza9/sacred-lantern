extends GutTest
## Plays the economy of days 1 to 60 on paper, with the shipped nights, weather, events,
## upgrades and repairs, to check the spec's economy targets: a perfect night pays 40 on day 1
## and 120 to 200 from day 14, a good night 40 to 80 on days 4 to 10, the full upgrade set is
## affordable around day 30 to 35, and something worth buying can be afforded almost every day.
##
## It reads data/ on purpose: a tune that breaks it has broken the game's pacing. Nothing here
## is sailed; every night is worked out from the night's ship list. The keeper is a model:
##
## - Coins. A good keeper takes GOOD_SKILL (85%) of what a perfect night pays for the ships
##   that fear rocks (some lose the +20% bonus, a few wreck). A smuggler is kept dark with
##   chance SMUGGLER_DARK_CHANCE and pays 25, else it is lit and costs 10. Worked out as the
##   average, so it is the same every game; only the events and the weather change with the seed.
## - Oil. The lamp burns LAMP_ON_S seconds a night, at the tuning's oil use. That is the middle
##   of the spec's 22 to 38 s dark (52 to 68 s lit), 80% of the starting tank. At dawn the
##   keeper buys oil, in the shop's steps, until the tank holds the night's burn plus
##   OIL_RESERVE_RATIO of the tank (the gauge's warning level), or as much as coins buy.
## - Days. Each dawn: the supply boat's ration, then the day's event as the game gives it
##   (EventRules, run_seed from the seed). Then the shop: repairs first, oil second, then
##   upgrades. A sale's item is bought first when its price is affordable; after that the
##   cheapest next level that coins and driftwood allow, until nothing is affordable. Then the
##   night: coins, oil burnt, driftwood (3 per wreck at WRECK_RATE, the storm's, a guided
##   rowboat's) and the storm's damage (ships in a storm pay as on any night).
## - Not modelled: a keeper learning (days 1 to 3 pay 85% like the rest), letters, the
##   island's decorations, the pet.

const BALANCE: Balance = preload("res://data/balance.tres")
const UPGRADES_DIR: String = "res://data/upgrades"
const NIGHTS_DIR: String = "res://data/nights"
const WEATHER_DIR: String = "res://data/weather"
const REPAIRS_DIR: String = "res://data/repairs"
const EVENTS_DIR: String = "res://data/events"
## The model plays past the spec's day 40, so a slow economy shows the day it finishes.
const MODEL_DAYS: int = 60
## Games played, each with its own run_seed: its own weather, nights, events and storms.
const SEED_COUNT: int = 40
const GOOD_SKILL: float = 0.85
const SMUGGLER_DARK_CHANCE: float = 0.8
const WRECK_RATE: float = 0.05
const LAMP_ON_S: float = 60.0
const OIL_RESERVE_RATIO: float = 0.1
## Days whose nights the targets speak of.
const FIRST_BAND_LAST_DAY: int = 3
const EARLY_LAST_DAY: int = 10
## From this day a perfect night is judged by the later band.
const PERFECT_BAND_FIRST_DAY: int = 14
## The spec's night bands, in coins.
const EARLY_COINS: Vector2 = Vector2(40.0, 80.0)
const LATER_COINS: Vector2 = Vector2(120.0, 200.0)
## The spec's full set day: the mean of the games.
const FULL_SET_DAYS: Vector2 = Vector2(30.0, 35.0)
## No game may finish earlier or later than this: the mean decides, these stop a lucky or
## unlucky run from hiding a broken economy.
const FULL_SET_EARLIEST: float = 27.0
const FULL_SET_LATEST: float = 40.0
## The most days in a row without an upgrade to buy, from day 4 until the set is complete.
const MOST_DAYS_WITHOUT_BUYING: int = 3
const FIRST_BUYING_DAY: int = 4

var _upgrades: Array[Upgrade] = []
var _nights: Array[NightSchedule] = []
var _weathers: Array[Weather] = []
var _parts: Array[RepairPart] = []
var _events: Array[GameEvent] = []
var _night_coins: Dictionary = {}
## Every game, played once for all the tests.
var _games: Array[Game] = []


## One game of the model: what the keeper holds, and a record of each day.
class Game:
	var coins: int = 0
	var oil: float = 0.0
	var wood: float = 0.0
	var levels: Dictionary = {}
	var damaged: Array[String] = []
	var seen: Array[String] = []
	var sale_id: String = ""
	## One record per day: good and perfect coins, oil burnt and bought, events, purchases.
	var days: Array[Dictionary] = []
	## The day the last level was bought, 0 while the set is incomplete.
	var full_set_day: int = 0


func before_all() -> void:
	_upgrades.assign(ContentLoader.load_all(UPGRADES_DIR))
	_nights.assign(ContentLoader.load_all(NIGHTS_DIR))
	_weathers.assign(ContentLoader.load_all(WEATHER_DIR))
	_parts.assign(ContentLoader.load_all(REPAIRS_DIR))
	_events.assign(ContentLoader.load_all(EVENTS_DIR))
	_events.sort_custom(func(a: GameEvent, b: GameEvent) -> bool: return a.id < b.id)
	for run_seed: int in SEED_COUNT:
		_games.append(_play(run_seed))
	_report()


## What a night pays: "perfect" (every ship saved with the bonus, every smuggler dark) and
## "good" (the model keeper's average).
func _coins_of(night: NightSchedule) -> Dictionary:
	if _night_coins.has(night.id):
		return _night_coins[night.id]
	var perfect: float = 0.0
	var plain: float = 0.0
	var runners: float = 0.0
	for spawn: ShipSpawn in night.ships:
		var type: ShipType = spawn.ship_type
		if not ShipRules.counts_for_night(type):
			continue
		if type.flees_when_lit:
			perfect += type.reward
			var lit: float = 1.0 - SMUGGLER_DARK_CHANCE
			runners += SMUGGLER_DARK_CHANCE * type.reward + lit * type.lit_reward
		else:
			var reward: int = ShipRules.exit_reward(type, 0.0, false, BALANCE)
			perfect += reward
			plain += reward
	var found: Dictionary = {
		"perfect": perfect,
		"good": roundf(GOOD_SKILL * plain + runners),
		"ships": night.ships.size()
	}
	_night_coins[night.id] = found
	return found


func _tuning(g: Game) -> Balance:
	return UpgradeRules.apply(BALANCE, _upgrades, g.levels)


func _level(g: Game, u: Upgrade) -> int:
	return int(g.levels.get(u.id, 0))


## The supply boat's ration and the day's event, as GameState gives them at dawn.
func _dawn(g: Game, day: int, run_seed: int, record: Dictionary) -> void:
	g.oil = EconomyRules.dawn_oil(g.oil, _tuning(g).tank_size, BALANCE)
	g.sale_id = ""
	var possible: Array[GameEvent] = EventRules.possible(_events, _upgrades, g.levels)
	var event: GameEvent = EventRules.pick(possible, day, run_seed, g.seen, BALANCE)
	if event == null:
		return
	record["event"] = event.id
	if not event.id in g.seen:
		g.seen.append(event.id)
	g.coins += event.coins
	g.wood += event.driftwood
	if event.fill_tank:
		g.oil = _tuning(g).tank_size
	if event.sale_ratio > 0.0:
		var target: Upgrade = EventRules.sale_target(_upgrades, g.levels, day, run_seed)
		g.sale_id = target.id if target != null else ""
		record["sale"] = event.sale_ratio
	if event.night_spawn != null:
		g.wood += event.night_spawn.ship_type.driftwood_reward


## Fixes the damaged parts that coins and driftwood allow.
func _repair(g: Game, record: Dictionary) -> void:
	for part: RepairPart in _parts:
		if part.id in g.damaged and part.coin_cost <= g.coins and part.driftwood_cost <= g.wood:
			g.coins -= part.coin_cost
			g.wood -= part.driftwood_cost
			g.damaged.erase(part.id)
			record["repair_coins"] = int(record.get("repair_coins", 0)) + part.coin_cost


## Buys the oil tonight's burn needs, in the shop's steps.
func _buy_oil(g: Game, record: Dictionary) -> void:
	var tuning: Balance = _tuning(g)
	var want: float = LAMP_ON_S * tuning.oil_use_per_s + OIL_RESERVE_RATIO * tuning.tank_size
	var units: float = minf(want, tuning.tank_size) - g.oil
	if units <= 0.0:
		return
	units = ceilf(units / BALANCE.oil_buy_step_units) * BALANCE.oil_buy_step_units
	units = minf(units, EconomyRules.affordable_units(g.coins, tuning.tank_size - g.oil, BALANCE))
	var cost: int = EconomyRules.oil_cost(units, BALANCE)
	g.coins -= cost
	g.oil += units
	record["oil_coins"] = cost


## The upgrade to buy next and its price, or null: the sale's item when it is affordable,
## else the cheapest next level that coins and driftwood allow.
func _next_purchase(g: Game, discount: float) -> Array:
	var best: Upgrade = null
	var best_price: int = 0
	for u: Upgrade in _upgrades:
		var level: int = _level(g, u)
		var sale: float = discount if u.id == g.sale_id else 0.0
		var price: int = EconomyRules.upgrade_cost(u, level, sale)
		if price < 0 or price > g.coins:
			continue
		if EconomyRules.upgrade_driftwood_cost(u, level) > g.wood:
			continue
		if u.id == g.sale_id:
			return [u, price]
		if best == null or price < best_price:
			best = u
			best_price = price
	return [best, best_price]


func _buy_upgrades(g: Game, day: int, record: Dictionary) -> void:
	var discount: float = float(record.get("sale", 0.0))
	var bought: Array[String] = []
	while true:
		var choice: Array = _next_purchase(g, discount)
		var u: Upgrade = choice[0]
		if u == null:
			break
		var level: int = _level(g, u)
		g.coins -= int(choice[1])
		g.wood -= EconomyRules.upgrade_driftwood_cost(u, level)
		g.levels[u.id] = level + 1
		bought.append(u.id)
		record["spent"] = int(record.get("spent", 0)) + int(choice[1])
		if u.id == g.sale_id:
			g.sale_id = ""
			discount = 0.0
	record["bought"] = bought
	if not bought.is_empty() and _is_complete(g):
		g.full_set_day = day


func _is_complete(g: Game) -> bool:
	for u: Upgrade in _upgrades:
		if _level(g, u) < u.max_level:
			return false
	return true


## The night: coins, oil burnt, driftwood and the storm's damage.
func _night(g: Game, day: int, run_seed: int, record: Dictionary) -> void:
	var cap: int = BALANCE.difficulty_cap_day
	var night: NightSchedule = NightPlanner.pick(_nights, day, run_seed, cap)
	var weather: Weather = WeatherRules.pick(_weathers, day, run_seed, cap)
	var pays: Dictionary = _coins_of(night)
	record["night"] = night.id
	record["weather"] = weather.id
	record["perfect"] = int(pays["perfect"])
	record["good"] = int(pays["good"])
	g.coins += int(pays["good"])
	var burn: float = minf(g.oil, LAMP_ON_S * _tuning(g).oil_use_per_s)
	g.oil -= burn
	record["burnt"] = burn
	record["left"] = g.oil / _tuning(g).tank_size
	g.wood += WRECK_RATE * night.ships.size() * BALANCE.driftwood_per_wreck
	g.wood += EconomyRules.dawn_driftwood(0, weather, hash([run_seed, day, "driftwood"]), BALANCE)
	var block: float = _tuning(g).storm_damage_block_chance
	var hit: Array[String] = RepairRules.storm_damage(
		_parts, weather, block, hash([run_seed, day, "storm"])
	)
	for part_id: String in hit:
		if not part_id in g.damaged:
			g.damaged.append(part_id)


func _play(run_seed: int) -> Game:
	var g: Game = Game.new()
	g.coins = BALANCE.starting_coins
	g.oil = BALANCE.tank_size
	for day: int in range(1, MODEL_DAYS + 1):
		var record: Dictionary = {"day": day}
		if day > 1:
			_dawn(g, day, run_seed, record)
		_repair(g, record)
		_buy_oil(g, record)
		_buy_upgrades(g, day, record)
		_night(g, day, run_seed, record)
		record["coins_after"] = g.coins
		g.days.append(record)
	return g


## The longest run of days without an upgrade bought, from day 4 until the set is complete.
func _longest_wait(g: Game) -> int:
	var longest: int = 0
	var waited: int = 0
	var last_day: int = g.full_set_day if g.full_set_day > 0 else MODEL_DAYS
	for day: int in range(FIRST_BUYING_DAY, last_day + 1):
		var bought: Array = g.days[day - 1]["bought"]
		waited = 0 if not bought.is_empty() else waited + 1
		longest = maxi(longest, waited)
	return longest


## Every game's record of the days first to last.
func _records(first: int, last: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for g: Game in _games:
		for day: int in range(first, mini(last, MODEL_DAYS) + 1):
			found.append(g.days[day - 1])
	return found


## Lowest, mean and highest of a number over the days first to last of every game.
func _spread(first: int, last: int, key: String) -> Vector3:
	var lowest: float = INF
	var highest: float = -INF
	var total: float = 0.0
	var records: Array[Dictionary] = _records(first, last)
	for record: Dictionary in records:
		var value: float = float(record.get(key, 0))
		lowest = minf(lowest, value)
		highest = maxf(highest, value)
		total += value
	return Vector3(lowest, total / maxf(records.size(), 1.0), highest)


## The day each game finishes the set (0 when it does not in MODEL_DAYS): lowest, mean, highest.
func _full_set_spread() -> Vector3:
	var lowest: float = INF
	var highest: float = -INF
	var total: float = 0.0
	for g: Game in _games:
		lowest = minf(lowest, g.full_set_day)
		highest = maxf(highest, g.full_set_day)
		total += g.full_set_day
	return Vector3(lowest, total / _games.size(), highest)


func _most_days_without_buying() -> int:
	var worst: int = 0
	for g: Game in _games:
		worst = maxi(worst, _longest_wait(g))
	return worst


## What the model found, for the test log: read it when a target fails or is pending.
func _report() -> void:
	gut.p("Good night coins (lowest / mean / highest) and a perfect night's mean:")
	for band: Vector2i in [
		Vector2i(1, 3), Vector2i(4, 10), Vector2i(11, 13), Vector2i(14, 20), Vector2i(21, 40)
	]:
		var good: Vector3 = _spread(band.x, band.y, "good")
		var line: String = "  days %d-%d: good %.0f / %.0f / %.0f, perfect %.0f, oil bought %.0f"
		var perfect: float = _spread(band.x, band.y, "perfect").y
		var oil: float = _spread(band.x, band.y, "oil_coins").y
		gut.p(line % [band.x, band.y, good.x, good.y, good.z, perfect, oil])
	var day: Vector3 = _full_set_spread()
	gut.p("  full set day: %.0f / %.1f / %.0f" % [day.x, day.y, day.z])
	gut.p("  most days without buying: %d" % _most_days_without_buying())


func test_the_first_nights_pay_the_early_band() -> void:
	# Days 1 to 3 are judged by a perfect night (a new keeper is still learning).
	for record: Dictionary in _records(1, FIRST_BAND_LAST_DAY):
		assert_between(float(record["perfect"]), EARLY_COINS.x, EARLY_COINS.y, record["night"])
	for record: Dictionary in _records(FIRST_BAND_LAST_DAY + 1, EARLY_LAST_DAY):
		var label: String = "day %d %s" % [record["day"], record["night"]]
		assert_between(float(record["good"]), EARLY_COINS.x, EARLY_COINS.y, label)


func test_no_good_night_pays_under_the_early_band_or_over_the_later_one() -> void:
	for record: Dictionary in _records(FIRST_BAND_LAST_DAY + 1, MODEL_DAYS):
		var label: String = "day %d %s" % [record["day"], record["night"]]
		assert_between(float(record["good"]), EARLY_COINS.x, LATER_COINS.y, label)


## SPEC Economy targets: from day 14 a perfect night pays 120 to 200 coins.
func test_a_perfect_night_pays_120_to_200_from_day_14() -> void:
	for record: Dictionary in _records(PERFECT_BAND_FIRST_DAY, MODEL_DAYS):
		var label: String = "day %d %s" % [record["day"], record["night"]]
		assert_between(float(record["perfect"]), LATER_COINS.x, LATER_COINS.y, label)


## "Around day 30 to 35": the mean day, rounded, is inside the spec's days.
func test_the_full_set_comes_around_day_30_to_35() -> void:
	for g: Game in _games:
		assert_between(float(g.full_set_day), FULL_SET_EARLIEST, FULL_SET_LATEST, "full set day")
	var day: Vector3 = _full_set_spread()
	assert_between(
		roundi(day.y), FULL_SET_DAYS.x, FULL_SET_DAYS.y, "mean full set day %.1f" % day.y
	)


func test_something_can_be_bought_almost_every_day() -> void:
	assert_lte(_most_days_without_buying(), MOST_DAYS_WITHOUT_BUYING, "days without buying")
