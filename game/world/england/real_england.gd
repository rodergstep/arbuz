class_name RealEngland
extends Node3D
## The English town in the realistic look, converted corner by corner like RealVillage. The first corner is
## the high street: the bakery and the café with their paved front, the street behind and the harbour.

## Middle (x, z) and half size of every street and every paved place.
const STREETS: Array[Vector4] = [
	Vector4(0, -22, 26.5, 2.5),
	Vector4(0, 22, 26.5, 2.5),
	Vector4(-24, 0, 2.5, 24.5),
	Vector4(24, 0, 2.5, 24.5)
]
const PAVED: Array[Vector4] = [
	Vector4(0, -12.6, 14.2, 7.0),
	Vector4(0, -2.4, 1.8, 4.2),
	Vector4(0, 5.6, 6.5, 6.4),
	Vector4(0, -29.0, 45.0, 4.4),
	# Garden paths and front steps: the toy shop, three houses, the bus stop, the terraces.
	Vector4(-30.4, 10.3, 4.1, 1.9),
	Vector4(-31.0, -10.7, 0.7, 1.2),
	Vector4(-29.3, -10.1, 2.4, 0.6),
	Vector4(31.0, -10.7, 0.7, 1.2),
	Vector4(29.3, -10.1, 2.4, 0.6),
	Vector4(16.0, 15.4, 0.7, 3.4),
	Vector4(28.3, -2.0, 1.2, 2.2),
	Vector4(-1.25, 29.3, 0.8, 4.9),
	Vector4(-1.25, 33.55, 13.9, 0.5),
]
## The terraces' gate in the hedge along the south street (x).
const TERRACE_GATE: float = -1.25
## Street trees: old model name (RealMaterials.REPLACES), place, turn, size.
const TREES: Array[Array] = [
	["oak", Vector3(-17.2, 0, -12.0), 30.0, 1.0],
	["tree", Vector3(17.4, 0, -12.6), 200.0, 1.05],
	["tree", Vector3(0.4, 0, -16.6), 90.0, 0.85],
]
const WATER: Shader = preload("res://game/art/sea.gdshader")
const PAVEMENT: float = 1.3
const SEA_Z: float = -31.0
const CHUNK: float = 6.0
const LAWN: Rect2 = Rect2(-39, -20, 78, 60)
const LAWN_NEAR: float = 13.0
const POND: Vector2 = Vector2(12, -2)

## Says where no grass grows: houses and whatever else the town knows.
var taken: Callable = func(_p: Vector2) -> bool: return false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func ground_mesh() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	# It ends at the quay.
	plane.size = Vector2(92, 46.0 - SEA_Z)
	plane.center_offset = Vector3(0, 0, (46.0 + SEA_Z) / 2.0)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/town_ground.gdshader")
	for set_name: String in ["meadow", "asphalt", "paving"]:
		for map: String in ["albedo", "normal", "orm"]:
			mat.set_shader_parameter(
				StringName("%s_%s" % [set_name, map]), RealMaterials.texture(set_name, map + ".jpg")
			)
	mat.set_shader_parameter(&"dice", RealVillage.dice_image())
	_set_areas(mat, &"streets", &"street_count", STREETS)
	_set_areas(mat, &"paved", &"paved_count", PAVED)
	mat.set_shader_parameter(&"pavement", PAVEMENT)
	plane.material = mat
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = plane
	ground.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	return ground


static func _set_areas(
	mat: ShaderMaterial, area: StringName, count: StringName, rows: Array[Vector4]
) -> void:
	var packed: PackedVector4Array = PackedVector4Array(rows)
	packed.resize(16)
	mat.set_shader_parameter(area, packed)
	mat.set_shader_parameter(count, rows.size())


