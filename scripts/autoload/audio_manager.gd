extends Node
## Plays music, ambience and sound effects, and triggers haptics.
## Scenes call AudioManager instead of creating their own music players.

var music_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var haptics_enabled: bool = true


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	ambience_player = AudioStreamPlayer.new()
	add_child(music_player)
	add_child(ambience_player)


func play_music(stream: AudioStream) -> void:
	if music_player.stream == stream and music_player.playing:
		return
	music_player.stream = stream
	music_player.play()


func play_ambience(stream: AudioStream) -> void:
	ambience_player.stream = stream
	ambience_player.play()


func play_sfx(stream: AudioStream) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func vibrate(duration_ms: int = 30) -> void:
	if haptics_enabled:
		Input.vibrate_handheld(duration_ms)
