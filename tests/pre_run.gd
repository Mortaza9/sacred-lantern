extends GutHookScript
## Runs before any test: points SaveManager at a file of its own, so tests that run a whole
## night, buy something, start a new game or change a setting never touch the player's real
## save or settings.

const TEST_SAVE_PATH: String = "user://test_save.json"
const TEST_SETTINGS_PATH: String = "user://test_settings.json"


func run() -> void:
	SaveManager.save_path = TEST_SAVE_PATH
	SaveManager.settings_path = TEST_SETTINGS_PATH
	SaveManager.delete_save()
	GameState.from_dict({})
