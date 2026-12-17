# gdlint: disable=max-public-methods
extends GutTest
## Tests for the weather rule: which weather a night gets, and what it does to the beam.

const CLEAR: Weather = preload("res://tests/fixtures/weather_clear.tres")
const RAIN: Weather = preload("res://tests/fixtures/weather_rain.tres")
const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const NIGHT: NightSchedule = preload("res://tests/fixtures/night_hazards.tres")
const CAP_DAY: int = 25
## A day after the guaranteed one, when rain comes only by chance.
const CHANCE_DAY: int = 6
const RUN_SEEDS: int = 2000
## How far the share of rainy nights may stray from the chance over RUN_SEEDS games.
const CHANCE_TOLERANCE: float = 0.04
const EPSILON: float = 0.0001

var _shipped_balance: Balance
var _shipped_weathers: Array[Weather]
var _shipped_upgrades: Array[Upgrade]


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_weathers = GameState.weathers
	_shipped_upgrades = GameState.upgrades
	GameState.balance = BALANCE
	GameState.weathers = [CLEAR, RAIN]
	GameState.upgrades = []
	GameState.from_dict({})


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.weathers = _shipped_weathers
	GameState.upgrades = _shipped_upgrades
	GameState.selected_night = null
	GameState.selected_weather = null
	GameState.night_layout = null
	GameState.from_dict({})
	SaveManager.delete_save()


func _weathers() -> Array[Weather]:
	return [CLEAR, RAIN]


func _rainy_share(day: int) -> float:
	var rainy: int = 0
	for run_seed: int in RUN_SEEDS:
		if WeatherRules.pick(_weathers(), day, run_seed, CAP_DAY) == RAIN:
			rainy += 1
	return float(rainy) / RUN_SEEDS


func test_the_same_day_of_the_same_game_has_the_same_weather() -> void:
	for day: int in range(1, 30):
		var first: Weather = WeatherRules.pick(_weathers(), day, 4242, CAP_DAY)
		var again: Weather = WeatherRules.pick(_weathers(), day, 4242, CAP_DAY)
		assert_same(first, again, "day %d" % day)


func test_the_order_of_the_list_does_not_change_the_weather() -> void:
	var swapped: Array[Weather] = [RAIN, CLEAR]
	for run_seed: int in 200:
		var forward: Weather = WeatherRules.pick(_weathers(), CHANCE_DAY, run_seed, CAP_DAY)
		var backward: Weather = WeatherRules.pick(swapped, CHANCE_DAY, run_seed, CAP_DAY)
		assert_same(forward, backward, "seed %d" % run_seed)


func test_the_first_days_are_always_the_fallback() -> void:
	for day: int in range(1, RAIN.first_day):
		for run_seed: int in 300:
			assert_same(WeatherRules.pick(_weathers(), day, run_seed, CAP_DAY), CLEAR)


func test_rain_never_comes_before_its_first_day() -> void:
	var early: Array[Weather] = WeatherRules.unlocked(_weathers(), RAIN.first_day - 1, CAP_DAY)
	assert_false(RAIN in early)
	var from_then: Array[Weather] = WeatherRules.unlocked(_weathers(), RAIN.first_day, CAP_DAY)
	assert_true(RAIN in from_then)


func test_the_guaranteed_day_is_always_rain() -> void:
	for run_seed: int in 300:
		var picked: Weather = WeatherRules.pick(_weathers(), RAIN.guaranteed_day, run_seed, CAP_DAY)
		assert_same(picked, RAIN, "seed %d" % run_seed)


func test_a_weather_that_is_not_guaranteed_is_never_forced() -> void:
	var never_forced: Weather = RAIN.duplicate() as Weather
	never_forced.guaranteed_day = 0
	var weathers: Array[Weather] = [CLEAR, never_forced]
	var forced: int = 0
	for run_seed: int in 300:
		if WeatherRules.pick(weathers, never_forced.first_day, run_seed, CAP_DAY) == never_forced:
			forced += 1
	assert_lt(forced, 300)


func test_rain_comes_about_as_often_as_its_chance() -> void:
	assert_almost_eq(_rainy_share(CHANCE_DAY), RAIN.chance, CHANCE_TOLERANCE)


