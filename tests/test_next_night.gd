extends GutTest
## Tests for what one night leaves behind: the keeper keeps its coins and the next day dawns
## with the supply boat's oil, while nothing of the night itself carries into the next one.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const DELTA: float = 1.0 / 60.0
const CLEAR_START: Vector2 = Vector2(0.0, 1500.0)
## Wide enough that no ship here leaves it.
const ENDLESS_VIEW: Rect2 = Rect2(-10000.0, -10000.0, 20000.0, 20000.0)
## Long enough for the one short ship to appear and finish its route.
const WHOLE_NIGHT_S: float = 8.0

var _unlocked: bool
## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance
## The game's own nights, put back after each test.
var _shipped_nights: Array[NightSchedule] = []


func before_all() -> void:
	_unlocked = GameState.full_game_unlocked


func before_each() -> void:
	_shipped_balance = GameState.balance
	_shipped_nights.assign(GameState.nights)
	GameState.balance = BALANCE
	GameState.from_dict({})
	GameState.last_night_result = null


func after_each() -> void:
	GameState.balance = _shipped_balance
	GameState.nights.assign(_shipped_nights)
	GameState.night_layout = null
	GameState.selected_weather = null
	GameState.full_game_unlocked = _unlocked
	GameState.selected_night = null
	GameState.last_night_result = null
	GameState.from_dict({})


## A night with one ship that sails a short way, clear of everything.
func _schedule() -> NightSchedule:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = Curve2D.new()
	spawn.route.add_point(CLEAR_START)
	spawn.route.add_point(CLEAR_START + Vector2(80.0, 0.0))
	var schedule: NightSchedule = NightSchedule.new()
	schedule.ships = [spawn]
	return schedule


func _add_night() -> Node2D:
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(NightRules.rect_view(ENDLESS_VIEW))
	return night


func _run_night(night: Node2D, seconds: float) -> void:
	for i: int in roundi(seconds / DELTA):
		night._physics_process(DELTA)
		for route: Node in night.get_node("Routes").get_children():
			for ship: Ship in route.get_children():
				ship.set_physics_process(false)
				if not ship.is_queued_for_deletion() and ship.can_process():
					ship._physics_process(DELTA)


## Plays a night that runs out of oil and saves its ship, then leaves it as "Continue" does.
func _play_a_night_and_leave_it() -> void:
	GameState.selected_night = _schedule()
	var night: Node2D = _add_night()
	GameState.set_oil(1.0)
	_run_night(night, WHOLE_NIGHT_S)
	assert_eq(GameState.last_night_result.oil_left_ratio, 0.0)
	assert_eq(GameState.oil, BALANCE.oil_ration_per_day, "Dawn brings the ration to an empty tank")
	assert_eq(GameState.last_night_result.coins, 10)
	night.queue_free()
	await wait_process_frames(2)


func test_the_next_night_starts_with_a_lit_lamp_the_dawn_oil_and_no_score() -> void:
	await _play_a_night_and_leave_it()
	var night: Node2D = _add_night()
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	assert_true(lighthouse.is_lamp_on())
	lighthouse.set_lamp_on(false)
	lighthouse.set_lamp_on(true)
	assert_true(lighthouse.is_lamp_on(), "The lock from the empty tank is gone")
	assert_eq(GameState.oil, BALANCE.oil_ration_per_day)
	var gauge: OilGauge = night.get_node("Hud/Root/SafeArea/Oil")
	assert_false(gauge.is_empty())
	assert_false(gauge.is_low())
	assert_eq((night.get_node("Hud/Root/SafeArea/Coins/Amount") as Label).text, "0")
	assert_eq(night.get_saved_count(), 0)
	assert_eq(night.get_night_coins(), 0)
	assert_null(night.get_node_or_null("Results"))


func test_replaying_a_night_brings_the_same_ships_and_counts_only_that_run() -> void:
	await _play_a_night_and_leave_it()
	var night: Node2D = _add_night()
	assert_eq(GameState.selected_night.ships.size(), 1)
	_run_night(night, WHOLE_NIGHT_S)
	assert_eq(GameState.last_night_result.saved, 1)
	assert_eq(GameState.last_night_result.coins, 10)
	assert_eq(GameState.coins, 20, "Each night's coins are kept")
	assert_eq(GameState.day, 3)


func test_a_night_saves_the_day_before_it_then_the_dawn_after_it() -> void:
	GameState.add_coins(500)
	GameState.set_oil(30.0)
	var before: Dictionary = GameState.to_dict().duplicate(true)
	GameState.selected_night = _schedule()
	var night: Node2D = _add_night()
	(night.get_node("Lighthouse") as Lighthouse).set_lamp_on(false)
	assert_eq_deep(JSON.parse_string(_save_text()), JSON.parse_string(JSON.stringify(before)))
	_run_night(night, WHOLE_NIGHT_S)
	assert_not_null(night.get_node_or_null("Results"))
	var after: Dictionary = JSON.parse_string(_save_text())
	assert_eq(int(after["day"]), 2)
	assert_eq(int(after["coins"]), 510)
	assert_eq(float(after["oil"]), 75.0, "30 left plus the ration, capped at the tank")
	assert_eq(int(after["ships_saved_total"]), 1)


