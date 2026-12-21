extends SceneTree
## Dev helper for the realistic look: the hero corner through the play camera, always the same way, and
## the frame time there (vsync off). About 15 s. Run:
## godot --audio-driver Dummy --path . --script res://tools/capture_corner.gd -- --tag=x [--shots=play,yard]
## --card=hen also opens that word's learning card (at each --wait second) in the last shot's place.
## --time=evening|night runs the day forward first.
## The shot "goal" stands in front of the goal marker, wherever the quest put it.
## --drive drives his car down the village road past the corner and times every frame.
## --cost prints what each part of the picture costs at the last shot.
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
var _card: String = ""
var _waits: PackedStringArray = PackedStringArray(["2.0"])
var _cost: bool = false
var _drives: bool = false
var _time_of_day: String = ""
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
		elif arg.begins_with("--time="):
			_time_of_day = arg.substr(7)
		elif arg == "--drive":
			_drives = true
		elif arg == "--cost":
			_cost = true
		elif arg.begins_with("--card="):
			_card = arg.substr(7)
		elif arg.begins_with("--wait="):
			_waits = arg.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	seed(5)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/look_%s" % _tag)
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	var began: int = Time.get_ticks_msec()
	_town = (load("res://game/world/greybox/greybox_village.tscn") as PackedScene).instantiate()
	root.add_child(_town)
	# After the town has loaded the settings.
	(save.get("settings") as Dictionary)["microphone"] = false
	print("LOAD ms ", Time.get_ticks_msec() - began)
	_run.call_deferred()


func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	(_town.get("learning") as Node).set("is_busy", func() -> bool: return true)
	(_town.get("pointer") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var hero: Node3D = _town.get("hero")
	var friend: Node3D = _town.get("companion")
	if _time_of_day != "":
		var day: Node = _day_cycle()
		for phase: float in [420.0] + ([470.0] if _time_of_day == "night" else []):
			day.set("_clock", phase)
			Engine.time_scale = 6.0
			await create_timer(12.0).timeout
			Engine.time_scale = 1.0
	for shot: String in _shots:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		var at: Vector3 = SHOTS.get(shot, SHOTS["start"])[0]
		if shot == "goal":
			at = (_town.get("marker") as Node3D).global_position + Vector3(-1.0, 0, 4.2)
		hero.global_position = at
		friend.global_position = at + Vector3(1.4, 0, 1.0)
		(hero.get("_body") as Node3D).rotation.y = PI + deg_to_rad(SHOTS.get(shot, SHOTS["start"])[1])
		(friend.get("_body") as Node3D).rotation.y = PI - 0.5
		for i: int in SETTLE / 2:
			await _frame()
		var drawn: int = Engine.get_frames_drawn()
		var start: int = Time.get_ticks_usec()
		for i: int in MEASURE:
			await process_frame
		var ms: float = (Time.get_ticks_usec() - start) / 1000.0 / MEASURE
		# macOS stops drawing a window that is covered: then the time and the picture mean nothing.
		if Engine.get_frames_drawn() - drawn < MEASURE - 2:
			print("SHOT %s: covered, so no valid time" % shot)
			ms = -1.0
			for i: int in 5:
				await _frame()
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
	if _drives:
		await _drive()
	if _cost:
		await _show_costs()
	if _card != "":
		await _show_card(hero.global_position)
	quit()


func _drive() -> void:
	var car: Node3D = _town.get("car")
	car.global_position = Vector3(-24, 0.1, 16)
	car.rotation.y = 0.0
	_town.call("_enter_car")
	for i: int in 40:
		await _frame()
	var times: Array[float] = []
	var hidden: int = 0
	var began: int = Time.get_ticks_msec()
	while car.global_position.z > -17.0 and Time.get_ticks_msec() - began < 15000:
		car.call("drive_to", Vector3(-24, 0, -20))
		var drawn: int = Engine.get_frames_drawn()
		var start: int = Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		hidden += int(Engine.get_frames_drawn() == drawn)
		if absf(car.global_position.z) < 0.15:
			root.get_texture().get_image().save_png(
				ProjectSettings.globalize_path("res://build/look/%s_drive.png" % _tag)
			)
	var total: float = 0.0
	for ms: float in times:
		total += ms
	times.sort()
	print(
		(
			"SHOT drive frames=%d average=%.2f ms, slowest 1 in 100=%.2f ms, reached z=%.0f %s"
			% [
				times.size(),
				total / times.size(),
				times[int(times.size() * 0.99) - 1],
				car.global_position.z,
				"" if hidden < 5 else "INVALID (covered)"
			]
		)
	)


## One frame, drawn even when other windows cover ours (macOS stops drawing those by itself). The tool
## never comes to the front: someone may be working on this Mac. Covered frames have no valid time.
func _frame() -> void:
	var drawn: int = Engine.get_frames_drawn()
	await process_frame
	await process_frame
	if Engine.get_frames_drawn() == drawn:
		RenderingServer.force_draw(false)


func _show_card(at: Vector3) -> void:
	var learning: Node = _town.get("learning")
	learning.set("is_busy", func() -> bool: return false)
	# The way the game does it: he clicks the thing itself; words without a thing picture the boy's place.
	var thing: Node = null
	for node: Node in _town.find_children("*", "Area3D", true, false):
		if thing == null and node.get("word_id") == StringName(_card) and node.has_method("picture_view"):
			thing = node
	if thing != null:
		_town.call("_on_pickable_clicked", thing)
	else:
		learning.call("request", StringName(_card), at, at + Vector3(1.6, 2.0, 3.6))
	var began: int = Time.get_ticks_msec()
	for wait: String in _waits:
		while Time.get_ticks_msec() - began < float(wait) * 1000.0:
			await process_frame
		var drawn: int = Engine.get_frames_drawn()
		var start: int = Time.get_ticks_usec()
		for i: int in MEASURE:
			await process_frame
		if Engine.get_frames_drawn() - drawn < MEASURE - 2:
			print("SHOT card: covered, so no valid time")
			start = Time.get_ticks_usec()
			for i: int in 20:
				await _frame()
		var path: String = "res://build/look/%s_card%s.png" % [_tag, wait]
		print("SHOT card %s ms=%.2f" % [wait, (Time.get_ticks_usec() - start) / 1000.0 / MEASURE])
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))

	learning.get("card").call("close")
	for i: int in 3:
		await _frame()
	root.get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://build/look/%s_closed.png" % _tag)
	)


