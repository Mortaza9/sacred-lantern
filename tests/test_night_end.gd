extends GutTest
## Tests for when a night ends, what it counts, what stops with it and the results card.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")
const DELTA: float = 1.0 / 60.0
const EPSILON: float = 0.001
const ROCK_POSITION: Vector2 = Vector2(400.0, 500.0)
const ROCK_RADIUS: float = 70.0
## Upstream of the rock and just below it, so a dark fishing boat wrecks.
const DANGER_START: Vector2 = ROCK_POSITION + Vector2(-145.0, 95.0)
const CLEAR_START: Vector2 = Vector2(0.0, 1500.0)
## Long enough to still be sailing when the night's time is up.
const ENDLESS_PX: float = 8000.0
## Wide enough that no ship here leaves it: leaving the screen is tested in test_leaving_view.gd.
const ENDLESS_VIEW: Rect2 = Rect2(-10000.0, -10000.0, 20000.0, 20000.0)
## Longer than it takes a ship to appear and be wrecked by the island.
const WRECK_BY_S: float = 20.0

var _locale: String
## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance


func before_all() -> void:
	_locale = TranslationServer.get_locale()


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE
	GameState.from_dict({})
	GameState.last_night_result = null
	TranslationServer.set_locale("en")


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.night_layout = null
	GameState.last_night_result = null
	GameState.from_dict({})
	TranslationServer.set_locale(_locale)


func _spawn(from: Vector2, length: float, delay_s: float = 0.0) -> ShipSpawn:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = Curve2D.new()
	spawn.route.add_point(from)
	spawn.route.add_point(from + Vector2(length, 0.0))
	spawn.delay_after_first_s = delay_s
	return spawn


## A dark night with one bare island that only steps when the test says so.
func _add_night(spawns: Array[ShipSpawn]) -> Node2D:
	GameState.night_layout = HazardLayout.one_island(ROCK_POSITION, ROCK_RADIUS)
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = spawns
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(NightRules.rect_view(ENDLESS_VIEW))
	night.get_node("Lighthouse").set_lamp_on(false)
	return night


## Steps the night and its ships by hand, in the order the game does.
func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)
		for ship: Ship in _ships(night):
			ship.set_physics_process(false)
			if not ship.is_queued_for_deletion() and ship.can_process():
				ship._physics_process(DELTA)


func _ships(night: Node2D) -> Array[Ship]:
	var ships: Array[Ship] = []
	for route: Node in night.get_node("Routes").get_children():
		for ship: Node in route.get_children():
			ships.append(ship as Ship)
	return ships


func _card(night: Node2D) -> Results:
	return night.get_node_or_null("Results") as Results


func _line(card: Results, line: String) -> String:
	return (card.get_node("Root/Center/Card/Lines/" + line) as Label).text


func test_night_is_over_when_its_time_is_up() -> void:
	var end: float = BALANCE.night_duration_s
	assert_false(NightRules.is_night_over(end - DELTA, false, 3, BALANCE))
	assert_true(NightRules.is_night_over(end, false, 3, BALANCE))


func test_night_is_over_early_only_when_all_ships_came_and_went() -> void:
	assert_true(NightRules.is_night_over(10.0, true, 0, BALANCE))
	assert_false(NightRules.is_night_over(10.0, true, 1, BALANCE))
	assert_false(NightRules.is_night_over(10.0, false, 0, BALANCE), "More ships are due")


func test_quiet_sea_between_two_ships_does_not_end_the_night() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, 80.0), _spawn(CLEAR_START, 80.0, 20.0)])
	_run_night(night, BALANCE.first_ship_delay_s + 5.0)
	assert_eq(night.get_saved_count(), 1)
	assert_null(_card(night))


func test_night_ends_early_once_the_last_ship_has_left() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, 80.0)])
	_run_night(night, BALANCE.first_ship_delay_s + 1.0)
	assert_null(_card(night))
	_run_night(night, 2.0)
	assert_not_null(_card(night))
	assert_eq(GameState.last_night_result.saved, 1)


func test_night_waits_for_a_wreck_to_fade() -> void:
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0)])
	while night.get_wrecked_count() == 0:
		_run_night(night, DELTA)
	_run_night(night, BALANCE.wreck_sink_duration_s - 3.0 * DELTA)
	assert_null(_card(night), "The wreck is still on screen")
	_run_night(night, 6.0 * DELTA)
	assert_not_null(_card(night))
	assert_eq(GameState.last_night_result.saved, 0)
	assert_eq(GameState.last_night_result.wrecked, 1)


func test_ships_afloat_at_the_end_are_saved_and_paid_once_and_wrecks_are_not() -> void:
	var spawns: Array[ShipSpawn] = [
		_spawn(CLEAR_START, ENDLESS_PX),
		_spawn(CLEAR_START + Vector2(0.0, 100.0), ENDLESS_PX),
		_spawn(DANGER_START, 500.0),
		# Never appears, so it counts as neither.
		_spawn(CLEAR_START, 80.0, BALANCE.night_duration_s),
	]
	var night: Node2D = _add_night(spawns)
	_run_night(night, WRECK_BY_S)
	assert_eq(night.get_wrecked_count(), 1)
	assert_eq(night.get_saved_count(), 0)
	_run_night(night, BALANCE.night_duration_s - WRECK_BY_S - 1.0)
	assert_null(_card(night))
	var afloat: Array[Ship] = _ships(night)
	assert_eq(night.get_saved_count(), 0, "Both are still afloat")
	_run_night(night, 2.0)
	assert_not_null(_card(night))
	for ship: Ship in afloat:
		ship.count_as_saved()
		ship.progress = ENDLESS_PX
		ship._physics_process(DELTA)
	assert_eq(night.get_saved_count(), 2)
	assert_eq(night.get_wrecked_count(), 1)
	assert_eq(night.get_night_coins(), 20, "Two safe exits with the bonus")