func test_the_prototype_night_plays_without_the_full_game_and_unlocks_nothing() -> void:
	GameState.full_game_unlocked = false
	watch_signals(Purchases)
	GameState.selected_night = _schedule()
	var night: Node2D = _add_night()
	_run_night(night, WHOLE_NIGHT_S)
	assert_eq(GameState.last_night_result.saved, 1)
	assert_false(GameState.full_game_unlocked)
	assert_signal_not_emitted(Purchases, "unlock_changed")


func _save_text() -> String:
	if not FileAccess.file_exists(SaveManager.save_path):
		return ""
	return FileAccess.get_file_as_string(SaveManager.save_path)


func _finger(lighthouse: Lighthouse, index: int, offset: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = index
	event.position = lighthouse.screen_point(offset)
	event.pressed = pressed
	lighthouse._unhandled_input(event)


## Fingers still down when the night ends send releases the frozen night never sees.
func test_no_finger_stays_claimed_after_the_night_or_into_the_next() -> void:
	GameState.selected_night = _schedule()
	var night: Node2D = _add_night()
	var lighthouse: Lighthouse = night.get_node("Lighthouse")
	_finger(lighthouse, 0, Vector2(-400.0, 0.0), true)
	_finger(lighthouse, 1, Vector2.ZERO, true)
	_run_night(night, WHOLE_NIGHT_S)
	assert_not_null(night.get_node_or_null("Results"))
	assert_eq(lighthouse._aim_finger, Lighthouse.NO_FINGER)
	assert_eq(lighthouse._lamp_finger, Lighthouse.NO_FINGER)
	night.queue_free()
	await wait_process_frames(2)
	var next: Node2D = _add_night()
	var next_lighthouse: Lighthouse = next.get_node("Lighthouse")
	assert_eq(next_lighthouse._aim_finger, Lighthouse.NO_FINGER)
	assert_eq(next_lighthouse._lamp_finger, Lighthouse.NO_FINGER)
	_finger(next_lighthouse, 1, Vector2.ZERO, false)
	assert_true(next_lighthouse.is_lamp_on(), "The old lamp press does not carry over")


func test_back_does_not_quit_while_a_night_or_its_results_are_up() -> void:
	var before: bool = get_tree().quit_on_go_back
	get_tree().quit_on_go_back = true
	GameState.selected_night = _schedule()
	var night: Node2D = _add_night()
	assert_false(get_tree().quit_on_go_back)
	_run_night(night, WHOLE_NIGHT_S)
	assert_not_null(night.get_node_or_null("Results"))
	assert_false(get_tree().quit_on_go_back)
	remove_child(night)
	assert_true(get_tree().quit_on_go_back, "The day hub gets the usual behaviour back")
	get_tree().quit_on_go_back = before


## The same day of the same game always plays the same night, mirrored or not, also after a
## save and load, as nothing about it is saved.
func test_the_same_day_plays_the_same_variant_also_after_loading() -> void:
	var night: NightSchedule = _schedule()
	night.id = "test_night"
	GameState.nights.assign([night])
	var seen_mirrored: bool = false
	var seen_plain: bool = false
	for run_seed: int in 8:
		GameState.run_seed = run_seed
		for day: int in range(1, 9):
			GameState.day = day
			var tonight: NightSchedule = GameState.tonight()
			var mirrored: bool = NightVariants.is_mirrored(day, run_seed, BALANCE)
			var expected: String = "test_night~mirror" if mirrored else "test_night"
			assert_eq(tonight.id, expected, "seed %d day %d" % [run_seed, day])
			assert_same(GameState.tonight(), tonight, "asking again gives the same night")
			var saved: String = JSON.stringify(GameState.to_save_dict())
			GameState.from_dict(JSON.parse_string(saved))
			assert_eq(GameState.tonight().id, expected, "seed %d day %d loaded" % [run_seed, day])
			seen_mirrored = seen_mirrored or mirrored
			seen_plain = seen_plain or not mirrored
	assert_true(seen_mirrored and seen_plain, "both variants were tried")


func test_a_night_that_cannot_mirror_is_always_played_as_written() -> void:
	var night: NightSchedule = _schedule()
	night.can_mirror = false
	GameState.nights.assign([night])
	for day: int in range(1, 21):
		GameState.day = day
		assert_same(GameState.tonight(), night)


## A layout made for the night as written is never reused for its mirrored copy.
func test_a_mirrored_night_is_laid_out_for_its_own_routes() -> void:
	var night: NightSchedule = _schedule()
	night.id = "test_night"
	var mirrored: NightSchedule = NightVariants.mirrored(night, GameState.mirror_width_px())
	GameState.night_layout = HazardLayout.new()
	GameState.night_layout.night_id = night.id
	GameState.begin_night(mirrored)
	assert_eq(GameState.night_layout.night_id, "test_night~mirror")
