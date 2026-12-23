class_name VillagePlants
extends Node3D
## What grows and stands on the hill village's land, by rule: slope, height and wetness say where grass is
## lush, dry or missing, where reeds stand and where flowers gather. Trees stand in woods, an orchard and
## single friends by the road, with clearings between them. plan() comes first (the ground is darker under
## trees), then solids() before the paths are baked, then grow().

## Woods: middle, half its size, how many trees.
const WOODS: Array[Array] = [
	[Vector2(-14, -49), Vector2(15, 4.5), 20],
	[Vector2(27, -46), Vector2(13, 5), 16],
	[Vector2(-53, -28), Vector2(5, 14), 18],
	[Vector2(-50, 41), Vector2(8, 7), 15],
	[Vector2(50, -14), Vector2(5, 10), 10],
	[Vector2(51, 34), Vector2(6, 9), 15],
	[Vector2(-54, 8), Vector2(4, 8), 8],
]
## Trees on their own or in twos and threes: model, x and z, size.
const LONE: Array[Array] = [
	["tree_tall", Vector2(-20, -17.5), 0.95],
	["tree_b", Vector2(-30.5, -17.5), 1.0],
	["tree_b", Vector2(-33, -14.5), 0.9],
	["tree_tall", Vector2(-13.5, -33), 1.0],
	["tree_b", Vector2(-16.5, -36), 1.0],
	["tree_tall", Vector2(3.5, -38.5), 1.05],
	["tree_old", Vector2(17.4, -19.6), 0.9],
	["tree_a", Vector2(1.5, -1.8), 0.95],
	["tree_old", Vector2(-41, 12.5), 1.1],
	["tree_a", Vector2(-37.5, 15.5), 0.9],
	["tree_b", Vector2(-9, 25.5), 1.0],
	["tree_old", Vector2(-13, 28.5), 1.0],
	["tree_old", Vector2(22.5, 22.0), 1.0],
	["tree_a", Vector2(-34.6, 35.4), 1.0],
	["willow", Vector2(-11.5, -17.4), 0.95],
	["willow", Vector2(13.4, 21.0), 1.0],
	["willow", Vector2(-23.8, 20.2), 0.95],
	["willow", Vector2(44.0, -16.8), 1.05],
	["willow", Vector2(-40, 31.6), 1.0],
	["poplar", Vector2(41.5, 13), 1.0],
	["poplar", Vector2(42.6, 17.5), 1.08],
	["poplar", Vector2(42.8, 22), 0.95],
	["poplar", Vector2(41.8, 26.6), 1.05],
	["poplar", Vector2(-23.5, -38), 1.0],
	["poplar", Vector2(-20.5, -40), 1.1],
]
## The orchard on the sunny slope: first tree, step along and across the slope, trees and rows.
const ORCHARD: Vector2 = Vector2(20.4, -12.4)
const ORCHARD_STEP: Vector2 = Vector2(4.1, 3.7)
const ORCHARD_ROWS: Vector2i = Vector2i(3, 3)
const WHEAT: Array[Vector2] = [
	Vector2(19.5, -38),
	Vector2(31, -38),
	Vector2(37.5, -25),
	Vector2(35.5, -18),
	Vector2(26, -18.5),
	Vector2(21, -25)
]
const SUNFLOWERS: Array[Vector2] = [
	Vector2(-46, -9), Vector2(-37, -8.4), Vector2(-34.5, -15), Vector2(-44, -20)
]
const HAYSTACKS: Array[Vector2] = [
	Vector2(31, 18), Vector2(27.6, 15.6), Vector2(-9.5, 31.0), Vector2(-39.5, 19.5)
]
const BOULDERS: Array[Array] = [
	[Vector2(-20.5, -29.5), 0.8, "boulders"],
	[Vector2(-41.5, -27), 1.1, "boulders_b"],
	[Vector2(22.6, -22.6), 0.8, "boulders"],
	[Vector2(-4.6, -9.2), 0.7, "boulders"],
	[Vector2(38.5, 5.5), 1.2, "boulders_b"],
	[Vector2(-19.5, 33.0), 0.9, "boulders"],
]
## Bedrock at the brows and torn banks: x, z, size, turn.
const OUTCROPS: Array[Array] = [
	[Vector2(-28.6, -31.6), 1.05, 12.0, "outcrop_b"],
	[Vector2(-21.8, -33.0), 0.8, -30.0, "outcrop_c"],
	[Vector2(17.0, -33.8), 0.85, 70.0, "outcrop"],
	[Vector2(24.4, -15.6), 0.8, -20.0, "outcrop_b"],
	[Vector2(-45.5, -24), 1.0, 40.0, "outcrop_c"],
	[Vector2(38.2, -13.6), 0.9, 10.0, "outcrop_c"],
	[Vector2(38.4, 31.0), 0.7, 15.0, "outcrop"],
]
## What stands in each yard: model, house, the house's own (x, z), turn, half its box.
const YARD_THINGS: Array[Array] = [
	["village_barn", &"west", Vector2(-1.0, -7.2), 0.0, Vector2(5.4, 3.4)],
	["shed", &"west", Vector2(-5.6, -1.6), 50.0, Vector2(2.2, 1.8)],
	["woodpile", &"west", Vector2(5.4, -2.2), 12.0, Vector2(2.6, 0.7)],
	["cellar", &"bend", Vector2(5.8, 0.6), -14.0, Vector2(3.0, 3.6)],
	["shed", &"bend", Vector2(-5.2, -1.0), 28.0, Vector2(2.2, 1.8)],
	["woodpile", &"top", Vector2(4.6, 1.6), -70.0, Vector2(2.6, 0.7)],
	["cellar", &"pond", Vector2(-6.0, 0.8), 20.0, Vector2(3.0, 3.6)],
	["shed", &"pond", Vector2(-4.4, -4.0), 24.0, Vector2(2.2, 1.8)],
	["village_barn", &"farm", Vector2(-9.2, 1.0), 26.0, Vector2(5.4, 3.4)],
	["woodpile", &"farm", Vector2(-4.9, 0.4), 80.0, Vector2(2.6, 0.7)],
	["shed", &"green", Vector2(-5.0, -0.6), 30.0, Vector2(2.2, 1.8)],
]
## Vegetable beds: house, the middle in its own (x, z), rows and plants in a row.
const BEDS: Array[Array] = [
	[&"west", Vector2(0.4, 8.2), 3, 7],
	[&"bend", Vector2(-1.4, -5.6), 4, 7],
	[&"top", Vector2(-5.8, 1.4), 4, 5],
	[&"pond", Vector2(0.6, -5.8), 4, 7],
	[&"farm", Vector2(6.6, 1.8), 4, 4],
]
const WELL: Vector2 = Vector2(-3.2, -0.8)
const ZHURAVEL: Vector2 = Vector2(13.4, 28.0)
const STORKS: Vector2 = Vector2(-1.6, -5.0)
const PUMPKINS: Rect2 = Rect2(-0.4, 18.9, 4.6, 1.4)
## Yard fence round a house front, in the house's own (x, z): both sides, with the gateway between.
const YARD: Array[Array] = [
	[Vector2(-3.9, -1.6), Vector2(-4.1, 4.3), Vector2(-1.5, 4.7)],
	[Vector2(1.5, 4.7), Vector2(4.1, 4.3), Vector2(3.9, -1.6)],
]
const YARDS: Array[StringName] = [&"west", &"bend", &"top", &"pond", &"farm"]
const GATES: Array[StringName] = [&"west", &"farm"]
## The same trees with fewer leaves, for farther away.
const LIGHTER: Dictionary[String, String] = {
	"tree_a": "tree_mid",
	"tree_b": "tree_mid_b",
	"tree_tall": "tree_tall_mid",
	"tree_old": "tree_old_mid",
}
## Big things he can walk behind fade while they hide him.
const TALL: Array[String] = [
	"haystack", "village_barn", "shed", "cellar", "well", "zhuravel", "stork_nest", "gate", "woodpile"
]
const CHUNK: float = 6.0
## Rich grass up to here (metres from the camera), broad-bladed grass beyond.
const GRASS_NEAR: float = 15.0
const GRASS_FAR: float = 46.0
const TREE_NEAR: float = 26.0
const TREE_CLOSE: float = 4.2
const SHADOWS_TO: float = 56.0
const FAR_SECTORS: int = 20

