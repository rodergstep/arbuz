class_name Album
extends CanvasLayer
## His album (roadmap step 20, rewards): a big book button in the corner opens a page with every
## friend he has helped, every treasure he has found, and a gold star sticker for each word he has
## said himself, each as a little live 3D picture.
## Tapping one says it again ("This is a teddy."): the souvenirs replay their words. Ones not
## found yet show a soft question mark. Anyone can open and close it; the game waits behind it.

signal opened
signal closed

## [model, word id, save key that unlocks it]
const FRIENDS: Array[Array] = [
	["postman", &"postman", "chapter:prologue"],
	["baker", &"baker", "chapter:bakery"],
	["toy_maker", &"toymaker", "chapter:balloons"],
	["farmer", &"farmer", "chapter:animals"],
	["clock_maker", &"clockmaker", "chapter:clock"],
]
const TREASURES: Array[StringName] = [&"teddy", &"kite", &"star", &"umbrella", &"teapot", &"crown"]
## No child target closer to the screen edge (design system).
const EDGE: float = 64.0
const TILE: Vector2i = Vector2i(170, 170)
const BOOK_SIZE: Vector2 = Vector2(1000, 615)
## A picture in the book: its frame, and the opening in it.
const FRAMED: float = 132.0
const OPENING: Rect2 = Rect2(9, 9, 114, 114)
## The place for star stickers; they get smaller as he learns more words, so all of them fit.
const STICKERS: Rect2 = Rect2(528, 348, 428, 172)
const STICKER_GAP: int = 6
const STICKER_SIZES: Array[int] = [64, 52, 44, 36, 30, 24]

var is_open: bool = false

var _book_button: Button
var _page: Control
var _friends: GridContainer
var _treasures: GridContainer
var _viewports: Array[SubViewport] = []
var _stickers: HFlowContainer
var _map: HBoxContainer
var _behind: WorldStill


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	_book_button = BigButton.make(preload("res://assets/ui/album_book.png"))
	_book_button.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, int(EDGE)
	)
	_book_button.pressed.connect(open)
	add_child(_book_button)
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.visible = false
	add_child(_page)
	if UiTokens.crafted:
		_build_book()
		return
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(UiTokens.INK, 0.4)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.BG_PAPER
	style.set_corner_radius_all(40)
	style.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	_friends = _new_grid(6, 14)
	_treasures = _friends
	column.add_child(_friends)
	# His map: the countries he has been to (Ukraine, then England after the ferry); tapping one
	# says its name. Later arcs add Spain and France as "?".
	_map = HBoxContainer.new()
	_map.add_theme_constant_override("separation", 24)
	# The cross stands beside the map, not under the stickers: those grow down past the screen's edge.
	var middle: HBoxContainer = HBoxContainer.new()
	column.add_child(middle)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(_map)
	var close_button: Button = _big_button(AlbumIcon.Kind.CLOSE, Vector2(110, 110))
	close_button.pressed.connect(close)
	middle.add_child(close_button)
	# A gold star sticker for every word he has said himself; tapping one says the word.
	_stickers = HFlowContainer.new()
	_stickers.custom_minimum_size = Vector2(1060, 0)
	_stickers.add_theme_constant_override("h_separation", 8)
	column.add_child(_stickers)


## The open book: his friends and countries on the left page, treasures and star stickers on the right.
## The cross stands where the book button was, so the same place opens and closes it.
func _build_book() -> void:
	_behind = WorldStill.new()
	_page.add_child(_behind)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(center)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	center.add_child(row)
	var book: TextureRect = TextureRect.new()
	book.texture = load("res://assets/ui/album_open.png")
	book.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book.custom_minimum_size = BOOK_SIZE
	book.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(book)
	_friends = _new_grid(3, 16)
	_friends.position = Vector2(44, 46)
	book.add_child(_friends)
	_treasures = _new_grid(3, 16)
	_treasures.position = Vector2(528, 46)
	book.add_child(_treasures)
	_map = HBoxContainer.new()
	_map.add_theme_constant_override("separation", 48)
	_map.alignment = BoxContainer.ALIGNMENT_CENTER
	_map.position = Vector2(44, 354)
	_map.size = Vector2(428, 136)
	book.add_child(_map)
	_stickers = HFlowContainer.new()
	_stickers.alignment = FlowContainer.ALIGNMENT_CENTER
	_stickers.add_theme_constant_override("h_separation", STICKER_GAP)
	_stickers.add_theme_constant_override("v_separation", STICKER_GAP)
	_stickers.position = STICKERS.position
	_stickers.size = STICKERS.size
	book.add_child(_stickers)
	var cross: BigButton = BigButton.make(load("res://assets/ui/button_close.png"))
	cross.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cross.pressed.connect(close)
	row.add_child(cross)


