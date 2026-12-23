class_name PlayCamera
extends RefCounted
## Follow-camera presets for the village. `ACTIVE` is the one the game uses; the others are kept so
## the old high view is easy to restore. Dev runs can pick one with the ARBUZ_CAM environment
## variable (for example ARBUZ_CAM=low), which tools/capture_corner.gd uses to compare them.

## name -> {walk: offset from the hero, drive: offset from the car, fov}
const PRESETS: Dictionary = {
	"high": {"walk": Vector3(0, 8.6, 7.4), "drive": Vector3(0, 12.0, 10.0), "fov": 46.0, "pitch": 49.0},
	"mid": {"walk": Vector3(0, 5.2, 8.6), "drive": Vector3(0, 7.5, 12.0), "fov": 50.0, "pitch": 31.0},
	"low": {"walk": Vector3(0, 3.0, 6.4), "drive": Vector3(0, 4.4, 9.5), "fov": 54.0, "pitch": 25.0},
	"play": {"walk": Vector3(0, 3.4, 7.2), "drive": Vector3(0, 5.0, 10.8), "fov": 56.0, "pitch": 15.0},
}
const ACTIVE: String = "play"
## The camera keeps at least this far above the ground.
const ABOVE_GROUND: float = 1.5
## The camera behind him stands this much nearer (a share of the "walk" distance), under the same angle.
const NEAR: float = 0.8
## The height on him that keeps its place in the picture.
const MIDDLE: Vector3 = Vector3(0, 0.9, 0)

## What the play camera looks at: him or his car (kept by ViewClear).
static var focus: Vector3 = Vector3.ZERO
## True: the camera follows behind him and turns with him (TurningCamera); false: it always looks north.
static var turning: bool = asked_for() != "north"
## 1: as near as behind him, 0: far enough to see a door with its cards or a talk (TurningCamera).
static var near: float = 1.0
## Where the camera looks: 0 is north, turning to the left counts up (radians).
static var yaw: float = 0.0


static func name_in_use() -> String:
	var wanted: String = OS.get_environment("ARBUZ_CAM")
	return wanted if PRESETS.has(wanted) else ACTIVE


static func walk_offset() -> Vector3:
	var far: Vector3 = PRESETS[name_in_use()]["walk"]
	return far.lerp(MIDDLE + (far - MIDDLE) * NEAR, near if turning else 0.0)


static func drive_offset() -> Vector3:
	return PRESETS[name_in_use()]["drive"]


## Started with --camera=behind or --camera=north: that wins over the saved choice. "" without it.
static func asked_for() -> String:
	for wanted: String in ["behind", "north"]:
		if OS.get_cmdline_user_args().has("--camera=" + wanted):
			return wanted
	return ""


## The way the camera looks over the ground.
static func ahead() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, yaw)


## Downward tilt of the camera, in degrees.
static func pitch_deg() -> float:
	return PRESETS[name_in_use()]["pitch"]


static func fov() -> float:
	return PRESETS[name_in_use()]["fov"]


## A damped follow camera that starts at its target.
static func make_follow(parent: Node, target: Node3D, offset: Vector3, prio: int) -> PhantomCamera3D:
	var pcam: PhantomCamera3D = PhantomCamera3D.new()
	# Start at the target, or the damped follow glides over the whole map from its centre.
	pcam.position = target.global_position + offset
	pcam.tween_on_load = false
	parent.add_child(pcam)
	pcam.follow_mode = PhantomCamera3D.FollowMode.SIMPLE
	pcam.follow_target = target
	pcam.follow_offset = offset
	pcam.follow_damping = true
	pcam.follow_damping_value = Vector3(0.3, 0.3, 0.3)
	pcam.rotation = Vector3(-deg_to_rad(pitch_deg()), 0, 0)
	var tween: PhantomCameraTween = PhantomCameraTween.new()
	tween.duration = 0.9
	tween.transition = PhantomCameraTween.TransitionType.SINE
	tween.ease = PhantomCameraTween.EaseType.EASE_IN_OUT
	pcam.tween_resource = tween
	pcam.priority = prio
	return pcam


## A camera that stands still.
static func make_still(parent: Node, eye: Vector3, aim: Vector3, prio: int) -> PhantomCamera3D:
	var pcam: PhantomCamera3D = PhantomCamera3D.new()
	pcam.position = eye
	pcam.basis = Basis.looking_at(aim - eye)
	pcam.tween_on_load = false
	parent.add_child(pcam)
	pcam.priority = prio
	return pcam


## How much higher the camera has to stand behind `at`, so that neither it nor its line of sight dips into
## a hill.
static func lift(at: Vector3, offset: Vector3) -> float:
	var most: float = 0.0
	for i: int in range(3, 11):
		var t: float = i / 10.0
		var spot: Vector3 = at + offset * t
		var clear: float = lerpf(0.15, ABOVE_GROUND, t)
		most = maxf(most, (Land.height(Vector2(spot.x, spot.z)) + clear - spot.y) / t)
	return most


static func attach_clear(
	parent: Node, hero: Node3D, car: Node3D, walk_cam: PhantomCamera3D, drive_cam: PhantomCamera3D
) -> void:
	var clear: ViewClear = ViewClear.new()
	clear.hero = hero
	clear.car = car
	clear.walk_cam = walk_cam
	clear.drive_cam = drive_cam
	parent.add_child(clear)


## Tells the shaders where the camera and the hero are each frame, so trees between them fade.
class ViewClear:
	extends Node
	var hero: Node3D
	var car: Node3D
	var walk_cam: PhantomCamera3D
	var drive_cam: PhantomCamera3D

	## Over a bank behind him the camera rises and looks down a little more: he stays where he is in the
	## picture.
	func _rise(cam: PhantomCamera3D, target: Node3D, offset: Vector3, delta: float) -> void:
		var turned: Vector3 = offset.rotated(Vector3.UP, PlayCamera.yaw)
		var wish: float = PlayCamera.lift(target.global_position, turned)
		var now: float = cam.follow_offset.y - offset.y
		now = lerpf(now, wish, 1.0 - exp(-delta * (6.0 if wish > now else 1.5)))
		cam.follow_offset = turned + Vector3(0, now, 0)
		var before: float = atan2(offset.y - 0.9, offset.z)
		var tilt: float = atan2(offset.y + now - 0.9, offset.z) - before
		cam.rotation = Vector3(-deg_to_rad(PlayCamera.pitch_deg()) - tilt, PlayCamera.yaw, 0.0)

	func _process(delta: float) -> void:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera == null or hero == null:
			return
		_rise(walk_cam, hero, PlayCamera.walk_offset(), delta)
		_rise(drive_cam, car, PlayCamera.drive_offset(), delta)
		var target: Node3D = car if drive_cam.priority > 10 else hero
		RenderingServer.global_shader_parameter_set(&"view_cam", camera.global_position)
		PlayCamera.focus = target.global_position + Vector3(0, 0.9, 0)
		RenderingServer.global_shader_parameter_set(&"view_focus", PlayCamera.focus)
