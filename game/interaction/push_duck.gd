class_name PushDuck
extends Clickable
## The toy maker's big wooden duck on wheels. He pushes it along its way from behind; at the end it hops
## round, and the next time he pulls it back on its cord. Its wings flap as it rolls, because they lie on the
## egg-shaped cams of the rear wheels, just as in the drawings of the real toy. The model:
## tools/blender/build_push_duck.py (the same SIZE, and the same places of axles and hinges).

const SIZE: float = 6.0 / 1000.0
const WHEEL: float = 26.0 * SIZE
const AXLE: Vector3 = Vector3(57, 26, 40)
const HINGE: Vector3 = Vector3(37, 56, 0)
## The cord is tied to its breast.
const BREAST: Vector3 = Vector3(0, 62, 79)
const CORD: float = 0.011
## Where it lies when nobody holds it.
const CORD_ON_GROUND: Vector3 = Vector3(0.25, 0.02, 1.45)
## How far behind it he pushes, and how far ahead he pulls (metres from its middle).
const BEHIND: float = 0.82
const AHEAD: float = 1.75
const SPEED: float = 1.2
const GATHERS: float = 1.6
## Somebody stands in its way: so long it waits before he lets go (seconds).
const PATIENCE: float = 2.0
const TURN_TIME: float = 0.7
const HOP: float = 0.35
const WORDS: Array[StringName] = [&"push", &"pull"]

## Who pushes or pulls it.
var helper: Hero
## It reached the end of its way the last time.
var done: bool = false

var _from: Vector2
var _to: Vector2
## Metres gone from _from to _to.
var _at: float = 0.0
var _pulls: bool = false
var _speed: float = 0.0
var _roll: float = 0.0
var _waits: float = 0.0
var _turning: float = 1.0
var _body: StaticBody3D
var _cord: MeshInstance3D
var _bead: MeshInstance3D


## It rolls from `from` (where he pushes) to `to` and back.
func stand(from: Vector3, to: Vector3) -> void:
	var word: WordEntry = WordDB.get_word(&"push")
	setup(word.id, word.uk, word.en, Props.make(&"push_duck"), Vector3(1.4, 1.3, 1.6))
	_from = Vector2(from.x, from.z)
	_to = Vector2(to.x, to.z)
	_body = Solids.attach(self, "push_duck", true)
	_cord = make_cord()
	_bead = _cord.get_child(0)
	add_child(_cord)
	_cord.top_level = true
	_place()


## A cord one metre long along y, with a red bead at its end.
static func make_cord() -> MeshInstance3D:
	var line: CylinderMesh = CylinderMesh.new()
	line.top_radius = CORD
	line.bottom_radius = CORD
	line.height = 1.0
	line.radial_segments = 8
	line.rings = 0
	var cord: MeshInstance3D = MeshInstance3D.new()
	cord.mesh = line
	cord.material_override = RealMaterials.get_material("rope")
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.045
	ball.height = 0.09
	var bead: MeshInstance3D = MeshInstance3D.new()
	bead.mesh = ball
	bead.material_override = RealMaterials.get_material("enamel_red")
	cord.add_child(bead)
	bead.top_level = true
	return cord


## Lays the cord between two places in the world.
static func lay_cord(cord: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way: Vector3 = to - from
	var up: Vector3 = way.normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.UP).normalized()
	cord.global_transform = Transform3D(Basis(side, way, side.cross(up)), (from + to) / 2.0)
	(cord.get_child(0) as Node3D).global_transform = Transform3D(Basis.IDENTITY, to)


## Turns the wheels of the drawn duck by `roll` (radians); the wings follow the cams.
static func pose(art: Node3D, roll: float) -> void:
	for wheel: Node in art.find_children("Wheel*", "", true, false):
		(wheel as Node3D).rotation.x = roll
	# From the drawings: the wing's foot rests on a cam that sits 3.2 mm beside the axle.
	var lift: float = (26.0 - 3.2 * cos(roll) + 19.2 + 7.0 - 56.0) / 12.6
	for wing: Node in art.find_children("Flap*", "", true, false):
		(wing as Node3D).rotation.z = asin(clampf(lift, -1.0, 1.0)) + deg_to_rad(50.5)


## Which word the next go teaches: he pushes it there and pulls it back.
func next_word() -> StringName:
	return WORDS[int(_pulls)]


