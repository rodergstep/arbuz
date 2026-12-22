class_name Blocks
extends RefCounted
## Small helpers to put the world together: shapes in one colour, models as props, unseen walls; and the
## collision layers.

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
## Props that fade out where they stand between the camera and the hero (leaves.gdshader).
const FADES: Array[String] = ["tree", "sunflower"]

static var _clays: Dictionary[Color, ShaderMaterial] = {}


static func material(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	return mat


## A shape in one colour, lit like everything else (clay.gdshader).
static func mesh(primitive: PrimitiveMesh, color: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	primitive.material = _clay(color)
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = primitive
	inst.position = pos
	return inst


## One material for each colour: Godot draws those together.
static func _clay(color: Color) -> ShaderMaterial:
	if not _clays.has(color):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = preload("res://game/art/clay.gdshader")
		mat.set_shader_parameter(&"base_color", color)
		_clays[color] = mat
	return _clays[color]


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


## An unseen solid box that he and the car collide with (what is seen there is a model); part of the
## navigation mesh when it is a child of the NavigationRegion3D.
static func hidden_solid(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.position = pos
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body


## A prop as one merged mesh (see Models.mesh).
static func prop(
	model_name: String, pos: Vector3, yaw_deg: float = 0.0, scale_by: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = Models.mesh(model_name)
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = scale_by
	if FADES.has(model_name):
		inst.set_instance_shader_parameter(&"occlude", 1.0)
	return inst


static func label(text: String, height: float, size: int = 64) -> Label3D:
	var l: Label3D = Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, height, 0)
	return l
