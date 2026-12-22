class_name HarbourThings
extends Node3D
## What stands and grows in the English harbour town: kerbs and the quay's stones, lamps, benches, hedges,
## trees and the mown lawn, all on HarbourLand's ground. Tall things keep off the south side of the streets,
## where the play camera would look through them.

const LAMPS: Array[Vector2] = [
	Vector2(-13.6, 0.6),
	Vector2(13.6, 0.6),
	Vector2(-4.2, -6.4),
	Vector2(4.2, -6.4),
	Vector2(-16.0, -28.6),
	Vector2(10.0, -28.4),
	Vector2(-31.0, 3.0),
	Vector2(21.6, -13.2),
	Vector2(-4.4, 20.8),
]
## Street furniture: model, place, turn, the box he walks round.
const FURNITURE: Array[Array] = [
	["phone_box", Vector2(13.4, -10.4), 180.0, Vector3(1.1, 2.6, 1.1)],
	["post_box", Vector2(-13.2, -5.6), 180.0, Vector3(0.7, 1.4, 0.7)],
	["bench", Vector2(5.0, 19.0), 180.0, Vector3(1.8, 0.8, 0.6)],
	["bench", Vector2(-17.0, 9.0), 180.0, Vector3(1.8, 0.8, 0.6)],
	["bench", Vector2(36.6, -44.0), 180.0, Vector3(1.8, 0.8, 0.6)],
	["cafe_table", Vector2(11.4, -3.2), 20.0, Vector3(2.0, 1.0, 0.8)],
	["cafe_table", Vector2(5.6, -4.4), -35.0, Vector3(2.0, 1.0, 0.8)],
	["planter", Vector2(-6.6, -5.9), 0.0, Vector3(2.0, 0.6, 0.6)],
	["planter", Vector2(9.8, -5.9), 0.0, Vector3(2.0, 0.6, 0.6)],
	["tractor", Vector2(41.6, 19.6), 200.0, Vector3(2.2, 2, 3.2)],
]
## Trees: model, place, size.
const TREES: Array[Array] = [
	["tree_b", Vector2(-15.0, -14.6), 0.8],
	["tree_a", Vector2(14.4, -14.8), 0.85],
	["tree_a", Vector2(-22.6, -13.0), 0.8],
	["tree_tall", Vector2(-20.6, 17.6), 0.95],
	["tree_b", Vector2(10.4, 11.8), 0.8],
	["tree_a", Vector2(21.6, 10.2), 0.85],
	["tree_old", Vector2(-43.6, -4.4), 1.0],
	["tree_b", Vector2(-42.0, 9.0), 1.1],
	["tree_tall", Vector2(-43.4, 20.0), 1.1],
	["tree_a", Vector2(-34.4, 31.4), 1.0],
	["tree_b", Vector2(40.6, -9.0), 1.0],
	["tree_tall", Vector2(42.4, 0.4), 1.05],
	["tree_a", Vector2(42.6, 11.6), 1.0],
	["tree_old", Vector2(31.0, 15.6), 0.8],
	["tree_b", Vector2(30.4, -20.6), 0.8],
]
## Copses on the downs round the town: middle, half size, how many.
const COPSES: Array[Array] = [
	[Vector2(-53, 24), Vector2(5, 14), 16],
	[Vector2(-52, -4), Vector2(4.5, 9), 9],
	[Vector2(-20, 48), Vector2(20, 7), 26],
	[Vector2(24, 48), Vector2(22, 7), 28],
	[Vector2(53, 14), Vector2(5, 16), 18],
	[Vector2(52, -20), Vector2(4, 8), 8],
]
## Garden hedges, round the houses and beside the lanes.
const HEDGES: Array[Array] = [
	[Vector2(9.4, 21.8), Vector2(22.4, 20.4)],
	[Vector2(36.4, -8.6), Vector2(39.8, -9.4)],
	[Vector2(38.6, 10.4), Vector2(41.6, 10.0)],
	[Vector2(-41.4, 9.0), Vector2(-42.2, 1.0)],
	[Vector2(28.6, 32.0), Vector2(33.0, 36.0)],
]
## Rock that shows through the turf: model, place, size.
const OUTCROPS: Array[Array] = [
	["outcrop", Vector2(31.4, -37.4), 1.0],
	["outcrop_b", Vector2(35.0, -36.2), 0.8],
	["outcrop_c", Vector2(41.6, -44.6), 1.1],
	["outcrop_c", Vector2(29.2, -32.4), 0.7],
	["outcrop_b", Vector2(43.0, -34.0), 0.9],
	["boulders", Vector2(33.2, -42.0), 0.8],
	["outcrop", Vector2(-43.0, -13.0), 0.8],
]
const WALLS: Array[Array] = [
	[Vector2(-20.4, 21.6), Vector2(-14.0, 21.9)],
	[Vector2(-11.4, 21.6), Vector2(-6.4, 21.0)],
	[Vector2(30.0, -9.8), Vector2(30.8, -16.8)],
	[Vector2(31.8, 7.6), Vector2(31.2, 1.8)],
	[Vector2(-34.0, -6.6), Vector2(-33.2, -13.0)],
]
## Flower borders away from the houses: x, z, turn.
const BEDS: Array[Vector3] = [
	Vector3(-5.0, 7.0, 90.0),
	Vector3(-4.9, 9.3, 95.0),
	Vector3(-0.7, 7.4, 90.0),
	Vector3(8.6, 14.6, 40.0),
	Vector3(2.4, 13.4, -30.0),
	Vector3(-18.4, 11.8, 10.0),
	Vector3(-16.2, 11.6, 5.0),
	Vector3(18.0, 11.0, -8.0),
	Vector3(-9.0, -21.0, 0.0),
	Vector3(-6.8, -21.0, 0.0),
	Vector3(5.0, -20.8, 0.0),
	Vector3(7.2, -20.8, 0.0),
]
const LIGHTER: Dictionary[String, String] = {
	"tree_a": "tree_mid", "tree_b": "tree_mid_b", "tree_tall": "tree_tall_mid", "tree_old": "tree_old_mid"
}
const TREE_NEAR: float = 26.0
const TREE_CLOSE: float = 4.2
const CHUNK: float = 6.0
const LAWN_NEAR: float = 13.0
const LAWN_FAR: float = 38.0

