class_name RealVillage
extends Node3D
## The Ukrainian village in the realistic look, being converted corner by corner (game-look skill). The
## first is the hero corner: the west hata by the road, a tree, the meadow, and all that is seen from
## there. The old painted scatter keeps out of VIEW; everything in it is placed here.

## The finished corner itself, and what the play camera sees from it.
const CORNER: Rect2 = Rect2(-37, -14, 21, 22)
const VIEW: Rect2 = Rect2(-39.5, -39.5, 37, 55)
const HATA: Vector3 = Vector3(-30, 0, -8)
## Both ends (x, z) and half the width of every road and footpath.
const PATHS: Array[Array] = [
	[Vector4(-26, -22, 26, -22), 2.3],
	[Vector4(-26, 22, 26, 22), 2.3],
	[Vector4(-24, -24, -24, 24), 2.3],
	[Vector4(24, -24, 24, 24), 2.3],
	[Vector4(-24, -3.0, -29.4, -3.3), 0.55],
	[Vector4(-29.4, -3.3, -30, -5.6), 0.6],
]
const TREES: Array[Array] = [
	["tree_a", Vector3(-19.2, 0, -5.0), 20.0, 1.0],
	["tree_b", Vector3(-35.6, 0, -11.5), 140.0, 1.05],
	["tree_b", Vector3(-18.0, 0, -14.5), 250.0, 1.1],
	["tree_a", Vector3(-29.0, 0, -17.0), 80.0, 1.15],
	["tree_a", Vector3(-34.5, 0, -19.5), 200.0, 1.2],
]
const CHUNK: float = 6.0
## The land beyond the edge: a square grid this wide.
const FAR_SIZE: float = 460.0
const FAR_CELLS: int = 92
const FAR_SECTORS: int = 16
## Rich grass up to here (metres from the camera), broad-bladed grass beyond.
const GRASS_NEAR: float = 15.0

static var _dice: PackedByteArray = PackedByteArray()

