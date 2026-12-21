extends SceneTree
## Dev helper for graphics work: runs the village windowed, takes the same three shots every time
## and prints the average frame time (vsync off). Run:
## godot --path . --script res://tools/capture_look.gd -- --tag=before
## Shots land in build/look/<tag>_<n>.png.

const SPOTS: Array[Vector3] = [
	Vector3(-14, 0, 8), Vector3(-14, 0, -20), Vector3(10, 0, 4), Vector3(-14, 0, 8)
]
const FRAMES_PER_SPOT: int = 420
const SETTLE_FRAMES: int = 300

var _tag: String = "shot"
var _scene: String = "res://game/world/greybox/greybox_village.tscn"
var _origin: Vector3 = Vector3.ZERO
var _relative: bool = false
var _frame: int = 0
var _village: Node
var _frame_ms: Array[float] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			_tag = arg.substr(6)
		if arg.begins_with("--scene="):
			_scene = arg.substr(8)
			_relative = true
		if arg == "--people=new":
			(load("res://game/art/people_model.gd") as GDScript).set("fresh", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves")
	# A fresh dev profile every run, so the first-meeting close-ups play out the same each time.
	var dev_dir: DirAccess = DirAccess.open("user://dev_saves")
	if dev_dir != null:
		for file: String in dev_dir.get_files():
			dev_dir.remove(file)
	save.call("load_profile")
	var scene: PackedScene = load(_scene)
	_village = scene.instantiate()
	root.add_child(_village)


func _process(delta: float) -> bool:
	_frame += 1
	if _frame == 2:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var spot: int = (_frame - 1) / FRAMES_PER_SPOT
	var local: int = (_frame - 1) % FRAMES_PER_SPOT
	if spot >= SPOTS.size():
		var total: float = 0.0
		for ms: float in _frame_ms:
			total += ms
		var avg: float = total / maxf(_frame_ms.size(), 1.0)
		print(
			"LOOK ",
			_tag,
			" renderer=",
			RenderingServer.get_current_rendering_method(),
			" avg_ms=",
			snappedf(avg, 0.01),
			" fps=",
			snappedf(1000.0 / avg, 0.1)
		)
		return true
	if local == 0 and spot == 3:
		# Fourth shot: a low wide camera looking over the village at the sky.
		var cam: Camera3D = Camera3D.new()
		cam.fov = 60.0
		_village.add_child(cam)
		cam.global_position = Vector3(-10, 2.5, 22)
		cam.look_at(Vector3(0, 7, -30))
		cam.make_current()
	if local == 0 and spot < 3:
		var hero: Node3D = _village.get("hero")
		if _relative:
			if spot == 0:
				_origin = hero.global_position
			hero.global_position = _origin + SPOTS[spot] - SPOTS[0]
		else:
			hero.global_position = SPOTS[spot]
	if local >= SETTLE_FRAMES:
		_frame_ms.append(delta * 1000.0)
	if local == FRAMES_PER_SPOT - 1:
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://build/look/%s_%d.png" % [_tag, spot]))
	return false
