extends GutTest
## Tests for the fog horn and the rowboat in a night: the button, the H key, slower ships and
## danger while the horn sounds, and what rescued crews pay and how the results show it.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const CARGO_SHIP: ShipType = preload("res://tests/fixtures/cargo_ship.tres")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const RESULTS_SCENE: PackedScene = preload("res://scenes/results/results.tscn")
const DELTA: float = 1.0 / 60.0
const EPSILON: float = 0.001
const ROCK_POSITION: Vector2 = Vector2(400.0, 500.0)
const ROCK_RADIUS: float = 70.0
## Upstream of the rock and just below it, so a dark fishing boat wrecks.
const DANGER_START: Vector2 = ROCK_POSITION + Vector2(-145.0, 95.0)
const CLEAR_START: Vector2 = Vector2(0.0, 1500.0)
const ENDLESS_PX: float = 8000.0
const ENDLESS_VIEW: Rect2 = Rect2(-10000.0, -10000.0, 20000.0, 20000.0)
## 48 dp at 3 pixels per dp, which is a 360 dp wide phone at the base width of 1080.
const MIN_TOUCH_PX: float = 144.0

var _locale: String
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


## The fixture's tuning with the horn and the rowboat bought, as the night reads it.
func _buy(horn: bool, rowboat: bool) -> void:
	var b: Balance = BALANCE.duplicate()
	b.fog_horn_charges = 1.0 if horn else 0.0
	b.wreck_reward_ratio = 0.5 if rowboat else 0.0
	GameState.balance = b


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


func _horn(night: Node2D) -> FogHorn:
	return night.get_node("FogHorn") as FogHorn


func _button(night: Node2D) -> HornButton:
	return night.get_node("Hud/Root/SafeArea/Horn") as HornButton


func _press_h(night: Node2D) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_H
	key.pressed = true
	night._unhandled_key_input(key)


func test_a_wreck_pays_nothing_without_the_rowboat() -> void:
	assert_eq(ShipRules.rescue_reward(CARGO_SHIP.reward, BALANCE), 0)


func test_with_the_rowboat_a_wrecked_cargo_ship_pays_half_its_base_reward() -> void:
	var rowboat: Balance = BALANCE.duplicate()
	rowboat.wreck_reward_ratio = 0.5
	assert_eq(CARGO_SHIP.reward, 20)
	assert_eq(ShipRules.rescue_reward(CARGO_SHIP.reward, rowboat), 10)
	assert_eq(ShipRules.rescue_reward(FISHING_BOAT.reward, rowboat), 4)
	assert_eq(ShipRules.rescue_reward(15, rowboat), 8, "Halves round to the nearest coin")


func test_danger_scale_slows_the_rise_near_rocks_but_not_the_fall_in_the_beam() -> void:
	var path: Path2D = Path2D.new()
	path.curve = _spawn(DANGER_START, ENDLESS_PX).route
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(FISHING_BOAT, BALANCE)
	ship.set_physics_process(false)
	var rocks: Array[RockData] = [IslandData.circle(ROCK_POSITION, ROCK_RADIUS)]
	ship.set_danger_scale(0.5)
	ship.step_night(2.0, false, rocks)
	var rise: float = BALANCE.danger_rise_per_s * FISHING_BOAT.danger_rate_multiplier
	rise *= 0.5 * 2.0
	assert_almost_eq(ship.get_danger(), rise, 0.01)
	ship.step_night(0.25, true, rocks)
	assert_almost_eq(ship.get_danger(), rise - BALANCE.danger_fall_per_s * 0.25, 0.01)


func test_the_button_shows_only_once_the_horn_is_bought() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	assert_false(_button(night).visible)
	night.free()
	_buy(true, false)
	night = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	assert_true(_button(night).visible)
	assert_false(_button(night).is_spent())


func test_the_button_sounds_the_horn_once_and_then_shows_spent() -> void:
	_buy(true, false)
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	_button(night).pressed.emit()
	assert_true(_horn(night).is_sounding())
	assert_true(_button(night).is_spent())
	assert_true(_button(night).visible, "Dimmed, not hidden")
	_run_night(night, BALANCE.fog_horn_duration_s + 1.0)
	_button(night).pressed.emit()
	assert_false(_horn(night).is_sounding(), "Once a night")


func test_the_h_key_sounds_the_horn() -> void:
	_buy(true, false)
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	_press_h(night)
	assert_true(_horn(night).is_sounding())
	assert_eq(_horn(night).charges_left(), 0)


func test_the_h_key_does_nothing_without_the_horn() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	_press_h(night)
	assert_false(_horn(night).is_sounding())


func test_ships_sail_at_half_speed_while_the_horn_sounds() -> void:
	_buy(true, false)
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + 1.0)
	var ship: Ship = _ships(night)[0]
	_press_h(night)
	_run_night(night, 1.0)
	var before: float = ship.progress
	_run_night(night, 1.0)
	assert_almost_eq(ship.progress - before, FISHING_BOAT.speed * 0.5, 0.5)
	_run_night(night, BALANCE.fog_horn_duration_s)
	before = ship.progress
	_run_night(night, 1.0)
	assert_almost_eq(ship.progress - before, FISHING_BOAT.speed, 0.5, "Back to full speed")


