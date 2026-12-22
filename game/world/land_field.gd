class_name LandField
extends RefCounted
## One grid of heights for a town, CELL metres apart (docs/adr/0006). The town computes it once: broad
## hills, then house plots, roads and the river cut in. Everything reads the same grid: the ground you
## see, the ground you walk on, Land.height and the plants. The grid also remembers how far each spot is
## from a road and from water, baked into one texture for the ground shader.

const SETTLE_PASSES: int = 30
const CELL: float = 0.5
const CHUNK_CELLS: int = 30
## Farther from a road or a river than this is all the same.
const FAR: float = 30.0

## The square runs from -reach to +reach.
var reach: float
## Grid points on one side.
var side: int
var heights: PackedFloat32Array = PackedFloat32Array()
## Metres outside the nearest road's edge (negative on it), and from its middle line.
var road_edge: PackedFloat32Array = PackedFloat32Array()
var road_middle: PackedFloat32Array = PackedFloat32Array()
## Metres outside the water's edge (negative in the river).
var shore: PackedFloat32Array = PackedFloat32Array()
## Worn by feet: yards, doorsteps (0 to 1); below 0 the shady floor of a wood (down to -1).
var worn: PackedFloat32Array = PackedFloat32Array()

var _road_level: PackedFloat32Array = PackedFloat32Array()


func _init(half_side: float) -> void:
	reach = half_side
	side = int(half_side * 2.0 / CELL) + 1
	var count: int = side * side
	heights.resize(count)
	worn.resize(count)
	_road_level.resize(count)
	road_edge.resize(count)
	road_middle.resize(count)
	shore.resize(count)
	road_edge.fill(FAR)
	road_middle.fill(FAR)
	shore.fill(FAR)


func spot(i: int, j: int) -> Vector2:
	return Vector2(i * CELL - reach, j * CELL - reach)


## Fills the grid from Callable(Vector2) -> float.
func raise(ground: Callable) -> void:
	for j: int in side:
		for i: int in side:
			heights[j * side + i] = ground.call(Vector2(i * CELL - reach, j * CELL - reach))


## The height at p, on the very triangles that are drawn and walked on.
func height(p: Vector2) -> float:
	return _read(heights, p)


func _read(grid: PackedFloat32Array, p: Vector2) -> float:
	var x: float = clampf((p.x + reach) / CELL, 0.0, side - 1.001)
	var z: float = clampf((p.y + reach) / CELL, 0.0, side - 1.001)
	var i: int = int(x)
	var j: int = int(z)
	var u: float = x - i
	var v: float = z - j
	var at: int = j * side + i
	if u + v <= 1.0:
		return grid[at] + u * (grid[at + 1] - grid[at]) + v * (grid[at + side] - grid[at])
	var far: float = grid[at + side + 1]
	return far + (1.0 - u) * (grid[at + side] - far) + (1.0 - v) * (grid[at + 1] - far)


func normal(p: Vector2) -> Vector3:
	var x: float = height(p - Vector2(CELL, 0)) - height(p + Vector2(CELL, 0))
	var z: float = height(p - Vector2(0, CELL)) - height(p + Vector2(0, CELL))
	return Vector3(x, CELL * 2.0, z).normalized()


func edge_of_road(p: Vector2) -> float:
	return _read(road_edge, p)


func middle_of_road(p: Vector2) -> float:
	return _read(road_middle, p)


func from_water(p: Vector2) -> float:
	return _read(shore, p)


func wear(p: Vector2) -> float:
	return _read(worn, p)


## Calls each(index, spot) for every grid point within `radius` of p.
func _near(p: Vector2, radius: float, each: Callable) -> void:
	var from: Vector2i = Vector2i(((p - Vector2.ONE * (radius - reach)) / CELL).ceil())
	var to: Vector2i = Vector2i(((p + Vector2.ONE * (radius + reach)) / CELL).floor())
	for j: int in range(maxi(from.y, 0), mini(to.y, side - 1) + 1):
		for i: int in range(maxi(from.x, 0), mini(to.x, side - 1) + 1):
			each.call(j * side + i, Vector2(i * CELL - reach, j * CELL - reach))


