extends Node
## Writes GameState to user://save.json, and the player's settings to user://settings.json.
## Writes go to a temporary file first and are then renamed, so a crash mid-write never
## corrupts the save. Saves at every phase change, after every purchase, after a letter is
## first read, and when the app is paused, closed or left with Back, but only once a
## game has been loaded or started, so opening the title and leaving writes nothing.
## Settings are their own file, so a new game keeps them and they never make "Continue" show.
## They are written shortly after each change.

const SAVE_PATH: String = "user://save.json"
const SETTINGS_PATH: String = "user://settings.json"

## Where the save lives. Tests point it somewhere else (tests/pre_run.gd).
var save_path: String = SAVE_PATH
var settings_path: String = SETTINGS_PATH
## True once there is a game worth saving: one was loaded, or the phase changed.
var _game_active: bool = false
## Waits a moment after a settings change before writing them.
var _settings_timer: Timer


func _ready() -> void:
	_settings_timer = Timer.new()
	_settings_timer.one_shot = true
	_settings_timer.wait_time = GameState.balance.settings_save_delay_s
	_settings_timer.timeout.connect(save_settings)
	add_child(_settings_timer)
	load_settings()
	GameState.settings.changed.connect(_settings_timer.start)
	load_game()
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.purchase_made.connect(save_game)
	GameState.letter_read.connect(save_game.unbind(1))


func _notification(what: int) -> void:
	var leaving: Array[int] = [
		NOTIFICATION_APPLICATION_PAUSED,
		NOTIFICATION_WM_CLOSE_REQUEST,
		NOTIFICATION_WM_GO_BACK_REQUEST,
	]
	if what in leaving and _game_active:
		save_game()
	if what in leaving and _settings_timer != null and not _settings_timer.is_stopped():
		_settings_timer.stop()
		save_settings()


func temp_path() -> String:
	return save_path + ".tmp"


func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(temp_path())


func save_game() -> bool:
	if not _write_atomic(save_path, GameState.to_save_dict()):
		return false
	_game_active = true
	return true


func save_settings() -> bool:
	return _write_atomic(settings_path, GameState.settings.to_dict())


## Reads the settings file over the defaults. False, and the settings stay as they are, when it
## is missing or unreadable.
func load_settings() -> bool:
	for path: String in [settings_path, settings_path + ".tmp"]:
		var data: Dictionary = _read(path)
		if not data.is_empty():
			GameState.settings.from_dict(data)
			# Loading is not a change worth writing back.
			_settings_timer.stop()
			return true
	return false


## Reads the save, or the temporary file when the save is missing or unreadable, as after the
## app died between writing one and renaming it. A game from before run_seed gets one.
func load_game() -> bool:
	for path: String in [save_path, temp_path()]:
		var data: Dictionary = _read(path)
		if not data.is_empty():
			GameState.from_dict(data)
			if GameState.run_seed == 0:
				GameState.run_seed = randi()
			_game_active = true
			return true
	return false


func delete_save() -> void:
	for path: String in [save_path, temp_path()]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Writes the temporary file, checks it, and only then puts it in place of path. A failed
## write leaves the old file as it was.
func _write_atomic(path: String, data: Dictionary) -> bool:
	var temp: String = path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot write %s" % temp)
		return false
	var stored: bool = file.store_string(JSON.stringify(data, "\t"))
	var error: Error = file.get_error()
	file.close()
	if not stored or error != OK:
		push_error("SaveManager: writing %s failed (%s)" % [temp, error_string(error)])
		return false
	# Rename replaces the old file in one step on phones; Windows needs the old one gone first.
	if DirAccess.rename_absolute(temp, path) == OK:
		return true
	DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(temp, path) == OK


## The file's dictionary, or an empty one when it is missing or unreadable.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("SaveManager: %s unreadable" % path)
		return {}
	return data


func _on_phase_changed(_phase: int) -> void:
	save_game()
