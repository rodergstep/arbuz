extends SceneTree
## Dev check of bodies and movement: nobody goes through anything, nobody gets stuck, the steps fit the
## speed. No window needed. The boy runs a tour of random clicks through the town; every physics step the
## bodies of the boy, Tygrytsa and the car are measured against everything solid. Run:
## godot --headless --audio-driver Dummy --fixed-fps 60 --path . \
##   --script res://tools/check_movement.gd -- --town=ukraine|england \
##   --case=things|tour|drive|bridges|ball|together|toys

const TOWNS: Dictionary[String, String] = {
	"ukraine": "res://game/world/ukraine_village/hill_village.tscn",
	"england": "res://game/world/england/harbour_town.tscn",
}
const STILL: int = 1 | 16
const EVERYBODY: int = 1 | 16 | 4 | 32
## Deeper than this (metres) counts as going through.
const DEEP: float = 0.12

var _town_name: String = "ukraine"
var _case: String = "tour"
var _town: Node3D
var _hero: CharacterBody3D
var _friend: CharacterBody3D
var _car: CharacterBody3D
var _fails: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			_case = arg.substr(7)
		elif arg.begins_with("--town="):
			_town_name = arg.substr(7)
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/movement_%s_%s" % [_town_name, _case])
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	_rng.seed = 5
	var began: int = Time.get_ticks_msec()
	_town = (load(TOWNS[_town_name]) as PackedScene).instantiate()
	root.add_child(_town)
	print("  town built in %d ms" % (Time.get_ticks_msec() - began))
	(save.get("settings") as Dictionary)["microphone"] = false
	_run.call_deferred()


func _run() -> void:
	_hero = _town.get("hero")
	_friend = _town.get("companion")
	_car = _town.get("car")
	(_town.get("learning") as Node).set("is_busy", func() -> bool: return true)
	await _steps(30)
	match _case:
		"things":
			await _into_things()
		"tour":
			await _tour()
		"drive":
			await _drive()
		"bridges":
			await _bridges()
		"ball":
			await _ball()
		"together":
			await _together()
		"toys":
			await _toys()
		_:
			_judge("unknown case", false)
	print("MOVEMENT %s %s fails=%d" % [_town_name, _case, _fails])
	quit(mini(_fails, 1))


## He runs straight at one thing of every kind, with the arrow keys' way of moving.
func _into_things() -> void:
	var seen: Dictionary[String, bool] = {}
	for node: Variant in _town.find_children("*", "CollisionShape3D", true, false):
		if not is_instance_valid(node):
			continue
		var shape: CollisionShape3D = node
		var body: StaticBody3D = shape.get_parent() as StaticBody3D
		if body == null or not body.collision_layer in [16, 32]:
			continue
		var size: Vector3 = shape.shape.get_debug_mesh().get_aabb().size.snappedf(0.3)
		if seen.has(str(size)):
			continue
		var at: Vector3 = Vector3(shape.global_position.x, 0, shape.global_position.z)
		var from: Vector3 = Vector3.INF
		for turn: float in [0.0, 90.0, 180.0, 270.0]:
			var spot: Vector3 = (
				at + Vector3(0, 0, maxf(size.x, size.z) / 2.0 + 1.6).rotated(Vector3.UP, deg_to_rad(turn))
			)
			if _free(spot, 0.5):
				from = spot
				break
		if from == Vector3.INF:
			continue
		seen[str(size)] = true
		_hero.global_position = _on_ground(from)
		_hero.velocity = Vector3.ZERO
		await _steps(5)
		var deepest: float = 0.0
		var way: Vector3 = (at - from).normalized()
		_push(way)
		for i: int in 90:
			await physics_frame
			deepest = maxf(deepest, _depth(_hero, EVERYBODY))
		_push(Vector3.ZERO)
		_judge("into %s: %.2f m deep" % [size, deepest], deepest < DEEP)


