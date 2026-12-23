class_name CardSet
extends RefCounted
## The realistic scenery of a learning card's sentence scene (CardStage plays on it): the same sky, light,
## soil, grass and trees as the village, so a card looks like a window into the game. Its own small world,
## so without bounced light (SDFGI), which would cost more than the scene itself.

const DAY: Dictionary = {"sky_horizon": Color.WHITE, "sky_top": Color.WHITE}
const SIZE: float = 60.0
## The river: its middle (x), half the water's width and how deep its bed lies; how high the water stands.
const RIVER_BED: Vector3 = Vector3(0.0, 1.55, 0.85)
const RIVER_LEVEL: float = -0.34
## Grounds of these kinds are open country with trees at the back.
const COUNTRY: Array[String] = ["grass", "farm", "night", "road", "river", "rain", "lawn", "town"]


## `puddle`: there is one in the middle, and no grass grows out of it.
static func build(stage: Node3D, kind: String, puddle: bool = false) -> void:
	_light(stage, kind)
	match kind:
		"kitchen":
			_kitchen(stage)
		"town":
			stage.add_child(_floor("road_stones", Color(1.15, 1.12, 1.08), 1.6))
		"sea":
			stage.add_child(_floor("road_dust", Color(1.45, 1.35, 1.1), 2.2))
			stage.add_child(_sea())
		"sky":
			pass
		_:
			var paths: Array[Array] = []
			if kind == "road":
				paths = [[Vector4(-40, 0, 40, 0), 1.7]]
			elif kind == "river":
				paths = [[Vector4(0, -40, 0, 40), RIVER_BED.y + 0.25]]
			var bed: Vector3 = RIVER_BED if kind == "river" else Vector3.ZERO
			stage.add_child(GroundLook.ground_mesh(SIZE, paths, bed))
			if kind == "river":
				var level: Vector3 = Vector3(0, RIVER_LEVEL, 0)
				stage.add_child(_river(Vector2(5.0, SIZE), level, bed))
				_bank(stage)
			_grass(stage, paths, kind, puddle)
	if COUNTRY.has(kind):
		_trees(stage)


static func _river(size: Vector2, at: Vector3, bed: Vector3) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/river.gdshader")
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"river_x", bed.x)
	plane.material = mat
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = plane
	inst.position = at
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return inst


static func _light(stage: Node3D, kind: String) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = RealLook.sky(DAY)
	var sky: ShaderMaterial = env.sky.sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 2.6
	sun.rotation_degrees = Vector3(-42, -40, 0)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 24.0
	match kind:
		"night":
			# The scene brings its own moon; the sky gives the stars.
			sky.set_shader_parameter(&"night", 1.0)
			sky.set_shader_parameter(&"moon_dir", Vector3(0.01, -1, 0))
			env.ambient_light_energy = 13.0
			env.set_meta(PeopleFace.LIGHT, PeopleFace.NIGHT * 1.6)
			sun.light_color = Color(0.62, 0.74, 1.0)
			sun.light_energy = 1.2
			sun.shadow_opacity = 0.55
		"rain":
			sky.set_shader_parameter(&"horizon_color", Color(0.88, 0.90, 0.95))
			sky.set_shader_parameter(&"top_color", Color(0.72, 0.77, 0.86))
			env.ambient_light_energy = 1.9
			sun.light_energy = 0.7
			sun.shadow_opacity = 0.4
		"kitchen":
			# Morning light through a window beside us.
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.55, 0.47, 0.38)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(1.0, 0.90, 0.78)
			env.ambient_light_energy = 0.55
			sun.light_energy = 1.7
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)
	stage.add_child(sun)


