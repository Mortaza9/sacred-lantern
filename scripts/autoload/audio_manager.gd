extends Node
## Plays music, ambience and sound effects, and triggers haptics.
## Scenes call AudioManager instead of creating their own music players.
## A sound file that has not been added yet is silent, not an error.
## Every button in the game taps when pressed: AudioManager hooks each BaseButton as it enters
## the tree. A button that makes its own sound joins QUIET_BUTTON_GROUP to stay out of it.

## A sound was asked for, whether or not its file is there.
signal sound_requested(path: String)
signal waves_stopped
## A weather loop started (its stream) or stopped (null).
signal weather_changed(stream: AudioStream)
signal vibration_requested(duration_ms: int)
signal day_ambience_started
signal day_ambience_stopped

## Adding a file at one of these paths is all it takes to hear it.
const WAVES_PATH: String = "res://audio/waves_loop.ogg"
const SAFE_CHIME_PATH: String = "res://audio/safe_chime.wav"
const WRECK_THUD_PATH: String = "res://audio/wreck_thud.wav"
## Mixer buses. Ambience (waves, rain) goes through Effects, so one slider sets both.
const MUSIC_BUS: StringName = &"Music"
const EFFECTS_BUS: StringName = &"Effects"
const AMBIENCE_BUS: StringName = &"Ambience"

const LETTER_OPEN_PATH: String = "res://audio/letter_open.ogg"
const UI_TAP_PATH: String = "res://audio/ui_tap.ogg"
const COIN_PATH: String = "res://audio/coin.ogg"
const LAMP_CLICK_PATH: String = "res://audio/lamp_click.ogg"
const OIL_EMPTY_PATH: String = "res://audio/oil_empty.ogg"
## The day's ambience: a breeze and far-off gulls, both loops.
const WIND_PATH: String = "res://audio/wind_loop.wav"
const GULLS_PATH: String = "res://audio/gulls_loop.wav"
## The day's music, on the title and the day hub. Loops.
const DAY_MUSIC_PATH: String = "res://audio/music/vaporware.mp3"
## Buttons in this group play their own sound instead of the tap.
const QUIET_BUTTON_GROUP: StringName = &"quiet_button"

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
## Weather sounds such as rain, played over the waves.
var weather_player: AudioStreamPlayer
var wind_player: AudioStreamPlayer
var gulls_player: AudioStreamPlayer
var haptics_enabled: bool = true

var _waves: AudioStream
var _safe_chime: AudioStream
var _wreck_thud: AudioStream
var _letter_open: AudioStream
var _ui_tap: AudioStream
var _coin: AudioStream
var _lamp_click: AudioStream
var _oil_empty: AudioStream
var _wind: AudioStream
var _gulls: AudioStream
var _day_music: AudioStream


func _ready() -> void:
	_add_bus(MUSIC_BUS, &"Master")
	_add_bus(EFFECTS_BUS, &"Master")
	_add_bus(AMBIENCE_BUS, EFFECTS_BUS)
	music_player = _add_player(MUSIC_BUS)
	ambience_player = _add_player(AMBIENCE_BUS)
	weather_player = _add_player(AMBIENCE_BUS)
	wind_player = _add_player(AMBIENCE_BUS)
	gulls_player = _add_player(AMBIENCE_BUS)
	_waves = _load_loop(WAVES_PATH)
	_wind = _load_loop(WIND_PATH)
	_gulls = _load_loop(GULLS_PATH)
	_safe_chime = _load_one_shot(SAFE_CHIME_PATH)
	_wreck_thud = _load_one_shot(WRECK_THUD_PATH)
	_letter_open = _load_one_shot(LETTER_OPEN_PATH)
	_ui_tap = _load_one_shot(UI_TAP_PATH)
	_coin = _load_one_shot(COIN_PATH)
	_lamp_click = _load_one_shot(LAMP_CLICK_PATH)
	_oil_empty = _load_one_shot(OIL_EMPTY_PATH)
	get_tree().node_added.connect(_on_node_added)
	GameState.settings.changed.connect(apply_settings)
	apply_settings()


## Sets the bus volumes and haptics from GameState.settings. A volume of 0 mutes its bus.
func apply_settings() -> void:
	var s: GameSettings = GameState.settings
	_set_bus_volume(MUSIC_BUS, s.music_volume)
	_set_bus_volume(EFFECTS_BUS, s.effects_volume)
	haptics_enabled = s.haptics


func bus_volume_linear(bus: StringName) -> float:
	var index: int = AudioServer.get_bus_index(bus)
	if index == -1:
		return 0.0
	if AudioServer.is_bus_mute(index):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))


