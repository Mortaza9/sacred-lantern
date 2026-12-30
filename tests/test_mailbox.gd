# gdlint: disable=max-public-methods
extends GutTest
## Tests for the mailbox over the day hub, its Back handling, and what the day hub shows of it
## and of tonight's weather.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const CLEAR: Weather = preload("res://tests/fixtures/weather_clear.tres")
const RAIN: Weather = preload("res://tests/fixtures/weather_rain.tres")
const MAILBOX_SCENE: PackedScene = preload("res://scenes/day/mailbox.tscn")
const HUB_SCENE: PackedScene = preload("res://scenes/day/day_hub.tscn")

var _locale: String
var _shipped_balance: Balance
var _shipped_letters: Array[Letter]
var _shipped_weathers: Array[Weather]
var _quit_on_go_back: bool


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	TranslationServer.set_locale("en")
	_shipped_balance = GameState.balance
	_shipped_letters = GameState.letters
	_shipped_weathers = GameState.weathers
	_quit_on_go_back = get_tree().quit_on_go_back
	GameState.balance = BALANCE
	GameState.letters = [_letter("first", 1), _letter("second", 2), _letter("late", 30)]
	GameState.weathers = [CLEAR, RAIN]
	GameState.from_dict({})
	SaveManager.delete_save()


func after_each() -> void:
	SaveManager.delete_save()
	get_tree().quit_on_go_back = _quit_on_go_back
	GameState.balance = _shipped_balance
	GameState.letters = _shipped_letters
	GameState.weathers = _shipped_weathers
	GameState.from_dict({})
	TranslationServer.set_locale(_locale)


## A letter that arrives on the given day. Its keys are not in the translations, so it
## shows them as they are.
func _letter(id: String, day: int) -> Letter:
	var letter: Letter = Letter.new()
	letter.id = id
	letter.sender_key = "SENDER_" + id
	letter.body_key = "BODY_" + id
	letter.unlock_condition = "day:%d" % day
	letter.sort_order = day
	return letter


func _add_mailbox() -> Mailbox:
	var mailbox: Mailbox = MAILBOX_SCENE.instantiate()
	add_child_autofree(mailbox)
	return mailbox


func _add_hub() -> DayHub:
	var hub: DayHub = HUB_SCENE.instantiate()
	hub.night_scene = ""
	add_child_autofree(hub)
	return hub


func _guard(mailbox: Mailbox) -> BackGuard:
	return mailbox.get_node("BackGuard")


func _row_ids(mailbox: Mailbox) -> Array[String]:
	var ids: Array[String] = []
	for row: LetterRow in mailbox.get_rows():
		ids.append(row.letter.id)
	return ids


func _hub_node(hub: DayHub, path: String) -> Node:
	return hub.get_node("SafeArea/Layout/" + path)


# --- The list ---


func test_there_is_a_row_for_every_arrived_letter_newest_first() -> void:
	GameState.day = 2
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_eq(_row_ids(mailbox), ["second", "first"] as Array[String])


func test_a_letter_that_has_not_arrived_has_no_row() -> void:
	GameState.day = 2
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_false("late" in _row_ids(mailbox))


func test_a_new_letter_shows_when_the_mailbox_is_opened_again() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_eq(mailbox.get_rows().size(), 1)
	mailbox.close()
	GameState.day = 30
	mailbox.open()
	assert_eq(mailbox.get_rows().size(), 3)


func test_an_empty_mailbox_says_so() -> void:
	GameState.letters = []
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_eq(mailbox.get_rows().size(), 0)
	assert_true((mailbox.get_node("Center/Panel/Lines/Empty") as Label).visible)


func test_a_mailbox_with_letters_does_not_say_it_is_empty() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_false((mailbox.get_node("Center/Panel/Lines/Empty") as Label).visible)


func test_unread_rows_are_marked_and_read_rows_are_not() -> void:
	GameState.day = 2
	GameState.mark_letter_read("first")
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	for row: LetterRow in mailbox.get_rows():
		var sender: String = tr(row.letter.sender_key)
		if row.letter.id == "first":
			assert_eq(row.text, sender)
		else:
			assert_ne(row.text, sender)
			assert_true(row.text.contains(sender))


func test_rows_are_large_enough_to_touch() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_gte(mailbox.get_rows()[0].custom_minimum_size.y, 144.0)


# --- Reading ---


func test_opening_a_row_shows_the_letter_and_marks_it_read() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	watch_signals(mailbox)
	mailbox.get_rows()[0].pressed.emit()
	assert_true(mailbox.is_reading())
	assert_true("first" in GameState.letters_read)
	assert_signal_emitted(mailbox, "letter_opened")
	var sender: Label = mailbox.get_node("Reader/Center/Paper/Lines/Sender")
	var body: Label = mailbox.get_node("Reader/Center/Paper/Lines/Scroll/Body")
	assert_eq(sender.text, "SENDER_first")
	assert_eq(body.text, "BODY_first")


func test_the_reader_is_closed_when_the_mailbox_opens() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_false(mailbox.is_reading())


func test_closing_the_letter_marks_its_row_read() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	var row: LetterRow = mailbox.get_rows()[0]
	assert_ne(row.text, tr(row.letter.sender_key))
	row.pressed.emit()
	mailbox.close_letter()
	assert_false(mailbox.is_reading())
	assert_eq(row.text, tr(row.letter.sender_key))


func test_opening_a_letter_saves_the_game() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	mailbox.get_rows()[0].pressed.emit()
	assert_true(SaveManager.has_save())


func test_the_back_button_of_the_reader_closes_only_the_letter() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	mailbox.get_rows()[0].pressed.emit()
	(mailbox.get_node("Reader/Center/Paper/Lines/Back") as Button).pressed.emit()
	assert_false(mailbox.is_reading())
	assert_true(mailbox.visible)


