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
const FERRY: ShipType = preload("res://data/ships/ferry.tres")
const SMUGGLER: ShipType = preload("res://data/ships/smuggler.tres")
const GHOST_SHIP: ShipType = preload("res://data/ships/ghost_ship.tres")
const CLEAR_WEATHER: Weather = preload("res://data/weather/clear.tres")
const RAIN_WEATHER: Weather = preload("res://data/weather/rain.tres")
const FOG_WEATHER: Weather = preload("res://data/weather/fog.tres")
const STORM_WEATHER: Weather = preload("res://data/weather/storm.tres")
const WIDER_LENS: Upgrade = preload("res://data/upgrades/wider_lens.tres")
const BRIGHTER_FLAME: Upgrade = preload("res://data/upgrades/brighter_flame.tres")
const SMOOTH_GEARS: Upgrade = preload("res://data/upgrades/smooth_gears.tres")
const LARGER_TANK: Upgrade = preload("res://data/upgrades/larger_oil_tank.tres")
const EFFICIENT_WICK: Upgrade = preload("res://data/upgrades/efficient_wick.tres")
const FOG_HORN: Upgrade = preload("res://data/upgrades/fog_horn.tres")
const ROWBOAT: Upgrade = preload("res://data/upgrades/rowboat.tres")
const STORM_SHUTTERS: Upgrade = preload("res://data/upgrades/storm_shutters.tres")
const BOTTLE: GameEvent = preload("res://data/events/bottle.tres")
const SEAGULL: GameEvent = preload("res://data/events/seagull.tres")
const LOST_ROWBOAT: GameEvent = preload("res://data/events/lost_rowboat.tres")
const SUPPLY_SALE: GameEvent = preload("res://data/events/supply_sale.tres")
const SHOOTING_STAR: GameEvent = preload("res://data/events/shooting_star.tres")
const STRAY_CAT: GameEvent = preload("res://data/events/stray_cat.tres")
const LENS_REPAIR: RepairPart = preload("res://data/repairs/lens.tres")
const GEARS_REPAIR: RepairPart = preload("res://data/repairs/gears.tres")
const BARE_ROCK: IslandStage = preload("res://data/island/bare_rock.tres")
const KEEPERS_HOME: IslandStage = preload("res://data/island/keepers_home.tres")
const HARBOUR_LIGHT: IslandStage = preload("res://data/island/harbour_light.tres")
const ALL_UPGRADES: Array[Upgrade] = [
	WIDER_LENS,
	BRIGHTER_FLAME,
	SMOOTH_GEARS,
	LARGER_TANK,
	EFFICIENT_WICK,
	FOG_HORN,
	ROWBOAT,
	STORM_SHUTTERS
]
const EPSILON: float = 0.0001


## Fails with the spec's own words, so the report says which rule changed.
func _assert_spec(actual: float, spec: float, rule: String) -> void:
	assert_almost_eq(actual, spec, EPSILON, "SPEC: %s" % rule)


func test_night_shift_matches_spec() -> void:
	_assert_spec(SHIPPED.night_duration_s, 90.0, "Night shift (90 seconds)")
	_assert_spec(SHIPPED.first_ship_delay_s, 5.0, "first ship after 5 s")
	_assert_spec(SHIPPED.night_mirror_chance, 0.5, "mirror chance 50%")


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
	_assert_spec(SHIPPED.difficulty_cap_day, 25.0, "Difficulty curve (capped at day 25)")
	_assert_spec(SHIPPED.oil_ration_per_day, 50.0, "Oil: the supply boat brings 50 units a day")


