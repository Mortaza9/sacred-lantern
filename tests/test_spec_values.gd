extends GutTest
## Checks that the shipped numbers in data/ are the numbers docs/SPEC.md states.
##
## Logic tests read frozen copies in tests/fixtures/, so tuning data/ fails here instead,
## once for each changed number. A failure after a deliberate tune means SPEC.md is out of
## date: agree the new number with the user, then update SPEC.md and this test together,
## or put the old value back.

const SHIPPED: Balance = preload("res://data/balance.tres")
const FISHING_BOAT: ShipType = preload("res://data/ships/fishing_boat.tres")
const CARGO_SHIP: ShipType = preload("res://data/ships/cargo_ship.tres")
const CLEAR_WEATHER: Weather = preload("res://data/weather/clear.tres")
const RAIN_WEATHER: Weather = preload("res://data/weather/rain.tres")
const WIDER_LENS: Upgrade = preload("res://data/upgrades/wider_lens.tres")
const BRIGHTER_FLAME: Upgrade = preload("res://data/upgrades/brighter_flame.tres")
const SMOOTH_GEARS: Upgrade = preload("res://data/upgrades/smooth_gears.tres")
const EPSILON: float = 0.0001


## Fails with the spec's own words, so the report says which rule changed.
func _assert_spec(actual: float, spec: float, rule: String) -> void:
	assert_almost_eq(actual, spec, EPSILON, "SPEC: %s" % rule)


func test_night_shift_matches_spec() -> void:
	_assert_spec(SHIPPED.night_duration_s, 90.0, "Night shift (90 seconds)")
	_assert_spec(SHIPPED.first_ship_delay_s, 5.0, "first ship after 5 s")


func test_lighthouse_sits_where_spec_says() -> void:
	var base: Vector2 = NightRules.base_size()
	var lamp: Vector2 = NightRules.lighthouse_position(SHIPPED, base)
	var row: float = NightCamera.fit(base, base, SHIPPED).plane_to_screen(lamp).y / base.y
	# "About" 65%: the perspective camera puts the lamp a little off the exact share.
	assert_almost_eq(row, 0.65, 0.02, "SPEC: the lighthouse is about 65% of the way down")


func test_beam_matches_spec() -> void:
	_assert_spec(SHIPPED.beam_angle_deg, 30.0, "Beam: cone angle starts at 30 deg")
	_assert_spec(SHIPPED.beam_range_ratio, 0.6, "Beam: range starts at 60% of screen height")
	_assert_spec(SHIPPED.beam_rotation_deg_s, 180.0, "Beam: rotation starts at 180 deg/s")
	_assert_spec(SHIPPED.oil_use_per_s, 1.0, "Beam: oil use while lit starts at 1 unit/s")
	_assert_spec(SHIPPED.tank_size, 75.0, "Beam: tank size starts at 75 units")


func test_danger_matches_spec() -> void:
	_assert_spec(SHIPPED.danger_rise_per_s, 25.0, "Danger: +25/s near a rock, outside the beam")
	_assert_spec(SHIPPED.danger_fall_per_s, 40.0, "Danger: -40/s inside the beam")
	_assert_spec(SHIPPED.danger_radius_ship_lengths, 1.5, "Danger: within 1.5 ship-lengths")
	_assert_spec(SHIPPED.danger_wobble_threshold, 50.0, "Danger: the ring wobbles above 50")
	_assert_spec(SHIPPED.safe_bonus_threshold, 50.0, "Danger: bonus if danger never passed 50")
	_assert_spec(SHIPPED.safe_bonus_ratio, 0.2, "Danger: +20% bonus on a safe exit")


func test_oil_and_economy_match_spec() -> void:
	_assert_spec(SHIPPED.oil_low_ratio, 0.1, "Oil: the gauge warns at 10% of the tank")
	_assert_spec(SHIPPED.oil_price_per_10_units, 10.0, "Oil: bought at 10 coins per 10 units")
	_assert_spec(SHIPPED.lens_damage_range_penalty, 0.15, "Repairs: damaged lens, beam -15%")
	_assert_spec(SHIPPED.difficulty_cap_day, 25.0, "Difficulty curve (capped at day 25)")
	_assert_spec(SHIPPED.oil_ration_per_day, 50.0, "Oil: the supply boat brings 50 units a day")


func test_ship_types_match_spec_table() -> void:
	_assert_spec(FISHING_BOAT.reward, 8.0, "Ship types: fishing boat reward 8")
	_assert_spec(FISHING_BOAT.first_day, 1.0, "Ship types: fishing boat from day 1")
	_assert_spec(FISHING_BOAT.danger_rate_multiplier, 0.7, "Ship types: fishing boat, 30% slower")
	_assert_spec(CARGO_SHIP.reward, 20.0, "Ship types: cargo ship reward 20")
	_assert_spec(CARGO_SHIP.first_day, 4.0, "Ship types: cargo ship from day 4")
	_assert_spec(CARGO_SHIP.danger_rate_multiplier, 1.0, "Ship types: cargo ship, base rate")


