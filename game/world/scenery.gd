class_name Scenery
extends RefCounted
## Helpers that dress a town: many copies of a model as one MultiMesh (a few draw calls for a
## whole field or row), props with a collision box, and the far backdrop (hills and fields
## beyond the edge, so the world never ends at a bare horizon).

## Leaf tones of the tree and oak models (light, mid, dark): all sway in the wind.
const TREE_LEAVES: Array[Color] = [Color(0.46, 0.72, 0.38), Color(0.32, 0.60, 0.34), Color(0.22, 0.46, 0.28)]
const OAK_LEAVES: Array[Color] = [Color(0.38, 0.62, 0.32), Color(0.24, 0.48, 0.26), Color(0.16, 0.36, 0.22)]

const CHUNK: float = 16.0

## Low, thin plants: hundreds of tiny shadows cost more than all the houses and add nothing.
const NO_SHADOW: Array[String] = ["poppies", "wheat", "flower_bed"]
## Models that fade out where they stand between the camera and the hero (see painted.gdshader).
const OCCLUDERS: Array[String] = [
	"tree", "oak", "cherry_tree", "willow", "poplar", "hedge", "bush", "sunflower"
]


## Many copies of a model as MultiMeshes (a few draw calls, whatever the count), one for each square
## of CHUNK metres, so the parts of the town he doesn't see cost nothing.
static func scatter(
	model_name: String, spots: Array[Transform3D], sway_colors: Array[Color] = [], sway: float = 0.06
) -> Node3D:
	var chunks: Dictionary[Vector2i, Array] = {}
	for spot: Transform3D in spots:
		var cell: Vector2i = Vector2i(floori(spot.origin.x / CHUNK), floori(spot.origin.z / CHUNK))
		if not chunks.has(cell):
			chunks[cell] = []
		chunks[cell].append(spot)
	var root: Node3D = Node3D.new()
	var mesh: Mesh = ModelPainter.merged_mesh(model_name, sway_colors, sway)
	for cell: Vector2i in chunks:
		var here: Array = chunks[cell]
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = here.size()
		for i: int in here.size():
			mm.set_instance_transform(i, here[i])
		var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
		inst.multimesh = mm
		# Too small or too loose to bounce light: in the light grid they only cost time.
		inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if NO_SHADOW.has(model_name):
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if OCCLUDERS.has(model_name):
			inst.set_instance_shader_parameter(&"occlude", 1.0)
		root.add_child(inst)
		Solids.fill(root, model_name, Array(here, TYPE_TRANSFORM3D, &"", null))
	return root


## A transform at pos, turned yaw degrees, scaled.
static func at(pos: Vector3, yaw_deg: float = 0.0, scale_by: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * scale_by), pos)


## Spots on a grid inside rect (x/z), with a little random jitter, turn and size.
static func field(rect: Rect2, step: float, seed_value: int, jitter: float = 0.3) -> Array[Transform3D]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array[Transform3D] = []
	var x: float = rect.position.x
	while x <= rect.end.x:
		var z: float = rect.position.y
		while z <= rect.end.y:
			var p: Vector3 = Vector3(
				x + rng.randf_range(-jitter, jitter), 0, z + rng.randf_range(-jitter, jitter)
			)
			spots.append(at(p, rng.randf_range(0, 360), rng.randf_range(0.85, 1.15)))
			z += step
		x += step
	return spots


## `count` random spots inside rect (x/z) where blocked(Vector2) is false.
static func loose(rect: Rect2, count: int, blocked: Callable, seed_value: int) -> Array[Transform3D]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array[Transform3D] = []
	var tries: int = 0
	while spots.size() < count and tries < count * 6:
		tries += 1
		var p: Vector2 = Vector2(
			rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y)
		)
		if not blocked.call(p):
			spots.append(at(Vector3(p.x, 0, p.y), rng.randf_range(0, 360), rng.randf_range(0.8, 1.2)))
	return spots


## A wicker fence round a square, `edge` metres out; open where a river (at x) flows through.
static func fence_ring(edge: float, river_x: float) -> Node3D:
	var spots: Array[Transform3D] = []
	var x: float = -edge + 1.0
	while x < edge:
		if absf(x - river_x) > 2.5:
			spots.append(Transform3D(Basis(), Vector3(x, 0, -edge)))
			spots.append(Transform3D(Basis(), Vector3(x, 0, edge)))
		spots.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-edge, 0, x)))
		spots.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(edge, 0, x)))
		x += 2.0
	return scatter("fence", spots)


