extends SceneTree
## Every person's face in the village light, big, for judging skin, eyes and blinks:
##   Godot --path . --script res://tools/capture_faces.gd -- --tag=x [--who=boy,girl] [--blink=0,0.5,1]
##   [--talk=0.6] [--turn=0,35] [--far] (play distance) [--without=gi,shadow,ao,fill]
## One picture per person: a row for every --turn, a column for every --blink. build/look/<tag>_<who>.png

const TOWN: String = "res://game/world/greybox/greybox_village.tscn"
const SPOT: Vector3 = Vector3(-9.0, 0.0, 21.0)
const FAR_SPOT: Vector3 = Vector3(-15.6, 0.0, 8.0)
const TILE: Vector2i = Vector2i(480, 480)

var _args: Dictionary[String, String] = {
	"tag": "faces",
	"who": "boy,tygrytsa,postman,grandma,girl,farmer,baker,toy_maker,clock_maker,man,woman",
	"blink": "0",
	"turn": "0",
	"talk": "0",
	"without": "",
}
var _far: bool = false


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	root.set_disable_input(true)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--far":
			_far = true
		elif arg.contains("="):
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	# Loaded here, not by name: that would compile it before the autoloads exist.
	(load("res://game/art/looks.gd") as GDScript).call("read", OS.get_cmdline_user_args())
	seed(5)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/faces")
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	_run.call_deferred()


func _run() -> void:
	var town: Node = (load(TOWN) as PackedScene).instantiate()
	root.add_child(town)
	((root.get_node("SaveSystem")).get("settings") as Dictionary)["microphone"] = false
	(town.get("learning") as Node).set("is_busy", func() -> bool: return true)
	var camera: Camera3D = Camera3D.new()
	town.add_child(camera)
	camera.fov = 20.0
	var without: PackedStringArray = _args["without"].split(",")
	for node: Node in town.find_children("*", "WorldEnvironment", true, false):
		var look: Environment = (node as WorldEnvironment).environment
		if without.has("gi"):
			look.sdfgi_enabled = false
		if without.has("ao"):
			look.ssao_enabled = false
	for node: Node in town.find_children("*", "DirectionalLight3D", true, false):
		if without.has("shadow"):
			(node as DirectionalLight3D).shadow_enabled = false
		if without.has("sun"):
			(node as DirectionalLight3D).visible = false
	var blinks: PackedStringArray = _args["blink"].split(",")
	var turns: PackedStringArray = _args["turn"].split(",")
	for who: String in _args["who"].split(","):
		var person: Node3D = (load("res://game/art/people_model.gd") as GDScript).call("make", who)
		town.add_child(person)
		person.global_position = FAR_SPOT if _far else SPOT
		if without.has("fill"):
			(person.get_node("Fill") as Light3D).visible = false
		var face: MeshInstance3D = person.find_child("Face", true, false)
		for child: Node in person.get_children():
			if child.get_script() != null:
				child.process_mode = Node.PROCESS_MODE_DISABLED
		(person.get_node("AnimationPlayer") as AnimationPlayer).speed_scale = 0.0
		var sheet: Image = Image.create_empty(
			TILE.x * blinks.size(), TILE.y * turns.size(), false, Image.FORMAT_RGB8
		)
		for row: int in turns.size():
			person.rotation.y = PI + deg_to_rad(float(turns[row]))
			for column: int in blinks.size():
				var lids: float = float(blinks[column])
				face.set_blend_shape_value(face.find_blend_shape_by_name(&"blink"), lids)
				var arc: int = face.find_blend_shape_by_name(&"blink_arc")
				if arc >= 0:
					face.set_blend_shape_value(arc, 4.0 * lids * (1.0 - lids))
				face.set_blend_shape_value(face.find_blend_shape_by_name(&"talk"), float(_args["talk"]))
				await process_frame
				var head: Vector3 = (person.find_child("Head", true, false) as Node3D).global_position
				head.y += 0.17 * person.scale.x
				var away: float = 9.0 if _far else 1.5 * person.scale.x
				camera.look_at_from_position(head + Vector3(0, (0.3 if _far else 0.12) * away, away), head)
				camera.make_current()
				for i: int in 70 if column + row == 0 else 14:
					await process_frame
				RenderingServer.force_draw(false)
				var shot: Image = root.get_texture().get_image()
				var side: int = shot.get_height()
				shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, 0, side, side))
				shot.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
				shot.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, TILE), Vector2i(column * TILE.x, row * TILE.y))
		var path: String = "res://build/look/%s_%s.png" % [_args["tag"], who]
		sheet.save_png(ProjectSettings.globalize_path(path))
		print("FACE ", path)
		person.queue_free()
	quit()
