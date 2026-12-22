class_name VillageLand
extends RefCounted
## The shape of the Ukrainian village: a river valley with the village climbing its north side. North (-z)
## is up the hill and into the picture, so every step of the land is seen from the play camera: meadow,
## river, the houses on the slope, the windmill hill, the far ridges. Numbers are metres.

## Half the side of the shaped ground; coarser far land joins on at its rim.
const REACH: float = 60.0
## Far land: a square this wide, on a coarse grid.
const FAR_SIZE: float = 480.0
const FAR_CELL: float = 2.5
const RIVER: Array[Vector2] = [
	Vector2(120, -62),
	Vector2(92, -40),
	Vector2(72, -28),
	Vector2(56, -21),
	Vector2(45, -12),
	Vector2(38, -1),
	Vector2(29, 7),
	Vector2(19, 15),
	Vector2(8, 17),
	Vector2(-3, 14.5),
	Vector2(-13, 18),
	Vector2(-20, 26),
	Vector2(-31, 30),
	Vector2(-43, 25),
	Vector2(-55, 27),
	Vector2(-70, 38),
	Vector2(-92, 44),
	Vector2(-120, 60),
]
const WATER_HIGH: float = 2.1
const WATER_LOW: float = 0.1
const RIVER_DEPTH: float = 1.0
## The cart road: a loop through the village, over both bridges and back along the flood meadow.
const LOOP: Array[Vector2] = [
	Vector2(23, 1),
	Vector2(17, -5),
	Vector2(9, -6),
	Vector2(3, -11),
	Vector2(6, -19),
	Vector2(1, -26),
	Vector2(-9, -26),
	Vector2(-16, -20),
	Vector2(-15, -11),
	Vector2(-22, -5),
	Vector2(-31, -2),
	Vector2(-35, 6),
	Vector2(-30, 15),
	Vector2(-27, 23),
	Vector2(-26.5, 36.5),
	Vector2(-20, 41.5),
	Vector2(-12.5, 39.5),
	Vector2(-6, 35.6),
	Vector2(6, 32),
	Vector2(17, 35),
	Vector2(29, 32),
	Vector2(38, 23),
	Vector2(37, 13),
]
## Half the width of the cart road and of the smaller ways.
const ROAD: float = 2.1
const LANE: float = 1.5
const TRAIL: float = 0.5
## No road is steeper than this (rise over run: 8 degrees).
const STEEPEST: float = 0.138
## A bridge deck lies this far above the water.
const DECK: float = 0.72
## Broad hills and hollows: x, z, how wide, how high.
const HILLS: Array[Vector4] = [
	Vector4(-32, -40, 14, 3.9),
	Vector4(-46, -8, 13, 3.0),
	Vector4(17, -20, 8, 1.3),
	Vector4(36, -34, 16, 3.4),
	Vector4(48, 10, 9, 2.4),
	Vector4(28, -10, 9, -0.8),
	Vector4(-46, 42, 12, 1.6),
	Vector4(-24, -27, 6, 0.7),
]
## Old field terraces: middle, half size, height of one step.
const TERRACES: Array[Array] = [
	[Vector2(30, -29), Vector2(15, 14), 1.15],
	[Vector2(-42, -16), Vector2(11, 12), 1.0],
	[Vector2(-25, -37), Vector2(12, 8), 0.45],
	[Vector2(34, 32), Vector2(16, 10), 0.6],
]
## A gully the rain has washed out, from the top wood down to the river: way, and how deep it gets.
const GULLY: Array[Vector2] = [
	Vector2(17.6, -41),
	Vector2(19.4, -31),
	Vector2(20.4, -24),
	Vector2(26, -16.8),
	Vector2(33, -14.2),
	Vector2(41, -9.6)
]
const GULLY_DEPTH: float = 1.5
## Hedges along old field borders.
const HEDGES: Array[Array] = [
	[Vector2(22.4, -39.5), Vector2(30, -36.5), Vector2(37.6, -28)],
	[Vector2(-47, -21.5), Vector2(-40, -22), Vector2(-33.5, -18.5)],
	[Vector2(12, 40.5), Vector2(24, 38.6), Vector2(36, 33.5)],
	[Vector2(-44, 33), Vector2(-36, 35.4), Vector2(-30, 39.6)],
	[Vector2(-47, -3.4), Vector2(-39, -6.4), Vector2(-33.4, -8.2)],
]
const POND: Vector2 = Vector2(-5.5, -15.5)
const POND_HALF: Vector2 = Vector2(4.4, 3.0)
## Where the car waits for the ferry.
const LANDING: Vector2 = Vector2(34.0, -5.3)
## Here the river is wide enough for the ferry to lie with its bow to the bank and to turn.
const BASIN: float = 3.5
## Where ways meet, the road is trodden wide.
const MEETINGS: Array[Vector2] = [
	Vector2(-32, 11), Vector2(-16, -21), Vector2(23, 0.6), Vector2(-1, -26), Vector2(9, -6)
]
const WINDMILL: Vector2 = Vector2(-32, -39)
## The houses: x, z, turned from facing south (degrees, + is towards the east), half its plot.
const HOUSES: Dictionary[StringName, Array] = {
	&"green": [Vector2(4, 4), -10.0, Vector2(4.2, 4.6)],
	&"west": [Vector2(-42, 1), 24.0, Vector2(4.8, 5.0)],
	&"bend": [Vector2(14.5, -14), -18.0, Vector2(4.0, 4.2)],
	&"door": [Vector2(-5, -35.5), 0.0, Vector2(5.0, 6.0)],
	&"top": [Vector2(12, -28), -24.0, Vector2(4.0, 4.2)],
	&"pond": [Vector2(-25, -14.5), 20.0, Vector2(4.0, 4.4)],
	&"farm": [Vector2(4, 24.5), 8.0, Vector2(4.0, 4.0)],
}
## Where he may go: a loose ring through woods, banks and along the far field's fence.
const RIM: Array[Vector2] = [
	Vector2(-46, -44),
	Vector2(-34, -48),
	Vector2(-16, -44),
	Vector2(0, -45),
	Vector2(16, -42),
	Vector2(30, -36),
	Vector2(39, -24),
	Vector2(41, -8),
	Vector2(47, 8),
	Vector2(47, 26),
	Vector2(40, 38),
	Vector2(22, 43),
	Vector2(-6, 44),
	Vector2(-28, 44),
	Vector2(-42, 38),
	Vector2(-47, 24),
	Vector2(-49, 2),
	Vector2(-49, -24),
]

