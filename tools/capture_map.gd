extends SceneTree
## Dev helper: the journey map alone, without a town, so it takes seconds. Pictures of it at each stage:
## godot --audio-driver Dummy --path . --resolution 1280x720 --script res://tools/capture_map.gd -- [--done=2]
## (so many places finished; without it 0, 1, 3 and all). Each time the last star is new.
## With --check (also --headless) it plays the map with clicks and keys instead and prints what failed.
## Shots land in build/look/map_<done>_<moment>.png. Uses its own save folder.

const KEYS: Array[String] = ["prologue", "bakery", "balloons", "animals", "clock", "festival"]
const IDS: Array[String] = ["village", "bakery", "toys", "farm", "clock", "party"]

var _save: Node
var _map: CanvasLayer
var _fails: int = 0
var _closed: int = 0


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	_save = root.get_node("SaveSystem")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color("#8FB573")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720)
	var stages: Array[int] = [0, 1, 3, 6]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--done="):
			stages = [int(arg.substr(7))]
	if OS.get_cmdline_user_args().has("--check"):
		await _check()
		print("MAP check fails=%d" % _fails)
	else:
		for done: int in stages:
			await _film(done)
	quit(mini(_fails, 1))


## A save with so many places finished; the last star is new.
func _begin(done: int, tag: String) -> void:
	if _map != null:
		_map.free()
	_save.set("save_dir", "user://dev_saves/map_%s_%d_%d" % [tag, done, OS.get_process_id()])
	_save.call("load_profile")
	for i: int in done:
		_save.call("mark_encountered", "chapter:" + KEYS[i])
		if i < done - 1:
			_save.call("mark_encountered", "star:" + IDS[i])
	_map = (load("res://game/ui/journey_map.gd") as GDScript).new()
	root.add_child(_map)
	_closed = 0
	_map.connect("closed", func() -> void: _closed += 1)
	await _wait(0.3)


func _film(done: int) -> void:
	await _begin(done, "film")
	_picture("%d_button" % done)
	_map.call("travel")
	for moment: Array in [["open", 0.5], ["star", 0.4], ["road", 1.0], ["next", 2.4]]:
		await _wait(moment[1])
		_picture("%d_%s" % [done, moment[0]])
	_map.call("_leave")
	await _wait(0.9)
	_picture("%d_drive" % done)
	await _wait(2.0)


func _check() -> void:
	await _begin(0, "check")
	_map.call("open")
	await _wait(1.5)
	_judge("the button opens it, with a cross", bool(_map.get("is_open")) and _cross().visible and paused)
	await _click(_cross())
	_judge("the cross closes it", not bool(_map.get("is_open")) and not paused and _closed == 1)
	await _begin(2, "check")
	_map.call("travel")
	await _wait(5.0)
	_judge("on the way there is no cross", not _cross().visible)
	_judge("the new star is remembered", bool(_save.call("has_encountered", "star:bakery")))
	await _click(_place(4))
	_judge("a place ahead doesn't lead there", bool(_map.get("is_open")))
	await _click(_place(0))
	_judge("a finished place only answers", bool(_map.get("is_open")))
	await _click(_place(2))
	await _wait(2.6)
	_judge("the light leads on", not bool(_map.get("is_open")) and not paused and _closed == 1)
	await _begin(3, "check")
	_map.call("travel")
	await _wait(0.6)
	await _click(_place(3))
	await _wait(2.6)
	_judge("a quick click leads on too", not bool(_map.get("is_open")) and _closed == 1)
	_judge("and its star is kept", bool(_save.call("has_encountered", "star:toys")))
	await _begin(4, "check")
	_map.call("travel")
	await _wait(5.0)
	await _key(&"ui_left")
	_judge("keys: left goes to another place", root.gui_get_focus_owner() != _place(4))
	for i: int in 4:
		if root.gui_get_focus_owner() != _place(4):
			await _key(&"ui_right")
	_judge("keys: and back", root.gui_get_focus_owner() == _place(4))
	await _key(&"ui_accept")
	await _wait(2.6)
	_judge("keys: the action button leads on", _closed == 1 and not paused)
	await _begin(6, "check")
	_map.call("travel")
	await _wait(3.0)
	_map.set("_idle", 34.0)
	_map.set("_hints", 2)
	for i: int in 240:
		if _closed == 0:
			await _wait(0.1)
	_judge("without an answer it goes on by itself", _closed == 1 and not paused)


func _place(index: int) -> Control:
	return (_map.get("_places") as Array)[index]


func _cross() -> Control:
	return _map.get("_cross")


func _judge(what: String, right: bool) -> void:
	print("MAP %s %s" % ["ok  " if right else "FAIL", what])
	_fails += int(not right)


func _click(thing: Control) -> void:
	var at: Vector2 = thing.get_global_rect().get_center()
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	root.push_input(move)
	await process_frame
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		root.push_input(event)
		await process_frame
	await _wait(0.4)


func _key(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await _wait(0.2)


func _picture(tag: String) -> void:
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://build/look/map_%s.png" % tag)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true).timeout
