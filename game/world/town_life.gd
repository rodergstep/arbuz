class_name TownLife
extends Node3D
## The town lives (roadmap step 26, first part): vehicles drive slowly round the road loop (a
## red bus, a taxi, a tractor) and animals wander about. Everything can be clicked to learn its
## word. Vehicles always stop for him: when the hero or his car is just ahead, they wait.

const STOP_DISTANCE: float = 7.0
## Half the width a bus needs, with room for a person beside it.
const LANE: float = 1.9
## For him it stops earlier: also when he stands at the kerb and may step out.
const HIS_LANE: float = 3.2
## A vehicle starts its turn this far from a corner, in a bend of this radius (metres).
const CORNER: float = 4.0
const BEND: float = 4.0
## This near, somebody walking stops for him.
const MEET: float = 1.6
## So long it stands and looks at him; then it makes way, so two polite ones never wait for each other.
const POLITE: float = 2.0
## His car stands in front of a vehicle this long (seconds): it drives back the way it came, up to TRAIL
## marks a metre apart, so a narrow bridge is never shut.
const PATIENCE: float = 1.5
const TRAIL: int = 24
## How long it then stands and lets him by.
const HOLD: float = 6.0
## His car got nowhere beside it for this long (seconds), this near (metres): it lets him through.
const STAND_OFF: float = 2.5
const GHOST_NEAR: float = 7.5
const BACK_SPEED: float = 2.2
## Half the way between the axles.
const AXLE: float = 2.0
## Warm window lights of the village hatas at night.
const VILLAGE_LIGHTS: Array[Vector3] = [
	Vector3(4, 2, 11), Vector3(-30, 2, -5), Vector3(30, 2, 9), Vector3(-4, 2, 33), Vector3(-14, 2, -24)
]
## The loop road both towns share (its four corners).
const ROAD_LOOP: Array[Vector3] = [
	Vector3(-24, 0, -22), Vector3(24, 0, -22), Vector3(24, 0, 22), Vector3(-24, 0, 22)
]

var town: GreyboxVillage
var _movers: Array[Dictionary] = []


func setup(the_town: GreyboxVillage) -> void:
	town = the_town


## A vehicle driving round `path` (closed loop of points) at `speed` m/s, starting at point `start`.
func add_vehicle(model: String, word: StringName, path: Array[Vector3], speed: float, start: int = 0) -> void:
	var thing: Clickable = _clickable(model, word, Vector3(2.4, 2.4, 4.0))
	thing.global_position = path[start]
	# It fades like a house when it hides him, and when it lets his car through.
	var parts: Array[MeshInstance3D] = []
	for part: Node in thing.find_children("*", "MeshInstance3D", true, false):
		parts.append(part)
	SeeThrough.watch(parts[0], parts.slice(1))
	_movers.append(
		{"node": thing, "path": path, "next": (start + 1) % path.size(), "speed": speed, "wait": 0.0}
	)


## An animal strolling between random spots within `radius` of `center`.
func add_wanderer(model: String, word: StringName, center: Vector3, radius: float) -> void:
	var thing: Clickable = _clickable(model, word, Vector3(1.6, 1.6, 1.6))
	thing.global_position = center
	_movers.append(
		{
			"node": thing,
			"center": center,
			"radius": radius,
			"speed": 1.1,
			"wait": randf_range(1, 4),
			"target": center
		}
	)


## The paint shop (four paint pots) and the hat stand, side by side from these spots.
func add_dress_up(paint_spot: Vector3, hat_spot: Vector3) -> void:
	var dress: DressUp = DressUp.new()
	add_child(dress)
	dress.build(town, paint_spot, hat_spot)


## Evening and night with warm lights at these spots (lamps, windows).
func add_day_night(lights: Array[Vector3]) -> void:
	var cycle: DayNight = DayNight.new()
	add_child(cycle)
	cycle.setup(town, lights)


## Butterflies fluttering over the flowers, one at each spot (orange, blue, pink).
func add_butterflies(spots: Array[Vector3]) -> void:
	var colours: Array[Color] = [Color(0.98, 0.55, 0.2), Color(0.35, 0.55, 0.95), Color(0.95, 0.4, 0.6)]
	for i: int in spots.size():
		var b: Butterfly = Butterfly.new()
		b.start(spots[i], colours[i % colours.size()])
		add_child(b)


func _clickable(model: String, word: StringName, pick: Vector3) -> Clickable:
	var entry: WordEntry = WordDB.get_word(word)
	var holder: Node3D = Node3D.new()
	# Models face -z, the way a mover's front points.
	var art: Node3D = ModelPainter.load_model(model)
	holder.add_child(art)
	var thing: Clickable = Clickable.new()
	thing.setup(word, entry.uk if entry != null else "", String(word), holder, pick)
	thing.has_face = true
	add_child(thing)
	Solids.attach(thing, model, true)
	return thing


