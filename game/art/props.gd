class_name Props
extends RefCounted
## Every small thing in the game by name (an apple, a ball, a dog, a red balloon, the number
## three, a bridge…), for the world, the chapters' finds and the learning cards' little scenes.
## A model wins (Models); the others are put together here from their parts, a few from plain shapes. Each
## of those stands on y = 0, facing +z.

## Word ids whose model file has another name.
const ALIASES: Dictionary[String, String] = {
	"car": "car_own",
	"house": "english_house",
	"shop": "toy_shop",
	"toymaker": "toy_maker",
	"clockmaker": "clock_maker",
	"clock_tower": "clock_tower",
}
## A balloon in a colour word's colour, always with its own pattern too, so colour is never
## the only cue: red has dots, blue has stripes, yellow has plus signs, green has upright rings.
const BALLOON_COLORS: Dictionary[StringName, Color] = {
	&"red": Color(0.88, 0.22, 0.24),
	&"blue": Color(0.25, 0.48, 0.88),
	&"yellow": Color(0.98, 0.82, 0.20),
	&"green": Color(0.30, 0.70, 0.36),
}
const NUMBERS: Dictionary[StringName, int] = {&"one": 1, &"two": 2, &"three": 3, &"four": 4, &"five": 5}
const WHITE: Color = Color(0.98, 0.98, 0.96)
const INK: Color = Color(0.16, 0.14, 0.14)


## True when the thing comes from a model file (those face -z; built shapes face +z).
static func is_model(thing: StringName) -> bool:
	return Models.has(ALIASES.get(String(thing), String(thing)))


static func make(thing: StringName) -> Node3D:
	if is_model(thing):
		return Models.make(ALIASES.get(String(thing), String(thing)))
	var root: Node3D = Node3D.new()
	root.name = String(thing)
	if BALLOON_COLORS.has(thing):
		thing = StringName("balloon_%s" % thing)
	elif thing == &"balloon":
		thing = &"balloon_red"
	if RealMaterials.PROPS.has(String(thing)):
		_real(root, String(thing))
		return root
	match thing:
		&"cloud":
			_cloud(root)
		&"moon":
			_moon(root)
		&"puddle":
			root.add_child(Puddle.make_water(Puddle.IN_CARD, func(_p: Vector2) -> float: return 0.0))
		&"table":
			_table(root)
		_:
			if NUMBERS.has(thing):
				_number(root, thing)
			else:
				_sphere(root, 0.3, Color(0.9, 0.8, 0.4), Vector3(0, 0.3, 0))
	return root


## Those that move have their moving part apart ("Leaf", "Hand", "Hang", wings).
static func _real(root: Node3D, thing: String) -> void:
	match thing:
		"bird_flying":
			_part(root, thing)
			for side: float in [-1.0, 1.0]:
				_wing(root, "bird_wing", side, Vector3(side * 0.085, 0.265, 0.045))
		"butterfly":
			# Its open wings are turned to the viewer.
			var tilt: Node3D = Node3D.new()
			tilt.position.y = 0.6
			tilt.rotation.x = 1.0
			tilt.scale = Vector3.ONE * 1.35
			root.add_child(tilt)
			_part(tilt, "butterfly_body").rotation.y = PI
			for side: float in [-1.0, 1.0]:
				var wing: MeshInstance3D = _wing(tilt, "butterfly_wing", side, Vector3.ZERO)
				var scales: StandardMaterial3D = RealMaterials.get_material("wing").duplicate()
				scales.albedo_color = Color(0.95, 0.36, 0.04)
				wing.material_override = scales
		"door":
			_part(root, thing)
			var leaf: MeshInstance3D = _part(root, "door_leaf")
			leaf.name = "Leaf"
			leaf.position.x = -0.6
		"clock":
			_part(root, thing)
			var hand: MeshInstance3D = _part(root, "clock_hand")
			hand.name = "Hand"
			hand.position = Vector3(0, 0.98, 0.094)
		"swing":
			# What hangs turns round the beam ("Hang").
			_part(root, thing)
			var hang: MeshInstance3D = _part(root, "swing_seat")
			hang.name = "Hang"
			hang.position.y = Swing.HIGH
		"push_duck":
			# Its left side is the mirrored right one; PushDuck.pose turns the wheels and lifts the wings.
			_part(root, thing)
			for side: float in [1.0, -1.0]:
				var half: Node3D = Node3D.new()
				half.scale.x = side
				root.add_child(half)
				var wing: MeshInstance3D = _part(half, "push_duck_wing")
				wing.name = "Flap"
				wing.position = PushDuck.HINGE * PushDuck.SIZE
				for back: bool in [true, false]:
					var wheel: MeshInstance3D = _part(half, "push_duck_wheel" if back else "push_duck_front")
					wheel.name = "WheelBack" if back else "WheelFront"
					var turn: Vector3 = Vector3(1, 1, -1 if back else 1)
					wheel.position = PushDuck.AXLE * turn * PushDuck.SIZE
			PushDuck.pose(root, 0.0)
		"bus":
			# The town's own red bus, at the size of the scenes.
			var bus: MeshInstance3D = _part(root, thing)
			bus.scale = Vector3.ONE * 0.46
			bus.rotation.y = PI
		_:
			_part(root, thing)


