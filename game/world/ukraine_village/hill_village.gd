class_name HillVillage
extends GreyboxVillage
## The Ukrainian village on its hills (new look): VillageLand shapes the ground, this puts the houses, the
## bridges, the story and the life of the village on it. Positions are (x, z); the land gives the height.

const LOOK: Dictionary = {"realistic": true}
## The hata model's walls (its roof reaches further).
const WALLS: Vector3 = Vector3(5, 3.5, 4.5)
## No way over: this high, from the ground up.
const WALL_HIGH: float = 3.0
## The mill looks a little towards the village; its hub, in the model.
## How far the rail ends of a bridge open out.
## From the ferry's middle to its open bow, and how long its ramp is.
const FERRY_BOW: float = 2.2
const RAMP_LONG: float = 2.0
const WING_SPLAY: float = 0.7
## The ferry sails this far up the river (metres), away from the bridges.
const SAIL: int = 26
## Each family's own house: model and half its length.
const KINDS: Dictionary[StringName, Array] = {
	&"green": ["hata", 2.5],
	&"west": ["hata_long", 3.2],
	&"bend": ["hata_tall", 2.5],
	&"top": ["hata_small", 2.35],
	&"pond": ["hata_small", 2.35],
	&"farm": ["hata_long", 3.2],
}
const MILL_YAW: float = 16.0
const MILL_HUB: Vector3 = Vector3(0, 5.75, 2.35)

var land: VillageLand
var plants: VillagePlants
var _ramp: MeshInstance3D


func _shape_land() -> LandField:
	return land.field


func _configure() -> void:
	land = VillageLand.new()
	look = UKRAINE_LOOK.duplicate()
	look.merge(LOOK, true)
	houses = []
	for key: StringName in VillageLand.HOUSES:
		if key != &"door":
			houses.append(VillageLand.HOUSES[key][0])
	hero_start = land.on(-13, 5)
	car_start = land.on(-20.5, 9.0)
	door_pos = Vector3(-5, land.floors[&"door"], -32)
	var dock: int = land.river.nearest(VillageLand.LANDING)
	places = {
		&"postman": land.on(-17.5, 5.2),
		&"meet_postman": land.on(-16.4, 7.4),
		&"first_walk": land.on(-8.6, 4.6),
		&"landing": land.on(VillageLand.LANDING.x, VillageLand.LANDING.y),
		&"ferry": _berth(dock),
		&"ferry_away": land.river.points[maxi(dock - SAIL, 0)],
		&"drive_west": land.on(-33.6, 1.0),
		&"drive_north": land.on(-1.0, -26.4),
		&"drive_home": land.on(-15.6, -14.0),
		&"at_door": land.on(-5, -28.2),
	}
	treasures = [[&"teddy", land.on(8.0, 0.4)], [&"kite", land.on(-38, 37)], [&"star", land.on(16.4, -31.6)]]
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


func _build_environment() -> void:
	super._build_environment()
	RealLook.smooth_cheaply(get_window())


# --- The ground, the water and the edge -----------------------------------------------


func _build_ground() -> void:
	plants = VillagePlants.new()
	plants.land = land
	for spot: Vector3 in places.values():
		plants.keep_clear.append(Vector2(spot.x, spot.z))
	for row: Array in treasures + learning_spots:
		plants.keep_clear.append(Vector2(row[1].x, row[1].z))
	for thing: Dictionary in _clickable_things():
		plants.keep_clear.append(Vector2(thing["pos"].x, thing["pos"].z))
	for spot: Vector3 in [hero_start, car_start]:
		plants.keep_clear.append(Vector2(spot.x, spot.z))
	plants.plan()
	_nav.add_child(land.field.body())
	add_child(land.field.mesh(LandLook.ground(land.field)))
	var far: MeshInstance3D = land.far_mesh()
	far.material_override = LandLook.fields(VillageLand.REACH)
	add_child(far)
	_build_rim()


## Nobody leaves: unseen walls along the woods, the banks and the field fence.
func _build_rim() -> void:
	var rim: LandPath = land.rim
	const STRIDE: int = 3
	for i: int in range(0, rim.size(), STRIDE):
		wall(rim.flat(i), rim.flat((i + STRIDE) % rim.size()), WALL_HIGH, 0.4)


## An unseen wall between two spots, standing on the ground.
func wall(a: Vector2, b: Vector2, high: float, thick: float) -> void:
	var low: float = minf(land.field.height(a), land.field.height(b)) - 1.0
	var top: float = maxf(land.field.height(a), land.field.height(b)) + high
	var middle: Vector2 = (a + b) / 2.0
	var body: StaticBody3D = Blocks.hidden_solid(
		_nav,
		Vector3(middle.x, (low + top) / 2.0, middle.y),
		Vector3(a.distance_to(b) + 0.4, top - low, thick)
	)
	body.rotation.y = -(b - a).angle()


