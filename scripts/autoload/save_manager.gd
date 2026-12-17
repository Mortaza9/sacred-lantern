extends Node
## Writes GameState to user://save.json. Writes go to a temporary file first and are
## then renamed, so a crash mid-write never corrupts the save. Saves at every phase change,
## after every purchase and when the app is paused, closed or left with Back, but only once a
## game has been loaded or started, so opening the title and leaving writes nothing.

const SAVE_PATH: String = "user://save.json"

## Where the save lives. Tests point it somewhere else (tests/pre_run.gd).
var save_path: String = SAVE_PATH
## True once there is a game worth saving: one was loaded, or the phase changed.
var _game_active: bool = false


func _ready() -> void:
	load_game()
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.purchase_made.connect(save_game)


func _notification(what: int) -> void:
	var leaving: Array[int] = [
		NOTIFICATION_APPLICATION_PAUSED,
		NOTIFICATION_WM_CLOSE_REQUEST,
		NOTIFICATION_WM_GO_BACK_REQUEST,
	]
	if what in leaving and _game_active:
		save_game()


func temp_path() -> String:
	return save_path + ".tmp"


func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(temp_path())


## Writes the temporary file, checks it, and only then puts it in place of the save. A failed
## write leaves the old save as it was.
func save_game() -> bool:
	var file := FileAccess.open(temp_path(), FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot write %s" % temp_path())
		return false
	var stored: bool = file.store_string(JSON.stringify(GameState.to_save_dict(), "\t"))
	var error: Error = file.get_error()
	file.close()
	if not stored or error != OK:
		push_error("SaveManager: writing %s failed (%s)" % [temp_path(), error_string(error)])
		return false
	_game_active = true
	# Rename replaces the old save in one step on phones; Windows needs the old one gone first.
	if DirAccess.rename_absolute(temp_path(), save_path) == OK:
		return true
	DirAccess.remove_absolute(save_path)
	return DirAccess.rename_absolute(temp_path(), save_path) == OK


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
