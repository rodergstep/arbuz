class_name WindGrass
extends Node3D
## Grass tufts that sway in the wind: a MultiMesh for each square of CHUNK metres, of small crossed-blade
## tufts in the painted shader with sway on (the realistic look uses its own tall grass).

const TUFT_HEIGHT: float = 0.45
const CHUNK: float = 10.0
## Tufts farther away than this are too small to see.
const SEEN: float = 46.0

## The grass colour of this country (set before scatter()).
var color: Color = Color(0.45, 0.72, 0.36)


## Scatters `count` tufts inside `area` (x/z rectangle), skipping spots where `blocked` returns
## true (roads, river, houses).
func scatter(area: Rect2, count: int, blocked: Callable, seed_value: int = 7) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array[Transform3D] = []
	var tries: int = 0
	while spots.size() < count and tries < count * 4:
		tries += 1
		var p: Vector2 = Vector2(
			rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)
		)
		if blocked.call(p):
			continue
		var basis: Basis = Basis(Vector3.UP, rng.randf() * TAU).scaled(
			Vector3.ONE * rng.randf_range(0.7, 1.3)
		)
		spots.append(Transform3D(basis, Vector3(p.x, 0.0, p.y)))
	# In squares, so the ones behind the camera or far away cost nothing.
	var chunks: Dictionary[Vector2i, Array] = {}
	for spot: Transform3D in spots:
		var cell: Vector2i = Vector2i(floori(spot.origin.x / CHUNK), floori(spot.origin.z / CHUNK))
		chunks.get_or_add(cell, []).append(spot)
	var mesh: Mesh = RealMaterials.mesh("grass_tall") if PaintedMaterials.realistic else _tuft_mesh()
	for cell: Vector2i in chunks:
		var here: Array = chunks[cell]
		var centre: Vector3 = Vector3((cell.x + 0.5) * CHUNK, 0.0, (cell.y + 0.5) * CHUNK)
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = here.size()
		for i: int in here.size():
			mm.set_instance_transform(i, (here[i] as Transform3D).translated(-centre))
		var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.position = centre
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		inst.visibility_range_end = SEEN
		add_child(inst)


func _tuft_mesh() -> ArrayMesh:
	# A lush tuft: seven curved blades of different heights fanning out from a small clump,
	# each in two segments (it bends) and tapering to a point. Normals point up so the toon
	# light reads them as soft grass; the painted gradient darkens the base.
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for k: int in 7:
		var a: float = TAU * k / 7.0 + rng.randf_range(-0.3, 0.3)
		var out: Vector3 = Vector3(cos(a), 0.0, sin(a))
		var side: Vector3 = Vector3(-sin(a), 0.0, cos(a))
		var h: float = TUFT_HEIGHT * rng.randf_range(0.7, 1.35)
		var root: Vector3 = out * 0.05
		var mid: Vector3 = root + out * 0.06 + Vector3(0, h * 0.55, 0)
		var tip: Vector3 = root + out * rng.randf_range(0.16, 0.26) + Vector3(0, h, 0)
		var w0: Vector3 = side * 0.045
		var w1: Vector3 = side * 0.03
		var tris: Array[Vector3] = [
			root - w0, root + w0, mid + w1, root - w0, mid + w1, mid - w1, mid - w1, mid + w1, tip
		]
		# Both sides of each blade (the painted shader culls back faces).
		var back: Array[Vector3] = tris.duplicate()
		back.reverse()
		tris.append_array(back)
		for v: Vector3 in tris:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mesh: ArrayMesh = st.commit()
	var mat: ShaderMaterial = PaintedMaterials.make(color, 0.12).duplicate()
	mat.set_shader_parameter(&"gradient", 0.55)
	mat.set_shader_parameter(&"gradient_scale", 2.0)
	mat.set_shader_parameter(&"variation", 0.25)
	mesh.surface_set_material(0, mat)
	return mesh
