extends GutTest
## Checks every shipped part in data/repairs against the rules any repairable part must
## follow: an id matching its file, a real Balance stat it weakens, a price and translated
## texts. Which numbers the parts hold is checked in test_spec_values.gd.

const REPAIRS_DIR: String = "res://data/repairs"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"
const REQUIRED_IDS: Array[String] = ["lens", "gears"]

var _parts: Array[RepairPart] = []
## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	_parts.assign(ContentLoader.load_all(REPAIRS_DIR))
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


func _float_stats() -> Array[String]:
	var names: Array[String] = []
	for prop: Dictionary in Balance.new().get_property_list():
		if prop["type"] == TYPE_FLOAT and prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(prop["name"])
	return names


func test_every_resource_in_the_folder_is_a_repair_part() -> void:
	assert_false(_parts.is_empty())
	for res: Resource in ContentLoader.load_all(REPAIRS_DIR):
		assert_true(res is RepairPart, "%s is not a RepairPart" % res.resource_path)


func test_every_spec_part_exists() -> void:
	var ids: Array[String] = []
	for part: RepairPart in _parts:
		ids.append(part.id)
	for required: String in REQUIRED_IDS:
		assert_has(ids, required)


func test_ids_match_the_file_names() -> void:
	for part: RepairPart in _parts:
		assert_eq(part.id, part.resource_path.get_file().get_basename(), part.resource_path)


func test_every_stat_is_a_float_property_of_balance() -> void:
	var stats: Array[String] = _float_stats()
	for part: RepairPart in _parts:
		assert_has(stats, part.stat, "%s weakens %s" % [part.id, part.stat])


func test_every_penalty_weakens_without_removing_the_stat() -> void:
	for part: RepairPart in _parts:
		assert_gt(part.penalty_ratio, 0.0, part.id)
		assert_lt(part.penalty_ratio, 1.0, part.id)


func test_every_repair_costs_something_and_never_less_than_nothing() -> void:
	for part: RepairPart in _parts:
		assert_gte(part.coin_cost, 0, part.id)
		assert_gte(part.driftwood_cost, 0, part.id)
		assert_gt(part.coin_cost + part.driftwood_cost, 0, part.id)


func test_every_text_key_is_translated_in_english_and_french() -> void:
	for part: RepairPart in _parts:
		for key: String in [part.name_key, part.description_key]:
			assert_true(_texts.has(key), "%s: missing key %s" % [part.id, key])
			if _texts.has(key):
				assert_ne(String(_texts[key][0]).strip_edges(), "", "%s en" % key)
				assert_ne(String(_texts[key][1]).strip_edges(), "", "%s fr" % key)


func test_sort_orders_are_unique() -> void:
	var seen: Dictionary = {}
	for part: RepairPart in _parts:
		assert_false(seen.has(part.sort_order), "%s shares sort_order" % part.id)
		seen[part.sort_order] = true


func test_game_state_loads_every_part_in_order() -> void:
	assert_eq(GameState.repair_parts.size(), _parts.size())
	for i: int in range(1, GameState.repair_parts.size()):
		var before: RepairPart = GameState.repair_parts[i - 1]
		assert_lt(before.sort_order, GameState.repair_parts[i].sort_order)
