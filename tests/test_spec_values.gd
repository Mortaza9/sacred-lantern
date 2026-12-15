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


func test_ship_types_match_spec_table() -> void:
	_assert_spec(FISHING_BOAT.reward, 8.0, "Ship types: fishing boat reward 8")
	_assert_spec(FISHING_BOAT.first_day, 1.0, "Ship types: fishing boat from day 1")
	_assert_spec(FISHING_BOAT.danger_rate_multiplier, 0.7, "Ship types: fishing boat, 30% slower")
	_assert_spec(CARGO_SHIP.reward, 20.0, "Ship types: cargo ship reward 20")
	_assert_spec(CARGO_SHIP.first_day, 4.0, "Ship types: cargo ship from day 4")
	_assert_spec(CARGO_SHIP.danger_rate_multiplier, 1.0, "Ship types: cargo ship, base rate")
