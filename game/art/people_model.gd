class_name PeopleModel
extends RefCounted
## The boy, Tygrytsa and the villagers. `fresh` picks the new skinned models (tools/blender/build_boy.py,
## build_tygrytsa.py, build_villager.py) with their own movements; the old jointed ones are the backup
## (--old-look, see Looks).

const DIR: String = "res://assets/models/people"
## Speed the walk is made for (metres a second, model size 1), so the feet don't slide.
const WALK_SPEED: float = 1.70
const LOOPS: Array[StringName] = [&"idle", &"walk", &"sit", &"wave"]
const BLEND: float = 0.18
## Drawn to one scale; she is a little shorter than the boy (whom Hero scales himself).
const SIZES: Dictionary[String, float] = {"tygrytsa": 1.2, "girl": 1.2}
const GROWN_UP: float = 1.34
## The people of the village and the town: idle, walk and wave; the voice they speak with, if any.
const VILLAGERS: Dictionary[String, String] = {
	"postman": "postman",
	"grandma": "",
	"girl": "",
	"farmer": "farmer",
	"baker": "baker",
	"toy_maker": "toymaker",
	"clock_maker": "clockmaker",
	"man": "",
	"woman": "",
	"king": "",  # Only on his card.
}
## Speed the villagers' calmer walk is made for (size 1).
const STROLL_SPEED: float = 0.78
const GIRL_SPEED: float = 0.58
## Render layer only people are on, for their own soft light.
const LAYER: int = 1 << 11
const SKIN: Shader = preload("res://game/art/people.gdshader")

static var fresh: bool = true
static var _skins: Dictionary[Material, ShaderMaterial] = {}


static func make(person: String) -> Node3D:
	if not fresh:
		return ModelPainter.load_model(person)
	var scene: PackedScene = load("%s/%s.glb" % [DIR, person])
	if scene == null:
		push_warning("PeopleModel: missing model %s" % person)
		return Node3D.new()
	var model: Node3D = scene.instantiate()
	var player: AnimationPlayer = player_of(model)
	for clip: StringName in LOOPS:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.playback_default_blend_time = BLEND
	player.play(&"idle")
	model.set_meta("person", person)
	_soften(model, 0.55)
	_add_head(model)
	model.scale = Vector3.ONE * float(SIZES.get(person, GROWN_UP if VILLAGERS.has(person) else 1.0))
	model.set_meta("walk_speed", _walk_speed(person))
	var face: PeopleFace = PeopleFace.new()
	face.speaker = VILLAGERS.get(person, "")
	face.speaks = person == "tygrytsa" or face.speaker != ""
	model.add_child(face)
	return model


## True when this person stands in for the old model of that name.
static func stands_in(person: String) -> bool:
	return fresh and VILLAGERS.has(person)


static func _walk_speed(person: String) -> float:
	if not VILLAGERS.has(person):
		return WALK_SPEED
	return GIRL_SPEED if person == "girl" else STROLL_SPEED


## Waves (or stops waving) with the right hand; only the villagers have this movement.
static func wave(model: Node3D, on: bool) -> void:
	var player: AnimationPlayer = player_of(model)
	if on:
		player.play(&"wave")
	elif player.current_animation == &"wave":
		player.play(&"idle")


## The model's movements, or null for the old jointed models.
static func player_of(model: Node3D) -> AnimationPlayer:
	return model.get_node_or_null(^"AnimationPlayer") as AnimationPlayer


## Walks at `speed` (metres a second, 0 = stand). A one-time movement plays to its end first.
static func move(model: Node3D, speed: float) -> void:
	var player: AnimationPlayer = player_of(model)
	if speed > 0.1:
		player.play(&"walk", -1.0, speed / (float(model.get_meta("walk_speed")) * model.scale.x))
	elif not player.is_playing() or player.current_animation == &"walk":
		player.play(&"idle")


## A weak light without shadow, for them only, keeps the faces readable and puts a spark in the eyes.
## (Light spreading inside the skin cost 1 ms a frame and only blurred lashes and stripes.)
static func _soften(model: Node3D, fill_energy: float) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node
		mesh.layers |= LAYER
		for i: int in mesh.mesh.get_surface_count():
			var skin: ShaderMaterial = _skin(mesh.mesh.surface_get_material(i) as BaseMaterial3D)
			if skin != null:
				mesh.set_surface_override_material(i, skin)
		if mesh.name == &"Face":
			# The nose and lids would throw hard little shadows over the cheeks; hair and body still do.
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill: OmniLight3D = OmniLight3D.new()
	fill.name = "Fill"
	fill.light_cull_mask = LAYER
	fill.light_color = Color(1.0, 0.95, 0.9)
	fill.light_energy = fill_energy
	fill.light_specular = 1.0
	# Several villagers stand together: a small light each, so they do not add up.
	fill.omni_range = 2.4 if VILLAGERS.has(String(model.get_meta("person", ""))) else 4.0
	fill.position = Vector3(-0.5, 1.7, -1.7)
	model.add_child(fill)


## The same pictures under the people's own light (people.gdshader); one material for all copies.
static func _skin(from: BaseMaterial3D) -> ShaderMaterial:
	if from == null or from.albedo_texture == null:
		return null
	if not _skins.has(from):
		var skin: ShaderMaterial = ShaderMaterial.new()
		skin.shader = SKIN
		skin.set_shader_parameter(&"albedo_map", from.albedo_texture)
		skin.set_shader_parameter(&"normal_map", from.normal_texture)
		skin.set_shader_parameter(&"orm_map", from.roughness_texture)
		_skins[from] = skin
	return _skins[from]


## A node called Head that follows the head and stands upright, for hats.
static func _add_head(model: Node3D) -> void:
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton: Skeleton3D = skeletons[0]
	var bone: int = skeleton.find_bone("head")
	var holder: BoneAttachment3D = BoneAttachment3D.new()
	holder.name = "HeadBone"
	skeleton.add_child(holder)
	holder.bone_name = "head"
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.basis = skeleton.get_bone_global_rest(bone).basis.inverse()
	# The hats were fitted to the old model, whose crown was a little higher.
	head.position = head.basis * Vector3(0, -0.075, 0)
	holder.add_child(head)