## Random clicks all over the town.
func _tour() -> void:
	var area: Rect2 = _town.get("pointer").get("walk_area")
	var worst: Array[float] = [0.0, 0.0]
	var far: float = 0.0
	var late: int = 0
	var inside: Array[int] = [0, 0]
	var arrived: int = 0
	for i: int in 30:
		var goal: Vector3 = Vector3(
			_rng.randf_range(area.position.x, area.end.x), 0, _rng.randf_range(area.position.y, area.end.y)
		)
		_no_story()
		_hero.call("go_to", goal)
		var end: Vector3 = (_hero.get("_path") as RefCounted).call("end")
		var frames: int = 0
		while bool(_hero.call("is_walking")) and frames < 60 * 40:
			await physics_frame
			frames += 1
			for k: int in 2:
				var deep: float = _depth([_hero, _friend][k], EVERYBODY)
				if deep > DEEP:
					inside[k] += 1
				worst[k] = maxf(worst[k], deep)
			if frames % 300 == 0 and _flat(_hero.global_position - _friend.global_position) > 5.0:
				print(
					(
						"  she is at %s, resting %s, stuck %.1f, visible %s, beside %s, he at %s"
						% [
							_friend.global_position.snappedf(0.1),
							_friend.get("_resting"),
							_friend.get("_stuck"),
							_friend.visible,
							_beside(_friend.global_position),
							_hero.global_position.snappedf(0.1)
						]
					)
				)
			var gap: float = _flat(_hero.global_position - _friend.global_position)
			far = maxf(far, gap)
			late += int(gap > 5.0)
		var miss: float = _flat(_hero.global_position - end)
		if miss >= 1.0:
			print("  beside him: ", _beside(_hero.global_position))
		arrived += int(miss < 1.0)
		if miss >= 1.0:
			print(
				(
					"  stopped %.1f m short of %s at %s"
					% [miss, end.snappedf(0.1), _hero.global_position.snappedf(0.1)]
				)
			)
	_judge("he got where he was sent %d of 30" % arrived, arrived >= 28)
	_judge("the boy: deepest %.2f m, %d steps inside something" % [worst[0], inside[0]], inside[0] == 0)
	_judge("Tygrytsa: deepest %.2f m, %d steps inside something" % [worst[1], inside[1]], inside[1] == 0)
	_judge("Tygrytsa was at most %.1f m away, %.1f s farther than 5 m" % [far, late / 60.0], far < 14.0)


func _drive() -> void:
	_town.call("enter_car")
	var deepest: float = 0.0
	var inside: int = 0
	var arrived: int = 0
	var grazes: int = 0
	for i: int in 16:
		var goal: Vector3 = Vector3(_rng.randf_range(-34, 34), 0, _rng.randf_range(-27, 34))
		_no_story()
		_car.call("drive_to", goal)
		var end: Vector3 = (_car.get("_path") as RefCounted).call("end")
		var frames: int = 0
		while bool(_car.get("_has_target")) and frames < 60 * 40:
			await physics_frame
			frames += 1
			var deep: float = _depth(_car, STILL | 32)
			if deep > DEEP and _only_grazes(_car, STILL | 32):
				grazes += 1
				deep = 0.0
			deepest = maxf(deepest, deep)
			inside += int(deep > DEEP)
			if deep > DEEP:
				print(
					(
						"  car %.2f deep at %s: %s"
						% [deep, _car.global_position.snappedf(0.1), _touching(_car, STILL | 32)]
					)
				)
		var miss: float = _flat(_car.global_position - end)
		arrived += int(miss < 3.0)
		if miss >= 3.0:
			print("  beside the car: ", _beside(_car.global_position - _car.global_basis.z * 2.0))
			print(
				(
					"  car %.1f m short of %s at %s"
					% [miss, end.snappedf(0.1), _car.global_position.snappedf(0.1)]
				)
			)
	_judge("the car got where it was sent %d of 16" % arrived, arrived >= 15)
	_judge("the car: deepest %.2f m, %d steps inside something" % [deepest, inside], inside < 10)
	print("  %d steps where a corner only grazed something" % grazes)
	_car.call("stop")
	await _steps(90)
	_town.call("exit_car")
	await _steps(5)
	_judge(
		"he and Tygrytsa stand free beside the car",
		_depth(_hero, EVERYBODY) + _depth(_friend, EVERYBODY) < DEEP
	)


