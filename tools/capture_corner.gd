extends SceneTree
## Dev helper for the realistic look: the hero corner through the play camera, always the same way, and
## the frame time there (vsync off). About 15 s. Run:
## godot --audio-driver Dummy --path . --script res://tools/capture_corner.gd -- --tag=x [--shots=play,yard]
## --card=hen also opens that word's learning card (at each --wait second) in the last shot's place.
## --time=evening|night runs the day forward first.
## --festival dresses the square in England (shots party, cake, animals).
## The shot "goal" stands in front of the goal marker, wherever the quest put it.
## --town=england goes to the other town (shots bakery, cafe, street, behind, harbour,
## ferry, square, toys, farm, terrace, west, east, stop, park, pond, dog).
## --drive drives his car down the village road past the corner and times every frame.
## The shot "close" looks at them from near; a shot like "8.2:14" stands at that x:z of the map.
## --moves then films the two of them from near: walking (4 pictures), pointing, and each hat.
## --car takes pictures of his car from all round, the paints and the hat stands.
## --cost prints what each part of the picture costs at the last shot.
## Shots land in build/look/<tag>_<shot>.png.

## name: where the boy stands, and which way he faces (degrees; 0 = towards the camera).
const SHOTS: Dictionary[String, Array] = {
	"play": [Vector3(-25.2, 0, 0.6), 25.0],
	"yard": [Vector3(-28.2, 0, 0.2), 160.0],
	"road": [Vector3(-23.4, 0, -4.5), -30.0],
	"close": [Vector3(-24.6, 0, 1.2), 12.0],
	"start": [Vector3(-14, 0, 8), 0.0],
	"gate": [Vector3(4, 0, 14.5), 170.0],
	"door": [Vector3(-14, 0, -23.5), 170.0],
	"doors": [Vector3(-9.4, 0, -1.8), 170.0],
	"orchard": [Vector3(-12, 0, -7), 170.0],
	"south": [Vector3(-4, 0, 36), 170.0],
	"sweep": [Vector3(20, 0, 19), 170.0],
	# --town=england
	"bakery": [Vector3(-6.2, 0, -5.2), 150.0],
	"street": [Vector3(0.6, 0, -5.6), 20.0],
	"behind": [Vector3(-8, 0, -18.6), 90.0],
	"cafe": [Vector3(8.6, 0, -5.4), 165.0],
	"harbour": [Vector3(-4, 0, -25.2), 160.0],
	"square": [Vector3(-3, 0, 10.5), 160.0],
	"toys": [Vector3(-25, 0, 9), -60.0],
	"farm": [Vector3(24.5, 0, 27.5), 60.0],
	"west": [Vector3(-30.5, 0, -8.5), 170.0],
	"east": [Vector3(30.0, 0, -8.5), 190.0],
	"stop": [Vector3(26.8, 0, 3.0), 170.0],
	"park": [Vector3(14.5, 0, 17.0), 170.0],
	"ferry": [Vector3(-5.5, 0, -28.6), 170.0],
	# --town=england --festival
	"party": [Vector3(0.4, 0, 14.5), 170.0],
	"cake": [Vector3(-5.2, 0, 14.6), 170.0],
	"animals": [Vector3(6.0, 0, 16.6), 170.0],
	"pond": [Vector3(12.4, 0, 1.6), 170.0],
	"dog": [Vector3(10.6, 0, 18.2), 170.0],
	"terrace": [Vector3(-3, 0, 37), 170.0],
	"pig": [Vector3(-6.5, 0, 36.5), 0.0],
	"sheep": [Vector3(29.5, 0, 34.5), 0.0],
}
const VILLAGE: String = "res://game/world/ukraine_village/hill_village.tscn"
const ENGLAND: String = "res://game/world/england/harbour_town.tscn"
const SETTLE: int = 110
const MEASURE: int = 60

