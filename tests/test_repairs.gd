extends GutTest
## Tests for RepairRules and the dawn driftwood: what a damaged part does to the tuning, which
## parts a storm damages, and the driftwood washed up by dawn.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const LENS: RepairPart = preload("res://tests/fixtures/repair_lens.tres")
const GEARS: RepairPart = preload("res://tests/fixtures/repair_gears.tres")
const STORM: Weather = preload("res://tests/fixtures/weather_storm.tres")
const CLEAR: Weather = preload("res://tests/fixtures/weather_clear.tres")
const RAIN: Weather = preload("res://tests/fixtures/weather_rain.tres")
const EPSILON: float = 0.0001
const MANY_SEEDS: int = 400

var _parts: Array[RepairPart] = [LENS, GEARS]


func test_a_damaged_lens_shortens_the_beam_by_its_penalty() -> void:
	var damaged: Balance = RepairRules.apply(BALANCE, _parts, ["lens"] as Array[String])
	var expected: float = BALANCE.beam_range_ratio * (1.0 - LENS.penalty_ratio)
	assert_almost_eq(damaged.beam_range_ratio, expected, EPSILON)
	assert_almost_eq(damaged.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s, EPSILON)


func test_damaged_gears_slow_the_turning_by_their_penalty() -> void:
	var damaged: Balance = RepairRules.apply(BALANCE, _parts, ["gears"] as Array[String])
	var expected: float = BALANCE.beam_rotation_deg_s * (1.0 - GEARS.penalty_ratio)
	assert_almost_eq(damaged.beam_rotation_deg_s, expected, EPSILON)
	assert_almost_eq(damaged.beam_range_ratio, BALANCE.beam_range_ratio, EPSILON)


func test_both_parts_damaged_weaken_both_stats() -> void:
	var both: Array[String] = ["lens", "gears"]
	var damaged: Balance = RepairRules.apply(BALANCE, _parts, both)
	assert_almost_eq(damaged.beam_range_ratio, BALANCE.beam_range_ratio * 0.85, EPSILON)
	assert_almost_eq(damaged.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s * 0.85, EPSILON)


func test_apply_leaves_the_base_balance_alone() -> void:
	var before: float = BALANCE.beam_range_ratio
	var damaged: Balance = RepairRules.apply(BALANCE, _parts, ["lens"] as Array[String])
	assert_ne(damaged, BALANCE)
	assert_almost_eq(BALANCE.beam_range_ratio, before, EPSILON)


func test_a_repaired_part_restores_the_stat() -> void:
	var fixed: Balance = RepairRules.apply(BALANCE, _parts, [] as Array[String])
	assert_almost_eq(fixed.beam_range_ratio, BALANCE.beam_range_ratio, EPSILON)
	assert_almost_eq(fixed.beam_rotation_deg_s, BALANCE.beam_rotation_deg_s, EPSILON)


func test_unknown_ids_change_nothing() -> void:
	var damaged: Balance = RepairRules.apply(BALANCE, _parts, ["sails"] as Array[String])
	assert_almost_eq(damaged.beam_range_ratio, BALANCE.beam_range_ratio, EPSILON)


func test_storm_damage_count_is_within_the_weathers_range() -> void:
	var counts: Dictionary = {}
	for s: int in MANY_SEEDS:
		var hit: Array[String] = RepairRules.storm_damage(_parts, STORM, 0.0, s)
		assert_between(hit.size(), STORM.damage_count.x, STORM.damage_count.y, "seed %d" % s)
		counts[hit.size()] = true
	assert_true(counts.has(1) and counts.has(2), "both counts come up over many seeds")


func test_storm_damage_never_picks_a_part_twice() -> void:
	for s: int in MANY_SEEDS:
		var hit: Array[String] = RepairRules.storm_damage(_parts, STORM, 0.0, s)
		if hit.size() == 2:
			assert_ne(hit[0], hit[1], "seed %d" % s)


func test_storm_damage_reaches_every_part() -> void:
	var seen: Dictionary = {}
	for s: int in MANY_SEEDS:
		for part_id: String in RepairRules.storm_damage(_parts, STORM, 0.0, s):
			seen[part_id] = true
	assert_true(seen.has("lens") and seen.has("gears"))


