extends SceneTree
## Plays the real game with every new-look switch on, before they become the default. Started by
## "Play new look.command" in the project folder. Its progress is kept in its own folder
## (user://dev_saves/new_look_<town>), so the real save and his first meetings are never touched.
## --town=england starts after the prologue. --check=<seconds> takes a picture
## (build/look/new_look.png), prints what is on and closes the game.

const BOOT: String = "res://game/boot.tscn"
const PROLOGUE_DONE: String = "chapter:prologue"

var _check: float = 0.0


func _initialize() -> void:
	var town: String = "ukraine"
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--town=england":
			town = "england"
		elif arg.begins_with("--check="):
			_check = float(arg.substr(8))
	# Loaded here, not by name: that would compile them before the autoloads exist.
	(load("res://game/art/people_model.gd") as GDScript).set("fresh", true)
	(load("res://game/art/real_materials.gd") as GDScript).set("english", true)
	(load("res://game/ui/ui_tokens.gd") as GDScript).set("crafted", true)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/new_look_%s" % town)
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
