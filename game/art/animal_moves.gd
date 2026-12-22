class_name AnimalMoves
extends Node
## Moves an animal: its legs step as fast as it really travels (nobody has to
## tell it), and at rest it breathes, looks about, swings its tail and sometimes grazes. The bones come
## from tools/blender/animal_bones.py; all of them rest upright, so every turn here is in the model's
## own directions (x to its right, y up, -z ahead).

## How deep a swimming duck sits, so that its feet are under the water.
const SWIMS: float = 0.15


## How one kind of animal moves.
class Ways:
	var leg: float  ## hip to ground, metres
	var swing: float  ## how far a leg swings, radians
	var graze: Vector2 = Vector2.ZERO  ## neck and head turned down to the grass; zero: never
	var tail: Vector3  ## the tail's swing, radians
	var tail_speed: float
	var waddle: float = 0.0

	func _init(leg_length: float, leg_swing: float, tail_swing: Vector3, speed: float) -> void:
		leg = leg_length
		swing = leg_swing
		tail = tail_swing
		tail_speed = speed


## Faster than this it did not walk, it was put somewhere else.
const JUMP: float = 9.0
const LEGS: Array[String] = ["FL", "BR", "FR", "BL"]

static var _ways: Dictionary[String, Ways] = {}

## Off on the cards: there he should see its face.
var grazes: bool = true
## Turns its head this far back to the viewer (a card where it stands sideways).
var glance: float = 0.0
## Lifts its head again and again, as if calling (a card where it says something).
var calls: bool = false

var _way: Ways
var _holder: Node3D
var _skeleton: Skeleton3D
var _bones: Dictionary[String, int] = {}
var _was: Vector3
var _speed: float = 0.0
var _walk: float = 0.0
var _phase: float = 0.0
var _time: float = 0.0
var _graze: float = 0.0


## The model with its real materials and its bones, moving by itself.
static func make(model_name: String, scene: PackedScene) -> Node3D:
	var root: Node3D = scene.instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		for i: int in part.mesh.get_surface_count():
			var surface: String = part.mesh.surface_get_material(i).resource_name
			part.set_surface_override_material(i, RealMaterials.get_material(surface))
	var moves: AnimalMoves = AnimalMoves.new()
	moves.name = "Moves"
	moves._way = _ways_of(model_name)
	moves._holder = root
	moves._skeleton = root.find_children("*", "Skeleton3D", true, false)[0]
	for i: int in moves._skeleton.get_bone_count():
		moves._bones[moves._skeleton.get_bone_name(i)] = i
	root.add_child(moves)
	return root


## The mover of an animal somewhere inside `thing` (null when there is none).
static func of(thing: Node) -> AnimalMoves:
	return thing.find_child("Moves", true, false) as AnimalMoves


static func _ways_of(model_name: String) -> Ways:
	if _ways.is_empty():
		_ways["cow"] = Ways.new(0.80, 0.34, Vector3(0.10, 0.0, 0.28), 1.7)
		_ways["cow"].graze = Vector2(-0.95, -0.45)
		_ways["sheep"] = Ways.new(0.50, 0.40, Vector3(0.0, 0.0, 0.22), 5.0)
		_ways["sheep"].graze = Vector2(-1.0, -0.45)
		_ways["pig"] = Ways.new(0.38, 0.44, Vector3(0.0, 0.22, 0.12), 6.0)
		_ways["dog"] = Ways.new(0.42, 0.48, Vector3(0.0, 0.42, 0.0), 11.0)
		_ways["cat"] = Ways.new(0.34, 0.46, Vector3(0.0, 0.0, 0.30), 2.2)
		_ways["lion"] = Ways.new(0.74, 0.36, Vector3(0.0, 0.34, 0.0), 2.0)
		_ways["duck"] = Ways.new(0.14, 0.62, Vector3.ZERO, 0.0)
		_ways["duck"].waddle = 0.12
	return _ways[model_name]


func _ready() -> void:
	# Each one breathes and looks about in its own time.
	_time = randf() * 60.0
	_phase = randf()
	_was = _holder.global_position


func _process(delta: float) -> void:
	if delta <= 0.0 or not _holder.is_visible_in_tree():
		return
	_time += delta
	var here: Vector3 = _holder.global_position
	var step: Vector3 = here - _was
	_was = here
	var speed: float = Vector2(step.x, step.z).length() / delta
	if speed < JUMP:
		_speed = lerpf(_speed, speed, minf(1.0, 10.0 * delta))
	_walk = move_toward(_walk, 1.0 if _speed > 0.15 else 0.0, 4.0 * delta)
	# While a foot is down, the leg turns back exactly as far as the body goes ahead.
	var size: float = _holder.global_basis.get_scale().x
	_phase = fposmod(_phase + _speed * delta / (4.0 * _way.swing * _way.leg * size), 1.0)
	_move_legs()
	_move_body(delta)


func _move_legs() -> void:
	for i: int in LEGS.size():
		if not _bones.has("Leg" + LEGS[i]):
			continue
		# Two legs across from each other step together.
		var at: float = _phase * TAU + (0.0 if i < 2 else PI) + (0.35 if i % 2 == 1 else 0.0)
		_turn("Leg" + LEGS[i], Vector3(sin(at) * _way.swing * _walk, 0, 0))
		# The knee folds while the leg comes forward.
		_turn("Shin" + LEGS[i], Vector3(-maxf(0.0, cos(at)) * _way.swing * 1.7 * _walk, 0, 0))


func _move_body(delta: float) -> void:
	var step: float = _phase * TAU
	var rest: float = 1.0 - _walk
	var body: Vector3 = Vector3(0, 0, sin(step) * _way.waddle * _walk)
	_turn("Body", body)
	var bounce: float = absf(sin(step)) * 0.035 * _way.leg * _walk + sin(_time * 1.9) * 0.004 * rest
	_skeleton.set_bone_pose_position(_bones["Body"], Vector3(0, bounce, 0))
	# Down to the grass for a while, then up again.
	var hungry: bool = grazes and _walk < 0.1 and fmod(_time, 15.0) > 9.0
	_graze = move_toward(_graze, 1.0 if hungry else 0.0, 0.7 * delta)
	var down: float = smoothstep(0.0, 1.0, _graze)
	var look: Vector3 = Vector3(
		sin(_time * 0.9) * 0.05, sin(_time * 0.37) * sin(_time * 0.83 + 1.0) * 0.45, sin(_time * 0.53) * 0.06
	)
	look *= lerpf(1.0, 0.25, maxf(_walk, down))
	if glance != 0.0:
		look.y = glance + look.y * 0.35
	look.x += sin(step * 2.0) * 0.05 * _walk + sin(_time * 7.0) * 0.05 * down
	if calls:
		var call_out: float = fmod(_time, 1.6) / 0.7
		look.x += sin(minf(call_out, 1.0) * PI) * 0.28
	if _bones.has("Neck"):
		_turn("Neck", Vector3(_way.graze.x * down + look.x * 0.4, look.y * 0.4, 0))
		_turn("Head", Vector3(_way.graze.y * down + look.x * 0.6, look.y * 0.6, look.z))
	else:
		_turn("Head", look)
	# A tail that never quite stops, with livelier moments.
	var lively: float = 0.35 + 0.65 * smoothstep(-0.2, 0.6, sin(_time * 0.7))
	_turn("Tail", _way.tail * sin(_time * _way.tail_speed) * lively)


func _turn(bone: String, turn: Vector3) -> void:
	if _bones.has(bone):
		_skeleton.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(turn))
