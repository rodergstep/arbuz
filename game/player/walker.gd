class_name Walker
extends CharacterBody3D
## Somebody on two feet, the boy or Tygrytsa: a solid body that gathers speed, brakes, turns into its way,
## leans, keeps its feet on slopes and goes round whoever stands in the way. Its steps are made by
## PeopleGait from the speed it really has. Hero and Companion decide where to go.

const RUN: float = 3.6
const ACCEL: float = 11.0
const BRAKE: float = 15.0
## Turning round on the spot may be quicker than setting off, or he feels heavy.
const TURN_ACCEL: float = 22.0
const TURN_SPEED: float = 11.0
const GRAVITY: float = 20.0
## How far ahead it looks for somebody in the way, and the turns it tries then (degrees).
const LOOK: float = 1.5
const DODGES: Array[float] = [30.0, 60.0, 90.0]
## It leans into speeding up and into bends, at most this much (radians).
const MAX_LEAN: float = 0.14

var _body: Node3D
var _model: Node3D
var _path: PathWalk = PathWalk.new()
## The side it last went round somebody: it keeps to it, so it never dithers.
var _side: float = 1.0
var _shape: CollisionShape3D
var _was_flat: Vector3 = Vector3.ZERO
var _lean: Vector2 = Vector2.ZERO


## The solid capsule and the holder that turns; the model is put into _body by the owner.
func _build(radius: float, height: float) -> void:
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.4
	floor_constant_speed = true
	_shape = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	_shape.shape = capsule
	_shape.position.y = height / 2.0
	add_child(_shape)
	_body = Node3D.new()
	add_child(_body)


## Metres a second over the ground, as it really went in the last step.
func pace() -> float:
	return _flat(get_real_velocity()).length()


## One step of moving: `wish` is the velocity it would like (flat). Call once each physics frame.
func _go(delta: float, wish: Vector3) -> void:
	var flat: Vector3 = _flat(velocity)
	var rate: float = BRAKE
	if wish.length() > 0.1:
		rate = ACCEL if flat.dot(wish) >= flat.length() * wish.length() * 0.7 else TURN_ACCEL
		if wish.length() < flat.length():
			rate = maxf(rate, BRAKE)
	flat = flat.move_toward(wish, rate * delta)
	velocity = Vector3(flat.x, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, flat.z)
	move_and_slide()
	Solids.kick(self, flat.length())
	if wish.length() > 0.1:
		_turn_to(wish, delta)
	_lean_into(delta)


func _turn_to(way: Vector3, delta: float) -> void:
	var yaw: float = atan2(-way.x, -way.z)
	_body.rotation.y = lerp_angle(_body.rotation.y, yaw, 1.0 - exp(-TURN_SPEED * delta))


## Forward when it speeds up, back when it brakes, and into a bend.
func _lean_into(delta: float) -> void:
	var now: Vector3 = _flat(get_real_velocity())
	var push: Vector3 = (now - _was_flat) / maxf(delta, 0.001)
	_was_flat = now
	# Bumping into a wall is no reason to bow.
	push = push.limit_length(TURN_ACCEL)
	var own: Vector3 = _body.basis.inverse() * push
	var goal: Vector2 = Vector2(own.z, -own.x) * (0.008 if now.length() > 0.3 else 0.0)
	_lean = _lean.lerp(goal.limit_length(MAX_LEAN), 1.0 - exp(-7.0 * delta))
	_body.rotation.x = _lean.x
	_body.rotation.z = _lean.y


## The way to go when somebody who is on no map (a villager, a cow, his car) stands in the way of `way`:
## round them, on the side that is open.
func _round(way: Vector3, reach: float) -> Vector3:
	var look: float = minf(LOOK, reach)
	if look < 0.2 or _open(way, look, Blocks.LAYER_FRIEND | Blocks.LAYER_CAR) > 0.95:
		return way
	for turn: float in DODGES:
		for side: float in [_side, -_side]:
			var other: Vector3 = way.rotated(Vector3.UP, deg_to_rad(turn * side))
			if _open(other, LOOK * 0.8, Blocks.SOLID & ~Blocks.LAYER_BALL) > 0.95:
				_side = side
				return other
	return way


func _open(way: Vector3, reach: float, mask: int) -> float:
	var to: Vector3 = global_position + way * reach
	var rise: float = (
		Land.height(Vector2(to.x, to.z)) - Land.height(Vector2(global_position.x, global_position.z))
	)
	return Solids.free_way(
		get_world_3d(),
		global_position + Vector3(0, 0.75, 0),
		way * reach + Vector3(0, rise, 0),
		0.36,
		mask,
		[get_rid()]
	)


## Shut in by somebody on no map: plans a way round. False when there is none.
func _go_round() -> bool:
	var map: RID = get_world_3d().navigation_map
	return (
		_path.round_vehicle(get_world_3d(), map, global_position, 0.4, [get_rid()])
		or _path.detour(get_world_3d(), map, global_position, 0.4, [2.0, 3.5, 5.5], [get_rid()])
	)


## The speed from which it can still stop `left` metres on.
static func _stopping(left: float) -> float:
	return sqrt(2.0 * BRAKE * 0.5 * maxf(left, 0.0))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