func _build_road() -> void:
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
			points.append(Vector3(p.x, -0.3, z))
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
	# Nobody walks into the water: low blocks, so that a card's camera sees the duck over them.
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
			_nav, Vector3(middle.x, level - 0.3, middle.y), Vector3(a.distance_to(b) + 0.7, 1.7, wide)
		)
		body.rotation.y = -(b - a).angle()
		var side: Vector2 = (b - a).normalized().orthogonal() * (wide / 2.0 + 0.1)
		no_way(PackedVector2Array([a + side, b + side, b - side, a - side]), level - 1.5, 3.4)
	var shore: PackedVector2Array = PackedVector2Array()
	for k: int in 14:
		shore.append(
			(
				VillageLand.POND
				+ Vector2.from_angle(TAU * k / 14.0) * (VillageLand.POND_HALF - Vector2.ONE * 0.15)
			)
		)
	for k: int in shore.size():
		wall(shore[k], shore[(k + 1) % shore.size()], 0.6, 0.3)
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
	var gap: NavigationObstacle3D = NavigationObstacle3D.new()
	gap.affect_navigation_mesh = true
	gap.carve_navigation_mesh = true
	var ring: PackedVector3Array = PackedVector3Array()
	for p: Vector2 in outline:
		ring.append(Vector3(p.x, 0, p.y))
	gap.vertices = ring
	gap.position.y = low
	gap.height = high
	_nav.add_child(gap)


func _bake_navigation() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.5
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 40.0
	# Only the ground inside the ring matters, not the far corners.
	mesh.filter_baking_aabb = AABB(Vector3(-52, -4, -52), Vector3(104, 30, 104))
	_nav.navigation_mesh = mesh
	_nav.bake_navigation_mesh(false)


# --- Houses ----------------------------------------------------------------------------


func _build_houses() -> void:
	for key: StringName in VillageLand.HOUSES:
		if key != &"door":
			_build_hata(key)
	Blocks.hidden_solid(_nav, door_pos + Vector3(0, 2.25, -3.5), Vector3(7, 4.5, 7))
	var door_house: MeshInstance3D = MeshInstance3D.new()
	door_house.mesh = ModelPainter.merged_mesh("hata", [], 0.0, ["Door"])
	door_house.position = door_pos + Vector3(0, 0, -3.5)
	door_house.rotation_degrees.y = 180.0
	door_house.scale = Vector3(1.4, 1.3, 1.58)
	add_child(door_house)
	SeeThrough.watch(door_house, [_footing(door_house.position, 0.0, Vector2(7.3, 7.3))])
	_make_door()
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


func _door_leaf() -> String:
	return "plank_door"


# --- Plants ---------------------------------------------------------------------------


func _build_scenery() -> void:
	add_child(plants)
	plants.solids(self)


## Something solid standing at (x, z).
func block(at: Vector2, size: Vector2, high: float, yaw: float = 0.0) -> void:
	var body: StaticBody3D = Blocks.hidden_solid(
		_nav, land.on(at.x, at.y, high / 2.0 - 0.1), Vector3(size.x, high + 0.2, size.y)
	)
	body.rotation_degrees.y = yaw


func _build_grass() -> void:
	plants.grow()
	add_child(PerfMonitor.new())


# --- Story and life ----------------------------------------------------------------------


func _build_actors() -> void:
	super._build_actors()
	hero.global_position = hero_start
	car.global_position = car_start
	car.rotation.y = -PI / 2.0
	companion.global_position = Land.place(Vector3(hero_start.x, 0, hero_start.z) + Companion.FOLLOW_OFFSET)
	companion.way = land.way


## The ferry lies with its open bow (-z) at the bank and its ramp on the lane.
func _berth(dock: int) -> Vector3:
	var water: Vector3 = land.river.points[dock]
	var to_bank: Vector2 = (VillageLand.LANDING - Vector2(water.x, water.z)).normalized()
	var out: float = VillageLand.BASIN - FERRY_BOW + 0.35
	return water + Vector3(to_bank.x, 0, to_bank.y) * out


func _build_story_cast() -> void:
	super._build_story_cast()
	ferry.get_child(0).queue_free()
	var boat: MeshInstance3D = MeshInstance3D.new()
	boat.mesh = RealMaterials.mesh("river_ferry")
	boat.scale = Vector3.ONE * RealRiver.FERRY_SIZE
	boat.position.y = RealRiver.FERRY_DOWN
	ferry.add_child(boat)
	ferry.rotation.y = _bank_yaw()
	_ramp = MeshInstance3D.new()
	_ramp.mesh = RealMaterials.mesh("ferry_ramp")
	_ramp.position = Vector3(0, RealRiver.ferry_deck().y + 0.02, -FERRY_BOW)
	ferry.add_child(_ramp)
	var foot: Vector3 = ferry.to_global(Vector3(0, 0, -FERRY_BOW - RAMP_LONG))
	var rise: float = land.on(foot.x, foot.z, 0.05).y - (ferry.global_position.y + _ramp.position.y)
	_ramp.rotation.x = asin(clampf(rise / RAMP_LONG, -0.4, 0.4))


