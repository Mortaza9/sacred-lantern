extends GutTest
## Example tests for GameState. Run with the GUT command in CLAUDE.md.


func before_each() -> void:
	GameState.from_dict({})


func test_add_coins_increases_total() -> void:
	GameState.add_coins(25)
	assert_eq(GameState.coins, 25)


func test_spend_coins_fails_when_too_poor() -> void:
	GameState.add_coins(10)
	assert_false(GameState.spend_coins(50))
	assert_eq(GameState.coins, 10)


func test_save_round_trip_keeps_values() -> void:
	GameState.add_coins(120)
	GameState.upgrade_levels["wider_lens"] = 2
	var saved: Dictionary = GameState.to_dict()
	GameState.from_dict({})
	GameState.from_dict(saved)
	assert_eq(GameState.coins, 120)
	assert_eq(GameState.get_upgrade_level("wider_lens"), 2)


func test_spending_every_last_coin_succeeds() -> void:
	GameState.add_coins(10)
	assert_true(GameState.spend_coins(10))
	assert_eq(GameState.coins, 0)


## Through JSON text, as the save file holds it.
func test_save_round_trip_through_json_keeps_every_saved_field() -> void:
	(
		GameState
		. from_dict(
			{
				"day": 9,
				"coins": 120,
				"oil": 12.5,
				"driftwood": 4,
				"ships_saved_total": 51,
				"upgrade_levels": {"wider_lens": 2},
				"letters_read": ["first_letter"],
			}
		)
	)
	var text: String = JSON.stringify(GameState.to_dict())
	GameState.from_dict({})
	GameState.from_dict(JSON.parse_string(text))
	assert_eq(GameState.day, 9)
	assert_eq(GameState.coins, 120)
	assert_eq(GameState.oil, 12.5)
	assert_eq(GameState.driftwood, 4)
	assert_eq(GameState.ships_saved_total, 51)
	assert_eq(GameState.get_upgrade_level("wider_lens"), 2)
	assert_eq(GameState.letters_read, ["first_letter"] as Array[String])


## The store confirms the unlock, so a save file must not be able to grant it.
func test_a_save_cannot_unlock_the_full_game() -> void:
	var was: bool = GameState.full_game_unlocked
	GameState.full_game_unlocked = false
	assert_false(GameState.to_dict().has("full_game_unlocked"))
	GameState.from_dict({"full_game_unlocked": true})
	assert_false(GameState.full_game_unlocked)
	GameState.full_game_unlocked = was


func test_oil_defaults_to_full_tank() -> void:
	assert_eq(GameState.oil, GameState.balance.tank_size)


func test_begin_night_stores_the_schedule_and_keeps_the_oil() -> void:
	var schedule: NightSchedule = NightSchedule.new()
	GameState.set_oil(10.0)
	GameState.begin_night(schedule)
	assert_same(GameState.selected_night, schedule)
	assert_eq(GameState.phase, GameState.Phase.NIGHT)
	assert_eq(GameState.oil, 10.0)
	GameState.selected_night = null
	GameState.night_layout = null
	GameState.from_dict({})


func test_add_driftwood_increases_the_count_and_emits() -> void:
	watch_signals(GameState)
	GameState.add_driftwood(6)
	assert_eq(GameState.driftwood, 6)
	assert_signal_emitted_with_parameters(GameState, "driftwood_changed", [6])


func test_add_driftwood_never_goes_below_zero() -> void:
	GameState.add_driftwood(3)
	GameState.add_driftwood(-10)
	assert_eq(GameState.driftwood, 0)


func test_spend_driftwood_takes_it_and_emits() -> void:
	GameState.add_driftwood(8)
	watch_signals(GameState)
	assert_true(GameState.spend_driftwood(5))
	assert_eq(GameState.driftwood, 3)
	assert_signal_emitted_with_parameters(GameState, "driftwood_changed", [3])


func test_spend_driftwood_fails_when_short() -> void:
	GameState.add_driftwood(4)
	watch_signals(GameState)
	assert_false(GameState.spend_driftwood(5))
	assert_eq(GameState.driftwood, 4)
	assert_signal_not_emitted(GameState, "driftwood_changed")


func test_spending_every_last_driftwood_succeeds() -> void:
	GameState.add_driftwood(4)
	assert_true(GameState.spend_driftwood(4))
	assert_eq(GameState.driftwood, 0)
