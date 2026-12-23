class_name HillVillage
extends Town
## The Ukrainian village on its hills: VillageLand shapes the ground, this puts the houses, the
## bridges, the story and the life of the village on it. Positions are (x, z); the land gives the height.

const PROLOGUE: String = "res://content/chapters/prologue.tres"
## Only for trying the village out once the prologue is done: the game goes on in England.
const PRACTICE: String = "res://content/chapters/village_practice.tres"
const SKY: Dictionary = {"sky_top": Color(0.30, 0.55, 0.92), "sky_horizon": Color(1.0, 0.88, 0.66)}
## The hata model's walls (its roof reaches further).
const WALLS: Vector3 = Vector3(5, 3.5, 4.5)
## No way over: this high, from the ground up.
const WALL_HIGH: float = 3.0
## How far the rail ends of a bridge open out.
const WING_SPLAY: float = 0.7
## Each family's own house: model and half its length.
const KINDS: Dictionary[StringName, Array] = {
	&"green": ["hata", 2.5],
	&"west": ["hata_long", 3.2],
	&"bend": ["hata_tall", 2.5],
	&"top": ["hata_small", 2.35],
	&"pond": ["hata_small", 2.35],
	&"farm": ["hata_long", 3.2],
}
## The mill looks a little towards the village; its hub, in the model.
const MILL_YAW: float = 16.0
const MILL_HUB: Vector3 = Vector3(0, 5.75, 2.35)

var land: VillageLand
var plants: VillagePlants
var ferry: FerryTrip


func _shape_land() -> LandField:
	return land.field


func _configure() -> void:
	land = VillageLand.new()
	look = SKY
	sound_far = [&"rooster", &"rooster", &"church_bell"]
	sound_far_night = [&"owl", &"frog"]
	hero_start = land.on(-13, 5)
	car_start = land.on(-20.5, 9.0)
	car_yaw = -PI / 2.0
	door_pos = Vector3(-5, land.floors[&"door"], -32)
	door_words = [
		&"tree", &"flower", &"duck", &"dog", &"ball", &"house", &"bridge", &"car", &"river", &"road"
	]
	var duck: Vector3 = land.river.points[land.river.nearest(Vector2(-10, 16.5))]
	click_things = [
		[&"tree", land.on(-18.4, -1.6)],
		[&"tree", land.on(29.6, -16.2)],
		[&"flower", land.on(-6.2, 6.8)],
		[&"sunflower", land.on(-21, 6)],
		[&"ball", land.on(-9.0, 10.6)],
		[&"duck", duck - Vector3(0, AnimalMoves.SWIMS, 0)],
		[&"dog", land.on(0.4, 8.4)],
		[&"house", land.on(4, 4)],
	]
	toy_spots = [
		[&"puddle", land.on(-7.0, 9.0), Vector2(1.5, 1.0)],
		[&"puddle", land.on(-27.3, -3.4), Vector2(1.6, 1.1)],
		[&"puddle", land.on(-7.4, 36.2), Vector2(1.7, 1.2)],
		[&"swing", land.on(-16.4, 14.0), 180.0],
	]
	places = {
		&"postman": land.on(-17.5, 5.2),
		&"meet_postman": land.on(-16.4, 7.4),
		&"first_walk": land.on(-8.6, 4.6),
		&"landing": land.on(VillageLand.LANDING.x, VillageLand.LANDING.y),
		&"drive_west": land.on(-33.6, 1.0),
		&"drive_north": land.on(-1.0, -26.4),
		&"drive_home": land.on(-15.6, -14.0),
		&"at_door": land.on(-5, -28.2),
	}
	treasures = [[&"teddy", land.on(9.4, -0.3)], [&"kite", land.on(-38, 37)], [&"star", land.on(16.4, -31.6)]]
	learning_spots = [
		[&"bridge", land.bridges[0], 3.5, Vector3(7, 4, 6)],
		[&"bridge", land.bridges[1], 3.5, Vector3(7, 4, 6)],
		[&"river", land.on(-10.5, 13.0), 2.5, Vector3(-3, 5, -5)],
		[&"river", land.on(12, 12.2), 2.5, Vector3(3, 5, -5)],
		[&"river", land.on(-18, 30.0), 2.5, Vector3(4, 5, 5)],
		[&"road", land.on(-31.5, 12), 3.0, Vector3(6, 5, 6)],
		[&"road", land.on(8, 32.4), 3.0, Vector3(5, 5, 7)],
		[&"fence", land.on(-38.6, 6.4), 3.0, Vector3(5, 3, 5)],
		[&"fence", land.on(17, -8.6), 3.0, Vector3(5, 3, 5)],
	]


