extends Node
## Writes GameState to user://save.json. Writes go to a temporary file first and are
## then renamed, so a crash mid-write never corrupts the save.

const SAVE_PATH: String = "user://save.json"
const TEMP_PATH: String = "user://save.json.tmp"


func _ready() -> void:
	load_game()


func _notification(what: int) -> void:
	# Save when the app goes to the background or is closed.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func save_game() -> bool:
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot write %s" % TEMP_PATH)
		return false
	file.store_string(JSON.stringify(GameState.to_dict(), "\t"))
	file.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists("save.json"):
		dir.remove("save.json")
	return dir.rename("save.json.tmp", "save.json") == OK


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("SaveManager: save file unreadable, starting fresh")
		return false
	GameState.from_dict(data)
	return true


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
