class_name Car
extends CharacterBody3D
## Forgiving arcade car. Arrow keys point the way to drive (world-relative, so a toddler never has to
## think about steering); a click on the ground drives there, round houses and trees. It turns in arcs like
## a car, tilts with the ground, and leans on its springs. Bumping bounces softly with a funny sound, then
## it backs off and turns by itself, so he is never stuck at a wall; nothing breaks.

signal bumped
## Driving events for the car's words (go, stop, left, right, horn).
signal started
signal stopped
signal turned(left: bool)
signal honked

const MAX_SPEED: float = 7.0
const ACCEL: float = 8.5
const BRAKE: float = 10.0
## The tightest turning (radians a second), at walking pace and at top speed.
const TURN_RATE: float = 2.4
const TURN_RATE_FAST: float = 1.7
## Turning right round it slows down to this part of its speed.
const SLOW: float = 0.42
const SLOWEST: float = 0.25
## The tightest circle it drives (metres), smaller than the reach of a corner of its way, so that it never
## circles round one for ever.
const TURN_RADIUS: float = 0.8
## The circle it likes best (metres).
const ARC: float = 1.6
## After a head-on bump it goes back this long, turning to where he wants to go.
const BACK_TIME: float = 0.75
const BACK_SPEED: float = 2.4
## So many ways round somebody he tries before he stops.
const TRIES: int = 6
## Head-on enough to bounce; anything flatter slides along the wall.
const HEAD_ON: float = 0.6
## Half the distance between the axles, and between the wheels of one axle.
const AXLES: float = 1.15
const WHEELS: float = 0.75
## How it leans on its springs (radians for each m/s²).
const SPRINGS: float = 0.006
## Wedged in for this long (seconds) it is helped out: rolled to where there is room, and turned.
const JAMMED: float = 1.2
const HELP_TIME: float = 2.5
const HELP_SPEED: float = 1.2
const HELP_TURN: float = 1.6
const ARRIVE_RADIUS: float = 1.8
const BUMP_COOLDOWN: float = 0.6
const GRAVITY: float = 20.0
## A collision counts as a bump only against something upright, never the ground.
const WALL_NORMAL_MAX_Y: float = 0.5
const ENGINE_SOUND: AudioStream = preload("res://audio/sfx/engine_loop.ogg")
const ENGINE_IDLE_DB: float = -24.0
const ENGINE_FAST_DB: float = -17.0

var driving: bool = false
## Which toy car: car_hatchback, car_jeep or car_van (assets/models).
var model_name: String = "car_own"
## The navigation map wide enough for a car (TownPaths.bake).
var paths: RID

var _speed: float = 0.0
var _path: PathWalk = PathWalk.new()
var _back_timer: float = 0.0
var _tries: int = 0
var _tried_at: Vector3 = Vector3.INF
## How long it has got nowhere, and where; then it is helped out for a moment.
var _jam: float = 0.0
var _jam_at: Vector3 = Vector3.INF
var _help: float = 0.0
## Helped out so many times without getting away.
var _helped: int = 0
## Where he wants to drive on but gets nowhere, and for how long.
var _held_at: Vector3 = Vector3.ZERO
var _held_for: float = 0.0
var _turning: float = 0.0
## Body and collision tilt together with the ground.
var _tilt: Node3D
var _shape: CollisionShape3D
var _lean: Vector2 = Vector2.ZERO
var _speed_was: float = 0.0
var _has_target: bool = false
var _bump_timer: float = 0.0
var _fall_speed: float = 0.0
var _body: Node3D
var _moving: bool = false
var _wheels: CarWheels
## Body paint: [mesh, surface, original colour] for every surface in the body's colour family.
var _paint_parts: Array[Array] = []
## The realistic car has one glossy coat instead.
var _lacquer: StandardMaterial3D
## The engine: a real recorded petrol engine idling (CC0, see audio/sfx/CREDITS.md) while he
## sits in the car, higher and a little louder as it speeds up; always well under the voices.
var _engine: AudioStreamPlayer
var _body_color: Color = Color.WHITE
var _turn_time: float = 0.0
var _last_yaw: float = 0.0