## A level terrace for a house: flat within `half` (x, z, turned by yaw degrees), then a soft bank. The
## bank is wider where more earth is moved, so it stays a grassy slope.
func level_plot(at: Vector2, half: Vector2, yaw: float, level: float, bank: float = 2.4) -> void:
	var turn: float = deg_to_rad(yaw)
	_near(
		at,
		half.length() + bank * 2.6,
		func(k: int, p: Vector2) -> void:
			var q: Vector2 = (p - at).rotated(turn).abs() - half
			var out: float = Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
			var soft: float = bank + absf(heights[k] - level) * 1.4
			heights[k] = lerpf(level, heights[k], smoothstep(0.0, minf(soft, bank * 2.6), out))
	)


## Feet have worn the grass off here.
func tread(at: Vector2, radius: float, amount: float = 1.0) -> void:
	_near(
		at,
		radius,
		func(k: int, p: Vector2) -> void:
			worn[k] = maxf(worn[k], amount * (1.0 - smoothstep(radius * 0.35, radius, p.distance_to(at))))
	)


## Under a tree: thin grass and fallen leaves.
func shade(at: Vector2, radius: float) -> void:
	_near(
		at,
		radius,
		func(k: int, p: Vector2) -> void:
			if worn[k] <= 0.0:
				worn[k] = minf(worn[k], smoothstep(radius * 0.25, radius, p.distance_to(at)) - 1.0)
	)


## Notes where a road runs. After all of them, cut_roads() shapes the ground.
func trace_road(path: LandPath, shoulder: float = 7.0) -> void:
	for i: int in path.size():
		var j: int = path.next(i)
		if i == j:
			continue
		var a: Vector3 = path.points[i]
		var b: Vector3 = path.points[j]
		var from: Vector2 = Vector2(a.x, a.z)
		var way: Vector2 = Vector2(b.x, b.z) - from
		var long: float = maxf(way.length_squared(), 0.0001)
		var half_a: float = path.half[i]
		var half_b: float = path.half[j]
		var radius: float = maxf(half_a, half_b) + shoulder
		var lo: Vector2i = Vector2i(((from - Vector2.ONE * (radius - reach)) / CELL).ceil())
		var hi: Vector2i = Vector2i(((from + Vector2.ONE * (radius + reach)) / CELL).floor())
		for v: int in range(maxi(lo.y, 0), mini(hi.y, side - 1) + 1):
			for u: int in range(maxi(lo.x, 0), mini(hi.x, side - 1) + 1):
				var to: Vector2 = Vector2(u * CELL - reach, v * CELL - reach) - from
				var t: float = clampf(to.dot(way) / long, 0.0, 1.0)
				var middle: float = (to - way * t).length()
				var edge: float = middle - lerpf(half_a, half_b, t)
				var k: int = v * side + u
				if edge < road_edge[k]:
					road_edge[k] = edge
					# A footpath has no ruts: it is told apart by a middle line that never comes near.
					road_middle[k] = middle if path.cart else middle + 10.0
					_road_level[k] = lerpf(a.y, b.y, t)


## Shapes the ground to the traced roads: level across, with soft cut and fill beside them.
func cut_roads(shoulder: float = 7.0) -> void:
	for k: int in heights.size():
		var edge: float = road_edge[k]
		if edge >= shoulder:
			continue
		var move: float = absf(heights[k] - _road_level[k])
		# Cut banks stand steep, filled ones slide out flat.
		var soft: float = clampf(1.0 + move * (1.9 if heights[k] > _road_level[k] else 2.4), 1.2, shoulder)
		# The bed lies a little lower than its verges: years of wheels.
		var bed: float = _road_level[k] - 0.05
		heights[k] = lerpf(bed, heights[k], smoothstep(0.0, soft, edge))


## Loose earth beside a road settles: nothing within `verge` metres of its edge stays steeper than
## `steepest` (rise over run), so a wheel off the road climbs a bank instead of hitting a step.
func settle_verges(steepest: float, verge: float, water: float) -> void:
	var loose: PackedInt32Array = PackedInt32Array()
	for k: int in heights.size():
		var inside: bool = k % side < side - 1 and k < heights.size() - side
		if inside and road_edge[k] < verge and shore[k] > water:
			loose.append(k)
	var most: float = steepest * CELL
	for i: int in SETTLE_PASSES:
		for k: int in loose:
			for other: int in [k + 1, k + side]:
				var step: float = heights[other] - heights[k]
				if absf(step) > most:
					var slide: float = (absf(step) - most) * 0.5 * signf(step)
					heights[k] += slide
					heights[other] -= slide