var _tag: String = "corner"
var _scene: String = VILLAGE
var _shots: PackedStringArray = PackedStringArray(["play", "yard", "road", "start"])
var _card: String = ""
var _waits: PackedStringArray = PackedStringArray(["2.0"])
var _cost: bool = false
var _festival: bool = false
var _folk: bool = false
var _without: PackedStringArray = []
var _drive_log: PackedStringArray = []
var _moves: bool = false
var _car: bool = false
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
		elif arg == "--town=england":
			_scene = ENGLAND
		elif arg == "--drive":
			_drives = true
		elif arg.begins_with("--without="):
			_without = arg.substr(10).split(",")
		elif arg == "--folk":
			_folk = true
		elif arg == "--car":
			_car = true
		elif arg == "--moves":
			_moves = true
		elif arg == "--festival":
			_festival = true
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
	if _festival:
		# As after the finale: every chapter is done.
		for done: String in ["prologue", "bakery", "balloons", "animals", "clock", "festival"]:
			save.call("mark_encountered", "chapter:" + done)
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	var began: int = Time.get_ticks_msec()
	_town = (load(_scene) as PackedScene).instantiate()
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
		if ":" in shot:  # Anywhere: x:z
			at = Vector3(float(shot.get_slice(":", 0)), 0, float(shot.get_slice(":", 1)))
		if shot == "goal":
			at = (_town.get("marker") as Node3D).global_position + Vector3(-1.0, 0, 4.2)
		at = _on_ground(Vector3(at.x, 0, at.z))
		hero.global_position = at
		friend.global_position = _on_ground(Vector3(at.x + 1.4, 0, at.z + 1.0))
		# Waiting for the time of day counts as standing still: she would walk ahead to the goal.
		friend.set("_level", 0)
		friend.set("_idle", 0.0)
		(hero.get("_body") as Node3D).rotation.y = PI + deg_to_rad(SHOTS.get(shot, SHOTS["start"])[1])
		(friend.get("_body") as Node3D).rotation.y = PI - 0.5
		var near: Camera3D = null
		if shot == "close":
			near = _look_at_them(at)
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
		image.save_png(
			ProjectSettings.globalize_path("res://build/look/%s_%s.png" % [_tag, shot.replace(":", "_")])
		)
		if near != null:
			near.queue_free()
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
	if _car:
		await _film_car()
	if _folk:
		await _film_folk()
	if _moves:
		await _film(hero, friend)
	if _drives:
		_try_without()
		await _drive()
	if _cost:
		await _show_costs()
	if _card != "":
		await _show_card(hero.global_position)
	quit()


## --folk: every villager in a row in the meadow, standing, waving and walking, and the faces closer.
func _film_folk() -> void:
	var names: Array[String] = [
		"postman", "grandma", "girl", "farmer", "baker", "toy_maker", "clock_maker", "man", "woman"
	]
	# Loaded here: as a class name it would load before the autoloads and fail.
	var models: GDScript = load("res://game/art/models.gd")
	var row: Array[Node3D] = []
	for i: int in names.size():
		var person: Node3D = models.call("make", names[i])
		_town.add_child(person)
		person.global_position = _on_ground(Vector3(-14.6 + i * 1.15, 0, 7.0))
		person.rotation.y = PI
		row.append(person)
	var camera: Camera3D = Camera3D.new()
	_town.add_child(camera)
	camera.make_current()
	for part: int in [1, 2, 3]:
		var middle: float = [0.0, -13.45, -10.0, -6.55][part]
		camera.fov = 32.0
		_view(camera, Vector3(middle, 1.5, 12.4), Vector3(middle, 0.95, 7.0))
		for i: int in 40:
			await _frame()
		_save("folk_%d" % part)
	for i: int in row.size():
		var player: AnimationPlayer = row[i].get_node_or_null(^"AnimationPlayer") as AnimationPlayer
		if player != null:
			player.play(&"wave" if i % 2 == 0 else &"walk")
			row[i].rotation.y = PI if i % 2 == 0 else PI - 1.1
	camera.fov = 40.0
	_view(camera, Vector3(-10.0, 2.0, 15.6), Vector3(-10.0, 1.0, 7.0))
	for i: int in 50:
		await _frame()
	_save("folk_moves")
	camera.queue_free()
	for person: Node3D in row:
		person.queue_free()