var land: HarbourLand
## Spots that stay open: what he clicks, collects, or walks to.
var keep_clear: Array[Vector2] = []
## model, x and z, size, turn
var trees: Array[Array] = []
var _beds: Array[Vector3] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func plan() -> void:
	_rng.seed = 31
	for row: Array in TREES:
		trees.append([row[0], row[1], row[2], _rng.randf() * 360.0])
	for copse: Array in COPSES:
		var left: int = copse[2]
		for tries: int in 300:
			var way: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf())
			var at: Vector2 = (copse[0] as Vector2) + way * (copse[1] as Vector2)
			if left == 0 or not _free(at, 3.0) or maxf(absf(at.x), absf(at.y)) > 58.0:
				continue
			var dice: float = _rng.randf()
			var kind: String = "tree_a" if dice < 0.35 else ("tree_b" if dice < 0.6 else "tree_tall")
			trees.append([kind, at, _rng.randf_range(0.9, 1.3), _rng.randf() * 360.0])
			left -= 1
	for i: int in 24:
		land.field.tread(HarbourLand.ARM[0].lerp(HarbourLand.ARM[2], i / 23.0), 3.6)
	for key: StringName in HarbourLand.PLOTS:
		if not key in [&"bakery", &"cafe", &"clock"]:
			land.field.tread(land.by_house(key, Vector2(0, 4.0)), 1.6, 0.8)
	_plan_beds()


func _free(at: Vector2, apart: float) -> bool:
	if land.field.edge_of_road(at) < 2.0 or land.field.from_water(at) < 4.0:
		return false
	for tree: Array in trees:
		if at.distance_to(tree[1]) < apart:
			return false
	return true


# --- Things that stand in the way (before the paths are baked) ---------------------------------


func solids(town: HarbourTown) -> void:
	for tree: Array in trees:
		if land.inside(tree[1]):
			_block(town, tree[1], Vector3(0.6, 2.2, 0.6))
	for lamp: Vector2 in LAMPS:
		_block(town, lamp, Vector3(0.2, 3.2, 0.2))
		_prop("lamp", lamp)
	for row: Array in FURNITURE:
		_block(town, row[1], row[3], row[2])
		_prop(row[0], row[1], row[2])
	var ring: PackedVector2Array = PackedVector2Array()
	for k: int in 14:
		ring.append(HarbourLand.POND + Vector2.from_angle(TAU * k / 14.0) * 2.4)
	for k: int in ring.size():
		LandBuild.wall(town._nav, land.field, ring[k], ring[(k + 1) % ring.size()], 0.6, 0.3)
	LandBuild.no_way(town._nav, ring, land.pond_level - 1.0, 3.0)
	for row: Array in OUTCROPS:
		_block(town, row[1], Vector3(1.7, 1.0, 1.2) * float(row[2]))
	for bed: Vector3 in _beds:
		_block(town, Vector2(bed.x, bed.y), Vector3(1.9, 0.9, 0.6), bed.z)
	for bush: Vector3 in HarbourCoast.GORSE:
		_block(town, Vector2(bush.x, bush.y), Vector3(1.2, 1.0, 1.2) * bush.z)
	for row: Array in HEDGES + WALLS:
		var line: PackedVector2Array = PackedVector2Array(row)
		for i: int in line.size() - 1:
			LandBuild.wall(town._nav, land.field, line[i], line[i + 1], 1.0, 0.8)


