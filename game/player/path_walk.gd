class_name PathWalk
extends RefCounted
## A planned way over a navigation map, followed corner by corner on the ground plane (x, z).

## This near a corner the next one counts (metres).
const REACH: float = 0.35

var reach: float = REACH
var _points: PackedVector3Array = PackedVector3Array()
var _next: int = 0


## Plans from `from` to `to`, or as near to it as one can get. No map yet: straight there.
func plan(map: RID, from: Vector3, to: Vector3) -> void:
	_points = PackedVector3Array()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
		_points = NavigationServer3D.map_get_path(map, from, to, true)
	if _points.is_empty():
		_points = PackedVector3Array([to])
	_next = 0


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
	var goal: Vector3 = end()
	var best: PackedVector3Array = PackedVector3Array()
	var shortest: float = INF
	for step: float in steps:
		for i: int in 12:
			var spot: Vector3 = from + Vector3(step, 0, 0).rotated(Vector3.UP, TAU * i / 12.0)
			var there: Vector3 = NavigationServer3D.map_get_closest_point(map, spot)
			if _flat(there - spot).length() > 0.3 or not is_open(world, from, there, size, skip):
				continue
			# Straight there on foot too, not over the river.
			if _length(NavigationServer3D.map_get_path(map, from, there, true)) > step + 1.0:
				continue
			var on: PackedVector3Array = NavigationServer3D.map_get_path(map, there, goal, true)
			if on.size() < 2:
				continue
			var far: float = step + _length(on)
			var leg: Vector3 = _flat(on[1] - there).limit_length(step + 1.0)
			if far < shortest and is_open(world, there, there + leg, size, skip):
				shortest = far
				best = on
	if best.is_empty():
		return false
	_points = best
	_next = 0
	return true


static func _length(points: PackedVector3Array) -> float:
	var sum: float = 0.0
	for i: int in points.size() - 1:
		sum += _flat(points[i + 1] - points[i]).length()
	return sum


## Nothing stands on the straight way from `a` to `b` for somebody this wide (`size`: half the width).
static func is_open(world: World3D, a: Vector3, b: Vector3, size: float, skip: Array[RID]) -> bool:
	var from: Vector3 = Land.place(Vector3(a.x, size + 0.4, a.z))
	var to: Vector3 = Land.place(Vector3(b.x, size + 0.4, b.z))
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


## The corner it heads for.
func corner() -> Vector3:
	return _points[_next] if _next < _points.size() else end()


func end() -> Vector3:
	return _points[_points.size() - 1] if not _points.is_empty() else Vector3.ZERO


func _passed(from: Vector3) -> bool:
	var corner: Vector3 = _points[_next]
	var off: Vector3 = _flat(from - corner)
	return off.length() < reach or (off.length() < 1.0 and off.dot(_flat(_points[_next + 1] - corner)) > 0.0)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
