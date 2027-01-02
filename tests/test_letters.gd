# gdlint: disable=max-public-methods
extends GutTest
## Tests for the letter rules (when a letter arrives, what is unread) and for the state they
## read: the counters, reading a letter once, and the saved wreck count.

var _shipped_letters: Array[Letter]


func before_each() -> void:
	_shipped_letters = GameState.letters
	GameState.letters = []
	GameState.from_dict({})
	SaveManager.delete_save()


func after_each() -> void:
	SaveManager.delete_save()
	GameState.letters = _shipped_letters
	GameState.from_dict({})


func _letter(id: String, condition: String, sort_order: int = 0) -> Letter:
	var letter: Letter = Letter.new()
	letter.id = id
	letter.unlock_condition = condition
	letter.sort_order = sort_order
	return letter


func _ids(letters: Array[Letter]) -> Array[String]:
	var ids: Array[String] = []
	for letter: Letter in letters:
		ids.append(letter.id)
	return ids


# --- Conditions ---


func test_a_letter_arrives_at_exactly_its_number() -> void:
	var letter: Letter = _letter("a", "ships_saved:10")
	assert_false(LetterRules.is_unlocked(letter, {"ships_saved": 9}))
	assert_true(LetterRules.is_unlocked(letter, {"ships_saved": 10}))
	assert_true(LetterRules.is_unlocked(letter, {"ships_saved": 11}))


func test_every_counter_can_unlock_a_letter() -> void:
	for counter: String in LetterRules.COUNTERS:
		var letter: Letter = _letter("a", "%s:3" % counter)
		assert_false(LetterRules.is_unlocked(letter, {counter: 2}), counter)
		assert_true(LetterRules.is_unlocked(letter, {counter: 3}), counter)


func test_a_counter_that_is_missing_counts_as_zero() -> void:
	assert_false(LetterRules.is_unlocked(_letter("a", "wrecks:1"), {}))
	assert_true(LetterRules.is_unlocked(_letter("a", "wrecks:0"), {}))


func test_another_counter_does_not_unlock_a_letter() -> void:
	var letter: Letter = _letter("a", "wrecks:1")
	assert_false(LetterRules.is_unlocked(letter, {"day": 50, "ships_saved": 50}))


func test_a_badly_written_condition_never_unlocks() -> void:
	var counters: Dictionary = {"day": 99, "ships_saved": 99, "wrecks": 99, "foo": 99}
	for condition: String in ["day", "foo:3", "day:x", "", ":", "day:", ":3", "day:3:4", "day 3"]:
		assert_false(LetterRules.is_valid_condition(condition), "'%s'" % condition)
		assert_false(LetterRules.is_unlocked(_letter("a", condition), counters), "'%s'" % condition)


func test_well_written_conditions_are_valid() -> void:
	for condition: String in ["day:1", "ships_saved:10", "wrecks:0"]:
		assert_true(LetterRules.is_valid_condition(condition), condition)


# --- Arrived and unread ---


func test_arrived_lists_only_the_letters_that_have_come() -> void:
	var letters: Array[Letter] = [_letter("a", "day:1"), _letter("b", "day:5"), _letter("c", "x")]
	assert_eq(_ids(LetterRules.arrived(letters, {"day": 4})), ["a"] as Array[String])


func test_arrived_is_sorted_by_sort_order_then_id() -> void:
	var letters: Array[Letter] = [
		_letter("z", "day:1", 1),
		_letter("b", "day:1", 5),
		_letter("a", "day:1", 5),
		_letter("m", "day:1", 3),
	]
	var expected: Array[String] = ["z", "m", "a", "b"]
	assert_eq(_ids(LetterRules.arrived(letters, {"day": 1})), expected)


func test_arrived_does_not_change_the_list_it_is_given() -> void:
	var letters: Array[Letter] = [_letter("b", "day:1", 2), _letter("a", "day:1", 1)]
	LetterRules.arrived(letters, {"day": 1})
	assert_eq(_ids(letters), ["b", "a"] as Array[String])


func test_arrived_only_grows_as_the_counters_grow() -> void:
	var letters: Array[Letter] = [
		_letter("a", "day:2", 1),
		_letter("b", "ships_saved:3", 2),
		_letter("c", "wrecks:1", 3),
		_letter("d", "day:9", 4),
	]
	var before: Array[String] = []
	for step: int in 12:
		var counters: Dictionary = {"day": step, "ships_saved": step / 2, "wrecks": step / 4}
		var now: Array[String] = _ids(LetterRules.arrived(letters, counters))
		for id: String in before:
			assert_true(id in now, "%s left at step %d" % [id, step])
		before = now
	assert_eq(before.size(), letters.size())


func test_unread_leaves_out_the_letters_already_read() -> void:
	var arrived: Array[Letter] = [_letter("a", "day:1"), _letter("b", "day:1")]
	var read: Array[String] = ["a"]
	assert_eq(_ids(LetterRules.unread(arrived, read)), ["b"] as Array[String])


func test_unread_ignores_ids_of_letters_that_no_longer_exist() -> void:
	var arrived: Array[Letter] = [_letter("a", "day:1")]
	var read: Array[String] = ["gone", "also_gone"]
	assert_eq(_ids(LetterRules.unread(arrived, read)), ["a"] as Array[String])


