extends Node
## Plays music, ambience and sound effects, and triggers haptics.
## Scenes call AudioManager instead of creating their own music players.
## A sound file that has not been added yet is silent, not an error.

## A sound was asked for, whether or not its file is there.
signal sound_requested(path: String)
signal waves_stopped
signal vibration_requested(duration_ms: int)

## Adding a file at one of these paths is all it takes to hear it.
const WAVES_PATH: String = "res://audio/waves_loop.ogg"
const SAFE_CHIME_PATH: String = "res://audio/safe_chime.wav"
const WRECK_THUD_PATH: String = "res://audio/wreck_thud.wav"

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var haptics_enabled: bool = true

var _waves: AudioStream
var _safe_chime: AudioStream
var _wreck_thud: AudioStream


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	ambience_player = AudioStreamPlayer.new()
	add_child(music_player)
	add_child(ambience_player)
	_waves = load_sound(WAVES_PATH)
	_safe_chime = load_sound(SAFE_CHIME_PATH)
	_wreck_thud = load_sound(WRECK_THUD_PATH)
	_set_looping(_waves, true)
	_set_looping(_safe_chime, false)
	_set_looping(_wreck_thud, false)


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


## The chime and light vibration for a ship that left safely.
func play_safe_exit() -> void:
	sound_requested.emit(SAFE_CHIME_PATH)
	play_sfx(_safe_chime)
	vibrate(GameState.balance.vibrate_safe_ms)


## The thud and heavy vibration for a ship striking a rock.
func play_wreck_hit() -> void:
	sound_requested.emit(WRECK_THUD_PATH)
	play_sfx(_wreck_thud)
	vibrate(GameState.balance.vibrate_wreck_ms)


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
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func vibrate(duration_ms: int) -> void:
	if not haptics_enabled:
		return
	vibration_requested.emit(duration_ms)
	Input.vibrate_handheld(duration_ms)


## Loops are set here, so the files' import settings cannot get them wrong.
func _set_looping(stream: AudioStream, looping: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = looping
	elif stream is AudioStreamWAV and not looping:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
