class_name LetterRules
extends RefCounted
## Pure rules for when letters arrive. A letter's unlock_condition is "<counter>:<N>": it arrives
## once that counter reaches N. Every counter only goes up, so a letter never leaves.

## The counters a condition may name. GameState.mailbox_letters() gives their values.
const COUNTERS: Array[String] = ["day", "ships_saved", "wrecks"]


static func is_valid_condition(condition: String) -> bool:
	var parts: PackedStringArray = condition.split(":")
	return parts.size() == 2 and parts[0] in COUNTERS and parts[1].is_valid_int()


static func is_unlocked(letter: Letter, counters: Dictionary) -> bool:
	if not is_valid_condition(letter.unlock_condition):
		return false
	var parts: PackedStringArray = letter.unlock_condition.split(":")
	return int(counters.get(parts[0], 0)) >= parts[1].to_int()


## Letters that have arrived, in the order the mailbox lists them.
static func arrived(letters: Array[Letter], counters: Dictionary) -> Array[Letter]:
	var found: Array[Letter] = []
	for letter: Letter in letters:
		if is_unlocked(letter, counters):
			found.append(letter)
	found.sort_custom(
		func(a: Letter, b: Letter) -> bool:
			return a.sort_order < b.sort_order if a.sort_order != b.sort_order else a.id < b.id
	)
	return found


## The arrived letters not read yet. Ids of letters that no longer exist are ignored.
static func unread(arrived_letters: Array[Letter], read_ids: Array[String]) -> Array[Letter]:
	var found: Array[Letter] = []
	for letter: Letter in arrived_letters:
		if not letter.id in read_ids:
			found.append(letter)
	return found
