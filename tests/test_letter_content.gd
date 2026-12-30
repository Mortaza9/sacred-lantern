extends GutTest
## Checks every shipped letter in data/letters against the rules any letter must follow: a
## unique id that matches its file, a valid unlock condition, a known thread, texts in English
## and French of the length the spec asks for, and a line in docs/STORY.md. It reads data/
## on purpose, so a letter added later is checked without a code change.

const LETTERS_DIR: String = "res://data/letters"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"
const STORY_PATH: String = "res://docs/STORY.md"
const THREADS: Array[String] = ["fisherman", "captain", "previous_keeper", "wreck"]
## SPEC: letters are 40 to 80 words.
const MIN_WORDS: int = 40
const MAX_WORDS: int = 80

var _letters: Array[Letter] = []
## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	_letters.assign(ContentLoader.load_all(LETTERS_DIR))
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


func _words(text: String) -> int:
	return text.replace("\n", " ").split(" ", false).size()


## The ids in the first column of the letters table of docs/STORY.md.
func _story_ids() -> Array[String]:
	var ids: Array[String] = []
	var in_table: bool = false
	for line: String in FileAccess.get_file_as_string(STORY_PATH).split("\n"):
		if line.begins_with("## Letters"):
			in_table = true
		elif line.begins_with("## "):
			in_table = false
		elif in_table and line.begins_with("| `"):
			ids.append(line.get_slice("`", 1))
	return ids


func test_there_are_letters() -> void:
	assert_false(_letters.is_empty())


func test_every_resource_in_the_folder_is_a_letter() -> void:
	for res: Resource in ContentLoader.load_all(LETTERS_DIR):
		assert_true(res is Letter, "%s is not a Letter" % res.resource_path)


func test_ids_are_set_and_unique() -> void:
	var seen: Dictionary = {}
	for letter: Letter in _letters:
		assert_ne(letter.id, "", letter.resource_path)
		assert_false(seen.has(letter.id), "duplicate id %s" % letter.id)
		seen[letter.id] = true


func test_every_id_matches_its_file_name() -> void:
	for letter: Letter in _letters:
		assert_eq(letter.resource_path.get_file().get_basename(), letter.id, letter.resource_path)


func test_unlock_conditions_are_valid() -> void:
	for letter: Letter in _letters:
		var condition: String = letter.unlock_condition
		assert_true(LetterRules.is_valid_condition(condition), "%s: '%s'" % [letter.id, condition])


func test_threads_are_known() -> void:
	for letter: Letter in _letters:
		assert_has(THREADS, letter.thread, letter.id)


func test_every_thread_has_a_letter() -> void:
	var used: Array[String] = []
	for letter: Letter in _letters:
		used.append(letter.thread)
	for thread: String in THREADS:
		assert_has(used, thread)


func test_sort_orders_are_unique_so_the_mailbox_order_is_fixed() -> void:
	var seen: Dictionary = {}
	for letter: Letter in _letters:
		assert_false(seen.has(letter.sort_order), "%s repeats sort_order" % letter.id)
		seen[letter.sort_order] = true


func test_sender_and_body_have_english_and_french_text() -> void:
	for letter: Letter in _letters:
		for key: String in [letter.sender_key, letter.body_key]:
			assert_ne(key, "", "%s has an empty key" % letter.id)
			assert_true(_texts.has(key), "%s: %s is not in translations.csv" % [letter.id, key])
			if _texts.has(key):
				assert_ne((_texts[key] as Array)[0], "", "%s en" % key)
				assert_ne((_texts[key] as Array)[1], "", "%s fr" % key)


func test_english_bodies_are_forty_to_eighty_words() -> void:
	for letter: Letter in _letters:
		if _texts.has(letter.body_key):
			var words: int = _words((_texts[letter.body_key] as Array)[0])
			assert_between(words, MIN_WORDS, MAX_WORDS, "%s has %d words" % [letter.id, words])


func test_french_bodies_are_about_as_long_as_the_english_ones() -> void:
	for letter: Letter in _letters:
		if _texts.has(letter.body_key):
			var words: int = _words((_texts[letter.body_key] as Array)[1])
			assert_between(
				words, MIN_WORDS, MAX_WORDS + 20, "%s fr has %d words" % [letter.id, words]
			)


func test_every_letter_is_in_the_story_table() -> void:
	var story: Array[String] = _story_ids()
	assert_false(story.is_empty(), "no letters table found in docs/STORY.md")
	for letter: Letter in _letters:
		assert_has(story, letter.id)


func test_every_story_table_row_has_a_letter() -> void:
	var ids: Array[String] = []
	for letter: Letter in _letters:
		ids.append(letter.id)
	for story_id: String in _story_ids():
		assert_has(ids, story_id)


func test_the_story_table_agrees_with_the_unlock_conditions() -> void:
	var table: String = FileAccess.get_file_as_string(STORY_PATH)
	for letter: Letter in _letters:
		for line: String in table.split("\n"):
			if line.begins_with("| `%s`" % letter.id):
				var cells: PackedStringArray = line.split("|")
				assert_eq(cells[3].strip_edges(), "`%s`" % letter.unlock_condition, letter.id)
				assert_eq(cells[2].strip_edges(), "`%s`" % letter.thread, letter.id)


func test_the_first_letter_arrives_on_the_first_day() -> void:
	var counters: Dictionary = {"day": 1, "ships_saved": 0, "wrecks": 0}
	assert_false(LetterRules.arrived(_letters, counters).is_empty())
