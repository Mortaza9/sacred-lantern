# gdlint: disable=max-public-methods
extends GutTest
## Tests for the sounds the screens ask AudioManager for: the button tap, the letter rustle,
## coins and the day's ambience. What is asked is checked, not what is heard.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const MAILBOX_SCENE: PackedScene = preload("res://scenes/day/mailbox.tscn")
const SHOP_SCENE: PackedScene = preload("res://scenes/day/shop.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")
const HUB_SCENE: PackedScene = preload("res://scenes/day/day_hub.tscn")
const TITLE_SCENE: PackedScene = preload("res://scenes/title/title.tscn")

## Sounds asked for since the test began, in order.
var _sounds: Array[String] = []
var _shipped_balance: Balance
var _shipped_letters: Array[Letter]
var _shipped_upgrades: Array[Upgrade] = []


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_letters = GameState.letters
	_shipped_upgrades = GameState.upgrades.duplicate()
	GameState.balance = BALANCE
	GameState.upgrades.assign([])
	GameState.letters = [_letter("first", 1)]
	GameState.from_dict({})
	AudioManager.set_day_ambience(false)
	_sounds.clear()
	AudioManager.sound_requested.connect(_on_sound_requested)


func after_each() -> void:
	AudioManager.sound_requested.disconnect(_on_sound_requested)
	AudioManager.set_day_ambience(false)
	GameState.balance = _shipped_balance
	GameState.letters = _shipped_letters
	GameState.upgrades.assign(_shipped_upgrades)
	GameState.last_night_result = null
	GameState.from_dict({})


func _on_sound_requested(path: String) -> void:
	_sounds.append(path)


func _letter(id: String, day: int) -> Letter:
	var letter: Letter = Letter.new()
	letter.id = id
	letter.sender_key = "SENDER_" + id
	letter.body_key = "BODY_" + id
	letter.unlock_condition = "day:%d" % day
	letter.sort_order = day
	return letter


func _add_button(quiet: bool = false) -> Button:
	var button: Button = Button.new()
	if quiet:
		button.add_to_group(AudioManager.QUIET_BUTTON_GROUP)
	add_child_autofree(button)
	return button


func _add_shop() -> Shop:
	var shop: Shop = SHOP_SCENE.instantiate()
	add_child_autofree(shop)
	return shop


func _add_results(result: NightResult) -> Results:
	GameState.last_night_result = result
	var card: Results = RESULTS_SCENE.instantiate()
	card.next_scene = ""
	add_child_autofree(card)
	return card


# --- The tap ---


func test_a_pressed_button_taps_once() -> void:
	var button: Button = _add_button()
	button.pressed.emit()
	assert_eq(_sounds, [AudioManager.UI_TAP_PATH] as Array[String])


func test_every_press_taps_again() -> void:
	var button: Button = _add_button()
	button.pressed.emit()
	button.pressed.emit()
	assert_eq(_sounds.count(AudioManager.UI_TAP_PATH), 2)


func test_a_button_that_leaves_and_returns_still_taps_once_per_press() -> void:
	var button: Button = _add_button()
	remove_child(button)
	add_child(button)
	button.pressed.emit()
	assert_eq(_sounds.count(AudioManager.UI_TAP_PATH), 1)
	remove_child(button)
	add_child(button)
	button.pressed.emit()
	assert_eq(_sounds.count(AudioManager.UI_TAP_PATH), 2)


func test_a_button_in_the_quiet_group_does_not_tap() -> void:
	var button: Button = _add_button(true)
	button.pressed.emit()
	assert_eq(_sounds.size(), 0)


func test_a_button_that_joins_the_quiet_group_after_entering_does_not_tap() -> void:
	var button: Button = _add_button()
	button.add_to_group(AudioManager.QUIET_BUTTON_GROUP)
	button.pressed.emit()
	assert_eq(_sounds.size(), 0)


func test_other_button_kinds_tap_too() -> void:
	var check: CheckButton = CheckButton.new()
	add_child_autofree(check)
	check.pressed.emit()
	assert_eq(_sounds, [AudioManager.UI_TAP_PATH] as Array[String])


# --- The letter ---


func test_opening_a_letter_rustles_and_does_not_tap() -> void:
	var mailbox: Mailbox = MAILBOX_SCENE.instantiate()
	add_child_autofree(mailbox)
	mailbox.open()
	_sounds.clear()
	mailbox.get_rows()[0].pressed.emit()
	assert_eq(_sounds.count(AudioManager.LETTER_OPEN_PATH), 1)
	assert_does_not_have(_sounds, AudioManager.UI_TAP_PATH)


# --- Coins ---


func test_a_results_card_with_coins_pays_out_with_a_coin_sound() -> void:
	_add_results(NightResult.new(2, 0, 7, 0.5))
	assert_eq(_sounds, [AudioManager.COIN_PATH] as Array[String])


func test_a_results_card_without_coins_is_silent() -> void:
	_add_results(NightResult.new(0, 1, 0, 0.5))
	assert_does_not_have(_sounds, AudioManager.COIN_PATH)


