extends GutTest
## Tests for safe exits, wrecks, the night's count of both, and the coin display.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/night/ship.tscn")
const CARGO_SHIP: ShipType = preload("res://tests/fixtures/cargo_ship.tres")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/night_hud.tscn")
const DELTA: float = 1.0 / 60.0
const ROCK_POSITION: Vector2 = Vector2(400.0, 500.0)
const ROCK_RADIUS: float = 70.0
## Start of the dangerous route: upstream of the rock and just below it, so a dark fishing
## boat stays within the rock's reach long enough to wreck.
const DANGER_START: Vector2 = ROCK_POSITION + Vector2(-145.0, 95.0)

## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.night_layout = null


func _rocks() -> Array[RockData]:
	var rock: RockData = RockData.new()
	rock.position = ROCK_POSITION
	rock.radius = ROCK_RADIUS
	return [rock]


func _route(from: Vector2, length: float) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	curve.add_point(from)
	curve.add_point(from + Vector2(length, 0.0))
	return curve


func _add_ship(route: Curve2D) -> Ship:
	var path: Path2D = Path2D.new()
	path.curve = route
	add_child_autofree(path)
	var ship: Ship = SHIP_SCENE.instantiate()
	path.add_child(ship)
	ship.setup(FISHING_BOAT, BALANCE)
	ship.set_physics_process(false)
	return ship


func _ship_heading_past_the_rock() -> Ship:
	return _add_ship(_route(DANGER_START, 1200.0))


## The night's step followed by the ship's own, as the game runs them, until the ship leaves.
func _sail(ship: Ship, seconds: float, lit: bool, rocks: Array[RockData]) -> void:
	for i: int in roundi(seconds / DELTA):
		if ship.is_queued_for_deletion():
			return
		ship.step_night(DELTA, lit, rocks)
		ship._physics_process(DELTA)


func _wreck(ship: Ship) -> void:
	var rocks: Array[RockData] = _rocks()
	while not ship.is_wrecked() and not ship.is_queued_for_deletion():
		ship.step_night(DELTA, false, rocks)
		ship._physics_process(DELTA)


func _body(ship: Ship) -> Node2D:
	return ship.get_node("Body")


func test_safe_reward_adds_the_bonus_up_to_and_including_the_threshold() -> void:
	assert_eq(NightRules.ship_reward(8, 0.0, BALANCE), 10)
	assert_eq(NightRules.ship_reward(8, BALANCE.safe_bonus_threshold, BALANCE), 10)
	assert_eq(NightRules.ship_reward(8, BALANCE.safe_bonus_threshold + 0.01, BALANCE), 8)
	assert_eq(NightRules.ship_reward(20, 10.0, BALANCE), 24)
	assert_eq(NightRules.ship_reward(20, 99.0, BALANCE), 20)


func test_safe_exit_reports_the_reward_with_bonus() -> void:
	var ship: Ship = _add_ship(_route(Vector2.ZERO, 30.0))
	watch_signals(ship)
	_sail(ship, 2.0, false, [])
	assert_signal_emitted_with_parameters(ship, "passed_safely", [ship, 10])
	assert_signal_emit_count(ship, "passed_safely", 1)
	assert_signal_not_emitted(ship, "wrecked")


func test_bonus_is_lost_by_the_highest_danger_even_after_it_falls_back() -> void:
	var ship: Ship = _add_ship(_route(DANGER_START, 500.0))
	watch_signals(ship)
	_sail(ship, 3.5, false, _rocks())
	assert_gt(ship.get_danger(), BALANCE.safe_bonus_threshold)
	_sail(ship, 2.0, true, _rocks())
	assert_eq(ship.get_danger(), 0.0)
	_sail(ship, 15.0, true, _rocks())
	assert_signal_emitted_with_parameters(ship, "passed_safely", [ship, 8])


## A cargo ship rises 25 a second, so 2 s in the dark is exactly 50.
func test_danger_that_reached_50_but_never_passed_it_keeps_the_bonus() -> void:
	for case: Array in [[2.0, 24], [2.0 + DELTA, 20]]:
		var ship: Ship = _add_ship(_route(DANGER_START, 1200.0))
		ship.setup(CARGO_SHIP, BALANCE)
		ship.set_physics_process(false)
		watch_signals(ship)
		ship.step_night(case[0], false, _rocks())
		ship.step_night(1.0, true, _rocks())
		ship.count_as_saved()
		assert_signal_emitted_with_parameters(ship, "passed_safely", [ship, case[1]])


func test_wrecked_ship_never_counts_as_passed() -> void:
	var ship: Ship = _ship_heading_past_the_rock()
	watch_signals(ship)
	_wreck(ship)
	_sail(ship, 60.0, true, _rocks())
	assert_signal_emit_count(ship, "wrecked", 1)
	assert_signal_not_emitted(ship, "passed_safely")
	assert_signal_emit_count(ship, "left_route", 1)


