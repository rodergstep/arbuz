class_name HarbourLand
extends TownLand
## The shape of the English town: it climbs in steps from the quay in the north to the farm hill in the
## south, round the harbour like the seats of a theatre. The play camera looks north, so from every street
## he sees over the roofs below to the sea. A headland closes the harbour in the east, a beach in the west.

## Sea level, and the quay's edge.
const WATER: float = -0.55
const SEA_Z: float = -33.0
const QUAY: Vector2 = Vector2(-31.0, 18.0)
## The coast from west to east; the sea lies north of it.
const COAST: Array[Vector2] = [
	Vector2(-260, -60),
	Vector2(-130, -40),
	Vector2(-90, -30),
	Vector2(-68, -21),
	Vector2(-56, -17.5),
	Vector2(-48, -20),
	Vector2(-41.5, -25),
	Vector2(-35.5, -29.5),
	Vector2(-31, -33),
	Vector2(18, -33),
	Vector2(20.5, -36),
	Vector2(23, -42),
	Vector2(27.5, -49),
	Vector2(35, -53),
	Vector2(43.5, -52),
	Vector2(50, -45),
	Vector2(54, -36),
	Vector2(63, -31),
	Vector2(80, -36),
	Vector2(130, -56),
	Vector2(260, -70),
]
## The breakwater: from the headland round the harbour.
const ARM: Array[Vector2] = [Vector2(25, -46), Vector2(17, -50.5), Vector2(8, -52.5)]
const ARM_HALF: float = 1.7
## How the town climbs from the quay to the farm hill: z, height. Treads for the streets, banks between.
const CLIMB: Array[Vector2] = [
	Vector2(-27, 0.0),
	Vector2(-21, 0.25),
	Vector2(-13.5, 2.9),
	Vector2(-4, 3.3),
	Vector2(12.5, 4.0),
	Vector2(18.5, 7.3),
	Vector2(27, 8.2),
	Vector2(36, 10.2),
	Vector2(48, 12.4),
	Vector2(60, 13.6),
]
## The hill bends round the harbour: this far away from the middle (x²) it starts sooner.
const BOWL: float = 0.0062
## Broad hills: x, z, how wide, how high.
const HILLS: Array[Vector4] = [
	Vector4(33.5, -39.5, 7.0, 4.3),
	Vector4(41, -44, 7.5, 5.0),
	Vector4(40, -31, 6.5, 2.0),
	Vector4(-37, -17.5, 5.5, -1.5),
	Vector4(52, -14, 13, 3.2),
	Vector4(-52, 4, 10, 2.4),
	Vector4(-46, 38, 12, 0.6),
	Vector4(46, 36, 10, -1.0),
]
## The street round the town: along the harbour, up the east hill, the upper street, down the west hill.
## It starts where the high street leaves it.
const LOOP: Array[Vector2] = [
	Vector2(-26, 3.6),
	Vector2(-28.6, -5),
	Vector2(-26.4, -13),
	Vector2(-26.4, -20),
	Vector2(-21, -24.6),
	Vector2(-11, -25.4),
	Vector2(0, -24.4),
	Vector2(10, -25.2),
	Vector2(19, -24.2),
	Vector2(24.6, -19),
	Vector2(25.6, -11),
	Vector2(23.6, -3.6),
	Vector2(25.6, 3.4),
	Vector2(28.4, 10.5),
	Vector2(27, 18.5),
	Vector2(20.4, 24.4),
	Vector2(10, 26.2),
	Vector2(-1, 24.6),
	Vector2(-12, 26.4),
	Vector2(-21, 25.4),
	Vector2(-27.6, 19.6),
	Vector2(-28.6, 11.5),
]
const HIGH: Array[Vector2] = [
	Vector2(-26, 3.6),
	Vector2(-17, 5.2),
	Vector2(-6, 3.9),
	Vector2(6, 3.7),
	Vector2(16, 5.2),
	Vector2(25.6, 3.4),
]
const STREET: float = 2.5
const LANE: float = 1.6
const TRAIL: float = 0.7
const PAVEMENT: float = 1.3
const STEEPEST: float = 0.152
## Paved places: middle and half size (x, z).
const PAVED: Array[Vector4] = [
	Vector4(0, -5.6, 14.6, 7.0),
	Vector4(-6.5, -30.2, 24.5, 2.8),
]
## Striped crossings: garden path to the square, the upper street, the way down to the quay.
const CROSSINGS: Array[Vector2] = [Vector2(-2.6, 3.8), Vector2(0.0, 24.6), Vector2(0.0, -24.4)]
const POND: Vector2 = Vector2(5.6, 11.6)
const POND_ROUND: float = 2.5
const PLOTS: Dictionary[StringName, Array] = {
	&"bakery": [Vector2(-8.6, -9.4), 0.0, Vector2(4.4, 4.2)],
	&"clock": [Vector2(0, -9.6), 0.0, Vector2(3.4, 3.4)],
	&"cafe": [Vector2(8.6, -9.4), 0.0, Vector2(4.4, 4.2)],
	&"mews": [Vector2(-18.6, -7.0), 5.0, Vector2(4.0, 3.8)],
	&"corner": [Vector2(17.4, -7.2), -6.0, Vector2(4.0, 3.8)],
	&"toys": [Vector2(-37, 3.2), 10.0, Vector2(4.2, 4.6)],
	&"beach": [Vector2(-38.6, -8.6), 12.0, Vector2(3.8, 3.8)],
	&"cliff": [Vector2(34.6, -13.0), -10.0, Vector2(3.8, 4.0)],
	&"garden": [Vector2(36.4, 5.4), -8.0, Vector2(3.8, 4.4)],
	&"row_west": [Vector2(-12.6, 18.6), 3.0, Vector2(7.0, 3.6)],
	&"row_east": [Vector2(16.0, 18.4), -6.0, Vector2(7.0, 3.6)],
	&"barn": [Vector2(37.6, 22.6), 25.0, Vector2(4.6, 4.4)],
}
const RIM: Array[Vector2] = [
	Vector2(-45, -15),
	Vector2(-40, -21.5),
	Vector2(-35, -26.8),
	Vector2(-31, -31.6),
	Vector2(-26, -32.3),
	Vector2(-10, -32.3),
	Vector2(6, -32.3),
	Vector2(16, -32.2),
	Vector2(21, -32.8),
	Vector2(25, -39),
	Vector2(29, -45),
	Vector2(35.5, -48.6),
	Vector2(42, -47),
	Vector2(46, -40),
	Vector2(44.5, -30),
	Vector2(44, -18),
	Vector2(45, 0),
	Vector2(46, 18),
	Vector2(44, 32),
	Vector2(34, 37),
	Vector2(14, 36.6),
	Vector2(-8, 37),
	Vector2(-28, 36.4),
	Vector2(-40, 31),
	Vector2(-45, 16),
	Vector2(-46, 0),
]

