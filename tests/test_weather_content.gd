# gdlint: disable=max-public-methods
extends GutTest
## Checks every shipped weather in data/weather against the rules any weather must follow:
## one fallback, a translated name, chances that fit, an icon. Which numbers they hold is
## checked in test_spec_values.gd. It reads data/ on purpose.

const WEATHER_DIR: String = "res://data/weather"
const TRANSLATIONS_PATH: String = "res://localization/translations.csv"
const BALANCE: Balance = preload("res://data/balance.tres")
## Fewest seconds between two lightning flashes (WCAG: at most three flashes a second; far
## fewer here).
const MIN_FLASH_GAP_S: float = 3.0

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


func test_no_two_weathers_are_guaranteed_on_the_same_day() -> void:
	var seen: Dictionary = {}
	for weather: Weather in _weathers:
		if weather.guaranteed_day > 0:
			assert_false(seen.has(weather.guaranteed_day), "%s day" % weather.id)
			seen[weather.guaranteed_day] = true


func test_a_weather_that_hides_hazards_looks_foggy() -> void:
	for weather: Weather in _weathers:
		if weather.hides_hazards:
			assert_not_null(weather.look, weather.id)
			if weather.look != null:
				assert_gt(weather.look.fog_density, 0.0, weather.id)


func test_the_fallback_hides_nothing() -> void:
	for weather: Weather in _weathers:
		if weather.is_fallback:
			assert_false(weather.hides_hazards, weather.id)


func test_every_weather_look_has_its_ambience() -> void:
	for weather: Weather in _weathers:
		if weather.look != null:
			assert_not_null(weather.look.ambience, weather.id)


func test_a_weather_that_sways_ships_sways_them_gently_and_inside_the_easing_room() -> void:
	for weather: Weather in _weathers:
		assert_gte(weather.sway_px, 0.0, weather.id)
		if weather.sway_px <= 0.0:
			continue
		assert_gt(weather.sway_period_s, 0.0, weather.id)
		assert_lte(weather.sway_px, BALANCE.avoid_offset_max_px, weather.id)
		assert_gte(BALANCE.ship_sway_shelter_px, weather.sway_px, "%s: shelter" % weather.id)


func test_damage_and_driftwood_ranges_run_from_low_to_high() -> void:
	for weather: Weather in _weathers:
		for range_of: Vector2i in [weather.damage_count, weather.driftwood_found]:
			assert_gte(range_of.x, 0, weather.id)
			assert_lte(range_of.x, range_of.y, weather.id)


func test_the_fallback_neither_sways_ships_nor_does_damage() -> void:
	for weather: Weather in _weathers:
		if weather.is_fallback:
			assert_eq(weather.sway_px, 0.0, weather.id)
			assert_eq(weather.damage_count, Vector2i.ZERO, weather.id)


func test_a_weather_that_damages_the_lighthouse_is_the_storm_with_its_look() -> void:
	for weather: Weather in _weathers:
		if weather.damage_count.y > 0:
			assert_gt(weather.sway_px, 0.0, weather.id)
			assert_not_null(weather.look, weather.id)
			if weather.look != null:
				assert_gt(weather.look.rain_amount, 0.0, "%s rains" % weather.id)
				assert_gt(weather.look.swell_scale, 1.0, "%s has a rougher sea" % weather.id)
				assert_gt(weather.look.lightning_energy, 0.0, "%s has lightning" % weather.id)


## For players sensitive to flashing light: one soft flash at a time, seconds apart.
func test_lightning_is_soft_and_seconds_apart() -> void:
	for weather: Weather in _weathers:
		if weather.look == null or weather.look.lightning_energy <= 0.0:
			continue
		var look: WeatherLook = weather.look
		assert_gte(look.lightning_interval_s.x, MIN_FLASH_GAP_S, weather.id)
		assert_lte(look.lightning_interval_s.x, look.lightning_interval_s.y, weather.id)
		assert_gte(look.lightning_rise_s, 0.1, "%s rises softly" % weather.id)
		assert_gte(look.lightning_fade_s, 0.5, "%s fades slowly" % weather.id)
		assert_lte(look.lightning_energy, 2.0, "%s stays gentle" % weather.id)
		assert_between(look.lightning_sky_amount, 0.0, 0.5, weather.id)