## A model placed with its collision: its own shape from Solids, or else a box (trunk, wall). The box is
## measured on the model and turns with it.
static func solid(
	nav: Node3D,
	parent: Node3D,
	model_name: String,
	pos: Vector3,
	yaw_deg: float,
	box: Vector3,
	scale_by: float = 1.0,
	sway_colors: Array[Color] = []
) -> void:
	if Solids.has(model_name):
		Solids.fill(nav, model_name, [at(pos, yaw_deg, scale_by)])
	else:
		Blocks.hidden_solid(nav, pos + Vector3(0, box.y / 2.0, 0), box).rotation_degrees.y = yaw_deg
	parent.add_child(Blocks.prop(model_name, pos, yaw_deg, Vector3.ONE * scale_by, sway_colors))


## Low rolling hills and fields all round, outside the play area (no collision).
static func backdrop(parent: Node3D, hill_colors: Array, field_colors: Array, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	# Flat fields in a patchwork ring just outside the edge.
	for i: int in 28:
		var a: float = TAU * i / 28.0
		var r: float = rng.randf_range(52.0, 62.0)
		var size: Vector3 = Vector3(rng.randf_range(14, 22), 0.1, rng.randf_range(10, 16))
		var patch: MeshInstance3D = Blocks.mesh(BoxMesh.new(), field_colors[i % field_colors.size()] as Color)
		(patch.mesh as BoxMesh).size = size
		patch.position = Vector3(cos(a) * r, -0.05, sin(a) * r)
		patch.rotation.y = -a
		parent.add_child(patch)
	# Soft hills further out.
	for i: int in 22:
		var a: float = TAU * (i + rng.randf()) / 22.0
		var r: float = rng.randf_range(72.0, 88.0)
		var hill: SphereMesh = SphereMesh.new()
		hill.radius = rng.randf_range(12.0, 20.0)
		hill.height = hill.radius * 2.0
		var inst: MeshInstance3D = Blocks.mesh(hill, hill_colors[i % hill_colors.size()] as Color)
		inst.position = Vector3(cos(a) * r, -hill.radius * rng.randf_range(0.6, 0.75), sin(a) * r)
		inst.scale = Vector3(1.6, 1.0, 1.0)
		inst.rotation.y = -a
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(inst)
	# A big plain ground under everything so no edge shows.
	var ground: CylinderMesh = CylinderMesh.new()
	ground.top_radius = 140.0
	ground.bottom_radius = 140.0
	ground.height = 0.2
	var base: MeshInstance3D = Blocks.mesh(ground, (field_colors[0] as Color).darkened(0.05))
	base.position = Vector3(0, -0.25, 0)
	parent.add_child(base)


## A denser meadow: trees of two kinds, flower beds, sunflower clumps and hedges, kept clear of
## anything he clicks or walks to (clear_of(Vector2) is true where nothing may stand).
static func dress_meadow(parent: Node3D, meadow: Rect2, clear_of: Callable) -> void:
	var sun_colors: Array[Color] = [Color(1.0, 0.80, 0.18), Color(0.38, 0.62, 0.30)]
	parent.add_child(scatter("tree", loose(meadow, 38, clear_of, 43), TREE_LEAVES, 0.04))
	parent.add_child(scatter("oak", loose(meadow, 16, clear_of, 44), OAK_LEAVES, 0.03))
	parent.add_child(scatter("flower_bed", loose(meadow, 40, clear_of, 46), [], 0.0))
	parent.add_child(scatter("sunflower", loose(meadow, 70, clear_of, 47), sun_colors))
	parent.add_child(scatter("hedge", loose(meadow, 14, clear_of, 48)))


## A field of sunflowers swaying in the wind: one MultiMesh (a few draw calls for all of them). He and his
## car go round it: they are taller than he is.
static func sunflowers(area: Rect2, colors: Array[Color]) -> Node3D:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array[Transform3D] = []
	var step: float = 1.4
	var x: float = area.position.x
	while x < area.end.x:
		var z: float = area.position.y
		while z < area.end.y:
			var jitter: Vector3 = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
			var turned: Basis = Basis(Vector3.UP, rng.randf_range(-0.5, 0.5))
			spots.append(
				Transform3D(
					turned.scaled(Vector3.ONE * rng.randf_range(0.85, 1.15)), Vector3(x, 0, z) + jitter
				)
			)
			z += step
		x += step
	var field: Node3D = scatter("sunflower", spots, colors)
	Solids.block(field, area, 1.6)
	return field
