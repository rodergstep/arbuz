class_name Town
extends Node3D
## What both towns share: the hero, his car, Tygrytsa, the camera, input, and the quest's stage (QuestRunner
## calls it). A town sets its layout in _configure() and builds its land, houses and life in the _build_*
## methods (HillVillage, HarbourTown). What happens there has a part of its own, a child node each:
## DoorQuestions, FindAndCount, Talks, TreasureHunt, Toys, Soundscape and TownScreens.

const VILLAGE: String = "res://game/world/ukraine_village/hill_village.tscn"
const ENGLAND: String = "res://game/world/england/harbour_town.tscn"
const PROLOGUE_DONE: String = "chapter:prologue"

const ENTER_DISTANCE: float = 3.5
const IDLE_LOG_SECONDS: float = 5.0
## The big button opens the card of a thing this close (metres).
const USE_REACH: float = 1.6
## So long after he got in or out a click on the car changes nothing (milliseconds).
const SETTLE: int = 800
## Between one spoken "Jump!" and the next (milliseconds).
const JUMP_WORD_EVERY: int = 20000
## From where a card looks at the car.
const CAR_VIEW: Vector3 = Vector3(4, 3, 5)
## The click area of a thing, and of a house.
const THING_PICK: Vector3 = Vector3(2.0, 2.5, 2.0)
const HOUSE_PICK: Vector3 = Vector3(5.6, 4.5, 5.2)

## The next town to open shows the title screen first (set by boot.gd).
static var with_title: bool = false

# --- The layout: a town sets these in _configure() ----------------------------------------

## The sky's colours (RealLook.sky).
var look: Dictionary = {}
var hero_start: Vector3
var car_start: Vector3
var car_yaw: float = 0.0
## Where the story happens: a quest step names a place, the town says where it is.
var places: Dictionary[StringName, Vector3] = {}
## The house with the password door: where its door stands, which model it is, and the words it may ask
## (all are things in this town, so each can be taught on the spot).
var door_pos: Vector3
var door_leaf: String = "plank_door"
var door_words: Array[StringName] = []
## Things he can click: [word id, position].
var click_things: Array[Array] = []
## Hidden treasures to find freely: [word id, position], tucked behind houses and fields.
var treasures: Array[Array] = []
## Toys to play with (Toys): puddles, a swing. The ball is one of the click_things.
var toy_spots: Array[Array] = []
## Places that teach a word when he walks or drives past: [word, position, radius, camera offset].
var learning_spots: Array[Array] = []
## Tygrytsa says this when the town opens.
var arrive_line: String = "line:intro"
## Where the title screen's camera stands and what it looks at, from where the hero starts.
var title_eye: Vector3 = Vector3(1.7, 1.3, 4.7)
var title_aim: Vector3 = Vector3(1.7, 1.12, 0.0)
## Where Tygrytsa stands on the title screen, from him.
var title_friend: Vector3 = Companion.FOLLOW_OFFSET
## What the town sounds like (Soundscape): its music, its water, what is heard from far away by day and by
## night, and where a clock ticks.
var sound_tune: String = "village"
var sound_water: String = "stream"
var sound_far: Array[StringName] = []
var sound_far_night: Array[StringName] = [&"owl"]
var sound_clock: Vector3 = Vector3.INF

# --- Who is here --------------------------------------------------------------------------

var hero: Hero
var car: Car
var companion: Companion
## The people of the story, by name (Talks lets them speak).
var friends: Dictionary[String, StoryNpc] = {}
var marker: GoalMarker

# --- The parts ----------------------------------------------------------------------------

var pointer: PointerInput
var learning: LearningDirector
var questions: DoorQuestions
var finding: FindAndCount
var talks: Talks
var treasure_hunt: TreasureHunt
var toys: Toys
var screens: TownScreens
var quest: QuestRunner
## Set by DayNight and Weather.
var is_night: bool = false
var is_raining: bool = false
## True while a scene plays by itself (the ferry): clicks and keys wait.
var cutscene: bool = false

