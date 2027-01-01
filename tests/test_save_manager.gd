# gdlint: disable=max-public-methods
extends GutTest
## Tests for saving and loading the game: the file round trip, the temporary file, a corrupt
## file, the pre-night snapshot and the signals that write the save.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const LENS: RepairPart = preload("res://tests/fixtures/repair_lens.tres")
const GEARS: RepairPart = preload("res://tests/fixtures/repair_gears.tres")

var _shipped_balance: Balance
var _shipped_upgrades: Array[Upgrade]
var _shipped_parts: Array[RepairPart] = []


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_upgrades = GameState.upgrades
	GameState.balance = BALANCE
	GameState.upgrades = []
	_shipped_parts = GameState.repair_parts.duplicate()
	GameState.repair_parts.assign([LENS, GEARS])
	GameState.from_dict({})
	SaveManager.delete_save()


func after_each() -> void:
	SaveManager.delete_save()
	GameState.balance = _shipped_balance
	GameState.upgrades = _shipped_upgrades
	GameState.repair_parts.assign(_shipped_parts)
	GameState.selected_night = null
	GameState.night_layout = null
	GameState.from_dict({})


func _set_some_progress() -> void:
	GameState.day = 7
	GameState.coins = 123
	GameState.set_oil(42.5)
	GameState.driftwood = 4
	GameState.ships_saved_total = 31
	GameState.upgrade_levels = {"lens": 2, "gears": 1}
	GameState.letters_read = ["letter_one", "letter_two"]
	GameState.run_seed = 987654


func _read_saved_file() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.save_path))
	return parsed as Dictionary