func _process(delta: float) -> void:
	for m: Dictionary in _movers:
		if m.has("path"):
			_drive(m, delta)
		else:
			_wander(m, delta)


## Round the loop, through the corners in arcs like a real bus.
func _drive(m: Dictionary, delta: float) -> void:
	var node: Node3D = m["node"]
	var path: Array[Vector3] = m["path"]
	var to: Vector3 = path[m["next"]] - node.global_position
	to.y = 0.0
	if to.length() < CORNER:
		m["next"] = (int(m["next"]) + 1) % path.size()
		return
	var dir: Vector3 = to.normalized()
	var ahead: Vector3 = -node.global_basis.z
	if _lets_through(m, node, delta) or _gives_way(m, node, ahead, delta):
		return
	# It pulls up softly and sets off softly.
	var goal: float = 0.0 if _blocked(node, ahead) or _meets_car(node, ahead * 1.2) else float(m["speed"])
	var pace: float = move_toward(float(m.get("pace", 0.0)), goal, (5.0 if goal == 0.0 else 1.5) * delta)
	if _meets_car(node, ahead * 0.15):
		pace = 0.0
	m["pace"] = pace
	if m.has("set_off"):
		node.rotation.y = rotate_toward(node.rotation.y, atan2(-dir.x, -dir.z), pace / BEND * delta)
	else:
		# Already on its way when the town opens.
		m["set_off"] = true
		node.rotation.y = atan2(-dir.x, -dir.z)
	ahead = -node.global_basis.z
	node.global_position = _on_road(node.global_position + Vector3(ahead.x, 0, ahead.z) * pace * delta)
	_lean(node, ahead)
	var trail: Array = m.get_or_add("trail", [])
	if trail.is_empty() or (trail.back()[0] as Vector3).distance_to(node.global_position) > 1.0:
		trail.append([node.global_position, node.rotation.y, m["next"]])
		if trail.size() > TRAIL:
			trail.pop_front()


## The last way out of a stand-off in a narrow place, so he is never stuck: a vehicle beside which his car
## gets nowhere turns see-through, stands still and lets him drive through it.
func _lets_through(m: Dictionary, node: Node3D, delta: float) -> bool:
	var car: Car = town.car
	var off: float = Vector2(car.global_position.x, car.global_position.z).distance_to(
		Vector2(node.global_position.x, node.global_position.z)
	)
	if not m.get("ghost", false):
		if not car.driving or off > GHOST_NEAR or car.held_for() < STAND_OFF:
			return false
		_make_ghost(m, node, true)
		car.way_is_free()
		return true
	m["ghost_for"] = float(m["ghost_for"]) + delta
	var walks_here: bool = (
		town.hero.visible and town.hero.global_position.distance_to(node.global_position) < 5.0
	)
	if _meets_car(node, Vector3.ZERO) or (walks_here and not car.driving):
		return true
	if off > GHOST_NEAR or (float(m["ghost_for"]) > 4.0 and car.held_for() < 1.0):
		_make_ghost(m, node, false)
		return false
	return true


func _make_ghost(m: Dictionary, node: Node3D, on: bool) -> void:
	m["ghost"] = on
	m["ghost_for"] = 0.0
	m["pace"] = 0.0
	for body: Node in node.find_children("*", "StaticBody3D", false, false):
		(body as StaticBody3D).collision_layer = 0 if on else Blocks.LAYER_FRIEND
	for see: Node in node.find_children("*", "SeeThrough", true, false):
		(see as SeeThrough).ghost = on


## Nose to nose with his car it backs off along its own trail, until the car is past or the trail ends.
func _gives_way(m: Dictionary, node: Node3D, ahead: Vector3, delta: float) -> bool:
	var trail: Array = m.get("trail", [])
	var his: bool = (
		town.car.driving
		and (_in_front(node, ahead, town.car.global_position, 1.5) or _meets_car(node, ahead * 0.3))
	)
	m["patience"] = float(m.get("patience", 0.0)) + delta if his else 0.0
	m["hold"] = maxf(float(m.get("hold", 0.0)) - delta, 0.0)
	if float(m["patience"]) < PATIENCE or trail.is_empty():
		# It has just made room: it stands until he has had time to pass, or they would dance for ever.
		return float(m["hold"]) > 0.0 and town.car.driving
	if _blocked(node, -ahead):
		return true
	m["pace"] = 0.0
	m["hold"] = HOLD
	var mark: Array = trail.back()
	var to: Vector3 = (mark[0] as Vector3) - node.global_position
	to.y = 0.0
	# Nose against nose they still touch after a short step back: only that step frees them.
	if not _meets_car(node, Vector3.ZERO) and _meets_car(node, to.limit_length(0.15)):
		return true
	var step: float = BACK_SPEED * delta
	node.global_position = _on_road(node.global_position + to.limit_length(step))
	node.rotation.y = lerp_angle(node.rotation.y, float(mark[1]), minf(step / maxf(to.length(), step), 1.0))
	m["next"] = mark[2]
	if to.length() <= step:
		trail.pop_back()
	return true


