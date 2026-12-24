class_name HarbourTown
extends Town
## The English town on its hill over the harbour: HarbourLand shapes the ground, this puts the shops,
## the friends, the places of the quests and the life of the town on it.

const FIRST_CHAPTER: String = "res://content/chapters/chapter1_bakery.tres"
const FESTIVAL_CHAPTER: StringName = &"chapter5_festival"
const FESTIVAL_DONE: String = "chapter:festival"
const SKY: Dictionary = {"sky_top": Color(0.34, 0.58, 0.90), "sky_horizon": Color(0.97, 0.88, 0.76)}
const WALL_HIGH: float = 3.0
const SUN_HIGH: float = 52.0
## Model of each plot; the shops and the clock are named after their plots.
const KINDS: Dictionary[StringName, Array] = {
	&"bakery": ["bakery", Vector3(6, 4, 5)],
	&"cafe": ["cafe", Vector3(6, 4, 5)],
	&"clock": ["clock_tower", Vector3(2.6, 9, 2.6)],
	&"toys": ["toy_shop", Vector3(6, 4, 5)],
	&"beach": ["house_cream", Vector3(5, 4.2, 4.5)],
	&"garden": ["english_house", Vector3(5, 4.2, 4.5)],
	&"row_east": ["terrace", Vector3(12.4, 5, 4.6)],
	&"barn": ["barn", Vector3(6.5, 4.4, 6)],
}
const BERTH: Vector2 = Vector2(-4, -36)
## On the high street's far pavement: from the street the shelter stands behind the car, never before it.
const BUS_STOP: Vector2 = Vector2(9.8, 0.1)
## The parked bus stands at the very edge of the quay: nobody passes behind it.
const PARKED_BUS: Vector2 = Vector2(-26.6, -31.1)

var land: HarbourLand
var things: HarbourThings
## The party on the square, once the finale has begun.
var festival: Festival
var _square: Vector3
var _sea: ShaderMaterial
var _sky: ShaderMaterial


func _shape_land() -> LandField:
	return land.field


func _configure() -> void:
	land = HarbourLand.new()
	look = SKY
	arrive_line = "england:arrive"
	sound_tune = "england"
	sound_water = "waves"
	sound_far = [&"gull", &"gull", &"gull", &"horn_ship", &"church_bell"]
	sound_clock = _by(&"clock", Vector2(0, 1.4)) + Vector3(0, 2.5, 0)
	var tower: Vector2 = HarbourLand.PLOTS[&"clock"][0]
	_square = Vector3(tower.x, land.floors[&"clock"], tower.y) + Festival.BEHIND_TOWER
	hero_start = land.on(-4.6, -29.4)
	# From here the lamp behind her stands clear of her head.
	title_eye = Vector3(3.3, 1.3, 4.2)
	title_aim.x = 1.85
	title_friend = Vector3(1.95, 0.0, 0.9)
	car_start = land.on(-10.4, -28.6)
	car_yaw = PI / 2.0
	door_pos = _by(&"bakery", Vector2(-1.4, 2.6))
	door_leaf = "shop_door"
	door_words = [
		&"tree",
		&"house",
		&"car",
		&"road",
		&"clock",
		&"bus",
		&"shop",
		&"lamp",
		&"sea",
		&"boat",
		&"apple",
		&"egg",
		&"milk",
		&"flour"
	]
	click_things = [
		[&"tree", land.on(20.8, 10.6)],
		[&"ball", land.on(-33.4, -21.6)],
		[&"dog", land.on(-12.8, 13.4)],
		[&"house", _by(&"garden", Vector2.ZERO)],
		[&"flower", land.on(8.8, 12.6)],
	]
	toy_spots = [
		[&"puddle", land.on(-4.6, -1.2), Vector2(1.4, 1.0)],
		[&"puddle", land.on(6.4, -24.6), Vector2(1.6, 1.1)],
		[&"swing", land.on(17.4, -13.8), 0.0],
		# On the sandy path beside the toy shop.
		[&"push_duck", land.on(-34.6, 15.4), land.on(-36.95, 12.9)],
	]
	_place_story()
	treasures = [
		[&"umbrella", land.on(-39.6, -18.6)],
		[&"teapot", _by(&"cafe", Vector2(-4.2, 1.0))],
		[&"crown", land.on(40.4, -38.6)]
	]
	learning_spots = [
		[&"sea", land.on(12, -30.4), 3.0, Vector3(-4, 5, 6)],
		[&"sea", land.on(37.2, -39.6), 3.0, Vector3(-4, 5, 7)],
		[&"boat", land.on(1.6, -30.6), 2.5, Vector3(-3, 4, 7)],
		[&"clock", _by(&"clock", Vector2(0, 3.4)), 2.6, Vector3(5, 6, 8)],
		[&"bus", land.on(BUS_STOP.x, BUS_STOP.y + 1.0), 2.4, Vector3(-5, 4, 5)],
		[&"bakery", _by(&"bakery", Vector2(0, 4.4)), 2.5, Vector3(4, 4, 7)],
		[&"shop", _by(&"toys", Vector2(1.4, 5.2)), 2.5, Vector3(6, 4, 6)],
		[&"farm", land.on(32.0, 25.0), 3.0, Vector3(-6, 5, 6)],
		[&"road", land.on(-22.6, 14.8), 3.0, Vector3(6, 5, 6)],
	]