func _ready() -> void:
	collision_layer = Blocks.LAYER_CAR
	collision_mask = Blocks.STILL | Blocks.LAYER_FRIEND | Blocks.LAYER_BALL
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.5
	# As big as it looks, with round bumpers. The hull hangs clear of the ground; a round belly rolls over it.
	_shape = CollisionShape3D.new()
	var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	hull.points = _hull(Vector3(0.93, 0.475, 1.8), 0.4)
	_shape.shape = hull
	_shape.position.y = 0.9
	add_child(_shape)
	var belly: CollisionShape3D = CollisionShape3D.new()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 0.55
	belly.shape = ball
	belly.position.y = 0.55
	add_child(belly)
	_path.reach = 1.0
	_tilt = Node3D.new()
	add_child(_tilt)
	_body = Node3D.new()
	_tilt.add_child(_body)
	_body.add_child(ModelPainter.load_model(model_name))
	_take_wheels()
	_find_body_paint()
	# Not positional: the camera is far above, and a toddler should always hear his car.
	_engine = AudioStreamPlayer.new()
	_engine.stream = ENGINE_SOUND
	_engine.volume_db = ENGINE_IDLE_DB
	add_child(_engine)
	if SaveSystem.settings.has("car_color"):
		repaint(Color.html(String(SaveSystem.settings["car_color"])))
	# Pick area so a click on the car is recognised.
	var area: Area3D = Area3D.new()
	area.collision_layer = Blocks.LAYER_PICKABLE
	area.collision_mask = 0
	var pick: CollisionShape3D = CollisionShape3D.new()
	var pick_box: BoxShape3D = BoxShape3D.new()
	pick_box.size = Vector3(2.6, 2.2, 3.8)
	pick.shape = pick_box
	pick.position.y = 1.0
	area.add_child(pick)
	area.set_meta(&"car", self)
	add_child(area)


func _take_wheels() -> void:
	var shells: Array[Node] = _body.find_children("*", "MeshInstance3D", true, false)
	# The toy car of the old look comes in many pieces and keeps its stiff wheels.
	if shells.size() == 1:
		_wheels = CarWheels.take_from(shells[0] as MeshInstance3D)
	if _wheels != null:
		_tilt.add_child(_wheels)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		TownPaths.free_map(paths)


## The corners of a box of this half size, cut off by `cut` as seen from above.
static func _hull(half: Vector3, cut: float) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				out.append(Vector3(x * half.x, y * half.y, z * (half.z - cut)))
				out.append(Vector3(x * (half.x - cut), y * half.y, z * half.z))
	return out


## Repaints the car's body (all shades of its main colour), keeping each shade's lightness.
func repaint(color: Color) -> void:
	if _lacquer != null:
		_lacquer.albedo_color = color
		return
	for part: Array in _paint_parts:
		var mesh_inst: MeshInstance3D = part[0]
		var original: Color = part[2]
		var shade: float = clampf(original.v / maxf(_body_color.v, 0.01), 0.6, 1.3)
		var c: Color = Color.from_hsv(color.h, color.s, clampf(color.v * shade, 0.0, 1.0))
		mesh_inst.set_surface_override_material(part[1], PaintedMaterials.make(c))


