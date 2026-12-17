# gdlint: disable=max-public-methods
extends GutTest
## Tests for the player's settings: the GameSettings resource, how they are kept apart from a
## game's save, what they do to the sound, haptics and language, and the settings screen.

const SETTINGS_SCENE: PackedScene = preload("res://scenes/settings/settings.tscn")
const TITLE_SCENE: PackedScene = preload("res://scenes/title/title.tscn")
const SLIDER_STEP: float = 0.05
const EPSILON: float = 0.001

var _shipped_settings: Dictionary
var _locale: String
var _quit_on_go_back: bool
var _vibrations: Array[int] = []


func before_all() -> void:
	_shipped_settings = GameState.settings.to_dict()
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	_quit_on_go_back = get_tree().quit_on_go_back
	_vibrations.clear()
	GameState.from_dict({})
	_set_known_settings()
	_clean_files()


func after_each() -> void:
	get_tree().quit_on_go_back = _quit_on_go_back
	GameState.settings.from_dict(_shipped_settings)
	AudioManager.apply_settings()
	_clean_files()
	TranslationServer.set_locale(_locale)
	GameState.from_dict({})


func _set_known_settings() -> void:
	GameState.settings.from_dict(
		{"music_volume": 0.5, "effects_volume": 0.7, "haptics": true, "locale": "en"}
	)