func _new_grid(columns: int, gap: int) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	return grid


## The book steps aside while something else owns the screen.
func show_button(on: bool) -> void:
	_book_button.visible = on and not is_open


func open() -> void:
	if is_open or get_tree().paused:
		return
	is_open = true
	get_tree().paused = true
	_book_button.visible = false
	_fill()
	_page.visible = true
	if _behind != null:
		_behind.freeze()
	# Arrows and the pad start on the first picture; the ring shows from the first key press.
	(_friends.get_child(0) as Control).grab_focus(true)
	Sfx.play(&"chime")
	Speech.line("album:open", null, true)
	EventLog.log_event(&"album_open")
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_page.visible = false
	if _behind != null:
		_behind.thaw()
	_book_button.visible = true
	for child: Node in (
		_friends.get_children() + _treasures.get_children() + _stickers.get_children() + _map.get_children()
	):
		child.queue_free()
	_viewports.clear()
	get_tree().paused = false
	closed.emit()


func _fill() -> void:
	for friend: Array in FRIENDS:
		_add_tile(friend[0], friend[1], SaveSystem.has_encountered(friend[2]), true)
	for treasure: StringName in TREASURES:
		_add_tile(String(treasure), treasure, SaveSystem.has_encountered("treasure:%s" % treasure), false)
	_add_place(AlbumIcon.Kind.UKRAINE, &"ukraine", true)
	_add_place(AlbumIcon.Kind.ENGLAND, &"england", SaveSystem.has_encountered("chapter:prologue"))
	var said: Array[StringName] = []
	for key: String in SaveSystem.words:
		if (
			int(LearningTracker.stats(StringName(key))["said"]) > 0
			and WordDB.get_word(StringName(key)) != null
		):
			said.append(StringName(key))
	var side: int = _sticker_size(said.size())
	for word_id: StringName in said:
		_add_sticker(word_id, side)


## The biggest stars that all fit on the page.
func _sticker_size(count: int) -> int:
	for side: int in STICKER_SIZES:
		var step: int = side + STICKER_GAP
		if (
			count
			<= (int(STICKERS.size.x) + STICKER_GAP) / step * ((int(STICKERS.size.y) + STICKER_GAP) / step)
		):
			return side
	return STICKER_SIZES[-1]


func _add_place(kind: AlbumIcon.Kind, word_id: StringName, visited: bool) -> void:
	var place: Button
	if UiTokens.crafted:
		place = BigButton.make(load("res://assets/ui/place_%s.png" % word_id))
		place.theme_type_variation = &"BookButton"
	else:
		place = _big_button(kind, Vector2(110, 110))
	if not visited:
		place.modulate = Color(1, 1, 1, 0.25)
	var word: WordEntry = WordDB.get_word(word_id)
	place.pressed.connect(
		func() -> void:
			Sfx.play(&"pop" if visited else &"soft")
			if visited and word != null:
				Speech.line("card:this_is", word, true)
	)
	_map.add_child(place)


func _add_sticker(word_id: StringName, side: int) -> void:
	var word: WordEntry = WordDB.get_word(word_id)
	var sticker: Button
	if UiTokens.crafted:
		sticker = BigButton.make(load("res://assets/ui/sticker_star.png"), side)
		sticker.theme_type_variation = &"BookButton"
	else:
		sticker = _big_button(AlbumIcon.Kind.STAR, Vector2(64, 64))
		for state: String in ["normal", "hover", "pressed"]:
			sticker.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	sticker.tooltip_text = word.en
	sticker.pressed.connect(
		func() -> void:
			Sfx.play(&"pop")
			Speech.line("card:word", word, true)
	)
	_stickers.add_child(sticker)