## The body colour is the most-used colourful colour of the model (by triangles).
func _find_body_paint() -> void:
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var shell: MeshInstance3D = node
		for i: int in shell.mesh.get_surface_count():
			if shell.mesh.surface_get_material(i) == RealMaterials.get_material("car_paint"):
				# A coat of its own: the car on a learning card stays red.
				_lacquer = RealMaterials.get_material("car_paint").duplicate()
				shell.set_surface_override_material(i, _lacquer)
				return
	var weight: Dictionary[String, int] = {}
	var colors: Dictionary[String, Color] = {}
	var parts: Array[Array] = []
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst: MeshInstance3D = node
		for i: int in mesh_inst.mesh.get_surface_count():
			var mat: Material = mesh_inst.get_active_material(i)
			if not mat is ShaderMaterial:
				continue
			var c: Color = (mat as ShaderMaterial).get_shader_parameter(&"base_color")
			parts.append([mesh_inst, i, c])
			if c.s < 0.3:
				continue
			var key: String = "%d" % int(c.h * 12.0)
			var tris: int = mesh_inst.mesh.surface_get_array_len(i)
			weight[key] = weight.get(key, 0) + tris
			colors[key] = c
	if weight.is_empty():
		return
	var best: String = weight.keys()[0]
	for key: String in weight:
		if weight[key] > weight[best]:
			best = key
	_body_color = colors[best]
	for part: Array in parts:
		var c: Color = part[2]
		if c.s >= 0.3 and absf(angle_difference(c.h * TAU, _body_color.h * TAU)) < TAU / 14.0:
			_paint_parts.append(part)


func drive_to(point: Vector3) -> void:
	if _has_target and _path.end().distance_to(point) < 1.0:
		return  # Held on the same place.
	_tries = 0
	_path.plan(paths, global_position, point)
	_has_target = true


## For how long he has wanted to go on and got nowhere (seconds).
func held_for() -> float:
	return _held_for


## What stood in the way lets him through: straight on.
func way_is_free() -> void:
	_tries = 0
	_back_timer = 0.0
	if _has_target:
		_path.plan(paths, global_position, _path.end())


func stop() -> void:
	_has_target = false


func honk() -> void:
	Sfx.play_horn()
	EventLog.log_event(&"horn")
	honked.emit()
	var tween: Tween = create_tween()
	tween.tween_property(_body, "scale", Vector3(1.08, 0.92, 1.08), 0.08)
	tween.tween_property(_body, "scale", Vector3.ONE, 0.15)


func _physics_process(delta: float) -> void:
	_bump_timer = maxf(0.0, _bump_timer - delta)
	var want: Vector3 = Vector3.ZERO
	if driving:
		var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		if input.length() > 0.1:
			_has_target = false
			want = Vector3(input.x, 0.0, input.y).normalized()
		elif _has_target:
			if _path.left(global_position) < ARRIVE_RADIUS:
				_has_target = false
			else:
				want = _path.way(global_position)
	_held_for += delta
	if want == Vector3.ZERO or global_position.distance_to(_held_at) > 2.5:
		_held_at = global_position
		_held_for = 0.0
	_back_timer = maxf(0.0, _back_timer - delta)
	_watch_jam(delta)
	if _help > 0.0 and _has_target and want != Vector3.ZERO:
		_help_out(want, delta)
	elif want != Vector3.ZERO:
		_steer(want, delta)
	else:
		_speed = move_toward(_speed, 0.0, BRAKE * delta)
	var forward: Vector3 = -transform.basis.z
	_fall_speed = 0.0 if is_on_floor() else _fall_speed + GRAVITY * delta
	velocity = forward * _speed
	velocity.y = -_fall_speed
	move_and_slide()
	Solids.kick(self, absf(_speed))
	_meet_walls(forward)
	_follow_ground(delta)
	_watch_motion(delta)
	_update_engine()


func _update_engine() -> void:
	if not driving:
		if _engine.playing:
			_engine.stop()
		return
	if not _engine.playing:
		_engine.play()
	var k: float = clampf(absf(_speed) / MAX_SPEED, 0.0, 1.0)
	_engine.pitch_scale = 0.9 + 0.7 * k
	_engine.volume_db = lerpf(ENGINE_IDLE_DB, ENGINE_FAST_DB, k)


