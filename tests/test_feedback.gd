extends GutTest
## Tests for the sounds and vibrations a night asks AudioManager for. What is asked is
## checked, not what is heard, so no sound file needs to be there.

const BALANCE: Balance = preload("res://tests/fixtures/balance.tres")
const FISHING_BOAT: ShipType = preload("res://tests/fixtures/fishing_boat.tres")
const NIGHT_SCENE: PackedScene = preload("res://scenes/night/night.tscn")
const DELTA: float = 1.0 / 60.0
const ROCK_POSITION: Vector2 = Vector2(400.0, 500.0)
const ROCK_RADIUS: float = 70.0
## Upstream of the rock and just below it, so a dark fishing boat wrecks.
const DANGER_START: Vector2 = ROCK_POSITION + Vector2(-145.0, 95.0)
const CLEAR_START: Vector2 = Vector2(0.0, 1500.0)
## Long enough to still be sailing when the night's time is up.
const ENDLESS_PX: float = 8000.0
## Wide enough that no ship here leaves it.
const ENDLESS_VIEW: Rect2 = Rect2(-10000.0, -10000.0, 20000.0, 20000.0)
const MISSING_PATH: String = "res://audio/not_there.wav"

## Sounds and vibrations asked for since the night was added, in order.
var _sounds: Array[String] = []
var _vibrations: Array[int] = []
## The game's own tuning, put back after each test. The night reads GameState.balance.
var _shipped_balance: Balance


func before_each() -> void:
	_shipped_balance = GameState.balance
	GameState.balance = BALANCE
	GameState.from_dict({})
	_sounds.clear()
	_vibrations.clear()
	AudioManager.sound_requested.connect(_on_sound_requested)
	AudioManager.vibration_requested.connect(_on_vibration_requested)


func after_each() -> void:
	AudioManager.sound_requested.disconnect(_on_sound_requested)
	AudioManager.vibration_requested.disconnect(_on_vibration_requested)
	AudioManager.haptics_enabled = true
	AudioManager.stop_waves()
	AudioManager.ambience_player.stream = null
	GameState.balance = _shipped_balance
	GameState.selected_night = null
	GameState.last_night_result = null
	GameState.from_dict({})


func _on_sound_requested(path: String) -> void:
	_sounds.append(path)


func _on_vibration_requested(duration_ms: int) -> void:
	_vibrations.append(duration_ms)


func _spawn(from: Vector2, length: float) -> ShipSpawn:
	var spawn: ShipSpawn = ShipSpawn.new()
	spawn.ship_type = FISHING_BOAT
	spawn.route = Curve2D.new()
	spawn.route.add_point(from)
	spawn.route.add_point(from + Vector2(length, 0.0))
	return spawn


## A dark night with one rock that only steps when the test says so.
func _add_night(spawns: Array[ShipSpawn]) -> Node2D:
	var rock: RockData = RockData.new()
	rock.position = ROCK_POSITION
	rock.radius = ROCK_RADIUS
	var schedule: NightSchedule = NightSchedule.new()
	schedule.rocks = [rock]
	schedule.ships = spawns
	GameState.selected_night = schedule
	var night: Node2D = NIGHT_SCENE.instantiate()
	add_child_autofree(night)
	night.set_physics_process(false)
	night.set_view(ENDLESS_VIEW)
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


func _run_until_wrecked(night: Node2D) -> void:
	while night.get_wrecked_count() == 0:
		_run_night(night, DELTA)


func _ships(night: Node2D) -> Array[Ship]:
	var ships: Array[Ship] = []
	for route: Node in night.get_node("Routes").get_children():
		for ship: Node in route.get_children():
			ships.append(ship as Ship)
	return ships


func test_waves_play_on_under_the_results_card() -> void:
	watch_signals(AudioManager)
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	assert_eq(_sounds, [AudioManager.WAVES_PATH] as Array[String])
	_run_night(night, BALANCE.night_duration_s - 1.0)
	assert_signal_not_emitted(AudioManager, "waves_stopped")
	_run_night(night, 2.0)
	assert_signal_not_emitted(AudioManager, "waves_stopped")
	assert_eq(_sounds.count(AudioManager.WAVES_PATH), 1)


func test_leaving_the_night_stops_the_waves() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	watch_signals(AudioManager)
	remove_child(night)
	assert_signal_emitted(AudioManager, "waves_stopped")


## "Play again" leaves a finished, frozen night, which must still take its waves with it.
func test_leaving_from_the_results_card_stops_the_waves() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, 80.0)])
	_run_night(night, BALANCE.first_ship_delay_s + 3.0)
	assert_not_null(night.get_node_or_null("Results"))
	watch_signals(AudioManager)
	remove_child(night)
	assert_signal_emitted(AudioManager, "waves_stopped")


