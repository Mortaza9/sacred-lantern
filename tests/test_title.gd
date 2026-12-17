extends GutTest
## Tests for the title screen: Continue only with a save, New game asks before overwriting.

const TITLE_PATH: String = "res://scenes/title/title.tscn"
const TITLE_SCENE: PackedScene = preload("res://scenes/title/title.tscn")
const DAY_HUB_PATH: String = "res://scenes/day/day_hub.tscn"
## 48 dp at 3 pixels per dp, which is a 360 dp wide phone at the base width of 1080.
const MIN_TOUCH_PX: float = 144.0

var _locale: String


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	SaveManager.delete_save()
	GameState.from_dict({})


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	SaveManager.delete_save()
	GameState.from_dict({})


func _add_title() -> TitleScreen:
	var title: TitleScreen = TITLE_SCENE.instantiate()
	title.day_scene = ""
	add_child_autofree(title)
	return title


func _button(title: TitleScreen, name: String) -> Button:
	return title.get_node("Center/Lines/" + name)


func test_the_game_starts_on_the_title_and_goes_to_the_day() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), TITLE_PATH)
	var title: TitleScreen = autofree(TITLE_SCENE.instantiate())
	assert_eq(title.day_scene, DAY_HUB_PATH)


func test_continue_shows_only_when_there_is_a_save() -> void:
	assert_false(_button(_add_title(), "Continue").visible)
	SaveManager.save_game()
	assert_true(_button(_add_title(), "Continue").visible)


func test_buttons_are_translated_and_large() -> void:
	SaveManager.save_game()
	var expected: Dictionary = {
		"en": ["Continue", "New game"], "fr": ["Continuer", "Nouvelle partie"]
	}
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		var title: TitleScreen = _add_title()
		var buttons: Array[Button] = [_button(title, "Continue"), _button(title, "NewGame")]
		assert_eq(buttons.map(func(b: Button) -> String: return b.text), expected[locale])
		for button: Button in buttons:
			assert_gte(button.custom_minimum_size.y, MIN_TOUCH_PX)


func test_new_game_without_a_save_starts_at_once() -> void:
	GameState.add_coins(99)
	var title: TitleScreen = _add_title()
	watch_signals(title)
	_button(title, "NewGame").pressed.emit()
	assert_signal_emitted(title, "game_started")
	assert_eq(GameState.day, 1)
	assert_eq(GameState.coins, GameState.balance.starting_coins)
	assert_true(SaveManager.has_save(), "A new game is saved at once")


func test_new_game_over_a_save_asks_first() -> void:
	GameState.from_dict({"day": 7, "coins": 300})
	SaveManager.save_game()
	var title: TitleScreen = _add_title()
	watch_signals(title)
	var confirm: Control = title.get_node("Confirm")
	_button(title, "NewGame").pressed.emit()
	assert_true(confirm.visible)
	assert_signal_not_emitted(title, "game_started")
	(title.get_node("Confirm/Center/Panel/Lines/Buttons/No") as Button).pressed.emit()
	assert_false(confirm.visible)
	assert_eq(GameState.day, 7, "No keeps the game")
	_button(title, "NewGame").pressed.emit()
	(title.get_node("Confirm/Center/Panel/Lines/Buttons/Yes") as Button).pressed.emit()
	assert_signal_emitted(title, "game_started")
	assert_eq(GameState.day, 1)


func test_continue_keeps_the_loaded_game() -> void:
	GameState.from_dict({"day": 5, "coins": 120})
	SaveManager.save_game()
	var title: TitleScreen = _add_title()
	watch_signals(title)
	_button(title, "Continue").pressed.emit()
	assert_signal_emitted(title, "game_started")
	assert_eq(GameState.day, 5)
	assert_eq(GameState.coins, 120)


func test_back_answers_no_to_the_new_game_question() -> void:
	var before: bool = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = true
	GameState.from_dict({"day": 6})
	SaveManager.save_game()
	var title: TitleScreen = _add_title()
	_button(title, "NewGame").pressed.emit()
	assert_false(get_tree().quit_on_go_back)
	title._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false((title.get_node("Confirm") as Control).visible)
	assert_true(get_tree().quit_on_go_back)
	assert_eq(GameState.day, 6)
	get_tree().quit_on_go_back = before