## Notices starting, stopping and a real turn (half a second of steady turning while moving).
func _watch_motion(delta: float) -> void:
	if not driving:
		_moving = false
		return
	if not _moving and _speed > 2.5:
		_moving = true
		started.emit()
	elif _moving and absf(_speed) < 0.2:
		_moving = false
		stopped.emit()
	var yaw_rate: float = angle_difference(_last_yaw, rotation.y) / maxf(delta, 0.001)
	_last_yaw = rotation.y
	if absf(_speed) > 1.0 and absf(yaw_rate) > 1.0:
		_turn_time += delta * signf(yaw_rate)
		if absf(_turn_time) > 0.5:
			# Counter-clockwise seen from above (positive yaw) is a left turn.
			turned.emit(_turn_time > 0.0)
			_turn_time = 0.0
	else:
		_turn_time = move_toward(_turn_time, 0.0, delta)


## Wheels turn it only while it rolls: the slower, the smaller the turn.
func _steer(want: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-want.x, -want.z)
	# A wide arc first; tighter and tighter when that doesn't bring it round (so it never circles for ever).
	var off: bool = (-transform.basis.z).dot(want) < 0.4
	_turning = _turning + delta if off else 0.0
	var tight: float = smoothstep(1.2, 2.0, _turning)
	var limit: float = lerpf(TURN_RATE, TURN_RATE_FAST, clampf(absf(_speed) / MAX_SPEED, 0.0, 1.0))
	var rate: float = minf(limit, maxf(absf(_speed), 1.4) / lerpf(ARC, TURN_RADIUS, tight))
	_turn(rotate_toward(rotation.y, target_yaw, rate * delta))
	var facing: float = (-transform.basis.z).dot(want)
	if facing > 0.94 and _back_timer < BACK_TIME - 0.25:
		# Room enough and the way ahead: no need to go back any farther.
		_back_timer = 0.0
	if _back_timer > 0.0:
		_speed = move_toward(_speed, -BACK_SPEED, 2.0 * ACCEL * delta)
		return
	var push: float = ACCEL if _speed >= 0.0 else 2.0 * ACCEL
	_speed = move_toward(_speed, MAX_SPEED * clampf(facing, lerpf(SLOW, SLOWEST, tight), 1.0), push * delta)


## Sent somewhere and wedged in between things: after a second it gets help.
func _watch_jam(delta: float) -> void:
	_help = maxf(0.0, _help - delta)
	if not _has_target or global_position.distance_to(_jam_at) > 0.8:
		if _has_target and _help <= 0.0 and absf(_speed) > 2.0:
			_helped = 0
		_jam = 0.0
		_jam_at = global_position
		return
	_jam += delta
	if _jam > JAMMED:
		_jam = 0.0
		_help = HELP_TIME
		_helped += 1


## It rolls sideways out to where there is room (the way for cars has that everywhere) and turns there.
func _help_out(want: Vector3, delta: float) -> void:
	_speed = 0.0
	_back_timer = 0.0
	var room: Vector3 = NavigationServer3D.map_get_closest_point(paths, global_position) - global_position
	room.y = 0.0
	var step: Vector3 = room.limit_length(HELP_SPEED * delta)
	var target_yaw: float = atan2(-want.x, -want.z)
	var yaw: float = rotate_toward(rotation.y, target_yaw, HELP_TURN * delta)
	if _helped < 6:
		move_and_collide(step)
		_turn(yaw)
	else:
		# Really wedged: better to brush through a twig than to stand here for ever.
		global_position += step
		rotation.y = yaw
	if room.length() < 0.1 and absf(angle_difference(rotation.y, target_yaw)) < 0.1:
		_help = 0.0


## Turns to `yaw`. Where a corner of the car would swing into a house or a tree, the car gives way as much
## as it turns; between two of them it goes on straight until there is room.
func _turn(yaw: float) -> void:
	var was: Transform3D = global_transform
	var had_room: bool = _has_room()
	var give: float = absf(angle_difference(rotation.y, yaw)) * 2.2
	rotation.y = yaw
	if not had_room or _has_room():
		return
	var room: Vector3 = NavigationServer3D.map_get_closest_point(paths, was.origin) - was.origin
	room.y = 0.0
	var side: Vector3 = was.basis.x
	for way: Vector3 in [room.normalized(), side, -side, was.basis.z, -was.basis.z]:
		global_position = was.origin + way * give
		if _has_room():
			return
	global_transform = was


