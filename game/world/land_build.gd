class_name LandBuild
extends RefCounted
## Unseen walls, gaps in the paths and rows of panels that follow a shaped land.


## An unseen wall between two spots, standing on the ground.
static func wall(nav: Node3D, field: LandField, a: Vector2, b: Vector2, high: float, thick: float) -> void:
	var low: float = minf(field.height(a), field.height(b)) - 1.0
	var top: float = maxf(field.height(a), field.height(b)) + high
	var middle: Vector2 = (a + b) / 2.0
	var body: StaticBody3D = Blocks.hidden_solid(
		nav, Vector3(middle.x, (low + top) / 2.0, middle.y), Vector3(a.distance_to(b) + 0.4, top - low, thick)
	)
	body.rotation.y = -(b - a).angle()


## Nobody leaves: unseen walls along the ring he may walk in.
static func rim(nav: Node3D, land: TownLand, high: float) -> void:
	const STRIDE: int = 3
	for i: int in range(0, land.rim.size(), STRIDE):
		wall(nav, land.field, land.rim.flat(i), land.rim.flat((i + STRIDE) % land.rim.size()), high, 0.4)


## Cuts a piece out of the walkable ground.
static func no_way(nav: Node3D, outline: PackedVector2Array, low: float, high: float) -> void:
	var gap: NavigationObstacle3D = NavigationObstacle3D.new()
	gap.affect_navigation_mesh = true
	gap.carve_navigation_mesh = true
	var ring: PackedVector3Array = PackedVector3Array()
	for p: Vector2 in outline:
		ring.append(Vector3(p.x, 0, p.y))
	gap.vertices = ring
	gap.position.y = low
	gap.height = high
	nav.add_child(gap)


static func bake(nav: NavigationRegion3D) -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.5
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 40.0
	# Only the ground inside the ring matters, not the far corners.
	mesh.filter_baking_aabb = AABB(Vector3(-52, -4, -52), Vector3(104, 30, 104))
	nav.navigation_mesh = mesh
	nav.bake_navigation_mesh(false)


## A piece `long` metres long, laid from a to b: it leans along the slope, its posts stay upright.
static func panel(field: LandField, a: Vector2, b: Vector2, long: float) -> Transform3D:
	var from: Vector3 = Vector3(a.x, field.height(a), a.y)
	var to: Vector3 = Vector3(b.x, field.height(b), b.y)
	var along: Vector3 = (to - from) / long
	var across: Vector3 = Vector3(-along.z, 0, along.x).normalized()
	return Transform3D(Basis(along, Vector3.UP, across), (from + to) / 2.0)


## Pieces `long` metres long end to end along `line`; a piece where gap(middle) is true is left out.
static func row(field: LandField, line: PackedVector2Array, long: float, gap: Callable) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in line.size() - 1:
		var count: int = maxi(roundi(line[i].distance_to(line[i + 1]) / long), 1)
		for k: int in count:
			var a: Vector2 = line[i].lerp(line[i + 1], float(k) / count)
			var b: Vector2 = line[i].lerp(line[i + 1], float(k + 1) / count)
			if not gap.call((a + b) / 2.0):
				out.append(panel(field, a, b, long))
	return out
