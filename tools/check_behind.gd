extends SceneTree
## Dev check of the camera that follows behind him (--camera=behind): keys, holding and clicking from every
## side, and that he stays in the middle of the picture. No window needed. Run:
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tools/check_behind.gd -- --camera=behind \
##   --town=ukraine|england --case=walk|drive|hold|things

const TOWNS: Dictionary[String, String] = {
	"ukraine": "res://game/world/ukraine_village/hill_village.tscn",
	"england": "res://game/world/england/harbour_town.tscn",
}
const SCREEN: Vector2 = Vector2(1280, 720)

var _case: String = "walk"
var _town: Node3D
var _hero: Node3D
var _car: Node3D
var _camera: GDScript
var _heard: Variant
var _fails: int = 0
## The farthest he was from the middle of the picture, in pixels to the side.
var _astray: float = 0.0
## The fastest the camera turned (degrees a second).
var _fastest: float = 0.0


func _initialize() -> void:
	var where: String = "ukraine"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			_case = arg.substr(7)
		elif arg.begins_with("--town="):
			where = arg.substr(7)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/behind_%s_%s" % [where, _case])
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	_town = (load(TOWNS[where]) as PackedScene).instantiate()
	if DisplayServer.get_name() == "headless":
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.add_child(_town)
	(save.get("settings") as Dictionary)["microphone"] = false
	_run.call_deferred()


func _run() -> void:
	_camera = load("res://game/world/play_camera.gd")
	_hero = _town.get("hero")
	_car = _town.get("car")
	(_town.get("learning") as Node).set("is_busy", func() -> bool: return true)
	var pointer: Node = _town.get("pointer")
	pointer.connect("pickable_clicked", func(area: Area3D) -> void: _heard = area)
	pointer.connect("ground_clicked", func(p: Vector3) -> void: _heard = p)
	# Without a goal the story stays where it is: no door or talk takes the keys.
	_town.call("clear_marker")
	await _wait(1.0)
	_judge("the camera turns", bool(_camera.get("turning")))
	match _case:
		"walk":
			await _keys(_hero)
		"drive":
			await _get_in()
			await _keys(_car)
		"hold":
			await _hold(_hero)
			await _get_in()
			await _hold(_car)
		"things":
			await _things()
		_:
			_judge("unknown case", false)
	print("BEHIND %s fails=%d" % [_case, _fails])
	quit(mini(_fails, 1))


func _get_in() -> void:
	# A street with room on both sides.
	var places: Dictionary = _town.get("places")
	if places.has(&"drive_south"):
		_car.global_position = (places[&"drive_south"] as Vector3) + Vector3(0, 0.1, 0)
	_town.call("enter_car")
	await _wait(2.5)
	_judge("the camera gets behind the car (%.0f°)" % _off(_car), absf(_off(_car)) < 10.0)


func _keys(who: Node3D) -> void:
	var start: Transform3D = who.global_transform
	for keys: Array in [
		["move_up"], ["move_up", "move_left"], ["move_up", "move_right"], ["move_left"], ["move_down"]
	]:
		who.global_transform = start
		_camera.set("yaw", start.basis.get_euler().y)
		await _wait(1.5)
		var from: Vector3 = who.global_position
		var ahead: Vector3 = _camera.call("ahead")
		var right: Vector3 = ahead.cross(Vector3.UP)
		_astray = 0.0
		_fastest = 0.0
		for key: String in keys:
			Input.action_press(StringName(key))
		await _wait(1.5)
		var way: Vector3 = who.global_position - from
		await _wait(2.0)
		for key: String in keys:
			Input.action_release(StringName(key))
		var side: float = way.dot(right)
		var on: float = way.dot(ahead)
		var ok: bool = way.length() > 1.0
		if keys.has("move_left"):
			ok = ok and side < -0.4
		elif keys.has("move_right"):
			ok = ok and side > 0.4
		elif keys == ["move_down"]:
			ok = ok and on < -1.0
		else:
			ok = ok and on > 2.0
		_judge(
			(
				"keys %s: %.1f m on, %.1f m to the side; camera %.0f° off, %.0f px astray, at most %.0f°/s"
				% [keys, on, side, _off(who), _astray, _fastest]
			),
			ok and _astray < 260.0 and _fastest < 110.0
		)


