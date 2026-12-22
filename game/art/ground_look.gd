class_name GroundLook
extends RefCounted
## The scanned meadow with its earth roads (ground.gdshader), and the same sums for the plants that stand
## on it.

static var _dice: PackedByteArray = PackedByteArray()


## The meadow and the roads: one surface.
## `river`: its middle (x), half the water's width, how deep the bed lies.
static func ground_mesh(size: float, roads: Array[Array], river: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(size, size)
	plane.subdivide_width = 300
	plane.subdivide_depth = 300
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/ground.gdshader")
	for pair: Array in [["meadow", "meadow"], ["dust", "road_dust"], ["stones", "road_stones"]]:
		for map: String in ["albedo", "normal", "orm"]:
			mat.set_shader_parameter(
				StringName("%s_%s" % [pair[0], map]), RealMaterials.texture(pair[1], map + ".jpg")
			)
	var ends: PackedVector4Array = PackedVector4Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for path: Array in roads:
		ends.append(path[0])
		widths.append(path[1])
	mat.set_shader_parameter(&"dice", dice_image())
	mat.set_shader_parameter(&"path_count", roads.size())
	ends.resize(16)
	widths.resize(16)
	mat.set_shader_parameter(&"paths", ends)
	mat.set_shader_parameter(&"half_width", widths)
	mat.set_shader_parameter(&"river", river)
	plane.material = mat
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = plane
	ground.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	return ground


## How green the ground is here (0 soil, 1 meadow): the same sums as in ground.gdshader, so the blades
## and the painted turf share one edge.
static func turf(p: Vector2, roads: Array[Array]) -> float:
	var best: float = INF
	var middle: float = 0.0
	var cart: bool = false
	for path: Array in roads:
		var line: Vector4 = path[0]
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(
			p, Vector2(line.x, line.y), Vector2(line.z, line.w)
		)
		var away: float = p.distance_to(near)
		if away - float(path[1]) < best:
			best = away - float(path[1])
			middle = away
			cart = float(path[1]) >= 1.0
	if best > 1.2:
		return 1.0
	var patchy: float = noise(p * 0.45)
	var edge: float = best + (patchy - 0.5) * 1.1 + (noise(p * 2.6) - 0.5) * 0.45
	var grass: float = smoothstep(-0.35, 0.25, edge - 0.05)
	if cart:
		var wave: float = 0.5 + 0.25 * (sin(p.x * 0.9) + sin(p.y * 0.9))
		var strip: float = 1.0 - smoothstep(0.12, 0.42, middle + (patchy - 0.5) * 0.5)
		grass = maxf(grass, strip * smoothstep(0.34, 0.50, wave) * 0.85)
	return grass


## Many copies of one mesh as a MultiMesh, placed round `centre`.
static func many(mesh: Mesh, spots: Array[Transform3D], centre: Vector3) -> MultiMesh:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i: int in spots.size():
		mm.set_instance_transform(i, spots[i].translated(-centre))
	return mm


static func _hash(p: Vector2) -> float:
	return _throws()[(int(p.y) & 255) * 256 + (int(p.x) & 255)] / 255.0


## One table of random numbers for the ground shader and for the plants that stand on it.
static func _throws() -> PackedByteArray:
	if _dice.is_empty():
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 3
		_dice.resize(256 * 256)
		for i: int in _dice.size():
			_dice[i] = rng.randi() & 255
	return _dice


static func dice_image() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_L8, _throws()))


static func noise(p: Vector2) -> float:
	var i: Vector2 = p.floor()
	var f: Vector2 = p - i
	var u: Vector2 = f * f * (Vector2.ONE * 3.0 - f * 2.0)
	return lerpf(
		lerpf(_hash(i), _hash(i + Vector2(1, 0)), u.x),
		lerpf(_hash(i + Vector2(0, 1)), _hash(i + Vector2(1, 1)), u.x),
		u.y
	)