func surface(at: Vector3) -> StringName:
	var p: Vector2 = Vector2(at.x, at.z)
	if _on_bridge(p, 3.7):
		return &"wood"
	return &"dirt" if land.field.edge_of_road(p) < 0.0 else &"grass"


func _first_chapter() -> ChapterData:
	return load(PRACTICE if SaveSystem.has_encountered(PROLOGUE_DONE) else PROLOGUE)


func _build_place() -> void:
	_plan_plants()
	_build_ground()
	_build_bridges()
	_build_river()
	_build_houses()
	add_child(plants)
	plants.solids(self)
	plants.grow()


# --- The ground, the water and the edge -----------------------------------------------


## Where nothing may grow: whatever he clicks, passes or walks to, and where the ferry sails.
func _plan_plants() -> void:
	plants = VillagePlants.new()
	plants.land = land
	var dock: int = land.river.nearest(VillageLand.LANDING)
	var away: Vector3 = land.river.points[maxi(dock - FerryTrip.SAIL, 0)]
	for spot: Vector3 in places.values() + [hero_start, car_start, FerryTrip.berth(land), away]:
		plants.keep_clear.append(Vector2(spot.x, spot.z))
	for row: Array in treasures + learning_spots + click_things + toy_spots:
		plants.keep_clear.append(Vector2(row[1].x, row[1].z))
	for toy: Array in toy_spots:
		if toy[0] == &"puddle":
			plants.pools.append(Vector3(toy[1].x, toy[1].z, maxf(toy[2].x, toy[2].y)))
	plants.plan()


func _build_ground() -> void:
	_nav.add_child(land.field.body())
	add_child(land.field.mesh(LandLook.ground(land.field)))
	var far: MeshInstance3D = land.far_mesh()
	far.material_override = LandLook.fields(TownLand.REACH)
	add_child(far)
	LandBuild.rim(_nav, land, WALL_HIGH)


## An unseen wall between two spots, standing on the ground.
func wall(a: Vector2, b: Vector2, high: float, thick: float) -> void:
	LandBuild.wall(_nav, land.field, a, b, high, thick)


## A fence between two spots: it stops him, never a click.
func fence(a: Vector2, b: Vector2, high: float, thick: float) -> void:
	LandBuild.fence(_nav, land.field, a, b, high, thick)


## The road's two bridges.
func _build_bridges() -> void:
	for i: int in land.bridges.size():
		var deck: Vector3 = land.bridges[i]
		var yaw: float = land.bridge_yaws[i]
		var bridge: MeshInstance3D = MeshInstance3D.new()
		bridge.mesh = RealMaterials.mesh("road_bridge")
		bridge.position = deck
		bridge.rotation.y = yaw
		add_child(bridge)
		Blocks.hidden_solid(_nav, deck + Vector3(0, -0.2, 0), Vector3(7.2, 0.4, 5.5)).rotation.y = yaw
		for end: float in [0.0, PI]:
			_threshold(deck, yaw + end)
		for side: float in [-2.75, 2.75]:
			var rail: Vector3 = deck + Vector3(0, 0.5, side).rotated(Vector3.UP, yaw)
			Blocks.hidden_solid(_nav, rail, Vector3(7.2, 1.1, 0.2)).rotation.y = yaw
			for end: float in [-1.0, 1.0]:
				_wing_rail(deck, yaw, end, signf(side))


## The rails open out at both ends of a bridge, so a car that comes in askew slides onto the deck.
func _wing_rail(deck: Vector3, yaw: float, end: float, side: float) -> void:
	var turn: float = yaw + (0.0 if end > 0.0 else PI) - end * side * WING_SPLAY
	var corner: Vector3 = deck + Vector3(end * 3.4, 0.0, side * 2.7).rotated(Vector3.UP, yaw)
	var wing: MeshInstance3D = MeshInstance3D.new()
	wing.mesh = RealMaterials.mesh("bridge_wing")
	wing.position = corner
	wing.rotation.y = turn
	add_child(wing)
	var middle: Vector3 = corner + Vector3(1.05, 0.4, 0.0).rotated(Vector3.UP, turn)
	Blocks.hidden_solid(_nav, middle, Vector3(2.2, 1.3, 0.2)).rotation.y = turn