## The high street, across the loop.
var high: LandPath
## For the ground shader and the plants, at every grid point: metres right of the nearest street's middle,
## metres along it, metres outside the nearest pavement or square, metres to the nearest crossing.
var across: PackedFloat32Array = PackedFloat32Array()
var along: PackedFloat32Array = PackedFloat32Array()
var paved: PackedFloat32Array = PackedFloat32Array()
var pond_level: float = 0.0

var _swell: FastNoiseLite = _noise(15, 0.034)
var _lumps: FastNoiseLite = _noise(19, 0.15)
var _ridges: FastNoiseLite = _noise(24, 0.0072)


func _init() -> void:
	plots = PLOTS
	loop = LandPath.lay(PackedVector2Array(LOOP), STREET, 0.0, true)
	high = LandPath.lay(PackedVector2Array(HIGH), STREET)
	rim = LandPath.lay(PackedVector2Array(RIM), 0.2, 0.0, true, false)
	field.raise(ground)
	_measure_shore()
	_level_plots()
	_lay_streets()
	field.cut_roads()
	_dig_pond()
	field.soften(2)
	field.settle_verges(0.85, INF, 2.0)
	field.settle_verges(0.45, 1.6, 1.0)
	_hold_quay()
	field.join(far_ground, FAR_CELL)
	_map_streets()