var field: LandField = LandField.new(REACH)
var river: LandPath
var loop: LandPath
## All cart roads, lanes and footpaths, the loop first.
var ways: Array[LandPath] = []
var rim: LandPath
## Where the loop crosses the river, west first: the middle of each deck, and which way the road runs.
var bridges: PackedVector3Array = PackedVector3Array()
var bridge_yaws: PackedFloat32Array = PackedFloat32Array()
var pond_level: float = 0.0
## The ground each house stands on.
var floors: Dictionary[StringName, float] = {}

var _swell: FastNoiseLite = _noise(5, 0.032)
var _lumps: FastNoiseLite = _noise(9, 0.14)
var _creases: FastNoiseLite = _noise(13, 0.030)
var _ridges: FastNoiseLite = _noise(4, 0.0068)
var _ring: PackedVector2Array = PackedVector2Array()
var _river_line: PackedVector2Array = PackedVector2Array()


static func _noise(number: int, often: float) -> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = number
	noise.frequency = often
	return noise


func _init() -> void:
	river = LandPath.lay(PackedVector2Array(RIVER), 2.75, 0.55, false, false)
	river.level_water(WATER_HIGH, WATER_LOW)
	for i: int in range(0, river.size(), 3):
		_river_line.append(river.flat(i))
	_widen_basin()
	loop = LandPath.lay(PackedVector2Array(LOOP), ROAD, 0.25, true)
	rim = LandPath.lay(PackedVector2Array(RIM), 0.2, 0.0, true, false)
	_find_bridges()
	field.raise(ground)
	_level_houses()
	_lay_roads()
	field.cut_roads()
	var crossings: PackedVector2Array = PackedVector2Array()
	for deck: Vector3 in bridges:
		crossings.append(Vector2(deck.x, deck.z))
	field.cut_river(river, RIVER_DEPTH, crossings)
	_dig_pond()
	field.soften(2)
	field.settle_verges(0.9, INF, 3.0)
	field.settle_verges(0.5, 1.4, 1.2)
	_clear_bridge_ends()
	field.join(far_ground, FAR_CELL)


