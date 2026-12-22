class_name StoryNpc
extends Node3D
## A town character from assets/models (the baker, the toy maker…): stands, faces the hero,
## waves when greeting or cheering. What they say is in content/talks/talks.csv (Talks).

var _model: Node3D
var _waving: float = 0.0
var _walking: bool = false
## Metres a second it really goes, from where it was in the last frame.
var _speed: float = 0.0
var _was: Vector3 = Vector3.ZERO


func setup(model_name: String) -> void:
	_model = Models.make(model_name)
	add_child(_model)
	Solids.attach(self, "person")


func wave(seconds: float = 2.0) -> void:
	_waving = seconds


func face(pos: Vector3) -> void:
	var to: Vector3 = pos - global_position
	to.y = 0.0
	if to.length() > 0.1:
		rotation.y = atan2(-to.x, -to.z)


## Walks to a spot, then turns to look at look_at.
func walk_to(pos: Vector3, seconds: float, look_at: Vector3) -> void:
	face(pos)
	_walking = true
	_speed = 0.0
	_was = global_position
	var tween: Tween = create_tween()
	tween.tween_property(self, "global_position", Land.place(Vector3(pos.x, 0, pos.z)), seconds).set_trans(
		Tween.TRANS_SINE
	)
	tween.tween_callback(
		func() -> void:
			_walking = false
			face(look_at)
	)


func _process(delta: float) -> void:
	_waving = maxf(0.0, _waving - delta)
	if not _walking and _waving > 0.0:
		PeopleModel.wave(_model, true)
		return
	PeopleModel.wave(_model, false)
	var step: float = global_position.distance_to(_was) / maxf(delta, 0.001)
	_speed = lerpf(_speed, step, 1.0 - exp(-12.0 * delta))
	_was = global_position
	var at: Vector2 = Vector2(global_position.x, global_position.z)
	PeopleModel.move(_model, _speed if _walking else 0.0, Land.normal(at))