## Over every bridge both ways at full speed: the car lies on the deck, it doesn't tip or hop.
func _bridges() -> void:
	var land: Object = _town.get("land")
	if land.get("bridges") == null:
		print("  no bridge in this town")
		return
	var decks: PackedVector3Array = land.get("bridges")
	_town.call("enter_car")
	for i: int in decks.size():
		for side: float in [1.0, -1.0]:
			var along: Vector3 = Vector3(side, 0, 0).rotated(Vector3.UP, land.get("bridge_yaws")[i])
			_no_story()
			_car.call("stop")
			_car.set("_speed", 0.0)
			_car.global_position = _on_ground(decks[i] - along * 13.0) + Vector3(0, 0.1, 0)
			_car.rotation.y = atan2(-along.x, -along.z)
			# Tygrytsa gets in first.
			await _steps(120)
			_car.call("drive_to", decks[i] + along * 13.0)
			var tipped: float = 0.0
			var jolt: float = 0.0
			var lifted: float = 0.0
			var fast: float = 0.0
			var frames: int = 0
			var was: float = _car.global_position.y
			while bool(_car.get("_has_target")) and frames < 60 * 15:
				await physics_frame
				frames += 1
				var tilt: Vector3 = (_car.get("_tilt") as Node3D).rotation
				tipped = maxf(tipped, rad_to_deg(maxf(absf(tilt.x), absf(tilt.z))))
				var climbs: float = (_car.global_position.y - was) * 60.0
				was = _car.global_position.y
				jolt = maxf(jolt, absf(climbs - fast))
				fast = climbs
				if _flat(_car.global_position - decks[i]) < 3.0:
					lifted = maxf(lifted, absf(was - decks[i].y))
			_judge(
				(
					"bridge %d: tipped %.0f°, %.2f m off the deck, jolt %.1f m/s, %.1f s"
					% [i, tipped, lifted, jolt, frames / 60.0]
				),
				tipped < 12.0 and lifted < 0.1 and jolt < 1.5
			)


func _ball() -> void:
	var ball: RigidBody3D = null
	for node: Node in _town.find_children("*", "RigidBody3D", true, false):
		ball = node
	var from: Vector3 = ball.global_position
	_hero.global_position = _on_ground(Vector3(from.x, 0, from.z + 2.5))
	await _steps(5)
	_push(Vector3(0, 0, -1))
	var deepest: float = 0.0
	for i: int in 60:
		await physics_frame
		var gap: float = _flat(_hero.global_position - ball.global_position)
		deepest = maxf(deepest, 0.8 - gap)
	_push(Vector3.ZERO)
	await _steps(200)
	var gone: Vector3 = ball.global_position - from
	_judge(
		"the ball rolled %s, he was %.2f m in it" % [gone.snappedf(0.1), deepest],
		gone.z < -2.0 and deepest < DEEP
	)
	_judge(
		"its word went with it",
		_flat((ball.get_parent() as Node3D).global_position - ball.global_position) < 0.1
	)


## He runs straight on for some seconds: she runs beside him, steadily and without wagging.
func _together() -> void:
	for way: Vector3 in [
		Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 1).normalized(), Vector3(-1, 0, 0)
	]:
		_push(way)
		await _steps(40)
		var swings: int = 0
		var side: float = 0.0
		var turned: float = 0.0
		var body: Node3D = _friend.get("_body")
		for i: int in 200:
			var was: float = body.rotation.y
			await physics_frame
			var step: float = rad_to_deg(angle_difference(was, body.rotation.y))
			turned = turned + step if signf(step) == side else step
			side = signf(step)
			if absf(turned) > 12.0 and absf(turned - step) <= 12.0:
				swings += 1
		_push(Vector3.ZERO)
		_judge("beside him: she swung round %d times in 3.3 s" % swings, swings <= 3)
		await _steps(40)


## No talk and no ferry on the way.
func _no_story() -> void:
	_town.call("clear_marker")
	_friend.call("set_goal", null)


## "Forward" on the keys, with that way as his forward, wherever the camera looks (steering has its own
## check_behind.gd); zero lets go.
func _push(way: Vector3) -> void:
	if way == Vector3.ZERO:
		Input.action_release(&"move_up")
		return
	_hero.set("_way_yaw", atan2(-way.x, -way.z))
	_hero.set("_let_go", 0.0)
	Input.action_press(&"move_up")


func _steps(count: int) -> void:
	for i: int in count:
		await physics_frame