## A long low hump where a deck meets the road: neither way is there a lip that would stop a wheel.
func _threshold(deck: Vector3, yaw: float) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	for p: Vector2 in [Vector2(2.2, -0.02), Vector2(3.1, 0.035), Vector2(4.3, 0.035), Vector2(6.2, -0.13)]:
		for z: float in [-2.6, 2.6]:
			points.append(Vector3(p.x, p.y, z))
			# Its sides slant too: whoever comes from beside the road walks up instead of catching a foot.
			points.append(Vector3(p.x, -0.65, z * 1.5))
	var hull: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	hull.points = points
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = hull
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = Blocks.LAYER_WORLD
	body.add_child(shape)
	body.position = deck
	body.rotation.y = yaw
	_nav.add_child(body)


func _build_river() -> void:
	var water: MeshInstance3D = land.water_mesh()
	LandLook.wet(water, true)
	LandLook.foam(water, plants.breaks + _bridge_posts())
	add_child(water)
	var pond: MeshInstance3D = land.pond_mesh()
	LandLook.wet(pond, false)
	add_child(pond)
	# Nobody walks into the water, nor over it from a high bank. On the layer of the small things, so that a
	# click and a card's camera go through.
	const STRIDE: int = 2
	for i: int in range(0, land.river.size() - STRIDE, STRIDE):
		var a: Vector2 = land.river.flat(i)
		var b: Vector2 = land.river.flat(i + STRIDE)
		var middle: Vector2 = (a + b) / 2.0
		if maxf(absf(middle.x), absf(middle.y)) > 54.0 or _on_bridge(middle, 3.6):
			continue
		var level: float = land.river.points[i].y
		var wide: float = land.river.half[i] * 2.0 - 0.1
		var body: StaticBody3D = Blocks.hidden_solid(
			_nav, Vector3(middle.x, level + 0.7, middle.y), Vector3(a.distance_to(b) + 0.7, 3.8, wide)
		)
		body.collision_layer = Blocks.LAYER_SMALL
		body.rotation.y = -(b - a).angle()
		var side: Vector2 = (b - a).normalized().orthogonal() * (wide / 2.0 + 0.1)
		no_way(PackedVector2Array([a + side, b + side, b - side, a - side]), level - 1.5, 4.6)
	var shore: PackedVector2Array = PackedVector2Array()
	for k: int in 14:
		shore.append(
			(
				VillageLand.POND
				+ Vector2.from_angle(TAU * k / 14.0) * (VillageLand.POND_HALF - Vector2.ONE * 0.15)
			)
		)
	for k: int in shore.size():
		fence(shore[k], shore[(k + 1) % shore.size()], 1.4, 0.3)
	no_way(shore, land.pond_level - 1.0, 3.0)


## Bridge posts and stones in the stream (x, z, radius): only there the water breaks white.
func _bridge_posts() -> Array[Vector3]:
	var posts: Array[Vector3] = []
	for i: int in land.bridges.size():
		for x: float in [-1.5, 1.5]:
			for z: float in [-2.1, 2.1]:
				var at: Vector3 = land.bridges[i] + Vector3(x, 0, z).rotated(Vector3.UP, land.bridge_yaws[i])
				posts.append(Vector3(at.x, at.z, 0.16))
	return posts


func _on_bridge(p: Vector2, within: float) -> bool:
	for deck: Vector3 in land.bridges:
		if p.distance_to(Vector2(deck.x, deck.z)) < within:
			return true
	return false


## For tools/check_sight.gd: every way as [name, its points, whether the car drives there].
func ways_to_check() -> Array[Array]:
	var out: Array[Array] = []
	for i: int in land.ways.size():
		out.append(["loop" if i == 0 else "way%d" % i, land.ways[i].points, land.ways[i].half[0] > 1.0])
	return out


## Whether he can stand at this spot.
func may_stand(at: Vector3) -> bool:
	var p: Vector2 = Vector2(at.x, at.z)
	return land.inside(p) and land.field.from_water(p) > 0.3 and not plants.in_field(p, 0.4)


## Cuts a piece out of the walkable ground.
func no_way(outline: PackedVector2Array, low: float, high: float) -> void:
	LandBuild.no_way(_nav, outline, low, high)


# --- Houses ----------------------------------------------------------------------------


func _build_houses() -> void:
	for key: StringName in VillageLand.HOUSES:
		if key != &"door":
			_build_hata(key)
	Blocks.hidden_solid(_nav, door_pos + Vector3(0, 2.25, -3.5), Vector3(7, 4.5, 7))
	var door_house: MeshInstance3D = MeshInstance3D.new()
	door_house.mesh = RealMaterials.mesh("hata", ["Door"])
	door_house.position = door_pos + Vector3(0, 0, -3.5)
	door_house.rotation_degrees.y = 180.0
	door_house.scale = Vector3(1.4, 1.3, 1.58)
	add_child(door_house)
	SeeThrough.watch(door_house, [_footing(door_house.position, 0.0, Vector2(7.3, 7.3))])
	_build_windmill()


