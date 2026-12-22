extends SceneTree
## Dev check of click-to-go, hold-to-follow and driving with the play camera. It sends real mouse
## events through the input system and prints what each one did. It needs a window (headless has a
## 64x64 screen). Scenarios run on their own, so several can go at once:
## --people=new uses the new boy and Tygrytsa.
## --ui=new shows the wood and linen screens.
## --town=england checks the other town; --real shows that town in the realistic look.
## godot --resolution 1280x720 --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tools/check_controls.gd -- --case=map|walk|hold|drive|cards|keyboard

const TOWNS: Dictionary[String, String] = {
	"ukraine": "res://game/world/greybox/greybox_village.tscn",
	"england": "res://game/world/england/england_town.tscn",
}
const SCREEN: Vector2 = Vector2(1280, 720)

var _case: String = "map"
var _town: String = "ukraine"
var _village: Node
var _hero: Node3D
var _car: Node3D
var _heard: String = ""
var _fails: int = 0


func _initialize() -> void:
	# The window must not take the keyboard from whoever is using the Mac.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			_case = arg.substr(7)
		elif arg == "--ui=new":
			(load("res://game/ui/ui_tokens.gd") as GDScript).set("crafted", true)
		elif arg == "--people=new":
			# Loaded here, not by name: that would compile it before the autoloads exist.
			(load("res://game/art/people_model.gd") as GDScript).set("fresh", true)
		elif arg == "--real":
			(load("res://game/art/real_materials.gd") as GDScript).set("english", true)
		elif arg.begins_with("--town="):
			_town = arg.substr(7)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/controls_%s_%s" % [_town, _case])
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	_village = (load(TOWNS[_town]) as PackedScene).instantiate()
	root.add_child(_village)
	# After the town has loaded the settings.
	(save.get("settings") as Dictionary)["microphone"] = false
	_run.call_deferred()


func _run() -> void:
	await _wait(0.5)
	_hero = _village.get("hero")
	_car = _village.get("car")
	# No learning card or story talk may stop the check.
	(_village.get("learning") as Node).set("is_busy", func() -> bool: return true)
	var pointer: Node = _village.get("pointer")
	pointer.connect("ground_clicked", func(p: Vector3) -> void: _heard = "ground %.0f,%.0f" % [p.x, p.z])
	pointer.connect("pickable_clicked", func(a: Area3D) -> void: _heard = "thing %s" % _label(a))
	if not root.get_visible_rect().size.is_equal_approx(SCREEN):
		print("CONTROLS invalid: needs a real 1280x720 window, not ", root.get_visible_rect().size)
		quit(2)
		return
	var gap: Vector3 = root.get_camera_3d().global_position - _hero.global_position
	_judge("camera starts at the hero (%.1f m to the side)" % absf(gap.x), absf(gap.x) < 0.5)
	await _wait(1.5)
	match _case:
		"map":
			await _click_map()
		"walk":
			await _walk()
		"hold":
			await _hold()
		"drive":
			await _drive()
		"cards":
			await _cards()
		"keyboard":
			await _keyboard()
	if not ["map", "walk", "hold", "drive", "cards", "keyboard"].has(_case):
		_judge("unknown case", false)
	print("CONTROLS %s fails=%d" % [_case, _fails])
	quit(mini(_fails, 1))


## Which parts of the screen answer a click, from several places.
func _click_map() -> void:
	for spot: Vector3 in [Vector3(-14, 0, 8), Vector3(-14, 0, -20), Vector3(10, 0, 4), Vector3(-20, 0, 30)]:
		_hero.global_position = spot
		await _wait(2.0)
		var dead: int = 0
		for y: int in [20, 60, 100, 140, 180, 240, 340, 480, 640]:
			var row: PackedStringArray = PackedStringArray()
			for x: int in [100, 400, 640, 900, 1100]:
				_heard = "NOTHING"
				_mouse(Vector2(x, y), true)
				await process_frame
				_mouse(Vector2(x, y), false)
				await process_frame
				if paused:
					# He pressed the album book: that is an answer too.
					_heard = "album"
					_album().call("close")
				_hero.call("stop")
				_hero.global_position = spot
				dead += int(_heard == "NOTHING")
				row.append(_heard)
			print("  y=%d  %s" % [y, " | ".join(row)])
		_judge("clicks answered at %s (dead %d of 45)" % [spot, dead], dead == 0)


func _album() -> Node:
	for node: Node in _village.get_children():
		if node is CanvasLayer and node.has_method("show_button"):
			return node
	return null


## Click near, far and into the sky; he must get there or clearly set off.
func _walk() -> void:
	for at: Vector2 in [Vector2(640, 600), Vector2(300, 420), Vector2(900, 240), Vector2(640, 60)]:
		_hero.global_position = Vector3(-14, 0, 8)
		_hero.call("stop")
		await _wait(1.5)
		var from: Vector3 = _hero.global_position
		_heard = "NOTHING"
		await _click(at)
		await _wait(3.0)
		var moved: float = from.distance_to(_hero.global_position)
		var answered: bool = moved > 1.0 or _heard.begins_with("thing")
		_judge("walk click %s -> %s, moved %.1f m" % [at, _heard, moved], answered and _seen(_hero))


