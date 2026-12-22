class_name PathWalk
extends RefCounted
## A planned way over a navigation map, followed corner by corner on the ground plane (x, z).

## This near a corner the next one counts (metres).
const REACH: float = 0.35

var reach: float = REACH
var _points: PackedVector3Array = PackedVector3Array()
var _next: int = 0
## Planned from beside the map (against a wall, off a ramp): the first corners lead back round its end.
var _from_beside: bool = false


## Plans from `from` to `to`, or as near to it as one can get. No map yet: straight there.
func plan(map: RID, from: Vector3, to: Vector3) -> void:
	_points = PackedVector3Array()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
		_points = NavigationServer3D.map_get_path(map, from, to, true)
	if _points.is_empty():
		_points = PackedVector3Array([to])
	_next = 0
	_from_beside = _flat(_points[0] - from).length() > 0.2


func clear() -> void:
	_points = PackedVector3Array()
	_next = 0


## Which way to go now (flat, length 1); zero when there is nowhere to go.
func way(from: Vector3) -> Vector3:
	while _next < _points.size() - 1 and _passed(from):
		_next += 1
	if _next >= _points.size():
		return Vector3.ZERO
	return _flat(_points[_next] - from).normalized()


## Metres still to go.
func left(from: Vector3) -> float:
	if _next >= _points.size():
		return 0.0
	var sum: float = _flat(_points[_next] - from).length()
	for i: int in range(_next, _points.size() - 1):
		sum += _flat(_points[i + 1] - _points[i]).length()
	return sum


## Somebody who is on no map (his parked car, the bus) shuts the way: goes round by the best free place
## near here from which the way on is open. `size`: half the width of who goes. False when there is none.
func detour(
	world: World3D, map: RID, from: Vector3, size: float, steps: Array[float], skip: Array[RID]
) -> bool:
	if _points.is_empty():
		return false
	var look: float = steps[-1] + 1.0
	var best: PackedVector3Array = PackedVector3Array()
	var shortest: float = INF
	for there: Vector3 in _spots(world, map, from, size, steps, skip):
		var on: PackedVector3Array = _onward(world, map, there, end(), size, look, skip)
		var far: float = _flat(there - from).length() + _length(on)
		if not on.is_empty() and far < shortest:
			shortest = far
			best = on
	if best.is_empty():
		return false
	_points = best
	_next = 0
	return true


## On foot round the vehicle that stands beside him, by its corners. False when none does or it is shut in.
func round_vehicle(world: World3D, map: RID, from: Vector3, size: float, skip: Array[RID]) -> bool:
	if _points.is_empty():
		return false
	var best: PackedVector3Array = _by_corners(world, map, from, end(), size, 6.5, skip)
	if best.is_empty():
		return false
	_points = best
	_next = 0
	return true


## Round the bus, the taxi or his car: past one, two or three corners of its box, either way about.
static func _by_corners(
	world: World3D, map: RID, from: Vector3, goal: Vector3, size: float, look: float, skip: Array[RID]
) -> PackedVector3Array:
	var best: PackedVector3Array = PackedVector3Array()
	var shortest: float = INF
	var ring: Array[Vector3] = _corners_beside(world, from, size, skip)
	for start: int in ring.size():
		var first: Vector3 = _spot(world, map, from, ring[start], size, skip)
		if first == Vector3.INF:
			continue
		for turn: int in [1, 3]:
			var walked: PackedVector3Array = PackedVector3Array([first])
			for n: int in 3:
				var at: Vector3 = walked[-1]
				var on: PackedVector3Array = _onward(world, map, at, goal, size, look, skip)
				if not on.is_empty():
					var way: PackedVector3Array = walked + on.slice(1)
					var far: float = _flat(first - from).length() + _length(way)
					if far < shortest:
						shortest = far
						best = way
					break
				var next: Vector3 = _spot(world, map, at, ring[(start + turn * (n + 1)) % 4], size, skip)
				if next == Vector3.INF:
					break
				walked.append(next)
	return best


## The four corners, with room to pass, of the vehicle that stands beside `from`; empty when none does.
static func _corners_beside(world: World3D, from: Vector3, size: float, skip: Array[RID]) -> Array[Vector3]:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = size + 1.0
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = from + Vector3(0, 0.8, 0)
	query.collision_mask = Blocks.LAYER_FRIEND | Blocks.LAYER_CAR
	query.exclude = skip
	var out: Array[Vector3] = []
	var widest: float = 1.0
	for hit: Dictionary in world.direct_space_state.intersect_shape(query, 4):
		var body: CollisionObject3D = hit["collider"]
		var shape: CollisionShape3D = body.shape_owner_get_owner(body.shape_find_owner(hit["shape"]))
		var box: AABB = shape.shape.get_debug_mesh().get_aabb()
		if box.size.z <= widest:
			continue
		widest = box.size.z
		out.clear()
		var half: Vector3 = box.size / 2.0 + Vector3.ONE * (size + 0.2)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var at: Vector3 = box.get_center() + Vector3(half.x * corner.x, 0, half.z * corner.y)
			out.append(Land.place(_flat(shape.global_transform * at)))
	return out


