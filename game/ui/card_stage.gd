class_name CardStage
extends Node3D
## The learning card's little theatre: while a sentence is spoken ("The car goes over the
## bridge."), the card's picture shows that sentence happening, as a small looping scene in its
## own world. Scenes are data: content/words/scenes.csv (sentence, ground, actors, zoom), see
## docs/contracts/card-scenes.md. Each actor is "thing action x z [more]", separated by ";".

const SCENES_PATH: String = "res://content/words/scenes.csv"
const CAMERA_OFFSET: Vector3 = Vector3(0, 2.4, 5.2)
const LOOK_AT: Vector3 = Vector3(0, 0.6, 0)
## How near the top edge things may come (1 = the edge), and how high the camera may look (times zoom).
const HEADROOM: float = 0.9
const LOOK_HIGHEST: float = 1.5
const FERRY_DECK: float = 0.6
const FERRY_EDGE: float = 2.6
const BALL_RADIUS: float = 0.45
const PAINTED_SKY: Shader = preload("res://game/art/painted_sky.gdshader")
const GRASS: Color = Color(0.55, 0.78, 0.4)
const WATER: Color = Color(0.24, 0.5, 0.78)
## Things that walk with a bob and wave their arms (characters and animals).
const WALKERS: Array[String] = [
	"tygrytsa",
	"baker",
	"postman",
	"farmer",
	"toymaker",
	"clockmaker",
	"dog",
	"cat",
	"lion",
	"cow",
	"sheep",
	"pig",
	"duck",
	"hen"
]

## Small in real life: shown bigger on a card, so he sees them well.
const CLOSER: Dictionary[String, float] = {"hen": 1.7}

## Things that show themselves better a little from the side.
const TURNED: Dictionary[String, float] = {"bird": 0.7, "bus": 0.85, "hen": 0.75}

## An animal alone on its card, in the new look: how close the camera comes, how high it speaks.
const ALONE: Dictionary[String, Vector2] = {
	"cow": Vector2(0.86, 1.85),
	"sheep": Vector2(0.66, 1.38),
	"pig": Vector2(0.52, 1.1),
	"duck": Vector2(0.52, 1.1),
	"dog": Vector2(0.62, 1.2),
	"cat": Vector2(0.52, 1.2),
	"lion": Vector2(0.84, 1.95),
}
## How high the call-out of a small thing floats.
const SPEAKS_AT: Dictionary[String, float] = {"bell": 1.05, "hen": 1.7}
## Turned a little, so its whole shape shows and not only its face.
const ALONE_TURN: float = 0.65

static var _scenes: Dictionary[String, PackedStringArray] = {}
static var _loaded: bool = false

var _actors: Array[Dictionary] = []
var _time: float = 0.0
var _has_bridge: bool = false
## Where the edge of a waiting ferry is (z), so a car can drive up onto its deck; INF without one.
var _ferry: float = INF
## Where swimming things float.
var _water_y: float = 0.0
var _alone: bool = false
## Moving water highlights: [node, speed, from, to] along the water's flow.
var _ripples: Array[Array] = []


## True when this sentence has a scene.
static func has_scene(sentence: String) -> bool:
	_load()
	return _scenes.has(sentence.strip_edges())


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var file: FileAccess = FileAccess.open(SCENES_PATH, FileAccess.READ)
	if file == null:
		push_warning("CardStage: cannot open %s" % SCENES_PATH)
		return
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3 and not row[0].is_empty():
			_scenes[row[0].strip_edges()] = row