func _build_hata(key: StringName) -> void:
	var row: Array = VillageLand.HOUSES[key]
	var at: Vector2 = row[0]
	var yaw: float = row[1]
	var kind: Array = KINDS[key]
	var walls: Vector3 = Vector3(float(kind[1]) * 2.0, WALLS.y, WALLS.z)
	var spot: Vector3 = Vector3(at.x, land.floors[key], at.y)
	Blocks.hidden_solid(_nav, spot + Vector3(0, walls.y / 2.0, 0), walls).rotation_degrees.y = yaw
	var hata: MeshInstance3D = MeshInstance3D.new()
	hata.mesh = RealMaterials.mesh(kind[0])
	hata.position = spot
	hata.rotation_degrees.y = 180.0 + yaw
	add_child(hata)
	SeeThrough.watch(hata, [_footing(spot, yaw, Vector2(walls.x + 0.3, walls.z + 0.3))])


## A stone footing down into the terrace: a house on a slope never floats.
func _footing(at: Vector3, yaw: float, size: Vector2) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(size.x, 1.3, size.y)
	box.material = RealMaterials.get_material("stone")
	var inst: MeshInstance3D = MeshInstance3D.new()
	inst.mesh = box
	inst.position = at + Vector3(0, -0.53, 0)
	inst.rotation_degrees.y = yaw
	add_child(inst)
	return inst


## The landmark: seen from most of the village, its sails turning slowly.
func _build_windmill() -> void:
	var at: Vector3 = land.on(VillageLand.WINDMILL.x, VillageLand.WINDMILL.y)
	Blocks.hidden_solid(_nav, at + Vector3(0, 3.0, 0), Vector3(4.0, 6.0, 4.0)).rotation_degrees.y = MILL_YAW
	var mill: MeshInstance3D = MeshInstance3D.new()
	mill.mesh = RealMaterials.mesh("windmill")
	mill.position = at
	mill.rotation_degrees.y = MILL_YAW
	add_child(mill)
	SeeThrough.watch(mill)
	var sails: MeshInstance3D = MeshInstance3D.new()
	sails.mesh = RealMaterials.mesh("windmill_sails")
	sails.position = MILL_HUB
	sails.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mill.add_child(sails)
	SeeThrough.watch(sails)
	sails.create_tween().set_loops().tween_property(sails, "rotation:z", -TAU, 26.0).as_relative()


## Something solid standing at (x, z).
func block(at: Vector2, size: Vector2, high: float, yaw: float = 0.0) -> void:
	var body: StaticBody3D = Blocks.hidden_solid(
		_nav, land.on(at.x, at.y, high / 2.0 - 0.1), Vector3(size.x, high + 0.2, size.y)
	)
	body.rotation_degrees.y = yaw


# --- Story and life ----------------------------------------------------------------------


func _build_story_cast() -> void:
	add_friend("postman", places[&"postman"], 0.0)
	ferry = FerryTrip.new()
	add_child(ferry)
	ferry.setup(self)


func play_ferry() -> void:
	ferry.play()


func _populate(life: TownLife) -> void:
	life.add_vehicle("tractor", &"tractor", land.loop.stops(2), 2.5, 60)
	life.add_wanderer("hen", &"hen", land.on(-38.4, 7.0), 2.0)
	life.add_wanderer("pig", &"pig", land.on(11, 25), 2.5)
	life.add_wanderer("sheep", &"sheep", land.on(24, 25), 3.5)
	life.add_wanderer("grandma", &"grandma", land.on(-20, 1), 3.5)
	life.add_wanderer("girl", &"girl", land.on(18, 6.5), 3.0)
	var lights: Array[Vector3] = [door_pos + Vector3(0, 2, 2)]
	for key: StringName in VillageLand.HOUSES:
		if key == &"door":
			continue
		var row: Array = VillageLand.HOUSES[key]
		var front: Vector2 = (row[0] as Vector2) + Vector2(0, 3).rotated(-deg_to_rad(row[1]))
		lights.append(Vector3(front.x, land.floors[key] + 2.0, front.y))
	life.add_day_night(lights)
	life.add_dress_up(Vector3(-27.5, 0, 4.4), Vector3(11.5, 0, 3.6))
	life.add_butterflies(
		[land.on(-24, 1), land.on(-9, 7), land.on(0, 27), land.on(-12, -6), land.on(24, -15)]
	)
