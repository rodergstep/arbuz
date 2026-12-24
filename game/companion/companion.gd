class_name Companion
extends Walker
## Tygrytsa: she keeps beside the hero on her own two feet (round houses, over bridges), waits when he
## stands, makes way when he comes at her, and rides along in his car. She points at the current goal and
## gives hints when there is no progress (hint ladder in docs/design-system.md): level 1 after 15 s
## (voiced hint, marker brighter), level 2 after +10 s (she runs ahead to the goal and the marker glows
## more).

signal hint_given(level: int)

const HINT_DELAY: float = 15.0
const ESCALATE_DELAY: float = 10.0
const PROGRESS_STEP: float = 1.0
const RADIUS: float = 0.36
## She may be a little quicker than he is, to catch up.
const CATCH_UP: float = 4.7
## Her place: this far to his side and behind him. She sets off when he is farther than LET_GO, or so near
## that he walks into her.
const BESIDE: float = 1.35
const BEHIND: float = 0.6
const PLACE: float = 1.48
const HAND_TURN: float = 1.15
## Beside the duck he pulls, on the camera's side of it: ahead of him, clear of the duck and its cord.
const AHEAD_TURN: float = 2.2
## So long she keeps a side before she goes back to the one she likes better, and so long a side may be shut
## before she leaves it (seconds).
const HAND_AGE: float = 3.0
const SHUT_AGE: float = 1.0
## Her place swings round behind him at most this far ahead of where she is (radians).
const LEAD: float = 0.9
const LET_GO: float = 2.3
const TOO_NEAR: float = 0.85
## So far behind (or stuck so long) she comes back from where nobody looks.
const LOST: float = 16.0
const STUCK: float = 2.5
## The way to the goal: arrowheads of light this far ahead of him (or his car), gone near the goal.
const WAY: Texture2D = preload("res://assets/ui/way_light.png")
const WAY_AHEAD: float = 1.9
const WAY_AHEAD_CAR: float = 3.8
const WAY_HIDDEN: float = 3.0
## So long she looks at the camera after a wave (seconds): on the title screen, all the time.
const GREETS: float = 8.0
const FOLLOW_OFFSET: Vector3 = Vector3(1.4, 0.0, 1.0)

var follow: Node3D
var goal: Node3D
var goal_marker: GoalMarker
## The hint's line key in content/voice/lines.csv ("" = no hint).
var hint_line: String = ""
## Fills {word} in the hint line (find tasks).
var hint_word: WordEntry

var _idle: float = 0.0
var _best_distance: float = INF
var _level: int = 0
var _way: Decal
var _point_time: float = 0.0
var _greet_time: float = 0.0
var _resting: bool = true
var _place: Vector3 = Vector3.ZERO
var _replan: float = 0.0
var _stuck: float = 0.0
var _own_way: float = 0.0
## Where she last got on, and how long ago.
var _here: Vector3 = Vector3.ZERO
var _here_for: float = 0.0
var _went_round: bool = false
## Where she stands to show him the goal.
var _help_at: Vector3 = Vector3.ZERO
## Which side of him she keeps to, the way he goes, and how fast.
var _hand: float = 1.0
var _hand_age: float = HAND_AGE
var _shut_time: float = 0.0
## He pulled the duck a moment ago.
var _pulled: bool = false
## He has the duck, or has just let it go and stands there.
var _by_duck: bool = false
var _turned: float = HAND_TURN
var _leader_was: Vector3 = Vector3.ZERO
var _leader_way: Vector3 = Vector3(0, 0, -1)
var _leader_pace: float = 0.0


func _ready() -> void:
	add_to_group(CardView.PEOPLE)
	collision_layer = Blocks.LAYER_BUDDY
	# She steps aside for him, never he for her.
	collision_mask = Blocks.STILL | Blocks.LAYER_CAR | Blocks.LAYER_FRIEND | Blocks.LAYER_HERO
	_build(RADIUS, 1.3)
	_model = PeopleModel.make("tygrytsa")
	_body.add_child(_model)
	GoalMarker.keep_off(_model)
	_way = GoalMarker.ground_light(WAY, Vector2(1.3, 2.0))
	_way.top_level = true
	add_child(_way)


## Sets the current goal; null clears it (free play: no hints).
func set_goal(new_goal: Node3D, line: String = "", word: WordEntry = null) -> void:
	goal = new_goal
	goal_marker = new_goal as GoalMarker
	hint_line = line
	hint_word = word
	reset_progress()