var land: VillageLand
## Spots that stay open: what he clicks, collects, or walks to.
var keep_clear: Array[Vector2] = []
## Puddles, where no grass stands in the water: x, z, radius.
var pools: Array[Vector3] = []
## model, x and z, size, turn
var trees: Array[Array] = []

## Stones that stand in the stream (x, z, radius).
var breaks: Array[Vector3] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _wheat: PackedVector2Array = PackedVector2Array(WHEAT)
var _sunny: PackedVector2Array = PackedVector2Array(SUNFLOWERS)


## Where every tree stands; the ground under them is marked as wood floor.
func plan() -> void:
	_rng.seed = 21
	for row: Array in LONE:
		trees.append([row[0], row[1], row[2], _rng.randf() * 360.0])
	for j: int in ORCHARD_ROWS.y:
		for i: int in ORCHARD_ROWS.x:
			var at: Vector2 = ORCHARD + Vector2(i, j) * ORCHARD_STEP + Vector2(j * 0.6, i * 0.5)
			if _free(at, 2.4, 1.2):
				trees.append(["tree_a", at, _rng.randf_range(0.42, 0.50), _rng.randf() * 360.0])
	for wood: Array in WOODS:
		var half: Vector2 = wood[1]
		var tries: int = 0
		var left: int = wood[2]
		while left > 0 and tries < 400:
			tries += 1
			var way: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf())
			var at: Vector2 = (wood[0] as Vector2) + way * half
			if not _free(at, 3.0, 2.0) or absf(at.x) > 58.0 or absf(at.y) > 58.0:
				continue
			var dice: float = _rng.randf()
			var kind: String = "tree_a" if dice < 0.35 else ("tree_b" if dice < 0.6 else "tree_tall")
			if dice > 0.93:
				kind = "tree_old"
			trees.append([kind, at, _rng.randf_range(0.9, 1.35), _rng.randf() * 360.0])
			left -= 1
	for bed: Array in BEDS:
		for row: int in int(bed[2]):
			for k: int in int(bed[3]) * 2:
				land.field.tread(_in_bed(bed, row, k * 0.5), 0.75, 0.85)
	_stream_stones()
	for tree: Array in trees:
		if tree[0] != "poplar" and float(tree[2]) > 0.7:
			land.field.shade(tree[1], 2.7 * float(tree[2]))