# --- Back ---


func test_back_closes_the_letter_first_then_the_mailbox() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	mailbox.get_rows()[0].pressed.emit()
	watch_signals(mailbox)
	_guard(mailbox).back_requested.emit()
	assert_false(mailbox.is_reading())
	assert_true(mailbox.visible)
	assert_signal_not_emitted(mailbox, "closed")
	_guard(mailbox).back_requested.emit()
	assert_false(mailbox.visible)
	assert_signal_emitted(mailbox, "closed")


func test_the_phones_back_request_reaches_an_open_mailbox() -> void:
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	assert_true(_guard(mailbox).is_active())
	assert_false(get_tree().quit_on_go_back, "Back must not leave the game")
	_guard(mailbox).notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(mailbox.visible)


func test_back_does_nothing_in_a_closed_mailbox() -> void:
	var mailbox: Mailbox = _add_mailbox()
	watch_signals(_guard(mailbox))
	_guard(mailbox).notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_signal_not_emitted(_guard(mailbox), "back_requested")


func test_closing_gives_back_the_back_button() -> void:
	var before: bool = get_tree().quit_on_go_back
	var mailbox: Mailbox = _add_mailbox()
	mailbox.open()
	mailbox.close()
	assert_false(_guard(mailbox).is_active())
	assert_eq(get_tree().quit_on_go_back, before)


func test_removing_an_open_mailbox_gives_back_the_back_button() -> void:
	var before: bool = get_tree().quit_on_go_back
	var mailbox: Mailbox = MAILBOX_SCENE.instantiate()
	add_child(mailbox)
	mailbox.open()
	remove_child(mailbox)
	mailbox.free()
	assert_eq(get_tree().quit_on_go_back, before)


# --- The day hub ---


func test_the_mailbox_button_counts_unread_letters() -> void:
	GameState.day = 2
	var hub: DayHub = _add_hub()
	var button: Button = _hub_node(hub, "Activities/Mailbox")
	assert_eq(button.text, "Mailbox (2)")


func test_the_mailbox_button_count_drops_after_reading() -> void:
	GameState.day = 2
	var hub: DayHub = _add_hub()
	var button: Button = _hub_node(hub, "Activities/Mailbox")
	GameState.mark_letter_read("first")
	assert_eq(button.text, "Mailbox (1)")
	GameState.mark_letter_read("second")
	assert_eq(button.text, "Mailbox")


func test_the_mailbox_button_shows_no_count_when_all_is_read() -> void:
	GameState.mark_letter_read("first")
	var hub: DayHub = _add_hub()
	assert_eq((_hub_node(hub, "Activities/Mailbox") as Button).text, "Mailbox")


func test_the_mailbox_button_follows_the_language() -> void:
	GameState.day = 2
	var hub: DayHub = _add_hub()
	TranslationServer.set_locale("fr")
	assert_eq((_hub_node(hub, "Activities/Mailbox") as Button).text, "Courrier (2)")


func test_reading_in_the_hubs_mailbox_updates_the_button() -> void:
	GameState.day = 2
	var hub: DayHub = _add_hub()
	var mailbox: Mailbox = hub.get_node("Mailbox")
	(_hub_node(hub, "Activities/Mailbox") as Button).pressed.emit()
	assert_true(mailbox.visible)
	mailbox.get_rows()[0].pressed.emit()
	assert_eq((_hub_node(hub, "Activities/Mailbox") as Button).text, "Mailbox (1)")


func test_the_hubs_mailbox_starts_closed() -> void:
	var hub: DayHub = _add_hub()
	assert_false((hub.get_node("Mailbox") as Mailbox).visible)


# --- The forecast ---


func test_the_forecast_names_tonights_weather() -> void:
	var expected: Dictionary = {"en": "Tonight: Rain", "fr": "Cette nuit : Pluie"}
	GameState.day = RAIN.guaranteed_day
	var hub: DayHub = _add_hub()
	var text: Label = _hub_node(hub, "Forecast/Text")
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		assert_eq(text.text, expected[locale], locale)


func test_the_forecast_shows_clear_nights_too() -> void:
	GameState.day = 1
	var hub: DayHub = _add_hub()
	assert_eq((_hub_node(hub, "Forecast/Text") as Label).text, "Tonight: Clear")


func test_the_forecast_matches_the_weather_the_night_will_have() -> void:
	for day: int in range(1, 12):
		GameState.day = day
		var hub: DayHub = _add_hub()
		var weather: Weather = GameState.tonight_weather()
		var shown: String = (_hub_node(hub, "Forecast/Text") as Label).text
		assert_eq(shown, "Tonight: " + tr(weather.name_key), "day %d" % day)


func test_the_forecast_shows_the_weathers_icon() -> void:
	var rain: Weather = RAIN.duplicate() as Weather
	rain.icon = PlaceholderTexture2D.new()
	GameState.weathers = [CLEAR, rain]
	GameState.day = rain.guaranteed_day
	var hub: DayHub = _add_hub()
	assert_same((_hub_node(hub, "Forecast/Icon") as TextureRect).texture, rain.icon)


func test_the_forecast_copes_with_no_weather_at_all() -> void:
	GameState.weathers = []
	var hub: DayHub = _add_hub()
	assert_null((_hub_node(hub, "Forecast/Icon") as TextureRect).texture)
	assert_push_warning_count(1)


func test_lighting_the_lamp_keeps_the_forecast_weather_for_the_night() -> void:
	GameState.day = RAIN.guaranteed_day
	var hub: DayHub = _add_hub()
	(_hub_node(hub, "LightLamp") as Button).pressed.emit()
	assert_same(GameState.selected_weather, RAIN)
	GameState.selected_weather = null
	GameState.selected_night = null