## The land before anybody built on it: broad hills, two scales of noise, and the far ridges.
func ground(p: Vector2) -> float:
	var h: float = 1.75 + 6.3 * smoothstep(9.0, -42.0, p.y) - 0.5 * smoothstep(20.0, 44.0, p.y)
	for hill: Vector4 in HILLS:
		var away: float = p.distance_squared_to(Vector2(hill.x, hill.y))
		if away < hill.z * hill.z * 6.0:
			h += hill.w * exp(-away / (hill.z * hill.z))
	for old: Array in TERRACES:
		var t: float = ((p - (old[0] as Vector2)) / (old[1] as Vector2)).length()
		if t < 1.0:
			# Ploughed level again and again: broad treads and short grassy risers.
			var step: float = old[2]
			var up: float = h / step + 0.35 * _swell.get_noise_2d(p.x * 0.7 + 50.0, p.y * 0.7)
			var tread: float = (floorf(up) + smoothstep(0.66, 1.0, up - floorf(up))) * step
			h = lerpf(h, tread, 0.88 * smoothstep(1.0, 0.72, t))
	# Creases and brows between the rounded hills.
	h += 1.5 * (0.32 - absf(_creases.get_noise_2d(p.x, p.y))) * smoothstep(6.0, -14.0, p.y)
	h -= _washed_out(p)
	h += 0.75 * _swell.get_noise_2d(p.x, p.y) + 0.10 * _lumps.get_noise_2d(p.x, p.y)
	var out: float = maxf(absf(p.x), absf(p.y)) - 46.0
	if out > 0.0:
		h += _far_climb(p, out)
	return h


## How much earth the rain has carried off at p: the gully's one side is steeper than the other.
func _washed_out(p: Vector2) -> float:
	if p.x < 13.0 or p.y > -5.0 or p.x > 46.0:
		return 0.0
	var best: float = INF
	var side: float = 1.0
	var down: float = 0.0
	for i: int in GULLY.size() - 1:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, GULLY[i], GULLY[i + 1])
		var away: float = p.distance_to(near)
		if away < best:
			best = away
			side = signf((GULLY[i + 1] - GULLY[i]).cross(p - near))
			down = (
				(i + near.distance_to(GULLY[i]) / GULLY[i].distance_to(GULLY[i + 1])) / (GULLY.size() - 1.0)
			)
	best += 0.7 * _lumps.get_noise_2d(p.x, p.y)
	var wide: float = 2.3 if side > 0.0 else 4.2
	return GULLY_DEPTH * smoothstep(0.0, 0.3, down) * (1.0 - smoothstep(0.5, wide, best))


## Beyond the edge the land climbs to ridges, highest in the north; the river keeps its valley.
func _far_climb(p: Vector2, out: float) -> float:
	var ridge: float = 0.66 + 0.42 * _ridges.get_noise_2d(p.x, p.y)
	var north: float = smoothstep(40.0, -60.0, p.y)
	var tall: float = lerpf(9.0, 38.0, north) * ridge
	var valley: float = smoothstep(8.0, 62.0, from_river(p))
	return smoothstep(0.0, 170.0, out) * tall * lerpf(0.05, 1.0, valley)


## The far land: the same hills, with the river's valley cut roughly.
func far_ground(p: Vector2) -> float:
	var away: float = from_river(p)
	var land: float = ground(p)
	if away > 14.0:
		return land
	var water: float = water_at(p)
	var bank: float = lerpf(water + 0.35, land, smoothstep(5.0, 14.0, away))
	return lerpf(water - 0.9, bank, smoothstep(1.9, 3.9, away))


## The water's level abreast of p.
func water_at(p: Vector2) -> float:
	return river.points[river.nearest(p)].y


func from_river(p: Vector2) -> float:
	var best: float = INF
	for i: int in _river_line.size() - 1:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, _river_line[i], _river_line[i + 1])
		best = minf(best, p.distance_squared_to(near))
	return sqrt(best)


## The lane runs on to the very edge of the water, square to the bank.
func landing_end() -> Vector2:
	var dock: Vector2 = river.flat(river.nearest(LANDING))
	return dock + (LANDING - dock).normalized() * (BASIN + 0.9)


func _widen_basin() -> void:
	var dock: Vector2 = river.flat(river.nearest(LANDING))
	for n: int in river.size():
		var close: float = 1.0 - smoothstep(3.0, 9.0, river.flat(n).distance_to(dock))
		river.half[n] = lerpf(river.half[n], maxf(river.half[n], BASIN), close)