func test_a_chance_of_zero_never_brings_the_weather() -> void:
	var never: Weather = RAIN.duplicate() as Weather
	never.guaranteed_day = 0
	never.chance = 0.0
	var weathers: Array[Weather] = [CLEAR, never]
	for run_seed: int in 300:
		assert_same(WeatherRules.pick(weathers, CHANCE_DAY, run_seed, CAP_DAY), CLEAR)


func test_a_chance_of_one_always_brings_the_weather() -> void:
	var always: Weather = RAIN.duplicate() as Weather
	always.guaranteed_day = 0
	always.chance = 1.0
	var weathers: Array[Weather] = [CLEAR, always]
	for run_seed: int in 300:
		assert_same(WeatherRules.pick(weathers, CHANCE_DAY, run_seed, CAP_DAY), always)


func test_days_past_the_cap_use_the_cap_days_weathers() -> void:
	var late: Weather = RAIN.duplicate() as Weather
	late.guaranteed_day = 0
	late.first_day = CAP_DAY + 5
	var weathers: Array[Weather] = [CLEAR, late]
	assert_false(late in WeatherRules.unlocked(weathers, CAP_DAY + 20, CAP_DAY))
	for run_seed: int in 100:
		assert_same(WeatherRules.pick(weathers, CAP_DAY + 20, run_seed, CAP_DAY), CLEAR)


func test_days_past_the_cap_still_unlock_what_the_cap_day_has() -> void:
	var found: Array[Weather] = WeatherRules.unlocked(_weathers(), CAP_DAY * 3, CAP_DAY)
	assert_eq(found.size(), 2)


func test_the_weather_follows_the_game_seed() -> void:
	var seen: Dictionary = {}
	for run_seed: int in 100:
		seen[WeatherRules.pick(_weathers(), CHANCE_DAY, run_seed, CAP_DAY).id] = true
	assert_eq(seen.size(), 2, "both weathers come over many games")


func test_no_fallback_and_no_chance_gives_null_without_crashing() -> void:
	var only_rain: Array[Weather] = [RAIN]
	var never: Weather = RAIN.duplicate() as Weather
	never.guaranteed_day = 0
	never.chance = 0.0
	var no_fallback: Array[Weather] = [never]
	assert_null(WeatherRules.pick(no_fallback, CHANCE_DAY, 1, CAP_DAY))
	assert_not_null(WeatherRules.pick(only_rain, RAIN.guaranteed_day, 1, CAP_DAY))
	assert_push_warning_count(1)


func test_an_empty_list_gives_null() -> void:
	var none: Array[Weather] = []
	assert_null(WeatherRules.pick(none, 1, 1, CAP_DAY))
	assert_push_warning_count(1)


func test_apply_multiplies_the_beam_range() -> void:
	var rainy: Balance = WeatherRules.apply(BALANCE, RAIN)
	assert_almost_eq(rainy.beam_range_ratio, BALANCE.beam_range_ratio * 0.9, EPSILON)


func test_apply_leaves_the_base_balance_untouched() -> void:
	var before: float = BALANCE.beam_range_ratio
	var rainy: Balance = WeatherRules.apply(BALANCE, RAIN)
	assert_ne(rainy, BALANCE)
	assert_eq(BALANCE.beam_range_ratio, before)


func test_apply_changes_nothing_else() -> void:
	var rainy: Balance = WeatherRules.apply(BALANCE, RAIN)
	assert_eq(rainy.beam_angle_deg, BALANCE.beam_angle_deg)
	assert_eq(rainy.tank_size, BALANCE.tank_size)
	assert_eq(rainy.oil_use_per_s, BALANCE.oil_use_per_s)


func test_clear_leaves_the_beam_as_it_is() -> void:
	assert_eq(WeatherRules.apply(BALANCE, CLEAR).beam_range_ratio, BALANCE.beam_range_ratio)


func test_no_weather_leaves_the_beam_as_it_is() -> void:
	var same: Balance = WeatherRules.apply(BALANCE, null)
	assert_eq(same.beam_range_ratio, BALANCE.beam_range_ratio)