## Builds the scene for a sentence (replacing the last one) and points the camera at it.
func show_sentence(sentence: String, camera: Camera3D) -> void:
	_load()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_actors.clear()
	_ripples.clear()
	_time = 0.0
	var row: PackedStringArray = _scenes.get(sentence.strip_edges(), PackedStringArray())
	if row.is_empty():
		return
	var ground: String = row[1].strip_edges()
	_build_ground(ground)
	_water_y = RealRiver.CARD_LEVEL if ground == "river" and PaintedMaterials.realistic else 0.0
	_has_bridge = row[2].contains("bridge ")
	_ferry = INF
	var first: PackedStringArray = row[2].strip_edges().split(" ", false)
	_alone = (
		PeopleModel.fresh
		and PaintedMaterials.realistic
		and not row[2].contains(";")
		and ALONE.has(first[0])
		and first[1] in ["stand", "say", "grow"]
	)
	for spec: String in row[2].split(";", false):
		var parts: PackedStringArray = spec.strip_edges().split(" ", false)
		if parts.size() >= 4:
			_add_actor(parts)
	var zoom: float = float(row[3]) if row.size() > 3 and not row[3].strip_edges().is_empty() else 1.0
	if _alone:
		zoom = ALONE[first[0]].x
	match ground:
		"sky":
			# Looking up into the sky: it fills the picture.
			camera.look_at_from_position(Vector3(0, 0.6, 7.0) * zoom, Vector3(0, 3.6, 0) * zoom)
		"night":
			# A little higher: the moon and the stars belong in the picture.
			_place(camera, zoom, 1.35)
		"lawn":
			# Down in the grass, as a child would look at it.
			camera.look_at_from_position(Vector3(0, 0.7, 3.0) * zoom, Vector3(0, 0.25, 0) * zoom)
		_:
			_place(camera, zoom, LOOK_AT.y)


func _place(camera: Camera3D, zoom: float, look: float) -> void:
	if PaintedMaterials.realistic and PeopleModel.fresh:
		_fit(camera, zoom, look)
	else:
		camera.look_at_from_position(CAMERA_OFFSET * zoom, Vector3(0, look, 0) * zoom)


func _process(delta: float) -> void:
	_time += delta
	for actor: Dictionary in _actors:
		_animate(actor)
	for ripple: Array in _ripples:
		var node: Node3D = ripple[0]
		var k: float = fmod(_time * float(ripple[1]) + node.get_meta("offset", 0.0), 1.0)
		node.position = (ripple[2] as Vector3).lerp(ripple[3], k)


# --- grounds -------------------------------------------------------------------------