func _block(town: HarbourTown, at: Vector2, size: Vector3, yaw: float = 0.0) -> void:
	Blocks.hidden_solid(town._nav, land.on(at.x, at.y, size.y / 2.0 - 0.1), size).rotation_degrees.y = yaw


func _prop(model: String, at: Vector2, yaw: float = 0.0, size: float = 1.0) -> MeshInstance3D:
	var inst: MeshInstance3D = Blocks.prop(model, land.on(at.x, at.y), yaw, Vector3.ONE * size)
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(inst)
	return inst


# --- Stones, hedges and plants --------------------------------------------------------------------


func grow() -> void:
	_kerbs()
	_quay()
	_outcrops()
	_hedges()
	_gardens()
	var coast: HarbourCoast = HarbourCoast.new()
	coast.land = land
	coast.things = self
	add_child(coast)
	coast.grow()
	for tree: Array in trees:
		_tree(tree)
	_lawn()
	add_child(_pond())


## Stones along both sides of every street, bending and climbing with it.
func _kerbs() -> void:
	var spots: Array[Transform3D] = []
	for way: LandPath in [land.loop, land.high]:
		for side: float in [-1.0, 1.0]:
			var line: PackedVector2Array = PackedVector2Array()
			for i: int in way.size() + int(way.closed):
				var k: int = i % way.size()
				line.append(way.flat(k) + way.along(k).orthogonal() * side * HarbourLand.STREET)
			var gap: Callable = func(p: Vector2) -> bool: return land.from_street(p) < -0.22
			spots.append_array(_evenly(line, 0.9, gap))
	scatter(self, RealMaterials.mesh("kerb"), spots, 0.0, 60.0)


## The line again in steps of `long`, whatever its own points are, as leaning pieces.
func _evenly(line: PackedVector2Array, long: float, gap: Callable) -> Array[Transform3D]:
	var steps: PackedVector2Array = PackedVector2Array([line[0]])
	for i: int in line.size() - 1:
		while steps[-1].distance_to(line[i + 1]) >= long:
			steps.append(steps[-1].move_toward(line[i + 1], long))
	return LandBuild.row(land.field, steps, long, gap)


func _quay() -> void:
	var spots: Array[Transform3D] = []
	var x: float = HarbourLand.QUAY.x
	while x <= HarbourLand.QUAY.y:
		spots.append(Scenery.at(Vector3(x, 0, HarbourLand.SEA_Z - 0.45)))
		x += 2.0
	scatter(self, RealMaterials.mesh("quay"), spots, 0.0, 120.0)
	for at: float in [-22.0, -9.5, 1.5, 12.0]:
		var bollard: MeshInstance3D = MeshInstance3D.new()
		bollard.mesh = RealMaterials.mesh("bollard")
		bollard.position = Vector3(at, 0.1, HarbourLand.SEA_Z + 0.1)
		add_child(bollard)


## The headland's bones show through the turf.
func _outcrops() -> void:
	for row: Array in OUTCROPS:
		_rock(row[1], row[2], row[0])


func _rock(at: Vector2, size: float, model: String) -> void:
	var rock: MeshInstance3D = MeshInstance3D.new()
	rock.mesh = RealMaterials.mesh(model)
	rock.transform = Scenery.at(land.on(at.x, at.y), _rng.randf() * 360.0, size)
	var up: Vector3 = land.field.normal(at)
	var axis: Vector3 = Vector3.UP.cross(up)
	if axis.length() > 0.01:
		rock.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up) * 0.7) * rock.basis
	rock.position.y = maxf(rock.position.y, HarbourLand.WATER - 0.25) - 0.28 * size
	rock.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(rock)


func _hedges() -> void:
	var spots: Array[Transform3D] = []
	for row: Array in HEDGES:
		spots.append_array(
			LandBuild.row(land.field, PackedVector2Array(row), 2.0, func(_p: Vector2) -> bool: return false)
		)
	# The edge of play is a field hedge wherever no water closes the view.
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in land.rim.size():
		var p: Vector2 = land.rim.flat(i)
		if p.y > -14.0:
			ring.append(p)
	for spot: Transform3D in _evenly(ring, 2.0, func(p: Vector2) -> bool: return p.y < -12.0):
		spots.append(spot)
	add_child(Scenery.scatter("box_hedge", spots))


