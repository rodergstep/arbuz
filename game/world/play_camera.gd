class_name PlayCamera
extends RefCounted
## Follow-camera presets for the village. `ACTIVE` is the one the game uses; the others are kept so
## the old high view is easy to restore. Dev runs can pick one with the ARBUZ_CAM environment
## variable (for example ARBUZ_CAM=low), which tools/capture_look.gd uses to compare them.

## name -> {walk: offset from the hero, drive: offset from the car, fov}
const PRESETS: Dictionary = {
	"high": {"walk": Vector3(0, 8.6, 7.4), "drive": Vector3(0, 12.0, 10.0), "fov": 46.0, "pitch": 49.0},
	"mid": {"walk": Vector3(0, 5.2, 8.6), "drive": Vector3(0, 7.5, 12.0), "fov": 50.0, "pitch": 31.0},
	"low": {"walk": Vector3(0, 3.0, 6.4), "drive": Vector3(0, 4.4, 9.5), "fov": 54.0, "pitch": 25.0},
	"play": {"walk": Vector3(0, 3.4, 7.2), "drive": Vector3(0, 5.0, 10.8), "fov": 56.0, "pitch": 15.0},
}
const ACTIVE: String = "play"

## What the play camera looks at: him or his car (kept by ViewClear).
static var focus: Vector3 = Vector3.ZERO


static func name_in_use() -> String:
	var wanted: String = OS.get_environment("ARBUZ_CAM")
	return wanted if PRESETS.has(wanted) else ACTIVE


static func walk_offset() -> Vector3:
	return PRESETS[name_in_use()]["walk"]


static func drive_offset() -> Vector3:
	return PRESETS[name_in_use()]["drive"]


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


static func attach_clear(parent: Node, hero: Node3D, car: Node3D, drive_cam: PhantomCamera3D) -> void:
	var clear: ViewClear = ViewClear.new()
	clear.hero = hero
	clear.car = car
	clear.drive_cam = drive_cam
	parent.add_child(clear)


## Tells the shaders where the camera and the hero are each frame, so trees between them fade.
class ViewClear:
	extends Node
	var hero: Node3D
	var car: Node3D
	var drive_cam: PhantomCamera3D

	func _process(_delta: float) -> void:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera == null or hero == null:
			return
		var target: Node3D = car if drive_cam.priority > 10 else hero
		RenderingServer.global_shader_parameter_set(&"view_cam", camera.global_position)
		PlayCamera.focus = target.global_position + Vector3(0, 0.9, 0)
		RenderingServer.global_shader_parameter_set(&"view_focus", PlayCamera.focus)