func test_ship_types_match_spec_table() -> void:
	_assert_spec(FISHING_BOAT.reward, 8.0, "Ship types: fishing boat reward 8")
	_assert_spec(FISHING_BOAT.first_day, 1.0, "Ship types: fishing boat from day 1")
	_assert_spec(FISHING_BOAT.danger_rate_multiplier, 0.7, "Ship types: fishing boat, 30% slower")
	_assert_spec(CARGO_SHIP.reward, 20.0, "Ship types: cargo ship reward 20")
	_assert_spec(CARGO_SHIP.first_day, 4.0, "Ship types: cargo ship from day 4")
	_assert_spec(CARGO_SHIP.danger_rate_multiplier, 1.0, "Ship types: cargo ship, base rate")
	_assert_spec(FERRY.reward, 15.0, "Ship types: ferry reward 15")
	_assert_spec(FERRY.first_day, 11.0, "Ship types: ferry from day 11")
	_assert_spec(SMUGGLER.reward, 25.0, "Ship types: smuggler 25 if dark")
	_assert_spec(SMUGGLER.lit_reward, -10.0, "Ship types: smuggler -10 if lit")
	_assert_spec(SMUGGLER.first_day, 14.0, "Ship types: smuggler from day 14")
	assert_true(SMUGGLER.flees_when_lit, "SPEC: Ship types: lighting scares the smuggler off")
	_assert_spec(GHOST_SHIP.first_day, 21.0, "Ship types: ghost ship from day 21")
	_assert_spec(GHOST_SHIP.reward, 0.0, "Ship types: ghost ship is a decoration, no coins")
	assert_true(GHOST_SHIP.is_visitor, "SPEC: Ship types: the ghost ship is a rare decoration")
	assert_true(GHOST_SHIP.hidden_in_dark, "SPEC: Ship types: ghost ship visible only in the beam")


## Slow, medium and fast, and small, medium and large, as the ship table orders them.
func test_ship_speeds_and_sizes_follow_the_spec_table() -> void:
	var slow: float = maxf(FISHING_BOAT.speed, CARGO_SHIP.speed)
	assert_gt(FERRY.speed, slow, "SPEC: Ship types: ferry is faster than the slow ships")
	assert_almost_eq(GHOST_SHIP.speed, FERRY.speed, EPSILON, "SPEC: ghost ship medium speed")
	assert_gt(SMUGGLER.speed, FERRY.speed, "SPEC: Ship types: smuggler is fast")
	assert_eq(FERRY.size, ShipType.Size.MEDIUM, "SPEC: Ship types: ferry is medium")
	assert_eq(SMUGGLER.size, ShipType.Size.SMALL, "SPEC: Ship types: smuggler is small")
	assert_eq(GHOST_SHIP.size, ShipType.Size.MEDIUM, "SPEC: Ship types: ghost ship is medium")
	for type: ShipType in [FERRY, GHOST_SHIP]:
		assert_between(type.length_px, FISHING_BOAT.length_px, CARGO_SHIP.length_px, type.id)


## The costs an upgrade lists, as floats for the spec check.
func _costs(upgrade: Upgrade) -> Array[float]:
	var costs: Array[float] = []
	for cost: int in upgrade.coin_costs:
		costs.append(float(cost))
	return costs


