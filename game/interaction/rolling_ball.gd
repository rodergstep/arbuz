class_name RollingBall
extends RigidBody3D
## A ball he can run into: it rolls away with a little hop, bounces off walls and slows down on the grass.
## It carries its Clickable with it, so the word, the card and the find task go where the ball goes. When
## it has rolled far from its place and nobody looks, it is back where it was.

## Somebody kicked it.
signal kicked

const HOP: float = 1.1
const FAR: float = 12.0
## So much room a kick wants before a wall (metres).
const OPEN: float = 2.5
const KICK_PAUSE: float = 0.35
## A kick sends it off a bit faster than he runs, and never faster than this.
const LIVELY: float = 1.35
const FASTEST: float = 7.0
## Slower than this it comes to rest, unless the ground is steeper than GENTLE (the up part of its normal).
const SLOW: float = 0.45
const GENTLE: float = 0.9

var _thing: Clickable
var _spin: Node3D
var _radius: float = 0.4
var _home: Vector3
var _pause: float = 0.0
var _speed_was: float = 0.0


## Makes the clickable ball `thing` (already in its place in the town) roll.
static func attach(thing: Clickable) -> RollingBall:
	var ball: RollingBall = RollingBall.new()
	ball._thing = thing
	ball._radius = maxf(Clickable.box_of(thing.visual).size.y / 2.0, 0.1)
	ball._home = Land.place(Vector3(thing.global_position.x, 0, thing.global_position.z))
	# Everything drawn hangs on one node that turns round the ball's middle.
	ball._spin = Node3D.new()
	for part: Node in thing.visual.get_children():
		thing.visual.remove_child(part)
		ball._spin.add_child(part)
		(part as Node3D).position.y -= ball._radius
	ball._spin.position.y = ball._radius
	thing.visual.add_child(ball._spin)
	thing.add_child(ball)
	return ball


func _ready() -> void:
	top_level = true
	collision_layer = Blocks.LAYER_BALL
	collision_mask = Blocks.STILL | Blocks.LAYER_FRIEND | Blocks.LAYER_HERO | Blocks.LAYER_CAR
	mass = 0.4
	linear_damp = 0.55
	angular_damp = 0.8
	continuous_cd = true
	var skin: PhysicsMaterial = PhysicsMaterial.new()
	skin.bounce = 0.45
	skin.friction = 0.8
	physics_material_override = skin
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_bump.unbind(1))
	var shape: CollisionShape3D = CollisionShape3D.new()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = _radius
	shape.shape = ball
	add_child(shape)
	global_position = _home + Vector3(0, _radius, 0)


## Sent off along `way` by somebody who runs at `speed`; `hop`: how fast it goes up.
func kick(way: Vector3, speed: float, hop: float = HOP) -> void:
	way.y = 0.0
	if way.length() < 0.1:
		return
	way = way.normalized()
	var goal: float = minf(maxf(speed, 1.0) * LIVELY, FASTEST)
	var missing: float = goal - linear_velocity.dot(way)
	if missing <= 0.0:
		return
	apply_central_impulse(way * missing * mass)
	if _pause <= 0.0:
		_pause = KICK_PAUSE
		apply_central_impulse(Vector3.UP * hop * mass)
		Sfx.play_at(&"ball", global_position)
		EventLog.log_event(&"ball_kick")
		kicked.emit()


## Where it can roll: `way`, or as near to it as the walls allow, so a ball in a corner comes out again.
func open_way(way: Vector3) -> Vector3:
	way = Vector3(way.x, 0.0, way.z).normalized()
	for turn: int in [0, 45, -45, 90, -90, 135, -135]:
		var there: Vector3 = way.rotated(Vector3.UP, deg_to_rad(turn))
		var wall: KinematicCollision3D = KinematicCollision3D.new()
		var hits: bool = test_move(global_transform.translated(Vector3.UP * 0.25), there * OPEN, wall)
		if not hits or wall.get_normal().y > 0.6:  # It rolls up a bank.
			return there
	return way


func _physics_process(delta: float) -> void:
	_pause = maxf(0.0, _pause - delta)
	_speed_was = linear_velocity.length()
	if _pause <= 0.0 and linear_velocity.length() < SLOW and _lies_gently():
		# Grass and sand hold a slow ball: it doesn't creep down every slope by itself.
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
	var off: Vector3 = global_position - _home
	if off.y < -4.0 or (off.length() > FAR and sleeping_or_slow() and not _is_seen()):
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_position = _home + Vector3(0, _radius, 0)
	_thing.global_position = global_position - Vector3(0, _radius, 0)
	_spin.basis = global_basis.orthonormalized()


## It lands or hits a wall: the harder, the louder. The kick itself has just been heard.
func _on_bump() -> void:
	var hard: float = _speed_was / FASTEST
	if hard > 0.15 and _pause <= KICK_PAUSE - 0.12:
		Sfx.play_at(&"ball", global_position, linear_to_db(minf(hard, 1.0)) - 3.0)


func _lies_gently() -> bool:
	var here: Vector2 = Vector2(global_position.x, global_position.z)
	return Land.normal(here).y > GENTLE and global_position.y - Land.height(here) < _radius + 0.15


func sleeping_or_slow() -> bool:
	return sleeping or linear_velocity.length() < 0.2


func _is_seen() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return (
		camera != null
		and (camera.is_position_in_frustum(global_position) or camera.is_position_in_frustum(_home))
	)
