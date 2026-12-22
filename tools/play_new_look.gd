extends SceneTree
## Plays the project as it is now, without building the app. Started by "Play new look.command" in the
## project folder. Its progress is kept in its own folder (user://dev_saves/new_look_<town>), so the real
## save and his first meetings are never touched. --town=england starts after the prologue.
## --save=<name> keeps another folder than new_look. --camera=behind: see TurningCamera.
## --check=<seconds> takes a picture (build/look/new_look.png), prints what is on and closes the game.

const BOOT: String = "res://game/boot.tscn"
const PROLOGUE_DONE: String = "chapter:prologue"

var _check: float = 0.0


func _initialize() -> void:
	var town: String = "ukraine"
	var folder: String = "new_look"
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--town=england":
			town = "england"
		elif arg.begins_with("--save="):
			folder = arg.substr(7).validate_filename()
		elif arg.begins_with("--check="):
			_check = float(arg.substr(8))
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/%s_%s" % [folder, town])
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	if town == "england":
		save.call("mark_encountered", PROLOGUE_DONE)
	change_scene_to_file(BOOT)
	if _check > 0.0:
		_look.call_deferred()


func _look() -> void:
	await create_timer(_check).timeout
	RenderingServer.force_draw(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/look/new_look.png"))
	var save: Node = root.get_node("SaveSystem")
	print(
		(
			"NEW LOOK scene=%s save=%s fps=%d"
			% [current_scene.scene_file_path, save.call("path"), Engine.get_frames_per_second()]
		)
	)
	quit()