## The free places round `from` that one can go to straight.
static func _spots(
	world: World3D, map: RID, from: Vector3, size: float, steps: Array[float], skip: Array[RID]
) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for step: float in steps:
		for i: int in 12:
			var there: Vector3 = _spot(world, map, from, from + _aside(step, i), size, skip)
			if there != Vector3.INF:
				out.append(there)
	return out


static func _aside(step: float, i: int) -> Vector3:
	return Vector3(step, 0, 0).rotated(Vector3.UP, TAU * i / 12.0)


## `spot` on the map when one can go there straight from `from`; INF when not.
static func _spot(
	world: World3D, map: RID, from: Vector3, spot: Vector3, size: float, skip: Array[RID]
) -> Vector3:
	var there: Vector3 = NavigationServer3D.map_get_closest_point(map, spot)
	if _flat(there - spot).length() > 0.3 or not is_open(world, from, there, size, skip):
		return Vector3.INF
	# Straight there on foot too, not over the river.
	var step: float = _flat(spot - from).length()
	if step < 2.5 and _flat(NavigationServer3D.map_get_closest_point(map, from) - from).length() > 0.2:
		return there  # Pressed against a thin wall the map would start him on its other side.
	var walk: float = _length(NavigationServer3D.map_get_path(map, from, there, true))
	return there if walk <= step + 1.0 else Vector3.INF


## The way from `there` to the goal; empty when its first `look` metres are shut.
static func _onward(
	world: World3D, map: RID, there: Vector3, goal: Vector3, size: float, look: float, skip: Array[RID]
) -> PackedVector3Array:
	var on: PackedVector3Array = NavigationServer3D.map_get_path(map, there, goal, true)
	if on.size() < 2:
		return PackedVector3Array()
	# On hills the way comes in many short pieces: all of them, up to `look`.
	var left: float = look
	for i: int in on.size() - 1:
		if _flat(goal - on[i]).length() < 1.5:
			break  # Somebody stands at the goal itself: up to them is near enough.
		var piece: float = maxf(_flat(on[i + 1] - on[i]).length(), 0.01)
		var part: float = minf(piece, minf(left, _flat(goal - on[i]).length() - 1.4))
		var next: Vector3 = on[i].lerp(on[i + 1], part / piece)
		# (A sweep that starts inside something doesn't notice it.)
		if not (Solids.is_free(world, on[i], size, skip) and is_open(world, on[i], next, size, skip)):
			return PackedVector3Array()
		left -= part
		if left < 0.1:
			break
	return on


static func _length(points: PackedVector3Array) -> float:
	var sum: float = 0.0
	for i: int in points.size() - 1:
		sum += _flat(points[i + 1] - points[i]).length()
	return sum


## Nothing stands on the straight way from `a` to `b` for somebody this wide (`size`: half the width).
static func is_open(world: World3D, a: Vector3, b: Vector3, size: float, skip: Array[RID]) -> bool:
	var from: Vector3 = Solids.feet(a) + Vector3(0, size + 0.4, 0)
	var to: Vector3 = Solids.feet(b) + Vector3(0, size + 0.4, 0)
	return Solids.free_way(world, from, to - from, size, Blocks.SOLID & ~Blocks.LAYER_BALL, skip) > 0.98


## The corners after `from`, as steps no longer than two metres (the ground between them is not flat),
## the last one at `home`.
func corners(from: Vector3, home: Vector3) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	var at: Vector3 = from
	for corner: Vector3 in _points + PackedVector3Array([home]):
		var parts: int = maxi(1, ceili(_flat(corner - at).length() / 2.0))
		for i: int in parts:
			out.append(at.lerp(corner, float(i + 1) / parts))
		at = corner
	return out


func end() -> Vector3:
	return _points[_points.size() - 1] if not _points.is_empty() else Vector3.ZERO


func _passed(from: Vector3) -> bool:
	var corner: Vector3 = _points[_next]
	var off: Vector3 = _flat(from - corner)
	if _from_beside and _next < 2:
		return off.length() < reach
	return off.length() < reach or (off.length() < 1.0 and off.dot(_flat(_points[_next + 1] - corner)) > 0.0)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