## Cuts a river. Outer banks of a bend are steep and eroded, inner ones a shallow gravel beach; `depth`
## is how far down the bed lies. Near `crossings` (x, z) the banks are held up for a bridge.
func cut_river(river: LandPath, depth: float, crossings: PackedVector2Array) -> void:
	var valley: float = 15.0
	var level: PackedFloat32Array = PackedFloat32Array()
	var steep: PackedFloat32Array = PackedFloat32Array()
	level.resize(heights.size())
	steep.resize(heights.size())
	for i: int in range(0, river.size() - 1):
		var a: Vector3 = river.points[i]
		var b: Vector3 = river.points[i + 1]
		var from: Vector2 = Vector2(a.x, a.z)
		var way: Vector2 = Vector2(b.x, b.z) - from
		var long: float = maxf(way.length_squared(), 0.0001)
		var radius: float = river.half[i] + valley
		var lo: Vector2i = Vector2i(((from - Vector2.ONE * (radius - reach)) / CELL).ceil())
		var hi: Vector2i = Vector2i(((from + Vector2.ONE * (radius + reach)) / CELL).floor())
		for v: int in range(maxi(lo.y, 0), mini(hi.y, side - 1) + 1):
			for u: int in range(maxi(lo.x, 0), mini(hi.x, side - 1) + 1):
				var to: Vector2 = Vector2(u * CELL - reach, v * CELL - reach) - from
				var t: float = clampf(to.dot(way) / long, 0.0, 1.0)
				var out: float = (to - way * t).length() - lerpf(river.half[i], river.half[i + 1], t)
				var k: int = v * side + u
				if out < shore[k]:
					shore[k] = out
					level[k] = lerpf(a.y, b.y, t)
					# On the outside of the bend the water bites into the bank.
					var right: float = signf(way.x * to.y - way.y * to.x)
					steep[k] = smoothstep(-0.045, 0.045, river.bend[i] * right)
	for k: int in heights.size():
		if shore[k] >= valley:
			continue
		var p: Vector2 = spot(k % side, k / side)
		var held: float = 0.0
		for c: Vector2 in crossings:
			held = maxf(held, 1.0 - smoothstep(4.5, 8.0, p.distance_to(c)))
		heights[k] = lerpf(
			_bank(shore[k], heights[k], level[k], depth, steep[k]),
			heights[k] if shore[k] > 0.6 else _abutment(shore[k], heights[k], level[k], depth),
			held
		)


## The bed and the banks: `out` metres outside the water's edge.
func _bank(out: float, land: float, water: float, depth: float, steep: float) -> float:
	if out < 0.0:
		# A beach goes on under the water; under a steep bank it is deep at once.
		return water - depth * smoothstep(0.0, lerpf(2.6, 0.9, steep), -out) - 0.02
	var beach: float = water + 0.10 * minf(out, 3.0) + 0.028 * out * out
	var cliff: float = water + 1.5 * smoothstep(0.0, 1.0, out) + 0.18 * out + 0.03 * out * out
	var rise: float = lerpf(beach, cliff, steep)
	# Never lower than the water, or the meadow would lie under it.
	return maxf(minf(land, rise), water + 0.10 * minf(out, 3.0))


func _abutment(out: float, land: float, water: float, depth: float) -> float:
	return lerpf(water - depth, land, smoothstep(-0.65, 0.6, out))


## Rubs off the seams between the cuts, everywhere but on roads and in the water.
func soften(turns: int = 1) -> void:
	for turn: int in turns:
		var old: PackedFloat32Array = heights.duplicate()
		for j: int in range(1, side - 1):
			for i: int in range(1, side - 1):
				var k: int = j * side + i
				if road_edge[k] < 0.0 or shore[k] < 1.0:
					continue
				var around: float = old[k - 1] + old[k + 1] + old[k - side] + old[k + side]
				heights[k] = old[k] * 0.5 + around * 0.125


