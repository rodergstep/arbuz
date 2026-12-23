class_name HarbourThings
extends Node3D
## What stands and grows in the English harbour town: kerbs and the quay's stones, lamps, benches, hedges,
## trees and the mown lawn, all on HarbourLand's ground. Tall things keep off the south side of the streets,
## where the play camera would look through them.

## Street furniture: model, place, turn, the box he walks round.
const FURNITURE: Array[Array] = [
	["phone_box", Vector2(16.4, -31.0), 180.0, Vector3(1.1, 2.6, 1.1)],
	["post_box", Vector2(-15.6, -6.3), 180.0, Vector3(0.7, 1.4, 0.7)],
	["bench", Vector2(4.8, 14.6), 180.0, Vector3(1.8, 0.8, 0.6)],
	["bench", Vector2(-9.9, 0.4), 270.0, Vector3(1.8, 0.8, 0.6)],
	["bench", Vector2(5.4, 32.6), 180.0, Vector3(1.8, 0.8, 0.6)],
	["bench", Vector2(36.6, -44.0), 180.0, Vector3(1.8, 0.8, 0.6)],
	["cafe_table", Vector2(10.4, -3.4), 20.0, Vector3(2.0, 1.0, 0.8)],
	["cafe_table", Vector2(4.8, -4.4), -35.0, Vector3(2.0, 1.0, 0.8)],
	["planter", Vector2(-12.2, 0.4), 0.0, Vector3(2.0, 0.6, 0.6)],
	["planter", Vector2(5.2, -6.6), 0.0, Vector3(2.0, 0.6, 0.6)],
	["tractor", Vector2(42.6, 18.4), 200.0, Vector3(2.2, 2, 3.2)],
]
## Trees: model, place, size.
const TREES: Array[Array] = [
	["tree_b", Vector2(-14.6, -16.4), 0.75],
	["tree_a", Vector2(13.6, -16.4), 0.8],
	["tree_a", Vector2(4.6, -17.8), 0.7],
	["tree_b", Vector2(22.4, 13.6), 0.75],
	["tree_old", Vector2(-43.6, -4.4), 1.0],
	["tree_b", Vector2(-43.4, 9.0), 1.0],
	["tree_tall", Vector2(-44.4, 20.0), 1.1],
	["tree_b", Vector2(41.4, -13.4), 0.9],
	["tree_tall", Vector2(43.4, 0.4), 1.05],
	["tree_a", Vector2(44.0, 11.0), 0.9],
	["tree_b", Vector2(31.0, -23.4), 0.7],
	["tree_old", Vector2(37.4, 16.8), 0.7],
	["tree_a", Vector2(-36.8, 20.2), 0.62],
	["tree_a", Vector2(-32.4, 22.8), 0.58],
	["tree_b", Vector2(-41.0, 14.6), 0.6],
	["tree_a", Vector2(-29.0, 31.0), 0.75],
	["tree_b", Vector2(22.6, 30.2), 0.75],
	["tree_a", Vector2(-16.4, 16.4), 0.6],
]
## Copses on the downs round the town: middle, half size, how many.
const COPSES: Array[Array] = [
	[Vector2(-53, 24), Vector2(5, 14), 16],
	[Vector2(-52, -4), Vector2(4.5, 9), 9],
	[Vector2(-20, 51), Vector2(20, 5), 24],
	[Vector2(24, 51), Vector2(22, 5), 26],
	[Vector2(53, 14), Vector2(5, 16), 18],
	[Vector2(52, -20), Vector2(4, 8), 8],
]
## Garden hedges, round the houses and beside the lanes.
const HEDGES: Array[Array] = [
	[Vector2(-41.8, -6.0), Vector2(-41.2, -14.0)],
	[Vector2(-37.8, 6.0), Vector2(-36.8, 0.4)],
	[Vector2(-36.6, 0.2), Vector2(-31.8, -0.6)],
	[Vector2(38.0, -4.6), Vector2(41.6, 1.6)],
	[Vector2(39.6, 14.6), Vector2(43.6, 14.2)],
	[Vector2(28.6, 32.0), Vector2(33.0, 36.0)],
	[Vector2(9.4, 37.0), Vector2(17.6, 35.8)],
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
	[Vector2(-34.6, -13.0), Vector2(-39.0, -15.0)],
	[Vector2(34.4, -19.6), Vector2(40.2, -20.2)],
	[Vector2(33.8, -14.6), Vector2(39.6, -15.0)],
	[Vector2(34.0, -6.9), Vector2(40.6, -8.0)],
	[Vector2(40.4, 6.6), Vector2(43.8, 6.8)],
	[Vector2(-21.6, 36.0), Vector2(-9.6, 36.6)],
	[Vector2(-24.4, 33.4), Vector2(-21.8, 35.8)],
]
## Flower borders away from the houses: x, z, turn.
const BEDS: Array[Vector3] = [
	Vector3(1.0, 8.9, 100.0),
	Vector3(2.4, 17.2, 90.0),
	Vector3(-1.9, 15.6, 70.0),
	Vector3(-17.2, 13.2, 28.0),
	Vector3(-10.4, -21.0, 0.0),
	Vector3(-8.2, -21.0, 0.0),
	Vector3(-0.8, -20.6, 0.0),
	Vector3(1.4, -20.4, 0.0),
	Vector3(9.4, -20.8, 0.0),
	Vector3(11.6, -21.0, 0.0),
	Vector3(20.6, 8.4, -20.0),
	Vector3(-28.0, 33.0, 40.0),
]
## Raised beds of the allotments: x, z, turn.
const VEG: Array[Vector3] = [
	Vector3(-16.6, 34.6, 4.0),
	Vector3(-14.0, 34.8, 4.0),
	Vector3(-11.4, 35.0, 4.0),
	Vector3(-6.6, 35.0, -8.0),
	Vector3(-4.0, 34.6, -8.0),
	Vector3(-1.4, 34.2, -10.0),
	Vector3(3.4, 28.6, -8.0),
	Vector3(6.0, 28.2, -8.0),
	Vector3(8.6, 27.8, -8.0),
	Vector3(7.4, 32.8, -6.0),
	Vector3(36.8, -10.6, 5.0),
	Vector3(36.6, -12.4, 5.0),
	Vector3(-34.6, 0.8, 100.0),
]
## Sheds in the gardens, beach huts on the quay: model, place, turn.
const HUTS: Array[Array] = [
	["hut_red", Vector2(-20.6, 34.2), 30.0],
	["hut_blue", Vector2(12.6, 27.4), -10.0],
	["hut_yellow", Vector2(38.6, -17.4), -40.0],
	["hut_red", Vector2(39.6, 9.0), -80.0],
	["hut_blue", Vector2(-40.6, 5.0), 70.0],
	["hut_blue", Vector2(-20.4, -31.9), 0.0],
	["hut_yellow", Vector2(-17.9, -31.9), 0.0],
	["hut_red", Vector2(-15.4, -31.9), 0.0],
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
var lamps: Array[Vector2] = []
var _beds: Array[Vector3] = []
## Dry-stone wall along the top of the upper street, one piece each.
var _top_wall: PackedVector2Array = PackedVector2Array()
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
	for key: StringName in land.plots:
		if land.from_paving(land.by_house(key, Vector2(0, 4.0))) > 0.6:
			land.field.tread(land.by_house(key, Vector2(0, 4.0)), 1.6, 0.8)
	_plan_beds()
	_plan_lamps()
	_plan_top_wall()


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
			solid(tree[0], tree[1], tree[3], tree[2])
	for lamp: Vector2 in lamps:
		solid("lamp", lamp)
		SeeThrough.watch(_prop("lamp", lamp))
	for row: Array in FURNITURE:
		solid(row[0], row[1], row[2])
		var thing: MeshInstance3D = _prop(row[0], row[1], row[2])
		if thing.get_aabb().size.y > 1.6:
			SeeThrough.watch(thing)
	var ring: PackedVector2Array = PackedVector2Array()
	for k: int in 14:
		ring.append(HarbourLand.POND + Vector2.from_angle(TAU * k / 14.0) * 2.4)
	for k: int in ring.size():
		LandBuild.fence(town._nav, land.field, ring[k], ring[(k + 1) % ring.size()], 0.6, 0.3)
	LandBuild.no_way(town._nav, ring, land.pond_level - 1.0, 3.0)
	for bed: Vector3 in VEG:
		solid("veg_bed", Vector2(bed.x, bed.y), bed.z)
	for row: Array in HUTS:
		_block(town, row[1], Vector3(2.0, 2.2, 1.8), row[2])
		SeeThrough.watch(_prop(row[0], row[1], 180.0 + float(row[2])))
	for bush: Vector3 in HarbourCoast.GORSE:
		solid("gorse", Vector2(bush.x, bush.y), 0.0, bush.z)


## The solid shape of a model that stands here (Solids).
func solid(model: String, at: Vector2, yaw: float = 0.0, size: float = 1.0) -> void:
	Solids.fill(self, model, [Scenery.at(land.on(at.x, at.y), yaw, size)])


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
		Solids.attach(bollard, "bollard")


## The headland's bones show through the turf.
func _outcrops() -> void:
	for row: Array in OUTCROPS:
		_rock(row[1], row[2], row[0])


func _rock(at: Vector2, size: float, model: String) -> void:
	var rock: MeshInstance3D = MeshInstance3D.new()
	rock.mesh = RealMaterials.mesh(model)
	rock.transform = Scenery.at(land.on(at.x, at.y), _rng.randf() * 360.0, size)
	Solids.fill(self, model, [rock.transform])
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
	for key: StringName in land.plots:
		var row: Array = land.plots[key]
		var q: Vector2 = (p - (row[0] as Vector2)).rotated(deg_to_rad(row[1])).abs()
		if q.x < (row[2] as Vector2).x + 0.1 and q.y < 2.7:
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
	inst.multimesh = GroundLook.many(mesh, spots, centre)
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
	stones.append_array(_evenly(_top_wall, 2.0, _gate))
	scatter(self, RealMaterials.mesh("garden_wall"), stones, 0.0, 0.0)
	Solids.fill(self, "garden_wall", stones)
	var veg: Array[Transform3D] = []
	for bed: Vector3 in VEG:
		veg.append(_leaning(bed))
	scatter(self, RealMaterials.mesh("veg_bed"), veg, 0.0, 0.0)
	var treads: Array[Transform3D] = []
	for line: Array[Vector2] in [HarbourLand.STAIRS, HarbourLand.GARDEN_WAY]:
		treads.append_array(_treads(line))
	scatter(self, RealMaterials.mesh("stone_step"), treads, 0.0, 0.0)


## Lying on the ground as it slopes there.
func _leaning(bed: Vector3) -> Transform3D:
	var spot: Transform3D = Scenery.at(land.on(bed.x, bed.y), bed.z)
	var up: Vector3 = land.field.normal(Vector2(bed.x, bed.y))
	var axis: Vector3 = Vector3.UP.cross(up)
	if axis.length() > 0.01:
		spot.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * spot.basis
	return spot


## Stone steps wherever a way climbs steeply: one for every 15 cm of height.
func _treads(line: Array[Vector2]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var way: LandPath = LandPath.lay(PackedVector2Array(line), 0.5)
	var last: float = land.field.height(way.flat(0))
	for i: int in way.size() - 1:
		for k: int in 20:
			var p: Vector2 = way.flat(i).lerp(way.flat(i + 1), k / 20.0)
			var h: float = land.field.height(p)
			if absf(h - last) < 0.15 or land.from_paving(p) < 0.25:
				continue
			last = h
			if land.field.normal(p).y < 0.992:
				out.append(
					Scenery.at(
						land.on(p.x, p.y, 0.02),
						rad_to_deg(-way.along(i).angle()) + (90.0 if out.size() % 2 == 0 else -90.0)
					)
				)
	return out


## Where the flower borders lie: x, z and turn. Nothing he looks for or walks to is under one.
func _plan_beds() -> void:
	for key: StringName in [&"beach", &"garden", &"toys", &"row_east", &"upper_1"]:
		for side: float in [-1.75, 1.75]:
			_bed(land.by_house(key, Vector2(side, 2.75)), land.plots[key][1])
	for bed: Vector3 in BEDS:
		_bed(Vector2(bed.x, bed.y), bed.z)


## A lamp every 17 m, on this side of the street and then on that one.
func _plan_lamps() -> void:
	for way: LandPath in [land.loop, land.high]:
		var side: float = 1.0
		for i: int in range(9, way.size() - 6, 17):
			var out: Vector2 = way.along(i).orthogonal() * side * (way.half[i] + 1.05)
			side = -side
			# Never between the camera and the street.
			if out.y > 0.35 * out.length():
				out = -out
			var at: Vector2 = way.flat(i) + out
			var free: bool = land.from_street(at) > 0.5
			for spot: Vector2 in keep_clear:
				free = free and spot.distance_to(at) > 1.3
			for path: LandPath in land.ways.slice(2):
				free = free and path.flat(path.nearest(at)).distance_to(at) > 1.6
			# Nor between it and somebody who walks a street behind it.
			for street: LandPath in [land.loop, land.high]:
				for p: Vector3 in street.points:
					free = free and not (absf(p.x - at.x) < 0.7 and at.y - p.z > 0.5 and at.y - p.z < 11.0)
			if free:
				lamps.append(at)


func _plan_top_wall() -> void:
	for i: int in land.loop.size():
		var out: Vector2 = land.loop.along(i).orthogonal()
		if out.y < 0.0:
			out = -out
		var p: Vector2 = land.loop.flat(i) + out * 4.4
		if land.loop.flat(i).y > 19.0 and out.y > 0.35 and p.x < 27.0:
			_top_wall.append(p)


## Where a path or a gate leaves the top wall open.
func _gate(p: Vector2) -> bool:
	for path: LandPath in land.ways.slice(2):
		if path.flat(path.nearest(p)).distance_to(p) < 2.1:
			return true
	return land.from_paving(p) < 0.1


func _bed(at: Vector2, yaw: float) -> void:
	if minf(land.from_paving(at), land.field.edge_of_road(at)) < 0.35:
		return
	for spot: Vector2 in keep_clear:
		if spot.distance_to(at) < 1.7:
			return
	_beds.append(Vector3(at.x, at.y, yaw))


func _pond() -> Node3D:
	var pond: Node3D = _pond_water(Vector3(HarbourLand.POND.x, land.pond_level, HarbourLand.POND.y))
	for off: Vector3 in [Vector3(-0.8, -0.08, 0.4), Vector3(0.9, -0.08, -0.5)]:
		var duck: Node3D = Models.make("duck")
		duck.position = off
		duck.rotation.y = off.x * 2.0
		pond.add_child(duck)
	return pond


## A still pond in a ring of rounded stones.
static func _pond_water(at: Vector3) -> Node3D:
	const RADIUS: float = 2.5
	const STONES: int = 18
	var root: Node3D = Node3D.new()
	root.position = at
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = RADIUS
	disc.bottom_radius = RADIUS
	disc.height = 0.05
	disc.radial_segments = 40
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/sea.gdshader")
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"pond", Vector4(at.x, at.z, RADIUS, 0))
	mat.set_shader_parameter(&"deep", Color(0.27, 0.40, 0.36))
	mat.set_shader_parameter(&"shallow", Color(0.48, 0.56, 0.42))
	disc.material = mat
	var water: MeshInstance3D = MeshInstance3D.new()
	water.mesh = disc
	water.position.y = 0.04
	root.add_child(water)
	var spots: Array[Transform3D] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 6
	for i: int in STONES:
		var turn: float = TAU * i / STONES
		var spot: Transform3D = Transform3D(Basis(Vector3.UP, PI / 2.0 - turn), Vector3.ZERO)
		spot.origin = Vector3(cos(turn), 0, sin(turn)) * (RADIUS + rng.randf_range(0.02, 0.07))
		spots.append(spot.scaled_local(Vector3(1.02, rng.randf_range(2.6, 3.2), 2.5)))
	var ring: MultiMeshInstance3D = MultiMeshInstance3D.new()
	ring.multimesh = GroundLook.many(RealMaterials.mesh("kerb"), spots, Vector3.ZERO)
	ring.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(ring)
	return root