## The sound at path, or null when there is no imported file there.
func load_sound(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


## Starts the wave loop. It carries on unbroken if it is already playing.
func start_waves() -> void:
	sound_requested.emit(WAVES_PATH)
	play_ambience(_waves)


func stop_waves() -> void:
	ambience_player.stop()
	waves_stopped.emit()


## Starts a weather's loop over the waves, in place of any other. Null only stops it.
func start_weather(stream: AudioStream) -> void:
	if stream == null:
		stop_weather()
		return
	if weather_player.stream == stream and weather_player.playing:
		return
	_set_looping(stream, true)
	weather_player.stream = stream
	weather_player.play()
	weather_changed.emit(stream)


func stop_weather() -> void:
	if weather_player.playing:
		weather_changed.emit(null)
	weather_player.stop()


## The chime and light vibration for a ship that left safely.
func play_safe_exit() -> void:
	sound_requested.emit(SAFE_CHIME_PATH)
	play_sfx(_safe_chime)
	vibrate(GameState.balance.vibrate_safe_ms)


## The chime alone, as a sample of the effects volume.
func play_safe_exit_sound() -> void:
	sound_requested.emit(SAFE_CHIME_PATH)
	play_sfx(_safe_chime)


## The thud and heavy vibration for a ship striking a rock.
func play_wreck_hit() -> void:
	sound_requested.emit(WRECK_THUD_PATH)
	play_sfx(_wreck_thud)
	vibrate(GameState.balance.vibrate_wreck_ms)


## The rustle of a letter being unfolded.
func play_letter_open() -> void:
	sound_requested.emit(LETTER_OPEN_PATH)
	play_sfx(_letter_open)


## A soft tap for a button press.
func play_ui_tap() -> void:
	sound_requested.emit(UI_TAP_PATH)
	play_sfx(_ui_tap)


## Coins changing hands: the night's pay on the results card, or a purchase.
func play_coin() -> void:
	sound_requested.emit(COIN_PATH)
	play_sfx(_coin)


## The lamp switched on or off by the keeper.
func play_lamp_click() -> void:
	sound_requested.emit(LAMP_CLICK_PATH)
	play_sfx(_lamp_click)


## The lamp going out because the tank ran dry.
func play_oil_empty() -> void:
	sound_requested.emit(OIL_EMPTY_PATH)
	play_sfx(_oil_empty)


## Starts or stops the day's sound: the breeze, the gulls and the day music. Starting carries
## on unbroken if they are already playing, so going from the title to the day hub does not
## restart them.
func set_day_ambience(on: bool) -> void:
	var was_playing: bool = wind_player.playing or gulls_player.playing
	if not on:
		wind_player.stop()
		gulls_player.stop()
		if _day_music != null and music_player.stream == _day_music:
			music_player.stop()
		if was_playing:
			day_ambience_stopped.emit()
		return
	sound_requested.emit(WIND_PATH)
	sound_requested.emit(GULLS_PATH)
	sound_requested.emit(DAY_MUSIC_PATH)
	# Loaded on the first day, not at launch: it is the largest sound file.
	if _day_music == null:
		_day_music = _load_loop(DAY_MUSIC_PATH)
	if _day_music != null:
		play_music(_day_music)
	if was_playing:
		return
	_play_on(wind_player, _wind)
	_play_on(gulls_player, _gulls)
	day_ambience_started.emit()


func play_music(stream: AudioStream) -> void:
	if music_player.stream == stream and music_player.playing:
		return
	music_player.stream = stream
	music_player.play()


func play_ambience(stream: AudioStream) -> void:
	if stream == null or (ambience_player.stream == stream and ambience_player.playing):
		return
	ambience_player.stream = stream
	ambience_player.play()


func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = EFFECTS_BUS
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func vibrate(duration_ms: int) -> void:
	if not haptics_enabled:
		return
	vibration_requested.emit(duration_ms)
	Input.vibrate_handheld(duration_ms)


func _load_loop(path: String) -> AudioStream:
	var stream: AudioStream = load_sound(path)
	_set_looping(stream, true)
	return stream


func _load_one_shot(path: String) -> AudioStream:
	var stream: AudioStream = load_sound(path)
	_set_looping(stream, false)
	return stream


func _play_on(player: AudioStreamPlayer, stream: AudioStream) -> void:
	if stream == null:
		return
	player.stream = stream
	player.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node as BaseButton
		# A button that leaves the tree and comes back keeps its one connection.
		var tap: Callable = _on_button_pressed.bind(button)
		if not button.pressed.is_connected(tap):
			button.pressed.connect(tap)


## The group is checked on press, so a script may add its button to it in _ready().
func _on_button_pressed(button: BaseButton) -> void:
	if not button.is_in_group(QUIET_BUTTON_GROUP):
		play_ui_tap()


func _add_bus(bus: StringName, send: StringName) -> void:
	if AudioServer.get_bus_index(bus) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, send)


func _add_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _set_bus_volume(bus: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, linear <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))


## Loops are set here, so the files' import settings cannot get them wrong.
func _set_looping(stream: AudioStream, looping: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = looping
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = looping
	elif stream is AudioStreamWAV and not looping:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif (
		stream is AudioStreamWAV
		and (stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED
	):
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