func test_afloat_ship_that_was_in_high_danger_gets_no_bonus() -> void:
	var night: Node2D = _add_night([_spawn(DANGER_START, ENDLESS_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + DELTA)
	var ship: Ship = _ships(night)[0]
	var rocks: Array[RockData] = GameState.night_layout.obstacles()
	while ship.get_danger() <= BALANCE.safe_bonus_threshold:
		ship.step_night(DELTA, false, rocks)
	ship.count_as_saved()
	assert_eq(night.get_night_coins(), FISHING_BOAT.reward)


func test_result_holds_this_nights_values_and_the_keeper_keeps_its_coins() -> void:
	GameState.add_coins(500)
	var night: Node2D = _add_night([_spawn(CLEAR_START, 80.0)])
	GameState.set_oil(BALANCE.tank_size * 0.4)
	_run_night(night, BALANCE.first_ship_delay_s + 3.0)
	var result: NightResult = GameState.last_night_result
	assert_eq(result.saved, 1)
	assert_eq(result.wrecked, 0)
	assert_eq(result.coins, 10)
	assert_almost_eq(result.oil_left_ratio, 0.4, EPSILON)
	assert_eq(GameState.coins, 510)
	assert_false(GameState.to_dict().has("last_night_result"))


func test_nothing_runs_or_takes_input_after_the_night() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	lighthouse.set_lamp_on(true)
	_run_night(night, BALANCE.night_duration_s + 1.0)
	var oil: float = GameState.oil
	var ship: Ship = _ships(night)[0]
	var progress: float = ship.progress
	_run_night(night, 5.0)
	assert_eq(GameState.oil, oil)
	assert_eq(ship.progress, progress)
	assert_eq(night.get_saved_count(), 1)
	var beam: Node = lighthouse.get_node("Beam")
	for node: Node in [lighthouse, beam, ship, night.get_node("Hud/Root/SafeArea/Oil")]:
		assert_false(node.can_process(), str(node.name))
	assert_true(_card(night).can_process())


func test_card_shows_the_result_in_english_and_french() -> void:
	GameState.last_night_result = NightResult.new(3, 1, 28, 0.256)
	var expected: Dictionary = {
		"en":
		["Dawn", "Ships saved: 3", "Ships wrecked: 1", "Coins: 28", "Oil left: 26%", "Continue"],
		"fr":
		[
			"L'aube",
			"Navires sauvés : 3",
			"Navires échoués : 1",
			"Pièces : 28",
			"Huile restante : 26 %",
			"Continuer",
		],
	}
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		var card: Results = RESULTS_SCENE.instantiate()
		add_child_autofree(card)
		var shown: Array[String] = []
		for line: String in ["Title", "Saved", "Wrecked", "Coins", "Oil"]:
			shown.append(_line(card, line))
		shown.append((card.get_node("Root/Center/Card/Lines/Continue") as Button).text)
		assert_eq(shown, Array(expected[locale], TYPE_STRING, "", null), locale)


## A screen of the base size that gets only the input the test pushes.
func _add_screen() -> SubViewport:
	var screen: SubViewport = SubViewport.new()
	screen.size = Vector2i(NightRules.base_size())
	add_child_autofree(screen)
	return screen


func _add_card_to(screen: SubViewport) -> Results:
	var card: Results = RESULTS_SCENE.instantiate()
	card.next_scene = ""
	screen.add_child(card)
	watch_signals(card)
	return card


func _mouse(screen: SubViewport, point: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = point
	event.global_position = point
	event.pressed = pressed
	screen.push_input(event, true)


## Takes a card off the screen. It is freed after the test, as GUT still watches its signals.
func _remove_card(screen: SubViewport, card: Results) -> void:
	screen.remove_child(card)
	autofree(card)


## The centre of the "Continue" button once the card is laid out.
func _button_centre(screen: SubViewport) -> Vector2:
	var card: Results = _add_card_to(screen)
	await wait_process_frames(2)
	var button: Button = card.get_node("Root/Center/Card/Lines/Continue")
	var centre: Vector2 = button.get_global_rect().get_center()
	assert_gte(button.size.y, 144.0, "At least 48 dp")
	_remove_card(screen, card)
	return centre


func test_continue_ignores_the_finger_already_down_and_an_instant_tap() -> void:
	var screen: SubViewport = _add_screen()
	var centre: Vector2 = await _button_centre(screen)
	# The finger goes down on the night and lifts over the button, long after the card came.
	_mouse(screen, centre, true)
	var card: Results = _add_card_to(screen)
	await wait_seconds(BALANCE.results_input_delay_s + 0.2)
	_mouse(screen, centre, false)
	assert_signal_not_emitted(card, "continue_chosen")
	_mouse(screen, centre, true)
	_mouse(screen, centre, false)
	assert_signal_emit_count(card, "continue_chosen", 1)
	_remove_card(screen, card)
	card = _add_card_to(screen)
	await wait_process_frames(2)
	_mouse(screen, centre, true)
	_mouse(screen, centre, false)
	assert_signal_not_emitted(card, "continue_chosen")
