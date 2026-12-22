class_name LandPath
extends RefCounted
## A road, a footpath or a river laid over the land: a smooth curve through hand-placed points, resampled
## every STEP metres, with a width and a level at every sample. LandField cuts it into the ground.

const STEP: float = 1.0

## Samples along the middle; y is the level (road surface or water).
var points: PackedVector3Array = PackedVector3Array()
## Half the width at each sample.
var half: PackedFloat32Array = PackedFloat32Array()
## How hard it bends at each sample (1/m), positive when it turns left (seen from above).
var bend: PackedFloat32Array = PackedFloat32Array()
var closed: bool = false
## Carts drive here: ruts and a grassy strip. False: trodden by feet.
var cart: bool = true


## Lays a smooth line through `through` (x, z). `width` is half the width, wandering by `wander` metres.
static func lay(
	through: PackedVector2Array, width: float, wander: float = 0.0, loop: bool = false, wheels: bool = true
) -> LandPath:
	var path: LandPath = LandPath.new()
	path.closed = loop
	path.cart = wheels
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 0.25
	var n: int = through.size()
	for i: int in n + (1 if loop else 0):
		var here: Vector2 = through[i % n]
		var before: Vector2 = through[posmod(i - 1, n)] if loop else through[maxi(i - 1, 0)]
		var after: Vector2 = through[(i + 1) % n] if loop else through[mini(i + 1, n - 1)]
		# Catmull-Rom handles, no longer than a third of the way to the neighbour: no loops, no overshoot.
		var along: Vector2 = (after - before).normalized()
		var back: Vector2 = -along * here.distance_to(before) / 3.0
		var ahead: Vector2 = along * here.distance_to(after) / 3.0
		curve.add_point(_flat(here), _flat(back), _flat(ahead))
	var length: float = curve.get_baked_length()
	var count: int = maxi(int(length / STEP), 2)
	for i: int in count + (0 if loop else 1):
		var at: float = length * i / count
		path.points.append(curve.sample_baked(at, true))
		path.half.append(width + wander * (0.6 * sin(at * 0.21 + 1.0) + 0.4 * sin(at * 0.53)))
	path._measure_bends()
	return path


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func size() -> int:
	return points.size()


func flat(i: int) -> Vector2:
	return Vector2(points[i].x, points[i].z)


## The next sample's index: round the corner on a closed path, the last one again on an open one.
func next(i: int) -> int:
	return (i + 1) % size() if closed else mini(i + 1, size() - 1)


func previous(i: int) -> int:
	return posmod(i - 1, size()) if closed else maxi(i - 1, 0)


## Which way it runs at sample i.
func along(i: int) -> Vector2:
	return (flat(next(i)) - flat(previous(i))).normalized()


## The sample nearest to p.
func nearest(p: Vector2) -> int:
	var best: int = 0
	var close: float = INF
	for i: int in size():
		var away: float = p.distance_squared_to(flat(i))
		if away < close:
			close = away
			best = i
	return best


func _measure_bends() -> void:
	bend.resize(size())
	for i: int in size():
		var a: Vector2 = flat(i) - flat(previous(i))
		var b: Vector2 = flat(next(i)) - flat(i)
		bend[i] = 0.0 if a.is_zero_approx() or b.is_zero_approx() else -a.angle_to(b) / STEP
	for turn: int in 6:
		var soft: PackedFloat32Array = bend.duplicate()
		for i: int in size():
			soft[i] = (bend[previous(i)] + bend[i] + bend[next(i)]) / 3.0
		bend = soft


## Gives a road its levels: it follows the land (`ground`: Callable(Vector2) -> float), but smooth and
## never steeper than `steepest` (rise over run). `fixed` holds the samples that must keep a level
## (bridge ends, a junction).
func level_road(ground: Callable, steepest: float, fixed: Dictionary[int, float] = {}) -> void:
	var n: int = size()
	var wish: PackedFloat32Array = PackedFloat32Array()
	for i: int in n:
		wish.append(float(ground.call(flat(i))))
	var level: PackedFloat32Array = wish.duplicate()
	for turn: int in 160:
		for i: int in n:
			if fixed.has(i):
				level[i] = fixed[i]
				continue
			var middle: float = (level[previous(i)] + level[next(i)]) / 2.0
			level[i] = lerpf(level[i], middle, 0.8) * 0.97 + wish[i] * 0.03
	# Too steep somewhere: the high side comes down and the low side comes up, until it fits.
	for turn: int in 400:
		var worst: float = 0.0
		for i: int in n:
			var j: int = next(i)
			if i == j:
				continue
			var allowed: float = steepest * maxf(flat(i).distance_to(flat(j)), 0.01)
			var over: float = absf(level[j] - level[i]) - allowed
			if over <= 0.0:
				continue
			worst = maxf(worst, over)
			var push: float = over * signf(level[j] - level[i])
			var held_i: bool = fixed.has(i)
			var held_j: bool = fixed.has(j)
			if not held_i:
				level[i] += push * (1.0 if held_j else 0.5)
			if not held_j:
				level[j] -= push * (1.0 if held_i else 0.5)
		if worst < 0.002:
			break
	for i: int in n:
		points[i].y = level[i]


## Gives a river its water levels: falling evenly from `high` to `low`.
func level_water(high: float, low: float) -> void:
	for i: int in size():
		points[i].y = lerpf(high, low, float(i) / (size() - 1))


## The steepest it gets, in degrees.
func steepest_deg() -> float:
	var most: float = 0.0
	for i: int in size():
		var run: float = flat(i).distance_to(flat(next(i)))
		if run > 0.01:
			most = maxf(most, absf(points[next(i)].y - points[i].y) / run)
	return rad_to_deg(atan(most))


## Points along it every `every` samples, on their level (a vehicle's way round, a fence).
func stops(every: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i: int in range(0, size(), every):
		out.append(points[i])
	return out