func _show_costs() -> void:
	var env: Environment = (
		(_town.find_children("*", "WorldEnvironment", false, false)[0] as WorldEnvironment).environment
	)
	var sun: DirectionalLight3D = _town.find_children("*", "DirectionalLight3D", false, false)[0]
	var things: Array[Node] = _town.find_children("*", "GeometryInstance3D", true, false)
	await _time("all")
	env.sdfgi_enabled = false
	await _time("no sdfgi")
	env.sdfgi_enabled = true
	env.ssao_enabled = false
	await _time("no ssao")
	env.ssao_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	await _time("2 shadow splits")
	sun.shadow_enabled = false
	await _time("no shadow")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	root.msaa_3d = Viewport.MSAA_2X
	await _time("msaa 2x")
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = 0.75
	await _time("3d scale 0.75")
	root.scaling_3d_scale = 1.0
	for thing: Node in things:
		if thing is MultiMeshInstance3D:
			(thing as Node3D).visible = false
	await _time("no multimeshes")


func _time(label: String) -> void:
	for i: int in 30:
		await process_frame
	var drawn: int = Engine.get_frames_drawn()
	var start: int = Time.get_ticks_usec()
	for i: int in 50:
		await process_frame
	var ms: float = (Time.get_ticks_usec() - start) / 50000.0
	var calls: int = RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
	)
	var valid: bool = Engine.get_frames_drawn() - drawn >= 48
	print("SHOT cost %-16s ms=%.2f calls=%d %s" % [label, ms, calls, "" if valid else "INVALID (covered)"])


func _day_cycle() -> Node:
	for node: Node in _town.find_children("*", "Node", true, false):
		if node.has_method("_show_moon"):
			return node
	return null