## True while the title screen is up: the town lives, but he doesn't play yet, and no time passes.
var waiting: bool = false
var sounds: Soundscape

var _title: TitleScreen
var _title_cam: PhantomCamera3D
var _walk_cam: PhantomCamera3D
var _drive_cam: PhantomCamera3D
var _turning_cam: TurningCamera
var _nav: NavigationRegion3D
var _pending_enter: bool = false
var _last_input_ms: int = 0
var _next_jump_word: int = 0
var _car_door_ms: int = -SETTLE
var _taught_car: bool = false
var _word_places: Dictionary[StringName, Array] = {}

# --- What a town fills in -------------------------------------------------------------------


func _configure() -> void:
	pass


func _shape_land() -> LandField:
	return null


## The ground, the water, the houses and the plants.
func _build_place() -> void:
	pass


## Vehicles, animals and passers-by.
func _populate(_life: TownLife) -> void:
	pass


## The people of the story, and what they need.
func _build_story_cast() -> void:
	pass


## The chapter this town starts with.
func _first_chapter() -> ChapterData:
	return null


## What he walks on here: grass, dirt, stone or wood (the sound of his steps).
func surface(_at: Vector3) -> StringName:
	return &"grass"


## Ends the prologue (the village's ferry).
func play_ferry() -> void:
	quest.notify_ferry_done()


# --- Putting it together --------------------------------------------------------------------


func _ready() -> void:
	_configure()
	Land.field = _shape_land()
	_build_environment()
	_nav = NavigationRegion3D.new()
	add_child(_nav)
	_build_place()
	add_child(PerfMonitor.new())
	questions = DoorQuestions.new()
	add_child(questions)
	questions.setup(self)
	_build_actors()
	_build_clickables()
	toys = Toys.new()
	add_child(toys)
	toys.setup(self, toy_spots)
	var life: TownLife = TownLife.new()
	add_child(life)
	life.setup(self)
	_populate(life)
	_build_story_cast()
	plan_ways()
	_build_camera()
	_build_learning()
	finding = FindAndCount.new()
	add_child(finding)
	finding.setup(self)
	talks = Talks.new()
	add_child(talks)
	talks.setup(self)
	treasure_hunt = TreasureHunt.new()
	add_child(treasure_hunt)
	treasure_hunt.setup(self, treasures)
	var car_words: CarWords = CarWords.new()
	add_child(car_words)
	car_words.setup(car, learning)
	sounds = Soundscape.new()
	add_child(sounds)
	sounds.setup(self)
	_build_pointer()
	_turning_cam = TurningCamera.new()
	add_child(_turning_cam)
	_turning_cam.setup(self)
	screens = TownScreens.new()
	add_child(screens)
	screens.setup(learning)
	screens.parent_screen.camera_switched.connect(_turning_cam.use)
	_last_input_ms = Time.get_ticks_msec()
	EventLog.log_event(&"session_start", {"scene": String(name)})
	quest = QuestRunner.new()
	add_child(quest)
	quest.step_started.connect(_on_step_started)
	if with_title:
		with_title = false
		_open_title()
	else:
		_begin()


## The title screen in front of the living town: the two of them, seen from the front.
func _open_title() -> void:
	waiting = true
	hero.keyboard_enabled = false
	companion.global_position = Land.place(hero_start * Vector3(1, 0, 1) + title_friend)
	_title_cam = PlayCamera.make_still(self, hero_start + title_eye, hero_start + title_aim, 30)
	sounds.play_tune(sound_tune)
	_title = screens.open_title(companion)
	_title.played.connect(_on_play)


## He pressed Play. Once he has finished something, the map shows the way first.
func _on_play() -> void:
	Speech.stop()
	if Journey.begun():
		await show_journey()
	_begin()