## --car: his car on the village road, from the front, the side, behind and the play camera's height.
func _film_car() -> void:
	var car: Node3D = _town.get("car")
	car.global_position = _on_ground(Vector3(-26.5, 0, -3.6))
	car.rotation.y = PI - 0.5
	(_town.get("hero") as Node3D).global_position = _on_ground(Vector3(-30.5, 0, -2.2))
	(_town.get("companion") as Node3D).global_position = _on_ground(Vector3(-31.8, 0, -1.8))
	var camera: Camera3D = Camera3D.new()
	camera.fov = 32.0
	_town.add_child(camera)
	camera.make_current()
	var views: Dictionary[String, Vector3] = {
		"front": Vector3(1.0, 1.5, 7.2),
		"side": Vector3(7.0, 1.6, 2.4),
		"back": Vector3(3.4, 1.9, -6.6),
		"above": Vector3(0.5, 6.5, 10.0),
	}
	for view: String in views:
		camera.look_at_from_position(
			car.global_position + views[view], car.global_position + Vector3(0, 0.62, 0)
		)
		for i: int in 40:
			await _frame()
		_save("car_" + view)
	# The paint shop and the hat stand in the meadow (TownLife.add_dress_up).
	_view(camera, Vector3(-24.65, 2.6, 12.6), Vector3(-24.65, 0.5, 4.4))
	for i: int in 40:
		await _frame()
	_save("paints")
	_view(camera, Vector3(13.4, 2.6, 13.4), Vector3(13.4, 0.8, 4.6))
	for i: int in 40:
		await _frame()
	_save("stands")
	camera.queue_free()


func _on_ground(at: Vector3) -> Vector3:
	return (load("res://game/world/land.gd") as GDScript).call("place", at)


## Heights are measured from the ground under what it looks at; it never dips into a bank.
func _view(camera: Camera3D, from: Vector3, to: Vector3) -> void:
	var target: Vector3 = _on_ground(to)
	var eye: Vector3 = from + Vector3(0, target.y - to.y, 0)
	eye.y = maxf(eye.y, _on_ground(Vector3(from.x, 0.6, from.z)).y)
	camera.look_at_from_position(eye, target)


## A camera close to the two of them, a little below their eyes.
func _look_at_them(at: Vector3) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	camera.fov = 32.0
	_town.add_child(camera)
	camera.global_position = at + Vector3(1.0, 1.35, 5.4)
	camera.look_at(at + Vector3(0.7, 0.85, 0.4))
	camera.make_current()
	return camera


func _film(hero: Node3D, friend: Node3D) -> void:
	var at: Vector3 = _on_ground(SHOTS["close"][0])
	hero.global_position = at + Vector3(-1.0, 0, -5.0)
	friend.global_position = hero.global_position + Vector3(1.4, 0, 1.0)
	var camera: Camera3D = _look_at_them(at)
	camera.fov = 24.0
	hero.call("go_to", at + Vector3(0.5, 0, 9.0))
	for i: int in 4:
		await create_timer(0.27).timeout
		camera.look_at(hero.global_position + Vector3(0.7, 0.8, 0.5))
		_save("walk%d" % i)
	hero.call("stop")
	hero.global_position = at
	friend.global_position = at + Vector3(1.4, 0, 1.0)
	(hero.get("_body") as Node3D).rotation.y = PI
	(friend.get("_body") as Node3D).rotation.y = PI
	camera.queue_free()
	camera = _look_at_them(at)
	var said: String = friend.get("hint_line")
	friend.set("hint_line", "")
	friend.call("_give_hint", 1)
	await create_timer(0.8).timeout
	_save("point")
	friend.set("hint_line", said)
	camera.fov = 14.0
	camera.look_at(at + Vector3(1.4, 1.2, 1.0))
	var speech: Node = root.get_node("Speech")
	speech.call("say", "Here is our car!", &"en", true)
	var most: float = 0.0
	var shown: MeshInstance3D = friend.find_child("Face", true, false) as MeshInstance3D
	var began: int = Time.get_ticks_msec()
	while shown != null and Time.get_ticks_msec() - began < 2500:
		await process_frame
		var open: float = shown.get_blend_shape_value(shown.find_blend_shape_by_name(&"talk"))
		if open > most + 0.05:
			most = open
			_save("talk")
	print("TALK mouth opens to %.2f" % most)
	camera.fov = 32.0
	camera.global_position = at + Vector3(0.6, 1.9, 3.6)
	camera.look_at(at + Vector3(0, 1.35, 0))
	for hat: StringName in [&"cap", &"sun_hat", &"crown"]:
		hero.call("set_hat", hat)
		await create_timer(0.5).timeout
		_save(hat)
	hero.call("set_hat", &"")
	camera.queue_free()