func _in_bed(bed: Array, row: int, k: float) -> Vector2:
	var x: float = (k - (int(bed[3]) - 1) / 2.0) * 0.62
	return land.by_house(bed[0], (bed[1] as Vector2) + Vector2(x, (row - (int(bed[2]) - 1) / 2.0) * 0.72))


## A few stones the river runs round, always at the same places.
func _stream_stones() -> void:
	for i: int in range(26, land.river.size() - 26, 9):
		var off: float = _rng.randf_range(-0.7, 0.7) * land.river.half[i]
		var p: Vector2 = land.river.flat(i) + land.river.along(i).orthogonal() * off
		if breaks.size() < 12 and maxf(absf(p.x), absf(p.y)) < 56.0 and _open_water(p):
			breaks.append(Vector3(p.x, p.y, _rng.randf_range(0.28, 0.5)))


func _in_pool(p: Vector2) -> bool:
	for pool: Vector3 in pools:
		if p.distance_to(Vector2(pool.x, pool.y)) < pool.z:
			return true
	return false


func _free(at: Vector2, apart: float, from_road: float) -> bool:
	if land.field.edge_of_road(at) < from_road or land.field.from_water(at) < 2.0 or in_field(at, 0.0):
		return false
	for q: Vector2 in keep_clear:
		if at.distance_to(q) < 2.8:
			return false
	for tree: Array in trees:
		if at.distance_to(tree[1]) < apart:
			return false
	return true


func in_field(p: Vector2, margin: float) -> bool:
	for field: PackedVector2Array in [_wheat, _sunny]:
		if Geometry2D.is_point_in_polygon(p, field):
			return true
		if margin > 0.0:
			for i: int in field.size():
				var near: Vector2 = Geometry2D.get_closest_point_to_segment(
					p, field[i], field[(i + 1) % field.size()]
				)
				if p.distance_to(near) < margin:
					return true
	return false


# --- Things that stand in the way (before the paths are baked) ---------------------------------


func solids(town: HillVillage) -> void:
	for tree: Array in trees:
		var at: Vector2 = tree[1]
		if land.inside(at):
			solid(tree[0], at, tree[3], tree[2])
	for at: Vector2 in HAYSTACKS:
		solid("haystack", at)
		_prop("haystack", at, _rng.randf() * 360.0)
	for row: Array in BOULDERS:
		var turn: float = _rng.randf() * 360.0
		solid(row[2], row[0], turn, row[1])
		_rock(row[2], row[0], turn, row[1])
	for row: Array in OUTCROPS:
		solid(row[3], row[0], row[2], row[1])
		_rock(row[3], row[0], row[2], row[1])
	for row: Array in YARD_THINGS:
		var at: Vector2 = land.by_house(row[1], row[2])
		var yaw: float = float(VillageLand.HOUSES[row[1]][1]) + float(row[3])
		if Solids.has(row[0]):
			solid(row[0], at, yaw)
		else:
			town.block(at, row[4], 1.8, yaw)
		_prop(row[0], at, yaw)
	solid("well", WELL, 25.0)
	_prop("well", WELL, 25.0)
	solid("zhuravel", ZHURAVEL, 200.0)
	_prop("zhuravel", ZHURAVEL, 200.0)
	solid("stork_nest", STORKS, 160.0)
	_prop("stork_nest", STORKS, 160.0)
	for key: StringName in YARDS:
		for side: Array in YARD:
			var line: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in side:
				line.append(land.by_house(key, corner))
			_fence(town, line, "wattle", 2.0, CardView.HIDES)
	for key: StringName in GATES:
		var at: Vector2 = land.by_house(key, Vector2(0, 4.7))
		_prop("gate", at, VillageLand.HOUSES[key][1])
		solid("gate", at, VillageLand.HOUSES[key][1])
	for field: PackedVector2Array in [_wheat, _sunny]:
		var ring: PackedVector2Array = field.duplicate()
		ring.append(field[0])
		_fence(town, ring, "rail_fence", 2.5)
		town.no_way(field, -2.0, 24.0)
	_rim_fence()