func test_unread_of_nothing_is_nothing() -> void:
	var none: Array[Letter] = []
	var read: Array[String] = ["a"]
	assert_true(LetterRules.unread(none, read).is_empty())


# --- The mailbox in GameState ---


func test_the_mailbox_follows_the_day_ships_and_wrecks() -> void:
	GameState.letters = [
		_letter("day", "day:3", 1),
		_letter("ships", "ships_saved:4", 2),
		_letter("wreck", "wrecks:1", 3)
	]
	assert_true(GameState.mailbox_letters().is_empty())
	GameState.day = 3
	assert_eq(_ids(GameState.mailbox_letters()), ["day"] as Array[String])
	GameState.ships_saved_total = 4
	GameState.wrecks_total = 1
	assert_eq(_ids(GameState.mailbox_letters()), ["day", "ships", "wreck"] as Array[String])


func test_the_mailbox_can_list_only_the_unread() -> void:
	GameState.letters = [_letter("a", "day:1", 1), _letter("b", "day:1", 2)]
	GameState.mark_letter_read("a")
	assert_eq(_ids(GameState.mailbox_letters(true)), ["b"] as Array[String])
	assert_eq(_ids(GameState.mailbox_letters()), ["a", "b"] as Array[String])


func test_a_night_of_wrecks_can_bring_a_wreck_letter() -> void:
	GameState.letters = [_letter("w", "wrecks:2")]
	GameState.finish_night(NightResult.new(3, 1, 10, 0.5))
	assert_true(GameState.mailbox_letters().is_empty())
	GameState.finish_night(NightResult.new(3, 1, 10, 0.5))
	assert_eq(_ids(GameState.mailbox_letters()), ["w"] as Array[String])


# --- Reading ---


func test_reading_a_letter_marks_it_read_and_says_so_once() -> void:
	watch_signals(GameState)
	GameState.mark_letter_read("a")
	assert_eq(GameState.letters_read, ["a"] as Array[String])
	assert_signal_emitted_with_parameters(GameState, "letter_read", ["a"])
	assert_signal_emit_count(GameState, "letter_read", 1)


func test_reading_a_letter_again_changes_nothing_and_emits_nothing() -> void:
	GameState.mark_letter_read("a")
	watch_signals(GameState)
	GameState.mark_letter_read("a")
	assert_signal_not_emitted(GameState, "letter_read")
	assert_eq(GameState.letters_read.size(), 1)


func test_reading_nothing_changes_nothing() -> void:
	watch_signals(GameState)
	GameState.mark_letter_read("")
	assert_signal_not_emitted(GameState, "letter_read")
	assert_true(GameState.letters_read.is_empty())


func test_reading_a_letter_saves_the_game() -> void:
	assert_false(SaveManager.has_save())
	GameState.mark_letter_read("a")
	assert_true(SaveManager.has_save())
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.save_path))
	assert_eq((saved as Dictionary)["letters_read"], ["a"])


func test_reading_it_again_does_not_save_again() -> void:
	GameState.mark_letter_read("a")
	SaveManager.delete_save()
	GameState.mark_letter_read("a")
	assert_false(SaveManager.has_save())


# --- Wrecks and the save version ---


func test_finishing_a_night_adds_its_wrecks() -> void:
	GameState.finish_night(NightResult.new(2, 1, 0, 0.0))
	GameState.finish_night(NightResult.new(2, 3, 0, 0.0))
	assert_eq(GameState.wrecks_total, 4)
	assert_eq(GameState.ships_saved_total, 4)


func test_a_new_game_has_no_wrecks() -> void:
	GameState.finish_night(NightResult.new(0, 2, 0, 0.0))
	GameState.new_game()
	assert_eq(GameState.wrecks_total, 0)


func test_wrecks_round_trip_through_the_save() -> void:
	GameState.wrecks_total = 7
	var text: String = JSON.stringify(GameState.to_dict())
	GameState.from_dict({})
	assert_eq(GameState.wrecks_total, 0)
	GameState.from_dict(JSON.parse_string(text))
	assert_eq(GameState.wrecks_total, 7)


func test_a_version_one_save_loads_with_no_wrecks() -> void:
	var old_save: Dictionary = {"version": 1, "day": 6, "coins": 40, "ships_saved_total": 12}
	GameState.wrecks_total = 5
	GameState.from_dict(old_save)
	assert_eq(GameState.wrecks_total, 0)
	assert_eq(GameState.day, 6)
	assert_eq(GameState.ships_saved_total, 12)


func test_a_wrecks_value_of_the_wrong_type_counts_as_none() -> void:
	GameState.from_dict({"wrecks_total": "many"})
	assert_eq(GameState.wrecks_total, 0)


func test_the_save_is_version_three_and_holds_the_wrecks() -> void:
	assert_eq(GameState.SAVE_VERSION, 3)
	GameState.wrecks_total = 3
	assert_true(SaveManager.save_game())
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.save_path))
	assert_eq(int(saved["version"]), 3)
	assert_eq(int(saved["wrecks_total"]), 3)