## The land before anybody built on it.
func ground(p: Vector2) -> float:
	var sea: float = from_sea(p)
	var h: float = _climb(p.y + BOWL * minf(p.x * p.x, 2600.0))
	for hill: Vector4 in HILLS:
		h += hill.w * exp(-p.distance_squared_to(Vector2(hill.x, hill.y)) / (hill.z * hill.z))
	var wild: float = (
		smoothstep(17.0, 34.0, absf(p.x)) + 1.0 * smoothstep(-24.0, -34.0, p.y) + smoothstep(29.0, 38.0, p.y)
	)
	# Humps and hollows of old rock under the headland's turf.
	var bony: float = smoothstep(-26.0, -34.0, p.y) * smoothstep(20.0, 27.0, p.x)
	h += 0.9 * bony * absf(_lumps.get_noise_2d(p.x * 0.9 + 40.0, p.y * 0.9)) * 2.0
	h += (0.12 + 0.9 * minf(wild, 1.0)) * _swell.get_noise_2d(p.x, p.y) + 0.08 * _lumps.get_noise_2d(p.x, p.y)
	h = maxf(h, 0.05)
	var out: float = maxf(absf(p.x), absf(p.y)) - 46.0
	if out > 0.0:
		h += _far_climb(p, out)
	return _coast(p, sea, h)


## The climb from the quay: level treads, rounded banks.
func _climb(z: float) -> float:
	for i: int in CLIMB.size() - 1:
		if z < CLIMB[i + 1].x:
			var t: float = clampf(inverse_lerp(CLIMB[i].x, CLIMB[i + 1].x, z), 0.0, 1.0)
			return lerpf(CLIMB[i].y, CLIMB[i + 1].y, lerpf(t, smoothstep(0.0, 1.0, t), 0.7))
	return CLIMB[-1].y


## Where the land meets the sea: a wall at the quay, cliffs at the headland, a beach elsewhere.
func _coast(p: Vector2, sea: float, land: float) -> float:
	var arm: float = ARM_HALF - _to_line(p, ARM)
	if arm > -4.0:
		# Rubble slides down from the breakwater's flat top.
		var mole: float = (
			0.55 - 0.62 * maxf(0.7 - arm, 0.0) + 0.25 * _lumps.get_noise_2d(p.x * 4.0, p.y * 4.0)
		)
		land = maxf(land, mole) if sea > 0.0 else mole
		if sea <= 0.0:
			return maxf(land, WATER - 1.8)
	if sea > 22.0:
		return land
	var quay: float = smoothstep(QUAY.x - 2.5, QUAY.x, p.x) * smoothstep(QUAY.y + 2.0, QUAY.y, p.x)
	var cliff: float = smoothstep(18.0, 22.0, p.x) * smoothstep(75.0, 56.0, p.x)
	if sea <= 0.0:
		var bed: float = WATER - 0.03 + 0.14 * maxf(sea, -14.0)
		return lerpf(lerpf(bed, WATER - 1.5 * smoothstep(0.0, -1.6, sea), cliff), WATER - 1.7, quay)
	var beach: float = WATER + 0.11 * sea + 0.016 * sea * sea
	var rough: float = sea + 0.9 * _lumps.get_noise_2d(p.x * 1.6, p.y * 1.6)
	var rock: float = (
		WATER + 0.3 * sea + 3.4 * smoothstep(0.1, 1.7, rough) + 1.5 * smoothstep(1.8, 3.4, rough)
	)
	return lerpf(minf(land, lerpf(beach, rock, cliff)), land, quay)


## Beyond the edge: downs behind the town, and a low far coast across the water.
func _far_climb(p: Vector2, out: float) -> float:
	var ridge: float = 0.62 + 0.5 * _ridges.get_noise_2d(p.x, p.y)
	return smoothstep(0.0, 170.0, out) * lerpf(26.0, 15.0, smoothstep(-10.0, -60.0, p.y)) * ridge


func far_ground(p: Vector2) -> float:
	var sea: float = from_sea(p)
	if p.y < -165.0:
		var shore: float = 24.0 * _ridges.get_noise_2d(p.x * 1.4 + 90.0, 0.0)
		var inland: float = -p.y - 188.0 - shore
		var tall: float = 9.0 + 15.0 * (0.5 + _ridges.get_noise_2d(p.x + 300.0, p.y))
		return maxf(WATER - 1.5, WATER - 0.5 + tall * smoothstep(0.0, 46.0, inland))
	return ground(p) if sea > -20.0 else WATER - 2.0


