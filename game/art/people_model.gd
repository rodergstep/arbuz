class_name PeopleModel
extends RefCounted
## The boy, Tygrytsa and the villagers: skinned models with their own movements
## (tools/blender/build_boy.py, build_tygrytsa.py, build_villager.py).

const DIR: String = "res://assets/models/people"
const LOOPS: Array[StringName] = [&"idle", &"walk", &"sit", &"wave"]
const BLEND: float = 0.18
const GAIT: StringName = &"gait"
const GREET: StringName = &"greet"
const GREET_ROUNDS: int = 2
## clip.idle has no track for the hand: the forearm does the waving.
const GREET_BONES: Array[String] = ["upperarm_r", "lowerarm_r", "head"]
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
## Render layer only people are on, for their own soft light.
const LAYER: int = 1 << 11
const SKIN: Shader = preload("res://game/art/people.gdshader")

static var _skins: Dictionary[Material, ShaderMaterial] = {}


static func make(person: String) -> Node3D:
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
	model.set_meta(GAIT, PeopleGait.add_to(model, player))
	var face: PeopleFace = PeopleFace.new()
	face.speaker = VILLAGERS.get(person, "")
	face.speaks = person == "tygrytsa" or face.speaker != ""
	model.add_child(face)
	return model


## Waves (or stops waving) with the right hand; only the villagers have this movement.
static func wave(model: Node3D, on: bool) -> void:
	var player: AnimationPlayer = player_of(model)
	if on:
		player.play(&"wave")
	elif player.current_animation == &"wave":
		player.play(&"idle")


## Tygrytsa waves at somebody for a moment, then stands again. Her model has no such movement: her right arm
## borrows the girl's, who has the same bones.
static func greet(model: Node3D) -> void:
	var player: AnimationPlayer = player_of(model)
	if not player.has_animation(GREET):
		player.get_animation_library(&"").add_animation(GREET, _make_greeting(model, player))
	player.play(GREET, 0.35)
	player.animation_set_next(GREET, &"idle")
	player.set_blend_time(GREET, &"idle", 0.45)


static func _make_greeting(model: Node3D, player: AnimationPlayer) -> Animation:
	var girl: Node3D = (load("%s/girl.glb" % DIR) as PackedScene).instantiate()
	var wave_clip: Animation = player_of(girl).get_animation(&"wave")
	var hers: Skeleton3D = girl.find_children("*", "Skeleton3D", true, false)[0]
	var own: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var clip: Animation = player.get_animation(&"idle").duplicate(true)
	clip.loop_mode = Animation.LOOP_NONE
	clip.length = wave_clip.length * GREET_ROUNDS
	for i: int in clip.get_track_count():
		var bone: String = clip.track_get_path(i).get_concatenated_subnames()
		if not GREET_BONES.has(bone):
			continue
		var from: int = -1
		for k: int in wave_clip.get_track_count():
			if wave_clip.track_get_path(k).get_concatenated_subnames() == bone:
				from = k
		var turn: Quaternion = own.get_bone_rest(own.find_bone(bone)).basis.get_rotation_quaternion()
		turn *= hers.get_bone_rest(hers.find_bone(bone)).basis.get_rotation_quaternion().inverse()
		while clip.track_get_key_count(i) > 0:
			clip.track_remove_key(i, 0)
		for step: int in roundi(clip.length * 30.0) + 1:
			var t: float = step / 30.0
			clip.rotation_track_insert_key(
				i, t, turn * wave_clip.rotation_track_interpolate(from, fmod(t, wave_clip.length))
			)
		clip.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
	girl.free()
	return clip


## The model's movements, or null for the old jointed models.
static func player_of(model: Node3D) -> AnimationPlayer:
	return model.get_node_or_null(^"AnimationPlayer") as AnimationPlayer


## Goes at `speed` (metres a second, 0 = stands); PeopleGait makes the steps. `ground`: which way the
## ground under its feet faces. A one-time movement of the arms (pointing) plays to its end meanwhile.
static func move(model: Node3D, speed: float, ground: Vector3 = Vector3.UP) -> void:
	var gait: PeopleGait = model.get_meta(GAIT, null)
	if gait != null:
		gait.speed = speed
		gait.ground = ground
	var player: AnimationPlayer = player_of(model)
	if not player.is_playing():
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
