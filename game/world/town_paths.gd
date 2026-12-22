class_name TownPaths
extends RefCounted
## Where one can go in a town: a navigation mesh for walkers and a wider one for his car, both baked from
## everything that stands still, wherever it hangs in the town (Blocks.STILL).

const WALKER: float = 0.5
## Room enough to turn round anywhere on its way.
const CAR: float = 1.75


## Bakes both, for him starting at `on_foot` and his car at `by_car`. The walkers' mesh is the region's own
## (the world's navigation map); returns the car's map.
static func bake(
	town: Node3D, region: NavigationRegion3D, on_foot: Vector3, by_car: Vector3, old_car_map: RID = RID()
) -> RID:
	var walk: NavigationMesh = _mesh(WALKER, 1.5)
	var drive: NavigationMesh = _mesh(CAR, 1.5)
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(walk, source, town)
	NavigationServer3D.bake_from_source_geometry_data(walk, source)
	NavigationServer3D.bake_from_source_geometry_data(drive, source)
	_keep_mainland(walk, on_foot)
	_keep_mainland(drive, by_car)
	NavigationServer3D.map_set_cell_height(town.get_world_3d().navigation_map, walk.cell_height)
	region.navigation_mesh = walk
	free_map(old_car_map)
	var map: RID = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(map, drive.cell_size)
	NavigationServer3D.map_set_cell_height(map, drive.cell_height)
	NavigationServer3D.map_set_active(map, true)
	var ground: RID = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(ground, map)
	NavigationServer3D.region_set_navigation_mesh(ground, drive)
	return map


static func free_map(map: RID) -> void:
	if not map.is_valid():
		return
	for region: RID in NavigationServer3D.map_get_regions(map):
		NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)


## Keeps the land around `home` and drops the islands nobody can get to (roofs, the top of a haystack, the
## far side of the edge of play): a click there would send him to the wall in front of it instead of round
## to the nearest place he can reach.
static func _keep_mainland(mesh: NavigationMesh, home: Vector3) -> void:
	var points: PackedVector3Array = mesh.get_vertices()
	var count: int = mesh.get_polygon_count()
	var by_edge: Dictionary[String, Array] = {}
	var faces: Array[PackedInt32Array] = []
	for i: int in count:
		var face: PackedInt32Array = mesh.get_polygon(i)
		faces.append(face)
		for k: int in face.size():
			var ends: Array[String] = [
				str(points[face[k]].snappedf(0.01)), str(points[face[(k + 1) % face.size()]].snappedf(0.01))
			]
			ends.sort()
			by_edge.get_or_add(ends[0] + ends[1], []).append(i)
	var beside: Array[PackedInt32Array] = []
	beside.resize(count)
	for pair: Array in by_edge.values():
		for a: int in pair:
			for b: int in pair:
				if a != b:
					beside[a].append(b)
	var seen: Dictionary[int, bool] = {}
	var best: Array[int] = []
	var nearest: float = INF
	for start: int in count:
		if seen.has(start):
			continue
		seen[start] = true
		var land: Array[int] = [start]
		var off: float = INF
		var at: int = 0
		while at < land.size():
			var face: PackedInt32Array = faces[land[at]]
			for k: int in range(1, face.size() - 1):
				off = minf(off, _off(home, points[face[0]], points[face[k]], points[face[k + 1]]))
			for next: int in beside[land[at]]:
				if not seen.has(next):
					seen[next] = true
					land.append(next)
			at += 1
		if off < nearest:
			nearest = off
			best = land
	mesh.clear_polygons()
	for i: int in best:
		mesh.add_polygon(faces[i])


## How far `spot` is from a triangle.
static func _off(spot: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	if Geometry2D.point_is_inside_triangle(_flat(spot), _flat(a), _flat(b), _flat(c)):
		return absf(spot.y - Plane(a, b, c).project(spot).y)
	var off: float = INF
	for pair: Array in [[a, b], [b, c], [c, a]]:
		off = minf(off, spot.distance_to(Geometry3D.get_closest_point_to_segment(spot, pair[0], pair[1])))
	return off


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _mesh(radius: float, height: float) -> NavigationMesh:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = Blocks.STILL
	mesh.agent_radius = radius
	mesh.agent_height = height
	# Fine enough to tell the low wall along the water (0.3 m) from a slope.
	mesh.cell_height = 0.05
	mesh.agent_max_climb = 0.2
	mesh.agent_max_slope = 40.0
	return mesh


## The nearest free place to stand beside `near`: `wanted` first, then round it.
static func place_beside(town: Node3D, near: Vector3, wanted: Vector3, skip: Array[RID] = []) -> Vector3:
	var arm: Vector3 = wanted - near
	arm.y = 0.0
	var map: RID = town.get_world_3d().navigation_map
	for stretch: float in [1.0, 1.4, 2.0]:
		for turn: float in [0.0, 180.0, 45.0, -45.0, 135.0, -135.0, 90.0, -90.0]:
			var spot: Vector3 = near + arm.rotated(Vector3.UP, deg_to_rad(turn)) * stretch
			var there: Vector3 = NavigationServer3D.map_get_closest_point(map, spot)
			var off: float = Vector2(there.x - spot.x, there.z - spot.z).length()
			if off < 0.3 and Solids.is_free(town.get_world_3d(), spot, 0.4, skip):
				return Land.place(Vector3(spot.x, 0.0, spot.z))
	return Land.place(Vector3(wanted.x, 0.0, wanted.z))