func test_calm_weather_never_damages() -> void:
	for w: Weather in [CLEAR, RAIN, null]:
		for s: int in 50:
			assert_eq(RepairRules.storm_damage(_parts, w, 0.0, s).size(), 0)


func test_a_block_chance_of_one_stops_every_damage() -> void:
	for s: int in MANY_SEEDS:
		assert_eq(RepairRules.storm_damage(_parts, STORM, 1.0, s).size(), 0, "seed %d" % s)


## Half of each hit is stopped, so about half the parts hit with no shutters come through.
func test_a_block_chance_of_half_stops_about_half_the_damage() -> void:
	var unblocked: int = 0
	var blocked: int = 0
	for s: int in MANY_SEEDS:
		unblocked += RepairRules.storm_damage(_parts, STORM, 0.0, s).size()
		blocked += RepairRules.storm_damage(_parts, STORM, 0.5, s).size()
	var share: float = float(blocked) / float(unblocked)
	assert_between(share, 0.4, 0.6, "share kept: %.2f" % share)


func test_the_same_seed_gives_the_same_damage() -> void:
	for s: int in 50:
		var first: Array[String] = RepairRules.storm_damage(_parts, STORM, 0.5, s)
		assert_eq(RepairRules.storm_damage(_parts, STORM, 0.5, s), first, "seed %d" % s)


func test_the_parts_order_never_changes_the_damage() -> void:
	var reversed: Array[RepairPart] = [GEARS, LENS]
	for s: int in 50:
		var hit: Array[String] = RepairRules.storm_damage(_parts, STORM, 0.5, s)
		var other: Array[String] = RepairRules.storm_damage(reversed, STORM, 0.5, s)
		other.sort()
		var sorted: Array[String] = hit.duplicate()
		sorted.sort()
		assert_eq(other, sorted, "seed %d" % s)


func test_no_parts_means_no_damage() -> void:
	assert_eq(RepairRules.storm_damage([] as Array[RepairPart], STORM, 0.0, 1).size(), 0)


func test_damaged_parts_lists_them_in_the_parts_order() -> void:
	var found: Array[RepairPart] = RepairRules.damaged_parts(
		_parts, ["gears", "lens"] as Array[String]
	)
	assert_eq(found, [LENS, GEARS] as Array[RepairPart])


func test_dawn_driftwood_pays_for_every_wreck() -> void:
	assert_eq(EconomyRules.dawn_driftwood(0, CLEAR, 1, BALANCE), 0)
	assert_eq(EconomyRules.dawn_driftwood(2, CLEAR, 1, BALANCE), 2 * BALANCE.driftwood_per_wreck)
	assert_eq(EconomyRules.dawn_driftwood(1, null, 1, BALANCE), BALANCE.driftwood_per_wreck)


func test_dawn_driftwood_after_a_storm_is_within_its_range() -> void:
	var low: int = STORM.driftwood_found.x
	var high: int = STORM.driftwood_found.y
	var seen: Dictionary = {}
	for s: int in MANY_SEEDS:
		var wood: int = EconomyRules.dawn_driftwood(0, STORM, s, BALANCE)
		assert_between(wood, low, high, "seed %d" % s)
		seen[wood] = true
	assert_true(seen.has(low) and seen.has(high), "both ends of the range come up")


func test_dawn_driftwood_adds_the_wrecks_to_the_storm() -> void:
	var storm_only: int = EconomyRules.dawn_driftwood(0, STORM, 7, BALANCE)
	var with_wrecks: int = EconomyRules.dawn_driftwood(2, STORM, 7, BALANCE)
	assert_eq(with_wrecks, storm_only + 2 * BALANCE.driftwood_per_wreck)


func test_dawn_driftwood_is_the_same_for_the_same_seed() -> void:
	for s: int in 50:
		var first: int = EconomyRules.dawn_driftwood(1, STORM, s, BALANCE)
		assert_eq(EconomyRules.dawn_driftwood(1, STORM, s, BALANCE), first)