## The story starts here; the title screen, if there is one, goes.
func _begin() -> void:
	if waiting:
		waiting = false
		hero.keyboard_enabled = true
		screens.close_title()
		_title = null
		_title_cam.priority = 0
	if Journey.arriving:  # Off the ferry.
		Journey.arriving = false
		await show_journey()
	_last_input_ms = Time.get_ticks_msec()
	learning.begin()
	Speech.line(arrive_line, null, true)
	quest.start(_first_chapter(), self)


func _build_environment() -> void:
	RealLook.build(self, look)
	RealLook.smooth_cheaply(get_window())


func _build_actors() -> void:
	hero = Hero.new()
	add_child(hero)
	hero.global_position = hero_start
	car = Car.new()
	add_child(car)
	car.global_position = car_start
	car.rotation.y = car_yaw
	companion = Companion.new()
	add_child(companion)
	companion.global_position = Land.place(Vector3(hero_start.x, 0, hero_start.z) + Companion.FOLLOW_OFFSET)
	companion.follow = hero


func _build_clickables() -> void:
	for row: Array in click_things:
		var id: StringName = row[0]
		var word: WordEntry = WordDB.get_word(id)
		var c: Clickable = Clickable.new()
		c.name = String(id).capitalize()
		c.setup(id, word.uk, word.en, _art_for(id), HOUSE_PICK if id == &"house" else THING_PICK)
		add_child(c)
		c.global_position = row[1]
		if id == &"ball":
			RollingBall.attach(c)
		else:
			Solids.attach(c, "lone_sunflower" if id == &"sunflower" else String(id))


func _art_for(id: StringName) -> Node3D:
	if id == &"tree" or id == &"sunflower":
		var root: Node3D = Node3D.new()
		root.add_child(Blocks.prop(id, Vector3.ZERO, 40.0 if id == &"tree" else 0.0))
		return root
	# The town draws the house itself; the clickable is only its area.
	return Node3D.new() if id == &"house" else Props.make(id)


## Somebody of the story, standing here and looking this way (degrees; 180: towards the camera).
func add_friend(who: String, pos: Vector3, yaw_deg: float = 180.0) -> StoryNpc:
	var npc: StoryNpc = StoryNpc.new()
	npc.setup(who)
	add_child(npc)
	npc.global_position = pos
	npc.rotation_degrees.y = yaw_deg
	friends[who] = npc
	return npc


## Works out where one can walk and drive; again after something solid has moved.
func plan_ways() -> void:
	car.paths = TownPaths.bake(self, _nav, hero_start, car_start, car.paths)


func _build_camera() -> void:
	PlayCamera.yaw = 0.0
	var camera: Camera3D = Camera3D.new()
	camera.fov = PlayCamera.fov()
	add_child(camera)
	camera.add_child(PhantomCameraHost.new())
	_walk_cam = PlayCamera.make_follow(self, hero, PlayCamera.walk_offset(), 10)
	_drive_cam = PlayCamera.make_follow(self, car, PlayCamera.drive_offset(), 0)
	PlayCamera.attach_clear(self, hero, car, _walk_cam, _drive_cam)
	camera.global_position = hero.global_position + PlayCamera.walk_offset()
	camera.rotation = Vector3(-deg_to_rad(PlayCamera.pitch_deg()), 0, 0)


func _build_learning() -> void:
	learning = LearningDirector.new()
	add_child(learning)
	learning.is_busy = func() -> bool: return questions.door.is_active() or screens.pause.visible or is_busy()
	for row: Array in learning_spots:
		var spot: LearningSpot = LearningSpot.new()
		spot.setup(row[0], row[2], row[3])
		add_child(spot)
		spot.global_position = row[1]
		spot.passed.connect(_on_learning_spot)
		remember_place(spot.word_id, spot.global_position, spot.view_offset)


func _build_pointer() -> void:
	pointer = PointerInput.new()
	add_child(pointer)
	pointer.ground_clicked.connect(_on_ground_clicked)
	pointer.ground_held.connect(_on_ground_held)
	pointer.pickable_clicked.connect(on_pickable_clicked)
	pointer.card_hovered.connect(questions.door.hover)
	pointer.any_input.connect(_on_any_input)


