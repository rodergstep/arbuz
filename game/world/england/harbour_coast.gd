class_name HarbourCoast
extends Node3D
## The harbour's edge: crags along the headland, the breakwater's blocks with the lighthouse at its end,
## moored boats, and what grows in the salt wind.

const LIGHTHOUSE: Vector2 = Vector2(8.6, -52.4)
## Standing rock: model, place, which way its long side turns, size.
const CRAGS: Array[Array] = [
	["crag_b", Vector2(21.0, -35.4), 60.0, 0.75],
	["crag_a", Vector2(22.6, -39.4), 72.0, 0.85],
	["crag_b", Vector2(24.0, -43.0), 60.0, 1.0],
	["crag_a", Vector2(27.6, -47.0), 40.0, 1.0],
	["crag_b", Vector2(32.0, -50.2), 25.0, 1.1],
	["crag_a", Vector2(37.6, -51.4), 5.0, 1.0],
	["crag_a", Vector2(44.4, -49.6), -35.0, 1.1],
	["crag_b", Vector2(49.4, -43.4), -60.0, 1.2],
	["crag_a", Vector2(53.0, -36.0), -60.0, 1.0],
	["crag_a", Vector2(56.4, -52.0), 20.0, 1.2],
	["crag_b", Vector2(60.8, -54.6), 80.0, 0.8],
	["crag_b", Vector2(-55.0, -27.4), 15.0, 0.9],
]
const GORSE: Array[Vector3] = [
	Vector3(29.4, -34.6, 1.0),
	Vector3(31.0, -35.4, 0.8),
	Vector3(35.0, -34.4, 1.1),
	Vector3(43.0, -37.4, 1.0),
	Vector3(43.6, -41.0, 0.9),
	Vector3(34.4, -45.6, 0.9),
	Vector3(31.6, -31.8, 0.7),
	Vector3(42.4, -27.4, 1.1),
	Vector3(41.0, -25.8, 0.8),
	Vector3(-43.6, -10.6, 1.0),
	Vector3(-42.4, -11.6, 0.7),
	Vector3(-43.4, 26.0, 1.0),
	Vector3(43.0, 24.6, 0.9),
]
const BOATS: Array[Vector3] = [
	Vector3(-16.4, -36.6, 100.0), Vector3(7.4, -37.4, 70.0), Vector3(12.8, -42.0, 130.0)
]

var land: HarbourLand
var things: HarbourThings
var _drift: FastNoiseLite = TownLand._noise(41, 0.11)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func grow() -> void:
	_rng.seed = 77
	_breakwater()
	_crags()
	_bushes()
	_flowers()
	_boats()
	_far_shore()


func _place(model: String, at: Vector3, yaw: float, size: float) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = RealMaterials.mesh(model)
	inst.transform = Scenery.at(at, yaw, size)
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(inst)
	return inst


## Blocks tumbled against both sides of the breakwater, big ones at the water, small ones above.
func _breakwater() -> void:
	var spots: Array[Array] = [[], [], []]
	for i: int in HarbourLand.ARM.size() - 1:
		var a: Vector2 = HarbourLand.ARM[i]
		var b: Vector2 = HarbourLand.ARM[i + 1]
		var count: int = roundi(a.distance_to(b) / 1.15)
		for k: int in count:
			for side: float in [-1.0, 1.0]:
				for tier: int in 2:
					var out: float = [2.5, 1.35][tier] + _rng.randf_range(-0.25, 0.25)
					var p: Vector2 = a.lerp(b, (k + _rng.randf()) / count)
					_lay(spots, p + (b - a).normalized().orthogonal() * side * out, [1.0, 0.62][tier])
	var end: Vector2 = HarbourLand.ARM[-1]
	for k: int in 9:
		_lay(spots, end + Vector2.from_angle(PI * (0.55 + 0.9 * k / 8.0)) * 2.4, 1.0)
	# The same blocks where the quay meets the headland and at the foot of the crags.
	for k: int in 12:
		var t: float = k / 11.0
		_lay(spots, Vector2(18.6, -34.0).lerp(Vector2(24.6, -45.0), t) + Vector2(-1.2, 0.0), 0.8)
	for i: int in 3:
		var list: Array[Transform3D] = []
		list.assign(spots[i])
		things.scatter(self, RealMaterials.mesh(["armour_a", "armour_b", "armour_c"][i]), list, 0.0, 0.0)
	_place("lighthouse", land.on(LIGHTHOUSE.x, LIGHTHOUSE.y, 0.3), 160.0, 1.0)