## Looks at the camera and waves.
func greet() -> void:
	_greet_time = GREETS
	PeopleModel.greet(_model)


func reset_progress() -> void:
	_greet_time = 0.0
	_idle = 0.0
	_level = 0
	_best_distance = INF
	if goal_marker != null:
		goal_marker.set_brightness(0)


func _process(delta: float) -> void:
	if follow == null:
		return
	var leader: Vector3 = follow.global_position
	_way.visible = goal != null
	if goal == null:
		return
	_show_way(leader)
	_track_progress(delta, leader)


func _physics_process(delta: float) -> void:
	if follow == null:
		return
	_watch_leader(delta)
	var rides: bool = follow is Car
	if rides:
		_get_in()
		return
	if not _body.visible:
		_get_out()
	_choose_place(delta)
	_go(delta, _wish(delta))
	if _resting:
		_look_round(delta)
	_point_time = maxf(0.0, _point_time - delta)
	PeopleModel.move(_model, pace(), get_floor_normal() if is_on_floor() else Vector3.UP)


## Her place in the car is inside it, where she can't be bumped into.
func _get_in() -> void:
	_body.visible = false
	_shape.disabled = true
	velocity = Vector3.ZERO
	global_position = follow.global_position


func _get_out() -> void:
	_body.visible = true
	_shape.disabled = false
	_come_to(follow.global_position + Vector3(BESIDE, 0, BEHIND))


## Suddenly at (or near) `spot`; only for when nobody sees it happen.
func _come_to(spot: Vector3) -> void:
	global_position = TownPaths.place_beside(self, follow.global_position, spot, [get_rid()])
	velocity = Vector3.ZERO
	_resting = true
	_stuck = 0.0


