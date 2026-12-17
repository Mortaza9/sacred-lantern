extends GutTest
## Tests for the day hub: what it shows, the closed activities and "Light the lamp".

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const HUB_SCENE: PackedScene = preload("res://scenes/day/day_hub.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")
const NIGHT_PATH: String = "res://scenes/night/night.tscn"
const DAY_HUB_PATH: String = "res://scenes/day/day_hub.tscn"
const MIN_TOUCH_PX: float = 144.0

var _locale: String
var _shipped_balance: Balance


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE
	GameState.from_dict({})


func after_each() -> void:
	TranslationServer.set_locale(_locale)
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.from_dict({})


func _add_hub() -> DayHub:
	var hub: DayHub = HUB_SCENE.instantiate()
	hub.night_scene = ""
	add_child_autofree(hub)
	return hub


func _node(hub: DayHub, path: String) -> Node:
	return hub.get_node("SafeArea/Layout/" + path)


func test_results_continue_to_the_day_and_the_day_lights_the_night() -> void:
	var card: Results = autofree(RESULTS_SCENE.instantiate())
	assert_eq(card.next_scene, DAY_HUB_PATH)
	var hub: DayHub = autofree(HUB_SCENE.instantiate())
	assert_eq(hub.night_scene, NIGHT_PATH)


func test_shows_the_day_coins_and_ration_in_english_and_french() -> void:
	GameState.from_dict({"day": 4, "coins": 37, "oil": 20.0})
	GameState.finish_night(NightResult.new(0, 0, 0, 0.0))
	var expected: Dictionary = {
		"en": ["Day 5", "The supply boat brought 50 oil.", "Light the lamp"],
		"fr": ["Jour 5", "Le bateau de ravitaillement a apporté 50 d'huile.", "Allumer la lampe"],
	}
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		var hub: DayHub = _add_hub()
		var texts: Array = [
			(_node(hub, "Day") as Label).text,
			(_node(hub, "Ration") as Label).text,
			(_node(hub, "LightLamp") as Button).text,
		]
		assert_eq(texts, expected[locale])
		assert_eq((_node(hub, "TopBar/Coins/Amount") as Label).text, "37")


func test_coins_follow_game_state() -> void:
	var hub: DayHub = _add_hub()
	GameState.add_coins(12)
	assert_eq((_node(hub, "TopBar/Coins/Amount") as Label).text, "12")


func test_activities_are_large_and_only_repairs_are_closed() -> void:
	var hub: DayHub = _add_hub()
	for name: String in [
		"Activities/Shop",
		"Activities/Repairs",
		"Activities/Mailbox",
		"LightLamp",
		"TopBar/Settings"
	]:
		assert_gte((_node(hub, name) as Button).custom_minimum_size.y, MIN_TOUCH_PX, name)
	assert_false((_node(hub, "Activities/Shop") as Button).disabled)
	assert_true((_node(hub, "Activities/Repairs") as Button).disabled)
	assert_false((_node(hub, "Activities/Mailbox") as Button).disabled)


func test_shop_button_opens_the_shop() -> void:
	var hub: DayHub = _add_hub()
	var shop: Shop = hub.get_node("Shop")
	assert_false(shop.visible)
	(_node(hub, "Activities/Shop") as Button).pressed.emit()
	assert_true(shop.visible)
	shop.close()
	assert_false(shop.visible)


func test_light_the_lamp_picks_tonights_night() -> void:
	var hub: DayHub = _add_hub()
	watch_signals(hub)
	(_node(hub, "LightLamp") as Button).pressed.emit()
	assert_not_null(GameState.selected_night)
	assert_same(GameState.selected_night, GameState.tonight())
	assert_signal_emitted_with_parameters(hub, "lamp_lit", [GameState.tonight()])


func test_light_the_lamp_ignores_taps_at_first() -> void:
	var hub: DayHub = _add_hub()
	var button: Button = _node(hub, "LightLamp")
	assert_eq(button.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	await wait_seconds(BALANCE.results_input_delay_s + 0.1)
	assert_eq(button.mouse_filter, Control.MOUSE_FILTER_STOP)