## The solid shape of a model that stands here (Solids).
func solid(model: String, at: Vector2, yaw: float = 0.0, size: float = 1.0) -> void:
	Solids.fill(self, model, [Scenery.at(land.on(at.x, at.y), yaw, size)])


## A fence that follows the ground: each piece leans along the slope, its posts stay upright. It leaves
## a gap wherever a path goes through.
func _fence(
	town: HillVillage, line: PackedVector2Array, model: String, piece: float, group: StringName = &""
) -> void:
	for i: int in line.size() - 1:
		var count: int = maxi(roundi(line[i].distance_to(line[i + 1]) / piece), 1)
		for k: int in count:
			var a: Vector2 = line[i].lerp(line[i + 1], float(k) / count)
			var b: Vector2 = line[i].lerp(line[i + 1], float(k + 1) / count)
			if not land.inside(a) or _crossed(a, b):
				continue
			var part: MeshInstance3D = _panel(a, b, model, piece)
			if group != &"":
				part.add_to_group(group)
			town.fence(a, b, 1.0, 0.2)


func _crossed(a: Vector2, b: Vector2) -> bool:
	for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var p: Vector2 = a.lerp(b, t)
		if land.field.edge_of_road(p) < 0.35 or land.field.from_water(p) < 0.8:
			return true
	return false


func _panel(a: Vector2, b: Vector2, model: String, piece: float) -> MeshInstance3D:
	var from: Vector3 = land.on(a.x, a.y)
	var to: Vector3 = land.on(b.x, b.y)
	var along: Vector3 = (to - from) / piece
	var across: Vector3 = Vector3(-along.z, 0, along.x).normalized()
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = RealMaterials.mesh(model)
	inst.transform = Transform3D(Basis(along, Vector3.UP, across), (from + to) / 2.0)
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	inst.visibility_range_end = 75.0
	add_child(inst)
	return inst


## The edge of play is an old field fence wherever no wood or water closes the view.
func _rim_fence() -> void:
	const PIECE: int = 3
	for i: int in range(0, land.rim.size() - PIECE, PIECE):
		var a: Vector2 = land.rim.flat(i)
		var b: Vector2 = land.rim.flat(i + PIECE)
		if not _crossed(a, b) and not in_field(a, 1.0) and not in_field(b, 1.0) and not _in_wood(a):
			_panel(a, b, "rail_fence", 2.5)


func _in_wood(p: Vector2) -> bool:
	for wood: Array in WOODS:
		if ((p - (wood[0] as Vector2)) / (wood[1] as Vector2)).length() < 1.15:
			return true
	return false


# --- Plants ---------------------------------------------------------------------------------------


func grow() -> void:
	_hedges()
	_beds()
	for tree: Array in trees:
		_tree(tree)
	_grass()
	_water_plants()
	_fields()
	_far_woods()
	for spot: Transform3D in Scenery.field(PUMPKINS, 1.25, 31, 0.3):
		var at: Vector2 = Vector2(spot.origin.x, spot.origin.z)
		_prop("pumpkin", at, _rng.randf() * 360.0, _rng.randf_range(0.8, 1.15))
		solid("pumpkin", at)
	solid("wooden_bucket", WELL + Vector2(1.25, 0.75))
	solid("wicker_basket", land.by_house(&"green", Vector2(1.3, 3.1)))
	_scan("wooden_bucket", WELL + Vector2(1.25, 0.75), 25.0)
	_scan("wicker_basket", land.by_house(&"green", Vector2(1.3, 3.1)), 70.0)


func _prop(model: String, at: Vector2, yaw: float = 0.0, size: float = 1.0) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = RealMaterials.mesh(model)
	inst.transform = Scenery.at(land.on(at.x, at.y), yaw, size)
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(inst)
	if TALL.has(model):
		SeeThrough.watch(inst)
	return inst