func _watch_leader(delta: float) -> void:
	var here: Vector3 = follow.global_position
	var step: Vector3 = _flat(here - _leader_was)
	_leader_was = here
	if step.length() > 1.0:
		# He was put somewhere else.
		_leader_pace = 0.0
		return
	_leader_pace = lerpf(_leader_pace, step.length() / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	if follow is Hero and (follow as Hero).is_hauling():
		# His first steps to take hold may go the other way: only the duck's way counts.
		_leader_way = (follow as Hero).haul_way()
	elif step.length() > 0.2 * delta:
		var turn: float = _leader_way.signed_angle_to(step.normalized(), Vector3.UP)
		if absf(turn) > 2.0:
			# He turns right back: his right is now his left, and she stays on the side where she is.
			_leader_way = step.normalized()
			_hand = -_hand
			_turned = -_turned
			_shut_time = 0.0
			return
		_leader_way = _leader_way.rotated(Vector3.UP, turn * (1.0 - exp(-8.0 * delta))).normalized()


## The velocity she would like now.
func _wish(delta: float) -> Vector3:
	var away: float = _flat(global_position - follow.global_position).length()
	if _level >= 2 and away > LOST:
		# He went his own way: back to him, and the hints begin anew.
		reset_progress()
	var helps: bool = _level >= 2 and goal != null
	if _resting:
		var wants: bool = away > LET_GO or away < TOO_NEAR or (_leader_pace > 1.0 and away > BESIDE + 0.3)
		if _is_pulling() and _leader_pace > 0.5:
			wants = wants or _flat(_place_beside_him() - global_position).length() > 0.5
		if helps:
			wants = _flat(global_position - _help_at).length() > 1.0
		if not wants:
			return Vector3.ZERO
		_resting = false
		_replan = 0.0
	_replan -= delta
	if _stuck > 0.5 and not _went_round:
		_went_round = true
		if _go_round():
			_replan = 1.5
	_own_way = maxf(0.0, _own_way - delta)
	if not helps and _in_his_way():
		# She runs his way too, slower, until he is past and her place is free; where something stands
		# ahead of her she lets him by, looking where he goes.
		_own_way = 0.0
		_stuck = 0.0
		var clear: bool = _open(_leader_way, 0.8, Blocks.STILL) > 0.95
		return _leader_way * (_leader_pace * 0.6 if clear else 0.15)
	if not helps and _stuck < 0.5 and _own_way <= 0.0:
		var in_step: Vector3 = _keep_step()
		if in_step != Vector3.INF:
			_replan = 0.0
			_stuck = _stuck + delta if pace() < 0.3 and in_step.length() > 0.5 else 0.0
			_resting = in_step.length() < 0.25 and _leader_pace < 0.5
			return in_step
		# Something is in between: one decision for a while, or she would dither.
		_own_way = 0.7
	if _replan <= 0.0:
		_replan = 0.2
		# He runs on while she walks her way: she aims at where he will be.
		_place = _help_at if helps else _place_beside_him() + _leader_way * _leader_pace * 0.7
		_path.plan(get_world_3d().navigation_map, global_position, _place)
	var left: float = _path.left(global_position)
	if (left < 0.3 and (helps or _leader_pace < 0.5)) or (helps and _stuck > STUCK):
		_resting = true
		return Vector3.ZERO
	# Stepping to and fro before a dog is getting nowhere too.
	_here_for += delta
	if _flat(global_position - _here).length() > 0.7:
		_here = global_position
		_here_for = 0.0
	_stuck = _stuck + delta if pace() < 0.3 or _here_for > 1.0 else 0.0
	_went_round = _went_round and _stuck > 0.0
	if away > LOST or (_stuck > STUCK and away > LET_GO):
		if not helps and (away > LOST * 1.5 or not _is_seen()):
			_come_to(follow.global_position + Vector3(BESIDE, 0, 4.0))
			return Vector3.ZERO
	var hurry: float = 0.0 if helps else _leader_pace
	var fast: float = minf(hurry + 1.7 * left, _stopping(left) + hurry)
	return _round(_path.way(global_position), left) * clampf(fast, 0.7, CATCH_UP)


## He comes running up from behind and passes close by her.
func _in_his_way() -> bool:
	var off: Vector3 = _flat(global_position - follow.global_position)
	return not _is_pulling() and off.length() < 1.6 and _leader_pace > 1.0 and off.dot(_leader_way) > -0.3


func _is_pulling() -> bool:
	return follow is Hero and (follow as Hero).is_pulling()


## Near her place and nothing in between: she goes as he goes, and closes the gap little by little.
## Vector3.INF when she has to walk a way there first.
func _keep_step() -> Vector3:
	var gap: Vector3 = _flat(_place_beside_him() - global_position)
	var solid: int = Blocks.SOLID & ~Blocks.LAYER_BALL
	if gap.length() > 2.0 or _open(gap.normalized(), gap.length(), solid) < 0.98:
		return Vector3.INF
	var wish: Vector3 = _leader_way * _leader_pace + gap * 1.8
	return wish.limit_length(CATCH_UP)


## Beside him and half a step back. Where her side is shut she tucks in behind him, and she changes sides
## behind his back, so her place never jumps.
func _place_beside_him() -> Vector3:
	return follow.global_position + _spot_at(_turned)


## `turned`: 0 right behind him, HAND_TURN beside him on his right, -HAND_TURN on his left (radians).
func _spot_at(turned: float) -> Vector3:
	return -_leader_way.rotated(Vector3.UP, turned) * PLACE


func _choose_place(delta: float) -> void:
	_hand_age += delta
	var hauls: bool = follow is Hero and (follow as Hero).is_hauling()
	# Between two goes she stays where she is too, until he walks off.
	_by_duck = hauls or (_by_duck and _leader_pace < 1.0)
	var right: Vector3 = _leader_way.cross(Vector3.UP).normalized()
	var likes: float = _hand
	# Across the picture she keeps to his far side, or she would hide him (the camera looks along -z). Only
	# beside the duck does the camera keep still enough to ask it: while it turns she would swing round him.
	var deep: float = right.dot(PlayCamera.ahead()) if _by_duck else -right.z
	if absf(deep) > 0.6:
		likes = signf(deep)
	var off: Vector3 = _flat(global_position - follow.global_position)
	var pulls: bool = _is_pulling()
	if pulls and not _pulled:
		# Behind him comes the duck: she stays on the side where she is. Right ahead of him she can choose.
		var beside: float = right.dot(off)
		var chooses: bool = absf(beside) < 0.5 and off.dot(_leader_way) > 0.0
		_hand = likes if chooses else signf(beside)
	_pulled = pulls
	var shut: bool = not pulls and not _has_room_at(_hand)
	_shut_time = _shut_time + delta if shut else 0.0
	# A bush she passes is no reason to change sides: she tucks in behind him until it is past.
	if not pulls and ((likes != _hand and (_hand_age > HAND_AGE or hauls)) or _shut_time > SHUT_AGE):
		var other: float = likes if likes != _hand else -_hand
		if _has_room_at(other):
			_hand = other
			_hand_age = 0.0
			_shut_time = 0.0
			shut = false
	# From where she really is: she never cuts through him to get to her place.
	if off.length() < 3.0:
		var mine: float = (-_leader_way).signed_angle_to(off, Vector3.UP)
		var widest: float = AHEAD_TURN if pulls else HAND_TURN
		if pulls and absf(mine) > widest:
			mine = widest * _hand  # Ahead of him she is on neither side.
		mine = clampf(mine, -widest, widest)
		_turned = clampf(_turned, mine - LEAD, mine + LEAD)
	var goal_turn: float = 0.0 if shut else _hand * HAND_TURN
	if pulls and likes != _hand:
		goal_turn = _hand * AHEAD_TURN
	_turned = lerpf(_turned, goal_turn, 1.0 - exp(-3.0 * delta))


## Room for her on that side of him, now and for the next steps; not on the far side of a fence, or she
## would run all the way round it.
func _has_room_at(side: float) -> bool:
	if NavigationServer3D.map_get_iteration_id(get_world_3d().navigation_map) == 0:
		return true
	var him: Array[RID] = [get_rid(), (follow as CollisionObject3D).get_rid()]
	var from: Vector3 = follow.global_position
	var spot: Vector3 = from + _spot_at(side * HAND_TURN)
	var near: Vector3 = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, spot)
	if _flat(near - spot).length() > 0.35 or not PathWalk.is_open(get_world_3d(), from, spot, 0.2, him):
		return false
	var on: Vector3 = spot + _leader_way * (0.3 + 0.4 * _leader_pace)
	return PathWalk.is_open(get_world_3d(), spot, on, 0.36, him)