func _hold() -> void:
	for at: Vector2 in [Vector2(1100, 400), Vector2(200, 300), Vector2(640, 80)]:
		_hero.global_position = Vector3(-14, 0, 14)
		_hero.call("stop")
		await _wait(1.5)
		var from: Vector3 = _hero.global_position
		_mouse(at, true)
		for i: int in 240:
			# The real cursor may cross this window while someone uses the Mac: ours has the last word.
			_move(at)
			await process_frame
		var way: Vector3 = _hero.global_position - from
		_mouse(at, false)
		# Let the release arrive before the next place is set.
		await _wait(0.1)
		# He must go where the pointer is: left, right, or straight ahead.
		var side: float = signf(at.x - SCREEN.x / 2.0)
		var right_way: bool = way.x * side > 2.0 if side != 0.0 else way.z < -4.0
		_judge(
			"hold %s, moved %.1f m from %s to %s" % [at, way.length(), from, _hero.global_position],
			way.length() > 6.0 and right_way and _seen(_hero)
		)


func _drive() -> void:
	_hero.global_position = _car.global_position + Vector3(-2.2, 0, 1.0)
	await _wait(1.5)
	await _click((root.get_camera_3d()).unproject_position(_car.global_position + Vector3(0, 0.8, 0)))
	await _wait(1.5)
	print("  hero ", _hero.global_position, " car ", _car.global_position)
	_judge("click on the car (%s) gets him in" % _heard, bool(_car.get("driving")))
	for at: Vector2 in [Vector2(640, 260), Vector2(1100, 420), Vector2(200, 420), Vector2(640, 60)]:
		_car.global_position = Vector3(-10, 0.1, 22)
		_car.call("stop")
		await _wait(1.8)
		var from: Vector3 = _car.global_position
		_heard = "NOTHING"
		await _click(at)
		await _wait(3.0)
		var moved: float = from.distance_to(_car.global_position)
		var answered: bool = moved > 3.0 or _heard.begins_with("thing")
		_judge("drive click %s -> %s, moved %.1f m" % [at, _heard, moved], answered and _seen(_car))


## Every thing he can click opens its own card, and the card's picture shows that thing.
func _cards() -> void:
	var learning: Node = _village.get("learning")
	learning.set("is_busy", func() -> bool: return false)
	var card: Node = learning.get("card")
	var view: GDScript = load("res://game/ui/card_view.gd")
	for thing: Node in _village.find_children("*", "Area3D", true, false):
		if not thing.has_method("picture_view") or not (thing as Node3D).is_visible_in_tree():
			continue
		_village.call("_on_pickable_clicked", thing)
		await _wait(0.4)
		var camera: Camera3D = card.get("_camera")
		var middle: Vector3 = (thing.call("picture_focus") as Vector3) + Vector3(0, 0.8, 0)
		var word: String = (
			String((card.get("_entry") as Object).get("id")) if card.get("_entry") != null else ""
		)
		var clear: bool = view.call(
			"sees", self, root.world_3d.direct_space_state, middle, camera.global_position
		)
		_judge(
			"card of %s says %s, seen %s" % [thing.get("word_id"), word, clear],
			(
				bool(card.get("is_open"))
				and word == String(thing.get("word_id"))
				and camera.is_position_in_frustum(middle)
				and clear
			)
		)
		card.call("close")
		await _wait(0.1)


## Only keys: he opens the card of the thing beside him, keys do no harm on it, it ends by itself and he
## walks on. Without --fixed-fps, so the voices keep their time.
func _keyboard() -> void:
	var learning: Node = _village.get("learning")
	learning.set("is_busy", func() -> bool: return false)
	var card: Node = learning.get("card")
	var thing: Node3D = null
	for node: Node in _village.find_children("*", "Area3D", true, false):
		if thing == null and node.has_method("picture_view") and node.get("word_id") in [&"hen", &"dog"]:
			thing = node
	_hero.global_position = thing.global_position + Vector3(1.3, 0, 0.6)
	await create_timer(0.3).timeout
	# Let Tygrytsa finish her welcome, or the card waits for her.
	while bool(root.get_node("Speech").call("is_speaking")):
		await create_timer(0.2).timeout
	await _press(&"use")
	_judge("the big button opens the card of the %s" % thing.get("word_id"), bool(card.get("is_open")))
	var place: Vector3 = _hero.global_position
	var began: int = Time.get_ticks_msec()
	while bool(card.get("is_open")) and Time.get_ticks_msec() - began < 60000:
		for action: StringName in [&"use", &"move_left", &"move_up", &"horn"]:
			await _press(action)
		await create_timer(0.4).timeout
	var seconds: float = (Time.get_ticks_msec() - began) / 1000.0
	_judge(
		"card ends by itself after %.0f s, keys don't break it" % seconds, seconds > 5.0 and seconds < 60.0
	)
	_judge("he stayed where he was", _hero.global_position.distance_to(place) < 1.5)
	_judge("the game goes on", not paused)
	learning.set("is_busy", func() -> bool: return true)
	Input.action_press(&"move_down")
	await create_timer(1.5).timeout
	Input.action_release(&"move_down")
	_judge("arrows walk again", _hero.global_position.distance_to(place) > 1.5)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _label(area: Area3D) -> String:
	return "Car" if area.has_meta(&"car") else "%s at %s" % [area.name, area.global_position.snappedf(0.1)]


## He is on screen and no house stands between him and the camera.
func _seen(who: Node3D) -> bool:
	var camera: Camera3D = root.get_camera_3d()
	var chest: Vector3 = who.global_position + Vector3(0, 1.0, 0)
	if not Rect2(Vector2.ZERO, SCREEN).has_point(camera.unproject_position(chest)):
		print("  off screen")
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		camera.global_position, chest, 1
	)
	var hit: Dictionary = root.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		print("  hidden behind something at ", hit["position"])
	return hit.is_empty()


func _judge(what: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_fails += int(not ok)


func _click(at: Vector2) -> void:
	_mouse(at, true)
	await process_frame
	_mouse(at, false)
	await process_frame


func _mouse(at: Vector2, down: bool) -> void:
	_move(at)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)


func _move(at: Vector2) -> void:
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)


func _wait(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await process_frame
