class_name Swing
extends Clickable
## A wooden swing he can sit on. It swings him by itself; another click pushes it higher. When he has had a
## good long go it slows down and he gets off, or at once when he wants to go somewhere (Hero.get_off).
## The model: tools/blender/play_things.py.

## The beam's height, and from there down to the top of the seat (as in the model).
const HIGH: float = 2.5
const LONG: float = 1.98
## In front of the seat: here he gets on and off (metres).
const STEP: float = 1.35
## How far it swings (radians): when he sits down, for each push, at most, and by itself in the wind.
const GENTLE: float = 0.34
const PUSH: float = 0.13
const MOST: float = 0.68
const WIND: float = 0.012
## So long it goes on after the last push (seconds), and slower than this he gets off.
const GO: float = 12.0
const OVER: float = 0.10

var rider: Hero

var _hang: Node3D
var _see: SeeThrough
var _far: float = WIND
var _want: float = WIND
var _phase: float = 0.0
var _left: float = 0.0


func stand(at: Vector3, yaw_deg: float) -> void:
	var word: WordEntry = WordDB.get_word(&"swing")
	setup(word.id, word.uk, word.en, Props.make(word.id), Vector3(3.0, 3.0, 2.2))
	_hang = visual.find_child("Hang", true, false)
	var parts: Array[MeshInstance3D] = []
	parts.assign(visual.find_children("*", "MeshInstance3D", true, false))
	_see = SeeThrough.watch(parts[0], parts.slice(1))
	rotation_degrees.y = yaw_deg
	position = at
	Solids.attach(self, "swing")


## Where he stands to get on.
func step() -> Vector3:
	var spot: Vector3 = global_transform * Vector3(0, 0, STEP)
	return Land.place(Vector3(spot.x, 0, spot.z))


func take(who: Hero) -> void:
	rider = who
	_see.stays = true
	_want = GENTLE
	_left = GO
	_phase = 0.0
	_far = 0.0


func push() -> void:
	_want = minf(_want + PUSH, MOST)
	_left = GO


func let_go() -> void:
	rider = null
	_see.stays = false
	_want = WIND


func _physics_process(delta: float) -> void:
	var was: float = sin(_phase)
	_phase = fposmod(_phase + sqrt(9.8 / LONG) * delta, TAU)
	if rider != null:
		_left -= delta
		if _left <= 0.0:
			_want = 0.0
	# It takes a few swings to get high, and to come to rest.
	_far = move_toward(_far, _want, (0.09 if _want > _far else 0.07) * delta)
	var now: float = sin(_phase)
	_hang.rotation.x = -_far * now
	if rider == null:
		return
	if was < 0.0 and now >= 0.0 and _far > 0.15:
		Sfx.play_at(&"creak", global_position + Vector3(0, HIGH, 0))
	if _left <= 0.0 and _far < OVER:
		rider.get_off()
		return
	# Legs out when it goes forward, under him when it goes back.
	rider.ride(_hang.global_transform.translated_local(Vector3(0, -LONG, 0)), cos(_phase) * _far / GENTLE)