## Makes the rim lie exactly on a coarser grid outside (`far`: Callable(Vector2) -> float, every `cell`
## metres), so the far land joins on without a seam.
func join(far: Callable, cell: float, over: float = 7.0) -> void:
	var known: Dictionary[Vector2i, float] = {}
	var read: Callable = func(at: Vector2i) -> float:
		if not known.has(at):
			known[at] = far.call(Vector2(at) * cell)
		return known[at]
	for k: int in heights.size():
		var p: Vector2 = spot(k % side, k / side)
		var rim: float = maxf(absf(p.x), absf(p.y))
		if rim < reach - over:
			continue
		var q: Vector2 = p / cell
		var base: Vector2i = Vector2i(q.floor())
		var f: Vector2 = q - Vector2(base)
		var top: float = lerpf(read.call(base), read.call(base + Vector2i(1, 0)), f.x)
		var low: float = lerpf(read.call(base + Vector2i(0, 1)), read.call(base + Vector2i(1, 1)), f.x)
		heights[k] = lerpf(heights[k], lerpf(top, low, f.y), smoothstep(reach - over, reach, rim))


## The ground you see, in chunks so that what is behind the camera costs nothing.
func mesh(material: Material) -> Node3D:
	var root: Node3D = Node3D.new()
	var facing: PackedVector3Array = _facings()
	for cj: int in range(0, side - 1, CHUNK_CELLS):
		for ci: int in range(0, side - 1, CHUNK_CELLS):
			var wide: int = mini(CHUNK_CELLS, side - 1 - ci) + 1
			var deep: int = mini(CHUNK_CELLS, side - 1 - cj) + 1
			var spots: PackedVector3Array = PackedVector3Array()
			var normals: PackedVector3Array = PackedVector3Array()
			var index: PackedInt32Array = PackedInt32Array()
			for j: int in deep:
				for i: int in wide:
					var k: int = (cj + j) * side + ci + i
					spots.append(Vector3((ci + i) * CELL - reach, heights[k], (cj + j) * CELL - reach))
					normals.append(facing[k])
			for j: int in deep - 1:
				for i: int in wide - 1:
					var a: int = j * wide + i
					index.append_array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide])
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = spots
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_INDEX] = index
			var piece: ArrayMesh = ArrayMesh.new()
			piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			piece.surface_set_material(0, material)
			var inst: MeshInstance3D = MeshInstance3D.new()
			inst.mesh = piece
			inst.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			root.add_child(inst)
	return root


func _facings() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	out.resize(heights.size())
	for j: int in side:
		for i: int in side:
			var k: int = j * side + i
			var x: float = heights[k - int(i > 0)] - heights[k + int(i < side - 1)]
			var z: float = heights[k - side * int(j > 0)] - heights[k + side * int(j < side - 1)]
			out[k] = Vector3(x, CELL * 2.0, z).normalized()
	return out


## The ground you walk on: the same grid as a height map body.
func body() -> StaticBody3D:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.collision_layer = Blocks.LAYER_WORLD
	var map: HeightMapShape3D = HeightMapShape3D.new()
	map.map_width = side
	map.map_depth = side
	# The shape has 1 m cells: it is made larger and scaled down evenly.
	var tall: PackedFloat32Array = heights.duplicate()
	for k: int in tall.size():
		tall[k] /= CELL
	map.map_data = tall
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = map
	shape.scale = Vector3.ONE * CELL
	ground.add_child(shape)
	return ground


## For the ground shader: r metres outside a road, g metres from its middle, b metres outside the water,
## a worn by feet.
func masks() -> ImageTexture:
	var data: PackedFloat32Array = PackedFloat32Array()
	data.resize(heights.size() * 4)
	for k: int in heights.size():
		data[k * 4] = road_edge[k]
		data[k * 4 + 1] = road_middle[k]
		data[k * 4 + 2] = shore[k]
		data[k * 4 + 3] = worn[k]
	var image: Image = Image.create_from_data(side, side, false, Image.FORMAT_RGBAF, data.to_byte_array())
	image.convert(Image.FORMAT_RGBAH)
	return ImageTexture.create_from_image(image)