func _on_ground(spot: Vector3) -> Vector3:
	return (load("res://game/world/land.gd") as GDScript).call("place", Vector3(spot.x, 0, spot.z))


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## How deep the body stands in something solid (metres, sideways only: the ground doesn't count).
func _depth(who: CharacterBody3D, mask: int) -> float:
	var deepest: float = 0.0
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	for node: Node in who.get_children():
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape == null or shape.disabled:
			continue
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = shape.shape
		query.transform = shape.global_transform.translated(Vector3(0, 0.05, 0))
		query.collision_mask = mask
		query.exclude = [who.get_rid()]
		var pairs: Array[Vector3] = space.collide_shape(query, 16)
		for i: int in range(0, pairs.size(), 2):
			var apart: Vector3 = pairs[i] - pairs[i + 1]
			if absf(apart.y) < maxf(absf(apart.x), absf(apart.z)):
				deepest = maxf(deepest, _flat(apart))
	return deepest


## Where a corner just grazes a thing the engine's contact points can lie far apart. Real depth: moved
## out by DEEP in some direction the body is free.
func _only_grazes(who: CharacterBody3D, mask: int) -> bool:
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	for i: int in 16:
		var out: Vector3 = Vector3(DEEP, 0.05, 0).rotated(Vector3.UP, TAU * i / 16.0)
		var free: bool = true
		for node: Node in who.get_children():
			var shape: CollisionShape3D = node as CollisionShape3D
			if shape == null or shape.disabled:
				continue
			var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
			query.shape = shape.shape
			query.transform = shape.global_transform.translated(out)
			query.collision_mask = mask
			query.exclude = [who.get_rid()]
			free = free and space.intersect_shape(query, 1).is_empty()
		if free:
			return true
	return false


