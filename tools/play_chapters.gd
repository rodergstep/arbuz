extends SceneTree
## Dev check: plays the English chapters from the first to the last, then the practice loop three times,
## the way he does it: only real mouse clicks at what can be seen on the screen. Prints each step with its
## time, clicks and what went wrong. A fresh dev save every time; learning cards and talks run in full.
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tools/play_chapters.gd -- [--from=chapter3_animals|practice] [--stop=chapter4_clock]
## With --pictures and a 1280x720 window instead of --headless: a picture after each step.

const CHAPTERS: Array[String] = [
	"chapter1_bakery", "chapter2_balloons", "chapter3_animals", "chapter4_clock", "chapter5_festival"
]
## Where the map must lead for each chapter.
const PLACES: Dictionary[String, String] = {
	"chapter2_balloons": "Toys",
	"chapter3_animals": "Farm",
	"chapter4_clock": "Clock",
	"chapter5_festival": "Party",
}
const SCREEN: Rect2 = Rect2(60, 60, 1160, 650)
## The album book in one corner, the map in the other.
const ALBUM: Rect2 = Rect2(1040, 0, 240, 200)
const MAP: Rect2 = Rect2(0, 0, 240, 220)
## A step that takes longer than this has failed (seconds of game time).
const STEP_LIMIT: float = 240.0
const TALK_LIMIT_MS: int = 150000
const PRACTICE_LOOPS: int = 3

var _town: Node3D
var _quest: Node
var _clicks: int = 0
## Clicks at any free place, because the way there was not in the picture: many of them mean trouble.
var _random: int = 0
var _astray: int = 0
var _dodge: int = 0
## Where he was after each of his last clicks.
var _trail: Array[Vector3] = []
## So many clicks he makes only a few steps ahead.
var _short: int = 0
var _dodged_at: Vector3 = Vector3.INF
## What he clicked by mistake in this step: he does not click it again.
var _known: Array[Object] = []
var _heard: Variant
var _fails: int = 0
var _pictures: bool = false
var _time: float = 0.0
var _stop: String = ""
var _wrong_tried: bool = false
## Where he was when the way was last out of the picture.
var _stood: Vector3 = Vector3.INF


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var save: Node = root.get_node("SaveSystem")
	save.set(
		"save_dir",
		"user://dev_saves/play_%d_%d" % [int(Time.get_unix_time_from_system()), OS.get_process_id()]
	)
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	save.call("mark_encountered", "chapter:prologue")
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--pictures":
			_pictures = true
		elif arg.begins_with("--stop="):
			_stop = arg.substr(7)
		elif arg.begins_with("--from="):
			var first: int = CHAPTERS.find(arg.substr(7))
			if first < 0 and arg != "--from=practice":
				print("PLAYED invalid: no chapter called ", arg.substr(7))
				quit(2)
				return
			for i: int in CHAPTERS.size() if first < 0 else first:
				save.call("mark_encountered", _done_key(CHAPTERS[i]))
	_town = (load("res://game/world/england/harbour_town.tscn") as PackedScene).instantiate()
	if DisplayServer.get_name() == "headless":
		# Its window is a tiny square; stretched, the game still sees a 1280x720 screen.
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.add_child(_town)
	_play.call_deferred()


func _done_key(chapter: String) -> String:
	return (load("res://content/chapters/%s.tres" % chapter) as Resource).get("done_key")


