class_name FestivalDecor
extends Node3D
## The festival on the square (the finale): flag garlands from the clock tower, balloon
## bunches, a table with the baker's cake, the farm animals, and a gentle burst of confetti
## when everybody cheers. Pure decoration: nothing here blocks the way or can be clicked.

const FLAG_COLORS: Array[Color] = [
	Color(0.88, 0.22, 0.24), Color(0.98, 0.82, 0.20), Color(0.25, 0.48, 0.88), Color(0.30, 0.70, 0.36)
]
const TOWER_TOP: Vector3 = Vector3(0, 5.2, 5.4)
const POLES: Array[Vector3] = [Vector3(-8, 0, 10), Vector3(8, 0, 10)]
const POLE_HEIGHT: float = 2.8
const BALLOON_BUNCHES: Array[Vector3] = [Vector3(-9, 0, 7.5), Vector3(9, 0, 7.5)]
const CAKE_TABLE: Vector3 = Vector3(-6.5, 0, 13)
const ANIMALS: Dictionary[String, Vector3] = {
	"cow": Vector3(7, 0, 12.5),
	"sheep": Vector3(9, 0, 12),
	"pig": Vector3(6.5, 0, 14.5),
	"duck": Vector3(8.5, 0, 14)
}

var _time: float = 0.0
var _bunches: Array[Node3D] = []
## The realistic flags: one MultiMesh, and where each flag hangs.
var _flags: MultiMesh
var _hangs: Array[Transform3D] = []
var _last_knot: Vector3
var _knots: PackedVector3Array = PackedVector3Array()


func _ready() -> void:
	for pole: Vector3 in POLES:
		_put("party_pole", pole)
		_garland(TOWER_TOP, pole + Vector3(0, POLE_HEIGHT, 0))
	_garland(POLES[0] + Vector3(0, POLE_HEIGHT, 0), CAKE_TABLE + Vector3(-2, 2.4, 1.5))
	_garland(POLES[1] + Vector3(0, POLE_HEIGHT, 0), ANIMALS["sheep"] + Vector3(2, 2.4, 2))
	for spot: Vector3 in BALLOON_BUNCHES:
		_balloon_bunch(spot)
	_hang_flags()
	_put("cake_table", CAKE_TABLE)
	_put("cake", CAKE_TABLE + Vector3(0, 0.9, 0))
	for animal: String in ANIMALS:
		var model: Node3D = Models.make(animal)
		add_child(model)
		model.position = ANIMALS[animal]
		Solids.attach(model, animal)
		model.rotation.y = PI + randf_range(-0.4, 0.4)


## A gentle burst of confetti over the square (slow, soft colours, no flashing).
func cheer() -> void:
	var confetti: CPUParticles3D = CPUParticles3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.16, 0.1)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	confetti.mesh = quad
	confetti.amount = 140
	confetti.lifetime = 4.0
	confetti.one_shot = true
	confetti.explosiveness = 0.85
	confetti.direction = Vector3.UP
	confetti.spread = 50.0
	confetti.initial_velocity_min = 5.0
	confetti.initial_velocity_max = 8.0
	confetti.gravity = Vector3(0, -3.0, 0)
	confetti.damping_min = 1.5
	confetti.damping_max = 2.5
	confetti.angular_velocity_min = -180.0
	confetti.angular_velocity_max = 180.0
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	ramp.colors = PackedColorArray(FLAG_COLORS)
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	confetti.color_initial_ramp = ramp
	add_child(confetti)
	confetti.position = Vector3(0, 3.0, 10)
	confetti.emitting = true
	confetti.finished.connect(confetti.queue_free)
	Sfx.play(&"cheer")


func _process(delta: float) -> void:
	_time += delta
	for i: int in _bunches.size():
		_bunches[i].rotation.z = sin(_time * 1.2 + i) * 0.06
	for i: int in _hangs.size():
		var sway: float = 0.10 * sin(_time * 1.7 + i * 0.7) + 0.05 * sin(_time * 2.9 + i * 1.9)
		_flags.set_instance_transform(i, _hangs[i] * Transform3D(Basis(Vector3.RIGHT, sway), Vector3.ZERO))


## Little triangle flags hanging along a sagging string between two points.
func _garland(from: Vector3, to: Vector3) -> void:
	var flags: int = int(from.distance_to(to) / 0.7)
	for i: int in flags + 1:
		var k: float = float(i) / maxf(1.0, float(flags))
		var p: Vector3 = from.lerp(to, k) + Vector3(0, -sin(k * PI) * 0.8, 0)
		if i > 0:
			_knots.append_array([_last_knot, p])
		_last_knot = p
		_hangs.append(Transform3D(Basis(Vector3.UP, atan2(-(to - from).z, (to - from).x)), p))


func _put(model: String, at: Vector3) -> void:
	var thing: MeshInstance3D = MeshInstance3D.new()
	thing.mesh = RealMaterials.mesh(model)
	thing.position = at
	add_child(thing)
	if at.y == 0.0:
		Solids.attach(thing, model)


## All cloth flags in one draw, and the string they hang on in another.
func _hang_flags() -> void:
	_flags = MultiMesh.new()
	_flags.transform_format = MultiMesh.TRANSFORM_3D
	_flags.use_colors = true
	_flags.mesh = RealMaterials.mesh("flag")
	_flags.instance_count = _hangs.size()
	for i: int in _hangs.size():
		_flags.set_instance_transform(i, _hangs[i])
		_flags.set_instance_color(i, FLAG_COLORS[i % FLAG_COLORS.size()].srgb_to_linear())
	var cloth: MultiMeshInstance3D = MultiMeshInstance3D.new()
	cloth.multimesh = _flags
	add_child(cloth)
	var bit: CylinderMesh = CylinderMesh.new()
	bit.top_radius = 0.012
	bit.bottom_radius = 0.012
	bit.height = 1.0
	bit.radial_segments = 6
	bit.rings = 0
	bit.material = RealMaterials.get_material("string")
	var string: MultiMesh = MultiMesh.new()
	string.transform_format = MultiMesh.TRANSFORM_3D
	string.mesh = bit
	string.instance_count = _knots.size() / 2
	for i: int in string.instance_count:
		var along: Vector3 = _knots[i * 2 + 1] - _knots[i * 2]
		var turn: Basis = Basis(Quaternion(Vector3.UP, along.normalized()))
		string.set_instance_transform(
			i,
			Transform3D(turn * Basis.from_scale(Vector3(1, along.length(), 1)), _knots[i * 2] + along / 2.0)
		)
	var line: MultiMeshInstance3D = MultiMeshInstance3D.new()
	line.multimesh = string
	add_child(line)


func _balloon_bunch(spot: Vector3) -> void:
	var bunch: Node3D = Node3D.new()
	bunch.position = spot
	add_child(bunch)
	_bunches.append(bunch)
	# Four strings tied together near the ground, leaning apart.
	var leans: Array[Vector2] = [
		Vector2(0, 0.16), Vector2(0.24, -0.05), Vector2(-0.22, 0.02), Vector2(0.02, -0.26)
	]
	for i: int in leans.size():
		var real: MeshInstance3D = MeshInstance3D.new()
		real.mesh = RealMaterials.mesh("balloon_%s" % Props.BALLOON_COLORS.keys()[i])
		real.rotation = Vector3(leans[i].y, i * 1.1, -leans[i].x)
		real.scale = Vector3.ONE * (1.12 - 0.05 * i)
		bunch.add_child(real)