## The bridges are where the road really crosses the water.
func _find_bridges() -> void:
	for i: int in loop.size():
		for k: int in river.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(
				loop.flat(i), loop.flat(loop.next(i)), river.flat(k), river.flat(k + 1)
			)
			if hit == null:
				continue
			var at: Vector2 = hit
			var way: Vector2 = loop.along(i)
			var deck: Vector3 = Vector3(at.x, river.points[k].y + DECK, at.y)
			var first: bool = bridges.is_empty() or at.x < bridges[0].x
			bridges.insert(0 if first else bridges.size(), deck)
			bridge_yaws.insert(0 if first else bridge_yaws.size(), atan2(-way.y, way.x))
			# The water runs narrow and even under a deck.
			for n: int in river.size():
				var close: float = 1.0 - smoothstep(5.0, 11.0, river.flat(n).distance_to(at))
				river.half[n] = lerpf(river.half[n], RealRiver.HALF, close)


## No bank stands in the way at either end of a bridge, not even at its corners.
func _clear_bridge_ends() -> void:
	for i: int in bridges.size():
		var middle: Vector2 = Vector2(bridges[i].x, bridges[i].z)
		for k: int in field.heights.size():
			var p: Vector2 = field.spot(k % field.side, k / field.side) - middle
			if p.length_squared() > 90.0:
				continue
			var q: Vector2 = p.rotated(bridge_yaws[i]).abs()
			var out: float = maxf(q.x - 5.0, q.y - 3.3)
			var top: float = bridges[i].y + 0.015 + maxf(out, 0.0) * 0.55
			field.heights[k] = minf(field.heights[k], top)


func _level_houses() -> void:
	for key: StringName in HOUSES:
		var row: Array = HOUSES[key]
		var at: Vector2 = row[0]
		var level: float = field.height(at)
		# A little of the slope stays: the terrace takes its level from where the door is.
		level = lerpf(level, field.height(at + Vector2(0, 3).rotated(-deg_to_rad(row[1]))), 0.5)
		floors[key] = level
		field.level_plot(at, row[2], row[1], level)
		field.tread(at + Vector2(0, 4.2).rotated(-deg_to_rad(row[1])), 2.4, 0.9)
	field.level_plot(WINDMILL, Vector2(3.4, 3.4), 0.0, field.height(WINDMILL) - 0.3)


## The village pond lies in the slope: its water stands a little below the lowest side, and the upper
## side comes down to it as a soft bank.
func _dig_pond() -> void:
	pond_level = INF
	for k: int in 16:
		var at: Vector2 = POND + Vector2.from_angle(TAU * k / 16.0) * (POND_HALF + Vector2.ONE * 1.8)
		pond_level = minf(pond_level, field.height(at) - 0.28)
	for k: int in field.heights.size():
		var p: Vector2 = field.spot(k % field.side, k / field.side)
		var out: float = from_pond(p)
		if out > 8.0 or field.road_edge[k] < 0.4:
			continue
		if out < 3.0:
			field.shore[k] = minf(field.shore[k], out)
		var bank: float = pond_level + 0.10 + 0.16 * maxf(out, 0.0)
		var land: float = lerpf(minf(bank, field.heights[k]), field.heights[k], smoothstep(1.0, 7.0, out))
		var cut: float = lerpf(pond_level - 0.75, land, smoothstep(-1.6, 0.35, out))
		field.heights[k] = lerpf(
			field.heights[k], cut, smoothstep(0.4, 3.6, field.road_edge[k] + 3.0 * float(out < 0.4))
		)


## Metres outside the pond's edge, roughly.
static func from_pond(p: Vector2) -> float:
	var q: Vector2 = p - POND
	var wander: float = 0.35 * sin(q.angle() * 3.0 + 1.0) + 0.2 * sin(q.angle() * 5.0)
	return ((q / POND_HALF).length() - 1.0) * minf(POND_HALF.x, POND_HALF.y) + wander