func _save(shot: String) -> void:
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://build/look/%s_%s.png" % [_tag, shot])
	)


func _drive() -> void:
	var car: Node3D = _town.get("car")
	car.global_position = _on_ground(Vector3(-24, 0.1, 16))
	car.rotation.y = 0.0
	_town.call("enter_car")
	for i: int in 40:
		await _frame()
	var times: Array[float] = []
	var hidden: int = 0
	var began: int = Time.get_ticks_msec()
	while car.global_position.z > -17.0 and Time.get_ticks_msec() - began < 15000:
		car.call("drive_to", _on_ground(Vector3(-24, 0, -20)))
		var drawn: int = Engine.get_frames_drawn()
		var start: int = Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		hidden += int(Engine.get_frames_drawn() == drawn)
		if absf(car.global_position.z) < 0.15:
			root.get_texture().get_image().save_png(
				ProjectSettings.globalize_path("res://build/look/%s_drive.png" % _tag)
			)
			times.pop_back()  # Saving the picture is what took so long, in this frame and the next.
			await process_frame
			continue
		_note_frame(times[-1], car.global_position.z)
	var log_file: FileAccess = FileAccess.open("res://build/look/%s_drive.csv" % _tag, FileAccess.WRITE)
	log_file.store_string("\n".join(_drive_log))
	log_file.close()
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
		_town.call("on_pickable_clicked", thing)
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


## --without=gi,shadow,...: drives with something switched off, to see what it costs.
func _try_without() -> void:
	var holders: Array[Node] = _town.find_children("*", "WorldEnvironment", false, false)
	var env: Environment = (holders[0] as WorldEnvironment).environment
	var sun: DirectionalLight3D = _town.find_children("*", "DirectionalLight3D", false, false)[0]
	for what: String in _without:
		_hide_mesh(what)
		match what:
			"gi":
				env.sdfgi_enabled = false
			"ssao":
				env.ssao_enabled = false
			"shadow":
				sun.shadow_enabled = false
			"soft":
				RenderingServer.directional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
				)
			"atlas":
				RenderingServer.directional_shadow_atlas_set_size(3072, false)
			"glow":
				env.glow_enabled = false
			"sss":
				RenderingServer.sub_surface_scattering_set_quality(
					RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED
				)
			"splits":
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			"msaa":
				root.msaa_3d = Viewport.MSAA_2X
			"scatter_gi", "grass", "all_gi":
				for thing: Node in _town.find_children("*", "GeometryInstance3D", true, false):
					var shape: GeometryInstance3D = thing as GeometryInstance3D
					if what == "all_gi":
						shape.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
					elif shape is MultiMeshInstance3D and what == "grass":
						shape.visible = false
					elif shape is MultiMeshInstance3D:
						shape.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## --without=mesh:<triangles> hides every scattered copy of the mesh with so many triangles;
## mesh:? lists what there is.
func _hide_mesh(what: String) -> void:
	if not what.begins_with("mesh:"):
		return
	var sums: Dictionary[int, Array] = {}
	for thing: Node in _town.find_children("*", "MultiMeshInstance3D", true, false):
		var inst: MultiMeshInstance3D = thing as MultiMeshInstance3D
		var triangles: int = 0
		for i: int in inst.multimesh.mesh.get_surface_count():
			var index: PackedInt32Array = inst.multimesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			triangles += index.size() / 3
		var row: Array = sums.get_or_add(
			triangles, [0, 0, inst.cast_shadow, inst.gi_mode, inst.visibility_range_end]
		)
		row[0] += 1
		row[1] += inst.multimesh.instance_count
		if what.substr(5) == str(triangles):
			inst.visible = false
	if what == "mesh:?":
		for triangles: int in sums:
			print("SHOT mesh triangles=", triangles, " nodes, copies, shadow, gi, end: ", sums[triangles])


## One line per frame of the drive, for finding out which part of it is slow: build/look/<tag>_drive.csv.
func _note_frame(ms: float, z: float) -> void:
	(
		_drive_log
		. append(
			(
				"%.2f,%.2f,%.2f,%.2f,%d,%d"
				% [
					z,
					ms,
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
					RenderingServer.get_frame_setup_time_cpu(),
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				]
			)
		)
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