## Rock belongs to the hill: it leans with the slope and a third of it stays under the turf.
func _rock(model: String, at: Vector2, yaw: float, size: float) -> void:
	var rock: MeshInstance3D = _prop(model, at, yaw, size)
	var up: Vector3 = land.field.normal(at)
	var axis: Vector3 = Vector3.UP.cross(up)
	if axis.length() > 0.01:
		rock.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up) * 0.8) * rock.basis
	rock.position.y -= (0.42 if model == "boulders_b" else 0.22) * size


## A scanned prop that brings its own materials.
func _scan(model: String, at: Vector2, yaw: float) -> void:
	var thing: Node3D = (load("%s/%s.glb" % [RealMaterials.MODELS_DIR, model]) as PackedScene).instantiate()
	thing.transform = Scenery.at(land.on(at.x, at.y), yaw)
	add_child(thing)


## Every leaf near him; a lighter copy of the same tree farther away.
func _tree(tree: Array) -> void:
	var kind: String = tree[0]
	var light: String = LIGHTER.get(kind, "")
	var near: MeshInstance3D = _prop(kind, tree[1], tree[3], tree[2])
	near.set_instance_shader_parameter(&"occlude", 2.0)
	if light == "":
		return
	near.visibility_range_end = TREE_NEAR
	# Right before the camera it would only hide the picture, leaf by leaf, and cost the most.
	near.visibility_range_begin = TREE_CLOSE * maxf(float(tree[2]), 0.8)
	# The lighter copy throws the shadow for both.
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow: MeshInstance3D = _prop(light, tree[1], tree[3], tree[2])
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = SHADOWS_TO
	var far: MeshInstance3D = _prop(light, tree[1], tree[3], tree[2])
	far.visibility_range_begin = TREE_NEAR
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How green the ground is here (0 soil, 1 meadow): the same sums as in land.gdshader, so the blades and
## the painted turf share one edge.
func turf(p: Vector2) -> float:
	var field: LandField = land.field
	var road: float = field.edge_of_road(p)
	var bank: float = field.from_water(p)
	if bank < 0.1 or road < -1.9:
		return 0.0
	var patchy: float = GroundLook.noise(p * 0.45)
	var fine: float = GroundLook.noise(p * 2.6)
	var slope: float = 1.0 - field.normal(p).y
	if slope + (patchy - 0.5) * 0.16 + (fine - 0.5) * 0.16 > 0.35:
		return 0.0
	var edge: float = (
		minf(road, bank - 0.45) + (patchy - 0.5) * 1.1 * smoothstep(-0.6, 0.6, bank) + (fine - 0.5) * 0.45
	)
	edge = minf(edge, 1.4 - 2.1 * maxf(field.read(field.worn, p), 0.0) + (fine - 0.5) * 0.5)
	var grass: float = smoothstep(-0.35, 0.25, edge - 0.05)
	var middle: float = field.middle_of_road(p)
	if middle < 0.6:
		var wave: float = 0.5 + 0.25 * (sin(p.x * 0.9) + sin(p.y * 0.9))
		var strip: float = 1.0 - smoothstep(0.12, 0.42, middle + (patchy - 0.5) * 0.5)
		grass = maxf(grass, strip * smoothstep(0.34, 0.50, wave) * 0.85)
	return grass


## How dry (x) and how lush (y) it is here, as in land.gdshader.
func climate(p: Vector2) -> Vector2:
	var lush: float = smoothstep(9.0, 1.0, land.field.from_water(p))
	var dry: float = smoothstep(3.0, 11.0, land.field.height(p)) * 0.8
	dry += smoothstep(0.03, 0.16, 1.0 - land.field.normal(p).y) * 0.4
	return Vector2(clampf(dry * (1.0 - lush), 0.0, 1.0), lush)


func _in_house(p: Vector2) -> bool:
	for key: StringName in VillageLand.HOUSES:
		var row: Array = VillageLand.HOUSES[key]
		var half: Vector2 = Vector2(3.8, 3.8) if key == &"door" else Vector2(2.8, 2.5)
		var q: Vector2 = (p - (row[0] as Vector2)).rotated(deg_to_rad(row[1])).abs() - half
		if maxf(q.x, q.y) < 0.0:
			return true
	for row: Array in YARD_THINGS:
		var yaw: float = deg_to_rad(float(VillageLand.HOUSES[row[1]][1]) + float(row[3]))
		var q: Vector2 = (p - land.by_house(row[1], row[2])).rotated(yaw).abs() - (row[4] as Vector2) / 2.0
		if maxf(q.x, q.y) < 0.0:
			return true
	return maxf(absf(p.x - VillageLand.WINDMILL.x), absf(p.y - VillageLand.WINDMILL.y)) < 1.8