## The costs an upgrade lists, as floats for the spec check.
func _costs(upgrade: Upgrade) -> Array[float]:
	var costs: Array[float] = []
	for cost: int in upgrade.coin_costs:
		costs.append(float(cost))
	return costs


func test_upgrades_match_spec_table() -> void:
	_assert_spec(WIDER_LENS.max_level, 3.0, "Upgrades: wider lens has 3 levels")
	_assert_spec(WIDER_LENS.value_per_level, 7.0, "Upgrades: wider lens, cone +7 deg")
	assert_eq(_costs(WIDER_LENS), [80.0, 200.0, 450.0] as Array[float], "SPEC: wider lens costs")
	_assert_spec(BRIGHTER_FLAME.max_level, 3.0, "Upgrades: brighter flame has 3 levels")
	_assert_spec(BRIGHTER_FLAME.value_per_level, 0.1, "Upgrades: brighter flame, range +10%")
	assert_eq(_costs(BRIGHTER_FLAME), [80.0, 200.0, 450.0] as Array[float], "SPEC: flame costs")
	_assert_spec(SMOOTH_GEARS.max_level, 2.0, "Upgrades: smooth gears has 2 levels")
	_assert_spec(SMOOTH_GEARS.value_per_level, 45.0, "Upgrades: smooth gears, rotation +45 deg/s")
	assert_eq(_costs(SMOOTH_GEARS), [120.0, 300.0] as Array[float], "SPEC: smooth gears costs")


func test_upgrades_change_the_stats_the_spec_names() -> void:
	assert_eq(WIDER_LENS.stat, "beam_angle_deg", "SPEC: wider lens changes the cone angle")
	assert_eq(BRIGHTER_FLAME.stat, "beam_range_ratio", "SPEC: brighter flame changes the range")
	assert_eq(SMOOTH_GEARS.stat, "beam_rotation_deg_s", "SPEC: smooth gears changes rotation")


func test_fully_upgraded_beam_matches_spec_max() -> void:
	var all: Array[Upgrade] = [WIDER_LENS, BRIGHTER_FLAME, SMOOTH_GEARS]
	var levels: Dictionary = {}
	for u: Upgrade in all:
		levels[u.id] = u.max_level
	var maxed: Balance = UpgradeRules.apply(SHIPPED, all, levels)
	_assert_spec(maxed.beam_angle_deg, 51.0, "Beam: max cone angle 51 deg (30 + 3 x 7)")
	_assert_spec(maxed.beam_range_ratio, 0.9, "Beam: max range 90% of screen height")
	_assert_spec(maxed.beam_rotation_deg_s, 270.0, "Beam: max rotation 270 deg/s")


func test_weather_matches_spec_table() -> void:
	_assert_spec(RAIN_WEATHER.beam_range_multiplier, 0.9, "Weather: rain, beam range -10%")
	_assert_spec(RAIN_WEATHER.chance, 0.25, "Weather: rain 25% of nights after unlock")
	_assert_spec(RAIN_WEATHER.first_day, 4.0, "Difficulty curve: rain is new on days 4-10")
	_assert_spec(RAIN_WEATHER.guaranteed_day, 4.0, "Weather: day 4 is always rainy")
	_assert_spec(CLEAR_WEATHER.chance, 0.5, "Weather: clear 50% of nights")
	_assert_spec(CLEAR_WEATHER.beam_range_multiplier, 1.0, "Weather: clear is normal")
	_assert_spec(CLEAR_WEATHER.first_day, 1.0, "Difficulty curve: clear from days 1-3")
	assert_true(CLEAR_WEATHER.is_fallback, "SPEC: clear is the normal night")
	assert_false(RAIN_WEATHER.is_fallback, "SPEC: rain is not the normal night")


func test_rain_stacks_with_the_fully_upgraded_beam_as_the_spec_numbers_say() -> void:
	var all: Array[Upgrade] = [WIDER_LENS, BRIGHTER_FLAME, SMOOTH_GEARS]
	var levels: Dictionary = {}
	for u: Upgrade in all:
		levels[u.id] = u.max_level
	var maxed: Balance = UpgradeRules.apply(SHIPPED, all, levels)
	var rainy: Balance = WeatherRules.apply(maxed, RAIN_WEATHER)
	_assert_spec(rainy.beam_range_ratio, 0.81, "Beam: max range 90%, in rain -10% of that")
