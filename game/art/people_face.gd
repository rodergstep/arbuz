class_name PeopleFace
extends Node
## Blinks now and then, and moves the mouth with the voice while its owner speaks. Child of a new
## character model (PeopleModel).

const BLINK_EVERY: Vector2 = Vector2(2.2, 5.5)
const CLOSING: float = 0.045
const SHUT: float = 0.05
const OPENING: float = 0.1
## How fast the mouth follows the voice (1/s): quick enough for syllables, too slow to flutter.
const MOUTH_SPEED: float = 16.0

## True for those who say lines; speaker as in Speech ("" = Tygrytsa).
var speaks: bool = false
var speaker: String = ""

var _face: MeshInstance3D
var _blink: int = -1
var _talk: int = -1
var _wait: float = 1.5
var _since: float = -1.0
var _open: float = 0.0


func _ready() -> void:
	_face = get_parent().find_child("Face", true, false) as MeshInstance3D
	if _face == null:
		set_process(false)
		return
	_blink = _face.find_blend_shape_by_name(&"blink")
	_talk = _face.find_blend_shape_by_name(&"talk")


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_since = 0.0
		_wait = randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	if _since >= 0.0:
		_since += delta
		_face.set_blend_shape_value(_blink, _lids(_since))
		if _since > CLOSING + SHUT + OPENING:
			_since = -1.0
	if not speaks:
		return
	var goal: float = Speech.mouth_open(speaker)
	if goal == 0.0 and _open == 0.0:
		return
	_open = lerpf(_open, goal, minf(1.0, MOUTH_SPEED * delta))
	if goal == 0.0 and _open < 0.01:
		_open = 0.0
	_face.set_blend_shape_value(_talk, _open)


static func _lids(t: float) -> float:
	if t < CLOSING:
		return t / CLOSING
	return 1.0 - smoothstep(CLOSING + SHUT, CLOSING + SHUT + OPENING, t)
