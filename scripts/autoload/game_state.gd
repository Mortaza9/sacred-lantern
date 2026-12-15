extends Node
## Single owner of all lasting game state. Scenes read and change state here,
## and listen to its signals. SaveManager serializes it with to_dict / from_dict.

signal coins_changed(new_value: int)
signal oil_changed(new_value: float)
signal day_started(day: int)

const SAVE_VERSION: int = 1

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
## The night being played. Not saved.
var selected_night: NightSchedule
## This night's islands, placed at random as it starts. Not saved.
var night_layout: HazardLayout
## The night that just ended, for the results card. Not saved.
var last_night_result: NightResult


func add_coins(amount: int) -> void:
	coins = max(coins + amount, 0)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount > coins:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func set_oil(value: float) -> void:
	oil = max(value, 0.0)
	oil_changed.emit(oil)


func get_upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


func start_next_day() -> void:
	day += 1
	day_started.emit(day)


## Milestone 1 rule: the tank starts full and free every night. Places the night's islands,
## unless a layout made for this night, or one made by hand as tests do, is already set.
func start_prototype_night(schedule: NightSchedule) -> void:
	selected_night = schedule
	set_oil(balance.tank_size)
	var fits: bool = night_layout != null and night_layout.night_id in ["", schedule.id]
	if not fits:
		night_layout = HazardGenerator.generate(schedule, balance, randi())


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"day": day,
		"coins": coins,
		"oil": oil,
		"driftwood": driftwood,
		"ships_saved_total": ships_saved_total,
		"upgrade_levels": upgrade_levels,
		"letters_read": letters_read,
	}


func from_dict(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	coins = int(data.get("coins", 0))
	oil = float(data.get("oil", balance.tank_size))
	driftwood = int(data.get("driftwood", 0))
	ships_saved_total = int(data.get("ships_saved_total", 0))
	upgrade_levels = data.get("upgrade_levels", {})
	letters_read.assign(data.get("letters_read", []))