## Metres from the coast: more than 0 on land.
func from_sea(p: Vector2) -> float:
	if p.y > 8.0:
		return 30.0
	return _to_line(p, COAST) * (1.0 if p.y > _coast_at(p.x) else -1.0)


func _coast_at(x: float) -> float:
	for i: int in COAST.size() - 1:
		if x < COAST[i + 1].x:
			var t: float = clampf(inverse_lerp(COAST[i].x, COAST[i + 1].x, x), 0.0, 1.0)
			return lerpf(COAST[i].y, COAST[i + 1].y, t)
	return COAST[-1].y


static func _to_line(p: Vector2, line: Array[Vector2]) -> float:
	var best: float = INF
	for i: int in line.size() - 1:
		best = minf(
			best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]))
		)
	return sqrt(best)


func _measure_shore() -> void:
	for k: int in field.heights.size():
		var p: Vector2 = field.spot(k % field.side, k / field.side)
		if p.y < 0.0:
			var sea: float = from_sea(p)
			if sea < 6.0:
				sea = maxf(sea, ARM_HALF + 0.4 - _to_line(p, ARM))
			field.shore[k] = clampf(sea, -LandField.FAR, LandField.FAR)


func _level_plots() -> void:
	# The square is one level floor; the shops and the clock stand on it.
	var square: float = field.height(Vector2(0, -3))
	field.level_plot(Vector2(PAVED[0].x, PAVED[0].y), Vector2(14.8, 7.4), 0.0, square)
	for key: StringName in PLOTS:
		var row: Array = PLOTS[key]
		var at: Vector2 = row[0]
		var turn: float = -deg_to_rad(row[1])
		var level: float = (field.height(at) + field.height(at + Vector2(0, 3).rotated(turn))) / 2.0
		if key in [&"bakery", &"clock", &"cafe"]:
			level = square
		floors[key] = level
		field.level_plot(at, row[2], row[1], level, 2.0)


func _lay_streets() -> void:
	steepen(loop, {})
	ways.append(loop)
	var ends: Dictionary[int, float] = {
		0: loop.points[loop.nearest(HIGH[0])].y, high.size() - 1: loop.points[loop.nearest(HIGH[-1])].y
	}
	steepen(high, ends)
	ways.append(high)
	# The farm lane.
	_branch([Vector2(26, 19.4), Vector2(30, 23.4), Vector2(33.4, 27.4), Vector2(38, 29.6)], LANE)
	# Up the headland to the lookout.
	_branch(
		[
			Vector2(21.4, -22.6),
			Vector2(26, -27.4),
			Vector2(31.6, -28.6),
			Vector2(37.4, -30.4),
			Vector2(40.6, -35),
			Vector2(37.4, -40.6)
		],
		TRAIL,
		false
	)
	# Down to the beach, and to the doors that lie off a street.
	_branch([Vector2(-26.4, -20), Vector2(-31.6, -21.4), Vector2(-36.4, -23.6)], TRAIL, false)
	_branch([Vector2(-28.2, -2), Vector2(-32.4, -4.6), Vector2(-37.4, -4.6)], TRAIL, false)
	_branch([Vector2(-28, 8.6), Vector2(-32, 9.6), Vector2(-36, 8.4)], TRAIL, false)
	_branch([Vector2(25, -7.4), Vector2(29.6, -7.6), Vector2(33.9, -9.2)], TRAIL, false)
	_branch([Vector2(27.8, 9.6), Vector2(31.4, 10.8), Vector2(35.8, 9.6)], TRAIL, false)
	# Through the gardens between the high street and the upper one.
	_branch(
		[
			Vector2(-2.6, 4.6),
			Vector2(-3, 9.6),
			Vector2(-1.4, 13),
			Vector2(2.4, 16.4),
			Vector2(0.6, 20.4),
			Vector2(0, 24.4)
		],
		TRAIL,
		false
	)
	for way: LandPath in ways:
		field.trace_road(way)


func steepen(way: LandPath, fixed: Dictionary[int, float]) -> void:
	way.level_road(field.height, STEEPEST, fixed)