## Meadow in square chunks: rich near the camera, a few broad blades far away; uncut grass on the banks,
## the flood meadow and in loose drifts; flowers where their kind likes it.
func _grass() -> void:
	var x: float = -54.0
	while x < 54.0:
		var z: float = -54.0
		while z < 50.0:
			if land.inside(Vector2(x + CHUNK / 2.0, z + CHUNK / 2.0)) or _by_rim(x, z):
				_meadow(Rect2(x, z, CHUNK, CHUNK))
			z += CHUNK
		x += CHUNK


func _by_rim(x: float, z: float) -> bool:
	var middle: Vector2 = Vector2(x + CHUNK / 2.0, z + CHUNK / 2.0)
	return middle.distance_to(land.rim.flat(land.rim.nearest(middle))) < 8.0


func _meadow(cell: Rect2) -> void:
	var short: Array[Transform3D] = []
	var tall: Array[Transform3D] = []
	var flowers: Dictionary[String, Array] = {"poppies": [], "daisies": [], "cornflowers": []}
	var wet: Array[Color] = []
	var wet_tall: Array[Color] = []
	for i: int in int(cell.get_area() * 5.0):
		var p: Vector2 = cell.position + Vector2(_rng.randf(), _rng.randf()) * cell.size
		if in_field(p, 0.0) or _in_house(p) or _in_pool(p) or turf(p) < 0.38:
			continue
		var air: Vector2 = climate(p)
		var under_tree: float = maxf(-land.field.read(land.field.worn, p), 0.0)
		if _rng.randf() < under_tree * 0.75:
			continue
		var edge: float = land.field.edge_of_road(p)
		var size: float = _rng.randf_range(0.85, 1.25) * lerpf(0.5, 1.0, clampf(edge / 1.4, 0.0, 1.0))
		var at: Vector3 = land.on(p.x, p.y)
		var custom: Color = Color(air.x, air.y, 0, 0)
		short.append(Scenery.at(at, _rng.randf() * 360.0, size * lerpf(1.0, 0.8, air.x)))
		wet.append(custom)
		var dice: float = _rng.randf()
		var wild: float = _wild(p, air)
		if edge > 0.7 and dice < wild:
			tall.append(Scenery.at(at, _rng.randf() * 360.0, _rng.randf_range(0.6, 1.05)))
			wet_tall.append(custom)
		var kind: String = _flower(p, air)
		if kind != "" and edge > 0.5 and _rng.randf() < 0.5:
			flowers[kind].append(Scenery.at(at, _rng.randf() * 360.0, _rng.randf_range(0.8, 1.15)))
	_chunk("grass_near", short, 0.0, GRASS_NEAR, wet)
	_chunk("grass_far", short, GRASS_NEAR, GRASS_FAR, wet)
	_chunk("grass_tall", tall, 0.0, 40.0, wet_tall)
	for kind: String in flowers:
		var spots: Array[Transform3D] = []
		spots.assign(flowers[kind])
		_chunk(kind, spots, 0.0, 42.0)


## How often the grass stands uncut here (0 to 1).
func _wild(p: Vector2, air: Vector2) -> float:
	var wild: float = 0.10 * float(_drift(p, 0.0) > 0.60)
	wild = maxf(wild, 0.45 * smoothstep(0.45, 0.95, air.y))
	wild = maxf(wild, 0.40 * smoothstep(0.05, 0.14, 1.0 - land.field.normal(p).y))
	# Nobody mows by a field's fence or outside the ring.
	if in_field(p, 0.7) or not land.inside(p):
		wild = 0.6
	return wild


## Poppies on the dry slopes and by the corn, daisies in the green valley, cornflowers by the corn.
func _flower(p: Vector2, air: Vector2) -> String:
	if p.y < -14.0 and p.x > 14.0 and _drift(p, 4.2) > 0.66:
		return "cornflowers"
	# Poppies crowd in a few places and leave whole slopes green.
	var crowd: float = GroundLook.noise(p * 0.085 + Vector2(31, 7)) + (_drift(p, 0.0) - 0.5) * 0.35
	if air.x > 0.12 and crowd > 0.74:
		return "poppies"
	if air.x < 0.35 and _drift(p, 2.1) > 0.70:
		return "daisies"
	if crowd > 0.66 and _drift(p, 5.3) > 0.78:
		return "poppies" if _rng.randf() < 0.7 else "cornflowers"
	return ""


## Slow waves over the meadow (0 to 1): plants of a kind stand together.
func _drift(p: Vector2, turn: float) -> float:
	return 0.5 + 0.25 * (sin(p.x * 0.62 + turn) + sin(p.y * 0.71 + p.x * 0.23 + turn * 1.7))


