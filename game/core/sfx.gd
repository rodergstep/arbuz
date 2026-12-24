extends Node
## The game's short sounds: audio/sfx/<kind>_<number>.ogg. A kind has one or more takes; no take comes twice
## in a row and each is a little higher or lower, so steps and moos never sound like a machine. The files are
## all equally loud: how loud a kind is in the game is written here, how much of it is heard over a voice in
## SoundMix. Where the files come from: tools/sounds/, audio/CREDITS.md.

const DIR: String = "res://audio/sfx/"
## Kind: [decibels, how much the pitch varies].
const KINDS: Dictionary[StringName, Array] = {
	# The screens and the game's own signs, all in one key (tools/sounds/build_music.py).
	&"tap": [-8.0, 1.0],
	&"pop": [-8.0, 1.06],
	&"soft": [-6.0, 1.0],
	&"chime": [-6.0, 1.0],
	&"sparkle": [-5.0, 1.0],
	&"door_song": [-5.0, 1.0],
	&"page": [-6.0, 1.05],
	&"clap": [-10.0, 1.1],
	&"cheer": [-10.0, 1.0],
	# What he does.
	&"step_grass": [-17.0, 1.1],
	&"step_dirt": [-16.0, 1.1],
	&"step_stone": [-17.0, 1.1],
	&"step_wood": [-13.0, 1.1],
	&"ball": [-5.0, 1.12],
	&"boing": [-6.0, 1.06],
	&"splash": [-7.0, 1.08],
	&"plip": [-13.0, 1.12],
	&"creak": [-17.0, 1.06],
	&"clack": [-15.0, 1.08],
	&"door": [-8.0, 1.05],
	&"car_door": [-6.0, 1.05],
	&"engine_start": [-9.0, 1.03],
	&"horn_car": [-19.0, 1.0],
	&"horn_bell": [-7.0, 1.0],
	&"horn_ship": [-7.0, 1.0],
	# Who lives here.
	&"cow": [-5.0, 1.05],
	&"sheep": [-6.0, 1.05],
	&"pig": [-5.0, 1.05],
	&"hen": [-4.0, 1.05],
	&"duck": [-5.0, 1.05],
	&"dog": [-6.0, 1.05],
	&"cat": [-6.0, 1.05],
	&"lion": [-8.0, 1.0],
	&"rooster": [-6.0, 1.03],
	&"gull": [-7.0, 1.06],
	&"owl": [-6.0, 1.0],
	&"frog": [-6.0, 1.08],
	&"church_bell": [-6.0, 1.0],
	&"clock": [-6.0, 1.0],
}
## The sound of a word whose name is another one's.
const OF_WORD: Dictionary[StringName, StringName] = {
	&"car": &"horn_car",
	&"horn": &"horn_car",
	&"bell": &"horn_bell",
	&"ferry": &"horn_ship",
	&"boat": &"horn_ship",
	&"clockmaker": &"clock",
	&"puddle": &"splash",
}
## The group of everything in the world with an animal's voice (its word_id names it).
const ANIMALS: StringName = &"animals"
const ANIMAL_KINDS: Array[StringName] = [&"cow", &"sheep", &"pig", &"hen", &"duck", &"dog", &"cat", &"lion"]
## So many can sound at once: his own, and in the world.
const VOICES: int = 6
const PLACES: int = 12

var _streams: Dictionary[StringName, AudioStreamRandomizer] = {}
var _players: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = SoundMix.EFFECTS
		add_child(player)
		_players.append(player)
	for i: int in PLACES:
		var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		place_in_world(player)
		add_child(player)
		_placed.append(player)
	for kind: StringName in KINDS:
		_streams[kind] = _takes(kind)


func _takes(kind: StringName) -> AudioStreamRandomizer:
	var takes: AudioStreamRandomizer = AudioStreamRandomizer.new()
	takes.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	takes.random_pitch = KINDS[kind][1]
	var i: int = 1
	while ResourceLoader.exists("%s%s_%d.ogg" % [DIR, kind, i]):
		takes.add_stream(-1, load("%s%s_%d.ogg" % [DIR, kind, i]))
		i += 1
	if i == 1:
		push_warning("Sfx: no file for %s" % kind)
	return takes


## Something he did, or a sign from the game: heard from everywhere. `louder`: decibels.
func play(kind: StringName, louder: float = 0.0) -> void:
	if not _streams.has(kind):
		push_warning("Sfx: unknown sound %s" % kind)
		return
	var player: AudioStreamPlayer = _players.pop_front()
	_players.append(player)
	player.stream = _streams[kind]
	player.volume_db = float(KINDS[kind][0]) + louder
	player.play()


## Something that happens at a place in the world: from its side, and softer farther away.
func play_at(kind: StringName, where: Vector3, louder: float = 0.0) -> void:
	if not _streams.has(kind):
		push_warning("Sfx: unknown sound %s" % kind)
		return
	var player: AudioStreamPlayer3D = _placed.pop_front()
	_placed.append(player)
	player.stream = _streams[kind]
	player.volume_db = float(KINDS[kind][0]) + louder
	player.global_position = where
	player.play()


## Lets a player sound from its place, as every sound of the world does: full within a few metres of him.
static func place_in_world(player: AudioStreamPlayer3D) -> void:
	player.bus = SoundMix.WORLD
	player.unit_size = 5.0
	player.max_db = 0.0
	player.max_distance = 45.0
	player.panning_strength = 0.7
	player.attenuation_filter_db = -10.0


## What the thing of a word sounds like: a cow moos, a clock ticks (&"" for a thing that makes no sound).
func of_word(word_id: StringName) -> StringName:
	var kind: StringName = OF_WORD.get(word_id, word_id)
	return kind if KINDS.has(kind) else &""


## How long a kind sounds (seconds, its longest take).
func seconds(kind: StringName) -> float:
	var longest: float = 0.0
	for i: int in _streams[kind].streams_count:
		longest = maxf(longest, _streams[kind].get_stream(i).get_length())
	return longest


## His car's horn: the one he chose at the horn stand (save setting "horn"): a real car horn, a duck's quack
## or a bicycle bell.
func play_horn() -> void:
	var horn: String = String(SaveSystem.settings.get("horn", "car"))
	play(&"duck" if horn == "duck" else StringName("horn_" + horn))