func _build_ground(kind: String) -> void:
	if kind == "farm":
		for x: float in [-4.2, -2.1, 0.0, 2.1, 4.2] if PaintedMaterials.realistic else [0.0]:
			var fence: Node3D = Props.make(&"fence")
			fence.position = Vector3(x, 0, -3.0)
			add_child(fence)
	if PaintedMaterials.realistic:
		CardSet.build(self, kind)
		if kind == "rain":
			_add_rain()
		return
	# The same light as the town (golden morning, painted sky), so the scene looks like the game.
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	sky_mat.shader = PAINTED_SKY
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.62, 0.82)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 0.95
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	var floor_color: Color = GRASS
	match kind:
		"night":
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.12, 0.16, 0.32)
			env.ambient_light_color = Color(0.45, 0.5, 0.75)
			sun.light_energy = 0.25
			floor_color = Color(0.22, 0.38, 0.28)
			for i: int in 14:
				var star: MeshInstance3D = Blocks.flat_mesh(
					SphereMesh.new(),
					Color(1, 0.95, 0.7),
					Vector3(randf_range(-7, 7), randf_range(3.5, 6.5), -4.0)
				)
				star.scale = Vector3.ONE * 0.08
				add_child(star)
		"kitchen":
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.98, 0.9, 0.78)
			floor_color = Color(0.66, 0.46, 0.3)
			add_child(Blocks.box_mesh(Vector3(14, 6, 0.2), Color(0.95, 0.78, 0.58), Vector3(0, 3, -3.5)))
		"town":
			floor_color = Color(0.62, 0.6, 0.58)
		"sea":
			floor_color = Color(0.86, 0.74, 0.5)
		"rain":
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.62, 0.68, 0.76)
			sun.light_energy = 0.5
			_add_rain()
		"sky":
			# A deep, clear blue sky (the painted sky's top colour, bright and saturated).
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.24, 0.55, 0.98)
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	add_child(sun)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 9.0
	disc.bottom_radius = 9.0
	disc.height = 0.2
	add_child(Blocks.mesh(disc, floor_color, Vector3(0, -0.1, 0)))
	match kind:
		"river":
			add_child(Blocks.box_mesh(Vector3(3.0, 0.1, 18), WATER, Vector3(0, -0.02, 0)))
			# The water flows: light ripples drift down the river.
			for i: int in 14:
				var x: float = randf_range(-1.2, 1.2)
				_add_ripple(Vector3(x, 0.05, -9), Vector3(x, 0.05, 9), 0.07, i / 14.0, 0.5)
		"road":
			add_child(Blocks.box_mesh(Vector3(18, 0.04, 1.9), Color(0.5, 0.5, 0.52), Vector3(0, 0.0, 0)))
			for i: int in 9:
				add_child(
					Blocks.box_mesh(
						Vector3(0.7, 0.05, 0.12), Color(0.98, 0.95, 0.85), Vector3(-8 + i * 2.0, 0.01, 0)
					)
				)
		"sea":
			add_child(Blocks.box_mesh(Vector3(18, 0.1, 9), WATER, Vector3(0, -0.02, -2.0)))
			# Little waves roll in towards the beach.
			for i: int in 18:
				var x: float = randf_range(-8, 8)
				_add_ripple(Vector3(x, 0.05, -6.3), Vector3(x, 0.05, 2.2), 0.09, i / 18.0, 1.2)
		"lawn":
			# A close carpet of grass blades.
			for i: int in 160:
				var blade: MeshInstance3D = Blocks.box_mesh(
					Vector3(0.03, randf_range(0.25, 0.5), 0.03),
					Color(0.30, 0.62, 0.24).darkened(randf_range(0.0, 0.3)),
					Vector3(randf_range(-3, 3), 0.15, randf_range(-2.5, 1.8))
				)
				blade.rotation = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
				add_child(blade)
				_actors.append({"node": blade, "action": "sway", "start": blade.position, "walker": false})
		"grass", "farm", "night":
			for i: int in 10:
				var tuft: MeshInstance3D = Blocks.box_mesh(
					Vector3(0.06, 0.25, 0.06),
					floor_color.darkened(0.15),
					Vector3(randf_range(-6, 6), 0.1, randf_range(-3, 3))
				)
				tuft.rotation.z = randf_range(-0.3, 0.3)
				add_child(tuft)


## Falling rain over the whole scene.
func _add_rain() -> void:
	var rain: CPUParticles3D = CPUParticles3D.new()
	var streak: QuadMesh = QuadMesh.new()
	streak.size = Vector2(0.012, 0.34) if PaintedMaterials.realistic else Vector2(0.03, 0.4)
	var rain_mat: StandardMaterial3D = StandardMaterial3D.new()
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mat.albedo_color = Color(0.85, 0.9, 1.0)
	rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = rain_mat
	rain.mesh = streak
	rain.amount = 700 if PaintedMaterials.realistic else 300
	rain.lifetime = 0.8
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(6, 0.3, 4)
	rain.position = Vector3(0, 5, 0)
	rain.direction = Vector3.DOWN
	rain.gravity = Vector3(0, -12, 0)
	rain.initial_velocity_min = 6.0
	rain.initial_velocity_max = 8.0
	add_child(rain)


## A pale ripple line that slides from `from` to `to` over and over.
func _add_ripple(from: Vector3, to: Vector3, speed: float, offset: float, width: float) -> void:
	var line: MeshInstance3D = Blocks.flat_mesh(BoxMesh.new(), Color(0.85, 0.94, 1.0))
	(line.mesh as BoxMesh).size = Vector3(width, 0.02, 0.08)
	line.set_meta("offset", offset)
	add_child(line)
	_ripples.append([line, speed, from, to])


