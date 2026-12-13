extends GutTest
## Tests for the night picker that starts the game and follows "Play again".

const PICKER_PATH: String = "res://scenes/title/night_picker.tscn"
const PICKER_SCENE: PackedScene = preload("res://scenes/title/night_picker.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")
const DAY1_NIGHT: NightSchedule = preload("res://data/nights/night_day1.tres")
const HARDER_NIGHT: NightSchedule = preload("res://data/nights/night_harder.tres")
## 48 dp at 3 pixels per dp, which is a 360 dp wide phone at the base width of 1080.
const MIN_TOUCH_PX: float = 144.0

var _locale: String


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func after_each() -> void:
	GameState.selected_night = null
	TranslationServer.set_locale(_locale)


## A picker that stays put when a night is chosen.
func _add_picker() -> NightPicker:
	var picker: NightPicker = PICKER_SCENE.instantiate()
	picker.night_scene = ""
	add_child_autofree(picker)
	return picker


func _buttons(picker: NightPicker) -> Array[Node]:
	return picker.get_node("Center/Buttons").get_children()


func test_one_large_translated_button_per_night() -> void:
	var expected: Dictionary = {
		"en": ["First night", "Busy night"], "fr": ["Première nuit", "Nuit chargée"]
	}
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		var picker: NightPicker = _add_picker()
		var texts: Array = _buttons(picker).map(func(b: Button) -> String: return b.text)
		assert_eq(texts, expected[locale])
		for button: Button in _buttons(picker):
			assert_gte(button.custom_minimum_size.y, MIN_TOUCH_PX)
			assert_gte(button.custom_minimum_size.x, MIN_TOUCH_PX)


func test_a_button_selects_its_night() -> void:
	var picker: NightPicker = _add_picker()
	watch_signals(picker)
	(_buttons(picker)[1] as Button).pressed.emit()
	assert_same(GameState.selected_night, HARDER_NIGHT)
	assert_signal_emitted_with_parameters(picker, "night_chosen", [HARDER_NIGHT])
	(_buttons(picker)[0] as Button).pressed.emit()
	assert_same(GameState.selected_night, DAY1_NIGHT)


func test_the_game_starts_and_returns_here() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), PICKER_PATH)
	var card: Results = autofree(RESULTS_SCENE.instantiate())
	assert_eq(card.play_again_scene, PICKER_PATH)