func test_wreck_drifts_ahead_and_sinks_where_it_is_then_is_freed() -> void:
	var ship: Ship = _ship_heading_past_the_rock()
	_wreck(ship)
	var body: Node2D = _body(ship)
	var progress: float = ship.progress
	var from: Vector2 = ship.transform * body.position
	var heading: Vector2 = body.global_transform.x.normalized()
	var rotation_before: float = body.global_rotation
	_sail(ship, BALANCE.wreck_sink_duration_s * 0.5, false, _rocks())
	var moved: Vector2 = ship.transform * body.position - from
	assert_eq(ship.progress, progress, "stops sailing its route")
	assert_gt(moved.length(), 1.0, "drifts on")
	assert_almost_eq(moved.normalized().dot(heading), 1.0, 0.001, "along its own heading")
	assert_almost_eq(body.global_rotation, rotation_before, 0.001, "never turns to the island")
	assert_between(body.modulate.a, 0.05, 0.95)
	_sail(ship, BALANCE.wreck_sink_duration_s * 0.5 + DELTA, false, _rocks())
	var drift: float = (ship.transform * body.position).distance_to(from)
	var most: float = NightRules.wreck_drift_px(FISHING_BOAT.speed, INF, BALANCE)
	assert_almost_eq(drift, most, 0.5, "slows to a stop as it goes under")
	assert_almost_eq(body.modulate.a, 0.0, 0.001)
	assert_true(ship.is_queued_for_deletion())


func test_ring_bursts_and_is_gone_as_soon_as_the_ship_is_lost() -> void:
	var ship: Ship = _ship_heading_past_the_rock()
	var ring: DangerRing = ship.get_node("Body/DangerRing")
	_wreck(ship)
	assert_false(ring.is_processing(), "stops pulsing the moment the meter fills")
	_sail(ship, BALANCE.wreck_burst_duration_s * 0.5, false, _rocks())
	assert_gt(ring.scale.x, 1.0)
	assert_between(ring.modulate.a, 0.05, 0.95)
	_sail(ship, BALANCE.wreck_burst_duration_s * 0.5 + DELTA, false, _rocks())
	assert_false(ring.visible)
	assert_lt(BALANCE.wreck_burst_duration_s, BALANCE.wreck_sink_duration_s)
	assert_gt(_body(ship).modulate.a, 0.9, "the boat itself is still plain to see")


func test_wreck_drift_starts_from_where_the_ship_is() -> void:
	var ship: Ship = _ship_heading_past_the_rock()
	_wreck(ship)
	var before: Vector2 = _body(ship).global_position
	ship._physics_process(DELTA)
	assert_lt(_body(ship).global_position.distance_to(before), FISHING_BOAT.speed * DELTA * 2.0)


## A night with one ship that sails clear and one that runs past a rock.
func _add_night() -> Node2D:
	var schedule: NightSchedule = NightSchedule.new()
	GameState.night_layout = HazardLayout.one_island(ROCK_POSITION, ROCK_RADIUS)
	for from: Vector2 in [Vector2(0.0, 1500.0), DANGER_START]:
		var spawn: ShipSpawn = ShipSpawn.new()
		spawn.ship_type = FISHING_BOAT
		spawn.route = _route(from, 500.0)
		schedule.ships.append(spawn)
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.get_node("Lighthouse").set_lamp_on(false)
	return night


## Steps the night and its ships by hand, in the order the game does.
func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)
		for route: Node in night.get_node("Routes").get_children():
			for ship: Ship in route.get_children():
				ship.set_physics_process(false)
				if not ship.is_queued_for_deletion():
					ship._physics_process(DELTA)


func test_night_pays_for_the_safe_exit_and_not_for_the_wreck() -> void:
	var coins_before: int = GameState.coins
	var night: Node2D = _add_night()
	watch_signals(night)
	_run_night(night, BALANCE.first_ship_delay_s + 15.0)
	assert_eq(night.get_saved_count(), 1)
	assert_eq(night.get_wrecked_count(), 1)
	assert_eq(night.get_night_coins(), 10)
	assert_signal_emit_count(night, "night_coins_changed", 1)
	assert_eq((night.get_node("Hud/Root/SafeArea/Coins/Amount") as Label).text, "10")
	assert_eq(GameState.coins, coins_before + 10, "The keeper keeps the night's coins")


## The fog horn button keeps its own touches (test_touch.gd); every other touch goes through.
func test_hud_takes_no_touches_but_the_horn_buttons() -> void:
	var hud: NightHud = HUD_SCENE.instantiate()
	add_child_autofree(hud)
	var controls: Array[Node] = hud.find_children("*", "Control", true, false)
	assert_gt(controls.size(), 0)
	for control: Control in controls:
		if control is HornButton:
			# PASS, so a drag from a finger that went down elsewhere goes on through it.
			assert_eq(control.mouse_filter, Control.MOUSE_FILTER_PASS)
			continue
		assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, str(control.name))


func test_safe_insets_are_scaled_into_view_pixels() -> void:
	var window: Vector2 = Vector2(1440.0, 3200.0)
	var safe: Rect2 = Rect2(0.0, 128.0, 1440.0, 3000.0)
	var insets: Vector4 = SafeAreaMargin.safe_insets(safe, window, window * 0.75)
	assert_eq(insets, Vector4(0.0, 96.0, 0.0, 54.0))
	assert_eq(SafeAreaMargin.safe_insets(safe, Vector2.ZERO, window), Vector4.ZERO)