# --- actors --------------------------------------------------------------------------


func _add_actor(parts: PackedStringArray) -> void:
	var thing: String = parts[0]
	if thing == "cloud" and PaintedMaterials.realistic:
		return  # The photographed sky has its own.
	if thing in ["newspaper", "king"] and not PeopleModel.fresh:
		return  # The old man holds his own paper; an old king was never made.
	var action: String = parts[1]
	var start: Vector3 = Vector3(float(parts[2]), 0, float(parts[3]))
	var extra: PackedStringArray = parts.slice(4)
	if action == "count":
		var n: int = int(extra[0]) if not extra.is_empty() else 3
		for i: int in n:
			var copy: Node3D = _make(thing)
			copy.position = start + Vector3((i - (n - 1) / 2.0) * 1.1, 0, 0)
			add_child(copy)
			_actors.append({"node": copy, "action": "count", "index": i, "n": n})
		return
	var in_air: bool = thing == "bird" and PaintedMaterials.realistic and action in ["float", "drift"]
	var node: Node3D = _make("bird_flying" if in_air else thing)
	if PaintedMaterials.realistic and action in ["stand", "say", "float", "drift"]:
		# What drifts goes to the right.
		node.rotation.y = PI / 2.0 if in_air and action == "drift" else float(TURNED.get(thing, 0.0))
	if in_air:
		node.scale = Vector3.ONE * 1.5
	if action in ["stand", "grow", "spin"] and not extra.is_empty():
		start.y = float(extra[0])
	if action == "wear" and _put_on(node, float(extra[1]) if extra.size() > 1 else 0.42):
		return
	node.position = start
	add_child(node)
	if thing == "ferry" and action == "stand":
		_ferry = start.z + FERRY_EDGE
	var actor: Dictionary = {"node": node, "action": action, "start": start, "walker": WALKERS.has(thing)}
	if thing == "duck" and PaintedMaterials.realistic:
		actor["sinks"] = RealRiver.DUCK_DOWN
	var animal: AnimalMoves = AnimalMoves.of(node)
	if animal != null:
		animal.grazes = false
		animal.calls = action == "say"
		animal.glance = -ALONE_TURN * 0.7 if _alone else 0.0
	if extra.size() >= 2 and extra[0].is_valid_float() and extra[1].is_valid_float():
		actor["end"] = Vector3(float(extra[0]), 0, float(extra[1]))
		actor["speed"] = float(extra[2]) if extra.size() > 2 and extra[2].is_valid_float() else 1.6
		actor["lift"] = float(extra[3]) if extra.size() > 3 else 0.0
	if action == "say" and not extra.is_empty():
		var bubble: Label3D = Blocks.label(
			" ".join(extra), ALONE[thing].y if _alone else float(SPEAKS_AT.get(thing, 2.4)), 72
		)
		bubble.modulate = Color(0.2, 0.2, 0.25)
		bubble.outline_modulate = Color.WHITE
		bubble.outline_size = 30
		# Over the trees, never lost in their leaves; the white edge goes under the letters.
		bubble.render_priority = 3
		bubble.outline_render_priority = 2
		node.add_child(bubble)
		actor["bubble"] = bubble
	if action in ["float", "drift", "wear"]:
		actor["height"] = float(extra[0]) if not extra.is_empty() else 3.0
	if action == "drift" and thing == "cloud":
		node.scale = Vector3.ONE * 2.2
	if action == "steam":
		for i: int in 5 if PeopleModel.fresh else 3:
			var puff: MeshInstance3D = Blocks.flat_mesh(
				QuadMesh.new() if PeopleModel.fresh else SphereMesh.new(), Color(1, 1, 1)
			)
			var puff_mat: StandardMaterial3D = puff.mesh.material
			puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			if PeopleModel.fresh:
				puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				puff_mat.billboard_keep_scale = true
				puff_mat.albedo_texture = _wisp(i)
			puff.scale = Vector3.ONE * 0.18
			puff.set_meta("offset", i / (5.0 if PeopleModel.fresh else 3.0))
			node.add_child(puff)
		actor["puffs"] = true
	if action == "glow":
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.55)
		light.omni_range = 5.0
		light.position = Vector3(0, 2.8, 0.4)
		node.add_child(light)
		actor["light"] = light
	actor["wing_l"] = node.find_child("WingL", true, false)
	actor["wing_r"] = node.find_child("WingR", true, false)
	node.set_meta("arm_l", node.find_child("ArmL", true, false))
	node.set_meta("arm_r", node.find_child("ArmR", true, false))
	_actors.append(actor)


