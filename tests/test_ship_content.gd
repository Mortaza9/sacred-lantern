extends GutTest
## Design rules every shipped ship type in data/ships/ must keep.

const SHIPS_DIR: String = "res://data/ships"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"

## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


func _types() -> Array[ShipType]:
	var types: Array[ShipType] = []
	for file: String in DirAccess.get_files_at(SHIPS_DIR):
		if file.ends_with(".tres"):
			types.append(load(SHIPS_DIR.path_join(file)))
	return types


func test_there_are_ship_types_to_check() -> void:
	assert_gte(_types().size(), 5)


## A ship that runs from the beam, or a visitor, is never meant to be steered off rocks: it
## must not fear them, so its route needs no island and it never shows a ring.
func test_fleeing_ships_and_visitors_do_not_fear_rocks() -> void:
	for type: ShipType in _types():
		if type.flees_when_lit or type.is_visitor:
			assert_eq(type.danger_rate_multiplier, 0.0, type.id)


## Only a see-through model can fade in and out in the beam.
func test_ships_hidden_in_the_dark_look_ghostly() -> void:
	for type: ShipType in _types():
		if type.hidden_in_dark:
			assert_true(type.look.ghostly, type.id)


func test_every_ship_has_a_name_in_english_and_french() -> void:
	for type: ShipType in _types():
		assert_true(
			_texts.has(type.name_key),
			"%s: %s is not in translations.csv" % [type.id, type.name_key]
		)
		if _texts.has(type.name_key):
			assert_ne((_texts[type.name_key] as Array)[0], "", "%s en" % type.name_key)
			assert_ne((_texts[type.name_key] as Array)[1], "", "%s fr" % type.name_key)


func test_ship_ids_are_unique_and_match_their_files() -> void:
	var seen: Dictionary = {}
	for file: String in DirAccess.get_files_at(SHIPS_DIR):
		if not file.ends_with(".tres"):
			continue
		var type: ShipType = load(SHIPS_DIR.path_join(file))
		assert_eq(type.id + ".tres", file)
		assert_false(seen.has(type.id), type.id)
		seen[type.id] = true
