class_name Solids
extends RefCounted
## The solid shape of every model, in one table: what he bumps into has the size of what he sees. A thing
## that is drawn many times (Scenery.scatter) or stands alone (attach) gets its collision from here.
## Soft plants (grass, flowers, wheat, sunflowers) are left out on purpose: they bend, he walks through.

## Parts of a shape: ["post", radius, height, x, z] or ["box", width, height, depth, x, z]; x and z are
## where the part stands in the model and may be left out.
const SHAPES: Dictionary[String, Array] = {
	"bush": [["post", 0.85, 1.3]],
	"hedge": [["post", 0.85, 1.3]],
	"box_hedge": [["box", 2.3, 1.3, 1.1]],
	"tree": [["post", 0.3, 3.0]],
	"oak": [["post", 0.32, 3.0]],
	"cherry_tree": [["post", 0.28, 3.0]],
	"willow": [["post", 0.32, 3.0]],
	"poplar": [["post", 0.45, 4.0]],
	"tree_a": [["post", 0.3, 3.0]],
	"tree_b": [["post", 0.3, 3.0]],
	"tree_tall": [["post", 0.32, 3.0]],
	"tree_old": [["post", 0.45, 3.0]],
	"boulders": [["box", 1.1, 0.8, 0.9]],
	"boulders_b": [["box", 1.1, 0.8, 0.9]],
	"outcrop": [["box", 2.0, 1.1, 1.3]],
	"outcrop_b": [["box", 2.0, 1.1, 1.3]],
	"outcrop_c": [["box", 2.0, 1.1, 1.3]],
	"woodpile": [["box", 2.6, 1.4, 0.7]],
	"gorse": [["post", 0.6, 1.0]],
	"garden_wall": [["box", 2.05, 0.95, 0.45]],
	"veg_bed": [["box", 2.05, 0.5, 1.05]],
	"bollard": [["post", 0.22, 0.6]],
	"stork_nest": [["post", 0.16, 5.0]],
	"haystack": [["post", 1.2, 2.4]],
	"well": [["box", 1.75, 1.2, 1.6]],
	"zhuravel": [["post", 0.78, 1.0], ["post", 0.14, 3.0, 2.08, 0.0]],
	# The big flowers that stand alone to be clicked; in a field they are "sunflower", in a bed soft.
	"flower": [["post", 0.16, 0.9]],
	"lone_sunflower": [["post", 0.14, 1.6]],
	"pumpkin": [["post", 0.32, 0.45]],
	"fence": [["box", 2.05, 1.1, 0.16]],
	"pot_fence": [["box", 2.08, 1.2, 0.22]],
	"iron_fence": [["box", 2.0, 1.1, 0.12]],
	# Two posts, and the leaf that stands open into the yard, as a row of posts.
	"gate":
	[
		["box", 0.28, 1.6, 0.28, -1.06, 0.0],
		["box", 0.28, 1.6, 0.28, 1.06, 0.0],
		["post", 0.12, 1.3, -0.88, -0.3],
		["post", 0.12, 1.3, -0.74, -0.6],
		["post", 0.12, 1.3, -0.6, -0.9],
		["post", 0.12, 1.3, -0.46, -1.2],
		["post", 0.12, 1.3, -0.31, -1.5],
		["post", 0.12, 1.3, -0.21, -1.7],
	],
	"tractor": [["box", 2.0, 2.0, 3.0]],
	"double_decker": [["box", 2.45, 3.9, 7.9]],
	"taxi": [["box", 1.95, 1.6, 4.1]],
	"bench": [["box", 1.8, 0.95, 0.65]],
	"cafe_table": [["box", 1.9, 1.0, 0.8]],
	# Four legs, and the seat that hangs between them.
	"swing":
	[
		["post", 0.12, 2.4, -1.24, -0.62],
		["post", 0.12, 2.4, -1.24, 0.62],
		["post", 0.12, 2.4, 1.24, -0.62],
		["post", 0.12, 2.4, 1.24, 0.62],
		["box", 0.9, 0.7, 0.34],
	],
	"push_duck": [["box", 0.8, 0.85, 1.1]],
	"cake_table": [["post", 1.1, 0.9]],
	"planter": [["box", 2.0, 0.8, 0.6]],
	"party_pole": [["post", 0.17, 2.9]],
	"phone_box": [["box", 0.98, 2.6, 0.98]],
	"post_box": [["post", 0.29, 1.5]],
	"lamp": [["post", 0.17, 3.2]],
	"wooden_bucket": [["post", 0.18, 0.5]],
	"wicker_basket": [["post", 0.26, 0.4]],
	"paint_pot_red": [["post", 0.44, 1.0]],
	"paint_pot_blue": [["post", 0.44, 1.0]],
	"paint_pot_yellow": [["post", 0.44, 1.0]],
	"paint_pot_green": [["post", 0.44, 1.0]],
	"cap": [["post", 0.28, 1.6]],
	"sun_hat": [["post", 0.28, 1.6]],
	"crown": [["post", 0.36, 1.6]],
	"bulb_horn": [["post", 0.32, 1.2]],
	"bell": [["post", 0.3, 1.2]],
	"apple": [["post", 0.32, 0.7]],
	"egg": [["post", 0.24, 0.6]],
	"milk": [["post", 0.28, 0.7]],
	"flour": [["post", 0.38, 0.9]],
	"teddy": [["post", 0.32, 0.9]],
	"kite": [["post", 0.3, 1.2]],
	"star": [["post", 0.32, 0.8]],
	"umbrella": [["post", 0.2, 1.5]],
	"teapot": [["post", 0.34, 0.6]],
	"cow": [["box", 0.7, 1.5, 2.4]],
	"sheep": [["box", 0.7, 1.1, 1.6]],
	"pig": [["box", 0.56, 0.8, 1.5]],
	"dog": [["box", 0.42, 0.75, 1.2]],
	"cat": [["box", 0.4, 0.7, 0.9]],
	"hen": [["post", 0.22, 0.6]],
	"duck": [["post", 0.24, 0.55]],
	"person": [["post", 0.32, 1.6]],
}
## Models of people share one shape.
const PEOPLE: Array[String] = ["man", "woman", "girl", "grandma", "farmer", "baker", "postman"]
## A wheel this little above the ground stands on it (metres).
const ON_GROUND: float = 0.1