func test_a_ship_that_appears_while_the_horn_sounds_is_slowed_too() -> void:
	_buy(true, false)
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	_run_night(night, BALANCE.first_ship_delay_s - 2.0)
	_press_h(night)
	assert_true(_ships(night).is_empty(), "Not yet on its route")
	_run_night(night, 2.0 + DELTA)
	var ship: Ship = _ships(night)[0]
	var before: float = ship.progress
	_run_night(night, 1.0)
	assert_almost_eq(ship.progress - before, FISHING_BOAT.speed * 0.5, 0.5)


func test_danger_rises_at_half_the_rate_while_the_horn_sounds() -> void:
	_buy(true, false)
	var night: Node2D = _add_night([_spawn(DANGER_START, ENDLESS_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + DELTA)
	var ship: Ship = _ships(night)[0]
	_press_h(night)
	# Only the night steps, so the ship stays where it is, near the rock.
	var start: float = ship.get_danger()
	for i: int in 60:
		night._physics_process(DELTA)
	var slowed: float = ship.get_danger() - start
	var rise: float = BALANCE.danger_rise_per_s * FISHING_BOAT.danger_rate_multiplier
	assert_almost_eq(slowed, rise * 0.5, 0.1)
	while _horn(night).is_sounding():
		night._physics_process(DELTA)
	start = ship.get_danger()
	for i: int in 60:
		night._physics_process(DELTA)
	assert_almost_eq(ship.get_danger() - start, rise, 0.1, "Full rate once it fades")


func test_without_the_rowboat_a_wreck_pays_nothing() -> void:
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0)])
	while night.get_wrecked_count() == 0:
		_run_night(night, DELTA)
	assert_eq(night.get_night_coins(), 0)


func test_rescued_crews_pay_half_and_the_result_counts_them() -> void:
	_buy(false, true)
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0)])
	watch_signals(night)
	while night.get_wrecked_count() == 0:
		_run_night(night, DELTA)
	var rescue: int = roundi(FISHING_BOAT.reward * 0.5)
	assert_eq(night.get_night_coins(), rescue)
	assert_signal_emitted_with_parameters(night, "night_coins_changed", [rescue])
	_run_night(night, BALANCE.wreck_sink_duration_s + 1.0)
	var result: NightResult = GameState.last_night_result
	assert_not_null(result)
	assert_eq(result.wrecked, 1, "Still a wreck")
	assert_eq(result.saved, 0)
	assert_eq(result.coins, rescue)
	assert_eq(result.rescued_coins, rescue)
	assert_eq(GameState.coins, rescue)


func test_card_shows_rescued_coins_only_when_there_are_some() -> void:
	var expected: Dictionary = {
		"en": "Crews rescued: +4 coins",
		"fr": "Équipages secourus : +4 pièces",
	}
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		var result: NightResult = NightResult.new(1, 1, 14, 0.5)
		result.rescued_coins = 4
		GameState.last_night_result = result
		var card: Results = RESULTS_SCENE.instantiate()
		add_child_autofree(card)
		var line: Label = card.get_node("Root/Center/Card/Lines/Rescued")
		assert_true(line.visible)
		assert_eq(line.text, expected[locale], locale)
	GameState.last_night_result = NightResult.new(1, 1, 10, 0.5)
	var plain: Results = RESULTS_SCENE.instantiate()
	add_child_autofree(plain)
	assert_false((plain.get_node("Root/Center/Card/Lines/Rescued") as Label).visible)


func test_the_button_is_big_enough_inside_the_screen_and_clear_of_the_lamp() -> void:
	_buy(true, false)
	var screen: SubViewport = SubViewport.new()
	screen.size = Vector2i(NightRules.base_size())
	add_child_autofree(screen)
	GameState.night_layout = HazardLayout.one_island(ROCK_POSITION, ROCK_RADIUS)
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = [_spawn(CLEAR_START, ENDLESS_PX)] as Array[ShipSpawn]
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	night.set_physics_process(false)
	screen.add_child(night)
	await wait_process_frames(2)
	var rect: Rect2 = _button(night).get_global_rect()
	assert_gte(rect.size.x, MIN_TOUCH_PX, "At least 48 dp")
	assert_gte(rect.size.y, MIN_TOUCH_PX, "At least 48 dp")
	assert_true(Rect2(Vector2.ZERO, Vector2(screen.size)).encloses(rect), "On the screen")
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	# Points all round the button's edge, so none of it lies on the lamp.
	var steps: int = 8
	for i: int in steps + 1:
		var along: float = float(i) / steps
		for edge: Vector2 in [
			rect.position + Vector2(rect.size.x * along, 0.0),
			rect.position + Vector2(rect.size.x * along, rect.size.y),
			rect.position + Vector2(0.0, rect.size.y * along),
			rect.position + Vector2(rect.size.x, rect.size.y * along),
		]:
			var point: Vector2 = lighthouse._camera.screen_to_plane(edge)
			var gap: float = point.distance_to(lighthouse.global_position)
			assert_gt(gap, BALANCE.lamp_tap_radius_px, "No part of it is on the lamp")
