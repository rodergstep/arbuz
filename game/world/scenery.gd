class_name Scenery
extends RefCounted
## Helpers that dress a town: spots on a grid, and many copies of a model as one MultiMesh (a few draw
## calls for a whole field or row).

const CHUNK: float = 16.0


## Many copies of a model as MultiMeshes (a few draw calls, whatever the count), one for each square
## of CHUNK metres, so the parts of the town he doesn't see cost nothing.
static func scatter(model_name: String, spots: Array[Transform3D]) -> Node3D:
	var chunks: Dictionary[Vector2i, Array] = {}
	for spot: Transform3D in spots:
		var cell: Vector2i = Vector2i(floori(spot.origin.x / CHUNK), floori(spot.origin.z / CHUNK))
		if not chunks.has(cell):
			chunks[cell] = []
		chunks[cell].append(spot)
	var root: Node3D = Node3D.new()
	var mesh: Mesh = Models.mesh(model_name)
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
