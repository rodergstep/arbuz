class_name Hero
extends Walker
## The hero: a little boy (PeopleModel). Click to walk with pathfinding, hold to follow the
## cursor, arrow keys or the stick to walk directly; a stick pushed a little makes him stroll. Reports
## arrival; never judges anything. How he moves is in Walker.

signal arrived

const RADIUS: float = 0.4
## Nearer than this he is there.
const THERE: float = 0.25
## No nearer to the goal for this long: something is in the way, he tries another way round, a few times.
const PATIENCE: float = 0.5
const TRIES: int = 4
## Steering with the camera behind him: how fast a side arrow turns his way (radians a second), how far he
## sets off to that side from standing, and how long he may let go of the keys and still go on his way.
const STEER: float = 0.7
const STEER_START: float = 0.8
const KEEP_WAY: float = 0.35

## When false, the move actions don't steer the hero (for example while choosing a card).
var keyboard_enabled: bool = true

var _has_target: bool = false
var _head: Node3D
var _hat: Node3D
var _nearest: float = INF
var _stuck: float = 0.0
var _tries: int = 0
## Where the arrows lead him (radians, like PlayCamera.yaw), and how long ago they last did.
var _way_yaw: float = 0.0
var _let_go: float = INF
var _turned_back: bool = false
## The swing he sits on.
var _seat: Swing
## The duck he pushes or pulls, and his right hand, which holds its cord.
var _duck: PushDuck
var _hand: BoneAttachment3D


func _ready() -> void:
	collision_layer = Blocks.LAYER_HERO
	collision_mask = Blocks.SOLID
	_build(RADIUS, 1.4)
	_model = PeopleModel.make("boy")
	_model.scale = Vector3.ONE * 1.35
	_body.add_child(_model)
	# He starts facing the camera (south), so his face is seen.
	_body.rotation.y = PI
	_head = _model.find_child("Head", true, false) as Node3D
	_hand = BoneAttachment3D.new()
	(_model.find_children("*", "Skeleton3D", true, false)[0] as Node).add_child(_hand)
	_hand.bone_name = "hand_r"
	if SaveSystem.settings.has("hat"):
		set_hat(StringName(String(SaveSystem.settings["hat"])))


func go_to(point: Vector3) -> void:
	get_off()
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
	if _seat != null:
		if input.length() <= 0.1:
			return  # The swing moves him.
		get_off()
	if _duck != null:
		if input.length() <= 0.1:
			_haul(delta)
			return
		get_off()
	var wish: Vector3 = Vector3.ZERO
	if input.length() > 0.1:
		_has_target = false
		wish = _steered(input, delta) * RUN
	elif _has_target:
		wish = _along_path(delta)
	_set_hands(0.0, delta)
	_let_go = 0.0 if input.length() > 0.1 else _let_go + delta
	_go(delta, wish)
	PeopleModel.move(_model, pace(), get_floor_normal() if is_on_floor() else Vector3.UP)


## Sits down on a swing. Only what is seen of him swings: he himself stays in the middle, so the camera and
## Tygrytsa keep still.
func sit(swing: Swing) -> void:
	stop()
	land()
	velocity = Vector3.ZERO
	_shape.disabled = true
	global_position = Land.place(Vector3(swing.global_position.x, 0, swing.global_position.z))
	_seat = swing
	swing.take(self)


## Takes hold of the duck: from now on he goes where it goes.
func haul(duck: PushDuck) -> void:
	get_off()
	stop()
	land()
	_duck = duck
	duck.take(self)


func is_hauling() -> bool:
	return _duck != null


func is_pulling() -> bool:
	return _duck != null and _duck.is_pulled()


## Where he goes with the duck (flat, one metre long).
func haul_way() -> Vector3:
	return _duck.way()


## From where he and the duck are both seen well (PushDuck.side_yaw).
func haul_yaw() -> float:
	return _duck.side_yaw()


## Where he holds the cord.
func hand() -> Vector3:
	return _hand.global_position


func _haul(delta: float) -> void:
	_set_hands(-1.0 if _duck.is_pulled() else 1.0, delta)
	var way: Vector3 = _flat(_duck.step() - global_position)
	_go(delta, (way * 6.0).limit_length(RUN * 0.6) if way.length() > 0.04 else Vector3.ZERO)
	PeopleModel.move(_model, pace(), get_floor_normal() if is_on_floor() else Vector3.UP)


func _set_hands(goal: float, delta: float) -> void:
	var gait: PeopleGait = _model.get_meta(PeopleModel.GAIT, null)
	if gait != null:
		gait.hands = move_toward(gait.hands, goal, 5.0 * delta)


func is_seated() -> bool:
	return _seat != null


## Down from the swing, to a free place in front of it, or his hands off the duck; else nothing happens.
func get_off() -> void:
	if _duck != null:
		_duck.let_go()
		_duck = null
	if _seat == null:
		return
	var swing: Swing = _seat
	_seat = null
	swing.let_go()
	var gait: PeopleGait = _model.get_meta(PeopleModel.GAIT, null)
	if gait != null:
		gait.ride = 0.0
	_body.transform = Transform3D(Basis(Vector3.UP, swing.global_rotation.y + PI), Vector3.ZERO)
	global_position = TownPaths.place_beside(self, global_position, swing.step(), [get_rid()])
	_shape.disabled = false
	_let_go = INF


## The swing puts him on its seat; `legs`: 1 stretched out in front, -1 pulled in.
func ride(seat: Transform3D, legs: float) -> void:
	var gait: PeopleGait = _model.get_meta(PeopleModel.GAIT, null)
	if gait == null:
		return
	gait.ride = 1.0
	gait.legs = legs
	var turned: Basis = seat.basis.orthonormalized() * Basis(Vector3.UP, PI)
	_body.global_transform = Transform3D(turned, seat.origin - turned.y * gait.seat_height() * _model.scale.y)
	PeopleModel.move(_model, 0.0)


## From the swing Space only gets him down, and from the duck away.
func jump() -> bool:
	if _seat != null or _duck != null:
		get_off()
		return false
	return super.jump()


func pace() -> float:
	return 0.0 if _seat != null else super.pace()


## Which way he looks (radians, like PlayCamera.yaw).
func heading() -> float:
	return _body.rotation.y


## The camera is behind him: up is forward, left and right walk a curve, down turns him round once.
func _steered(input: Vector2, delta: float) -> Vector3:
	var back: bool = input.y > 0.5
	if _let_go > KEEP_WAY:
		# He sets off as the picture shows it: up is into the picture.
		_way_yaw = PlayCamera.yaw - signf(input.x) * STEER_START * float(absf(input.x) > 0.3)
		if back:
			_way_yaw = PlayCamera.yaw + PI
	elif back and not _turned_back:
		_way_yaw += PI
	else:
		_way_yaw -= input.x * STEER * delta
	_turned_back = back
	# Tygrytsa runs behind him: turning back he goes round her, not into her.
	return _round(Vector3.FORWARD.rotated(Vector3.UP, _way_yaw), LOOK) * minf(input.length(), 1.0)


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


## Puts a hat on his head (from Props: cap, sun_hat, crown); &"" takes it off.
func set_hat(id: StringName) -> void:
	if _hat != null:
		_hat.queue_free()
		_hat = null
	if id == &"":
		return
	_hat = Props.make(id)
	_hat.position = Vector3(0, 0.42, 0)
	_hat.scale = Vector3.ONE * 0.55
	_head.add_child(_hat)