func test_upgrades_match_spec_table() -> void:
	_assert_spec(WIDER_LENS.max_level, 3.0, "Upgrades: wider lens has 3 levels")
	_assert_spec(WIDER_LENS.value_per_level, 7.0, "Upgrades: wider lens, cone +7 deg")
	assert_eq(_costs(WIDER_LENS), [60.0, 150.0, 340.0] as Array[float], "SPEC: wider lens costs")
	_assert_spec(BRIGHTER_FLAME.max_level, 3.0, "Upgrades: brighter flame has 3 levels")
	_assert_spec(BRIGHTER_FLAME.value_per_level, 0.1, "Upgrades: brighter flame, range +10%")
	assert_eq(_costs(BRIGHTER_FLAME), [60.0, 150.0, 340.0] as Array[float], "SPEC: flame costs")
	_assert_spec(SMOOTH_GEARS.max_level, 2.0, "Upgrades: smooth gears has 2 levels")
	_assert_spec(SMOOTH_GEARS.value_per_level, 45.0, "Upgrades: smooth gears, rotation +45 deg/s")
	assert_eq(_costs(SMOOTH_GEARS), [90.0, 225.0] as Array[float], "SPEC: smooth gears costs")
	_assert_spec(LARGER_TANK.max_level, 3.0, "Upgrades: larger oil tank has 3 levels")
	_assert_spec(LARGER_TANK.value_per_level, 15.0, "Upgrades: larger oil tank, tank +15 units")
	assert_eq(_costs(LARGER_TANK), [75.0, 190.0, 375.0] as Array[float], "SPEC: tank costs")
	_assert_spec(EFFICIENT_WICK.max_level, 2.0, "Upgrades: efficient wick has 2 levels")
	_assert_spec(EFFICIENT_WICK.value_per_level, -0.2, "Upgrades: efficient wick, oil use -20%")
	assert_eq(_costs(EFFICIENT_WICK), [115.0, 300.0] as Array[float], "SPEC: wick costs")
	_assert_spec(FOG_HORN.max_level, 1.0, "Upgrades: fog horn has 1 level")
	_assert_spec(FOG_HORN.value_per_level, 1.0, "Upgrades: fog horn, once per night")
	assert_eq(_costs(FOG_HORN), [265.0] as Array[float], "SPEC: fog horn costs 265")
	_assert_spec(ROWBOAT.max_level, 1.0, "Upgrades: rowboat has 1 level")
	_assert_spec(ROWBOAT.value_per_level, 0.5, "Upgrades: rowboat, rescued crews give half")
	assert_eq(_costs(ROWBOAT), [225.0] as Array[float], "SPEC: rowboat costs 225")
	assert_eq(ROWBOAT.driftwood_costs, [10] as Array[int], "SPEC: rowboat costs 10 driftwood")
	_assert_spec(STORM_SHUTTERS.max_level, 1.0, "Upgrades: storm shutters has 1 level")
	_assert_spec(STORM_SHUTTERS.value_per_level, 0.5, "Upgrades: storm shutters halve damage")
	assert_eq(_costs(STORM_SHUTTERS), [190.0] as Array[float], "SPEC: storm shutters cost 190")
	assert_eq(
		STORM_SHUTTERS.driftwood_costs, [15] as Array[int], "SPEC: shutters cost 15 driftwood"
	)


func test_the_full_upgrade_set_costs_what_the_spec_says() -> void:
	var coins: int = 0
	var wood: int = 0
	var levels: int = 0
	for u: Upgrade in ALL_UPGRADES:
		levels += u.max_level
		for cost: int in u.coin_costs:
			coins += cost
		for cost: int in u.driftwood_costs:
			wood += cost
	assert_eq(ALL_UPGRADES.size(), 8, "SPEC: 8 upgrades")
	assert_eq(levels, 16, "SPEC: 16 levels")
	assert_eq(coins, 3150, "SPEC: the full upgrade set costs 3,150 coins")
	assert_eq(wood, 25, "SPEC: rowboat 10 + storm shutters 15 driftwood")


func test_upgrades_change_the_stats_the_spec_names() -> void:
	assert_eq(WIDER_LENS.stat, "beam_angle_deg", "SPEC: wider lens changes the cone angle")
	assert_eq(BRIGHTER_FLAME.stat, "beam_range_ratio", "SPEC: brighter flame changes the range")
	assert_eq(SMOOTH_GEARS.stat, "beam_rotation_deg_s", "SPEC: smooth gears changes rotation")
	assert_eq(LARGER_TANK.stat, "tank_size", "SPEC: larger oil tank changes the tank size")
	assert_eq(EFFICIENT_WICK.stat, "oil_use_per_s", "SPEC: efficient wick changes oil use")
	assert_eq(FOG_HORN.stat, "fog_horn_charges", "SPEC: fog horn, once per night")
	assert_eq(ROWBOAT.stat, "wreck_reward_ratio", "SPEC: rowboat pays for rescued crews")
	assert_eq(STORM_SHUTTERS.stat, "storm_damage_block_chance", "SPEC: shutters stop storm damage")


func test_fully_upgraded_beam_matches_spec_max() -> void:
	var levels: Dictionary = {}
	for u: Upgrade in ALL_UPGRADES:
		levels[u.id] = u.max_level
	var maxed: Balance = UpgradeRules.apply(SHIPPED, ALL_UPGRADES, levels)
	_assert_spec(maxed.beam_angle_deg, 51.0, "Beam: max cone angle 51 deg (30 + 3 x 7)")
	_assert_spec(maxed.beam_range_ratio, 0.9, "Beam: max range 90% of screen height")
	_assert_spec(maxed.beam_rotation_deg_s, 270.0, "Beam: max rotation 270 deg/s")
	_assert_spec(maxed.oil_use_per_s, 0.6, "Beam: max oil use while lit 0.6 units/s")
	_assert_spec(maxed.tank_size, 120.0, "Beam: max tank size 120 units")
	_assert_spec(maxed.fog_horn_charges, 1.0, "Upgrades: fog horn, once per night")
	_assert_spec(maxed.wreck_reward_ratio, 0.5, "Upgrades: rescued crews give half reward")
	_assert_spec(maxed.storm_damage_block_chance, 0.5, "Upgrades: shutters halve storm damage")