func test_rain_stacks_on_top_of_a_bought_range() -> void:
	var upgrade: Upgrade = Upgrade.new()
	upgrade.id = "flame"
	upgrade.stat = "beam_range_ratio"
	upgrade.max_level = 3
	upgrade.value_per_level = 0.1
	var upgrades: Array[Upgrade] = [upgrade]
	var bought: Balance = UpgradeRules.apply(BALANCE, upgrades, {"flame": 1})
	var rainy: Balance = WeatherRules.apply(bought, RAIN)
	assert_almost_eq(rainy.beam_range_ratio, bought.beam_range_ratio * 0.9, EPSILON)
	assert_lt(rainy.beam_range_ratio, bought.beam_range_ratio)


func test_rain_from_a_weaker_multiplier_stacks_twice() -> void:
	var drizzle: Weather = Weather.new()
	drizzle.beam_range_multiplier = 0.9
	var twice: Balance = WeatherRules.apply(WeatherRules.apply(BALANCE, RAIN), drizzle)
	assert_almost_eq(twice.beam_range_ratio, BALANCE.beam_range_ratio * 0.81, EPSILON)


# --- In GameState ---


func test_tonights_weather_is_the_rules_pick_for_the_day_and_seed() -> void:
	GameState.run_seed = 77
	for day: int in range(1, 15):
		GameState.day = day
		var expected: Weather = WeatherRules.pick(_weathers(), day, 77, CAP_DAY)
		assert_same(GameState.tonight_weather(), expected, "day %d" % day)


func test_the_night_balance_has_the_selected_weather_on_top_of_the_upgrades() -> void:
	var upgrade: Upgrade = Upgrade.new()
	upgrade.id = "flame"
	upgrade.stat = "beam_range_ratio"
	upgrade.max_level = 3
	upgrade.value_per_level = 0.1
	GameState.upgrades = [upgrade]
	GameState.upgrade_levels = {"flame": 2}
	GameState.selected_weather = RAIN
	var expected: float = GameState.upgraded_balance().beam_range_ratio * 0.9
	assert_almost_eq(GameState.night_balance().beam_range_ratio, expected, EPSILON)


func test_the_night_balance_without_weather_is_the_upgraded_balance() -> void:
	GameState.selected_weather = null
	assert_eq(GameState.night_balance().beam_range_ratio, BALANCE.beam_range_ratio)


func test_a_night_that_begins_without_weather_picks_tonights() -> void:
	GameState.day = RAIN.guaranteed_day
	GameState.begin_night(NIGHT)
	assert_same(GameState.selected_weather, RAIN)


func test_a_night_that_begins_with_a_weather_keeps_it() -> void:
	GameState.day = 1
	GameState.selected_weather = RAIN
	GameState.begin_night(NIGHT)
	assert_same(GameState.selected_weather, RAIN)


func test_a_rainy_night_places_its_islands_within_the_rain_range() -> void:
	GameState.selected_weather = RAIN
	var rainy: Balance = WeatherRules.apply(BALANCE, RAIN)
	var routes: Array[HazardGenerator.SampledRoute] = HazardGenerator.sample_routes(NIGHT, rainy)
	for i: int in 10:
		GameState.night_layout = null
		GameState.begin_night(NIGHT)
		var obstacles: Array[RockData] = GameState.night_layout.obstacles()
		for route: HazardGenerator.SampledRoute in routes:
			for point: Vector2 in route.points:
				var near: RockData = NightRules.find_near_rock(
					point, obstacles, route.type.length_px, BALANCE
				)
				if near != null:
					assert_lte(point.distance_to(route.lamp), route.beam_range_px, "night %d" % i)


func test_the_weather_is_forgotten_when_the_night_ends() -> void:
	GameState.selected_weather = RAIN
	GameState.finish_night(NightResult.new())
	assert_null(GameState.selected_weather)


func test_the_weather_is_not_saved_and_loading_forgets_it() -> void:
	GameState.selected_weather = RAIN
	assert_false(GameState.to_dict().has("selected_weather"))
	GameState.from_dict({})
	assert_null(GameState.selected_weather)
