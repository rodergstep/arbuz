class_name PointerInput
extends Node
## Mouse and touch (touch arrives as an emulated mouse). Raycasts what is under the pointer and
## reports it: a click on the ground, a held button following the cursor, a click on a pickable
## thing, and hovering over a password card. It decides nothing; Town does.

signal ground_clicked(point: Vector3)
signal ground_held(point: Vector3)
signal pickable_clicked(area: Area3D)
signal hero_clicked
signal card_hovered(card: PasswordCard)
signal any_input

const HOLD_DELAY: float = 0.25
const HOLD_REPEAT: float = 0.1
const RAY_LENGTH: float = 200.0
## The low camera shows sky and far hills: a click there means "that way", this many metres on.
const FAR_CLICK: float = 14.0
## A thing this much further away than the wall in front of it is hidden, so it isn't picked.
const HIDDEN_BEHIND: float = 1.5
const MAX_OVERLAP: int = 6
## A wall this much nearer to the camera than he is stands between them (metres).
const IN_FRONT: float = 1.5
## The pointer rests on a thing he can click: so long after it last moved he may still be aiming (seconds).
const AIMING: float = 1.0
## Held on a place behind him, he goes that way, so far (metres), until the pointer moves this much (pixels).
const TURN_BACK: float = 10.0
const HELD_AHEAD: float = 9.0
const POINTER_MOVED: float = 40.0

## Where he may be sent (x/z), a little inside the fence.
var walk_area: Rect2 = Rect2(-52.0, -52.0, 104.0, 104.0)

var _pressed: bool = false
var _press_time: float = 0.0
var _repeat: float = 0.0
var _hovered: PasswordCard
## Where the pointer was last seen by an event (mouse or touch): holding follows this.
var _at: Vector2
## Seconds since the pointer moved, and whether it is on a thing.
var _rested: float = INF
var _on_thing: bool = false
## Held behind him: the place he was sent to, and where the pointer was then.
var _back: Vector3 = Vector3.INF
var _back_at: Vector2


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_at = (event as InputEventMouse).position
		if event is InputEventMouseMotion:
			_rested = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		any_input.emit()
		_pressed = event.pressed
		_press_time = 0.0
		_back = Vector3.INF
		if event.pressed:
			_click(event.position)
	elif event is InputEventMouseMotion:
		_hover(event.position)
	elif event is InputEventKey or event is InputEventJoypadButton:
		if event.is_pressed():
			any_input.emit()


func _process(delta: float) -> void:
	_rested += delta
	if not _pressed:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_pressed = false
		return
	_press_time += delta
	_repeat -= delta
	if _press_time >= HOLD_DELAY and _repeat <= 0.0:
		_repeat = HOLD_REPEAT
		ground_held.emit(_held_point())


## He points at a thing: the turning camera holds still, so that it doesn't slide away from him.
func is_aiming() -> bool:
	return _on_thing and not _pressed and _rested < AIMING


## Where holding sends him. The camera turns with him, so a place behind him would stay behind him for ever:
## he is sent that way once, until the pointer moves.
func _held_point() -> Vector3:
	if not PlayCamera.turning:
		return _ground_point(_at)
	if _back != Vector3.INF and _back_at.distance_to(_at) < POINTER_MOVED:
		return _back
	var point: Vector3 = _ground_point(_at)
	var way: Vector3 = point - PlayCamera.focus
	way.y = 0.0
	_back = Vector3.INF
	if way.length() > 0.8 and way.normalized().dot(PlayCamera.ahead()) < -0.3:
		var far: Vector3 = PlayCamera.focus + way.normalized() * TURN_BACK
		far.x = clampf(far.x, walk_area.position.x, walk_area.end.x)
		far.z = clampf(far.z, walk_area.position.y, walk_area.end.y)
		_back = Land.place(far)
		_back_at = _at
		return _back
	if way.length() > HELD_AHEAD:
		# Only a little way ahead: to a far place the planned way might first lead somewhere else.
		return Land.place(PlayCamera.focus + way.normalized() * HELD_AHEAD)
	return point


func _click(screen_pos: Vector2) -> void:
	var area: Area3D = _pick(screen_pos)
	if area != null:
		EventLog.log_event(&"click", {"on": String(area.name), "kind": area.get_class()})
		pickable_clicked.emit(area)
		return
	if _on_hero(screen_pos):
		EventLog.log_event(&"click", {"on": "hero"})
		hero_clicked.emit()
		return
	var p: Vector3 = _ground_point(screen_pos)
	EventLog.log_event(&"click", {"on": "ground", "x": snappedf(p.x, 0.1), "z": snappedf(p.z, 0.1)})
	ground_clicked.emit(p)