## Its wheels stay on a street that climbs: it lies on the ground under its front and its back.
func _lean(node: Node3D, ahead: Vector3) -> void:
	var half: Vector3 = Vector3(ahead.x, 0, ahead.z).normalized() * AXLE
	var front: float = _on_road(node.global_position + half).y
	var back: float = _on_road(node.global_position - half).y
	node.rotation.x = atan2(front - back, AXLE * 2.0)
	node.global_position.y = maxf((front + back) / 2.0, node.global_position.y - 0.1)


## The road under a wheel: the ground, or the deck of a bridge.
func _on_road(at: Vector3) -> Vector3:
	var ground: Vector3 = _on_ground(at)
	if Land.field == null:
		return ground
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ground + Vector3(0, 2.0, 0), ground, Blocks.LAYER_WORLD
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] if not hit.is_empty() else ground


func _on_ground(at: Vector3) -> Vector3:
	return Land.place(Vector3(at.x, 0, at.z))


func _wander(m: Dictionary, delta: float) -> void:
	var node: Node3D = m["node"]
	var art: Node3D = (node as Clickable).visual.get_child(0)
	if m.get("hop_aside", 0.0) > 0.0:
		m["hop_aside"] = float(m["hop_aside"]) - delta
	elif _car_comes(node.global_position):
		_step_aside(m, town.car.global_position, town.car.velocity)
		ModelPainter.play(art, "Walk")
	elif _meets_him(node):
		m["met"] = float(m.get("met", 0.0)) + delta
		if float(m["met"]) < POLITE:
			_stand(m, art, delta)
			return
		m["met"] = 0.0
		_step_aside(m, town.hero.global_position, node.global_position - town.hero.global_position)
		ModelPainter.play(art, "Walk")
	else:
		m["met"] = 0.0
	if m["wait"] > 0.0:
		m["wait"] = float(m["wait"]) - delta
		_stand(m, art, delta)
		if m["wait"] <= 0.0:
			m["target"] = _next_spot(m)
			ModelPainter.play(art, "Walk")
		return
	var to: Vector3 = (m["target"] as Vector3) - node.global_position
	to.y = 0.0
	if to.length() < 0.3:
		m["wait"] = randf_range(2.0, 6.0)
		ModelPainter.play(art, "Idle")
		return
	var dir: Vector3 = to.normalized()
	# It turns first and walks as far as it looks the right way.
	node.rotation.y = lerp_angle(node.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-4.0 * delta))
	var straight: float = clampf((-node.global_basis.z).dot(dir), 0.0, 1.0)
	var hurry: float = 2.4 if m.get("hop_aside", 0.0) > 0.0 else 1.0
	var goal: float = float(m["speed"]) * hurry * straight * clampf(to.length(), 0.3, 1.0)
	m["pace"] = move_toward(float(m.get("pace", 0.0)), goal, 3.0 * hurry * delta)
	node.global_position = _on_ground(node.global_position + dir * float(m["pace"]) * delta)
	_swing_limbs(art, m, delta)


func _stand(m: Dictionary, art: Node3D, delta: float) -> void:
	m["pace"] = 0.0
	_swing_limbs(art, m, delta, true)


## He stands or comes right in front of it: it waits for him instead of walking into him.
func _meets_him(node: Node3D) -> bool:
	for who: Node3D in [town.hero, town.companion]:
		if who == null or not who.visible or (who == town.hero and town.car.driving):
			continue
		var to: Vector3 = who.global_position - node.global_position
		to.y = 0.0
		var facing: bool = to.normalized().dot(-node.global_basis.z) > 0.3
		# From behind too, when it stands in his way.
		if to.length() < MEET and (facing or (who == town.hero and town.hero.is_walking())):
			return true
	return false


## His car is coming this way.
func _car_comes(at: Vector3) -> bool:
	if not town.car.driving or town.car.velocity.length() < 1.0:
		return false
	var to: Vector3 = at - town.car.global_position
	to.y = 0.0
	return to.length() < 8.0 and to.normalized().dot(town.car.velocity.normalized()) > 0.8


