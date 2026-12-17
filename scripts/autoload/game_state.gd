extends Node
## Single owner of all lasting game state. Scenes read and change state here,
## and listen to its signals. SaveManager serializes it with to_save_dict / from_dict.

signal coins_changed(new_value: int)
signal oil_changed(new_value: float)
signal day_started(day: int)
## The game moved between the day and the night. SaveManager saves on it.
signal phase_changed(phase: Phase)
## Something was bought in the shop. SaveManager saves on it.
signal purchase_made

enum Phase { DAY, NIGHT }

const SAVE_VERSION: int = 1
const UPGRADES_DIR: String = "res://data/upgrades"
const NIGHTS_DIR: String = "res://data/nights"
## Less room than this in the tank counts as none, so float leftovers never sell free oil.
const FULL_EPSILON: float = 0.01

var balance: Balance = preload("res://data/balance.tres")
var day: int = 1
var coins: int = 0
var oil: float = balance.tank_size
var driftwood: int = 0
var ships_saved_total: int = 0
## Upgrade id -> current level (0 = not bought).
var upgrade_levels: Dictionary = {}
var letters_read: Array[String] = []
var full_game_unlocked: bool = false
## Picks each day's night, so a day replayed after a crash plays the same one.
var run_seed: int = 0
## Every upgrade and night in data/. Tests may replace them.
var upgrades: Array[Upgrade] = []
var nights: Array[NightSchedule] = []
## Whether a night is being played. Not saved: a game always loads into the day.
var phase: Phase = Phase.DAY
## Oil the supply boat brought this dawn, for the day hub. Not saved.
var last_ration: float = 0.0
## The night being played. Not saved.
var selected_night: NightSchedule
## This night's islands, placed at random as it starts. Not saved.
var night_layout: HazardLayout
## The night that just ended, for the results card. Not saved.
var last_night_result: NightResult
## The saved values from just before the night, written while it is played. Not saved.
var _before_night: Dictionary = {}


func _ready() -> void:
	upgrades.assign(ContentLoader.load_all(UPGRADES_DIR))
	upgrades.sort_custom(func(a: Upgrade, b: Upgrade) -> bool: return a.sort_order < b.sort_order)
	nights.assign(ContentLoader.load_all(NIGHTS_DIR))


func add_coins(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount > coins:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func set_oil(value: float) -> void:
	oil = maxf(value, 0.0)
	oil_changed.emit(oil)


func get_upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


## The tuning with every bought upgrade added. The beam and the tank read this.
func upgraded_balance() -> Balance:
	return UpgradeRules.apply(balance, upgrades, upgrade_levels)


func tank_size() -> float:
	return upgraded_balance().tank_size


## Room left in the tank. A sliver below FULL_EPSILON counts as full.
func tank_space() -> float:
	var space: float = tank_size() - oil
	return space if space >= FULL_EPSILON else 0.0


## Tonight's night for this day of this game.
func tonight() -> NightSchedule:
	return NightPlanner.pick(nights, day, run_seed, balance.difficulty_cap_day)


func start_next_day() -> void:
	day += 1
	day_started.emit(day)


## Starts over: day 1, the starting purse, a full base tank, no upgrades.
func new_game() -> void:
	from_dict({})
	coins = balance.starting_coins
	run_seed = randi()
	coins_changed.emit(coins)
	oil_changed.emit(oil)
	phase_changed.emit(phase)


## Buys up to this much oil, capped at the room in the tank. False, and nothing changes, when
## the tank is full or the coins are short.
func buy_oil(units: float) -> bool:
	var amount: float = minf(units, tank_space())
	if amount <= 0.0:
		return false
	if not spend_coins(EconomyRules.oil_cost(amount, balance)):
		return false
	set_oil(minf(oil + amount, tank_size()))
	purchase_made.emit()
	return true


## Coins to fill the tank to the top.
func fill_tank_cost() -> int:
	return EconomyRules.oil_cost(tank_space(), balance)


## Buys the next level. False, and nothing changes, at the top level or when too poor.
func buy_upgrade(upgrade: Upgrade) -> bool:
	var level: int = get_upgrade_level(upgrade.id)
	var cost: int = EconomyRules.upgrade_cost(upgrade, level)
	if cost < 0 or not spend_coins(cost):
		return false
	upgrade_levels[upgrade.id] = level + 1
	purchase_made.emit()
	return true


## The night starts: saving now keeps the day as it was, so a night cut short is replayed.
## Places the night's islands, unless a layout made for this night, or one made by hand as
## tests do, is already set.
func begin_night(schedule: NightSchedule) -> void:
	_before_night = to_dict()
	selected_night = schedule
	var fits: bool = night_layout != null and night_layout.night_id in ["", schedule.id]
	if not fits:
		night_layout = HazardGenerator.generate(schedule, balance, randi())
	phase = Phase.NIGHT
	phase_changed.emit(phase)


## The night is over: keeps its coins, counts its saved ships, and the next day dawns with
## the supply boat's oil.
func finish_night(result: NightResult) -> void:
	last_night_result = result
	add_coins(result.coins)
	ships_saved_total += result.saved
	start_next_day()
	var before: float = oil
	set_oil(EconomyRules.dawn_oil(oil, tank_size(), balance))
	last_ration = oil - before
	_before_night = {}
	phase = Phase.DAY
	phase_changed.emit(phase)


## What the save file holds: the day as it was before the night while a night is played.
func to_save_dict() -> Dictionary:
	if phase == Phase.NIGHT and not _before_night.is_empty():
		return _before_night.duplicate(true)
	return to_dict()


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"day": day,
		"coins": coins,
		"oil": oil,
		"driftwood": driftwood,
		"ships_saved_total": ships_saved_total,
		"upgrade_levels": upgrade_levels.duplicate(),
		"letters_read": letters_read.duplicate(),
		"run_seed": run_seed,
	}


## Loads saved values, filling the gaps with a new game's. Values of the wrong type count as
## missing, so a damaged save never stops the game from starting. Always lands in the day.
func from_dict(data: Dictionary) -> void:
	day = maxi(int(_read_number(data, "day", 1.0)), 1)
	coins = maxi(int(_read_number(data, "coins", 0.0)), 0)
	driftwood = maxi(int(_read_number(data, "driftwood", 0.0)), 0)
	ships_saved_total = maxi(int(_read_number(data, "ships_saved_total", 0.0)), 0)
	upgrade_levels = {}
	var levels: Variant = data.get("upgrade_levels", {})
	if levels is Dictionary:
		for key: Variant in levels:
			if levels[key] is float or levels[key] is int:
				upgrade_levels[str(key)] = int(levels[key])
	letters_read.clear()
	var letters: Variant = data.get("letters_read", [])
	if letters is Array:
		for letter: Variant in letters:
			if letter is String:
				letters_read.append(letter)
	run_seed = int(_read_number(data, "run_seed", 0.0))
	oil = clampf(_read_number(data, "oil", tank_size()), 0.0, tank_size())
	phase = Phase.DAY
	_before_night = {}
	last_ration = 0.0


## A number from a save, or the fallback when it is missing or not a number.
func _read_number(data: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = data.get(key, fallback)
	if value is float or value is int:
		return float(value)
	return fallback