func _write_text(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_the_save_goes_to_the_redirected_path() -> void:
	assert_ne(SaveManager.save_path, SaveManager.SAVE_PATH)
	assert_eq(SaveManager.temp_path(), SaveManager.save_path + ".tmp")


func test_there_is_no_save_before_saving() -> void:
	assert_false(SaveManager.has_save())


func test_has_save_after_saving_and_not_after_deleting() -> void:
	assert_true(SaveManager.save_game())
	assert_true(SaveManager.has_save())
	SaveManager.delete_save()
	assert_false(SaveManager.has_save())


func test_loading_with_no_save_returns_false_and_changes_nothing() -> void:
	_set_some_progress()
	assert_false(SaveManager.load_game())
	assert_eq(GameState.day, 7)
	assert_eq(GameState.coins, 123)


func test_a_save_round_trip_keeps_every_saved_field() -> void:
	_set_some_progress()
	assert_true(SaveManager.save_game())
	GameState.from_dict({})
	assert_true(SaveManager.load_game())
	assert_eq(GameState.day, 7)
	assert_eq(GameState.coins, 123)
	assert_almost_eq(GameState.oil, 42.5, 0.001)
	assert_eq(GameState.driftwood, 4)
	assert_eq(GameState.ships_saved_total, 31)
	assert_eq(GameState.get_upgrade_level("lens"), 2)
	assert_eq(GameState.get_upgrade_level("gears"), 1)
	assert_eq(GameState.letters_read, ["letter_one", "letter_two"] as Array[String])
	assert_eq(GameState.run_seed, 987654)


func test_loaded_upgrade_levels_are_ints() -> void:
	_set_some_progress()
	SaveManager.save_game()
	GameState.from_dict({})
	SaveManager.load_game()
	assert_typeof(GameState.upgrade_levels["lens"], TYPE_INT)


func test_saving_leaves_no_temporary_file_behind() -> void:
	SaveManager.save_game()
	SaveManager.save_game()
	assert_true(FileAccess.file_exists(SaveManager.save_path))
	assert_false(FileAccess.file_exists(SaveManager.temp_path()))


func test_saving_again_replaces_the_old_save() -> void:
	GameState.coins = 10
	SaveManager.save_game()
	GameState.coins = 55
	SaveManager.save_game()
	assert_eq(int(_read_saved_file()["coins"]), 55)


func test_the_temporary_file_is_recovered_when_the_save_is_missing() -> void:
	GameState.coins = 77
	GameState.day = 3
	SaveManager.save_game()
	DirAccess.rename_absolute(SaveManager.save_path, SaveManager.temp_path())
	GameState.from_dict({})
	assert_true(SaveManager.has_save())
	assert_true(SaveManager.load_game())
	assert_eq(GameState.coins, 77)
	assert_eq(GameState.day, 3)


func test_the_save_wins_over_a_stale_temporary_file() -> void:
	GameState.coins = 20
	SaveManager.save_game()
	_write_text(SaveManager.temp_path(), JSON.stringify({"coins": 5}))
	GameState.from_dict({})
	assert_true(SaveManager.load_game())
	assert_eq(GameState.coins, 20)


func test_a_corrupt_file_returns_false_and_leaves_the_state_unchanged() -> void:
	_set_some_progress()
	_write_text(SaveManager.save_path, "{ this is not json")
	assert_false(SaveManager.load_game())
	assert_engine_error_count(1, "the JSON parser reports the broken file")
	assert_eq(GameState.day, 7)
	assert_eq(GameState.coins, 123)
	assert_eq(GameState.get_upgrade_level("lens"), 2)


func test_a_file_that_is_not_a_dictionary_is_refused() -> void:
	_set_some_progress()
	_write_text(SaveManager.save_path, "[1, 2, 3]")
	assert_false(SaveManager.load_game())
	assert_eq(GameState.coins, 123)


func test_an_empty_file_is_refused() -> void:
	_set_some_progress()
	_write_text(SaveManager.save_path, "")
	assert_false(SaveManager.load_game())
	assert_engine_error_count(1, "the JSON parser reports the empty file")
	assert_eq(GameState.coins, 123)


func test_a_save_during_the_night_writes_the_pre_night_snapshot() -> void:
	GameState.coins = 50
	GameState.day = 4
	GameState.set_oil(60.0)
	var night: NightSchedule = NightSchedule.new()
	night.id = "n"
	GameState.begin_night(night)
	GameState.add_coins(30)
	GameState.set_oil(10.0)
	assert_true(SaveManager.save_game())
	var saved: Dictionary = _read_saved_file()
	assert_eq(int(saved["coins"]), 50)
	assert_eq(int(saved["day"]), 4)
	assert_almost_eq(float(saved["oil"]), 60.0, 0.001)


func test_loading_a_night_save_lands_in_the_day_as_it_was() -> void:
	GameState.coins = 50
	GameState.set_oil(60.0)
	var night: NightSchedule = NightSchedule.new()
	night.id = "n"
	GameState.begin_night(night)
	GameState.set_oil(10.0)
	SaveManager.save_game()
	assert_true(SaveManager.load_game())
	assert_eq(GameState.phase, GameState.Phase.DAY)
	assert_eq(GameState.coins, 50)
	assert_almost_eq(GameState.oil, 60.0, 0.001)


func test_beginning_a_night_writes_the_save() -> void:
	GameState.coins = 12
	var night: NightSchedule = NightSchedule.new()
	night.id = "n"
	GameState.begin_night(night)
	assert_true(FileAccess.file_exists(SaveManager.save_path))
	assert_eq(int(_read_saved_file()["coins"]), 12)


func test_finishing_a_night_writes_the_new_day() -> void:
	GameState.coins = 10
	GameState.day = 2
	GameState.finish_night(NightResult.new(2, 0, 16, 0.5))
	var saved: Dictionary = _read_saved_file()
	assert_eq(int(saved["coins"]), 26)
	assert_eq(int(saved["day"]), 3)


func test_phase_changed_writes_the_file() -> void:
	GameState.coins = 33
	GameState.phase_changed.emit(GameState.Phase.DAY)
	assert_true(FileAccess.file_exists(SaveManager.save_path))
	assert_eq(int(_read_saved_file()["coins"]), 33)


func test_purchase_made_writes_the_file() -> void:
	GameState.coins = 44
	GameState.purchase_made.emit()
	assert_true(FileAccess.file_exists(SaveManager.save_path))
	assert_eq(int(_read_saved_file()["coins"]), 44)


func test_buying_oil_writes_the_file() -> void:
	GameState.coins = 20
	GameState.set_oil(10.0)
	GameState.buy_oil(5.0)
	assert_eq(int(_read_saved_file()["coins"]), 15)


func test_from_dict_clamps_oil_to_the_tank() -> void:
	GameState.from_dict({"oil": 9999.0})
	assert_almost_eq(GameState.oil, BALANCE.tank_size, 0.001)
	GameState.from_dict({"oil": -5.0})
	assert_eq(GameState.oil, 0.0)


func test_from_dict_ignores_unknown_keys() -> void:
	GameState.from_dict({"coins": 9, "mystery": "x", "version": 1})
	assert_eq(GameState.coins, 9)
	assert_eq(GameState.day, 1)


func test_from_dict_converts_json_float_levels_to_ints() -> void:
	GameState.from_dict({"upgrade_levels": {"lens": 2.0}})
	assert_typeof(GameState.upgrade_levels["lens"], TYPE_INT)
	assert_eq(GameState.get_upgrade_level("lens"), 2)


func test_from_dict_always_lands_in_the_day() -> void:
	GameState.phase = GameState.Phase.NIGHT
	GameState.from_dict({"day": 3})
	assert_eq(GameState.phase, GameState.Phase.DAY)


func test_from_dict_clamps_oil_to_the_upgraded_tank() -> void:
	var costs: Array[int] = [100]
	var tank: Upgrade = Upgrade.new()
	tank.id = "tank"
	tank.stat = "tank_size"
	tank.value_per_level = 15.0
	tank.max_level = 1
	tank.coin_costs = costs
	GameState.upgrades = [tank]
	GameState.from_dict({"oil": 85.0, "upgrade_levels": {"tank": 1}})
	assert_almost_eq(GameState.oil, 85.0, 0.001)


func test_a_save_with_wrong_types_still_loads_with_defaults() -> void:
	GameState.from_dict({"letters_read": null, "oil": null, "day": "x", "upgrade_levels": [1]})
	assert_eq(GameState.day, 1)
	assert_eq(GameState.oil, GameState.tank_size())
	assert_eq(GameState.letters_read.size(), 0)
	assert_eq(GameState.upgrade_levels.size(), 0)


func test_an_unreadable_save_falls_back_to_the_temporary_file() -> void:
	GameState.from_dict({"day": 8})
	SaveManager.save_game()
	DirAccess.copy_absolute(SaveManager.save_path, SaveManager.temp_path())
	var file: FileAccess = FileAccess.open(SaveManager.save_path, FileAccess.WRITE)
	file.store_string("{ broken")
	file.close()
	GameState.from_dict({})
	assert_true(SaveManager.load_game())
	assert_engine_error_count(1)
	assert_eq(GameState.day, 8)


func test_a_loaded_game_without_a_seed_gets_one() -> void:
	GameState.from_dict({"day": 3})
	SaveManager.save_game()
	GameState.from_dict({})
	SaveManager.load_game()
	assert_ne(GameState.run_seed, 0)


func test_a_version_two_save_loads_with_nothing_damaged() -> void:
	GameState.damaged_parts.assign(["lens"])
	var old_save: Dictionary = {"version": 2, "day": 6, "coins": 40, "driftwood": 3}
	_write_text(SaveManager.save_path, JSON.stringify(old_save))
	assert_true(SaveManager.load_game())
	assert_eq(GameState.damaged_parts.size(), 0)
	assert_eq(GameState.day, 6)
	assert_eq(GameState.driftwood, 3)


func test_damaged_parts_round_trip_through_a_version_three_save() -> void:
	_set_some_progress()
	GameState.damaged_parts.assign(["gears", "lens"])
	assert_true(SaveManager.save_game())
	var saved: Dictionary = _read_saved_file()
	assert_eq(int(saved["version"]), 3)
	GameState.from_dict({})
	assert_eq(GameState.damaged_parts.size(), 0)
	assert_true(SaveManager.load_game())
	assert_eq(GameState.damaged_parts, ["gears", "lens"] as Array[String])


func test_unknown_or_repeated_damaged_parts_are_dropped_on_load() -> void:
	GameState.from_dict({"damaged_parts": ["lens", "sails", 7, "lens"]})
	assert_eq(GameState.damaged_parts, ["lens"] as Array[String])
	GameState.from_dict({"damaged_parts": "lens"})
	assert_eq(GameState.damaged_parts.size(), 0)


func test_a_repair_writes_the_file() -> void:
	GameState.from_dict({"damaged_parts": ["lens"], "coins": 100, "driftwood": 10})
	assert_true(GameState.repair(LENS))
	var saved: Dictionary = _read_saved_file()
	assert_eq(saved["damaged_parts"], [])
	assert_eq(int(saved["coins"]), 100 - LENS.coin_cost)