func test_nothing_bought_leaves_the_upgrade_only_stats_at_zero() -> void:
	_assert_spec(SHIPPED.fog_horn_charges, 0.0, "Upgrades: no fog horn before it is bought")
	_assert_spec(SHIPPED.wreck_reward_ratio, 0.0, "Upgrades: no rowboat before it is bought")
	_assert_spec(SHIPPED.storm_damage_block_chance, 0.0, "Upgrades: no shutters before bought")


func test_fog_horn_matches_spec() -> void:
	_assert_spec(SHIPPED.fog_horn_duration_s, 5.0, "Upgrades: fog horn slows all ships 5 s")
	_assert_spec(SHIPPED.fog_horn_speed_ratio, 0.5, "Fog horn: ships sail at 50% speed")
	_assert_spec(SHIPPED.fog_horn_danger_ratio, 0.5, "Fog horn: danger rises at 50%")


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
	_assert_spec(FOG_WEATHER.beam_range_multiplier, 0.7, "Weather: fog, beam range -30%")
	_assert_spec(FOG_WEATHER.chance, 0.15, "Weather: fog 15% of nights after unlock")
	_assert_spec(FOG_WEATHER.first_day, 11.0, "Difficulty curve: fog is new on days 11-20")
	_assert_spec(FOG_WEATHER.guaranteed_day, 12.0, "Weather: day 12 is always foggy")
	assert_true(FOG_WEATHER.hides_hazards, "SPEC: in fog, rocks are hidden until lit")
	assert_false(FOG_WEATHER.is_fallback, "SPEC: fog is not the normal night")
	assert_false(RAIN_WEATHER.hides_hazards, "SPEC: only fog hides the rocks")


func test_storm_matches_spec_table() -> void:
	_assert_spec(STORM_WEATHER.chance, 0.1, "Weather: storm 10% of nights after unlock")
	_assert_spec(STORM_WEATHER.first_day, 21.0, "Difficulty curve: storm is new on days 21+")
	_assert_spec(STORM_WEATHER.guaranteed_day, 22.0, "Weather: day 22 is always stormy")
	_assert_spec(STORM_WEATHER.sway_px, 40.0, "Weather: storm sways ships off route (±40 px)")
	assert_eq(STORM_WEATHER.damage_count, Vector2i(1, 2), "SPEC: storm, 1-2 repairs next day")
	assert_eq(STORM_WEATHER.driftwood_found, Vector2i(8, 12), "SPEC: 8-12 driftwood after a storm")
	_assert_spec(STORM_WEATHER.beam_range_multiplier, 1.0, "Weather: storm keeps the beam range")
	assert_false(STORM_WEATHER.hides_hazards, "SPEC: only fog hides the rocks")
	assert_false(STORM_WEATHER.is_fallback, "SPEC: storm is not the normal night")
	var total: float = RAIN_WEATHER.chance + FOG_WEATHER.chance + STORM_WEATHER.chance
	_assert_spec(1.0 - total, CLEAR_WEATHER.chance, "Weather: clear takes the other 50%")


func test_rain_stacks_with_the_fully_upgraded_beam_as_the_spec_numbers_say() -> void:
	var all: Array[Upgrade] = [WIDER_LENS, BRIGHTER_FLAME, SMOOTH_GEARS]
	var levels: Dictionary = {}
	for u: Upgrade in all:
		levels[u.id] = u.max_level
	var maxed: Balance = UpgradeRules.apply(SHIPPED, all, levels)
	var rainy: Balance = WeatherRules.apply(maxed, RAIN_WEATHER)
	_assert_spec(rainy.beam_range_ratio, 0.81, "Beam: max range 90%, in rain -10% of that")