## One picture: the thing turning slowly in its own little world (or "?" until it is found).
func _add_tile(model: String, word_id: StringName, unlocked: bool, person: bool) -> void:
	var grid: GridContainer = _friends if person else _treasures
	if UiTokens.crafted:
		_add_framed(grid, model, word_id, unlocked, person)
		return
	var tile: Button = Button.new()
	tile.custom_minimum_size = Vector2(TILE)
	tile.focus_mode = Control.FOCUS_ALL
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(UiTokens.BG_SKY, 1.0) if unlocked else Color(0.85, 0.84, 0.82)
	style.set_corner_radius_all(24)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		tile.add_theme_stylebox_override(state, style)
	grid.add_child(tile)
	if not unlocked:
		tile.text = "?"
		tile.add_theme_font_size_override("font_size", 90)
		tile.add_theme_color_override("font_color", Color(0.6, 0.58, 0.55))
		tile.pressed.connect(func() -> void: Sfx.play(&"soft"))
		return
	var frame: SubViewportContainer = _live_picture(model, TILE, person)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	tile.add_child(frame)
	tile.pressed.connect(_say_tile.bind(word_id))


## In the book: a small wooden frame with the thing turning in it, or a sewn patch until it is found.
func _add_framed(
	grid: GridContainer, model: String, word_id: StringName, unlocked: bool, person: bool
) -> void:
	var image: String = "tile_frame" if unlocked else "tile_unknown"
	var tile: BigButton = BigButton.make(load("res://assets/ui/%s.png" % image), FRAMED)
	tile.theme_type_variation = &"BookButton"
	grid.add_child(tile)
	if not unlocked:
		return
	var sky: Gradient = Gradient.new()
	sky.colors = PackedColorArray([Color("#F4F8F6"), Color("#9FC4DC")])
	var backdrop: TextureRect = TextureRect.new()
	var glow: GradientTexture2D = GradientTexture2D.new()
	glow.gradient = sky
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.45, 0.4)
	glow.fill_to = Vector2(1.05, 1.0)
	backdrop.texture = glow
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.position = OPENING.position
	backdrop.size = OPENING.size
	tile.put_behind(backdrop)
	var frame: SubViewportContainer = _live_picture(model, Vector2i(OPENING.size), person)
	frame.position = OPENING.position
	frame.size = OPENING.size
	tile.put_behind(frame)
	tile.pressed.connect(_say_tile.bind(word_id))


func _say_tile(word_id: StringName) -> void:
	Sfx.play(&"pop")
	Speech.line("card:this_is", WordDB.get_word(word_id), true)
	LearningTracker.record_heard(word_id)


## The thing turning slowly in its own little world.
func _live_picture(model: String, view_size: Vector2i, person: bool) -> SubViewportContainer:
	var frame: SubViewportContainer = SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = view_size
	frame.add_child(vp)
	_viewports.append(vp)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(light)
	var spinner: Node3D = Node3D.new()
	vp.add_child(spinner)
	var fresh_person: bool = person and PeopleModel.fresh
	var art: Node3D = PeopleModel.make(model) if fresh_person else Props.make(StringName(model))
	art.rotation.y = PI if fresh_person or Props.is_model(StringName(model)) else 0.0
	spinner.add_child(art)
	if UiTokens.crafted:
		vp.add_child(_daylight())
		light.light_energy = 1.4
	var turn: Tween = spinner.create_tween().set_loops()
	if UiTokens.crafted and person:
		# Friends look at him, turning a little from side to side.
		turn.set_trans(Tween.TRANS_SINE)
		turn.tween_property(spinner, "rotation:y", 0.5, 2.5)
		turn.tween_property(spinner, "rotation:y", -0.5, 5.0)
		turn.tween_property(spinner, "rotation:y", 0.0, 2.5)
	else:
		turn.tween_property(spinner, "rotation:y", TAU, 8.0).from(0.0)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 35.0
	var height: float = 1.0 if person else 0.45
	var dist: float = 4.2 if person else 2.6
	cam.look_at_from_position(Vector3(0, height + 0.4, dist), Vector3(0, height, 0))
	vp.add_child(cam)
	return frame


## Soft light from all round, with a sky for gold and glass to mirror.
func _daylight() -> WorldEnvironment:
	var colours: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	colours.sky_top_color = Color(0.62, 0.76, 0.9)
	colours.sky_horizon_color = Color(1.0, 0.97, 0.9)
	colours.ground_horizon_color = Color(0.9, 0.84, 0.74)
	colours.ground_bottom_color = Color(0.6, 0.52, 0.42)
	var sky: Sky = Sky.new()
	sky.sky_material = colours
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 1.0
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	return world_env


func _big_button(kind: AlbumIcon.Kind, min_size: Vector2) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = min_size
	var icon: AlbumIcon = AlbumIcon.new()
	icon.kind = kind
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(icon)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UiTokens.ACCENT_SUN
	style.set_corner_radius_all(int(min_size.x / 2.0))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)
	return button