## What the body's shapes reach into, and the pairs of points that say so.
func _touching(who: CharacterBody3D, mask: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	for node: Node in who.get_children():
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape == null or shape.disabled:
			continue
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = shape.shape
		query.transform = shape.global_transform.translated(Vector3(0, 0.05, 0))
		query.collision_mask = mask
		query.exclude = [who.get_rid()]
		for hit: Dictionary in space.intersect_shape(query, 8):
			var body: CollisionObject3D = hit["collider"]
			var part: Node3D = body.shape_owner_get_owner(body.shape_find_owner(hit["shape"]))
			out.append("%s at %s" % [body.name, part.global_position.snappedf(0.1)])
		out.append(str(space.collide_shape(query, 16)))
	return out


## A click on every toy from a few metres away: he jumps into the puddle, swings and gets off, kicks the ball.
func _toys() -> void:
	await _first_cards()
	for toy: Node3D in (_town.get("toys") as Node3D).get_children():
		await _start_beside(toy)
		_town.call("on_pickable_clicked", toy)
		if toy.get("word_id") == &"puddle":
			await _wait_for(func() -> bool: return _hero.get("_jumped") != INF, 600)
			await _wait_for(func() -> bool: return _hero.get("_jumped") == INF, 120)
			_judge(
				"he jumps into the puddle at %s" % toy.position.snappedf(0.1),
				toy.call("holds", _spot_of(_hero))
			)
			continue
		if toy.has_method("next_word"):
			await _push_and_pull(toy)
			continue
		var seated: Callable = func() -> bool: return _hero.call("is_seated")
		_judge("he sits on the swing", await _wait_for(seated, 900))
		await _steps(120)
		_town.call("on_pickable_clicked", toy)
		_judge("he gets off by himself", await _wait_for(func() -> bool: return not seated.call(), 1800))
		await _steps(5)
		_judge("he stands beside it", _hero.global_position.distance_to(toy.call("step")) < 0.3)
	for thing: Node in _town.get_children():
		if thing is Area3D and thing.get("word_id") == &"ball":
			var ball: Node3D = thing as Node3D
			await _start_beside(ball)
			var from: Vector3 = ball.global_position
			_town.call("on_pickable_clicked", ball)
			var gone: Callable = func() -> bool: return ball.global_position.distance_to(from) > 1.2
			_judge("the ball rolls away", await _wait_for(gone, 300))


## There and back: he keeps hold of it, never goes through it, and gets free of it.
func _push_and_pull(duck: Node3D) -> void:
	# The first cards have used it already: it may stand at either end.
	for go: int in 2:
		var word: StringName = duck.call("next_word")
		var from: Vector3 = duck.global_position
		_town.call("on_pickable_clicked", duck)
		var holds: Callable = func() -> bool: return _hero.call("is_hauling")
		_judge("%s: he takes hold of the duck" % word, await _wait_for(holds, 900))
		await _steps(60)
		var near: float = _hero.global_position.distance_to(duck.global_position)
		_judge("%s: he keeps beside it (%.2f)" % [word, near], near > 0.7 and near < 1.8)
		_judge(
			"%s: he lets go at the end" % word, await _wait_for(func() -> bool: return not holds.call(), 900)
		)
		_judge(
			"%s: it went all the way" % word,
			duck.global_position.distance_to(from) > 3.0 and duck.get("done")
		)
		await _steps(60)
	_town.call("on_pickable_clicked", duck)
	await _wait_for(func() -> bool: return _hero.call("is_hauling"), 900)
	await _steps(30)
	var aside: Vector3 = _hero.global_position + Vector3(2.5, 0, -2.5)
	_town.call("_on_ground_clicked", aside)
	await _steps(90)
	var free: bool = not _hero.call("is_hauling")
	_judge("he leaves the duck when he wants", free and _hero.global_position.distance_to(aside) < 1.5)


## The first time: the fun, then the card. Nothing holds a card back here, so one that comes too soon shows.
func _first_cards() -> void:
	var learning: Node = _town.get("learning")
	var card: CanvasLayer = learning.get("card")
	var busy: Callable = learning.get("is_busy")
	learning.set("is_busy", func() -> bool: return false)
	learning.set("_start_ms", -1000000)
	var fun: Dictionary[StringName, Callable] = {
		&"puddle": func() -> bool: return _hero.get("_jumped") > 0.8 and _hero.get("_jumped") != INF,
		&"swing": func() -> bool: return _hero.call("is_seated"),
	}
	var toys: Array[Node] = (_town.get("toys") as Node).get_children()
	toys.append_array(_town.get_children().filter(func(n: Node) -> bool: return n.get("word_id") == &"ball"))
	var seen: Array[StringName] = []
	for toy: Node3D in toys:
		var word: StringName = toy.get("word_id")
		if seen.has(word):
			continue
		seen.append(word)
		learning.set("_last_closed_ms", -1000000)
		await _start_beside(toy)
		var from: Vector3 = toy.global_position
		var played: Callable = fun.get(
			word, func() -> bool: return toy.global_position.distance_to(from) > 1.5
		)
		_town.call("on_pickable_clicked", toy)
		var first: bool = await _wait_for(func() -> bool: return played.call() or card.get("is_open"), 900)
		_judge("%s: the fun comes before the card" % word, first and not card.get("is_open"))
		await _steps(20)
		_judge("%s: the card waits a little" % word, not card.get("is_open"))
		_judge(
			"%s: then the card opens" % word, await _wait_for(func() -> bool: return card.get("is_open"), 400)
		)
		card.call("close")
		await _wait_for(func() -> bool: return not paused, 200)
		_hero.call("get_off")
	learning.set("is_busy", busy)


func _start_beside(toy: Node3D) -> void:
	for far: float in [3.2, 4.0, 5.0]:
		for turn: int in 8:
			var spot: Vector3 = toy.global_position + Vector3(0, 0, far).rotated(Vector3.UP, TAU * turn / 8.0)
			if _free(spot, 0.5):
				_hero.global_position = _on_ground(spot)
				_hero.velocity = Vector3.ZERO
				await _steps(20)
				return


func _spot_of(who: Node3D) -> Vector3:
	return who.global_position


## True when it happened within so many steps.
func _wait_for(happened: Callable, steps: int) -> bool:
	for i: int in steps:
		if happened.call():
			return true
		await physics_frame
	return false


## Names and places of the solid things around a spot.
func _beside(spot: Vector3) -> PackedStringArray:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 1.3
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = spot + Vector3(0, 1.0, 0)
	query.collision_mask = EVERYBODY | 64
	var out: PackedStringArray = PackedStringArray()
	for hit: Dictionary in root.world_3d.direct_space_state.intersect_shape(query, 8):
		var body: Node3D = hit["collider"]
		out.append(
			"%s %s of %s" % [body.name, body.global_position.snappedf(0.1), body.get_parent().get("word_id")]
		)
	return out


func _free(spot: Vector3, radius: float) -> bool:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = _on_ground(spot) + Vector3(0, radius + 0.35, 0)
	query.collision_mask = EVERYBODY
	return root.world_3d.direct_space_state.intersect_shape(query, 1).is_empty()


func _judge(what: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_fails += int(not ok)