static func has(model: String) -> bool:
	return SHAPES.has(model) or PEOPLE.has(model)


## Makes `thing` solid with the shape of `model`; the body goes where the thing goes. `moving`: it walks
## or drives, so paths are not planned round it and walkers step aside instead. Null: nothing to bump into.
static func attach(thing: Node3D, model: String, moving: bool = false) -> StaticBody3D:
	if not has(model):
		return null
	var body: StaticBody3D = AnimatableBody3D.new() if moving else StaticBody3D.new()
	if moving:
		(body as AnimatableBody3D).sync_to_physics = false
	body.collision_layer = Blocks.LAYER_FRIEND if moving else Blocks.LAYER_SMALL
	body.collision_mask = 0
	_add_shapes(body, model, Transform3D.IDENTITY)
	thing.add_child(body)
	return body


## One body for many copies of a model.
static func fill(parent: Node3D, model: String, spots: Array[Transform3D]) -> void:
	if spots.is_empty() or not has(model):
		return
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = Blocks.LAYER_SMALL
	body.collision_mask = 0
	for spot: Transform3D in spots:
		_add_shapes(body, model, spot)
	parent.add_child(body)


## A whole field is one solid box.
static func block(parent: Node3D, area: Rect2, high: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = Blocks.LAYER_SMALL
	body.collision_mask = 0
	var node: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(area.size.x, high, area.size.y)
	node.shape = box
	var middle: Vector2 = area.get_center()
	node.position = Land.place(Vector3(middle.x, high / 2.0, middle.y))
	body.add_child(node)
	parent.add_child(body)


static func _add_shapes(body: StaticBody3D, model: String, spot: Transform3D) -> void:
	# Physics shapes don't like a scaled node: the size goes into the shape, the turn into the node.
	var size: Vector3 = spot.basis.get_scale()
	for part: Array in SHAPES["person" if PEOPLE.has(model) else model]:
		var at: int = 4 if part[0] == "box" else 3
		var place: Vector3 = Vector3(part[at], 0, part[at + 1]) if part.size() > at else Vector3.ZERO
		var node: CollisionShape3D = CollisionShape3D.new()
		var tall: float = float(part[2]) * size.y
		if part[0] == "box":
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(float(part[1]) * size.x, tall, float(part[3]) * size.z)
			node.shape = box
		else:
			var post: CylinderShape3D = CylinderShape3D.new()
			post.radius = float(part[1]) * maxf(size.x, size.z)
			post.height = tall
			node.shape = post
		node.transform = Transform3D(spot.basis.orthonormalized(), spot * place + Vector3(0, tall / 2.0, 0))
		body.add_child(node)


## How much of the way from `from` along `motion` a ball of this radius can go (0 to 1).
static func free_way(
	world: World3D, from: Vector3, motion: Vector3, radius: float, mask: int, skip: Array[RID] = []
) -> float:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = from
	query.motion = motion
	query.collision_mask = mask
	query.exclude = skip
	return world.direct_space_state.cast_motion(query)[0]


## Where feet stand at `spot`: on the ground, or on the bridge deck when the spot is well above the ground.
static func feet(spot: Vector3) -> Vector3:
	var ground: Vector3 = Land.place(Vector3(spot.x, 0.0, spot.z))
	return spot if spot.y > ground.y + 0.5 else ground


## How high the ground is under a wheel at `spot`; over a river that is the deck of the bridge, not the bed.
static func under(world: World3D, spot: Vector3) -> float:
	var ground: float = Land.height(Vector2(spot.x, spot.z))
	if spot.y - ground < ON_GROUND:
		return ground
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		spot + Vector3(0, 0.6, 0), Vector3(spot.x, ground, spot.z), Blocks.LAYER_WORLD
	)
	var hit: Dictionary = world.direct_space_state.intersect_ray(ray)
	return ground if hit.is_empty() else (hit["position"] as Vector3).y


## True when somebody of this radius can stand at `spot` (on the ground there).
static func is_free(world: World3D, spot: Vector3, radius: float, skip: Array[RID] = []) -> bool:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	# Clear of the ground itself, also where it slopes.
	query.transform.origin = feet(spot) + Vector3(0, radius + 0.35, 0)
	query.collision_mask = Blocks.SOLID
	query.exclude = skip
	return world.direct_space_state.intersect_shape(query, 1).is_empty()


## Pushes whatever rolls (the ball) out of the way of `mover`, after its move_and_slide().
static func kick(mover: CharacterBody3D, speed: float) -> void:
	for i: int in mover.get_slide_collision_count():
		var hit: KinematicCollision3D = mover.get_slide_collision(i)
		var ball: RollingBall = hit.get_collider() as RollingBall
		if ball != null:
			ball.kick(-hit.get_normal(), speed)