func _lay_roads() -> void:
	var fixed: Dictionary[int, float] = {}
	for deck: Vector3 in bridges:
		for i: int in loop.size():
			if loop.flat(i).distance_to(Vector2(deck.x, deck.z)) < 4.6:
				# The road bed (0.05 lower) ends a hair above the boards: no lip to stop a wheel.
				fixed[i] = deck.y + 0.065
	loop.level_road(field.height, STEEPEST, fixed)
	_vary_width()
	ways.append(loop)
	# The landing lane: from the loop down to the ferry.
	_branch([Vector2(-32, 11), Vector2(-24, 8.5), Vector2(-15, 10), Vector2(-7, 9), Vector2(-2, 10)], LANE)
	# Down to the ferry, above both bridges.
	_branch(
		[
			Vector2(23, 0.6),
			Vector2(28, -3.0),
			Vector2(31, -5.6),
			Vector2(LANDING.x, LANDING.y),
			landing_end()
		],
		LANE
	)
	# Wide enough at the ramp to turn a cart.
	var lane: LandPath = ways[-1]
	for i: int in range(maxi(lane.size() - 6, 0), lane.size()):
		lane.half[i] = lerpf(LANE, ROAD + 0.3, 1.0 - (lane.size() - 1 - i) / 6.0)
	# The mill track climbs round the hill to the windmill's door.
	_branch(
		[
			Vector2(-16, -21),
			Vector2(-22, -22.5),
			Vector2(-30, -23),
			Vector2(-37, -27),
			Vector2(-38.5, -33),
			Vector2(-34, -35.5),
			Vector2(-31.4, -34.8)
		],
		LANE,
		true,
		0.21,
		0.95
	)
	# Footpaths to the doors.
	_branch([Vector2(-5, -26.5), Vector2(-4.4, -29), Vector2(-5, -31.8)], TRAIL, false)
	_branch(
		[Vector2(9, -6.4), Vector2(6, -1.5), Vector2(8.6, 3), Vector2(6, 8), Vector2(4.4, 7.6)], TRAIL, false
	)
	_branch([Vector2(-34, 3), Vector2(-38, 4.6), Vector2(-40.4, 4.8)], TRAIL, false)
	_branch([Vector2(5, -17), Vector2(9.5, -9.4), Vector2(13.2, -10.2)], TRAIL, false)
	_branch([Vector2(-15.4, -11), Vector2(-20, -9.6), Vector2(-23.6, -10.4)], TRAIL, false)
	_branch([Vector2(3, -23.4), Vector2(8, -22.6), Vector2(10.2, -24.6)], TRAIL, false)
	_branch([Vector2(4, 32.4), Vector2(4.6, 30), Vector2(4.2, 27.6)], TRAIL, false)
	# From the green to the pond, over the slope.
	_branch(
		[Vector2(-14, 8.6), Vector2(-11, 3), Vector2(-12, -3), Vector2(-9, -8), Vector2(-8.6, -11.4)],
		TRAIL,
		false
	)
	for way: LandPath in ways:
		field.trace_road(way)


## Carts keep to one line where it climbs and spread out on the level and where ways meet.
func _vary_width() -> void:
	for i: int in loop.size():
		var j: int = loop.next(i)
		var climb: float = (
			absf(loop.points[j].y - loop.points[i].y) / maxf(loop.flat(i).distance_to(loop.flat(j)), 0.01)
		)
		var half: float = loop.half[i] * lerpf(1.06, 0.74, smoothstep(0.02, 0.12, climb))
		for meet: Vector2 in MEETINGS:
			half += 0.9 * smoothstep(5.0, 1.0, loop.flat(i).distance_to(meet))
		loop.half[i] = half
	for turn: int in 3:
		for i: int in loop.size():
			loop.half[i] = (loop.half[loop.previous(i)] + loop.half[i] * 2.0 + loop.half[loop.next(i)]) / 4.0


func _branch(
	through: Array[Vector2], width: float, wheels: bool = true, steepest: float = STEEPEST, sunk: float = 0.0
) -> void:
	var way: LandPath = LandPath.lay(
		PackedVector2Array(through), width, 0.12 if wheels else 0.06, false, wheels
	)
	var fixed: Dictionary[int, float] = {}
	# It starts on the loop, at the loop's own level.
	var from: int = loop.nearest(way.flat(0))
	if loop.flat(from).distance_to(way.flat(0)) < 3.0:
		fixed[0] = loop.points[from].y
	way.level_road(field.height, steepest if wheels else 0.36, fixed)
	if sunk > 0.0:
		# Hundreds of years of carts and rain: the lane lies below its banks.
		for i: int in way.size():
			var t: float = float(i) / (way.size() - 1)
			way.points[i].y -= sunk * smoothstep(0.12, 0.34, t) * smoothstep(0.86, 0.66, t)
	ways.append(way)


## A spot on the ground, `lift` metres above it.
func on(x: float, z: float, lift: float = 0.0) -> Vector3:
	return Vector3(x, field.height(Vector2(x, z)) + lift, z)


## A spot beside a house, in the house's own (x, z): z towards its front.
func by_house(key: StringName, offset: Vector2) -> Vector2:
	var row: Array = HOUSES[key]
	return (row[0] as Vector2) + offset.rotated(-deg_to_rad(row[1]))