## The pointer is on the boy himself, and nothing stands before him.
func _on_hero(screen_pos: Vector2) -> bool:
	var hit: Dictionary = _raycast(screen_pos, Blocks.LAYER_HERO, false)
	return not hit.is_empty() and not _hidden(screen_pos, hit["position"])


## Where a click sends him. Every click answers: past the edge of the village or in the sky it
## means "that way", kept inside walk_area.
func _ground_point(screen_pos: Vector2) -> Vector3:
	var hit: Dictionary = _wall(screen_pos)
	var point: Vector3 = Vector3.ZERO
	if not hit.is_empty():
		point = hit["position"]
	else:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera == null:
			return point
		var ahead: Vector3 = camera.project_ray_normal(screen_pos)
		ahead.y = 0.0
		# Measured from about where he stands, not from the camera behind him.
		var reach: float = FAR_CLICK + PlayCamera.walk_offset().z
		point = camera.global_position + ahead.normalized() * reach
	return Vector3(
		clampf(point.x, walk_area.position.x, walk_area.end.x),
		maxf(hit["position"].y, 0.0) if not hit.is_empty() else 0.0,
		clampf(point.z, walk_area.position.y, walk_area.end.y)
	)


## The thing he means. Seen from low down, pick boxes overlap (a paint pot in front of the car),
## so among everything under the pointer it is the one he pointed at most squarely.
func _pick(screen_pos: Vector2) -> Area3D:
	var best: Area3D = null
	var best_score: float = INF
	var passed: Array[RID] = []
	for i: int in MAX_OVERLAP:
		var hit: Dictionary = _raycast(screen_pos, Blocks.LAYER_PICKABLE, true, passed)
		if hit.is_empty():
			break
		passed.append(hit["rid"])
		var area: Area3D = hit["collider"] as Area3D
		# (The cards of an open door are still there, unseen.)
		if area == null or not area.is_visible_in_tree() or _hidden(screen_pos, hit["position"]):
			continue
		var score: float = _off_centre(screen_pos, area)
		if score < best_score:
			best_score = score
			best = area
	return best


## How far from the middle of the thing's pick shape the pointer is: 0 centre, about 1 its edge.
func _off_centre(screen_pos: Vector2, area: Area3D) -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = camera.global_position
	var along: Vector3 = camera.project_ray_normal(screen_pos)
	for child: Node in area.get_children():
		var shape: CollisionShape3D = child as CollisionShape3D
		if shape != null and shape.shape != null:
			var to: Vector3 = shape.global_position - from
			var miss: float = (to - along * to.dot(along)).length()
			return miss / maxf(shape.shape.get_debug_mesh().get_aabb().size.length() / 2.0, 0.1)
	return 1.0


## True when a wall stands well in front of the picked thing.
func _hidden(screen_pos: Vector2, thing: Vector3) -> bool:
	var wall: Dictionary = _wall(screen_pos)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if wall.is_empty() or camera == null:
		return false
	var from: Vector3 = camera.global_position
	return from.distance_to(wall["position"]) + HIDDEN_BEHIND < from.distance_to(thing)


## The ground or the wall he points at. A roof or a wall between the camera and him doesn't count: he
## looks past it (the camera may hang just over a house), and a click there would send him behind himself.
func _wall(screen_pos: Vector2) -> Dictionary:
	var passed: Array[RID] = []
	var hit: Dictionary = {}
	for i: int in MAX_OVERLAP:
		hit = _raycast(screen_pos, Blocks.LAYER_WORLD, false, passed)
		if hit.is_empty():
			break
		var at: Vector3 = hit["position"]
		var above: float = at.y - Land.height(Vector2(at.x, at.z))
		if above < 0.6 or (at - PlayCamera.focus).dot(PlayCamera.ahead()) > -IN_FRONT:
			break
		passed.append(hit["rid"])
	return hit


func _hover(screen_pos: Vector2) -> void:
	var thing: Area3D = _pick(screen_pos)
	_on_thing = thing != null
	var card: PasswordCard = thing as PasswordCard
	if card != _hovered:
		_hovered = card
		if card != null:
			card_hovered.emit(card)


func _raycast(screen_pos: Vector2, mask: int, areas: bool, skip: Array[RID] = []) -> Dictionary:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return {}
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var to: Vector3 = from + camera.project_ray_normal(screen_pos) * RAY_LENGTH
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, mask)
	query.exclude = skip
	query.collide_with_areas = areas
	query.collide_with_bodies = not areas
	return get_viewport().get_world_3d().direct_space_state.intersect_ray(query)