## Every leaf near him; a lighter copy of the same tree farther away and for the shadow.
func _tree(tree: Array) -> void:
	var near: MeshInstance3D = _model(tree[0], tree)
	near.set_instance_shader_parameter(&"occlude", 2.0)
	near.visibility_range_end = TREE_NEAR
	near.visibility_range_begin = TREE_CLOSE * maxf(float(tree[2]), 0.8)
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow: MeshInstance3D = _model(LIGHTER[tree[0]], tree)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end = 56.0
	var far: MeshInstance3D = _model(LIGHTER[tree[0]], tree)
	far.set_instance_shader_parameter(&"occlude", 2.0)
	far.visibility_range_begin = TREE_NEAR
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _model(model: String, tree: Array) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = RealMaterials.mesh(model)
	inst.transform = Scenery.at(land.on(tree[1].x, tree[1].y, -0.05), tree[3], tree[2])
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(inst)
	return inst


## Mown grass on every lawn he can walk on.
func _lawn() -> void:
	var near: Mesh = RealMaterials.mesh("grass_near")
	var far: Mesh = RealMaterials.mesh("grass_far")
	for cx: int in range(-8, 8):
		for cz: int in range(-8, 7):
			var spots: Array[Transform3D] = []
			for i: int in int(CHUNK * CHUNK * 6.0):
				var p: Vector2 = (Vector2(cx, cz) + Vector2(_rng.randf(), _rng.randf())) * CHUNK
				if not grassy(p):
					continue
				var spot: Transform3D = Scenery.at(
					land.on(p.x, p.y), _rng.randf() * 360.0, _rng.randf_range(0.75, 1.0)
				)
				# Mown in the town, higher on the downs.
				var tall: float = lerpf(0.5, 0.85, smoothstep(6.0, 14.0, land.from_street(p)))
				spots.append(spot.scaled_local(Vector3(1.0, tall, 1.0)))
			scatter(self, near, spots, 0.0, LAWN_NEAR, false)
			scatter(self, far, spots, LAWN_NEAR, LAWN_FAR, false)


func grassy(p: Vector2) -> bool:
	if not land.inside(p) or land.from_paving(p) < 0.1 or land.field.edge_of_road(p) < 0.15:
		return false
	if land.field.from_water(p) < 0.4 or land.field.normal(p).y < 0.76:
		return false
	if p.y < 0.0 and land.field.from_water(p) < 5.0 and p.x < 0.0:
		return false
	for key: StringName in HarbourLand.PLOTS:
		var row: Array = HarbourLand.PLOTS[key]
		var q: Vector2 = (p - (row[0] as Vector2)).rotated(deg_to_rad(row[1])).abs()
		if q.x < (row[2] as Vector2).x - 0.9 and q.y < 2.9:
			return false
	return true


func scatter(
	parent: Node3D, mesh: Mesh, spots: Array[Transform3D], from: float, to: float, shadow: bool = true
) -> void:
	if spots.is_empty():
		return
	var centre: Vector3 = Vector3.ZERO
	for spot: Transform3D in spots:
		centre += spot.origin / spots.size()
	var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
	inst.multimesh = RealVillage.many(mesh, spots, centre)
	inst.position = centre
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_begin = from
		inst.visibility_range_end = to
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(inst)


## Borders under the front walls, along the garden path and round the pond; dry-stone walls where a garden
## meets the street.
func _gardens() -> void:
	var beds: Array[Transform3D] = []
	for bed: Vector3 in _beds:
		beds.append(Scenery.at(land.on(bed.x, bed.y), bed.z))
	scatter(self, RealMaterials.mesh("border"), beds, 0.0, 0.0)
	var stones: Array[Transform3D] = []
	for row: Array in WALLS:
		stones.append_array(
			LandBuild.row(land.field, PackedVector2Array(row), 2.0, func(_p: Vector2) -> bool: return false)
		)
	scatter(self, RealMaterials.mesh("garden_wall"), stones, 0.0, 0.0)


## Where the flower borders lie: x, z and turn. Nothing he looks for or walks to is under one.
func _plan_beds() -> void:
	for key: StringName in [&"mews", &"corner", &"beach", &"cliff", &"garden"]:
		for side: float in [-1.75, 1.75]:
			_bed(land.by_house(key, Vector2(side, 2.75)), HarbourLand.PLOTS[key][1])
	for bed: Vector3 in BEDS:
		_bed(Vector2(bed.x, bed.y), bed.z)


func _bed(at: Vector2, yaw: float) -> void:
	for spot: Vector2 in keep_clear:
		if spot.distance_to(at) < 1.7:
			return
	_beds.append(Vector3(at.x, at.y, yaw))


func _pond() -> Node3D:
	var pond: Node3D = RealEngland.pond(Vector3(HarbourLand.POND.x, land.pond_level, HarbourLand.POND.y))
	for off: Vector3 in [Vector3(-0.8, -0.08, 0.4), Vector3(0.9, -0.08, -0.5)]:
		var duck: Node3D = ModelPainter.load_model("duck")
		duck.position = off
		duck.rotation.y = off.x * 2.0
		pond.add_child(duck)
	return pond
