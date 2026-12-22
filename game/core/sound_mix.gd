extends Node
## How loud everything is against everything else, so that he always hears the English clearly. Each kind
## of sound has a bus, and each bus has a level for three moments: nothing is said, somebody speaks (a small
## child learns words much worse when other sound is close to the voice), and the world stands still behind
## a card or a pause. While the game listens for his word all is silent, or it would hear itself.
## What makes the sounds: Sfx (short ones), Soundscape (a town's nature and music), Speech (the voices).

## What he does himself and the screens: always answers.
const EFFECTS: StringName = &"Effects"
## Things in the world: steps, animals, engines.
const WORLD: StringName = &"World"
## Birds, wind, rain, water.
const AMBIENCE: StringName = &"Ambience"
const MUSIC: StringName = &"Music"

## Bus: decibels when [nothing is said, somebody speaks, the world stands still].
const LEVELS: Dictionary[StringName, Array] = {
	EFFECTS: [0.0, -18.0, 0.0],
	WORLD: [0.0, -14.0, -14.0],
	AMBIENCE: [-9.0, -24.0, -24.0],
	MUSIC: [-10.0, -26.0, -80.0],
}
const SILENT: float = -80.0
## Seconds to make room for a voice, and to come back when nothing has been said for HOLD.
const DOWN: float = 0.12
const UP: float = 1.6
const HOLD: float = 0.8

## The share of its loudness each bus has now, 0..1.
var _share: Dictionary[StringName, float] = {}
var _quiet_for: float = HOLD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in LEVELS:
		var i: int = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, bus)
		_share[bus] = db_to_linear(goal(bus))
	# Many sounds at once never add up to something loud.
	var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)


## Where a bus belongs right now (decibels).
func goal(bus: StringName) -> float:
	if VoiceListener.is_listening():
		return SILENT
	if bus == MUSIC and not bool(SaveSystem.settings.get("music", true)):
		return SILENT
	var levels: Array = LEVELS[bus]
	# His own click is answered at once; the rest waits until the talking is really over.
	var talking: bool = Speech.is_speaking() if bus == EFFECTS else _quiet_for < HOLD
	var level: float = levels[1] if talking else levels[0]
	return minf(level, levels[2]) if get_tree().paused else level


func _process(delta: float) -> void:
	_quiet_for = 0.0 if Speech.is_speaking() else _quiet_for + delta
	for bus: StringName in LEVELS:
		var to: float = db_to_linear(goal(bus))
		var seconds: float = DOWN if to < _share[bus] or bus == EFFECTS else UP
		_share[bus] = lerpf(_share[bus], to, 1.0 - exp(-3.0 * delta / seconds))
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), _share[bus])