## Sets a hat on the head of the person who came before it; false when nobody there can wear it.
func _put_on(hat: Node3D, height: float) -> bool:
	if _actors.is_empty() or not (_actors[-1]["node"] as Node3D).has_meta("person"):
		return false
	var head: Node3D = (_actors[-1]["node"] as Node3D).find_child("Head", true, false) as Node3D
	if head == null:
		return false
	hat.position = Vector3(0, height, 0)
	hat.scale = Vector3.ONE * 0.55
	head.add_child(hat)
	return true


## Nothing that plays a part is cut off at the top: the camera looks up a little, then steps back.
func _fit(camera: Camera3D, zoom: float, look: float) -> void:
	var points: PackedVector3Array = _tops()
	for step: int in 24:
		camera.look_at_from_position(CAMERA_OFFSET * zoom, Vector3(0, look, 0) * zoom)
		var highest: float = -1.0
		for point: Vector3 in points:
			var seen: Vector3 = point * camera.transform
			highest = maxf(highest, seen.y / (-seen.z * tan(deg_to_rad(camera.fov) / 2.0)))
		if highest < HEADROOM:
			return
		if look < LOOK_HIGHEST:
			look += 0.08
		else:
			zoom *= 1.03


## The highest points of all that stays in the picture (what flies up may leave it).
func _tops() -> PackedVector3Array:
	var tops: PackedVector3Array = []
	for actor: Dictionary in _actors:
		var node: Node3D = actor["node"]
		if actor["action"] in ["fly", "sway"]:
			continue
		var top: float = 0.0
		for part: Node in node.find_children("*", "MeshInstance3D", true, false):
			if part.has_meta("offset"):
				continue
			var mesh: MeshInstance3D = part
			var place: Transform3D = node.global_transform.affine_inverse() * mesh.global_transform
			top = maxf(top, (place * mesh.get_aabb()).end.y)
		var at: Vector3 = actor.get("end", actor.get("start", node.position))
		if actor["action"] != "arrive" and actor.has("end"):
			at.x = 0.0
		if actor["action"] == "grow":
			top *= 1.1
		if actor.has("bubble"):
			top = maxf(top, (actor["bubble"] as Label3D).position.y + 0.25)
		tops.append(Vector3(at.x, node.position.y + top + float(actor.get("height", -0.12)) + 0.12, at.z))
	return tops


## One wisp of steam: soft noise that fades out to its edge.
static func _wisp(which: int) -> ImageTexture:
	var clouds: FastNoiseLite = FastNoiseLite.new()
	clouds.seed = which
	clouds.frequency = 0.028
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var far: float = Vector2(x - 31.5, y - 31.5).length() / 32.0
			var thick: float = clampf(0.62 + clouds.get_noise_2d(x, y * 0.6), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, thick * smoothstep(1.0, 0.1, far)))
	return ImageTexture.create_from_image(image)