## The water from the quay to the far coast.
static func sea() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(460, 200)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter(&"dice", RealVillage.dice_image())
	mat.set_shader_parameter(&"shore", SEA_Z)
	plane.material = mat
	var water: MeshInstance3D = MeshInstance3D.new()
	water.mesh = plane
	water.position = Vector3(0, -0.55, SEA_Z - 100.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return water


## A still pond in a ring of rounded stones.
static func pond(at: Vector3) -> Node3D:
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
	mat.shader = WATER
	mat.set_shader_parameter(&"dice", RealVillage.dice_image())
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
	ring.multimesh = RealVillage.many(RealMaterials.mesh("kerb"), spots, Vector3.ZERO)
	ring.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(ring)
	return root


## Metres to the nearest hard surface (negative on it).
static func hard_distance(p: Vector2) -> float:
	var best: float = INF
	for area: Vector4 in STREETS:
		best = minf(best, _box(p, area) - PAVEMENT)
	for area: Vector4 in PAVED:
		best = minf(best, _box(p, area))
	return best


static func _box(p: Vector2, area: Vector4) -> float:
	return maxf(absf(p.x - area.x) - area.z, absf(p.y - area.y) - area.w)


## A clipped hedge along the town's west, east and south edges, lower in the south, where the camera
## looks over it.
static func hedge_ring() -> Node3D:
	var spots: Array[Transform3D] = []
	var at: float = SEA_Z + 1.5
	while at < 39.5:
		for side: float in [-39.5, 39.5]:
			spots.append(Scenery.at(Vector3(side, 0, at), 90.0 if side > 0.0 else 270.0))
		at += 2.0
	at = -38.5
	while at < 39.0:
		var low: Transform3D = Scenery.at(Vector3(at, 0, 39.6), 0.0 if int(at) % 4 == 0 else 180.0)
		spots.append(low.scaled_local(Vector3(1, 0.72, 1)))
		at += 2.0
	return Scenery.scatter("box_hedge", spots)


## A building that steps aside (fades) whenever it stands between the camera and him.
static func step_aside(shop: MeshInstance3D) -> void:
	var clear: ShopClear = ShopClear.new()
	shop.add_child(clear)


## What the corner adds that he walks round (before the navigation is baked).
static func add_solids(nav: Node3D, town: Node3D) -> void:
	Scenery.solid(nav, town, "cafe_table", Vector3(10.4, 0, -6.6), 20.0, Vector3(2.0, 1.0, 0.8))
	Scenery.solid(nav, town, "cafe_table", Vector3(3.6, 0, -9.4), -35.0, Vector3(2.0, 1.0, 0.8))
	for tree: Array in TREES:
		Scenery.solid(nav, town, tree[0], tree[1], tree[2], Vector3(0.6, 2, 0.6), tree[3])


func _ready() -> void:
	_rng.seed = 21
	_kerbs()
	_quay()
	_lawn()


func _kerbs() -> void:
	var spots: Array[Transform3D] = []
	for half: Vector2 in [Vector2(26.5, 24.5), Vector2(21.5, 19.5)]:
		for side: float in [-1.0, 1.0]:
			_row(spots, Vector3(-half.x, 0, side * half.y), Vector3(half.x, 0, side * half.y))
			_row(spots, Vector3(side * half.x, 0, -half.y), Vector3(side * half.x, 0, half.y))
	_scatter(RealMaterials.mesh("kerb"), spots, 0.0, 60.0)


## Stones end to end from a to b, each a little different.
func _row(spots: Array[Transform3D], a: Vector3, b: Vector3) -> void:
	var count: int = roundi(a.distance_to(b) / 0.9)
	var yaw: float = 0.0 if absf(b.x - a.x) > absf(b.z - a.z) else 90.0
	for i: int in count:
		var spot: Transform3D = Scenery.at(a.lerp(b, (i + 0.5) / count), yaw + _rng.randf_range(-0.4, 0.4))
		spot.origin.y = _rng.randf_range(-0.004, 0.004)
		spots.append(spot)


func _quay() -> void:
	var spots: Array[Transform3D] = []
	var x: float = -45.0
	while x <= 45.0:
		spots.append(Scenery.at(Vector3(x, 0, SEA_Z)))
		x += 2.0
	_scatter(RealMaterials.mesh("quay"), spots, 0.0, 90.0)
	for spot: Vector3 in [Vector3(-9.5, 0.1, SEA_Z + 0.5), Vector3(1.5, 0.1, SEA_Z + 0.5)]:
		var bollard: MeshInstance3D = MeshInstance3D.new()
		bollard.mesh = RealMaterials.mesh("bollard")
		bollard.position = spot
		add_child(bollard)


## Mown grass: the village's blades, cut short.
func _lawn() -> void:
	var near: Mesh = RealMaterials.mesh("grass_near")
	var far: Mesh = RealMaterials.mesh("grass_far")
	var x: float = LAWN.position.x
	while x < LAWN.end.x:
		var z: float = LAWN.position.y
		while z < LAWN.end.y:
			var spots: Array[Transform3D] = []
			for i: int in int(CHUNK * CHUNK * 6.0):
				var p: Vector2 = Vector2(x, z) + Vector2(_rng.randf(), _rng.randf()) * CHUNK
				var edge: float = hard_distance(p)
				if edge < 0.10 or p.distance_to(POND) < 2.8 or taken.call(p):
					continue
				var spot: Transform3D = Scenery.at(
					Vector3(p.x, 0, p.y), _rng.randf() * 360.0, _rng.randf_range(0.75, 1.0)
				)
				spots.append(spot.scaled_local(Vector3(1.0, 0.5, 1.0)))
			_scatter(near, spots, 0.0, LAWN_NEAR, false)
			_scatter(far, spots, LAWN_NEAR, 38.0, false)
			z += CHUNK
		x += CHUNK


func _scatter(mesh: Mesh, spots: Array[Transform3D], from: float, to: float, shadow: bool = true) -> void:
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
	add_child(inst)


## Behind the shops the play camera stands inside them. Then the shop fades out and leaves its shadow.
class ShopClear:
	extends Node
	const FADE: float = 0.25
	var _box: AABB
	var _shop: MeshInstance3D
	var _gone: float = 0.0

	func _ready() -> void:
		_shop = get_parent()
		_box = _shop.get_aabb().grow(0.3)

	func _process(delta: float) -> void:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera == null:
			return
		var back: Transform3D = _shop.global_transform.affine_inverse()
		var eye: Vector3 = back * camera.global_position
		var focus: Vector3 = back * PlayCamera.focus
		var hides: bool = _box.has_point(eye) or _box.intersects_segment(eye, focus) != null
		var goal: float = 1.0 if hides else 0.0
		if is_equal_approx(goal, _gone):
			return
		_gone = move_toward(_gone, goal, delta / FADE)
		_shop.transparency = _gone
		_shop.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if _gone >= 1.0
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)
