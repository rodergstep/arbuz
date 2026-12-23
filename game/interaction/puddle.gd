class_name Puddle
extends Clickable
## A puddle to splash in: it answers every step with a ring and a few drops, and a jump (or his car) with a
## big splash. Toys sends him there and says the word.

const LIFT: float = 0.025
const RINGS: int = 6
## Seconds until a ring is gone (puddle.gdshader).
const RING_LONG: float = 2.2
const DROPS_SMALL: int = 9
## How fast the drops of a big splash fly (metres a second).
const FAST_BIG: float = 5.0
const DROPS_BIG: int = 110
## Half the size of the one on a learning card.
const IN_CARD: Vector2 = Vector2(1.5, 1.1)

## Half its length and width (metres).
var half: Vector2 = Vector2(1.4, 1.0)

var _water: ShaderMaterial
var _rings: PackedVector4Array = PackedVector4Array()
var _next: int = 0
var _now: float = 0.0
var _busy: float = 0.0
var _small: CPUParticles3D
var _big: CPUParticles3D


## Lays it on the ground at `at`.
func lay(at: Vector3, size: Vector2) -> void:
	half = size
	var word: WordEntry = WordDB.get_word(&"puddle")
	var art: Node3D = Node3D.new()
	var pool: MeshInstance3D = make_water(
		size, func(p: Vector2) -> float: return Land.height(p + Vector2(at.x, at.z)) - at.y
	)
	_water = pool.material_override
	_water.set_shader_parameter(&"seed", fposmod(at.x * 3.7 + at.z, 50.0))
	art.add_child(pool)
	setup(word.id, word.uk, word.en, art, Vector3(size.x * 2.0, 1.0, size.y * 2.0))
	_rings.resize(RINGS)
	_small = make_drops(DROPS_SMALL, 1.5)
	_big = make_drops(DROPS_BIG, FAST_BIG)
	add_child(_small)
	add_child(_big)


## The water as an oval that follows the ground; `rise` gives the ground's height at (x, z) from its middle.
static func make_water(size: Vector2, rise: Callable) -> MeshInstance3D:
	const AROUND: int = 28
	const ACROSS: int = 6
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in ACROSS + 1:
		for k: int in AROUND + 1:
			var unit: Vector2 = Vector2.from_angle(TAU * k / AROUND) * float(ring) / ACROSS
			var p: Vector2 = unit * size
			st.set_uv(unit)
			st.set_uv2(p)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, float(rise.call(p)) + LIFT, p.y))
	var row: int = AROUND + 1
	for ring: int in ACROSS:
		for k: int in AROUND:
			var a: int = ring * row + k
			for i: int in [a, a + row, a + 1, a + 1, a + row, a + row + 1]:
				st.add_index(i)
	var pool: MeshInstance3D = MeshInstance3D.new()
	pool.mesh = st.commit()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/puddle.gdshader")
	pool.material_override = mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return pool


## Drops that fly up once and fall back.
static func make_drops(amount: int, fast: float) -> CPUParticles3D:
	var drops: CPUParticles3D = CPUParticles3D.new()
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.034
	drop.height = 0.10
	drop.radial_segments = 6
	drop.rings = 3
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.80, 0.88, 0.93, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	drop.material = mat
	drops.mesh = drop
	drops.amount = amount
	drops.lifetime = 0.9
	drops.one_shot = true
	drops.explosiveness = 0.95
	drops.emitting = false
	drops.local_coords = false
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.22
	drops.direction = Vector3.UP
	drops.spread = 42.0
	drops.gravity = Vector3(0, -9.8, 0)
	drops.initial_velocity_min = fast * 0.45
	drops.initial_velocity_max = fast
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.3
	drops.particle_flag_align_y = true
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return drops


## True when somebody at `spot` stands in the water.
func holds(spot: Vector3, wider: float = 0.0) -> bool:
	var off: Vector2 = Vector2(spot.x - global_position.x, spot.z - global_position.z)
	return (off / (half * 0.82 + Vector2.ONE * wider)).length() < 1.0


## Water flies up at `spot`: a few drops round a foot, or a big splash.
func splash(spot: Vector3, big: bool) -> void:
	var drops: CPUParticles3D = _big if big else _small
	drops.global_position = Vector3(spot.x, global_position.y + LIFT, spot.z)
	drops.restart()
	Sfx.play_at(&"splash" if big else &"plip", spot)
	_rings[_next] = Vector4(
		spot.x - global_position.x, spot.z - global_position.z, _now, 1.0 if big else 0.35
	)
	_next = (_next + 1) % RINGS
	_busy = RING_LONG
	_water.set_shader_parameter(&"rings", _rings)


func _process(delta: float) -> void:
	super._process(delta)
	if _busy > 0.0:
		_busy -= delta
		_now += delta
		_water.set_shader_parameter(&"now", _now)