func test_a_successful_purchase_plays_the_coin_sound_and_no_tap() -> void:
	GameState.from_dict({"coins": 100, "oil": 0.0})
	var shop: Shop = _add_shop()
	var buy: Button = shop.get_node("Center/Panel/Lines/OilButtons/BuyStep")
	var before: float = GameState.oil
	buy.pressed.emit()
	assert_gt(GameState.oil, before, "The oil was bought")
	assert_eq(_sounds, [AudioManager.COIN_PATH] as Array[String])


func test_filling_the_tank_plays_the_coin_sound_once() -> void:
	GameState.from_dict({"coins": 1000, "oil": 0.0})
	var shop: Shop = _add_shop()
	(shop.get_node("Center/Panel/Lines/OilButtons/FillTank") as Button).pressed.emit()
	assert_eq(_sounds, [AudioManager.COIN_PATH] as Array[String])


func test_a_purchase_that_fails_is_silent() -> void:
	GameState.from_dict({"coins": 0, "oil": 0.0})
	_add_shop()
	assert_false(GameState.buy_oil(BALANCE.oil_buy_step_units))
	assert_eq(_sounds.size(), 0)


func test_a_closed_shop_no_longer_hears_purchases() -> void:
	GameState.from_dict({"coins": 100, "oil": 0.0})
	var shop: Shop = _add_shop()
	remove_child(shop)
	shop.free()
	assert_true(GameState.buy_oil(BALANCE.oil_buy_step_units))
	assert_eq(_sounds.size(), 0)


# --- The day's ambience ---


func test_the_day_ambience_starts_wind_and_gulls() -> void:
	watch_signals(AudioManager)
	AudioManager.set_day_ambience(true)
	var day_sounds: Array[String] = [
		AudioManager.WIND_PATH, AudioManager.GULLS_PATH, AudioManager.DAY_MUSIC_PATH
	]
	assert_eq(_sounds, day_sounds)
	assert_signal_emit_count(AudioManager, "day_ambience_started", 1)


func test_the_day_music_plays_on_the_music_bus_and_loops() -> void:
	AudioManager.set_day_ambience(true)
	var player: AudioStreamPlayer = AudioManager.music_player
	assert_true(player.playing)
	assert_eq(player.bus, AudioManager.MUSIC_BUS)
	assert_true((player.stream as AudioStreamMP3).loop)


func test_the_day_music_carries_on_and_stops_with_the_day() -> void:
	AudioManager.set_day_ambience(true)
	var playback: AudioStreamPlayback = AudioManager.music_player.get_stream_playback()
	AudioManager.set_day_ambience(true)
	assert_same(AudioManager.music_player.get_stream_playback(), playback)
	AudioManager.set_day_ambience(false)
	assert_false(AudioManager.music_player.playing)


func test_the_day_ambience_asked_twice_is_not_restarted() -> void:
	AudioManager.set_day_ambience(true)
	assert_not_null(AudioManager.wind_player.stream, "The wind file is in the project")
	var playback: AudioStreamPlayback = AudioManager.wind_player.get_stream_playback()
	watch_signals(AudioManager)
	AudioManager.set_day_ambience(true)
	assert_true(AudioManager.wind_player.playing)
	assert_same(AudioManager.wind_player.get_stream_playback(), playback)
	assert_signal_not_emitted(AudioManager, "day_ambience_started")


func test_stopping_the_day_ambience_stops_both_loops_and_says_so_once() -> void:
	AudioManager.set_day_ambience(true)
	watch_signals(AudioManager)
	AudioManager.set_day_ambience(false)
	assert_false(AudioManager.wind_player.playing)
	assert_false(AudioManager.gulls_player.playing)
	AudioManager.set_day_ambience(false)
	assert_signal_emit_count(AudioManager, "day_ambience_stopped", 1)


func test_stopping_a_day_ambience_that_is_not_playing_says_nothing() -> void:
	watch_signals(AudioManager)
	AudioManager.set_day_ambience(false)
	assert_signal_not_emitted(AudioManager, "day_ambience_stopped")


func test_the_day_hub_asks_for_the_day_ambience() -> void:
	var hub: DayHub = HUB_SCENE.instantiate()
	hub.night_scene = ""
	add_child_autofree(hub)
	assert_has(_sounds, AudioManager.WIND_PATH)
	assert_has(_sounds, AudioManager.GULLS_PATH)


func test_the_title_asks_for_the_day_ambience() -> void:
	var title: TitleScreen = TITLE_SCENE.instantiate()
	title.day_scene = ""
	add_child_autofree(title)
	assert_has(_sounds, AudioManager.WIND_PATH)
	assert_has(_sounds, AudioManager.GULLS_PATH)


func test_going_from_the_title_to_the_hub_keeps_the_same_wind() -> void:
	var title: TitleScreen = TITLE_SCENE.instantiate()
	title.day_scene = ""
	add_child_autofree(title)
	var playback: AudioStreamPlayback = AudioManager.wind_player.get_stream_playback()
	var hub: DayHub = HUB_SCENE.instantiate()
	hub.night_scene = ""
	add_child_autofree(hub)
	assert_same(AudioManager.wind_player.get_stream_playback(), playback)
