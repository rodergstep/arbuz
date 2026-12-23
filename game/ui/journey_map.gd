class_name JourneyMap
extends CanvasLayer
## The map of his journey (roadmap step 20): a play mat with the game's houses as toys. Finished places
## are painted and have a gold star, the next one glows, the others wait in bare wood. His own car
## stands where he is. The road is sewn on when something new is finished; then he clicks the light and
## the car drives there.
## Two ways in: the button in the corner (a cross closes it) and travel(), when a chapter ends or the game
## starts. There he goes on by clicking the light; if he doesn't, Tygrytsa says it again and at last
## the car drives by itself. The game waits behind it.

signal opened
## The map is gone; the game goes on.
signal closed

const SIZE: Vector2 = Vector2(1180, 640)
## No child target closer to the screen edge (design system).
const EDGE: float = 64.0
## The hint ladder: seconds without an answer until each step (design system).
const HINTS: Array[float] = [15.0, 25.0, 35.0]
const DRIVE_SECONDS: float = 1.8
const SEW_SECONDS: float = 1.4
const STAR_SECONDS: float = 0.7

var is_open: bool = false
## It opens by itself in a moment: until then there is no button.
var coming: bool = false:
	set(value):
		coming = value
		show_button(not coming)

## Held from the start: reading them from the disk when the map opens stops the picture for a moment.
var _pictures: Array[Texture2D] = [preload("res://assets/ui/map/board.png")]
var _map_button: BigButton
var _page: Control
var _board: Control
var _cross: BigButton
var _behind: WorldStill
var _road: MapRoad
var _car: MapCar
var _places: Array[MapPlace] = []
## Where the car is on the road, counted in places.
var _car_at: float = 0.0
var _car_tween: Tween
var _sewing: Tween
var _next: int = 0
var _leaving: bool = false
var _was_paused: bool = false
var _idle: float = 0.0
var _hints: int = 0
## Raised each time the map opens or he leaves: an older show in progress then stops.
var _show: int = 0


func _ready() -> void:
	layer = 8  # Over the title screen, under the pause screen.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_map_button = BigButton.make(preload("res://assets/ui/map/button.png"))
	_map_button.position = Vector2(EDGE, EDGE)
	_map_button.pressed.connect(open)
	add_child(_map_button)
	for place: Array in Journey.PLACES:
		for look: String in ["", "_wood"]:
			_pictures.append(load("res://assets/ui/map/%s%s.png" % [place[0], look]))
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.visible = false
	add_child(_page)
	_behind = WorldStill.new()
	_page.add_child(_behind)
	var shield: Control = Control.new()  # No click goes past the map into the world.
	shield.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(shield)
	_board = Control.new()
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_board.offset_left = -SIZE.x / 2.0
	_board.offset_top = -SIZE.y / 2.0
	_board.offset_right = SIZE.x / 2.0
	_board.offset_bottom = SIZE.y / 2.0
	_board.pivot_offset = SIZE / 2.0
	_page.add_child(_board)
	_cross = BigButton.make(load("res://assets/ui/button_close.png"))
	_cross.position = Vector2(EDGE, EDGE)
	_cross.pressed.connect(close)
	_page.add_child(_cross)


## Started over while it is shown: an older show doesn't go on talking in the new game.
func _exit_tree() -> void:
	_show += 1


## The button steps aside while something else owns the screen.
func show_button(on: bool) -> void:
	_map_button.visible = on and not is_open and not coming


## From the button in the corner: he looks, and closes it or drives on.
func open() -> void:
	if is_open or get_tree().paused:
		return
	_open(true)
	Speech.line("map:open", null, true)
	_present()


## The way on, at the start and after a chapter: only the light leads out of it.
func travel() -> void:
	if is_open:
		return
	coming = false
	_open(false)
	_present()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_show += 1
	Sfx.play(&"page")
	_page.visible = false
	_behind.thaw()
	_map_button.visible = true
	for child: Node in _board.get_children():
		child.queue_free()
	_places.clear()
	get_tree().paused = _was_paused
	EventLog.log_event(&"map_close")
	closed.emit()


