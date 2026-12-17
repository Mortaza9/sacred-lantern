extends GutHookScript
## Runs before any test: points SaveManager at a file of its own, so tests that run a whole
## night, buy something or start a new game never touch the player's real save.

const TEST_SAVE_PATH: String = "user://test_save.json"


func run() -> void:
	SaveManager.save_path = TEST_SAVE_PATH
	SaveManager.delete_save()
	GameState.from_dict({})
