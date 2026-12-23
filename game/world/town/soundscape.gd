class_name Soundscape
extends Node3D
## What the town sounds like: birds by day and crickets by night, rain, the water he comes near, steps on
## grass, road, stone and wood, animals that call, something far away now and then, and music with long
## rests between. The town says what it has (its sound_* settings and surface()); how loud it all may be next
## to a voice is up to SoundMix.

const LOOPS: String = "res://audio/ambience/%s.ogg"
const TUNES: String = "res://audio/music/%s.ogg"
## Animals he can see or nearly see call, this near (metres). So a lost one can be found by ear.
const EARSHOT: float = 20.0
const CLOCK_NEAR: float = 14.0
const CLOCK_LONG: float = 2.0
## Seconds [shortest, longest] between one call, far sound or tune and the next.
const CALLS: Vector2 = Vector2(7.0, 14.0)
const FAR: Vector2 = Vector2(20.0, 45.0)
const RESTS: Vector2 = Vector2(40.0, 70.0)
const TITLE_REST: float = 6.0
## Tygrytsa's steps are softer than his.
const SOFT_PAWS: float = -7.0

var town: Town
var _ears: AudioListener3D
var _birds: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _water: AudioStreamPlayer3D
var _music: AudioStreamPlayer
var _next_call: float = CALLS.x
var _next_far: float = FAR.x
var _next_tick: float = 0.0
var _next_tune: float = 3.0


func setup(the_town: Town) -> void:
	town = the_town
	# Birds and water go on softly behind a card.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# He hears from where he stands, not from the camera behind him.
	_ears = AudioListener3D.new()
	add_child(_ears)
	_ears.make_current()
	_birds = _loop("birds")
	_crickets = _loop("crickets")
	_rain = _loop("rain")
	_birds.volume_linear = 1.0
	_water = AudioStreamPlayer3D.new()
	Sfx.place_in_world(_water)
	_water.bus = SoundMix.AMBIENCE
	_water.stream = load(LOOPS % town.sound_water)
	_water.volume_db = 7.0
	_water.max_db = 7.0
	add_child(_water)
	_water.global_position = _nearest_water(_here())
	_water.play()
	_music = AudioStreamPlayer.new()
	_music.bus = SoundMix.MUSIC
	add_child(_music)
	_music.finished.connect(_on_tune_over)
	town.talks.cheered.connect(play_tune.bind("festival"))
	for who: Walker in [town.hero, town.companion]:
		var gait: PeopleGait = who.find_child("Gait", true, false) as PeopleGait
		gait.stepped.connect(_on_step.bind(who))


func play_tune(tune: String) -> void:
	_music.stream = load(TUNES % tune)
	_music.play()
	_next_tune = INF  # Until it has finished.


func _on_tune_over() -> void:
	_next_tune = TITLE_REST if town.waiting else randf_range(RESTS.x, RESTS.y)


func _loop(sound: String) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = load(LOOPS % sound)
	player.bus = SoundMix.AMBIENCE
	player.volume_linear = 0.0
	add_child(player)
	player.play(randf() * player.stream.get_length())
	return player


## Where he is: on foot or in his car.
func _here() -> Vector3:
	return (town.car if town.car.driving else town.hero).global_position


func _process(delta: float) -> void:
	var here: Vector3 = _here()
	_ears.global_position = here + Vector3(0, 1.2, 0)
	_water.global_position = _water.global_position.lerp(_nearest_water(here), 1.0 - exp(-3.0 * delta))
	var day: float = 0.0 if town.is_night else 1.0
	_fade(_birds, day * (0.35 if town.is_raining else 1.0), delta)
	_fade(_crickets, 1.0 - day, delta)
	_fade(_rain, 1.0 if town.is_raining else 0.0, delta)
	if get_tree().paused:
		return
	_tick(here, delta)
	if Speech.is_speaking() or VoiceListener.is_listening():
		return  # Nobody talks into somebody's words.
	_next_tune -= delta
	if _next_tune <= 0.0:
		play_tune("night" if town.is_night else town.sound_tune)
	_next_call -= delta
	if _next_call <= 0.0:
		_next_call = randf_range(CALLS.x, CALLS.y)
		_call_out(here)
	_next_far -= delta
	if _next_far <= 0.0:
		_next_far = randf_range(FAR.x, FAR.y)
		_from_afar(here)


func _fade(player: AudioStreamPlayer, to: float, delta: float) -> void:
	player.volume_linear = move_toward(player.volume_linear, to, delta / 5.0)


## The water's edge that is nearest to him.
func _nearest_water(here: Vector3) -> Vector3:
	var p: Vector2 = Vector2(here.x, here.z)
	var far: float = maxf(Land.field.from_water(p), 0.0)
	var x: float = Land.field.from_water(p + Vector2(1, 0)) - Land.field.from_water(p - Vector2(1, 0))
	var z: float = Land.field.from_water(p + Vector2(0, 1)) - Land.field.from_water(p - Vector2(0, 1))
	var edge: Vector2 = p - Vector2(x, z).normalized() * far
	return Land.place(Vector3(edge.x, 0, edge.y))


func _tick(here: Vector3, delta: float) -> void:
	_next_tick -= delta
	if town.sound_clock == Vector3.INF or _next_tick > 0.0:
		return
	_next_tick = CLOCK_LONG
	if here.distance_to(town.sound_clock) < CLOCK_NEAR:
		Sfx.play_at(&"clock", town.sound_clock)


## One of the animals round him says something, and lifts its head.
func _call_out(here: Vector3) -> void:
	var near: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(Sfx.ANIMALS):
		var animal: Node3D = node as Node3D
		if animal.is_visible_in_tree() and animal.global_position.distance_to(here) < EARSHOT:
			near.append(animal)
	if near.is_empty():
		return
	var who: Node3D = near.pick_random()
	Sfx.play_at(StringName(String(who.get("word_id"))), who.global_position + Vector3(0, 0.6, 0))
	var moves: AnimalMoves = AnimalMoves.of(who)
	if moves != null:
		moves.calls = true
		get_tree().create_timer(1.6).timeout.connect(moves.set.bind(&"calls", false))


## A rooster behind the houses, a gull over the harbour.
func _from_afar(here: Vector3) -> void:
	var kinds: Array[StringName] = town.sound_far_night if town.is_night else town.sound_far
	if kinds.is_empty():
		return
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(14.0, 22.0)
	Sfx.play_at(kinds.pick_random(), here + way + Vector3(0, 4, 0))


func _on_step(who: Walker) -> void:
	if who.is_visible_in_tree():
		var softer: float = SOFT_PAWS if who == town.companion else 0.0
		Sfx.play_at(StringName("step_%s" % town.surface(who.global_position)), who.global_position, softer)