## A thing facing +z (towards the camera): the models from assets/models face -z, so they are
## turned round inside a holder.
func _make(thing: String) -> Node3D:
	var who: String = Props.ALIASES.get(thing, thing)
	if PeopleModel.fresh and (thing in ["tygrytsa", "boy"] or PeopleModel.VILLAGERS.has(who)):
		var turned: Node3D = Node3D.new()
		var person: Node3D = PeopleModel.make(who)
		person.rotation.y = PI
		turned.add_child(person)
		turned.set_meta("person", person)
		return turned
	var art: Node3D = Props.make(StringName(thing))
	if not Props.is_model(StringName(thing)):
		return art
	var holder: Node3D = Node3D.new()
	art.rotation.y = 0.0 if thing == "sunflower" else PI
	if _alone:
		art.rotation.y += ALONE_TURN
	if PaintedMaterials.realistic:
		art.scale *= float(CLOSER.get(thing, 1.0))
	holder.add_child(art)
	return holder


func _animate(actor: Dictionary) -> void:
	var node: Node3D = actor["node"]
	var t: float = _time
	if actor.get("wing_r") != null:
		var beat: float = 0.15 + sin(t * 9.0) * 0.6
		(actor["wing_r"] as Node3D).rotation.z = beat
		(actor["wing_l"] as Node3D).rotation.z = -beat
	var person: Node3D = node.get_meta("person") if node.has_meta("person") else null
	if person != null and actor["action"] in ["wave", "say", "grow"]:
		var player: AnimationPlayer = PeopleModel.player_of(person)
		if player.has_animation(&"wave"):
			player.play(&"wave")
			return
		if player.current_animation != &"celebrate":
			player.play(&"celebrate")
		return
	match actor["action"]:
		"stand":
			node.scale = Vector3.ONE * (1.0 + sin(t * 2.0) * 0.015)
		"move", "swim", "kick", "arrive":
			_move(actor, t)
		"say":
			var hop: float = fmod(t, 1.6)
			node.position.y = absf(sin(hop * PI / 0.4)) * 0.25 if hop < 0.4 else 0.0
			(actor["bubble"] as Label3D).visible = fmod(t, 1.6) < 1.1
		"wave":
			_wave(node, t)
		"grow":
			node.scale = Vector3.ONE * (0.85 + 0.25 * (0.5 + 0.5 * sin(t * 1.6)))
		"count":
			var at: float = fmod(t, actor["n"] * 0.9 + 2.0) - actor["index"] * 0.9
			node.visible = at > 0.0
			node.scale = Vector3.ONE * clampf(at * 4.0, 0.0, 1.0)
		"fly":
			var k: float = fmod(t, 5.0) / 5.0
			# A balloon rises out of the picture; a butterfly stays over the grass.
			var flutters: bool = actor.get("wing_r") != null
			node.position.y = 0.45 + 0.35 * sin(t * 1.1) if flutters else k * 4.0
			node.position.x = actor["start"].x + sin(t * 1.5) * 0.3
		"sway":
			node.rotation.z = sin(t * 1.8 + node.position.x * 2.0) * 0.18
		"drift":
			# Clouds sail slowly across the sky and come round again.
			var dx: float = fmod(actor["start"].x + 8.0 + t * 0.6, 16.0) - 8.0
			node.position = Vector3(dx, actor["height"] + sin(t * 0.8 + dx) * 0.1, actor["start"].z)
		"steam":
			# Warm: soft steam puffs rise and fade.
			for child: Node in node.get_children():
				if child is MeshInstance3D and child.has_meta("offset"):
					var puff: MeshInstance3D = child
					var k: float = fmod(t * 0.5 + float(puff.get_meta("offset")), 1.0)
					if PeopleModel.fresh:
						# Wide thin wisps that spread out as they rise.
						puff.position = Vector3(sin(k * 4.0 + k * k * 3.0) * 0.12, 0.5 + k * 0.7, 0)
						puff.scale = Vector3(0.45 + k * 0.5, 0.5 + k * 0.6, 1.0)
						(puff.mesh.material as StandardMaterial3D).albedo_color.a = 0.5 * sin(k * PI)
						continue
					puff.position = Vector3(sin(k * 6.0) * 0.1, 0.6 + k * 1.2, 0)
					puff.scale = Vector3.ONE * (0.12 + k * 0.2)
					(puff.mesh.material as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - k)
		"spin":
			node.rotation.y = t * 1.5
		"float", "wear":
			node.position.y = actor["height"] + sin(t * 1.4) * 0.12
		"eat":
			var bites: int = int(fmod(t, 4.0) / 0.9)
			node.scale = Vector3.ONE * maxf(0.25, 1.0 - bites * 0.25)
		"glow":
			(actor["light"] as OmniLight3D).light_energy = 1.6 + sin(t * 2.0) * 0.3
		"open":
			var leaf: Node3D = node.find_child("Leaf", true, false) as Node3D
			if leaf != null:
				leaf.rotation.y = -1.15 * clampf(0.5 + sin(t * 0.9) * 0.9, 0.0, 1.0)
		"tick":
			var hand: Node3D = node.find_child("Hand", true, false) as Node3D
			if hand != null:
				hand.rotation.z = -floorf(t * 2.0) * TAU / 12.0
			node.rotation.z = sin(t * PI * 2.0) * 0.02


