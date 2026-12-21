extends SceneTree
## Dev helper for the realistic look: the hero corner through the play camera, always the same way, and
## the frame time there (vsync off). About 15 s. Run:
## godot --audio-driver Dummy --path . --script res://tools/capture_corner.gd -- --tag=x [--shots=play,yard]
## Shots land in build/look/<tag>_<shot>.png.

## name: where the boy stands, and which way he faces (degrees; 0 = towards the camera).
const SHOTS: Dictionary[String, Array] = {
	"play": [Vector3(-25.2, 0, 0.6), 25.0],
	"yard": [Vector3(-28.2, 0, 0.2), 160.0],
	"road": [Vector3(-23.4, 0, -4.5), -30.0],
	"start": [Vector3(-14, 0, 8), 0.0],
}
const SETTLE: int = 110
const MEASURE: int = 60

var _tag: String = "corner"
var _shots: PackedStringArray = PackedStringArray(["play", "yard", "road", "start"])
var _town: Node


func _initialize() -> void:
	# The window must not take the keyboard from whoever is using the Mac.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	root.set_disable_input(true)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			_tag = arg.substr(6)
		elif arg.begins_with("--shots="):
			_shots = arg.substr(8).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	seed(5)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/look_%s" % _tag)
	save.call("load_profile")
	(save.get("settings") as Dictionary)["microphone"] = false
	var began: int = Time.get_ticks_msec()
	_town = (load("res://game/world/greybox/greybox_village.tscn") as PackedScene).instantiate()
	root.add_child(_town)
	print("LOAD ms ", Time.get_ticks_msec() - began)
	_run.call_deferred()


func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	(_town.get("learning") as Node).set("is_busy", func() -> bool: return true)
	var hero: Node3D = _town.get("hero")
	var friend: Node3D = _town.get("companion")
	for shot: String in _shots:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		var at: Vector3 = SHOTS[shot][0]
		hero.global_position = at
		friend.global_position = at + Vector3(1.4, 0, 1.0)
		(hero.get("_body") as Node3D).rotation.y = PI + deg_to_rad(SHOTS[shot][1])
		(friend.get("_body") as Node3D).rotation.y = PI - 0.5
		for i: int in SETTLE:
			await process_frame
		var drawn: int = Engine.get_frames_drawn()
		var start: int = Time.get_ticks_usec()
		for i: int in MEASURE:
			await process_frame
		var ms: float = (Time.get_ticks_usec() - start) / 1000.0 / MEASURE
		# macOS stops drawing a window that is covered: then the time and the picture mean nothing.
		if Engine.get_frames_drawn() - drawn < MEASURE - 2:
			print("SHOT %s INVALID: the window was covered" % shot)
			continue
		var image: Image = root.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path("res://build/look/%s_%s.png" % [_tag, shot]))
		print(
			(
				"SHOT %s ms=%.2f gpu=%.2f tris=%d calls=%d"
				% [
					shot,
					ms,
					RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),
					RenderingServer.get_rendering_info(
						RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
					),
					RenderingServer.get_rendering_info(
						RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
					)
				]
			)
		)
	quit()
