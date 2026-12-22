class_name RealRiver
extends RefCounted
## The village river in the realistic look: a bed cut into the ground (RealVillage.ground_mesh), clear
## moving water, reeds and stones along the banks, and two log bridges that carry the road.

const WATER: Shader = preload("res://game/art/river.gdshader")
const MIDDLE: float = 12.0
## Half the water's width, and how far down the bed and the water lie.
const HALF: float = 2.35
const DEPTH: float = 1.0
const LEVEL: float = -0.40
const BED: Vector3 = Vector3(MIDDLE, HALF, DEPTH)
## Where the road crosses (z).
const BRIDGES: Array[float] = [-22.0, 22.0]
## Nobody walks into the water: half the width of the solid block (low, so that a card's camera sees
## the duck over it), and how close it comes to a bridge.
const BLOCK: float = 2.7
const GAP: float = 2.85
## Tygrytsa stays this far from the middle, except on a bridge.
const BANK: float = 3.0
const ENDS: float = 37.0
## How deep a swimming duck sits, so that its feet are under the water.
const DUCK_DOWN: float = 0.15
## The river ferry is the harbour's one, built smaller; its deck is level with the bank.
const FERRY_SIZE: float = 0.80
const FERRY_DOWN: float = -0.34
## The card's river (CardSet): narrower, under the arched bridge.
const CARD_BED: Vector3 = Vector3(0.0, 1.55, 0.85)
const CARD_LEVEL: float = -0.34


## Metres outside the water's edge (negative in the river): the same sum as in ground.gdshader.
static func edge(p: Vector2) -> float:
	var wander: float = 0.16 * sin(p.y * 0.55) + 0.09 * sin(p.y * 1.3 + 2.0)
	return absf(p.x - MIDDLE + wander) - HALF


## No grass and no bushes here: in the water, at its edge and on the bridges.
static func takes(p: Vector2) -> bool:
	var on_bridge: bool = absf(p.x - MIDDLE) < 3.7 and absf(absf(p.y) - BRIDGES[1]) < 2.95
	return on_bridge or edge(p) < 0.42


static func water(size: Vector2, at: Vector3, bed: Vector3) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter(&"dice", RealVillage.dice_image())
	mat.set_shader_parameter(&"river_x", bed.x)
	plane.material = mat
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = plane
	inst.position = at
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return inst


static func build(town: Node3D, nav: Node3D) -> void:
	var stops: Array[float] = [
		-ENDS, BRIDGES[0] - GAP, BRIDGES[0] + GAP, BRIDGES[1] - GAP, BRIDGES[1] + GAP, ENDS
	]
	for i: int in range(0, stops.size(), 2):
		var length: float = stops[i + 1] - stops[i]
		Blocks.hidden_solid(
			nav, Vector3(MIDDLE, 0.1, (stops[i] + stops[i + 1]) / 2.0), Vector3(BLOCK * 2.0, 0.4, length)
		)
	town.add_child(water(Vector2(26, 220), Vector3(MIDDLE, LEVEL, 0), BED))
	for z: float in BRIDGES:
		var bridge: MeshInstance3D = MeshInstance3D.new()
		bridge.mesh = RealMaterials.mesh("road_bridge")
		bridge.position = Vector3(MIDDLE, 0, z)
		town.add_child(bridge)
	_dress_banks(town)
	town.ready.connect(func() -> void: (town.get("companion") as Companion).way = way, CONNECT_ONE_SHOT)


## Tygrytsa's next step from `from` towards `to`, beside `beside`: never into the water, and to the other
## bank over the nearer bridge.
static func way(from: Vector3, to: Vector3, beside: Vector3) -> Vector3:
	var over: float = BRIDGES[1] if beside.z > 0.0 else BRIDGES[0]
	if absf(to.x - MIDDLE) < BANK:
		if absf(beside.z - over) < 2.6:
			to.z = clampf(to.z, over - 2.0, over + 2.0)
		else:
			to.x = MIDDLE + BANK * (1.0 if beside.x > MIDDLE else -1.0)
	var gate: float = BRIDGES[1] if from.z > 0.0 else BRIDGES[0]
	var here: float = 1.0 if from.x > MIDDLE else -1.0
	var there: float = 1.0 if to.x > MIDDLE else -1.0
	var on_deck: bool = absf(to.x - MIDDLE) < BANK - 0.01
	if absf(from.z - gate) < 2.3:
		# On the bridge: right across first, then on.
		if on_deck or (here == there and absf(from.x - MIDDLE) > BANK):
			return to
		return Vector3(MIDDLE + there * (BANK + 0.9), 0, clampf(to.z, gate - 2.0, gate + 2.0))
	return Vector3(MIDDLE + here * (BANK + 0.9), 0, gate + 1.0) if on_deck or here != there else to


## Reeds in loose stands and stones at the water's edge, clear of the bridges and the ferry's landing.
static func _dress_banks(town: Node3D) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 17
	var reeds: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var z: float = -44.0
	while z < 44.0:
		z += rng.randf_range(0.28, 0.75)
		if absf(absf(z) - BRIDGES[1]) < 3.6:
			continue
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var stand: float = sin(z * 0.62 + side * 1.9) + 0.5 * sin(z * 1.7)
		var shore: float = MIDDLE - (0.16 * sin(z * 0.55) + 0.09 * sin(z * 1.3 + 2.0)) + side * HALF
		var landing: bool = z > 8.5 and z < 19.5
		if stand > 0.35 and not landing:
			var at: Vector3 = Vector3(shore + side * rng.randf_range(-0.30, 0.12), -0.30, z)
			reeds.append(Scenery.at(at, rng.randf() * 360.0, rng.randf_range(0.7, 1.05)))
		elif rng.randf() < 0.45:
			var at: Vector3 = Vector3(shore + side * rng.randf_range(-0.22, 0.20), 0, z)
			at.y = -0.30 + 0.45 * maxf(0.0, (at.x - shore) * side)
			stones.append(Scenery.at(at, rng.randf() * 360.0, rng.randf_range(0.6, 1.25)))
	town.add_child(Scenery.scatter("reeds", reeds))
	town.add_child(Scenery.scatter("bank_stones", stones))


## The ferry model as it lies in this river.
static func ferry() -> MeshInstance3D:
	return Blocks.prop("ferry", Vector3(0, FERRY_DOWN, 0), 0.0, Vector3.ONE * FERRY_SIZE)


## Where his car stands on it, from the ferry's own middle.
static func ferry_deck() -> Vector3:
	return Vector3(0, FERRY_DOWN + 0.6 * FERRY_SIZE, 0.35)