## Reeds in clumps where the water is slow, stones where it is quick.
func _water_plants() -> void:
	var reeds: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	for i: int in range(0, land.river.size() - 1):
		for side: float in [-1.0, 1.0]:
			var bank: Vector2 = land.river.along(i).orthogonal() * side
			var outer: bool = land.river.bend[i] * side < -0.02
			for n: int in 2:
				var out: float = land.river.half[i] + _rng.randf_range(-0.5, 0.25)
				var p: Vector2 = (
					land.river.flat(i) + bank * out + land.river.along(i) * _rng.randf_range(-0.5, 0.5)
				)
				if maxf(absf(p.x), absf(p.y)) > 58.0 or not _open_water(p):
					continue
				var y: float = land.river.points[i].y
				if _drift(p, 1.0) > 0.52 and not outer:
					reeds.append(
						Scenery.at(
							Vector3(p.x, y - 0.12, p.y), _rng.randf() * 360.0, _rng.randf_range(0.7, 1.1)
						)
					)
				elif n == 0 and _rng.randf() < 0.28:
					var h: float = maxf(land.field.height(p), y - 0.1)
					stones.append(
						Scenery.at(Vector3(p.x, h, p.y), _rng.randf() * 360.0, _rng.randf_range(0.7, 1.5))
					)
	for k: int in 46:
		var a: float = TAU * k / 46.0
		# The south side stays open: from there he looks at the water.
		if sin(a) > 0.35 or _rng.randf() < 0.3:
			continue
		var p: Vector2 = (
			VillageLand.POND + Vector2.from_angle(a) * (VillageLand.POND_HALF - Vector2.ONE * 0.25)
		)
		reeds.append(
			Scenery.at(Vector3(p.x, land.pond_level - 0.12, p.y), k * 77.0, _rng.randf_range(0.7, 1.0))
		)
	_in_chunks("reeds", reeds, 60.0)
	_in_chunks("bank_stones", stones, 45.0)
	for stone: Vector3 in breaks:
		var level: float = land.river.points[land.river.nearest(Vector2(stone.x, stone.y))].y
		var rock: MeshInstance3D = _prop("boulders", Vector2(stone.x, stone.y), stone.x * 70.0, stone.z * 1.5)
		rock.position.y = level - 0.06
	for k: int in 7:
		var p: Vector2 = (
			VillageLand.POND + Vector2.from_angle(k * 2.4) * (0.6 + 0.32 * k) * Vector2(1.15, 0.72)
		)
		_prop("lily_pads", p, k * 97.0, _rng.randf_range(0.8, 1.15)).position.y = land.pond_level + 0.005


## Nothing tall by the bridges, the landing, the duck and the places where he looks at the river.
func _open_water(p: Vector2) -> bool:
	for deck: Vector3 in land.bridges:
		if p.distance_to(Vector2(deck.x, deck.z)) < 5.5:
			return false
	for q: Vector2 in keep_clear:
		if p.distance_to(q) < 4.6:
			return false
	return true


## Shrubs and a few small trees along the old borders, thick here, thin there.
func _hedges() -> void:
	var bushes: Array[Transform3D] = []
	for line: Array in VillageLand.HEDGES:
		for i: int in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var count: int = int(a.distance_to(b) / 0.85)
			for k: int in count:
				var p: Vector2 = (
					a.lerp(b, float(k) / count)
					+ Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5))
				)
				if land.field.edge_of_road(p) < 0.9 or _in_house(p) or _drift(p * 1.4, 3.0) < 0.36:
					continue
				var size: float = _rng.randf_range(0.7, 1.45)
				bushes.append(Scenery.at(land.on(p.x, p.y, -0.08), _rng.randf() * 360.0, size))
	_in_chunks("bush", bushes, 110.0, 0.0, true)


## Cabbages in rows, each bed on its worn soil.
func _beds() -> void:
	var heads: Array[Transform3D] = []
	for bed: Array in BEDS:
		for row: int in int(bed[2]):
			for k: int in int(bed[3]):
				var p: Vector2 = _in_bed(bed, row, k + _rng.randf_range(-0.12, 0.12))
				if land.field.edge_of_road(p) > 0.3 and not _in_house(p):
					heads.append(
						Scenery.at(land.on(p.x, p.y), _rng.randf() * 360.0, _rng.randf_range(0.8, 1.3))
					)
	_in_chunks("cabbage", heads, 45.0)


