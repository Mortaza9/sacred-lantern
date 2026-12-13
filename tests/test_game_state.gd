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