## True inside the ring he may walk in.
func inside(p: Vector2) -> bool:
	if _ring.is_empty():
		for i: int in range(0, rim.size(), 4):
			_ring.append(rim.flat(i))
	return Geometry2D.is_point_in_polygon(p, _ring)


## Everything beyond the shaped square, sharing its rim: no seam and no step.
func far_mesh() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells: int = int(FAR_SIZE / FAR_CELL)
	var row: int = cells + 1
	for j: int in row:
		for i: int in row:
			var p: Vector2 = Vector2(i, j) * FAR_CELL - Vector2.ONE * FAR_SIZE / 2.0
			var within: bool = maxf(absf(p.x), absf(p.y)) < REACH
			st.add_vertex(Vector3(p.x, 0.0 if within else far_ground(p), p.y))
	for j: int in cells:
		for i: int in cells:
			var middle: Vector2 = (
				(Vector2(i, j) + Vector2.ONE * 0.5) * FAR_CELL - Vector2.ONE * FAR_SIZE / 2.0
			)
			if maxf(absf(middle.x), absf(middle.y)) < REACH:
				continue
			var a: int = j * row + i
			for k: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				st.add_index(k)
	st.generate_normals()
	var land: MeshInstance3D = MeshInstance3D.new()
	land.mesh = st.commit()
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return land


## The water: a ribbon along the river, reaching a little under both banks. UV is metres across and along.
func water_mesh() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS: int = 4
	for i: int in river.size():
		var side: Vector2 = river.along(i).orthogonal()
		var here: Vector2 = river.flat(i)
		var wide: float = (
			river.half[i] + lerpf(1.4, 0.5, smoothstep(-2.0, 6.0, maxf(absf(here.x), absf(here.y)) - REACH))
		)
		for k: int in ACROSS + 1:
			var off: float = lerpf(-wide, wide, float(k) / ACROSS)
			var p: Vector2 = river.flat(i) + side * off
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(off, i * LandPath.STEP))
			st.set_uv2(river.along(i))
			st.add_vertex(Vector3(p.x, river.points[i].y, p.y))
	for i: int in river.size() - 1:
		for k: int in ACROSS:
			var a: int = i * (ACROSS + 1) + k
			for n: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				st.add_index(n)
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = st.commit()
	return inst


## The pond's still water, reaching a little under its bank.
func pond_mesh() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3(POND.x, pond_level, POND.y))
	const ROUND: int = 40
	for k: int in ROUND:
		var way_out: Vector2 = Vector2.from_angle(TAU * k / ROUND)
		var far: float = 1.0
		while from_pond(POND + way_out * far) < 0.5:
			far += 0.1
		var p: Vector2 = POND + way_out * far
		st.add_vertex(Vector3(p.x, pond_level, p.y))
	for k: int in ROUND:
		for n: int in [0, 1 + k, 1 + (k + 1) % ROUND]:
			st.add_index(n)
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = st.commit()
	return inst


## Tygrytsa's next step from `from` towards `to`, beside `beside`: never into the water, and to the other
## bank over the nearer bridge (Companion.way, as RealRiver.way).
func way(from: Vector3, to: Vector3, _beside: Vector3) -> Vector3:
	var here: float = _bank_of(from)
	var there: float = _bank_of(to)
	var over: int = 0
	for i: int in bridges.size():
		if bridges[i].distance_to(from) < bridges[over].distance_to(from):
			over = i
	var deck: Vector3 = bridges[over]
	var along: Vector3 = Vector3(1, 0, 0).rotated(Vector3.UP, bridge_yaws[over])
	var on_deck: bool = Vector2(from.x - deck.x, from.z - deck.z).length() < 4.2
	if here == there and not on_deck:
		return to if _dry(to) else from
	if here == there and _dry(to):
		return to
	# To this end of the bridge, then across.
	var end: Vector3 = along * 4.6
	if _bank_of(deck + end) != here:
		end = -end
	return deck - end if on_deck else deck + end


## Which side of the river: 1 the village's, -1 the meadow's.
func _bank_of(p: Vector3) -> float:
	var i: int = river.nearest(Vector2(p.x, p.z))
	var off: Vector2 = Vector2(p.x, p.z) - river.flat(i)
	var run: Vector2 = river.along(i)
	return 1.0 if run.x * off.y - run.y * off.x > 0.0 else -1.0


func _dry(p: Vector3) -> bool:
	return field.from_water(Vector2(p.x, p.z)) > 0.6