func _fields() -> void:
	var near: Array[Transform3D] = []
	for spot: Transform3D in Scenery.field(Rect2(19, -39, 19, 21), 0.72, 21, 0.25):
		var p: Vector2 = Vector2(spot.origin.x, spot.origin.z)
		if Geometry2D.is_point_in_polygon(p, _wheat) and not _by_edge(p, _wheat):
			near.append(Transform3D(spot.basis, land.on(p.x, p.y)))
	_in_chunks("wheat", near, 20.0)
	_in_chunks("wheat_far", near, 120.0, 20.0)
	var flowers: Array[Transform3D] = []
	for spot: Transform3D in Scenery.field(Rect2(-47, -21, 14, 14), 1.15, 23, 0.2):
		var p: Vector2 = Vector2(spot.origin.x, spot.origin.z)
		if Geometry2D.is_point_in_polygon(p, _sunny) and not _by_edge(p, _sunny):
			# They all look the same way, towards the sun.
			flowers.append(
				Scenery.at(land.on(p.x, p.y), _rng.randf_range(-22, 22), _rng.randf_range(0.8, 1.1))
			)
	_in_chunks("sunflower", flowers, 90.0)


func _by_edge(p: Vector2, field: PackedVector2Array) -> bool:
	for i: int in field.size():
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(
			p, field[i], field[(i + 1) % field.size()]
		)
		if p.distance_to(near) < 0.7:
			return true
	return false


## Copses and tree lines over the far hills, thicker in the hollows.
func _far_woods() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.022
	# One batch for each direction and distance: what is behind the camera costs nothing.
	var sectors: Array[Array] = []
	for i: int in FAR_SECTORS * 2:
		sectors.append([])
	for i: int in 7000:
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf_range(54.0 * 54.0, 235.0 * 235.0))
		var p: Vector2 = Vector2.from_angle(a) * r
		if maxf(absf(p.x), absf(p.y)) < VillageLand.REACH - 1.0 or land.from_river(p) < 9.0:
			continue
		var wood: bool = noise.get_noise_2d(p.x, p.y) > 0.20 + 0.10 * noise.get_noise_2d(p.x * 4.0, p.y * 4.0)
		if not wood and (_from_hedge(p) > 1.3 or _drift(p * 0.25, 2.0) < 0.42):
			continue
		var at: Vector3 = Vector3(p.x, land.far_ground(p) - 0.4, p.y)
		var ring: int = FAR_SECTORS if r > 105.0 else 0
		var tree: Transform3D = Scenery.at(at, _rng.randf() * 360.0, _rng.randf_range(0.9, 1.5))
		# Some stand tall and narrow, some low and broad: a wood has no even top.
		var tall: float = _rng.randf_range(0.80, 1.45)
		tree.basis = tree.basis.scaled(Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall)))
		sectors[ring + int(a / TAU * FAR_SECTORS) % FAR_SECTORS].append(tree)
	for i: int in sectors.size():
		var spots: Array[Transform3D] = []
		spots.assign(sectors[i])
		_chunk("tree_far" if i < FAR_SECTORS else "tree_speck", spots, 0.0, 0.0)


## Metres to the nearest border between the far fields: the pattern of far_land.gdshader.
func _from_hedge(p: Vector2) -> float:
	var push: Vector2 = Vector2(GroundLook.noise(p * 0.02), GroundLook.noise(p * 0.02 + Vector2.ONE * 40.0))
	var w: Vector2 = p + (push - Vector2.ONE * 0.5) * 30.0
	var grid: Vector2 = Vector2(0.94 * w.x - 0.34 * w.y, 0.34 * w.x + 0.94 * w.y) / Vector2(44.0, 26.0)
	grid.x += floorf(grid.y) * 0.37
	var f: Vector2 = grid - grid.floor()
	return minf(minf(f.x, 1.0 - f.x) * 44.0, minf(f.y, 1.0 - f.y) * 26.0)


func _in_chunks(
	model: String, spots: Array[Transform3D], to: float, from: float = 0.0, shadow: bool = false
) -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	for spot: Transform3D in spots:
		var cell: Vector2i = Vector2i((Vector2(spot.origin.x, spot.origin.z) / (CHUNK * 1.5)).floor())
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(spot)
	for cell: Vector2i in cells:
		var here: Array[Transform3D] = []
		here.assign(cells[cell])
		_chunk(model, here, from, to, [], shadow)


func _chunk(
	model: String,
	spots: Array[Transform3D],
	from: float,
	to: float,
	customs: Array[Color] = [],
	shadow: bool = false
) -> void:
	if spots.is_empty():
		return
	var centre: Vector3 = Vector3.ZERO
	for spot: Transform3D in spots:
		centre += spot.origin / spots.size()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not customs.is_empty()
	mm.mesh = RealMaterials.mesh(model)
	mm.instance_count = spots.size()
	for i: int in spots.size():
		mm.set_instance_transform(i, spots[i].translated(-centre))
		if not customs.is_empty():
			mm.set_instance_custom_data(i, customs[i])
	var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.position = centre
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	inst.visibility_range_begin = from
	inst.visibility_range_end = to
	if model == "bush":
		inst.set_instance_shader_parameter(&"occlude", 1.0)
	add_child(inst)