## A whitewashed room with a blue band and a plank floor, like inside the hata.
static func _kitchen(stage: Node3D) -> void:
	stage.add_child(_board("wood", Vector3(14, 0.1, 9), Vector3(0, -0.05, 0.5)))
	stage.add_child(_board("whitewash", Vector3(14, 6, 0.2), Vector3(0, 3, -2.6)))
	stage.add_child(_board("band", Vector3(14, 0.35, 0.23), Vector3(0, 0.17, -2.6)))
	stage.add_child(_board("wood", Vector3(5.0, 0.07, 0.42), Vector3(-0.6, 2.05, -2.3)))
	for i: int in 6:
		var pot: CylinderMesh = CylinderMesh.new()
		pot.top_radius = 0.10
		pot.bottom_radius = 0.13 - 0.02 * (i % 2)
		pot.height = 0.26 + 0.06 * (i % 3)
		pot.material = RealMaterials.get_material("terracotta")
		var inst: MeshInstance3D = MeshInstance3D.new()
		inst.mesh = pot
		inst.position = Vector3(-2.6 + i * 0.8, 2.09 + pot.height / 2.0, -2.3)
		stage.add_child(inst)


static func _board(surface: String, size: Vector3, at: Vector3) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var mat: ORMMaterial3D = RealMaterials.get_material(surface).duplicate()
	mat.uv1_triplanar = true
	mat.uv1_scale *= 0.8
	box.material = mat
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = box
	inst.position = at
	return inst


static func _floor(scan: String, tint: Color, metres: float) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * SIZE
	var mat: ORMMaterial3D = ORMMaterial3D.new()
	mat.albedo_texture = RealMaterials.texture(scan, "albedo.jpg")
	mat.albedo_color = tint
	mat.orm_texture = RealMaterials.texture(scan, "orm.jpg")
	mat.normal_enabled = true
	mat.normal_texture = RealMaterials.texture(scan, "normal.jpg")
	mat.uv1_scale = Vector3.ONE * SIZE / metres
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = mat
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = plane
	return inst


static func _sea() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(SIZE * 4.0, 90.0)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/sea.gdshader")
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"shore", 2.5)
	mat.set_shader_parameter(&"deep", Color(0.05, 0.30, 0.58))
	mat.set_shader_parameter(&"shallow", Color(0.20, 0.55, 0.70))
	plane.material = mat
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = plane
	inst.position = Vector3(0, 0.03, -42.5)
	return inst


## Meadow grass: cropped short where the scene plays (an egg must not drown in it), long behind.
static func _grass(stage: Node3D, paths: Array[Array], kind: String, puddle: bool) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var spots: Array[Transform3D] = []
	for i: int in 5200:
		var p: Vector2 = Vector2(rng.randf_range(-11, 11), rng.randf_range(-12, 4.5))
		if not paths.is_empty() and GroundLook.turf(p, paths) < 0.5:
			continue
		if kind == "river" and absf(p.x) < RIVER_BED.y + 0.45:
			continue
		if puddle and p.length() < Puddle.IN_CARD.x + 0.1:
			continue
		var back: float = 1.0 if kind == "lawn" else smoothstep(1.2, 4.0, -p.y)
		var height: float = lerpf(0.42, 1.1, back) * rng.randf_range(0.8, 1.2)
		spots.append(Scenery.at(Vector3(p.x, 0, p.y), rng.randf() * 360.0, height))
	var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
	inst.multimesh = GroundLook.many(RealMaterials.mesh("grass_near"), spots, Vector3.ZERO)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(inst)


## Reeds and stones along the card's river, behind where the scene plays.
static func _bank(stage: Node3D) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 26:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var reed: bool = i % 5 != 0
		var at: Vector3 = Vector3(side * rng.randf_range(1.45, 1.80), -0.28, rng.randf_range(-15.0, -1.7))
		var inst: MeshInstance3D = MeshInstance3D.new()
		inst.mesh = RealMaterials.mesh("reeds" if reed else "bank_stones")
		inst.transform = Scenery.at(at, rng.randf() * 360.0, rng.randf_range(0.55, 0.85))
		stage.add_child(inst)


static func _trees(stage: Node3D) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9
	var spots: Array[Transform3D] = []
	# In loose groups with sky between them.
	for i: int in 22:
		var at: Vector3 = Vector3(
			-34.0 + (i / 3) * 9.5 + rng.randf_range(-2.6, 2.6), -0.2, rng.randf_range(-40, -20)
		)
		spots.append(Scenery.at(at, rng.randf() * 360.0, rng.randf_range(0.7, 1.15)))
	var inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
	inst.multimesh = GroundLook.many(RealMaterials.mesh("tree_far"), spots, Vector3.ZERO)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(inst)