## Nothing that stands still reaches into the car's hull.
func _has_room() -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.collision_mask = Blocks.STILL
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Head-on it bounces; brushing past, it slides along and loses a little speed.
func _meet_walls(forward: Vector3) -> void:
	for i: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(i)
		var normal: Vector3 = hit.get_normal()
		if normal.y > WALL_NORMAL_MAX_Y or hit.get_collider() is RollingBall:
			continue
		if -normal.dot(forward) * signf(_speed) < HEAD_ON:
			_speed = move_toward(_speed, 0.0, absf(_speed) * 0.02)
			continue
		if _speed < 0.0:
			_back_timer = 0.0
			_speed = 0.0
			if _has_target and _help <= 0.0:
				# Something behind as well as in front.
				_help = HELP_TIME
				_helped += 1
		elif _speed > 2.0 and _bump_timer <= 0.0:
			_bounce(hit.get_collider() is AnimatableBody3D)
		else:
			_speed = 0.0
			if _back_timer <= 0.0:
				_drive_round(hit.get_collider() is AnimatableBody3D)
			_back_timer = maxf(_back_timer, BACK_TIME)
		return


## A click sent him here and somebody stands in the way: another way round, or he stops. The bus (`backs_off`)
## makes room by itself, so he waits longer for it.
func _drive_round(backs_off: bool) -> void:
	if not _has_target:
		return
	# Only bumps on one spot count.
	if global_position.distance_to(_tried_at) > 4.0:
		_tries = 0
		_tried_at = global_position
	_tries += 1
	if _tries > (TRIES * 2 if backs_off else TRIES):
		_has_target = false
		return
	if not _path.detour(get_world_3d(), paths, global_position, 1.0, [4.0, 7.0, 10.0], [get_rid()]):
		# It cut a corner, or the way is free again: planned anew from here.
		_path.plan(paths, global_position, _path.end())


## Pitch and roll from the ground under the four wheels, softened by the springs.
func _follow_ground(delta: float) -> void:
	var ahead: Vector3 = -transform.basis.z * AXLES
	var right: Vector3 = transform.basis.x * WHEELS
	var rise: float = _ground(ahead) - _ground(-ahead)
	var tip: float = _ground(right) - _ground(-right)
	var goal: Vector3 = Vector3(atan2(rise, 2.0 * AXLES), 0.0, atan2(tip, 2.0 * WHEELS))
	_tilt.rotation = _tilt.rotation.lerp(goal, 1.0 - exp(-12.0 * delta))
	_shape.rotation = _tilt.rotation
	# The nose lifts when it pulls away and dips when it brakes; in a bend it leans outwards.
	var push: float = clampf((_speed - _speed_was) / maxf(delta, 0.001), -12.0, 12.0)
	_speed_was = _speed
	var side: float = angle_difference(_last_yaw, rotation.y) / maxf(delta, 0.001) * _speed
	var springs: Vector2 = Vector2(push, -clampf(side, -12.0, 12.0)) * SPRINGS
	_lean = _lean.lerp(springs, 1.0 - exp(-6.0 * delta))
	_body.rotation = Vector3(_lean.x, 0.0, _lean.y)
	if _wheels != null:
		var yaw_rate: float = angle_difference(_last_yaw, rotation.y) / maxf(delta, 0.001)
		_wheels.roll(velocity.length() * signf(_speed), yaw_rate, delta)


func _ground(off: Vector3) -> float:
	return Land.height(Vector2(global_position.x + off.x, global_position.z + off.z))


func _bounce(backs_off: bool) -> void:
	_bump_timer = BUMP_COOLDOWN
	_speed = -_speed * 0.35
	_back_timer = BACK_TIME
	_drive_round(backs_off)
	Sfx.play(&"boing")
	EventLog.log_event(&"bump")
	bumped.emit()
	var tween: Tween = create_tween()
	tween.tween_property(_body, "position:y", 0.5, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_property(_body, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(
		Tween.EASE_OUT
	)
