class_name Hero
extends Walker
## The hero: a little boy (assets/models/boy.glb). Click to walk with pathfinding, hold to follow the
## cursor, arrow keys or the stick to walk directly; a stick pushed a little makes him stroll. Reports
## arrival; never judges anything. How he moves is in Walker.

signal arrived

const RADIUS: float = 0.4
## Nearer than this he is there.
const THERE: float = 0.25
## No nearer to the goal for this long: something is in the way, he tries another way round, a few times.
const PATIENCE: float = 0.5
const TRIES: int = 4

## When false, the move actions don't steer the hero (for example while choosing a card).
var keyboard_enabled: bool = true

var _has_target: bool = false
var _limbs: Dictionary[String, Node3D] = {}
var _walk_phase: float = 0.0
var _hat: Node3D
var _nearest: float = INF
var _stuck: float = 0.0
var _tries: int = 0


func _ready() -> void:
	collision_layer = Blocks.LAYER_HERO
	collision_mask = Blocks.SOLID
	_build(RADIUS, 1.4)
	_model = PeopleModel.make("boy")
	_model.scale = Vector3.ONE * 1.35
	_body.add_child(_model)
	# He starts facing the camera (south), so his face is seen.
	_body.rotation.y = PI
	for joint: String in ["LegL", "LegR", "ArmL", "ArmR", "Head"]:
		_limbs[joint] = _model.find_child(joint, true, false) as Node3D
	if SaveSystem.settings.has("hat"):
		set_hat(StringName(String(SaveSystem.settings["hat"])))


func go_to(point: Vector3) -> void:
	# While the button is held this comes many times a second: only a new goal starts the patience anew.
	if not _has_target or _path.end().distance_to(point) > 1.0:
		_nearest = INF
		_stuck = 0.0
		_tries = 0
	elif _tries > 0:
		return  # The same goal, and he is on his way round something.
	_path.plan(get_world_3d().navigation_map, global_position, point)
	_has_target = true


## He comes to a stop in a step or so.
func stop() -> void:
	_has_target = false


func is_walking() -> bool:
	return _has_target


func _physics_process(delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if keyboard_enabled:
		input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var wish: Vector3 = Vector3.ZERO
	if input.length() > 0.1:
		_has_target = false
		wish = Vector3(input.x, 0.0, input.y) * RUN
	elif _has_target:
		wish = _along_path(delta)
	_go(delta, wish)
	_animate(delta, pace() > 0.2)


func _along_path(delta: float) -> Vector3:
	var left: float = _path.left(global_position)
	if left < _nearest - 0.15:
		_nearest = left
		_stuck = 0.0
	else:
		_stuck += delta
	if _stuck > PATIENCE:
		_tries += 1
		_stuck = 0.0
		_nearest = INF
		if _tries > TRIES:
			left = 0.0
		elif not _go_round():
			# Shut in for now (a pig in the gateway): it makes way soon, so he tries the plain way again.
			_path.plan(get_world_3d().navigation_map, global_position, _path.end())
			left = _path.left(global_position)
		else:
			left = _path.left(global_position)
	if left < THERE:
		_has_target = false
		arrived.emit()
		return Vector3.ZERO
	# He slows down for the last steps instead of stopping dead.
	return _round(_path.way(global_position), left) * clampf(_stopping(left), 0.8, RUN)


## Arms and legs swing while he walks; a small bob; standing still, a gentle sway.
func _animate(delta: float, moving: bool) -> void:
	if PeopleModel.player_of(_model) != null:
		PeopleModel.move(_model, pace(), get_floor_normal() if is_on_floor() else Vector3.UP)
		return
	_walk_phase += delta * (10.0 if moving else 2.0)
	var swing: float = sin(_walk_phase) * (0.7 if moving else 0.0)
	if _limbs["LegL"] != null:
		_limbs["LegL"].rotation.x = swing
		_limbs["LegR"].rotation.x = -swing
	if _limbs["ArmL"] != null:
		_limbs["ArmL"].rotation.x = -swing * 0.8
		_limbs["ArmR"].rotation.x = swing * 0.8
	if _limbs["Head"] != null:
		_limbs["Head"].rotation.z = sin(_walk_phase * 0.5) * (0.05 if moving else 0.03)
	_model.position.y = absf(sin(_walk_phase)) * (0.06 if moving else 0.0)


## Puts a hat on his head (from Props: cap, sun_hat, crown); &"" takes it off.
func set_hat(id: StringName) -> void:
	if _hat != null:
		_hat.queue_free()
		_hat = null
	var head: Node3D = _limbs.get("Head")
	if id == &"" or head == null:
		return
	_hat = Props.make(id)
	_hat.position = Vector3(0, 0.42, 0)
	_hat.scale = Vector3.ONE * 0.55
	head.add_child(_hat)