func _play() -> void:
	await _wait(0.5)
	# The town has loaded the settings by now. The rest timer would end play: game time runs fast here.
	(root.get_node("SaveSystem").get("settings") as Dictionary)["microphone"] = false
	(_town.get("screens").get("session") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_quest = _town.get("quest")
	var pointer: Node = _town.get("pointer")
	pointer.connect("pickable_clicked", func(area: Area3D) -> void: _heard = area)
	pointer.connect("ground_clicked", func(_p: Vector3) -> void: _heard = null)
	await _wait(1.0)
	print("SCREEN ", root.get_visible_rect().size)
	var loops: int = 0
	while loops < PRACTICE_LOOPS and _fails == 0:
		var chapter: Resource = _quest.get("chapter")
		if chapter.get("id") == StringName(_stop):
			break
		var index: int = _quest.get("index")
		if index < 0:
			await _travel()
			continue
		await _step(chapter, index)
		if chapter.get("id") == &"england_practice" and index == (chapter.get("steps") as Array).size() - 1:
			loops += 1
	print("PLAYED fails=%d game time %.0f s" % [_fails, _time])
	quit(mini(_fails, 1))


## Between two chapters the map opens: he clicks the light on it.
func _travel() -> void:
	var map: Node = _town.get("screens").get("map")
	var tick: int = Time.get_ticks_msec()
	await _wait(0.25)
	# The voices before it run in real time.
	OS.delay_msec(maxi(0, 250 - (Time.get_ticks_msec() - tick)))
	_time -= 0.25
	if not map.get("is_open") or map.get("_leaving"):
		return
	await _wait(4.0)
	if not map.get("is_open"):
		return
	_picture("map")
	var place: Control = (map.get("_places") as Array)[map.get("_next")]
	var there: String = place.name
	await _click(place.get_global_rect().get_center())
	await _wait(3.0)
	var id: String = (_quest.get("chapter") as Resource).get("id")
	var right: bool = PLACES.get(id, "Party") == there and not map.get("is_open")
	_fails += int(not right)
	print("MAP %s: to %s, then %s" % ["ok" if right else "FAIL", there, id])


func _on_button(spot: Vector2) -> bool:
	return ALBUM.has_point(spot) or MAP.has_point(spot)


func _step(chapter: Resource, index: int) -> void:
	var began: float = _time
	var step: Resource = (chapter.get("steps") as Array)[index]
	_clicks = 0
	_random = 0
	_astray = 0
	_known.clear()
	var quiet: int = Time.get_ticks_msec()
	var still: float = 0.0
	var longest: float = 0.0
	var last: Vector3 = _who().global_position
	while _quest.get("chapter") == chapter and _quest.get("index") == index:
		if _time - began > STEP_LIMIT or Time.get_ticks_msec() - quiet > TALK_LIMIT_MS:
			_fails += 1
			var goal: Node3D = _goal(step)
			var aim: Vector3 = goal.global_position if goal != null else Vector3.INF
			print(
				(
					"STUCK %s %d at %s aims %s seen at %s"
					% [chapter.get("id"), index, last, aim, _on_screen(aim)]
				)
			)
			_picture("stuck")
			return
		var tick: int = Time.get_ticks_msec()
		if _busy():
			# Voices run in real time, the game faster: while they talk it waits for them, and it is not
			# counted as playing.
			await _wait(0.25)
			OS.delay_msec(maxi(0, 250 - (Time.get_ticks_msec() - tick)))
			_time -= 0.25
			still = 0.0
			continue
		quiet = Time.get_ticks_msec()
		await _act(step)
		await _wait(0.5)
		var now: Vector3 = _who().global_position
		still = still + 0.5 if now.distance_to(last) < 0.15 else 0.0
		_to_and_fro(step, now)
		longest = maxf(longest, still)
		last = now
	var word: String = str(step.get("word")) + str(step.get("places"))
	print(
		(
			"STEP %s %d %s %s: %.0f s, %d clicks, %d on something else, %d at random, stood %.1f s"
			% [
				chapter.get("id"),
				index,
				step.get("kind"),
				word,
				_time - began,
				_clicks,
				_astray,
				_random,
				longest
			]
		)
	)
	_picture("%s_%d" % [chapter.get("id"), index])


## Back where he was some seconds ago: his clicks send him to and fro. Next time a click in short steps.
func _to_and_fro(step: Resource, now: Vector3) -> void:
	_trail.append(now)
	if _trail.size() <= 12:
		return
	_trail.pop_front()
	var far: float = 0.0
	for was: Vector3 in _trail:
		far = maxf(far, was.distance_to(now))
	if far < 3.0:
		var goal: Node3D = _goal(step)
		# Beside the goal he looks at it again; far from it he goes on in short steps.
		var beside: bool = goal != null and goal.global_position.distance_to(now) < 6.0
		_dodge = 0
		_short = 0 if beside else 10
		_trail.clear()


## Cards, talks and the ferry run on their own.
func _busy() -> bool:
	return (_town.get("learning") as Node).call("is_open") or _town.call("is_busy") or paused


func _who() -> Node3D:
	var car: Node3D = _town.get("car")
	return car if car.get("driving") else _town.get("hero")


## What this step wants him to click, or to walk to.
func _goal(step: Resource) -> Node3D:
	if step.get("kind") == 0:
		return _town.get("car")
	if step.get("kind") == 7:
		var items: Array = _town.get("finding").get("items")
		var best: Node3D = null
		for item: Node3D in items:
			var gap: float = item.global_position.distance_to(_who().global_position)
			if best == null or gap < best.global_position.distance_to(_who().global_position):
				best = item
		return best
	if step.get("kind") == 4:
		return _town.get("finding").get("target")
	return _town.get("marker")


func _act(step: Resource) -> void:
	var door: Node = _town.get("questions").get("door")
	if door.call("is_active"):
		# Once a wrong card first: it must stay friendly.
		var cards: Array = door.get("cards")
		for card: Node3D in cards:
			if card.get("is_answer") == _wrong_tried:
				_wrong_tried = true
				await _click(_on_screen(card.global_position))
				await _wait(1.0)
				return
	if (_town.get("car") as Node3D).get("driving") and not step.get("kind") in [0, 1]:
		# He sat in the car again by a click on it: out with the action button.
		_astray += 1
		for down: bool in [true, false]:
			var key: InputEventAction = InputEventAction.new()
			key.action = &"use"
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame
		_dodge = 1
		return
	var goal: Node3D = _goal(step)
	if goal == null:
		return
	var up: float = 1.0 if step.get("kind") == 0 else (0.6 if goal is Area3D else 0.05)
	var aim: Vector3 = goal.global_position + Vector3(0, up, 0)
	var spot: Vector2 = _on_screen(aim)
	var near: bool = goal.global_position.distance_to(_who().global_position) < 14.0
	var free: bool = SCREEN.has_point(spot) and not _on_button(spot) and not _is_known(spot)
	if near and _dodge == 0 and free and _in_sight(aim):
		await _click(spot)
		await _wait(0.1)
		if _heard == goal or (_heard == null and not goal is Area3D and step.get("kind") != 0):
			# Behind a house the click only leads to its wall: next time along the way.
			_dodge = 1
			return
		if _heard != null and is_instance_valid(_heard) and step.get("kind") == 0 and _heard.has_meta(&"car"):
			return
		_astray += 1
		_dodge = 1
		_remember(step)
		if _busy() or not is_instance_valid(goal):  # Reached meanwhile.
			return
	# Not in sight, or something else is in front of it: go along the way there.
	_heard = null
	var at: Vector2 = _ahead(goal.global_position)
	var where: Vector3 = goal.global_position
	await _click(at)
	await _wait(0.1)
	if OS.get_cmdline_user_args().has("--verbose"):
		print("  at %s to %s click %s heard %s" % [_who().global_position, where, at, _heard])
	# A taxi or a dog stood there: next time a bit nearer.
	var other: bool = is_instance_valid(_heard) or _busy()
	if other:
		_remember(step)
		_dodge += 1
		_dodged_at = _who().global_position
	elif _who().global_position.distance_to(_dodged_at) > 1.5:
		_dodge = maxi(_dodge - 1, 0)
	_astray += int(other)


## His parked car counts too, unless he wants it: or he gets in and out of it for ever.
func _remember(step: Resource) -> void:
	if not is_instance_valid(_heard) or (_heard.has_meta(&"car") and step.get("kind") == 0):
		return
	if OS.get_cmdline_user_args().has("--verbose") and _heard.has_meta(&"car"):
		print("  he clicked his parked car")
	if not _known.has(_heard):
		_known.append(_heard)


func _is_known(spot: Vector2) -> bool:
	return _known.has((_town.get("pointer") as Node).call("_pick", spot))


## The furthest point of the way to the goal that is on the screen.
func _ahead(goal: Vector3) -> Vector2:
	var from: Vector3 = _who().global_position
	var way: PackedVector3Array = PackedVector3Array()
	if (_town.get("car") as Node3D).get("driving"):
		var loop: RefCounted = (_town.get("land") as RefCounted).get("loop")
		var points: PackedVector3Array = loop.get("points")
		var a: int = loop.call("nearest", Vector2(from.x, from.z))
		var b: int = loop.call("nearest", Vector2(goal.x, goal.z))
		var turn: int = posmod(b - a, points.size())
		var side: int = 1 if turn <= points.size() / 2 else -1
		for i: int in mini(9, turn if side > 0 else points.size() - turn):
			way.append(points[posmod(a + side * (i + 1), points.size())])
	else:
		var map: RID = _town.get_world_3d().navigation_map
		var bends: PackedVector3Array = NavigationServer3D.map_get_path(map, from, goal, true)
		var walked: float = 0.0
		for i: int in bends.size() - 1:
			var long: float = bends[i].distance_to(bends[i + 1])
			for k: int in int(long / 0.5) + 1:
				way.append(bends[i].move_toward(bends[i + 1], k * 0.5))
			walked += long
			if walked > 14.0:
				break
	var seen: Array[Vector2] = []
	var behind: Array[Vector2] = []
	var ground: GDScript = load("res://game/world/land.gd")
	for flat: Vector3 in way:
		var p: Vector3 = ground.call("place", Vector3(flat.x, 0.05, flat.z))
		var spot: Vector2 = _on_screen(p)
		if SCREEN.has_point(spot) and not _on_button(spot) and p.distance_to(from) > 0.7:
			# What he has just clicked by mistake he now clicks beside.
			for aside: float in [0.0, 200.0, -200.0, 340.0, -340.0]:
				var beside: Vector2 = spot + Vector2(aside, 0)
				if _on_button(beside):
					continue
				if aside == 0.0 or ((_dodge > 0 or _is_known(spot)) and SCREEN.has_point(beside)):
					var thing: Object = (_town.get("pointer") as Node).call("_pick", beside)
					if thing == null or (_dodge == 0 and not _known.has(thing)):
						if _leads_on(beside, goal):
							(seen if _in_sight(p) else behind).append(beside)
						break
	if _short > 0:
		_short -= 1
		for flat: Vector3 in way:
			var step_on: Vector2 = _on_screen(ground.call("place", Vector3(flat.x, 0.05, flat.z)))
			if from.distance_to(flat) < 2.5 or not SCREEN.has_point(step_on) or _on_button(step_on):
				continue
			if (_town.get("pointer") as Node).call("_pick", step_on) == null and _leads_on(step_on, goal):
				return step_on
	if not seen.is_empty():
		return seen[maxi(seen.size() - 1 - _dodge * 2 % seen.size(), 0)]
	if not behind.is_empty():
		# Round a corner: that way.
		return behind[mini(_dodge, behind.size() - 1)]
	if way.is_empty():
		way.append(goal)
	# Behind the camera: the bottom of the screen, on the side it lies.
	var off: Vector3 = way[mini(8, way.size() - 1)] - from
	var aside: float = off.dot(root.get_camera_3d().global_basis.x)
	var low: Vector2 = Vector2(clampf(640.0 + aside * 80.0, 60.0, 1220.0), 700.0)
	var open: bool = (_town.get("pointer") as Node).call("_pick", low) == null and _leads_on(low)
	if open and from.distance_to(_stood) > 0.1:
		_stood = from
		return low
	# His car is there, or that did not move him: anywhere else, as a child would.
	for i: int in 40:
		var any: Vector2 = SCREEN.position + Vector2(randf(), randf()) * SCREEN.size
		if _on_button(any):
			continue
		if (_town.get("pointer") as Node).call("_pick", any) == null and _leads_on(any):
			_random += 1
			return any
	return low


## A place down the bank may lie right behind his feet in the picture: a click there leads nowhere. Where a
## house hides the way the click lands on its wall, and he would go to the foot of it: with a `goal` the
## click must bring him nearer to that.
func _leads_on(spot: Vector2, goal: Vector3 = Vector3.INF) -> bool:
	var there: Vector3 = (_town.get("pointer") as Node).call("_ground_point", spot)
	var from: Vector3 = _who().global_position
	if Vector2(there.x - from.x, there.z - from.z).length() < 1.2:
		return false
	if goal == Vector3.INF or (_town.get("car") as Node3D).get("driving"):
		return true
	var map: RID = _town.get_world_3d().navigation_map
	return _left(NavigationServer3D.map_get_closest_point(map, there), goal) < _left(from, goal) - 0.5


## Metres to walk from here to there.
func _left(from: Vector3, goal: Vector3) -> float:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(
		_town.get_world_3d().navigation_map, from, goal, true
	)
	var sum: float = 0.0
	for i: int in way.size() - 1:
		sum += way[i].distance_to(way[i + 1])
	return sum


## No house and no hill stands before it.
func _in_sight(at: Vector3) -> bool:
	var eye: Vector3 = root.get_camera_3d().global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eye, at.move_toward(eye, 0.4), 1
	)
	return _town.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _on_screen(at: Vector3) -> Vector2:
	var camera: Camera3D = root.get_camera_3d()
	if camera.is_position_behind(at):
		return Vector2.INF
	return camera.unproject_position(at)


func _click(at: Vector2) -> void:
	_clicks += 1
	var spot: Vector2 = root.get_screen_transform() * at if DisplayServer.get_name() == "headless" else at
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = spot
		event.global_position = spot
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(event)
		await process_frame


func _picture(tag: String) -> void:
	if not _pictures:
		return
	DirAccess.make_dir_recursive_absolute("res://build/look/play")
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://build/look/play/%s.png" % tag)


func _wait(seconds: float) -> void:
	_time += seconds
	for i: int in int(seconds * 60.0):
		await process_frame
