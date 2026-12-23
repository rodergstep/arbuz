extends SceneTree
## Dev check of the camera that follows behind him, and of his jump: keys, holding and clicking from every
## side, and that he stays in the middle of the picture. No window needed. Run:
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tools/check_behind.gd -- \
##   --town=ukraine|england --case=walk|drive|hold|calm|things|jump|out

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
		"calm":
			await _calm("go_to", _hero, 8.0, 20.0)
			await _get_in()
			await _calm("drive_to", _car, 12.0, 32.0)
		"things":
			await _things()
		"jump":
			await _jump()
		"out":
			await _out()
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
	await _wait(3.5)
	_judge("the camera gets behind the car (%.0f°)" % _off(_car), absf(_off(_car)) < 10.0)


func _keys(who: Node3D) -> void:
	var start: Transform3D = who.global_transform
	var turns: Array[bool] = []
	if who == _car:
		_car.connect("turned", func(left: bool) -> void: turns.append(left))
	for keys: Array in [
		["move_up"],
		["move_up", "move_left"],
		["move_up", "move_right"],
		["move_left"],
		["move_down"],
		["move_down", "move_right"]
	]:
		who.global_transform = start
		_camera.set("yaw", start.basis.get_euler().y)
		await _wait(1.5)
		var from: Vector3 = who.global_position
		var ahead: Vector3 = _camera.call("ahead")
		var right: Vector3 = ahead.cross(Vector3.UP)
		_astray = 0.0
		_fastest = 0.0
		turns.clear()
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
		if who == _car and keys.has("move_down"):
			_judge("keys %s: no word for a turn while it rolls back" % [keys], turns.is_empty())
		elif who == _car and (keys.has("move_left") or keys.has("move_right")):
			_judge("keys %s: the car says it turned" % [keys], turns.has(keys.has("move_left")))
		if keys.has("move_down"):
			ok = ok and on < -0.8
		elif keys.has("move_left"):
			ok = ok and side < -0.4
		elif keys.has("move_right"):
			ok = ok and side > 0.4
		else:
			ok = ok and on > 2.0
		_judge(
			(
				"keys %s: %.1f m on, %.1f m to the side; camera %.0f° off, %.0f px astray, at most %.0f°/s"
				% [keys, on, side, _off(who), _astray, _fastest]
			),
			ok and _astray < 260.0 and _fastest < 65.0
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


## Sent all over the town he goes round many corners: the camera follows without swinging to and fro.
func _calm(send: String, who: Node3D, most_swings: float, most_turning: float) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var frames: int = 0
	var turned: float = 0.0
	var swings: int = 0
	var swing: float = 0.0
	_fastest = 0.0
	for i: int in 12:
		_town.call("clear_marker")
		who.call(send, Vector3(rng.randf_range(-34, 34), 0, rng.randf_range(-27, 34)))
		var until: int = frames + 60 * 25
		while bool(who.get("_has_target")) and frames < until:
			var was: float = _camera.get("yaw")
			await _wait(0.017)
			frames += 1
			var step: float = rad_to_deg(angle_difference(was, _camera.get("yaw")))
			turned += absf(step)
			if absf(step) > 0.03 and signf(step) != signf(swing):
				swings += int(absf(swing) > 7.0)
				swing = 0.0
			swing += step
	var minutes: float = frames / 3600.0
	_judge(
		(
			"%s: %.1f swings a minute, %.0f°/s on average, at most %.0f°/s"
			% [send, swings / minutes, turned / minutes / 60.0, _fastest]
		),
		swings / minutes < most_swings and turned / minutes / 60.0 < most_turning and _fastest < 65.0
	)


## Space makes him jump, standing and running; what is solid stays on the ground.
func _jump() -> void:
	var body: Node3D = _hero.get("_body")
	var model: Node3D = _hero.get("_model")
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hand: int = skeleton.find_bone("hand_l")
	for how: String in ["standing", "running"]:
		var ground: float = _hero.global_position.y
		var from: Vector3 = _hero.global_position
		if how == "running":
			Input.action_press(&"move_up")
			await _wait(0.6)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = KEY_SPACE
		key.pressed = true
		Input.parse_input_event(key)
		var top: float = 0.0
		var reach: float = 0.0
		var rose: float = 0.0
		for i: int in 60:
			await _wait(0.017)
			top = maxf(top, body.position.y)
			rose = maxf(rose, absf(_hero.global_position.y - ground))
			var palm: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(hand).origin
			reach = maxf(reach, palm.y - body.global_position.y)
		Input.action_release(&"move_up")
		var went: float = from.distance_to(_hero.global_position)
		var ok: bool = top > 0.7 and is_zero_approx(body.position.y) and (rose < 0.05 or how == "running")
		ok = ok and (went > 3.0) == (how == "running")
		_judge("jump %s: %.2f m high, hand at %.2f m, %.1f m on" % [how, top, reach, went], ok)
		await _wait(0.8)


## With the mouse alone: a click on the car while he is in it lets him out in a task on foot, else it honks.
func _out() -> void:
	var step_kind: GDScript = load("res://game/core/quest_step.gd")
	var chapter_kind: GDScript = load("res://game/core/chapter_data.gd")
	var quest: Node = _town.get("quest")
	var honks: Array[int] = [0]
	_car.connect("honked", func() -> void: honks[0] += 1)
	# He starts beside his car, so the camera needn't come from afar.
	await _get_in()
	_town.call("exit_car")
	await _wait(1.5)
	for kind: int in [2, 5, 7, 1]:  # QuestStep.Kind: WALK_TO, TALK_TO, COLLECT, DRIVE_TO
		var step: Resource = step_kind.new()
		step.set("kind", kind)
		var chapter: Resource = chapter_kind.new()
		(chapter.get("steps") as Array).append(step)
		quest.set("chapter", chapter)
		quest.set("index", 0)
		_town.call("enter_car")
		var before: int = honks[0]
		await _click_car()
		_judge("task %d: a click just after getting in only honks" % kind, bool(_car.get("driving")))
		OS.delay_msec(900)
		await _wait(2.0)
		await _click_car()
		var out: bool = not bool(_car.get("driving"))
		_judge("task %d: then a click lets him out: %s" % [kind, out], out == (kind != 1))
		if out:
			await _click_car()
			_judge(
				"task %d: the second half of a double click leaves him out" % kind, not _car.get("driving")
			)
		_judge("task %d: honks %d" % [kind, honks[0] - before], honks[0] - before == (1 if out else 2))
		if not out:
			_town.call("exit_car")
		await _wait(1.5)
	# Still in the car when the next task is to get in: it is done already.
	var ride: Resource = chapter_kind.new()
	for kind: int in [2, 0, 1]:
		var next: Resource = step_kind.new()
		next.set("kind", kind)
		(ride.get("steps") as Array).append(next)
	quest.set("chapter", ride)
	quest.set("index", 0)
	_town.call("enter_car")
	quest.call("_go", 1)
	_judge("in the car already: on to the drive", quest.get("index") == 2)


func _click_car() -> void:
	var at: Vector2 = root.get_camera_3d().unproject_position(_car.global_position + Vector3(0, 0.8, 0))
	_mouse(at, true)
	await process_frame
	_mouse(at, false)
	await _wait(0.2)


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
