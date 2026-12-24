class_name PeopleGait
extends SkeletonModifier3D
## The steps of the boy, Tygrytsa and the villagers. It walks and runs them at exactly the speed they
## really have: slow is a walk with a foot always down, fast is a run with a little flight, and the feet
## on the ground stay where they are. On a slope both feet reach the ground. It lies over the clips in the
## model file, so somebody can point or wave while walking. In the skeleton x is its left, y up, z ahead.

## A foot comes down on the ground.
signal stepped

const GRAVITY: float = 9.8
## Slower than this it stands.
const STILL: float = 0.12
## From walking to running, as a share of the speed at which a leg this long must run.
const WALK_UP_TO: float = 0.60
const RUN_FROM: float = 0.95
## Clips in which the feet stand on the ground.
const STANDING: Array[StringName] = [&"idle", &"point", &"wave", &"greet"]
const SIDES: Array[String] = ["_l", "_r"]
const X: Vector3 = Vector3.RIGHT
const SIDEWAYS: Vector3 = Vector3.FORWARD
const UP: Vector3 = Vector3.UP


## One leg at rest, seen from the side: (z ahead, y up).
class Leg:
	var side: float
	var hip: Vector2
	var ankle: Vector2
	var ball: Vector2
	var thigh: float
	var shin: float
	var thigh_rest: float
	var shin_rest: float


## Metres a second it really goes, and the way the ground faces (in the world).
var speed: float = 0.0
var ground: Vector3 = Vector3.UP
## A jump (Walker): how far off the ground it feels, and how deep it bends its knees before and after, 0..1.
var air: float = 0.0
var squat: float = 0.0
## On a swing: 1 sits and holds the ropes; its legs from -1 (pulled in) to 1 (stretched out in front).
var ride: float = 0.0
var legs: float = 0.0
## Its hands: 1 both push something in front of it, -1 the right one pulls something behind it.
var hands: float = 0.0

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _legs: Array[Leg] = []
## Bones that this moves: index, turn at rest (from its parent, and in the whole skeleton).
var _bones: Dictionary[String, int] = {}
var _own: Dictionary[String, Quaternion] = {}
var _whole: Dictionary[String, Quaternion] = {}
var _tail: Array[String] = []
var _hip_height: float = 0.4
var _phase: float = 0.0
var _on: float = 0.0
var _arms_on: float = 0.0
var _pace: float = 0.0
var _turns: Dictionary[String, Quaternion] = {}


static func add_to(model: Node3D, player: AnimationPlayer) -> PeopleGait:
	var found: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or (found[0] as Skeleton3D).find_bone("thigh_l") < 0:
		return null
	var gait: PeopleGait = PeopleGait.new()
	gait.name = "Gait"
	gait._player = player
	gait._learn(found[0])
	(found[0] as Skeleton3D).add_child(gait)
	return gait