# --- Input ----------------------------------------------------------------------------------


## True while a story sequence owns the input: a talk or the ferry, or the title screen.
func is_busy() -> bool:
	return waiting or cutscene or talks.running


func _unhandled_input(event: InputEvent) -> void:
	# Pause has its own handler.
	if is_busy():
		return
	var door: PasswordDoor = questions.door
	if door.is_active():
		if event.is_action_pressed(&"move_left"):
			door.focus_step(-1)
		elif event.is_action_pressed(&"move_right"):
			door.focus_step(1)
		elif event.is_action_pressed(&"use"):
			door.pick_focused()
		return
	# Space is in both: on foot he jumps, in the car it means "get out".
	if event.is_action_pressed(&"jump") and not car.driving:
		_jump()
	elif event.is_action_pressed(&"use"):
		if car.driving:
			exit_car()
		elif _beside_car():
			enter_car()
		else:
			var thing: Clickable = Clickable.nearest(get_tree(), hero.global_position, USE_REACH)
			if thing != null:
				on_pickable_clicked(thing)
	elif event.is_action_pressed(&"horn") and car.driving:
		car.honk()


func _jump() -> void:
	if is_busy() or not hero.jump() or Speech.is_speaking():
		return
	# He hears the word for what he does, now and then.
	var now: int = Time.get_ticks_msec()
	if now >= _next_jump_word:
		_next_jump_word = now + JUMP_WORD_EVERY
		Speech.line("line:jump")


func _on_ground_clicked(point: Vector3) -> void:
	if is_busy():
		return
	_pending_enter = false
	toys.forget()
	if car.driving:
		car.drive_to(point)
	else:
		hero.go_to(point)


## Small hands press long: a press on a toy is still a click on it.
func _on_ground_held(point: Vector3) -> void:
	if not toys.is_held():
		_on_ground_clicked(point)


func on_pickable_clicked(area: Area3D) -> void:
	if is_busy():
		return
	toys.forget()
	if area is PasswordCard:
		questions.door.pick(area)
	elif area is CollectItem:
		finding.on_collect_click(area)
	elif area is Treasure:
		treasure_hunt.on_click(area)
	elif area is Clickable and finding.target != null:
		finding.on_find_click(area)
	elif area is Clickable and toys.play(area):
		_pending_enter = false
	elif area is Clickable:
		var thing: Clickable = area
		thing.activate(false)
		if not learning.request(thing.word_id, thing.picture_focus(), thing.picture_view()):
			thing.say_name()
	elif area.has_meta(&"car"):
		# The second half of a double click is no wish to get out, or in, again.
		var just_now: bool = Time.get_ticks_msec() - _car_door_ms < SETTLE
		if car.driving:
			# Got in by mistake: the mouse alone must take him out again.
			if quest.wants_him_on_foot() and not just_now:
				exit_car()
			else:
				car.honk()
		elif just_now:
			pass
		elif _beside_car():
			enter_car()
		else:
			_pending_enter = true
			hero.go_to(car.global_position + Vector3(-1.8, 0, 0))


func _on_any_input() -> void:
	var now: int = Time.get_ticks_msec()
	var gap: float = (now - _last_input_ms) / 1000.0
	if gap >= IDLE_LOG_SECONDS:
		EventLog.log_event(&"idle", {"seconds": snappedf(gap, 0.1)})
	_last_input_ms = now


# --- Car ----------------------------------------------------------------------------------


func _beside_car() -> bool:
	return hero.global_position.distance_to(car.global_position) <= ENTER_DISTANCE


func enter_car() -> void:
	_pending_enter = false
	hero.get_off()
	hero.stop()
	hero.land()
	_car_door_ms = Time.get_ticks_msec()
	hero.visible = false
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	car.driving = true
	companion.follow = car
	_drive_cam.priority = 20
	Sfx.play(&"car_door")
	EventLog.log_event(&"car_enter")
	if not _taught_car:
		_taught_car = learning.offer(&"car", car.global_position, car.global_position + CAR_VIEW)
	quest.notify_car_entered()  # the next instruction waits for the card