## Out of the way of whoever comes from `from` along `way`, to the side it is nearer to.
func _step_aside(m: Dictionary, from: Vector3, way: Vector3) -> void:
	var node: Node3D = m["node"]
	var off: Vector3 = (
		Vector3(node.global_position.x - from.x, 0, node.global_position.z - from.z).normalized()
	)
	var line: Vector3 = Vector3(way.x, 0, way.z).normalized()
	# Out of the line he goes on, away from him, and where there is room: also straight back out of a gap.
	var best: Vector3 = Vector3.ZERO
	var most: float = -INF
	for i: int in 12:
		var to: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
		var good: float = 2.0 * _free_way(node, to * 3.0) - absf(to.dot(line)) * 0.5 + to.dot(off) * 0.6
		if good > most:
			most = good
			best = to
	m["hop_aside"] = 1.8
	m["wait"] = 0.0
	var free: float = _free_way(node, best * 3.0)
	# Wedged in beside a bush: home, where there was room.
	m["target"] = node.global_position + best * 3.0 * free if free > 0.1 else m["center"]


## A random place near its home that it can walk to straight, without going through anything.
func _next_spot(m: Dictionary) -> Vector3:
	var node: Node3D = m["node"]
	for i: int in 8:
		var a: float = randf() * TAU
		var far: float = randf_range(1.0, float(m["radius"]))
		var spot: Vector3 = (m["center"] as Vector3) + Vector3(cos(a), 0, sin(a)) * far
		if _free_way(node, (spot - node.global_position) * 1.15) > 0.99:
			return spot
	return node.global_position


func _free_way(node: Node3D, motion: Vector3) -> float:
	var to: Vector3 = node.global_position + motion
	motion.y = Land.height(Vector2(to.x, to.z)) - node.global_position.y
	var skip: Array[RID] = []
	for body: Node in node.find_children("*", "StaticBody3D", false, false):
		skip.append((body as StaticBody3D).get_rid())
	return Solids.free_way(
		get_world_3d(), node.global_position + Vector3(0, 0.6, 0), motion, 0.35, Blocks.SOLID, skip
	)


## True when the hero, his car or anybody else is just ahead: the vehicle waits (they always stop).
func _blocked(node: Node3D, dir: Vector3) -> bool:
	var others: Array[Node3D] = []
	if _in_lane(node, dir, town.hero, HIS_LANE):
		others.append(town.hero)
	if town.car.driving:  # Parked beside the street it is in nobody's way (see _meets_car).
		others.append(town.car)
	for m: Dictionary in _movers:
		if m["node"] != node and (m.has("path") or _in_lane(node, dir, m["node"], LANE)):
			others.append(m["node"])
	for other: Node3D in others:
		if other != null and other.visible and _in_front(node, dir, other.global_position):
			return true
	return false


## A villager or a hen on the pavement holds up nobody; only one in the lane itself does.
func _in_lane(node: Node3D, dir: Vector3, who: Node3D, half: float) -> bool:
	var to: Vector3 = who.global_position - node.global_position
	to.y = 0.0
	return to.slide(Vector3(dir.x, 0, dir.z).normalized()).length() < half


## Moved by `step` its body would push into his car: beside it in a narrow lane it must not squeeze past.
func _meets_car(node: Node3D, step: Vector3) -> bool:
	for body: Node in node.find_children("*", "StaticBody3D", false, false):
		for part: Node in body.get_children():
			var shape: CollisionShape3D = part as CollisionShape3D
			if shape == null:
				continue
			var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
			query.shape = shape.shape
			query.transform = shape.global_transform.translated(step)
			query.collision_mask = Blocks.LAYER_CAR
			if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				return true
	return false


func _in_front(node: Node3D, dir: Vector3, spot: Vector3, stretch: float = 1.0) -> bool:
	var to: Vector3 = spot - node.global_position
	to.y = 0.0
	return to.length() < STOP_DISTANCE * stretch and to.normalized().dot(dir) > 0.5


## People (our own models with LegL/LegR/ArmL/ArmR joints) swing their arms and legs as they walk.
func _swing_limbs(art: Node3D, m: Dictionary, delta: float, rest: bool = false) -> void:
	if art.has_meta(PeopleModel.GAIT):
		var at: Vector3 = (m["node"] as Node3D).global_position
		var pace: float = 0.0 if rest else float(m["pace"])
		PeopleModel.move(art, pace, Land.normal(Vector2(at.x, at.z)))
		return
	m["phase"] = float(m.get("phase", 0.0)) + delta * 7.0
	var swing: float = 0.0 if rest else sin(float(m["phase"])) * 0.5
	for joint: String in ["LegL", "ArmR"]:
		var n: Node3D = art.find_child(joint, true, false) as Node3D
		if n != null:
			n.rotation.x = swing
	for joint: String in ["LegR", "ArmL"]:
		var n: Node3D = art.find_child(joint, true, false) as Node3D
		if n != null:
			n.rotation.x = -swing
