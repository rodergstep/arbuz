extends SceneTree
## Dev helper: pictures of the screens over the real game (album, door cards, pause, parent, progress). Run:
## godot --audio-driver Dummy --path . --resolution 1280x720 --script res://tools/capture_ui.gd --
## --tag=x [--shots=album,door] [--start] (an almost empty album)
## --check plays every screen with real mouse and key events instead and prints what failed (also --headless).
## Shots land in build/look/ui_<tag>_<shot>.png. Uses its own save folder.

const SHOTS: PackedStringArray = [
	"album",
	"album_focus",
	"map",
	"door",
	"door_wrong",
	"door_glow",
	"pause",
	"parent",
	"parent_focus",
	"progress"
]

var _tag: String = "x"
var _shots: PackedStringArray = SHOTS
var _start: bool = false
var _check: bool = false
var _fails: int = 0
var _town: Node


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	root.set_disable_input(true)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			_tag = arg.substr(6)
		elif arg.begins_with("--shots="):
			_shots = arg.substr(8).split(",")
		elif arg == "--check":
			_check = true
		elif arg == "--start":
			_start = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	seed(5)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/ui_%s" % _tag)
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	_fill_save(save)
	_town = (load("res://game/world/england/harbour_town.tscn") as PackedScene).instantiate()
	root.add_child(_town)
	(save.get("settings") as Dictionary)["microphone"] = false
	_run.call_deferred()


