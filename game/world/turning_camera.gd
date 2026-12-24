class_name TurningCamera
extends Node
## Turns the play camera so that it follows behind him or his car. It only says where the camera looks
## (PlayCamera.yaw), how near it is, and what it follows. Nobody has to steer it: it swings round slowly while
## he goes another way, and is still while he stands, aims at a thing with the pointer, bumps or rolls back.

## The longer the way round, the faster it turns (each second it would make up this many times the rest).
const EAGER: float = 1.6
## Never faster than this (radians a second): on foot, in the car, when it shows him something, and when he
## has just got into the car.
const MOST_WALK: float = 0.85
const MOST_DRIVE: float = 1.05
const MOST_SHOW: float = 0.75
const MOST_GET_IN: float = 1.2
## How softly it starts and stops turning (radians a second, each second).
const SOFT: float = 2.0
## It leaves him this much room to each side (radians): inside it nothing turns.
const ROOM: float = 0.2
## Beside the duck he pushes: it needs no exact side view (radians).
const ROOM_BESIDE: float = 0.35
## Farther round than this it looks from the other side.
const OTHER_SIDE: float = 2.0
## It follows the way he has gone lately, not each step: a zigzag or a way round somebody evens out (seconds).
const LATELY: float = 0.4
## He has walked this long before it follows: a few steps aside don't swing the picture.
const SET_OFF: float = 0.4
const WALKS: float = 0.8
## A turn right round keeps its side.
const ROUND: float = 2.4
## A new goal nearer to the middle than this is in the picture already (radians).
const IN_PICTURE: float = 0.6
## Turned as far as it should (radians).
const THERE: float = 0.02
## So far off the car's way (radians) it follows even while the car bumps and backs, until it is this near.
const LOST: float = 1.0
const FOUND: float = 0.4
## What it follows glides after him, this many seconds behind.
const GLIDE: float = 0.16
## How fast it steps back for a door or a talk, and comes near again (shares of the way a second).
const STEP_BACK: float = 1.2
## Farther than this he was put somewhere else: it jumps there.
const JUMP: float = 12.0

var town: Town
var _walk: Node3D
var _drive: Node3D
var _speeds: Dictionary[Node3D, Vector3] = {}
var _rate: float = 0.0
## The way he has gone lately (its length: how steadily, in metres a second).
var _way: Vector3 = Vector3.ZERO
var _moving_for: float = 0.0
var _was_driving: bool = false
var _lost: bool = false
## Where it should look once while he stands still (a new goal, the way his car points); INF: nowhere.
var _show: float = INF


func setup(the_town: Town) -> void:
	town = the_town
	process_priority = -10
	_walk = _pivot(town.hero)
	_drive = _pivot(town.car)
	PlayCamera.near = 1.0
	# The pivots glide by themselves: a camera that lags while it turns would lose him from the middle.
	town._walk_cam.follow_target = _walk
	town._drive_cam.follow_target = _drive


func _pivot(who: Node3D) -> Node3D:
	var pivot: Node3D = Node3D.new()
	add_child(pivot)
	pivot.global_position = who.global_position
	_speeds[pivot] = Vector3.ZERO
	return pivot


## A new goal: when he stands, the camera turns to it, so that "forward" leads there.
func show_goal(at: Vector3) -> void:
	if town.car.driving:
		return
	var yaw: float = _yaw_to(at)
	if yaw != INF and absf(angle_difference(PlayCamera.yaw, yaw)) > IN_PICTURE:
		_show = yaw


func _yaw_to(at: Vector3) -> float:
	var way: Vector3 = at - town.hero.global_position
	return atan2(-way.x, -way.z) if Vector2(way.x, way.z).length() > 2.0 else INF


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_glide(_walk, town.hero, delta)
	_glide(_drive, town.car, delta)
	_turn(delta)


func _glide(pivot: Node3D, who: Node3D, delta: float) -> void:
	var from: Vector3 = pivot.global_position
	var to: Vector3 = who.global_position
	if from.distance_to(to) > JUMP:
		pivot.global_position = to
		_speeds[pivot] = Vector3.ZERO
		return
	# A spring that never swings over.
	var pull: float = 2.0 / GLIDE
	var fade: float = exp(-pull * delta)
	var off: Vector3 = from - to
	var push: Vector3 = (_speeds[pivot] + off * pull) * delta
	_speeds[pivot] = (_speeds[pivot] - push * pull) * fade
	pivot.global_position = to + (off + push) * fade


func _turn(delta: float) -> void:
	var goal: float = PlayCamera.yaw
	var most: float = MOST_SHOW
	var car: Car = town.car
	var driving: bool = car.driving
	if driving != _was_driving:
		_was_driving = driving
		_moving_for = 0.0
		_lost = false
		_way = Vector3.ZERO
		# "Forward" on the keys is where the car points, so the camera gets behind it at once.
		_show = car.rotation.y if driving else INF
	var going: bool = town.hero.pace() > WALKS
	var step: Vector3 = town.hero.get_real_velocity()
	if driving:
		# After a few bumps in a narrow place it must not be left looking at the car's side.
		_lost = absf(angle_difference(PlayCamera.yaw, car.rotation.y)) > (FOUND if _lost else LOST)
		going = car.rolls_on() or (_lost and _show == INF)
		step = -car.global_basis.z * Car.MAX_SPEED
	if going:
		_way = _way.lerp(Vector3(step.x, 0.0, step.z), 1.0 - exp(-delta / LATELY))
	_moving_for = _moving_for + delta if going else 0.0
	var room: float = 0.0
	var watching: bool = town.is_busy() or town.questions.door.is_active()
	PlayCamera.near = move_toward(PlayCamera.near, 0.0 if watching else 1.0, STEP_BACK * delta)
	if watching:
		# Doors, talks and the ferry are laid out for the view to the north.
		goal = 0.0
		_show = INF
	elif town.hero.is_hauling():
		_show = INF
		goal = town.hero.haul_yaw()
		if absf(angle_difference(PlayCamera.yaw, goal)) > OTHER_SIDE:
			goal += PI
		room = ROOM_BESIDE
	elif going:
		_show = INF
		if _moving_for > SET_OFF and _way.length() > WALKS and not town.pointer.is_aiming():
			goal = atan2(-_way.x, -_way.z)
			room = ROOM
		most = MOST_DRIVE if driving else MOST_WALK
	elif _show != INF:
		goal = _show
		most = MOST_GET_IN if driving else MOST_SHOW
	var rest: float = angle_difference(PlayCamera.yaw, goal)
	if absf(rest) > ROUND and absf(_rate) > 0.1 and signf(rest) != signf(_rate):
		rest += TAU * signf(_rate)
	rest -= clampf(rest, -room, room)
	if _show != INF and absf(rest) < THERE:
		_show = INF
	_rate = move_toward(_rate, clampf(rest * EAGER, -most, most), SOFT * delta)
	PlayCamera.yaw = wrapf(PlayCamera.yaw + _rate * delta, -PI, PI)
