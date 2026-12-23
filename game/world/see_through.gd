class_name SeeThrough
extends Node
## Put under a building or a big thing: when it stands between the play camera and him (or his car), or the
## camera stands inside it, it fades out and leaves only its shadow.

const FADE: float = 0.25
## How far a vehicle fades that lets his car drive through it.
const GHOST: float = 0.6

## It lets his car through just now (TownLife).
var ghost: bool = false
## He is on it just now (Swing): then it stays, whatever stands where.
var stays: bool = false

var _box: AABB
var _thing: MeshInstance3D
var _parts: Array[MeshInstance3D] = []
var _gone: float = 0.0


## `also` fades together with it (a house's stone footing).
static func watch(thing: MeshInstance3D, also: Array[MeshInstance3D] = []) -> SeeThrough:
	var see: SeeThrough = SeeThrough.new()
	see._parts = [thing]
	see._parts.append_array(also)
	for part: MeshInstance3D in see._parts:
		part.add_to_group(&"fades")
	thing.add_child(see)
	return see


func _ready() -> void:
	_thing = get_parent()
	# Of all its parts together: a bus is a body, windows and wheels.
	_box = _thing.get_aabb()
	var back: Transform3D = _thing.global_transform.affine_inverse()
	for part: MeshInstance3D in _parts:
		_box = _box.merge(back * part.global_transform * part.get_aabb())
	_box = _box.grow(0.3)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var back: Transform3D = _thing.global_transform.affine_inverse()
	var eye: Vector3 = back * camera.global_position
	var focus: Vector3 = back * PlayCamera.focus
	var hides: bool = _box.has_point(eye) or _box.intersects_segment(eye, focus) != null
	var goal: float = 1.0 if hides and not stays else (GHOST if ghost else 0.0)
	if is_equal_approx(goal, _gone):
		return
	_gone = move_toward(_gone, goal, delta / FADE)
	for part: MeshInstance3D in _parts:
		part.transparency = _gone
		part.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			if _gone >= 1.0
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		)
