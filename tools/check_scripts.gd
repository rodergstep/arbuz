extends SceneTree
## Loads every script and scene of the game, so that one with an error says so: the import alone keeps quiet
## about it. Part of tools/check.sh.


func _initialize() -> void:
	# The autoloads have to be there first.
	_run.call_deferred()


func _run() -> void:
	for dir: String in ["res://game", "res://tools", "res://content"]:
		_load_all(dir)
	quit()


func _load_all(dir: String) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() in ["gd", "tscn", "tres", "gdshader"]:
			if load(dir.path_join(file)) == null:
				printerr("Failed to load script ", dir.path_join(file))
	for inner: String in DirAccess.get_directories_at(dir):
		_load_all(dir.path_join(inner))