func exit_car() -> void:
	_car_door_ms = Time.get_ticks_msec()
	car.driving = false
	car.stop()
	# On the driver's side, or wherever there is room to stand.
	var side: Vector3 = car.global_transform.basis.x.normalized() * -1.8
	var spot: Vector3 = TownPaths.place_beside(self, car.global_position, car.global_position + side)
	hero.global_position = spot
	hero.visible = true
	hero.process_mode = Node.PROCESS_MODE_INHERIT
	companion.follow = hero
	_drive_cam.priority = 0
	Sfx.play(&"car_door")
	EventLog.log_event(&"car_exit")


func _physics_process(_delta: float) -> void:
	if _pending_enter and not car.driving and _beside_car():
		enter_car()


# --- The quest's stage (called by QuestRunner) ----------------------------------------------


## A named place of this town; "car" is where his car stands now.
func place(place_name: StringName) -> Vector3:
	return car.global_position if place_name == &"car" else places[place_name]


func place_marker(pos: Vector3, picture: StringName = &"shoes") -> void:
	clear_marker()
	marker = GoalMarker.new()
	marker.picture = picture
	add_child(marker)
	marker.global_position = Land.place(Vector3(pos.x, 0.0, pos.z))
	marker.reached.connect(_on_marker_reached)
	_turning_cam.show_goal(marker.global_position)


func clear_marker() -> void:
	if marker != null:
		marker.queue_free()
		marker = null


func set_hint(goal: Node3D, line_key: String) -> void:
	companion.set_goal(goal, line_key)


## Says an instruction, after any open learning card has finished; `word` fills its {word}.
func say_when_free(key: String, word: WordEntry = null) -> void:
	if learning.is_open():
		await learning.moment_closed
	Speech.line(key, word)


func in_car() -> bool:
	return car.driving


## The map of his journey, as soon as nothing else is going on; back when he has clicked the way on.
func show_journey() -> void:
	screens.map.coming = true
	await get_tree().process_frame  # The town is built and drawn by now.
	while Speech.is_speaking() or learning.is_open() or screens.fading or get_tree().paused:
		await get_tree().process_frame
	hero.stop()
	screens.map.travel()
	await screens.map.closed


func start_find() -> void:
	finding.start_find()


func start_collect(step: QuestStep) -> void:
	finding.start_collect(step)


func start_talk(talk_id: StringName) -> void:
	talks.start(talk_id)


func _on_marker_reached(body: Node3D) -> void:
	if finding.target == null:
		quest.notify_marker_reached(&"car" if body == car else &"hero")


func _on_step_started(_index: int, _step: QuestStep) -> void:
	questions.ask_if_waiting()


# --- Learning moments -----------------------------------------------------------------------


func _on_learning_spot(spot: LearningSpot) -> void:
	learning.offer(spot.word_id, spot.global_position, spot.global_position + spot.view_offset)


## Where a word's picture can be taken: its place and the camera's offset; the first one stays.
func remember_place(word_id: StringName, focus: Vector3, view_offset: Vector3) -> void:
	if not _word_places.has(word_id):
		_word_places[word_id] = [focus, focus + view_offset]


## [where the word's thing is, where the camera stands] for a card or a door question.
func picture_of(word_id: StringName) -> Array:
	if word_id == &"car":
		return [car.global_position, car.global_position + CAR_VIEW]
	for thing: Clickable in get_tree().get_nodes_in_group(Clickable.GROUP):
		if thing.word_id == word_id and is_ancestor_of(thing):
			return [thing.picture_focus(), thing.picture_view()]
	var door: Vector3 = questions.door.global_position
	return _word_places.get(word_id, [door, door + Vector3(4, 3, 6)])