## The quay is a level wall right to its edge, whatever was rubbed off beside it.
func _hold_quay() -> void:
	for k: int in field.heights.size():
		var p: Vector2 = field.spot(k % field.side, k / field.side)
		if p.x < QUAY.x or p.x > QUAY.y or p.y > SEA_Z + 5.0 or p.y < SEA_Z - 1.5:
			continue
		var level: float = lerpf(0.0, field.heights[k], smoothstep(SEA_Z + 2.0, SEA_Z + 5.0, p.y))
		field.heights[k] = level if p.y >= SEA_Z else WATER - 1.7


func _dig_pond() -> void:
	pond_level = INF
	for k: int in 16:
		pond_level = minf(pond_level, field.height(POND + Vector2.from_angle(TAU * k / 16.0) * 3.3) - 0.06)
	for k: int in field.heights.size():
		var away: float = field.spot(k % field.side, k / field.side).distance_to(POND)
		if away < 9.0:
			var bank: float = lerpf(pond_level + 0.03, field.heights[k], smoothstep(3.2, 8.0, away))
			field.heights[k] = lerpf(pond_level - 0.5, bank, smoothstep(1.7, POND_ROUND, away))
			field.shore[k] = minf(field.shore[k], away - POND_ROUND)


func _map_streets() -> void:
	var count: int = field.heights.size()
	across.resize(count)
	along.resize(count)
	paved.resize(count)
	across.fill(LandField.FAR)
	paved.fill(LandField.FAR)
	for way: LandPath in [loop, high]:
		_map_street(way)
	for k: int in count:
		paved[k] = absf(across[k]) - STREET - PAVEMENT
		var p: Vector2 = field.spot(k % field.side, k / field.side)
		for area: Vector4 in PAVED:
			var off: Vector2 = (p - Vector2(area.x, area.y)).abs() - Vector2(area.z, area.w)
			paved[k] = minf(paved[k], maxf(off.x, off.y))


func _map_street(way: LandPath) -> void:
	const WIDE: float = 8.0
	for i: int in way.size():
		var from: Vector2 = way.flat(i)
		var run: Vector2 = way.flat(way.next(i)) - from
		if run.is_zero_approx():
			continue
		var lo: Vector2i = Vector2i(((from - Vector2.ONE * (WIDE - REACH)) / LandField.CELL).ceil())
		var hi: Vector2i = Vector2i(((from + Vector2.ONE * (WIDE + REACH)) / LandField.CELL).floor())
		for v: int in range(maxi(lo.y, 0), mini(hi.y, field.side - 1) + 1):
			for u: int in range(maxi(lo.x, 0), mini(hi.x, field.side - 1) + 1):
				var to: Vector2 = field.spot(u, v) - from
				var t: float = clampf(to.dot(run) / run.length_squared(), 0.0, 1.0)
				var off: float = (to - run * t).length()
				var k: int = v * field.side + u
				if off < absf(across[k]):
					across[k] = off if run.cross(to) > 0.0 else -off
					along[k] = (i + t) * LandPath.STEP


## Metres outside a street's kerb (negative on it).
func from_street(p: Vector2) -> float:
	return absf(field.read(across, p)) - STREET


## Metres outside everything paved.
func from_paving(p: Vector2) -> float:
	return field.read(paved, p)


## The street map as a texture: across, along, paving, crossing.
func street_map() -> ImageTexture:
	var data: PackedFloat32Array = PackedFloat32Array()
	data.resize(across.size() * 4)
	var corners: Array[Vector2] = [HIGH[0], HIGH[-1]]
	for k: int in across.size():
		var p: Vector2 = field.spot(k % field.side, k / field.side)
		data[k * 4] = across[k]
		data[k * 4 + 1] = along[k]
		data[k * 4 + 2] = paved[k]
		data[k * 4 + 3] = minf(p.distance_to(corners[0]), p.distance_to(corners[1]))
	return ImageTexture.create_from_image(
		Image.create_from_data(field.side, field.side, false, Image.FORMAT_RGBAF, data.to_byte_array())
	)


## The sea, from the far coast to under the quay.
static func sea_mesh() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(FAR_SIZE, 236.0)
	var water: MeshInstance3D = MeshInstance3D.new()
	water.mesh = plane
	water.position = Vector3(0, WATER, -FAR_SIZE / 2.0 + 118.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return water