## An album half full: some friends and treasures found, two dozen words said.
func _fill_save(save: Node) -> void:
	save.call("mark_encountered", "chapter:prologue")
	if _start:
		return
	for key: String in [
		"chapter:bakery", "chapter:animals", "treasure:teddy", "treasure:kite", "treasure:crown"
	]:
		save.call("mark_encountered", key)
	var words: Dictionary = save.get("words")
	var ids: PackedStringArray = (
		(
			"duck,car,house,dog,cat,tree,bus,bread,cow,sheep,pig,hen,teddy,kite,milk,egg,river,boat,clock,taxi,"
			+ "ball,sun,moon,flower"
		)
		. split(",")
	)
	for i: int in ids.size():
		words[ids[i]] = {
			"heard": 9 - i % 7,
			"said": 1 + i % 3,
			"right": i % 4,
			"wrong": int(i % 5 == 0),
			"box": 1,
			"last_seen": 0
		}
	save.call("save_now")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720)  # Without a window it is tiny and every click misses.
	(_town.get("learning") as Node).set("is_busy", func() -> bool: return true)
	(_town.get("pointer") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(2.5)
	if _check:
		await _play_all()
		print("UI check fails=%d" % _fails)
	else:
		for shot: String in _shots:
			await _take(shot)
	quit(mini(_fails, 1))


func _judge(what: String, right: bool) -> void:
	print("UI %s %s" % ["ok  " if right else "FAIL", what])
	_fails += int(not right)


## The screens played with mouse and keys as he and his parents would.
func _play_all() -> void:
	root.set_disable_input(false)
	var album: Node = _child("Album")
	var save: Node = root.get_node("SaveSystem")
	var world_was_off: bool = root.disable_3d
	await _click(album.get("_book_button"))
	_judge("a click on the book opens the album", bool(album.get("is_open")))
	var teddy: Control = (album.get("_treasures") as Node).get_child(
		0 if album.get("_treasures") != album.get("_friends") else 5
	)
	var heard: int = _heard("teddy")
	await _click(teddy)
	_judge("a click on the teddy says it", _heard("teddy") == heard + 1)
	var cross: Control = _find_button(album.get("_page"), "close")
	await _click(cross)
	_judge("a click on the cross closes it", not bool(album.get("is_open")) and not paused)
	_judge("the world is drawn again", root.disable_3d == world_was_off)
	album.call("open")
	await _wait(0.5)
	heard = _heard("baker")
	await _key(&"ui_right")
	await _key(&"ui_accept")
	_judge("keys: right and space say the baker", _heard("baker") == heard + 1)
	for i: int in 6:
		await _key(&"ui_right")
	for i: int in 2:
		if root.gui_get_focus_owner() != cross:
			await _key(&"ui_down")
	_judge("keys: the arrows reach the cross", root.gui_get_focus_owner() == cross)
	await _key(&"ui_accept")
	_judge("keys: space closes the album", not bool(album.get("is_open")))
	await _play_map(album)
	var pause: Node = _town.get("screens").get("pause")
	await _key(&"pause")
	_judge("the pause key pauses", bool(pause.get("visible")) and paused)
	await _click_at(Vector2(200, 200))
	_judge("a click anywhere plays on", not bool(pause.get("visible")) and not paused)
	await _key(&"pause")
	await _key(&"use")
	_judge("the action key plays on", not bool(pause.get("visible")) and root.disable_3d == world_was_off)
	var parent: Node = _child("ParentScreen")
	parent.call("open")
	await _wait(0.5)
	var lengths: Array = parent.get("_length_buttons")
	await _click(lengths[2])
	_judge(
		"parents: a click sets 20 minutes", int((save.get("settings") as Dictionary)["session_minutes"]) == 20
	)
	(lengths[2] as Control).grab_focus()
	await _key(&"ui_left")
	await _key(&"ui_accept")
	_judge("parents: keys set 15 minutes", int((save.get("settings") as Dictionary)["session_minutes"]) == 15)
	var progress: Node = _child_of(parent, "ProgressView")
	await _click(_find_text(parent, "Прогрес: слова"))
	_judge("parents: progress opens", bool(progress.get("visible")))
	await _click(_find_text(progress, "Назад"))
	_judge("parents: back closes it", not bool(progress.get("visible")))
	await _click(_find_text(parent, "Закрити"))
	_judge("parents: close", not bool(parent.get("visible")) and root.disable_3d == world_was_off)
	await _play_door()
	await _play_start_over()


## The map's own play is in tools/capture_map.gd; here only how it sits in the town.
func _play_map(album: Node) -> void:
	var map: Node = _town.get("screens").get("map")
	var world_was_off: bool = root.disable_3d
	await _click(map.get("_map_button"))
	_judge("a click on the map opens it", bool(map.get("is_open")) and paused)
	_judge("the book steps aside", not (album.get("_book_button") as Control).visible)
	# The parents' screen over it: nothing may go on underneath, and nothing stay stopped after it.
	var parent: Node = _child("ParentScreen")
	await _hold_parent_keys(3.4)
	_judge("parents: their screen opens over the map", bool(parent.get("visible")))
	map.set("_hints", 2)
	map.set("_idle", 60.0)
	await _wait(4.0)
	_judge("the map waits under it", bool(map.get("is_open")) and not bool(map.get("_leaving")))
	await _click(_find_text(parent, "Закрити"))
	_judge("and is still there after it", bool(map.get("is_open")) and paused)
	await _click(map.get("_cross"))
	_judge("the world goes on and is drawn", not paused and root.disable_3d == world_was_off)
	await _click(map.get("_map_button"))
	await _click(map.get("_cross"))
	_judge("its cross closes it", not bool(map.get("is_open")) and not paused)
	_judge("the book is back", (album.get("_book_button") as Control).visible)


## Pause, the parents' keys, a first press that is forgotten, then really from the beginning.
func _play_start_over() -> void:
	var save: Node = root.get_node("SaveSystem")
	var pause: Node = _town.get("screens").get("pause")
	var parent: Node = _child("ParentScreen")
	var folder: String = save.get("save_dir")
	var is_backup: Callable = func(f: String) -> bool: return f.contains(".backup-")
	var backups: int = Array(DirAccess.get_files_at(folder)).filter(is_backup).size()
	await _key(&"pause")
	await _hold_parent_keys(1.0)
	_judge("parents: a short hold leaves the pause", bool(pause.get("visible")) and not parent.get("visible"))
	await _hold_parent_keys(3.4)
	_judge("parents: a 3 s hold opens their screen", bool(parent.get("visible")) and not pause.get("visible"))
	await _key(&"pause")
	_judge("parents: no pause under their screen", not bool(pause.get("visible")))
	await _click(_find_text(parent, "Почати гру спочатку"))
	_judge("start over: the first click asks", _find_text(parent, "Точно? Натисніть ще раз") != null)
	await _click(_find_text(parent, "Закрити"))
	_judge("parents: closing plays on", not paused)
	await _hold_parent_keys(3.4)
	_judge("parents: opens from play too", bool(parent.get("visible")) and not pause.get("visible"))
	await _click(_find_text(parent, "Почати гру спочатку"))
	await _click(_find_text(parent, "Закрити"))
	await _play_card_and_parents(parent)
	await _click(_find_text(parent, "Почати гру спочатку"))
	# A folder in the place of the temporary file: the new save can't be written.
	var blocked: String = String(save.call("path")) + ".tmp"
	DirAccess.make_dir_absolute(blocked)
	await _click(_find_text(parent, "Точно? Натисніть ще раз"))
	_judge("start over: a failed save says so", _find_text(parent, "Не вдалося зберегти копію") != null)
	_judge("start over: and clears nothing", (save.get("words") as Dictionary).has("teddy"))
	DirAccess.remove_absolute(blocked)
	await _wait(1.0)  # Backups are named by the second.
	await _click(_find_text(parent, "Не вдалося зберегти копію"))
	backups = Array(DirAccess.get_files_at(folder)).filter(is_backup).size()
	_judge("start over: asks again", bool(save.call("has_encountered", "chapter:prologue")))
	await _click(_find_text(parent, "Точно? Натисніть ще раз"))
	_judge("start over: progress is cleared", not bool(save.call("has_encountered", "chapter:prologue")))
	var now: int = Array(DirAccess.get_files_at(folder)).filter(is_backup).size()
	_judge("start over: the old save is kept", now == backups + 1)
	await _wait(3.0)
	_judge("start over: the village opens", _scene_path().contains("ukraine_village"))
	_town.free()  # This tool added it itself, so the change of scene left it lying over the new town.
	await _play_title()


## Where the game begins (and begins again): nothing goes on until he presses play, by click or key.
func _play_title() -> void:
	var town: Node = current_scene
	var quest: Node = town.get("quest")
	var session: Node = town.get("screens").get("session")
	var hero: Node3D = town.get("hero")
	_judge("title: it waits", bool(town.get("waiting")) and int(quest.get("index")) < 0)
	var at: Vector3 = hero.global_position
	await _key(&"pause")
	_judge("title: no pause over it", not paused)
	Input.action_press(&"move_up")
	await _wait(0.6)
	Input.action_release(&"move_up")
	_judge("title: arrows don't walk him", hero.global_position.distance_to(at) < 0.2)
	_judge("title: the rest timer stands still", is_zero_approx(float(session.get("played"))))
	var title: Node = town.get("screens").get("_title")
	await _click(title.get("_button"))
	await _wait(0.8)
	_judge(
		"title: a click on play starts the story", int(quest.get("index")) == 0 and not town.get("waiting")
	)
	_judge("title: it is gone", not is_instance_valid(title) and float(session.get("played")) > 0.0)
	await _open_with_title()
	town = current_scene
	await _key(&"jump")
	_judge("title: space starts too", int((town.get("quest") as Node).get("index")) == 0)
	_judge("title: and he doesn't jump", (town.get("hero") as CharacterBody3D).is_on_floor())
	await _play_title_and_map()


func _open_with_title() -> void:
	(load("res://game/world/town/town.gd") as GDScript).set("with_title", true)
	change_scene_to_file("res://game/world/england/harbour_town.tscn")
	await _wait(3.0)


## With something finished, Play opens the map first, and the light on it starts the story.
func _play_title_and_map() -> void:
	var save: Node = root.get_node("SaveSystem")
	save.call("mark_encountered", "chapter:prologue")
	await _open_with_title()
	var town: Node = current_scene
	var map: Node = town.get("screens").get("map")
	_judge("title: no map button over it", not (map.get("_map_button") as Control).visible)
	await _click(town.get("screens").get("_title").get("_button"))
	await _wait(5.0)
	_judge("title: play opens the map", bool(map.get("is_open")) and int(town.get("quest").get("index")) < 0)
	await _click((map.get("_places") as Array)[1])
	await _wait(3.5)
	_judge(
		"title: its light starts the story",
		not map.get("is_open") and int(town.get("quest").get("index")) == 0
	)
	_judge("title: the map button is back", (map.get("_map_button") as Control).visible and not paused)


## Over a card the parents' keys close only the card; from the pause screen they open their screen.
func _play_card_and_parents(parent: Node) -> void:
	var card: Node = _town.get("learning").get("card")
	var duck: RefCounted = root.get_node("WordDB").call("get_word", &"duck")
	for from_pause: bool in [false, true]:
		paused = true  # As LearningDirector does.
		card.call("open", duck, Vector3.ZERO, Vector3(0, 3, 6))
		await _wait(0.5)
		if from_pause:
			await _key(&"pause")
		await _hold_parent_keys(3.4)
		_judge("card: the parents' keys close it", not bool(card.get("is_open")))
		var opens: bool = bool(parent.get("visible"))
		_judge("card: from pause %s their screen %s" % [from_pause, opens], opens == from_pause)


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _hold_parent_keys(seconds: float) -> void:
	for pressed: bool in [true, false]:
		for key: Key in [KEY_CTRL, KEY_SHIFT, KEY_P]:
			var event: InputEventKey = InputEventKey.new()
			event.keycode = key
			event.physical_keycode = key
			event.pressed = pressed
			event.ctrl_pressed = true
			event.shift_pressed = true
			Input.parse_input_event(event)
		await _wait(seconds if pressed else 0.4)


func _play_door() -> void:
	var door: Node3D = _town.get("questions").get("door")
	(_town.get("hero") as Node3D).global_position = door.global_transform * Vector3(0, 0, 6.4)
	await _wait(1.5)
	_town.get("questions").call("ask", &"car")
	await _wait(1.0)
	var cards: Array = door.get("cards")
	_judge("the door asks with 3 cards", cards.size() == 3 and bool(door.call("is_active")))
	await _key(&"move_left")
	_judge("keys: left chooses the first card", int(door.get("focused_index")) == 0)
	var right: int = 0
	for i: int in 3:
		if bool((cards[i] as Object).get("is_answer")):
			right = i
	for i: int in right:
		await _key(&"move_right")
	await _key(&"use")
	_judge("keys: the right card opens the door", bool(door.get("_open")))


func _heard(word: String) -> int:
	return int((root.get_node("LearningTracker").call("stats", StringName(word)) as Dictionary)["heard"])


func _find_button(parent: Node, handler: String) -> Control:
	for node: Node in parent.find_children("*", "Button", true, false):
		for link: Dictionary in node.get_signal_connection_list(&"pressed"):
			if (link["callable"] as Callable).get_method() == handler:
				return node
	return null


func _find_text(parent: Node, text: String) -> Control:
	for node: Node in parent.find_children("*", "Button", true, false):
		if (node as Button).text == text:
			return node
	return null


func _click(thing: Control) -> void:
	await _click_at(thing.get_global_rect().get_center())


func _click_at(at: Vector2) -> void:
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


func _take(shot: String) -> void:
	match shot.get_slice("_", 0):
		"album":
			var album: Node = _child("Album")
			album.call("open")
			await _wait(1.2)
			if shot == "album_focus":
				await _key(&"ui_right")
				await _key(&"ui_right")
				await _wait(0.4)
			await _save(shot)
			album.call("close")
		"map":
			var map: Node = _town.get("screens").get("map")
			map.call("open")
			await _wait(4.5)
			await _save(shot)
			map.call("close")
		"door":
			await _door(shot)
		"pause":
			var pause: Node = _town.get("screens").get("pause")
			pause.call("set_paused", true)
			await _wait(1.0)
			await _save(shot)
			pause.call("set_paused", false)
		"parent", "progress":
			var screen: Node = _child("ParentScreen")
			screen.call("open")
			if shot == "parent_focus":
				await _key(&"ui_down")
				await _key(&"ui_down")
			if shot == "progress":
				_child_of(screen, "ProgressView").call("open")
			await _wait(0.6)
			await _save(shot)
			if shot == "progress":
				_child_of(screen, "ProgressView").call("close")
			screen.call("close")
	await _wait(0.4)


func _door(shot: String) -> void:
	var door: Node3D = _town.get("questions").get("door")
	var hero: Node3D = _town.get("hero")
	if not bool(door.call("is_active")):
		hero.global_position = door.global_transform * Vector3(0, 0, 6.4)
		await _wait(1.5)
		_town.get("questions").call("ask", &"car")
		await _wait(1.5)
	var cards: Array = door.get("cards")
	if shot != "door":
		var wrong: Array = cards.filter(func(c: Object) -> bool: return not bool(c.get("is_answer")))
		door.call("pick", wrong[0])
	await _wait(0.15 if shot == "door_wrong" else 0.7)
	await _save(shot)
	await _wait(1.0)


func _child(type: String) -> Node:
	return _child_of(_town.get("screens"), type)


func _child_of(parent: Node, type: String) -> Node:
	for node: Node in parent.get_children():
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == type:
			return node
	push_error("no %s here" % type)
	return null


func _key(action: StringName) -> void:
	root.set_disable_input(false)
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	root.set_disable_input(not _check)


func _save(shot: String) -> void:
	for i: int in 4:
		RenderingServer.force_draw(false)
		await process_frame
	root.get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://build/look/ui_%s_%s.png" % [_tag, shot])
	)
	print("UI ", shot)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true).timeout