## Removes the test settings file, and stops the write that a change just asked for, so none
## lands in a later test.
func _clean_files() -> void:
	for child: Node in SaveManager.get_children():
		if child is Timer:
			(child as Timer).stop()
	for path: String in [SaveManager.settings_path, SaveManager.settings_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _write_text(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _on_vibration_requested(duration_ms: int) -> void:
	_vibrations.append(duration_ms)


func _add_screen() -> SettingsScreen:
	var screen: SettingsScreen = SETTINGS_SCENE.instantiate()
	add_child_autofree(screen)
	return screen


func _screen_node(screen: SettingsScreen, path: String) -> Node:
	return screen.get_node("Center/Panel/Lines/" + path)


func _language_button(screen: SettingsScreen, code: String) -> Button:
	for button: Button in screen.get_language_buttons():
		if button.get_meta("locale") == code:
			return button
	return null


# --- GameSettings ---


func test_volumes_are_clamped_between_silent_and_full() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.set_music_volume(1.7)
	settings.set_effects_volume(-0.4)
	assert_eq(settings.music_volume, 1.0)
	assert_eq(settings.effects_volume, 0.0)


func test_a_setter_emits_changed_only_when_the_value_changes() -> void:
	var settings: GameSettings = GameSettings.new()
	watch_signals(settings)
	settings.set_music_volume(0.3)
	assert_signal_emit_count(settings, "changed", 1)
	settings.set_music_volume(0.3)
	settings.set_effects_volume(settings.effects_volume)
	settings.set_haptics(settings.haptics)
	settings.set_locale(settings.locale)
	assert_signal_emit_count(settings, "changed", 1)


func test_each_setter_emits_changed_for_a_real_change() -> void:
	var settings: GameSettings = GameSettings.new()
	watch_signals(settings)
	settings.set_music_volume(0.1)
	settings.set_effects_volume(0.2)
	settings.set_haptics(not settings.haptics)
	settings.set_locale("fr")
	assert_signal_emit_count(settings, "changed", 4)


func test_a_volume_clamped_to_where_it_already_is_changes_nothing() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.set_music_volume(1.0)
	watch_signals(settings)
	settings.set_music_volume(5.0)
	assert_signal_not_emitted(settings, "changed")


func test_from_dict_ignores_values_of_the_wrong_type() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.set_music_volume(0.4)
	settings.set_locale("fr")
	settings.from_dict(
		{"music_volume": "loud", "effects_volume": null, "haptics": "yes", "locale": 5}
	)
	assert_eq(settings.music_volume, 0.4)
	assert_eq(settings.effects_volume, 1.0)
	assert_true(settings.haptics)
	assert_eq(settings.locale, "fr")


func test_from_dict_clamps_the_volumes() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.from_dict({"music_volume": 9, "effects_volume": -3.5})
	assert_eq(settings.music_volume, 1.0)
	assert_eq(settings.effects_volume, 0.0)


func test_from_dict_keeps_what_is_missing() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.set_music_volume(0.2)
	settings.from_dict({"haptics": false})
	assert_eq(settings.music_volume, 0.2)
	assert_false(settings.haptics)


func test_from_dict_emits_changed_once() -> void:
	var settings: GameSettings = GameSettings.new()
	watch_signals(settings)
	settings.from_dict({"music_volume": 0.1, "effects_volume": 0.2, "haptics": false})
	assert_signal_emit_count(settings, "changed", 1)


func test_settings_round_trip_through_json() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.set_music_volume(0.35)
	settings.set_effects_volume(0.65)
	settings.set_haptics(false)
	settings.set_locale("fr")
	var text: String = JSON.stringify(settings.to_dict())
	var loaded: GameSettings = GameSettings.new()
	loaded.from_dict(JSON.parse_string(text))
	assert_eq(loaded.to_dict(), settings.to_dict())


# --- Kept apart from the game ---


func test_settings_survive_a_new_game() -> void:
	GameState.settings.set_music_volume(0.15)
	GameState.settings.set_haptics(false)
	GameState.new_game()
	assert_eq(GameState.settings.music_volume, 0.15)
	assert_false(GameState.settings.haptics)


func test_settings_are_not_in_the_game_save() -> void:
	var saved: Dictionary = GameState.to_dict()
	for key: String in GameState.settings.to_dict():
		assert_false(saved.has(key), key)


func test_loading_a_game_leaves_the_settings_alone() -> void:
	GameState.settings.set_music_volume(0.15)
	GameState.from_dict({"day": 5, "coins": 10})
	assert_eq(GameState.settings.music_volume, 0.15)


func test_settings_go_to_the_redirected_path() -> void:
	assert_ne(SaveManager.settings_path, SaveManager.SETTINGS_PATH)
	assert_ne(SaveManager.settings_path, SaveManager.save_path)


func test_settings_round_trip_through_the_file() -> void:
	GameState.settings.from_dict(
		{"music_volume": 0.25, "effects_volume": 0.45, "haptics": false, "locale": "fr"}
	)
	assert_true(SaveManager.save_settings())
	assert_true(FileAccess.file_exists(SaveManager.settings_path))
	_set_known_settings()
	assert_true(SaveManager.load_settings())
	assert_eq(GameState.settings.music_volume, 0.25)
	assert_eq(GameState.settings.effects_volume, 0.45)
	assert_false(GameState.settings.haptics)
	assert_eq(GameState.settings.locale, "fr")


func test_the_settings_file_never_makes_a_save_appear() -> void:
	SaveManager.delete_save()
	assert_true(SaveManager.save_settings())
	assert_false(SaveManager.has_save())


func test_deleting_the_save_leaves_the_settings_file() -> void:
	SaveManager.save_settings()
	SaveManager.save_game()
	SaveManager.delete_save()
	assert_true(FileAccess.file_exists(SaveManager.settings_path))


func test_saving_the_game_does_not_write_the_settings() -> void:
	SaveManager.save_game()
	assert_false(FileAccess.file_exists(SaveManager.settings_path))
	SaveManager.delete_save()


func test_a_changed_setting_is_written_after_the_delay() -> void:
	GameState.settings.set_music_volume(0.9)
	assert_false(FileAccess.file_exists(SaveManager.settings_path), "not at once")
	await wait_seconds(GameState.balance.settings_save_delay_s + 0.3)
	assert_true(FileAccess.file_exists(SaveManager.settings_path))
	var saved: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(SaveManager.settings_path)
	)
	assert_eq(float(saved["music_volume"]), 0.9)


func test_loading_the_settings_does_not_write_them_back() -> void:
	SaveManager.save_settings()
	SaveManager.load_settings()
	for child: Node in SaveManager.get_children():
		if child is Timer:
			assert_true((child as Timer).is_stopped())


func test_a_corrupt_settings_file_keeps_the_settings() -> void:
	_write_text(SaveManager.settings_path, "{ not json")
	assert_false(SaveManager.load_settings())
	assert_engine_error_count(1, "the JSON parser reports the broken file")
	assert_eq(GameState.settings.music_volume, 0.5)
	assert_eq(GameState.settings.effects_volume, 0.7)
	assert_eq(GameState.settings.locale, "en")


func test_a_settings_file_that_is_not_an_object_keeps_the_settings() -> void:
	_write_text(SaveManager.settings_path, "[1, 2, 3]")
	assert_false(SaveManager.load_settings())
	assert_eq(GameState.settings.music_volume, 0.5)
	assert_push_warning_count(1)


func test_a_settings_file_with_bad_values_keeps_those_settings() -> void:
	_write_text(SaveManager.settings_path, '{"music_volume": "loud", "haptics": false}')
	assert_true(SaveManager.load_settings())
	assert_eq(GameState.settings.music_volume, 0.5)
	assert_false(GameState.settings.haptics)


func test_a_missing_settings_file_keeps_the_settings() -> void:
	assert_false(SaveManager.load_settings())
	assert_eq(GameState.settings.music_volume, 0.5)


func test_the_temporary_settings_file_is_used_when_the_file_is_missing() -> void:
	_write_text(SaveManager.settings_path + ".tmp", '{"effects_volume": 0.15}')
	assert_true(SaveManager.load_settings())
	assert_eq(GameState.settings.effects_volume, 0.15)


# --- Sound and haptics ---


func test_the_music_bus_follows_the_music_volume() -> void:
	GameState.settings.set_music_volume(0.5)
	assert_almost_eq(AudioManager.bus_volume_linear(AudioManager.MUSIC_BUS), 0.5, EPSILON)
	GameState.settings.set_music_volume(1.0)
	assert_almost_eq(AudioManager.bus_volume_linear(AudioManager.MUSIC_BUS), 1.0, EPSILON)


func test_the_effects_bus_follows_the_effects_volume() -> void:
	GameState.settings.set_effects_volume(0.25)
	assert_almost_eq(AudioManager.bus_volume_linear(AudioManager.EFFECTS_BUS), 0.25, EPSILON)


func test_a_volume_of_zero_mutes_its_bus() -> void:
	GameState.settings.set_music_volume(0.0)
	GameState.settings.set_effects_volume(0.0)
	assert_eq(AudioManager.bus_volume_linear(AudioManager.MUSIC_BUS), 0.0)
	assert_eq(AudioManager.bus_volume_linear(AudioManager.EFFECTS_BUS), 0.0)


func test_a_muted_bus_comes_back_with_the_volume() -> void:
	GameState.settings.set_music_volume(0.0)
	GameState.settings.set_music_volume(0.6)
	assert_almost_eq(AudioManager.bus_volume_linear(AudioManager.MUSIC_BUS), 0.6, EPSILON)


func test_the_music_volume_leaves_the_effects_alone() -> void:
	GameState.settings.set_effects_volume(0.7)
	GameState.settings.set_music_volume(0.0)
	assert_almost_eq(AudioManager.bus_volume_linear(AudioManager.EFFECTS_BUS), 0.7, EPSILON)


func test_the_ambience_bus_plays_through_the_effects_bus() -> void:
	var ambience: int = AudioServer.get_bus_index(AudioManager.AMBIENCE_BUS)
	assert_ne(ambience, -1)
	assert_eq(AudioServer.get_bus_send(ambience), AudioManager.EFFECTS_BUS)


func test_turning_vibration_off_stops_every_vibration() -> void:
	AudioManager.vibration_requested.connect(_on_vibration_requested)
	GameState.settings.set_haptics(false)
	assert_false(AudioManager.haptics_enabled)
	AudioManager.vibrate(30)
	AudioManager.play_safe_exit()
	AudioManager.play_wreck_hit()
	AudioManager.vibration_requested.disconnect(_on_vibration_requested)
	assert_eq(_vibrations.size(), 0)


func test_turning_vibration_on_lets_it_buzz_again() -> void:
	AudioManager.vibration_requested.connect(_on_vibration_requested)
	GameState.settings.set_haptics(false)
	GameState.settings.set_haptics(true)
	AudioManager.vibrate(30)
	AudioManager.vibration_requested.disconnect(_on_vibration_requested)
	assert_eq(_vibrations, [30] as Array[int])


# --- Language ---


func test_choosing_french_changes_the_language_and_english_brings_it_back() -> void:
	GameState.settings.set_locale("fr")
	assert_true(TranslationServer.get_locale().begins_with("fr"))
	assert_eq(tr("UI_CONTINUE"), "Continuer")
	GameState.settings.set_locale("en")
	assert_true(TranslationServer.get_locale().begins_with("en"))
	assert_eq(tr("UI_CONTINUE"), "Continue")


func test_a_loaded_language_choice_changes_the_language() -> void:
	_write_text(SaveManager.settings_path, '{"locale": "fr"}')
	SaveManager.load_settings()
	assert_true(TranslationServer.get_locale().begins_with("fr"))


# --- The settings screen ---


func test_the_screen_starts_with_the_current_values() -> void:
	GameState.settings.from_dict({"music_volume": 0.3, "effects_volume": 0.6, "haptics": false})
	var screen: SettingsScreen = _add_screen()
	screen.open()
	assert_almost_eq((_screen_node(screen, "Music/Slider") as HSlider).value, 0.3, EPSILON)
	assert_almost_eq((_screen_node(screen, "Effects/Slider") as HSlider).value, 0.6, EPSILON)
	assert_false((_screen_node(screen, "Haptics/Toggle") as Button).button_pressed)


func test_opening_shows_values_changed_since_it_was_built() -> void:
	var screen: SettingsScreen = _add_screen()
	GameState.settings.set_music_volume(0.1)
	screen.open()
	assert_almost_eq((_screen_node(screen, "Music/Slider") as HSlider).value, 0.1, EPSILON)


func test_showing_the_values_does_not_change_the_settings() -> void:
	var screen: SettingsScreen = _add_screen()
	watch_signals(GameState.settings)
	screen.open()
	assert_signal_not_emitted(GameState.settings, "changed")


func test_the_music_slider_sets_the_music_volume() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	(_screen_node(screen, "Music/Slider") as HSlider).value = 4 * SLIDER_STEP
	assert_almost_eq(GameState.settings.music_volume, 4 * SLIDER_STEP, EPSILON)


func test_the_effects_slider_sets_the_effects_volume() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	(_screen_node(screen, "Effects/Slider") as HSlider).value = 6 * SLIDER_STEP
	assert_almost_eq(GameState.settings.effects_volume, 6 * SLIDER_STEP, EPSILON)


func test_the_vibration_toggle_sets_haptics() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	var toggle: Button = _screen_node(screen, "Haptics/Toggle")
	toggle.button_pressed = false
	assert_false(GameState.settings.haptics)
	assert_eq(toggle.text, "Off")
	toggle.button_pressed = true
	assert_true(GameState.settings.haptics)
	assert_eq(toggle.text, "On")


func test_turning_vibration_on_gives_a_short_buzz() -> void:
	GameState.settings.set_haptics(false)
	var screen: SettingsScreen = _add_screen()
	screen.open()
	AudioManager.vibration_requested.connect(_on_vibration_requested)
	(_screen_node(screen, "Haptics/Toggle") as Button).button_pressed = true
	AudioManager.vibration_requested.disconnect(_on_vibration_requested)
	assert_eq(_vibrations.size(), 1)


func test_there_is_a_language_button_for_every_loaded_language() -> void:
	var screen: SettingsScreen = _add_screen()
	var shown: Array[String] = []
	for button: Button in screen.get_language_buttons():
		shown.append(button.get_meta("locale"))
	var loaded: Array[String] = []
	loaded.assign(TranslationServer.get_loaded_locales())
	shown.sort()
	loaded.sort()
	assert_eq(shown, loaded)
	assert_gte(shown.size(), 2)


func test_language_buttons_are_named_in_their_own_language_and_large() -> void:
	var screen: SettingsScreen = _add_screen()
	assert_eq(_language_button(screen, "en").text, "English")
	assert_eq(_language_button(screen, "fr").text, "Français")
	for button: Button in screen.get_language_buttons():
		assert_gte(button.custom_minimum_size.y, 144.0, button.name)


func test_the_current_language_button_is_the_one_pressed() -> void:
	TranslationServer.set_locale("fr")
	var screen: SettingsScreen = _add_screen()
	screen.open()
	assert_true(_language_button(screen, "fr").button_pressed)
	assert_false(_language_button(screen, "en").button_pressed)


func test_a_language_button_sets_the_language() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	_language_button(screen, "fr").pressed.emit()
	assert_eq(GameState.settings.locale, "fr")
	assert_true(TranslationServer.get_locale().begins_with("fr"))


func test_the_screens_texts_follow_a_language_change_while_it_is_open() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	var title: Label = _screen_node(screen, "Title")
	var toggle: Button = _screen_node(screen, "Haptics/Toggle")
	assert_eq(title.text, "Settings")
	assert_eq(toggle.text, "On")
	_language_button(screen, "fr").pressed.emit()
	assert_eq(title.text, "Paramètres")
	assert_eq(toggle.text, "Activée")
	assert_eq((_screen_node(screen, "Close") as Button).text, "Fermer")


func test_the_language_buttons_keep_their_own_names_after_a_language_change() -> void:
	var screen: SettingsScreen = _add_screen()
	_language_button(screen, "fr").pressed.emit()
	assert_eq(_language_button(screen, "en").text, "English")


func test_the_title_texts_follow_a_language_change() -> void:
	var title: TitleScreen = TITLE_SCENE.instantiate()
	title.day_scene = ""
	add_child_autofree(title)
	var settings_button: Button = title.get_node("Center/Lines/Settings")
	var new_game: Button = title.get_node("Center/Lines/NewGame")
	assert_eq(settings_button.text, "Settings")
	GameState.settings.set_locale("fr")
	assert_eq(settings_button.text, "Paramètres")
	assert_eq(new_game.text, "Nouvelle partie")
	GameState.settings.set_locale("en")
	assert_eq(settings_button.text, "Settings")


func test_the_title_settings_button_opens_the_screen() -> void:
	var title: TitleScreen = TITLE_SCENE.instantiate()
	title.day_scene = ""
	add_child_autofree(title)
	var screen: SettingsScreen = title.get_node("SettingsScreen")
	assert_false(screen.visible)
	(title.get_node("Center/Lines/Settings") as Button).pressed.emit()
	assert_true(screen.visible)


func test_close_hides_the_screen_and_says_so() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	watch_signals(screen)
	(_screen_node(screen, "Close") as Button).pressed.emit()
	assert_false(screen.visible)
	assert_signal_emitted(screen, "closed")


func test_back_closes_the_screen_instead_of_leaving() -> void:
	var screen: SettingsScreen = _add_screen()
	screen.open()
	assert_false(get_tree().quit_on_go_back)
	(screen.get_node("BackGuard") as BackGuard).back_requested.emit()
	assert_false(screen.visible)
	assert_eq(get_tree().quit_on_go_back, _quit_on_go_back)