func _open(by_button: bool) -> void:
	is_open = true
	_leaving = false
	_show += 1
	_was_paused = get_tree().paused
	get_tree().paused = true
	_map_button.visible = false
	_cross.visible = by_button
	_next = Journey.next()
	_lay_out()
	_page.visible = true
	_behind.freeze()
	_board.scale = Vector2.ONE * 0.94
	_board.modulate.a = 0.0
	var appear: Tween = _board.create_tween().set_parallel()
	appear.tween_property(_board, "modulate:a", 1.0, UiTokens.MOTION_TRANSITION)
	(
		appear
		. tween_property(_board, "scale", Vector2.ONE, UiTokens.MOTION_TRANSITION)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	# Arrows and the pad start on the place to go to; the ring shows from the first key press.
	_places[_next].grab_focus(true)
	_wake()
	Sfx.play(&"page")
	EventLog.log_event(&"map_open", {"next": String(Journey.PLACES[_next][0]), "button": by_button})
	opened.emit()


## Everything as he last saw it: what is new since then comes in _present().
func _lay_out() -> void:
	var mat: TextureRect = TextureRect.new()
	mat.texture = _pictures[0]
	mat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mat.size = SIZE
	mat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(mat)
	_road = MapRoad.new()
	_board.add_child(_road)
	var seen: int = 0
	for i: int in Journey.PLACES.size():
		var place: MapPlace = MapPlace.at(i)
		_places.append(place)
		_board.add_child(place.light)
		var star: bool = Journey.is_done(i) and Journey.has_star(i)
		if star:
			seen = i + 1
		place.show_state(star or i <= seen, star)
		place.pressed.connect(_on_place.bind(place))
	# The nearer ones stand in front of the farther ones.
	var from_far: Array[MapPlace] = _places.duplicate()
	from_far.sort_custom(func(a: MapPlace, b: MapPlace) -> bool: return a.position.y < b.position.y)
	for place: MapPlace in from_far:
		_board.add_child(place)
	_road.sewn = mini(seen, _next)
	_car = MapCar.new()
	_board.add_child(_car)
	_put_car(_road.sewn)  # He drove as far as the thread goes.


## The stars he hasn't seen yet land one by one, the road grows, and the next place gets its colours.
func _present() -> void:
	var show_now: int = _show
	await _pause(UiTokens.MOTION_TRANSITION + 0.2)
	var said: bool = false
	for i: int in Journey.PLACES.size():
		if _show != show_now:
			return
		if not Journey.is_done(i) or Journey.has_star(i):
			continue
		_places[i].land_star(STAR_SECONDS)
		Journey.give_star(i)
		Sfx.play(&"chime")
		if not said:
			Speech.line("map:star")
			said = true
		await _pause(STAR_SECONDS + 0.2)
		if _show != show_now or i + 1 >= _places.size():
			continue
		_sewing = _board.create_tween()
		_sewing.tween_property(_road, "sewn", float(i + 1), SEW_SECONDS)
		_drive_car(float(i), SEW_SECONDS)
		await _pause(SEW_SECONDS)
		if _show != show_now:
			return
		_places[i + 1].paint(0.6)
		Sfx.play(&"pop")
		await _pause(0.5)
	if _show != show_now:
		return
	_places[_next].call_him(1)
	_say_where()
	_wake()


func _say_where() -> void:
	Speech.line("map:all" if Journey.all_done() else "map:to_%s" % Journey.PLACES[_next][0])


func _on_place(place: MapPlace) -> void:
	_wake()
	if _leaving:
		return
	if place.index == _next:
		_leave()
	elif Journey.is_done(place.index):
		place.hop()
		Speech.line("map:%s" % Journey.PLACES[place.index][0], null, true)
	else:
		place.wiggle()
		Speech.line("map:later", null, true)


## The car drives to the light, and the game goes on there.
func _leave() -> void:
	_leaving = true
	_show += 1
	var show_now: int = _show
	EventLog.log_event(&"map_go", {"to": String(Journey.PLACES[_next][0]), "hints": _hints})
	# He was quicker than the show: everything is as it will be.
	for i: int in _next + 1:
		if Journey.is_done(i):
			Journey.give_star(i)
		_places[i].show_state(true, Journey.is_done(i))
	if _sewing != null:
		_sewing.kill()
	_road.sewn = float(_next)
	_places[_next].call_him(0)
	_places[_next].hop()
	Sfx.play(&"chime")
	if _car_at < float(_next):
		_drive_car(float(_next), DRIVE_SECONDS)
		await _pause(DRIVE_SECONDS)
	await _pause(0.3)
	if _show == show_now:
		close()


func _put_car(places: float) -> void:
	_car_at = places
	_car.position = _road.point(places)
	_car.face(_road.heading(places))


func _drive_car(to: float, seconds: float) -> void:
	if _car_tween != null:
		_car_tween.kill()
	if to <= _car_at:
		return
	_car_tween = _car.create_tween()
	_car_tween.tween_method(_put_car, _car_at, to, seconds).set_trans(Tween.TRANS_SINE)


## Any answer of his starts the hints again.
func _wake() -> void:
	_idle = 0.0
	if _hints > 0 and not _leaving:
		_places[_next].call_him(1)
	_hints = 0


func _input(event: InputEvent) -> void:
	if is_open and not _is_covered() and event.is_pressed():
		_wake()


func _process(delta: float) -> void:
	if not is_open or _leaving or _is_covered() or Speech.is_speaking():
		return
	_idle += delta
	if _hints < HINTS.size() and _idle >= HINTS[_hints]:
		_hints += 1
		if _hints == HINTS.size():
			_leave()
			return
		_places[_next].call_him(_hints + 1)
		_say_where()


## The pause screen or the parents' screen is up: the map stands still under it.
func _is_covered() -> bool:
	return PauseOverlay.active or ParentScreen.active


## Waits, and longer while another screen covers the map.
func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout
	while is_inside_tree() and _is_covered():
		await get_tree().process_frame
