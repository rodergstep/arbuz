class_name CarWheels
extends Node3D
## The four wheels, cut out of the car's one-piece mesh so that they roll as far as it drives and the
## front ones turn into the bend.

const RADIUS: float = 0.345
const TRACK: float = 0.735
## Where the axles are (front, back; the car faces -z).
const AXLES: Array[float] = [-1.05, 1.02]
const HALF_WIDTH: float = 0.13
const MAX_STEER: float = 0.42

var _wheels: Array[MeshInstance3D] = []
var _steer: float = 0.0


## Takes the wheels off `shell` and returns them on their own axles; null when this model has none there.
static func take_from(shell: MeshInstance3D) -> CarWheels:
	var whole: ArrayMesh = shell.mesh as ArrayMesh
	if whole == null:
		return null
	var rest: ArrayMesh = ArrayMesh.new()
	var round_ones: Array[ArrayMesh] = [ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new(), ArrayMesh.new()]
	for surface: int in whole.get_surface_count():
		var arrays: Array = whole.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var own: PackedInt32Array = PackedInt32Array()
		own.resize(points.size())
		for i: int in points.size():
			own[i] = _wheel_at(points[i])
		var shares: Array[PackedInt32Array] = [[], [], [], [], []]
		for i: int in range(0, order.size(), 3):
			var k: int = own[order[i]]
			if own[order[i + 1]] != k or own[order[i + 2]] != k:
				k = 4
			for corner: int in 3:
				shares[k].append(order[i + corner])
		for k: int in 5:
			if not shares[k].is_empty():
				var mesh: ArrayMesh = rest if k == 4 else round_ones[k]
				_add(mesh, arrays, shares[k], Vector3.ZERO if k == 4 else _hub(k))
				mesh.surface_set_material(mesh.get_surface_count() - 1, whole.surface_get_material(surface))
	if round_ones.any(func(m: ArrayMesh) -> bool: return m.get_surface_count() == 0):
		return null
	shell.mesh = rest
	var out: CarWheels = CarWheels.new()
	for k: int in 4:
		var wheel: MeshInstance3D = MeshInstance3D.new()
		wheel.mesh = round_ones[k]
		wheel.position = _hub(k)
		wheel.rotation_order = EULER_ORDER_YXZ
		out.add_child(wheel)
		out._wheels.append(wheel)
	return out


## `speed` in m/s, `yaw_rate` in radians a second (positive: to the left).
func roll(speed: float, yaw_rate: float, delta: float) -> void:
	var bend: float = atan2((AXLES[1] - AXLES[0]) * yaw_rate, maxf(absf(speed), 1.0)) * signf(speed)
	_steer = lerpf(_steer, clampf(bend, -MAX_STEER, MAX_STEER), 1.0 - exp(-10.0 * delta))
	for k: int in _wheels.size():
		_wheels[k].rotation.x = wrapf(_wheels[k].rotation.x - speed / RADIUS * delta, -PI, PI)
		_wheels[k].rotation.y = _steer if k < 2 else 0.0


## Front left, front right, back left, back right.
static func _hub(k: int) -> Vector3:
	return Vector3(TRACK * (1.0 if k % 2 == 1 else -1.0), RADIUS, AXLES[k >> 1])


static func _wheel_at(p: Vector3) -> int:
	for k: int in 4:
		var off: Vector3 = p - _hub(k)
		if absf(off.x) < HALF_WIDTH and Vector2(off.y, off.z).length() < RADIUS + 0.004:
			return k
	return 4


## The triangles in `order` as a surface of their own, moved so that `hub` is the middle.
static func _add(mesh: ArrayMesh, arrays: Array, order: PackedInt32Array, hub: Vector3) -> void:
	var places: Dictionary[int, int] = {}
	var from: PackedInt32Array = PackedInt32Array()
	var index: PackedInt32Array = PackedInt32Array()
	for i: int in order:
		if not places.has(i):
			places[i] = from.size()
			from.append(i)
		index.append(places[i])
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var tangents: PackedFloat32Array = PackedFloat32Array()
	var colours: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	for i: int in from:
		points.append(arrays[Mesh.ARRAY_VERTEX][i] - hub)
		normals.append(arrays[Mesh.ARRAY_NORMAL][i])
		if arrays[Mesh.ARRAY_TANGENT] != null:
			for t: int in 4:
				tangents.append(arrays[Mesh.ARRAY_TANGENT][i * 4 + t])
		if arrays[Mesh.ARRAY_COLOR] != null:
			colours.append(arrays[Mesh.ARRAY_COLOR][i])
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			uvs.append(arrays[Mesh.ARRAY_TEX_UV][i])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	if not tangents.is_empty():
		out[Mesh.ARRAY_TANGENT] = tangents
	if not colours.is_empty():
		out[Mesh.ARRAY_COLOR] = colours
	if not uvs.is_empty():
		out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