func test_safe_exit_chimes_and_vibrates_once() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, 80.0)])
	var ship_path: Array[String] = [AudioManager.WAVES_PATH, AudioManager.SAFE_CHIME_PATH]
	_run_night(night, BALANCE.first_ship_delay_s + 5.0)
	assert_eq(_sounds, ship_path)
	assert_eq(_vibrations, [BALANCE.vibrate_safe_ms] as Array[int])


func test_ship_already_counted_is_silent() -> void:
	var night: Node2D = _add_night([_spawn(CLEAR_START, ENDLESS_PX)])
	_run_night(night, BALANCE.first_ship_delay_s + 1.0)
	var ship: Ship = _ships(night)[0]
	ship.count_as_saved()
	ship.count_as_saved()
	ship.step_night(DELTA, false, GameState.selected_night.rocks)
	# The night ends with it still afloat.
	_run_night(night, BALANCE.night_duration_s)
	assert_eq(_sounds.count(AudioManager.SAFE_CHIME_PATH), 1)
	assert_eq(_vibrations.size(), 1)


func test_each_ship_saved_by_the_end_of_the_night_chimes() -> void:
	var night: Node2D = _add_night(
		[_spawn(CLEAR_START, ENDLESS_PX), _spawn(CLEAR_START + Vector2(0.0, 100.0), ENDLESS_PX)]
	)
	_run_night(night, BALANCE.night_duration_s + 1.0)
	assert_eq(_sounds.count(AudioManager.SAFE_CHIME_PATH), 2)
	assert_eq(_vibrations.size(), 2)


func test_wreck_thuds_and_vibrates_once_when_the_bow_reaches_the_rock() -> void:
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0)])
	_run_until_wrecked(night)
	assert_does_not_have(_sounds, AudioManager.WRECK_THUD_PATH, "Not as the meter fills")
	_run_night(night, BALANCE.wreck_veer_duration_s - 2.0 * DELTA)
	assert_does_not_have(_sounds, AudioManager.WRECK_THUD_PATH, "Still swinging")
	assert_eq(_vibrations.size(), 0)
	_run_night(night, 3.0 * DELTA)
	assert_eq(_sounds.count(AudioManager.WRECK_THUD_PATH), 1)
	assert_eq(_vibrations, [BALANCE.vibrate_wreck_ms] as Array[int])
	_run_night(night, BALANCE.wreck_fade_duration_s + 1.0)
	assert_eq(_sounds.count(AudioManager.WRECK_THUD_PATH), 1)
	assert_eq(_vibrations.size(), 1)
	assert_does_not_have(_sounds, AudioManager.SAFE_CHIME_PATH)


func test_night_that_ends_mid_veer_has_no_thud() -> void:
	var night: Node2D = _add_night([_spawn(DANGER_START, 500.0)])
	_run_until_wrecked(night)
	night._elapsed_s = BALANCE.night_duration_s
	_run_night(night, BALANCE.wreck_veer_duration_s + 1.0)
	assert_not_null(night.get_node_or_null("Results"))
	assert_does_not_have(_sounds, AudioManager.WRECK_THUD_PATH)
	assert_eq(_vibrations.size(), 0)


func test_haptics_off_means_no_vibration() -> void:
	AudioManager.haptics_enabled = false
	AudioManager.play_safe_exit()
	AudioManager.play_wreck_hit()
	assert_eq(_vibrations.size(), 0)
	assert_eq(_sounds.size(), 2)


func test_missing_file_is_silent_and_not_an_error() -> void:
	assert_null(AudioManager.load_sound(MISSING_PATH))
	var players: int = AudioManager.get_child_count()
	AudioManager.play_sfx(null)
	AudioManager.play_ambience(null)
	assert_eq(AudioManager.get_child_count(), players)
	assert_false(AudioManager.ambience_player.playing)


func test_waves_already_playing_are_not_restarted_or_doubled() -> void:
	var stream: AudioStreamGenerator = AudioStreamGenerator.new()
	var players: int = AudioManager.get_child_count()
	AudioManager.play_ambience(stream)
	var playback: AudioStreamPlayback = AudioManager.ambience_player.get_stream_playback()
	AudioManager.play_ambience(stream)
	assert_true(AudioManager.ambience_player.playing)
	assert_same(AudioManager.ambience_player.get_stream_playback(), playback)
	assert_eq(AudioManager.get_child_count(), players)
