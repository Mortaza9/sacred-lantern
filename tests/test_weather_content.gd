extends GutTest
## Checks every shipped weather in data/weather against the rules any weather must follow:
## one fallback, a translated name, chances that fit, an icon. Which numbers they hold is
## checked in test_spec_values.gd. It reads data/ on purpose.

const WEATHER_DIR: String = "res://data/weather"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"

var _weathers: Array[Weather] = []
## Translation key -> [en, fr].
var _texts: Dictionary = {}


func before_all() -> void:
	_weathers.assign(ContentLoader.load_all(WEATHER_DIR))
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_texts[row[0]] = [row[1], row[2]]


func test_every_resource_in_the_folder_is_a_weather() -> void:
	assert_false(_weathers.is_empty())
	for res: Resource in ContentLoader.load_all(WEATHER_DIR):
		assert_true(res is Weather, "%s is not a Weather" % res.resource_path)


func test_ids_are_set_and_unique() -> void:
	var seen: Dictionary = {}
	for weather: Weather in _weathers:
		assert_ne(weather.id, "", weather.resource_path)
		assert_false(seen.has(weather.id), "duplicate id %s" % weather.id)
		seen[weather.id] = true


func test_exactly_one_weather_is_the_fallback() -> void:
	var fallbacks: int = 0
	for weather: Weather in _weathers:
		if weather.is_fallback:
			fallbacks += 1
	assert_eq(fallbacks, 1)


func test_the_fallback_is_there_from_the_first_day() -> void:
	for weather: Weather in _weathers:
		if weather.is_fallback:
			assert_eq(weather.first_day, 1, weather.id)


func test_the_fallback_never_shortens_the_beam() -> void:
	for weather: Weather in _weathers:
		if weather.is_fallback:
			assert_eq(weather.beam_range_multiplier, 1.0, weather.id)


func test_names_are_translated_in_english_and_french() -> void:
	for weather: Weather in _weathers:
		assert_true(_texts.has(weather.name_key), "%s: %s" % [weather.id, weather.name_key])
		if _texts.has(weather.name_key):
			assert_ne((_texts[weather.name_key] as Array)[0], "", "%s en" % weather.id)
			assert_ne((_texts[weather.name_key] as Array)[1], "", "%s fr" % weather.id)


func test_the_chances_of_the_other_weathers_fit_in_one() -> void:
	var total: float = 0.0
	for weather: Weather in _weathers:
		if not weather.is_fallback:
			assert_between(weather.chance, 0.0, 1.0, weather.id)
			total += weather.chance
	assert_lte(total, 1.0)


func test_every_weather_has_an_icon() -> void:
	for weather: Weather in _weathers:
		assert_not_null(weather.icon, weather.id)


func test_the_beam_multiplier_is_a_share_between_nothing_and_everything() -> void:
	for weather: Weather in _weathers:
		assert_gt(weather.beam_range_multiplier, 0.0, weather.id)
		assert_lte(weather.beam_range_multiplier, 1.0, weather.id)


func test_a_guaranteed_day_is_a_day_the_weather_is_unlocked() -> void:
	for weather: Weather in _weathers:
		if weather.guaranteed_day > 0:
			assert_gte(weather.guaranteed_day, weather.first_day, weather.id)


func test_the_first_days_have_only_the_fallback() -> void:
	for weather: Weather in _weathers:
		if not weather.is_fallback:
			assert_gt(weather.first_day, 1, weather.id)
