class_name ContentLoader
extends RefCounted
## Loads every Resource in a content folder of data/, so adding content needs no code change.


## Every resource in the folder, sorted by file name. Works in exports too, where .tres files
## are remapped.
static func load_all(dir: String) -> Array[Resource]:
	var found: Array[Resource] = []
	if not DirAccess.dir_exists_absolute(dir):
		return found
	var names: PackedStringArray = ResourceLoader.list_directory(dir)
	names.sort()
	for file_name: String in names:
		if file_name.ends_with("/"):
			continue
		var res: Resource = load(dir.path_join(file_name))
		if res != null:
			found.append(res)
	return found
