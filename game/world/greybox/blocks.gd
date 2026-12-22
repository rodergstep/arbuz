class_name Blocks
extends RefCounted
## Greybox building helpers: plain shapes with flat colours. Real art replaces them in Phase 3.

const LAYER_WORLD: int = 1
const LAYER_HERO: int = 2
const LAYER_CAR: int = 4
const LAYER_PICKABLE: int = 8
## Things he walks round but that never stop a click or a card's camera: bushes, trunks, fences, pots.
const LAYER_SMALL: int = 16
## Whoever moves about by himself: villagers, animals, the bus.
const LAYER_FRIEND: int = 32
## Things that roll away when he runs into them.
const LAYER_BALL: int = 64
## Tygrytsa: she makes way for him, so she never stops anybody.
const LAYER_BUDDY: int = 128
## What stands still (navigation is baked from these), and what a walker cannot pass.
const STILL: int = LAYER_WORLD | LAYER_SMALL
const SOLID: int = STILL | LAYER_CAR | LAYER_FRIEND | LAYER_BALL


static func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	return mat


## A mesh in the painted look (toon shading, coloured shadows, painted gradient).
static func mesh(
	primitive: PrimitiveMesh, color: Color, pos: Vector3 = Vector3.ZERO, sway: float = 0.0
) -> MeshInstance3D:
	primitive.material = PaintedMaterials.make(color, sway)
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = primitive
	inst.position = pos
	return inst


## A mesh with a plain StandardMaterial3D, for things that animate their material (markers,
## glows, cards).
static func flat_mesh(primitive: PrimitiveMesh, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	primitive.material = material(color)
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = primitive
	inst.position = pos
	return inst


static func box_mesh(size: Vector3, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return mesh(box, color, pos)


static func flat_box_mesh(size: Vector3, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return flat_mesh(box, color, pos)


## A solid box the hero and the car collide with; part of the navigation mesh when it is a
## child of the NavigationRegion3D.
static func solid_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.position = pos
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.add_child(box_mesh(size, color))
	parent.add_child(body)
	return body


## A painted prop from assets/models as one merged mesh (see ModelPainter.merged_mesh).
static func prop(
	model_name: String,
	pos: Vector3,
	yaw_deg: float = 0.0,
	scale_by: Vector3 = Vector3.ONE,
	sway_colors: Array[Color] = []
) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = ModelPainter.merged_mesh(model_name, sway_colors)
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = scale_by
	if Scenery.OCCLUDERS.has(model_name):
		inst.set_instance_shader_parameter(&"occlude", 1.0)
	return inst


## A collision-only box (its painted look comes from a model placed on top).
static func hidden_solid(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body: StaticBody3D = solid_box(parent, pos, size, Color.WHITE)
	(body.get_child(1) as MeshInstance3D).visible = false
	return body


static func house(parent: Node3D, pos: Vector3, size: Vector3, wall: Color, roof: Color) -> StaticBody3D:
	var body: StaticBody3D = solid_box(parent, pos + Vector3(0, size.y / 2.0, 0), size, wall)
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(size.x + 0.6, size.y * 0.6, size.z + 0.6)
	body.add_child(mesh(prism, roof, Vector3(0, size.y / 2.0 + size.y * 0.3, 0)))
	return body


static func label(text: String, height: float, size: int = 64) -> Label3D:
	var l: Label3D = Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, height, 0)
	return l
