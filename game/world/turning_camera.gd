class_name TurningCamera
extends Node
## Turns the play camera so that it follows behind him or his car. A parent switches it off and on with F2
## or Cmd/Ctrl + C (remembered in the settings); `--camera=north` starts without it. It only says where
## the camera looks (PlayCamera.yaw), how near it is, and what it follows. Nobody has to
## steer it: it swings round while he moves, and is still while he stands, aims at a thing with the pointer,
## bumps or rolls back.

const SWITCH_KEY: Key = KEY_F2
## The same with Cmd (Mac) or Ctrl: on a Mac keyboard F2 changes the brightness.
const SWITCH_LETTER: Key = KEY_C
const SETTING: String = "camera_behind"
## The longer the way round, the faster it turns (each second it would make up this many times the rest).
const EAGER: float = 2.8
## Never faster than this (radians a second): on foot, in the car, and when it shows him something.
const MOST_WALK: float = 1.4
const MOST_DRIVE: float = 1.7
const MOST_SHOW: float = 1.1
## How softly it starts and stops turning (radians a second, each second).
const SOFT: float = 5.0
## Little wiggles don't move it: it sets off at the first angle and rests at the second.
const WAKE: float = 0.12
const REST: float = 0.02
## He has walked this long before it follows: a step aside doesn't swing the picture.
const SET_OFF: float = 0.2
const WALKS: float = 0.8
## A turn right round keeps its side.
const ROUND: float = 2.4
## So far off the car's way (radians) it follows even while the car bumps and backs.
const LOST: float = 1.0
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
var _turning: bool = false
var _moving_for: float = 0.0
var _was_driving: bool = false
## Where it should look once while he stands still (a new goal, the way his car points); INF: nowhere.
var _show: float = INF


func setup(the_town: Town) -> void:
	town = the_town
	process_priority = -10
	_walk = _pivot(town.hero)
	_drive = _pivot(town.car)
	PlayCamera.turning = PlayCamera.asked_for() != "north"
	if PlayCamera.asked_for().is_empty():
		PlayCamera.turning = bool(SaveSystem.settings.get(SETTING, true))
	if PlayCamera.turning:
		_use(true)


func _pivot(who: Node3D) -> Node3D:
	var pivot: Node3D = Node3D.new()
	add_child(pivot)
	pivot.global_position = who.global_position
	_speeds[pivot] = Vector3.ZERO
	return pivot


func _use(on: bool) -> void:
	PlayCamera.turning = on
	PlayCamera.yaw = 0.0
	PlayCamera.near = 1.0
	_rate = 0.0
	_show = INF
	for row: Array in [[town._walk_cam, _walk, town.hero], [town._drive_cam, _drive, town.car]]:
		var cam: PhantomCamera3D = row[0]
		(row[1] as Node3D).global_position = (row[2] as Node3D).global_position
		cam.follow_target = row[1] if on else row[2]
		# The pivot glides by itself: a camera that lags while it turns would lose him from the middle.
		cam.follow_damping = not on
	if on:
		PlayCamera.yaw = town.car.rotation.y if town.car.driving else 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var letter: bool = key.keycode == SWITCH_LETTER and key.is_command_or_control_pressed()
	if key.keycode == SWITCH_KEY or letter:
		_use(not PlayCamera.turning)
		SaveSystem.settings[SETTING] = PlayCamera.turning
		SaveSystem.save_now()


## A new goal: when he stands, the camera turns to it, so that "forward" leads there.
func show_goal(at: Vector3) -> void:
	if PlayCamera.turning and not town.car.driving:
		_show = _yaw_to(at)


func _yaw_to(at: Vector3) -> float:
	var way: Vector3 = at - town.hero.global_position
	return atan2(-way.x, -way.z) if Vector2(way.x, way.z).length() > 2.0 else INF


func _process(delta: float) -> void:
	if not PlayCamera.turning or delta <= 0.0:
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
	var most: float = MOST_WALK
	var car: Car = town.car
	var driving: bool = car.driving
	if driving != _was_driving:
		_was_driving = driving
		_moving_for = 0.0
		# "Forward" on the keys is where the car points, so the camera gets behind it at once.
		_show = car.rotation.y if driving else INF
	var going: bool = town.hero.pace() > WALKS
	if driving:
		# After a few bumps in a narrow place it must not be left looking at the car's side.
		var lost: bool = absf(angle_difference(PlayCamera.yaw, car.rotation.y)) > LOST
		going = car.rolls_on() or (lost and car.moves())
	_moving_for = _moving_for + delta if going else 0.0
	var watching: bool = town.is_busy() or town.questions.door.is_active()
	PlayCamera.near = move_toward(PlayCamera.near, 0.0 if watching else 1.0, STEP_BACK * delta)
	if watching:
		# Doors, talks and the ferry are laid out for the view to the north.
		goal = 0.0
		_show = INF
	elif going:
		_show = INF
		if _moving_for > SET_OFF and not town.pointer.is_aiming():
			goal = car.rotation.y if driving else town.hero.heading()
		most = MOST_DRIVE if driving else MOST_WALK
	elif _show != INF:
		goal = _show
		most = MOST_SHOW
	var rest: float = angle_difference(PlayCamera.yaw, goal)
	if absf(rest) > ROUND and absf(_rate) > 0.1 and signf(rest) != signf(_rate):
		rest += TAU * signf(_rate)
	_turning = absf(rest) > (REST if _turning else WAKE)
	if not _turning and _show != INF:
		_show = INF
	var wish: float = clampf(rest * EAGER, -most, most) if _turning else 0.0
	_rate = move_toward(_rate, wish, SOFT * delta)
	PlayCamera.yaw = wrapf(PlayCamera.yaw + _rate * delta, -PI, PI)