func _learn(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	var names: Array[String] = ["pelvis", "spine_01", "spine_03", "neck_01", "head"]
	for part: String in ["upperarm", "lowerarm", "thigh", "calf", "foot"]:
		names.append_array([part + "_l", part + "_r"])
	for i: int in range(1, 5):
		if skeleton.find_bone("tail_0%d" % i) >= 0:
			_tail.append("tail_0%d" % i)
	names.append_array(_tail)
	for bone: String in names:
		var i: int = skeleton.find_bone(bone)
		if i < 0:
			continue
		_bones[bone] = i
		_own[bone] = skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
		_whole[bone] = skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	for side: String in SIDES:
		var leg: Leg = Leg.new()
		var knee: Vector2 = _seen("calf" + side)
		leg.side = _place("foot" + side).x
		leg.hip = _seen("thigh" + side)
		leg.ankle = _seen("foot" + side)
		leg.ball = _seen("ball" + side)
		leg.thigh = leg.hip.distance_to(knee)
		leg.shin = knee.distance_to(leg.ankle)
		leg.thigh_rest = _slant(leg.hip, knee)
		leg.shin_rest = _slant(knee, leg.ankle)
		_legs.append(leg)
	_hip_height = _legs[0].hip.y


func _place(bone: String) -> Vector3:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin


func _seen(bone: String) -> Vector2:
	var at: Vector3 = _place(bone)
	return Vector2(at.z, at.y)


## How far a limb from `a` to `b` is turned from hanging straight down (positive: back).
static func _slant(a: Vector2, b: Vector2) -> float:
	return atan2(a.x - b.x, a.y - b.y)


func _process_modification_with_delta(delta: float) -> void:
	if _legs.is_empty():
		return
	var clip: StringName = _player.assigned_animation
	var acting: bool = _player.is_playing() and clip != &"idle"
	_pace = lerpf(_pace, speed, 1.0 - exp(-14.0 * delta))
	var going: bool = _pace > STILL
	if going and _on < 0.01:
		# The first step is a step: the left foot leaves the ground.
		_phase = 0.5
	_on = move_toward(_on, 1.0 if going else 0.0, delta / 0.16)
	_arms_on = move_toward(_arms_on, 0.0 if acting else _on, delta / 0.2)
	var lean: Vector3 = _lean_of_ground()
	var level: bool = absf(lean.x) + absf(lean.z) < 0.01
	if _on > 0.0:
		_step(delta, lean)
	elif not level and STANDING.has(clip):
		_stand(lean)
	if air > 0.0 or squat > 0.0:
		_jump(lean)
	if ride > 0.0:
		_sit()
	if hands != 0.0:
		_haul()


## The ground's rise for a metre to the left (x) and ahead (z), in the skeleton's own directions.
func _lean_of_ground() -> Vector3:
	var n: Vector3 = (_skeleton.global_basis.orthonormalized().inverse() * ground).normalized()
	return Vector3(-n.x / maxf(n.y, 0.5), 0.0, -n.z / maxf(n.y, 0.5))


## Both feet on sloping ground, the hips down as far as the lower foot needs.
func _stand(lean: Vector3) -> void:
	_turns.clear()
	var drop: float = 0.0
	for leg: Leg in _legs:
		drop = minf(drop, lean.x * leg.side + lean.z * leg.ankle.x)
	for i: int in _legs.size():
		var leg: Leg = _legs[i]
		var rise: float = lean.x * leg.side + lean.z * leg.ankle.x
		_bend(i, leg.ankle + Vector2(0, rise), drop, -rad_to_deg(atan(lean.z)))
	_put(1.0, 0.0)
	_hips(drop, 1.0)


## Knees bent to push off and to land; in the air the feet come up under it and the arms fly up.
func _jump(lean: Vector3) -> void:
	_turns.clear()
	var hip: float = _hip_height
	var bob: float = -0.24 * hip * squat
	for i: int in _legs.size():
		var leg: Leg = _legs[i]
		var apart: float = 0.16 if i == 0 else -0.10
		var rise: float = (lean.x * leg.side + lean.z * leg.ankle.x) * (1.0 - air)
		_bend(i, leg.ankle + Vector2(apart * hip * air, 0.30 * hip * air + rise), bob, 24.0 * air)
		var side: float = 1.0 if i == 0 else -1.0
		_turn("upperarm" + SIDES[i], [[SIDEWAYS, 13.0 * side], [X, 30.0 * squat - 125.0 * air]])
		_turn("lowerarm" + SIDES[i], [[X, -20.0 - 15.0 * squat]])
	_turn("spine_01", [[X, 14.0 * squat - 3.0 * air]])
	_turn("spine_03", [[X, 8.0 * squat - 3.0 * air]])
	_turn("neck_01", [[X, -10.0 * squat]])
	_turn("head", [[X, -8.0 * squat - 6.0 * air]])
	# It slides over quickly from whatever the steps were just doing.
	var share: float = minf(1.0, 3.0 * maxf(air, squat))
	_put(share, share)
	_hips(bob, share)


## How high the seat of its trousers is when it sits (in the model's own size).
func seat_height() -> float:
	return _hip_height - 0.07


## Sits on a swing with both hands on the ropes (0.36 m from the middle), leaning back as the legs go out.
func _sit() -> void:
	_turns.clear()
	var out: float = clampf(legs, -1.3, 1.3)
	for i: int in _legs.size():
		var side: float = 1.0 if i == 0 else -1.0
		_turn("thigh" + SIDES[i], [[X, -84.0 - 5.0 * out]])
		_turn("calf" + SIDES[i], [[X, 74.0 - 36.0 * out]])
		_turn("foot" + SIDES[i], [[X, 8.0 * out]])
		_turn("upperarm" + SIDES[i], [[X, 52.0], [SIDEWAYS, 4.0 * side]])
		_turn("lowerarm" + SIDES[i], [[X, -138.0]])
	_turn("spine_01", [[X, -5.0 * out]])
	_turn("spine_03", [[X, -4.0 * out]])
	_turn("neck_01", [[X, 4.0 * out]])
	_turn("head", [[X, 3.0 * out]])
	_put(ride, ride)
	_hips(0.0, ride)


## Leans into it, with both arms out in front, or one stretched back to the cord; its legs go on walking.
func _haul() -> void:
	_turns.clear()
	if hands > 0.0:
		for i: int in _legs.size():
			_turn("upperarm" + SIDES[i], [[SIDEWAYS, 9.0 if i == 0 else -9.0], [X, -34.0]])
			_turn("lowerarm" + SIDES[i], [[X, -12.0]])
		_turn("spine_01", [[X, 17.0]])
		_turn("spine_03", [[X, 9.0]])
		_turn("neck_01", [[X, -10.0]])
		_turn("head", [[X, -8.0]])
	else:
		_turn("upperarm_r", [[SIDEWAYS, -16.0], [X, 46.0]])
		_turn("lowerarm_r", [[X, -8.0]])
		_turn("spine_01", [[X, 9.0], [UP, -8.0]])
		_turn("head", [[UP, 8.0]])
	_put(0.0, absf(hands))


func _step(delta: float, lean: Vector3) -> void:
	var size: float = maxf(_skeleton.global_basis.get_scale().x, 0.01)
	var hip: float = _hip_height
	# How fast this is for legs of this length (Froude): under 0.6 everybody walks, over 0.95 runs.
	var brisk: float = _pace / sqrt(GRAVITY * hip * size)
	var run: float = smoothstep(WALK_UP_TO, RUN_FROM, brisk)
	# The share of time a foot stands, and how far the body passes over it meanwhile.
	var stand: float = lerpf(0.62, 0.30, run)
	var walked: float = clampf(0.4 + 1.2 * brisk, 0.45, 0.95)
	var reach: float = hip * lerpf(walked, lerpf(0.85, 1.05, smoothstep(0.9, 1.7, brisk)), run)
	var was: float = _phase
	_phase = fposmod(_phase + _pace * delta / size * stand / reach, 1.0)
	# Each foot lands when its own cycle begins; the right one is half a cycle behind.
	if air <= 0.0 and (_phase < was or (was < 0.5 and _phase >= 0.5)):
		stepped.emit()
	var t: float = _phase * TAU
	var mid: float = 2.0 * t - TAU * stand
	# A walker is highest over the standing foot, a runner lowest.
	var bob: float = hip * lerpf(-0.055 + 0.020 * cos(mid), -0.115 - 0.045 * cos(mid), run)
	_turns.clear()
	for i: int in _legs.size():
		var leg: Leg = _legs[i]
		var foot: Vector3 = _foot_at(_phase + 0.5 * i, stand, run)
		var ahead: float = foot.x * reach
		var high: float = foot.y * hip
		# The heel comes up round the ball of the foot, which stays where it is.
		var up: float = deg_to_rad(maxf(0.0, foot.z))
		var back: float = leg.ball.x - leg.ankle.x
		var tall: float = leg.ankle.y - leg.ball.y
		ahead += back * (1.0 - cos(up)) + tall * sin(up)
		high += back * sin(up) - tall * (1.0 - cos(up))
		var target: Vector2 = leg.ankle + Vector2(ahead, high)
		target.y += lean.x * leg.side + lean.z * target.x
		_bend(i, target, bob, foot.z - rad_to_deg(atan(lean.z)))
	_swing_body(t, run, clampf(brisk * 1.8, 0.35, 1.0))
	_put(_on, _arms_on)
	_hips(bob, _on)


## Where a foot is in its cycle: ahead (share of the reach), height (share of the hips'), heel up (degrees).
static func _foot_at(phase: float, stand: float, run: float) -> Vector3:
	var p: float = fposmod(phase, 1.0)
	var front: float = lerpf(0.5, 0.40, run)
	var push: float = lerpf(26.0, 34.0, run)
	var toes_up: float = lerpf(14.0, 5.0, run)
	if p < stand:
		var k: float = p / stand
		var heel: float = (
			-toes_up * (1.0 - smoothstep(0.0, 0.18, k)) + push * pow(maxf(0.0, k - 0.55) / 0.45, 1.6)
		)
		return Vector3(front - k, 0.0, heel)
	var k: float = (p - stand) / (1.0 - stand)
	# It leaves and lands at the speed of the ground, so nothing jerks.
	var glide: float = (1.0 - stand) / stand
	var along: float = _ease(k, front - 1.0, front, -glide, -glide)
	var lift: float = lerpf(0.11, 0.36, run) * sin(PI * pow(k, lerpf(0.9, 0.8, run)))
	var kick: float = lerpf(18.0, 46.0, run) * sin(PI * minf(1.0, k * 1.6))
	return Vector3(along, lift, lerpf(push, -toes_up, smoothstep(0.0, 0.85, k)) + kick)


## From a to b with these speeds at the ends (Hermite).
static func _ease(k: float, a: float, b: float, start: float, end: float) -> float:
	var k2: float = k * k
	var k3: float = k2 * k
	return (
		(2.0 * k3 - 3.0 * k2 + 1.0) * a
		+ (k3 - 2.0 * k2 + k) * start
		+ (3.0 * k2 - 2.0 * k3) * b
		+ (k3 - k2) * end
	)


## Turns thigh, shin and foot so that the ankle is at `target`, the hips raised by `bob`.
func _bend(i: int, target: Vector2, bob: float, heel: float) -> void:
	var leg: Leg = _legs[i]
	var hip: Vector2 = leg.hip + Vector2(0, bob)
	var a: float = leg.thigh
	var b: float = leg.shin
	var far: float = clampf(hip.distance_to(target), absf(a - b) + 0.001, (a + b) * 0.9985)
	var open: float = acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var thigh: float = _slant(hip, target) - open
	var knee: Vector2 = hip + Vector2(-sin(thigh), -cos(thigh)) * a
	var got: Vector2 = hip + (target - hip).normalized() * far
	var thigh_turn: float = rad_to_deg(thigh - leg.thigh_rest)
	var shin_turn: float = rad_to_deg(_slant(knee, got) - leg.shin_rest)
	_turn("thigh" + SIDES[i], [[X, thigh_turn]])
	_turn("calf" + SIDES[i], [[X, shin_turn - thigh_turn]])
	_turn("foot" + SIDES[i], [[X, heel - shin_turn]])


func _swing_body(t: float, run: float, effort: float) -> void:
	var swing: float = lerpf(24.0, 40.0, run) * effort * cos(t - 0.35)
	var elbow: float = lerpf(18.0, 72.0, run)
	for i: int in 2:
		var side: float = 1.0 if i == 0 else -1.0
		# A runner's elbow opens behind him and closes in front.
		var fold: float = elbow - 14.0 * run * side * cos(t - 0.35)
		_turn("upperarm" + SIDES[i], [[SIDEWAYS, 13.0 * side], [X, swing * side - 6.0 * run]])
		_turn("lowerarm" + SIDES[i], [[X, -fold]])
	var side: float = cos(t - 0.3) * lerpf(0.7, 1.0, run) * effort
	_turn("spine_01", [[X, lerpf(2.0, 7.0, run)], [UP, 5.0 * side]])
	_turn("spine_03", [[X, lerpf(1.0, 4.0, run)], [UP, -10.0 * side]])
	_turn("neck_01", [[X, lerpf(-1.5, -6.0, run)], [UP, 4.0 * side]])
	_turn("head", [[X, lerpf(-1.0, -4.0, run) + 1.5 * cos(2.0 * t)], [SIDEWAYS, 1.8 * side]])
	for i: int in _tail.size():
		var wave: float = 4.0 * sin(t * 2.0 - i * 0.6)
		_turn(_tail[i], [[UP, 15.0 * sin(t - i * 0.7)], [SIDEWAYS, 6.0 - wave]])


## Turns [axis, degrees] one after another round the skeleton's own directions.
func _turn(bone: String, turns: Array) -> void:
	var q: Quaternion = Quaternion.IDENTITY
	for turn: Array in turns:
		q = Quaternion(turn[0] as Vector3, deg_to_rad(float(turn[1]))) * q
	_turns[bone] = q


## Lays the turns over the clip: legs by `legs`, all above the hips by `rest`.
func _put(legs: float, rest: float) -> void:
	for bone: String in _turns:
		if not _bones.has(bone):
			continue
		var share: float = legs if bone.begins_with("thigh") or bone.begins_with("calf") else rest
		if bone.begins_with("foot"):
			share = legs
		if share <= 0.0:
			continue
		var i: int = _bones[bone]
		var goal: Quaternion = _own[bone] * (_whole[bone].inverse() * _turns[bone] * _whole[bone])
		_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i).slerp(goal, share))


func _hips(up: float, share: float) -> void:
	var i: int = _bones["pelvis"]
	var parent: int = _skeleton.get_bone_parent(i)
	var turned: Quaternion = Quaternion.IDENTITY
	if parent >= 0:
		turned = _skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion()
	var goal: Vector3 = _skeleton.get_bone_rest(i).origin + turned.inverse() * Vector3(0, up, 0)
	_skeleton.set_bone_pose_position(i, _skeleton.get_bone_pose_position(i).lerp(goal, share))
