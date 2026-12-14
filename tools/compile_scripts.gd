extends SceneTree
## Loads every GDScript file of the game, its tests and tools, so a script with an error is
## reported even when no scene or test uses it yet. Godot prints each error as it loads.
## Run by tools/check.sh: godot --headless --path . -s res://tools/compile_scripts.gd

const DIRS: Array[String] = ["res://scripts", "res://scenes", "res://tests", "res://tools"]


func _initialize() -> void:
	var paths: Array[String] = []
	for dir: String in DIRS:
		_collect_scripts(dir, paths)
	var failed: Array[String] = []
	for path: String in paths:
		# A script with errors still loads, but cannot be instantiated.
		var script: Script = load(path)
		if script == null or not script.can_instantiate():
			failed.append(path)
	for path: String in failed:
		printerr("Script failed to load: %s" % path)
	print("Compiled %d scripts, %d failed." % [paths.size(), failed.size()])
	quit(failed.size())


func _collect_scripts(dir: String, paths: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			paths.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		_collect_scripts(dir.path_join(sub), paths)
