extends GutTest
## Checks every shipped upgrade in data/upgrades against the rules any upgrade must follow:
## a cost for every level, a real Balance stat and translated texts. Which numbers the
## upgrades hold is checked in test_spec_values.gd.

const UPGRADES_DIR: String = "res://data/upgrades"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"
const REQUIRED_IDS: Array[String] = [
	"wider_lens",
	"brighter_flame",
	"smooth_gears",
	"larger_oil_tank",
	"efficient_wick",
	"fog_horn",
	"rowboat",
	"storm_shutters",
]

var _upgrades: Array[Upgrade] = []
## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	_upgrades.assign(ContentLoader.load_all(UPGRADES_DIR))
	_read_translations()


func _read_translations() -> void:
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


func test_every_resource_in_the_folder_is_an_upgrade() -> void:
	assert_false(_upgrades.is_empty())
	for res: Resource in ContentLoader.load_all(UPGRADES_DIR):
		assert_true(res is Upgrade, "%s is not an Upgrade" % res.resource_path)


func test_every_spec_upgrade_exists() -> void:
	var ids: Array[String] = []
	for u: Upgrade in _upgrades:
		ids.append(u.id)
	for required: String in REQUIRED_IDS:
		assert_has(ids, required)


func test_ids_are_set_and_unique() -> void:
	var seen: Dictionary = {}
	for u: Upgrade in _upgrades:
		assert_ne(u.id, "", u.resource_path)
		assert_false(seen.has(u.id), "duplicate id %s" % u.id)
		seen[u.id] = true


func test_every_level_has_a_coin_cost() -> void:
	for u: Upgrade in _upgrades:
		assert_gt(u.max_level, 0, u.id)
		assert_eq(u.coin_costs.size(), u.max_level, u.id)


func test_costs_are_positive_and_never_fall_with_the_level() -> void:
	for u: Upgrade in _upgrades:
		for i: int in u.coin_costs.size():
			assert_gt(u.coin_costs[i], 0, "%s level %d" % [u.id, i + 1])
			if i > 0:
				assert_gte(u.coin_costs[i], u.coin_costs[i - 1], "%s level %d" % [u.id, i + 1])


func test_every_stat_is_a_float_property_of_balance() -> void:
	var stats: Array[String] = _float_stats()
	for u: Upgrade in _upgrades:
		assert_has(stats, u.stat, "%s changes %s" % [u.id, u.stat])


func test_every_upgrade_changes_its_stat() -> void:
	for u: Upgrade in _upgrades:
		assert_ne(u.value_per_level, 0.0, u.id)


func test_every_text_key_is_translated_in_english_and_french() -> void:
	for u: Upgrade in _upgrades:
		for key: String in [u.name_key, u.description_key]:
			assert_true(_texts.has(key), "%s: missing key %s" % [u.id, key])
			if _texts.has(key):
				assert_ne(String(_texts[key][0]).strip_edges(), "", "%s en" % key)
				assert_ne(String(_texts[key][1]).strip_edges(), "", "%s fr" % key)


func test_sort_orders_are_unique() -> void:
	var seen: Dictionary = {}
	for u: Upgrade in _upgrades:
		assert_false(seen.has(u.sort_order), "%s shares sort_order %d" % [u.id, u.sort_order])
		seen[u.sort_order] = true