static func _part(root: Node3D, model: String) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = RealMaterials.mesh(model)
	root.add_child(part)
	return part


static func _wing(root: Node3D, model: String, side: float, at: Vector3) -> MeshInstance3D:
	var hinge: Node3D = Node3D.new()
	hinge.name = "WingL" if side < 0.0 else "WingR"
	hinge.position = at
	root.add_child(hinge)
	var wing: MeshInstance3D = _part(hinge, model)
	wing.scale.x = side
	return wing


# --- small helpers ---------------------------------------------------------------------


static func _sphere(root: Node3D, r: float, color: Color, pos: Vector3, h: float = -1.0) -> MeshInstance3D:
	var m: SphereMesh = SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 if h < 0.0 else h
	var inst: MeshInstance3D = Blocks.mesh(m, color, pos)
	root.add_child(inst)
	return inst


static func _box(root: Node3D, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var inst: MeshInstance3D = Blocks.box_mesh(size, color, pos)
	root.add_child(inst)
	return inst


static func _cyl(
	root: Node3D, r_top: float, r_bottom: float, h: float, color: Color, pos: Vector3
) -> MeshInstance3D:
	var m: CylinderMesh = CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	var inst: MeshInstance3D = Blocks.mesh(m, color, pos)
	root.add_child(inst)
	return inst


# --- food --------------------------------------------------------------------------------


static func _table(root: Node3D) -> void:
	_cyl(root, 1.0, 1.0, 0.1, Color(0.98, 0.97, 0.94), Vector3(0, 0.85, 0))
	_box(root, Vector3(0.16, 0.8, 0.16), Color(0.62, 0.44, 0.30), Vector3(0, 0.4, 0))
	_cyl(root, 0.4, 0.4, 0.05, Color(0.62, 0.44, 0.30), Vector3(0, 0.03, 0))


# --- toys and things -------------------------------------------------------------------


## The bridge deck's height at x (an arch from x = -3 to 3).
static func bridge_height(x: float) -> float:
	return 0.1 + 0.7 * maxf(0.0, cos(clampf(x / 3.0, -1.0, 1.0) * PI / 2.0))


static func _cloud(root: Node3D) -> void:
	for p: Vector3 in [Vector3(-0.5, 0, 0), Vector3(0, 0.2, 0), Vector3(0.5, 0, 0), Vector3(0.1, -0.1, 0.2)]:
		_sphere(root, 0.45, WHITE, p)


static func _moon(root: Node3D) -> void:
	# A full moon that glows by itself, with its grey seas.
	var disc: SphereMesh = SphereMesh.new()
	disc.radius = 0.5
	disc.height = 1.0
	root.add_child(_glowing(disc, Color(1.0, 0.95, 0.80), Vector3.ZERO))
	for sea: Vector3 in [Vector3(-0.16, 0.14, 0.13), Vector3(0.14, -0.1, 0.1), Vector3(0.17, 0.2, 0.07)]:
		var spot: SphereMesh = SphereMesh.new()
		spot.radius = sea.z
		spot.height = sea.z * 2.0
		var at: Vector3 = Vector3(sea.x, sea.y, 0.5) * 0.9
		var inst: MeshInstance3D = _glowing(spot, Color(0.86, 0.80, 0.66), at)
		inst.scale.z = 0.3
		root.add_child(inst)


## A big number tile from the clock: the digit, and the same number of dots under it, so he
## sees how many as well as the symbol.
static func _number(root: Node3D, id: StringName) -> void:
	var n: int = NUMBERS[id]
	_box(root, Vector3(1.0, 1.2, 0.15), Color(0.98, 0.95, 0.86), Vector3(0, 1.0, 0))
	for side: float in [1.0, -1.0]:
		var digit: Label3D = Label3D.new()
		digit.text = str(n)
		digit.font_size = 220
		digit.modulate = Color(0.23, 0.23, 0.22)
		digit.outline_size = 0
		digit.position = Vector3(0, 1.15, 0.08 * side)
		digit.rotation.y = 0.0 if side > 0.0 else PI
		root.add_child(digit)
		for i: int in n:
			var x: float = (i - (n - 1) / 2.0) * 0.17
			_sphere(root, 0.06, Color(0.88, 0.40, 0.25), Vector3(x, 0.58, 0.09 * side))


# --- animals (until their Blender models exist) -----------------------------------------


static func _glowing(shape: PrimitiveMesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var inst: MeshInstance3D = Blocks.flat_mesh(shape, colour, at)
	(shape.material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return inst
