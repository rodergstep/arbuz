class_name GoalMarker
extends Node3D
## Shows where to go: a sun of soft light lying on the ground (ring and petals, so it reads without
## colour) and a round framed picture of the goal floating over it. Breathes gently; gets brighter as
## hints escalate. Emits reached when the hero or the car enters it.

signal reached(body: Node3D)

const RADIUS: float = 1.6
const LIGHT: Texture2D = preload("res://assets/ui/goal_light.png")
const FRAME: Texture2D = preload("res://assets/ui/goal_frame.png")
const BASE_ENERGY: float = 0.42
## At night the same light would be a flat bright blob: only this much of it stays, for the shape, and
## a soft lamp glows over the grass instead.
const NIGHT_SHARE: float = 0.08
const LAMP_ENERGY: float = 0.9
## Heroes stand on the light, they are not painted with it.
const PEOPLE_LAYER: int = 12
const FRAME_HEIGHT: float = 2.9
const FRAME_SIZE: float = 1.5

var brightness_level: int = 0
## What waits here (a Props name); empty: a pair of small shoes, "come and stand here".
var picture: StringName = &"shoes"

var _light: Decal
var _lamp: OmniLight3D
var _sign: Node3D
var _time: float = 0.0
var _active: bool = true


func _ready() -> void:
	_light = ground_light(LIGHT, Vector2.ONE * RADIUS * 2.7)
	add_child(_light)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.76, 0.36)
	_lamp.light_specular = 0.0
	_lamp.omni_range = RADIUS * 2.4
	_lamp.omni_attenuation = 1.4
	_lamp.position.y = 1.5
	_lamp.light_cull_mask &= ~(1 << (PEOPLE_LAYER - 1))
	_lamp.visible = false
	add_child(_lamp)
	_build_sign()
	var area: Area3D = Area3D.new()
	area.collision_layer = 0
	area.collision_mask = Blocks.LAYER_HERO | Blocks.LAYER_CAR
	var shape: CollisionShape3D = CollisionShape3D.new()
	var s: CylinderShape3D = CylinderShape3D.new()
	s.radius = RADIUS
	s.height = 3.0
	shape.shape = s
	shape.position.y = 1.5
	area.add_child(shape)
	area.body_entered.connect(_on_body_entered)
	add_child(area)


## Light painted on whatever lies there (soil, grass blades), without a disc on top of it.
static func ground_light(image: Texture2D, size: Vector2) -> Decal:
	var decal: Decal = Decal.new()
	decal.size = Vector3(size.x, 1.2, size.y)
	decal.texture_albedo = image
	decal.texture_emission = image
	decal.albedo_mix = 0.3
	decal.upper_fade = 0.6
	decal.lower_fade = 0.6
	decal.cull_mask &= ~(1 << (PEOPLE_LAYER - 1))
	# Guides never show in a learning card's picture.
	decal.layers = 1 << (LearningCard.GUIDE_LAYER - 1)
	return decal


## Takes a hero's meshes out of the lights' reach.
static func keep_off(person: Node3D) -> void:
	for node: Node in person.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers = 1 << (PEOPLE_LAYER - 1)


func set_brightness(level: int) -> void:
	brightness_level = level


func _build_sign() -> void:
	_sign = Node3D.new()
	_sign.position.y = FRAME_HEIGHT
	add_child(_sign)
	_sign.add_child(_card(FRAME, FRAME_SIZE, 0))
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(256, 256)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sign.add_child(view)
	var thing: Node3D = Props.make(picture)
	if Props.is_model(picture):
		thing.rotation.y = PI
	view.add_child(thing)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 1.3
	view.add_child(sun)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.ambient_light_energy = 0.8
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	view.add_child(world_env)
	var box: AABB = Clickable.box_of(thing)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	view.add_child(camera)
	var away: Vector3 = Vector3(0.5, 0.45, 1.0).normalized() * box.size.length() * 2.0
	camera.look_at_from_position(box.get_center() + away, box.get_center())
	_sign.add_child(_card(view.get_texture(), FRAME_SIZE * 0.62, 1))


## A picture that always faces the camera; `order` draws it over the frame.
func _card(image: Texture2D, size: float, order: int) -> Sprite3D:
	var card: Sprite3D = Sprite3D.new()
	card.texture = image
	card.pixel_size = size / image.get_width()
	card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	card.shaded = false
	card.render_priority = order
	card.layers = 1 << (LearningCard.GUIDE_LAYER - 1)
	card.position.y = 0.0 if order == 0 else FRAME_SIZE * 0.07
	return card


func _process(delta: float) -> void:
	_time += delta
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.0)
	var share: float = _daylight()
	_light.emission_energy = (BASE_ENERGY * (1.0 + 0.7 * brightness_level) + pulse * 0.15) * share
	_light.albedo_mix = 0.3 * share
	_lamp.visible = share < 0.95
	_lamp.light_energy = (LAMP_ENERGY * (1.0 + 0.5 * brightness_level) + pulse * 0.2) * (1.0 - share)
	_light.rotation.y = _time * 0.12
	_sign.position.y = FRAME_HEIGHT + pulse * 0.14 * (1 + brightness_level)


## 1 by day, NIGHT_SHARE in the dark (the town's own measure of the light on people).
func _daylight() -> float:
	var world: Environment = get_world_3d().environment
	if world == null:
		return 1.0
	var light: Color = world.get_meta(PeopleFace.LIGHT, PeopleFace.DAY)
	var k: float = inverse_lerp(PeopleFace.NIGHT.g, PeopleFace.DAY.g, light.g)
	return lerpf(NIGHT_SHARE, 1.0, clampf(k, 0.0, 1.0))


func _on_body_entered(body: Node3D) -> void:
	if _active:
		reached.emit(body)