## Every named place of the English quests, on the new land.
func _place_story() -> void:
	places = {
		&"baker": _by(&"bakery", Vector2(3.0, 3.6)),
		&"by_baker": _by(&"bakery", Vector2(3.0, 5.6)),
		&"at_door": _by(&"bakery", Vector2(-1.4, 6.2)),
		&"toy_maker": _by(&"toys", Vector2(0.6, 4.6)),
		&"by_toy_maker": _by(&"toys", Vector2(0.8, 6.4)),
		&"farmer": land.on(33.8, 22.4),
		&"by_farmer": land.on(32.8, 24.8),
		&"clock_maker": _by(&"clock", Vector2(3.0, 3.2)),
		&"by_clock_maker": _by(&"clock", Vector2(3.0, 5.6)),
		&"party": _square + Festival.HERO,
		&"drive_east": _street(25, -12),
		&"drive_south": _street(4, 22),
		&"drive_west": _street(-28, 17),
		&"apple_1": land.on(-33.0, 17.0),
		&"apple_2": land.on(-38.6, 12.6),
		&"apple_3": land.on(-23.6, 31.0),
		&"egg_1": land.on(29.4, 28.6),
		&"egg_2": land.on(41.6, 28.4),
		&"milk": land.on(7.2, -5.0),
		&"flour": land.on(15.8, 6.4),
		&"balloon_red": land.on(-36.0, 23.0),
		&"balloon_blue": land.on(15.4, -30.0),
		&"balloon_yellow": land.on(9.4, 8.6),
		&"balloon_green": land.on(-5.0, 32.0),
		&"lost_cow": land.on(33.0, -31.6),
		&"lost_sheep": land.on(-40.0, 27.0),
		&"lost_duck": land.on(-37.4, -24.0),
		&"lost_pig": land.on(16.4, 9.4),
		&"home_cow": land.on(35.0, 33.4),
		&"home_sheep": land.on(37.4, 33.0),
		&"home_duck": land.on(39.6, 32.4),
		&"home_pig": land.on(41.6, 31.6),
		&"number_one": land.on(-21.4, 17.0),
		&"number_two": land.on(19.4, 6.8),
		&"number_three": _by(&"mews", Vector2(1.0, 3.5)),
		&"number_four": _by(&"corner", Vector2(-1.0, 3.7)),
		&"number_five": land.on(2.8, 19.8),
	}


## The middle of the street loop nearest to here.
func _street(x: float, z: float) -> Vector3:
	return land.loop.points[land.loop.nearest(Vector2(x, z))]


## A spot before a house: the house's own x and z (z towards its front).
func _by(key: StringName, offset: Vector2) -> Vector3:
	var p: Vector2 = land.by_house(key, offset)
	return land.on(p.x, p.y)


func _ready() -> void:
	super._ready()
	screens.fade_in()
	# After the finale the town stays in festival dress, with every friend on the square.
	if festival == null and SaveSystem.has_encountered(FESTIVAL_DONE):
		_start_festival(false)


func surface(at: Vector3) -> StringName:
	return &"stone" if land.from_paving(Vector2(at.x, at.z)) < 0.0 else &"grass"


## The first one he hasn't finished; the practice at the end is never finished.
func _first_chapter() -> ChapterData:
	var chapter: ChapterData = load(FIRST_CHAPTER)
	while not chapter.done_key.is_empty() and SaveSystem.has_encountered(chapter.done_key):
		chapter = load(chapter.next_chapter)
	return chapter


func _on_step_started(index: int, step: QuestStep) -> void:
	super._on_step_started(index, step)
	if festival == null and quest.chapter.id == FESTIVAL_CHAPTER:
		_start_festival(true)


func _start_festival(walk: bool) -> void:
	festival = Festival.new()
	festival.position = _square
	add_child(festival)
	festival.start(self, walk)


# --- Building the town --------------------------------------------------------------------


func _build_environment() -> void:
	super._build_environment()
	# A higher sun than the village's: the houses stand close, and their shadows would lie on him.
	for node: Node in find_children("*", "DirectionalLight3D", false, false):
		(node as DirectionalLight3D).rotation_degrees.x = -SUN_HIGH
	for node: Node in find_children("*", "WorldEnvironment", false, false):
		_sky = (node as WorldEnvironment).environment.sky.sky_material


## The sea mirrors the evening and the night.
func _process(_delta: float) -> void:
	var now: Color = _sky.get_shader_parameter(&"horizon_color")
	var day: Color = _sky.get_shader_parameter(&"day_horizon")
	_sea.set_shader_parameter(&"sky_tint", Vector3(now.r / day.r, now.g / day.g, now.b / day.b))
	var night: Variant = _sky.get_shader_parameter(&"night")
	_sea.set_shader_parameter(&"night", 0.0 if night == null else float(night))