func test_repairs_match_spec() -> void:
	assert_eq(LENS_REPAIR.stat, "beam_range_ratio", "SPEC: a damaged lens shortens the beam")
	_assert_spec(LENS_REPAIR.penalty_ratio, 0.15, "Repairs: damaged lens, beam -15%")
	assert_eq(GEARS_REPAIR.stat, "beam_rotation_deg_s", "SPEC: damaged gears slow the turning")
	_assert_spec(GEARS_REPAIR.penalty_ratio, 0.15, "Repairs: damaged gears, turning -15%")
	for part: RepairPart in [LENS_REPAIR, GEARS_REPAIR]:
		_assert_spec(part.coin_cost, 30.0, "Repairs: %s costs 30 coins" % part.id)
		_assert_spec(part.driftwood_cost, 4.0, "Repairs: %s costs 4 driftwood" % part.id)
	_assert_spec(SHIPPED.driftwood_per_wreck, 3.0, "Resources: 3 driftwood per wreck")


func test_ghost_ship_visits_match_spec() -> void:
	assert_not_null(FOG_WEATHER.visitor, "SPEC: Ship types: the ghost ship comes on foggy nights")
	assert_eq(FOG_WEATHER.visitor.ship_type, GHOST_SHIP, "SPEC: fog's visitor is the ghost ship")
	_assert_spec(FOG_WEATHER.visitor_chance, 0.1, "Ship types: ghost ship 1 in 10 foggy nights")
	_assert_spec(FOG_WEATHER.visitor_first_day, 21.0, "Ship types: ghost ship from day 21")
	for weather: Weather in [CLEAR_WEATHER, RAIN_WEATHER, STORM_WEATHER]:
		assert_null(weather.visitor, "SPEC: the ghost ship comes only in fog, not %s" % weather.id)
	_assert_spec(GHOST_SHIP.danger_rate_multiplier, 0.0, "Ship types: ghost ship never in danger")
	_assert_spec(
		SHIPPED.visitor_sighted_after_lit_s, 1.0, "Ship types: ghost ship seen after 1 s in beam"
	)
	assert_eq(
		GHOST_SHIP.sighting_decoration,
		"ghost_lantern",
		"SPEC: seeing the ghost ship leaves a ghost lantern on the island"
	)


func test_events_match_spec() -> void:
	_assert_spec(SHIPPED.event_first_day, 3.0, "Events: from day 3")
	_assert_spec(SHIPPED.event_chance_per_day, 0.3, "Events: 30% chance a day")
	_assert_spec(BOTTLE.coins, 20.0, "Events: message in a bottle, +20 coins")
	_assert_spec(SEAGULL.coins, 5.0, "Events: seagull, +5 coins")
	assert_eq(SEAGULL.decoration_id, "shell", "SPEC: the seagull brings a shell decoration")
	_assert_spec(SUPPLY_SALE.sale_ratio, 0.2, "Events: supply boat sale, 20% off one item")
	assert_true(SHOOTING_STAR.fill_tank, "SPEC: a shooting star fills the tank")
	assert_true(STRAY_CAT.unlocks_pet and STRAY_CAT.once, "SPEC: the stray cat comes once")
	_assert_spec(STRAY_CAT.guaranteed_by_day, 10.0, "Events: the cat comes by day 10")
	var rowboat: ShipType = LOST_ROWBOAT.night_spawn.ship_type
	_assert_spec(rowboat.driftwood_reward, 5.0, "Events: guiding the lost rowboat, 5 driftwood")
	_assert_spec(rowboat.reward, 0.0, "Events: the lost rowboat pays no coins")


func test_island_stages_match_spec() -> void:
	_assert_spec(BARE_ROCK.ships_saved_needed, 0.0, "Island stages: Bare rock (0)")
	_assert_spec(KEEPERS_HOME.ships_saved_needed, 50.0, "Island stages: Keeper's home (50)")
	_assert_spec(HARBOUR_LIGHT.ships_saved_needed, 150.0, "Island stages: Harbour light (150)")
	assert_eq(
		ContentLoader.load_all("res://data/island").size(), 3, "SPEC: the island has three stages"
	)