func _lay(spots: Array[Array], at: Vector2, size: float) -> void:
	var s: float = size * _rng.randf_range(0.8, 1.15)
	var pos: Vector3 = land.on(at.x, at.y)
	pos.y = maxf(pos.y, HarbourLand.WATER - 0.35) - 0.12 * s
	var spot: Transform3D = Scenery.at(pos, _rng.randf() * 360.0, s)
	spot.basis = Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25)) * spot.basis
	spots[_rng.randi() % 3].append(spot)


func _crags() -> void:
	for row: Array in CRAGS:
		var at: Vector2 = row[1]
		var foot: float = maxf(land.field.height(at), HarbourLand.WATER)
		foot = minf(foot, HarbourLand.WATER + 1.6)
		_place(row[0], Vector3(at.x, foot - 0.3, at.y), row[2], row[3])
		if land.inside(at):
			var body: StaticBody3D = Blocks.hidden_solid(
				self, land.on(at.x, at.y, 1.0), Vector3(3.6, 3.0, 2.0) * float(row[3])
			)
			body.rotation_degrees.y = row[2]


func _bushes() -> void:
	for bush: Vector3 in GORSE:
		_place("gorse", land.on(bush.x, bush.y, -0.05), _rng.randf() * 360.0, bush.z)


## Sea pinks on the headland and above the beach, daisies and long grass where nobody mows.
func _flowers() -> void:
	var pinks: Array[Transform3D] = []
	var daisies: Array[Transform3D] = []
	var tall: Array[Transform3D] = []
	for i: int in 5200:
		var p: Vector2 = Vector2(_rng.randf_range(-46, 47), _rng.randf_range(-50, 38))
		if not things.grassy(p) or land.from_street(p) < 4.0:
			continue
		var spot: Transform3D = Scenery.at(
			land.on(p.x, p.y), _rng.randf() * 360.0, _rng.randf_range(0.8, 1.25)
		)
		var patch: float = _drift.get_noise_2d(p.x, p.y)
		if p.y < -26.0 and p.x > 20.0:
			if patch > 0.0:
				pinks.append(spot)
			elif i % 3 == 0:
				tall.append(spot)
		elif land.from_street(p) > 8.0:
			if patch > 0.12:
				daisies.append(spot)
			elif i % 2 == 0:
				tall.append(spot)
	for row: Array in [["thrift", pinks, 30.0], ["daisies", daisies, 26.0], ["grass_tall", tall, 24.0]]:
		var by_cell: Dictionary[Vector2i, Array] = {}
		for spot: Transform3D in row[1]:
			var cell: Vector2i = Vector2i((Vector2(spot.origin.x, spot.origin.z) / 12.0).floor())
			by_cell.get_or_add(cell, []).append(spot)
		for cell: Vector2i in by_cell:
			var list: Array[Transform3D] = []
			list.assign(by_cell[cell])
			things.scatter(self, RealMaterials.mesh(row[0]), list, 0.0, row[2], false)


func _boats() -> void:
	for boat: Vector3 in BOATS:
		_place("boat", Vector3(boat.x, HarbourLand.WATER - 0.05, boat.y), boat.z, 1.0)


## Woods and a fishing village across the bay, too far away to be more than shapes.
func _far_shore() -> void:
	var woods: Array[Transform3D] = []
	var homes: Array[Transform3D] = []
	for i: int in 2600:
		var p: Vector2 = Vector2(_rng.randf_range(-170, 170), _rng.randf_range(-236, -184))
		var h: float = land.far_ground(p)
		if h < HarbourLand.WATER + 1.4:
			continue
		var town: float = Vector2((p.x + 46.0) / 3.0, p.y + 200.0).length()
		if town < 9.0 and h < 6.0:
			if homes.size() < 22 and i % 3 == 0:
				homes.append(Scenery.at(Vector3(p.x, h - 0.3, p.y), _rng.randf_range(150, 210), 1.15))
		elif _drift.get_noise_2d(p.x * 0.28, p.y * 0.4) > 0.20 or i % 14 == 0:
			woods.append(
				Scenery.at(Vector3(p.x, h - 0.4, p.y), _rng.randf() * 360.0, _rng.randf_range(0.9, 1.7))
			)
	things.scatter(self, RealMaterials.mesh("tree_speck"), woods, 0.0, 0.0, false)
	things.scatter(self, RealMaterials.mesh("town_e"), homes, 0.0, 0.0, false)