func _build_place() -> void:
	things = HarbourThings.new()
	things.land = land
	for spot: Vector3 in places.values() + [hero_start, car_start]:
		things.keep_clear.append(Vector2(spot.x, spot.z))
	for row: Array in treasures + learning_spots + click_things + toy_spots:
		things.keep_clear.append(Vector2(row[1].x, row[1].z))
	for row: Array in toy_spots:
		if row[0] == &"push_duck":
			# All along its way, and where he stands at both ends.
			for k: float in [-0.35, 0.33, 0.67, 1.0, 1.3]:
				var spot: Vector3 = (row[1] as Vector3).lerp(row[2], k)
				things.keep_clear.append(Vector2(spot.x, spot.z))
	things.plan()
	_build_ground()
	_build_sea()
	_build_houses()
	add_child(things)
	things.solids(self)
	things.grow()


func _build_ground() -> void:
	_nav.add_child(land.field.body())
	add_child(land.field.mesh(LandLook.town(land)))
	var far: MeshInstance3D = land.far_mesh()
	far.material_override = LandLook.fields(TownLand.REACH, true)
	add_child(far)
	LandBuild.rim(_nav, land, WALL_HIGH)


func _build_sea() -> void:
	var sea: MeshInstance3D = HarbourLand.sea_mesh()
	_sea = LandLook.sea(sea, land)
	add_child(sea)
	var ferry: MeshInstance3D = Blocks.prop("ferry", Vector3(BERTH.x, HarbourLand.WATER + 0.55, BERTH.y))
	add_child(ferry)
	SeeThrough.watch(ferry)


func _build_houses() -> void:
	for key: StringName in land.plots:
		var row: Array = land.plots[key]
		var kind: Array = KINDS.get(key, [])
		if kind.is_empty():
			kind = [land.homes[key], Vector3(row[2].x * 2.0, 5, 4.5)]
		var size: Vector3 = kind[1]
		var at: Vector3 = Vector3(row[0].x, land.floors[key], row[0].y)
		Blocks.hidden_solid(_nav, at + Vector3(0, size.y / 2.0, 0), size).rotation_degrees.y = row[1]
		_add_building(kind[0], at, 180.0 + float(row[1]))
	var stop: Vector3 = land.on(BUS_STOP.x, BUS_STOP.y)
	# Of glass: a click goes through.
	var shelter: StaticBody3D = Blocks.hidden_solid(
		_nav, stop + Vector3(0, 1.2, -0.2), Vector3(2.8, 2.4, 0.4)
	)
	shelter.collision_layer = Blocks.LAYER_SMALL
	_add_building("bus_stop", stop, 180.0)
	var bus: Vector3 = land.on(PARKED_BUS.x, PARKED_BUS.y)
	Solids.fill(_nav, "double_decker", [Scenery.at(bus, 90.0)])
	_add_building("double_decker", bus, 90.0)


## A house the camera may stand in fades and leaves only its shadow (SeeThrough).
func _add_building(model: String, at: Vector3, yaw: float) -> void:
	var building: MeshInstance3D = Blocks.prop(model, at, yaw)
	add_child(building)
	SeeThrough.watch(building)


func _build_story_cast() -> void:
	for who: String in ["baker", "toy_maker", "farmer", "clock_maker"]:
		add_friend(who, place(who))


func _populate(life: TownLife) -> void:
	life.add_vehicle("double_decker", &"bus", land.loop.stops(2), 3.0, 40)
	life.add_vehicle("taxi", &"taxi", land.loop.stops(2), 4.0, 75)
	life.add_wanderer("dog", &"dog", land.on(6.0, 30.4), 1.4)
	life.add_wanderer("man", &"man", land.on(-15.6, -29.6), 1.6)
	life.add_wanderer("woman", &"woman", land.on(2.4, -2.6), 1.8)
	var lights: Array[Vector3] = []
	for lamp: Vector2 in things.lamps:
		lights.append(land.on(lamp.x, lamp.y, 3.3))
	for key: StringName in [&"bakery", &"cafe", &"toys"]:
		lights.append(_by(key, Vector2(1.0, 1.9)) + Vector3(0, 2.1, 0))
	life.add_day_night(lights)
	life.add_dress_up(Vector3(-21, 0, -29.6), Vector3(6.6, 0, -31.3))
	var weather: Weather = Weather.new()
	add_child(weather)
	weather.setup(self)


## For tools/check_sight.gd: every way as [name, its points, whether the car drives there].
func ways_to_check() -> Array[Array]:
	var out: Array[Array] = []
	for i: int in land.ways.size():
		out.append(["way%d" % i, land.ways[i].points, land.ways[i].half[0] > 1.0])
	var quay: PackedVector3Array = PackedVector3Array()
	for x: int in range(-29, 17):
		quay.append(land.on(x, -30.4))
	out.append(["quay", quay, true])
	return out


## Whether he can stand at this spot.
func may_stand(at: Vector3) -> bool:
	var p: Vector2 = Vector2(at.x, at.z)
	return land.inside(p) and land.field.from_water(p) > 0.3