## Where he stands to take hold of it: behind its tail, or in front of its beak.
func step() -> Vector3:
	var spot: Vector2 = _spot() + _way() * (AHEAD if _pulls else -BEHIND)
	return Land.place(Vector3(spot.x, 0, spot.y))


func is_ready() -> bool:
	return helper == null and _turning >= 1.0


func take(who: Hero) -> void:
	helper = who
	done = false
	_speed = 0.0
	_waits = 0.0
	word_id = next_word()
	var word: WordEntry = WordDB.get_word(word_id)
	word_uk = word.uk
	word_en = word.en
	_body.add_collision_exception_with(who)
	who.add_collision_exception_with(_body)


func let_go() -> void:
	if helper == null:
		return
	_body.remove_collision_exception_with(helper)
	helper.remove_collision_exception_with(_body)
	helper = null
	_speed = 0.0


## The camera looks from the side of its way, or he would hide it: along this (radians, like PlayCamera.yaw),
## or the other way about when that is much nearer. It is the same there and back.
func side_yaw() -> float:
	var way: Vector2 = _to - _from
	return atan2(-way.x, -way.y) - PI / 2.0


func way() -> Vector3:
	return Vector3(_way().x, 0.0, _way().y)


func is_pulled() -> bool:
	return helper != null and _pulls


## "This is a push" is no English: he hears what he can do with it.
func say_name() -> void:
	Speech.line("toy:%s" % next_word(), null, true)


## The way he pushes or pulls it now (its beak always goes first).
func _way() -> Vector2:
	return (_to - _from).normalized() * (-1.0 if _pulls else 1.0)


func _spot() -> Vector2:
	return _from + (_to - _from).normalized() * _at


func _physics_process(delta: float) -> void:
	if _turning < 1.0:
		_turning = minf(1.0, _turning + delta / TURN_TIME)
	if helper != null:
		_go(delta)
	_place()


func _go(delta: float) -> void:
	var left: float = _at if _pulls else _from.distance_to(_to) - _at
	var behind: float = Vector2(step().x, step().z).distance_to(
		Vector2(helper.global_position.x, helper.global_position.z)
	)
	# It waits for him, and for whoever stands in the way.
	var free: bool = behind < 0.5 and _is_open()
	_waits = 0.0 if free else _waits + delta
	_speed = move_toward(_speed, minf(SPEED, sqrt(2.0 * left) + 0.15) if free else 0.0, GATHERS * delta)
	var gone: float = minf(_speed * delta, left)
	_at += -gone if _pulls else gone
	var was: float = _roll
	_roll += gone / WHEEL
	if floorf(was / TAU) != floorf(_roll / TAU):
		Sfx.play_at(&"clack", global_position)
	if left - gone <= 0.001:
		done = true
		helper.get_off()
		_pulls = not _pulls
		_turning = 0.0
	elif _waits > PATIENCE:
		helper.get_off()


func _is_open() -> bool:
	var way: Vector2 = _way()
	var skip: Array[RID] = [_body.get_rid(), helper.get_rid()]
	return (
		Solids.free_way(
			get_world_3d(),
			global_position + Vector3(0, 0.75, 0),
			Vector3(way.x, 0, way.y) * 0.95,
			0.4,
			Blocks.SOLID & ~Blocks.LAYER_BALL,
			skip
		)
		> 0.95
	)


## On the ground, along its slope, beak first; at the end of its way it hops round.
func _place() -> void:
	var here: Vector2 = _spot()
	var way: Vector2 = _way()
	var up: Vector3 = Land.normal(here)
	var ahead: Vector3 = Vector3(way.x, 0, way.y).slide(up).normalized()
	var stands: Basis = Basis(up.cross(ahead), up, ahead)
	if _turning < 1.0:
		stands = stands * Basis(Vector3.UP, PI * (1.0 - smoothstep(0.0, 1.0, _turning)))
	var ground: Vector3 = Land.place(Vector3(here.x, 0, here.y))
	global_transform = Transform3D(stands, ground + Vector3.UP * HOP * sin(PI * _turning))
	pose(visual, _roll)
	_cord.visible = _pulls and _turning >= 1.0
	if _cord.visible:
		var end: Vector3 = global_transform * CORD_ON_GROUND
		end = Land.place(Vector3(end.x, 0, end.z)) + Vector3(0, CORD_ON_GROUND.y + 0.02, 0)
		lay_cord(_cord, global_transform * (BREAST * SIZE), helper.hand() if helper != null else end)