## Says where no grass grows outside VIEW: water, houses, fields (the roads are known here).
var taken: Callable = func(_p: Vector2) -> bool: return false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## The meadow and the roads: one surface with a gentle swell (the collision stays flat).
## `river`: its middle (x), half the water's width, how deep the bed lies.
static func ground_mesh(
	size: float = 90.0, roads: Array[Array] = PATHS, river: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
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


## Rolling fields beyond the edge, up to hills on the horizon, with trees along them. `shore`: north of
## this z the land lies under water, up to low headlands and a far coast (the English harbour).
static func backdrop(shore: float = -INF, river: bool = false) -> Node3D:
	var root_node: Node3D = Node3D.new()
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.011
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side: int = FAR_CELLS + 1
	for i: int in side:
		for j: int in side:
			var x: float = (float(i) / FAR_CELLS - 0.5) * FAR_SIZE
			var z: float = (float(j) / FAR_CELLS - 0.5) * FAR_SIZE
			var y: float = _far_height(noise, x, z, shore)
			if river:
				y = lerpf(-1.0, y, smoothstep(3.0, 9.0, absf(x - RealRiver.MIDDLE)))
			st.add_vertex(Vector3(x, y, z))
	for i: int in FAR_CELLS:
		for j: int in FAR_CELLS:
			var a: int = i * side + j
			for k: int in [a, a + side, a + 1, a + 1, a + side, a + side + 1]:
				st.add_index(k)
	st.generate_normals()
	var land: MeshInstance3D = MeshInstance3D.new()
	land.mesh = st.commit()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/fields.gdshader")
	land.material_override = mat
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(land)
	# Tree lines and copses: trees gather where the slow noise says so.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8
	# One batch for each direction, so the trees behind the camera cost nothing.
	var sectors: Array[Array] = []
	for i: int in FAR_SECTORS:
		sectors.append([] as Array[Transform3D])
	var planted: int = 0
	while planted < 330:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(58.0, 190.0)
		var p: Vector2 = Vector2(cos(a), sin(a)) * r
		if maxf(absf(p.x), absf(p.y)) < 50.0 or noise.get_noise_2d(p.x * 3.1 + 90.0, p.y * 3.1) < 0.12:
			continue
		var y: float = _far_height(noise, p.x, p.y, shore) - 0.3
		if y < -0.7 or (river and absf(p.x - RealRiver.MIDDLE) < 11.0):
			planted += 1
			continue
		var tree: Transform3D = Scenery.at(
			Vector3(p.x, y, p.y), rng.randf() * 360.0, rng.randf_range(0.8, 1.5)
		)
		sectors[int(a / TAU * FAR_SECTORS) % FAR_SECTORS].append(tree)
		planted += 1
	for sector: Array[Transform3D] in sectors:
		var trees: MultiMeshInstance3D = MultiMeshInstance3D.new()
		trees.multimesh = many(RealMaterials.mesh("tree_far"), sector, Vector3.ZERO)
		trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trees.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		root_node.add_child(trees)
	return root_node


static func _far_height(noise: FastNoiseLite, x: float, z: float, shore: float) -> float:
	var out: float = maxf(absf(x), absf(z)) - 46.0
	var climb: float = smoothstep(0.0, 130.0, out)
	var land: float = (
		-0.18 + climb * (11.0 + 15.0 * noise.get_noise_2d(x, z)) + minf(maxf(out, 0.0), 30.0) * 0.012
	)
	if z >= shore:
		return land
	var headland: float = smoothstep(62.0, 110.0, absf(x) + (z - shore) * 0.12)
	var far_coast: float = smoothstep(-150.0, -205.0, z)
	return lerpf(-4.0, land, maxf(headland, far_coast) * smoothstep(0.0, -8.0, z - shore))


## Many copies of one mesh as a MultiMesh, placed round `centre`.
static func many(mesh: Mesh, spots: Array[Transform3D], centre: Vector3) -> MultiMesh:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i: int in spots.size():
		mm.set_instance_transform(i, spots[i].translated(-centre))
	return mm


## Metres from p to the edge of the nearest road (negative on it).
static func road_distance(p: Vector2) -> float:
	var best: float = INF
	for path: Array in PATHS:
		var line: Vector4 = path[0]
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(
			p, Vector2(line.x, line.y), Vector2(line.z, line.w)
		)
		best = minf(best, p.distance_to(near) - float(path[1]))
	return best


## Collision for what the corner adds (before the navigation is baked).
static func add_solids(nav: Node3D) -> void:
	for row: Array in TREES:
		var at: Vector3 = row[1]
		Blocks.hidden_solid(nav, at + Vector3(0, 1, 0), Vector3(0.6, 2, 0.6))
	# The firewood by the east wall, and the yard fence on both sides of the gateway.
	Blocks.hidden_solid(nav, HATA + Vector3(3.0, 0.6, 0), Vector3(0.9, 1.2, 2.4))
	for x: float in [-2.6, 2.6]:
		Blocks.hidden_solid(nav, HATA + Vector3(x, 0.5, 5.2), Vector3(3.0, 1.0, 0.2))
	# Its panels down the west side.
	Blocks.hidden_solid(nav, HATA + Vector3(-5.1, 0.5, 2.2), Vector3(0.2, 1.0, 6.0))


func _ready() -> void:
	_rng.seed = 12
	for row: Array in TREES:
		_prop(row[0], row[1], row[2], row[3])
	_fences()
	# Somebody lives here: a bucket by the step, a basket on the bench.
	_scan("wooden_bucket", HATA + Vector3(1.15, 0, 3.15), 25.0)
	_scan("wicker_basket", HATA + Vector3(1.7, 0.48, 2.75), 70.0)
	_grass()
	_flowers()


func _prop(model: String, at: Vector3, yaw: float = 0.0, size: float = 1.0) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = RealMaterials.mesh(model)
	inst.transform = Scenery.at(at, yaw, size)
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	inst.set_instance_shader_parameter(&"occlude", 1.0)
	add_child(inst)
	return inst


## A scanned prop that brings its own materials.
func _scan(model: String, at: Vector3, yaw: float) -> void:
	var thing: Node3D = (load("%s/%s.glb" % [RealMaterials.MODELS_DIR, model]) as PackedScene).instantiate()
	thing.transform = Scenery.at(at, yaw)
	add_child(thing)
	if at.y == 0.0:
		Solids.attach(thing, model)


func _fences() -> void:
	for x: float in [-4.1, -2.1, 2.1, 4.1]:
		_prop("wattle", HATA + Vector3(x, 0, 5.2), _rng.randf_range(-2, 2)).add_to_group(CardView.HIDES)
	for z: float in [4.2, 2.2, 0.2]:
		var side: MeshInstance3D = _prop("wattle", HATA + Vector3(-5.1, 0, z), 90.0 + _rng.randf_range(-2, 2))
		side.add_to_group(CardView.HIDES)


## Nothing grows on roads, inside houses or where feet have worn the yard.
func _bare(p: Vector2, margin: float) -> bool:
	return road_distance(p) < margin or _in_house(p)


func _in_house(p: Vector2) -> bool:
	return absf(p.x - HATA.x) < 2.85 and absf(p.y - HATA.z) < 2.55


## Short meadow grass in square chunks: rich near the camera, a few broad blades far away.
func _grass() -> void:
	var near: Mesh = RealMaterials.mesh("grass_near")
	var far: Mesh = RealMaterials.mesh("grass_far")
	var tall: Mesh = RealMaterials.mesh("grass_tall")
	var x: float = VIEW.position.x
	while x < 39.0:
		var z: float = VIEW.position.y
		while z < 39.0:
			var cell: Rect2 = Rect2(x, z, CHUNK, CHUNK)
			var spots: Array[Transform3D] = _spots(cell, 5.0, 0.06, 0.85, 1.25)
			_chunk(near, spots, 0.0, GRASS_NEAR)
			_chunk(far, spots, GRASS_NEAR, 40.0)
			if VIEW.encloses(cell):
				_chunk(tall, _edge_spots(cell), 0.0, 38.0)
			z += CHUNK
		x += CHUNK


func _spots(cell: Rect2, per_metre: float, margin: float, low: float, high: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in int(cell.get_area() * per_metre):
		var p: Vector2 = cell.position + Vector2(_rng.randf(), _rng.randf()) * cell.size
		var edge: float = road_distance(p)
		# Blades stand wherever the ground is painted green, shorter on the trodden verge.
		if _in_house(p) or turf(p) < 0.32 + margin or (not VIEW.has_point(p) and taken.call(p)):
			continue
		var size: float = _rng.randf_range(low, high) * lerpf(0.5, 1.0, clampf(edge / 1.4, 0.0, 1.0))
		out.append(Scenery.at(Vector3(p.x, 0, p.y), _rng.randf() * 360.0, size))
	return out


## How green the ground is here (0 soil, 1 meadow): the same sums as in ground.gdshader, so the blades
## and the painted turf share one edge.
static func turf(p: Vector2, roads: Array[Array] = PATHS) -> float:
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
	var patchy: float = _noise(p * 0.45)
	var edge: float = best + (patchy - 0.5) * 1.1 + (_noise(p * 2.6) - 0.5) * 0.45
	var grass: float = smoothstep(-0.35, 0.25, edge - 0.05)
	if cart:
		var wave: float = 0.5 + 0.25 * (sin(p.x * 0.9) + sin(p.y * 0.9))
		var strip: float = 1.0 - smoothstep(0.12, 0.42, middle + (patchy - 0.5) * 0.5)
		grass = maxf(grass, strip * smoothstep(0.34, 0.50, wave) * 0.85)
	return grass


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


static func _noise(p: Vector2) -> float:
	var i: Vector2 = p.floor()
	var f: Vector2 = p - i
	var u: Vector2 = f * f * (Vector2.ONE * 3.0 - f * 2.0)
	return lerpf(
		lerpf(_hash(i), _hash(i + Vector2(1, 0)), u.x),
		lerpf(_hash(i + Vector2(0, 1)), _hash(i + Vector2(1, 1)), u.x),
		u.y
	)


## Uncut grass where no scythe reaches: along walls and fences, round trunks, and in loose drifts.
func _edge_spots(cell: Rect2) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in 260:
		var p: Vector2 = cell.position + Vector2(_rng.randf(), _rng.randf()) * cell.size
		if _bare(p, 0.35):
			continue
		var keep: float = 0.0
		var from_wall: Vector2 = (p - Vector2(HATA.x, HATA.z)).abs() - Vector2(2.8, 2.5)
		if maxf(from_wall.x, from_wall.y) < 0.5:
			keep = 0.8
		if absf(p.y - HATA.z - 5.2) < 0.3 and absf(p.x - HATA.x) < 5.2 and absf(p.x - HATA.x) > 1.1:
			keep = 0.9
		for row: Array in TREES:
			var trunk: Vector3 = row[1]
			if p.distance_to(Vector2(trunk.x, trunk.z)) < 0.75:
				keep = 0.8
		keep = maxf(keep, 0.16 * float(_drift(p) > 0.62))
		if _rng.randf() < keep:
			out.append(Scenery.at(Vector3(p.x, 0, p.y), _rng.randf() * 360.0, _rng.randf_range(0.6, 1.05)))
	return out


## Slow waves over the meadow (0 to 1): plants of a kind stand together.
func _drift(p: Vector2, turn: float = 0.0) -> float:
	return 0.5 + 0.25 * (sin(p.x * 0.62 + turn) + sin(p.y * 0.71 + p.x * 0.23 + turn * 1.7))


func _flowers() -> void:
	# kind, how gathered (0 to 1), where its drifts lie, tries per square metre
	var kinds: Array[Array] = [
		["poppies", 0.70, 0.0, 1.1], ["daisies", 0.66, 2.1, 1.6], ["cornflowers", 0.74, 4.2, 0.9]
	]
	var x: float = VIEW.position.x
	while x < VIEW.end.x:
		var z: float = VIEW.position.y
		while z < 14.0:
			for kind: Array in kinds:
				var spots: Array[Transform3D] = []
				for i: int in int(4.0 * CHUNK * CHUNK * float(kind[3])):
					var p: Vector2 = Vector2(x, z) + Vector2(_rng.randf(), _rng.randf()) * CHUNK * 2.0
					var drift: float = _drift(p, kind[2])
					if _bare(p, 0.5) or drift < float(kind[1]) or _rng.randf() > 0.55:
						continue
					var size: float = _rng.randf_range(0.8, 1.15)
					spots.append(Scenery.at(Vector3(p.x, 0, p.y), _rng.randf() * 360.0, size))
				_chunk(RealMaterials.mesh(kind[0]), spots, 0.0, 42.0)
			z += CHUNK * 2.0
		x += CHUNK * 2.0


func _chunk(mesh: Mesh, spots: Array[Transform3D], from: float, to: float) -> void:
	if spots.is_empty():
		return
	var centre: Vector3 = Vector3.ZERO
	for spot: Transform3D in spots:
		centre += spot.origin / spots.size()
	var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
	inst.multimesh = many(mesh, spots, centre)
	inst.position = centre
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	inst.visibility_range_begin = from
	inst.visibility_range_end = to
	add_child(inst)