## Along the path from start to end (looping; "arrive" stops at the end for a while), facing
## the way it goes; walkers bob; over a bridge the height follows the deck.
func _move(actor: Dictionary, t: float) -> void:
	var node: Node3D = actor["node"]
	var from: Vector3 = actor["start"]
	var to: Vector3 = actor.get("end", from)
	var length: float = maxf(0.1, from.distance_to(to))
	var trip: float = length / float(actor.get("speed", 1.6))
	var k: float = 0.0
	if actor["action"] == "arrive":
		k = minf(1.0, fmod(t, trip + 2.5) / trip)
		k = 1.0 - pow(1.0 - k, 2.0)
	else:
		k = fmod(t, trip + 0.6) / trip
		node.visible = k <= 1.0
		k = minf(k, 1.0)
	var p: Vector3 = from.lerp(to, k)
	var y: float = 0.0
	var offset: Vector3 = Vector3.ZERO
	if _has_bridge and absf(p.x) < 3.0 and absf(p.z) < 0.8 and actor["action"] != "swim":
		y = Props.bridge_height(p.x) + 0.06
	if _ferry != INF and actor["action"] == "arrive":
		y = FERRY_DECK * smoothstep(_ferry + 1.6, _ferry + 0.4, p.z)
	match actor["action"]:
		"swim":
			y = _water_y - float(actor.get("sinks", 0.0))
			node.rotation.z = sin(t * 3.0) * 0.06
		"kick":
			y += absf(sin(k * PI * 3.0)) * 0.6
			# A ball rolls about its middle, not about the point it stood on.
			var middle: Vector3 = Vector3.UP * BALL_RADIUS
			node.basis = Basis(Vector3.BACK, -k * TAU * 2.0)
			offset = middle - node.basis * middle
	if node.has_meta("person"):
		var going: bool = k < 1.0 and actor["action"] in ["move", "arrive"]
		PeopleModel.move(node.get_meta("person"), float(actor.get("speed", 1.6)) if going else 0.0)
	elif actor["walker"] and actor["action"] != "swim":
		y += absf(sin(t * 8.0)) * 0.08
	node.position = Vector3(p.x, y + float(actor.get("lift", 0.0)), p.z) + offset
	var dir: Vector3 = to - from
	if dir.length() > 0.01 and actor["action"] != "kick" and float(actor.get("lift", 0.0)) == 0.0:
		node.rotation.y = atan2(dir.x, dir.z)


func _wave(node: Node3D, t: float) -> void:
	var arm_l: Node3D = node.get_meta("arm_l") as Node3D
	var arm_r: Node3D = node.get_meta("arm_r") as Node3D
	if arm_r == null:
		node.position.y = absf(sin(t * 4.0)) * 0.2
		return
	var w: float = sin(t * 8.0) * 0.4
	arm_r.rotation = Vector3(-2.6, 0.0, w)
	if arm_l != null:
		arm_l.rotation = Vector3(-2.6, 0.0, -w)