func _bank_yaw() -> float:
	var to_bank: Vector3 = places[&"landing"] - places[&"ferry"]
	return atan2(-to_bank.x, -to_bank.z)


## Up the lane, over the ramp, along the deck: the car drives in nose first and stops at the wheelhouse.
func _board() -> Tween:
	var line_up: Vector3 = ferry.to_global(Vector3(0, 0, -FERRY_BOW - RAMP_LONG - 2.0))
	line_up.y = land.field.height(Vector2(line_up.x, line_up.z))
	var hinge: Vector3 = ferry.to_global(_ramp.position)
	var foot: Vector3 = _ramp.to_global(Vector3(0, 0.02, -RAMP_LONG))
	var deck: Vector3 = ferry.to_global(Vector3(0, RealRiver.ferry_deck().y, -0.45))
	var yaw: float = ferry.rotation.y + PI
	var far: float = car.global_position.distance_to(line_up)
	var board: Tween = create_tween()
	board.tween_property(car, "global_position", line_up, clampf(far / 3.0, 0.6, 2.4))
	var turned: float = car.rotation.y + angle_difference(car.rotation.y, yaw)
	board.parallel().tween_property(car, "rotation:y", turned, clampf(far / 3.0, 0.6, 2.4))
	# Its middle climbs the ramp with the nose first, so it leans with what is under the wheels.
	var lean: float = _ramp.rotation.x
	board.tween_property(car, "global_position", foot, 0.9)
	board.parallel().tween_property(car, "rotation:x", -lean, 0.9)
	board.tween_property(car, "global_position", hinge, 0.8)
	board.tween_property(car, "global_position", deck, 1.0).set_ease(Tween.EASE_OUT)
	board.parallel().tween_property(car, "rotation:x", 0.0, 0.5)
	board.tween_property(_ramp, "rotation:x", 1.25, 0.8).set_trans(Tween.TRANS_SINE)
	return board


## Up the winding river.
func _sail() -> Tween:
	var from: int = land.river.nearest(Vector2(places[&"ferry"].x, places[&"ferry"].z))
	var sail: Tween = create_tween()
	# Back off into the stream and turn the bow up the river.
	var stream: Vector2 = -land.river.along(from)
	var bow: float = ferry.rotation.y + angle_difference(ferry.rotation.y, atan2(-stream.x, -stream.y))
	sail.tween_property(ferry, "global_position", land.river.points[from], 3.0).set_trans(Tween.TRANS_SINE)
	sail.parallel().tween_property(ferry, "rotation:y", bow, 3.0).set_trans(Tween.TRANS_SINE)
	var go: Callable = func(gone: float) -> void:
		var i: int = maxi(from - int(gone), 1)
		var here: Vector3 = land.river.points[i].lerp(land.river.points[i - 1], gone - int(gone))
		var ahead: Vector3 = here - ferry.global_position
		ferry.global_position = here
		if Vector2(ahead.x, ahead.z).length() > 0.002:
			ferry.rotation.y = lerp_angle(ferry.rotation.y, atan2(-ahead.x, -ahead.z), 0.05)
	sail.tween_method(go, 0.0, float(SAIL), 10.0).set_trans(Tween.TRANS_SINE)
	return sail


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


func _clickable_things() -> Array[Dictionary]:
	var duck: Vector3 = land.river.points[land.river.nearest(Vector2(-10, 16.5))]
	return [
		{"id": &"tree", "uk": "дерево", "en": "tree", "pos": land.on(-18.4, -1.6)},
		{"id": &"tree", "uk": "дерево", "en": "tree", "pos": land.on(29.6, -16.2)},
		{"id": &"flower", "uk": "квітка", "en": "flower", "pos": land.on(-6.2, 6.8)},
		{"id": &"sunflower", "uk": "соняшник", "en": "sunflower", "pos": land.on(-21, 6)},
		{"id": &"ball", "uk": "м'яч", "en": "ball", "pos": land.on(-10.6, 7.2)},
		{"id": &"duck", "uk": "качка", "en": "duck", "pos": duck - Vector3(0, RealRiver.DUCK_DOWN, 0)},
		{"id": &"dog", "uk": "собака", "en": "dog", "pos": land.on(0.4, 8.4)},
		{"id": &"house", "uk": "будинок", "en": "house", "pos": land.on(4, 4)},
	]