## Standing, she looks at him, or at the goal while she gives a hint.
func _look_round(delta: float) -> void:
	var at: Vector3 = follow.global_position
	if _point_time > 0.0 and goal != null:
		at = goal.global_position
	var to: Vector3 = _flat(at - global_position)
	if _greet_time > 0.0:
		_greet_time -= delta
		to = _flat(get_viewport().get_camera_3d().global_position - global_position)
	if to.length() > 0.3:
		var yaw: float = atan2(-to.x, -to.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, yaw, 1.0 - exp(-5.0 * delta))


func _is_seen() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera != null and camera.is_position_in_frustum(global_position + Vector3(0, 0.7, 0))


## Arrowheads of light on the ground just ahead of him, pointing to the goal; they fade when he is there.
func _show_way(leader: Vector3) -> void:
	var aim: Vector3 = goal.global_position - leader
	aim.y = 0.0
	_way.modulate.a = smoothstep(WAY_HIDDEN, WAY_HIDDEN + 2.0, aim.length())
	if aim.length() < 0.1:
		return
	var ahead: float = WAY_AHEAD_CAR if follow is Car else WAY_AHEAD
	var slide: float = 0.18 * sin(Time.get_ticks_msec() / 520.0)
	_way.global_position = leader + aim.normalized() * (ahead + slide)
	_way.global_rotation = Vector3(0, atan2(-aim.x, -aim.z), 0)
	_way.emission_energy = 0.42 + 0.3 * _level


func _track_progress(delta: float, leader: Vector3) -> void:
	var distance: float = leader.distance_to(goal.global_position)
	if distance < _best_distance - PROGRESS_STEP:
		_best_distance = distance
		_idle = 0.0
		if _level > 0:
			_level = 0
			if goal_marker != null:
				goal_marker.set_brightness(0)
		return
	_idle += delta
	if _level == 0 and _idle >= HINT_DELAY:
		_give_hint(1)
	elif _level == 1 and _idle >= HINT_DELAY + ESCALATE_DELAY:
		_give_hint(2)


func _give_hint(level: int) -> void:
	_point_time = 3.0
	PeopleModel.player_of(_model).play(&"point")
	_level = level
	if level >= 2 and goal != null:
		var near: Vector3 = goal.global_position
		_help_at = TownPaths.place_beside(self, near, near + Vector3(1.5, 0, 0.3), [get_rid()])
	if goal_marker != null:
		goal_marker.set_brightness(level)
	if not hint_line.is_empty():
		Speech.line(hint_line, hint_word, true)
	EventLog.log_event(&"hint", {"level": level, "idle_s": snappedf(_idle, 0.1)})
	hint_given.emit(level)
	var tween: Tween = create_tween()
	tween.tween_property(_body, "position:y", 0.6, 0.15)
	tween.tween_property(_body, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