## Held on the left it curves left, in the middle it goes on, at the bottom he turns round once.
func _hold(who: Node3D) -> void:
	var start: Transform3D = who.global_transform
	for at: Vector2 in [Vector2(250, 420), Vector2(1030, 420), Vector2(640, 330), Vector2(640, 690)]:
		who.global_transform = start
		who.call("stop")
		_camera.set("yaw", start.basis.get_euler().y)
		await _wait(2.0)
		var from: Vector3 = who.global_position
		var ahead: Vector3 = _camera.call("ahead")
		_astray = 0.0
		_mouse(at, true)
		await _wait(1.6)
		var way: Vector3 = who.global_position - from
		await _wait(2.4)
		var turned: float = 0.0
		var yaw: float = _camera.get("yaw")
		await _wait(1.0)
		turned = absf(rad_to_deg(angle_difference(yaw, _camera.get("yaw"))))
		_mouse(at, false)
		await _wait(0.1)
		var side: float = way.dot(ahead.cross(Vector3.UP))
		var ok: bool = way.length() > 1.0 and (at.x == 640.0 or side * (at.x - 640.0) > 0.0)
		if at.y > 600.0:
			ok = ok and way.dot(ahead) < 2.0 and turned < 60.0
		_judge(
			(
				"hold %s: %.1f m, %.1f to the side, still turning %.0f°/s, %.0f px astray"
				% [at, way.length(), side, turned, _astray]
			),
			ok
		)
	who.global_transform = start


## Every thing answers a click on it from eight sides.
func _things() -> void:
	var asked: int = 0
	var missed: int = 0
	for thing: Variant in _town.find_children("*", "Area3D", true, false):
		if (
			not is_instance_valid(thing)
			or not thing.has_method("picture_view")
			or not (thing as Node3D).is_visible_in_tree()
		):
			continue
		var bad: PackedStringArray = PackedStringArray()
		for k: int in 8:
			var yaw: float = k * PI / 4.0
			var area: Node3D = thing
			var spot: Vector3 = area.global_position + Vector3(0, 0, 4.0).rotated(Vector3.UP, yaw)
			if not _town.call("may_stand", spot):
				continue
			_hero.global_position = (load("res://game/world/land.gd") as GDScript).call("place", spot)
			_camera.set("yaw", yaw)
			await _wait(0.15)
			_camera.set("yaw", yaw)
			await process_frame
			await process_frame
			var aim: Vector3 = area.global_position
			for child: Node in area.get_children():
				if child is CollisionShape3D:
					aim = (child as Node3D).global_position
			var at: Vector2 = root.get_camera_3d().unproject_position(aim)
			_heard = null
			_mouse(at, true)
			await process_frame
			_mouse(at, false)
			await process_frame
			_hero.call("stop")
			asked += 1
			if not is_same(_heard, thing):
				bad.append("%d° %s" % [k * 45, _heard])
		if not bad.is_empty():
			missed += bad.size()
			print(
				(
					"  %s at %s: %s"
					% [thing.get("word_id"), (thing as Node3D).global_position.snappedf(0.1), ", ".join(bad)]
				)
			)
	_judge("things answered %d of %d clicks" % [asked - missed, asked], missed <= asked / 10)


## How far the camera is from standing right behind him (degrees).
func _off(who: Node3D) -> float:
	var heading: float = _hero.call("heading") if who == _hero else who.rotation.y
	return rad_to_deg(angle_difference(_camera.get("yaw"), heading))


func _mouse(place: Vector2, down: bool) -> void:
	# Events are in the window's own pixels.
	var at: Vector2 = root.get_final_transform() * place
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)


func _judge(what: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_fails += int(not ok)


func _wait(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		var was: float = _camera.get("yaw") if _camera != null else 0.0
		await process_frame
		if _camera == null or root.get_camera_3d() == null:
			continue
		_fastest = maxf(_fastest, absf(rad_to_deg(angle_difference(was, _camera.get("yaw")))) * 60.0)
		var who: Node3D = _car if bool(_car.get("driving")) else _hero
		var at: Vector2 = root.get_camera_3d().unproject_position(who.global_position + Vector3(0, 0.9, 0))
		_astray = maxf(_astray, absf(at.x - SCREEN.x / 2.0))
