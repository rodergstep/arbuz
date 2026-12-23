class_name TownScreens
extends Node
## Everything that lies over the town: pause, the album, the journey map, the rest timer, the parent's
## screen behind its gate, and the soft fade when a town opens or closes.

const FADE_LAYER: int = 8

var pause: PauseOverlay
var session: SessionTimer
var parent_screen: ParentScreen
var map: JourneyMap
## True while the town still fades in.
var fading: bool = false
var _learning: LearningDirector
var _title: TitleScreen
## Not on the title screen, but from Play on, also while the map shows the way first.
var _can_pause: bool = true
var _album: Album
var _was_paused: bool = false


func setup(learning: LearningDirector) -> void:
	_learning = learning
	pause = PauseOverlay.new()
	add_child(pause)
	_album = Album.new()  # The book button in the corner; it hides behind cards.
	add_child(_album)
	learning.card.opened.connect(_album.show_button.bind(false))
	learning.card.closed.connect(_album.show_button.bind(true).unbind(2))
	map = JourneyMap.new()  # Its button is in the other corner. Album and map hide each other's button.
	add_child(map)
	learning.card.opened.connect(map.show_button.bind(false))
	learning.card.closed.connect(map.show_button.bind(true).unbind(2))
	_album.opened.connect(map.show_button.bind(false))
	_album.closed.connect(map.show_button.bind(true))
	map.opened.connect(_album.show_button.bind(false))
	map.closed.connect(_album.show_button.bind(true))
	session = SessionTimer.new()
	session.learning = learning
	add_child(session)
	parent_screen = ParentScreen.new()
	add_child(parent_screen)
	parent_screen.closed.connect(_on_parent_closed)
	parent_screen.extend_requested.connect(_on_extend)
	var gate: ParentGate = ParentGate.new()
	add_child(gate)
	gate.unlocked.connect(_on_gate_unlocked)


func _on_gate_unlocked() -> void:
	if parent_screen.visible:
		return
	# The pause screen promises the parent's screen, and would take its first click: close it first.
	var from_pause: bool = pause.visible
	pause.set_paused(false)
	# Over a learning card the parent gate is the parent's override: close the card, and only that
	# unless the parent came from the pause screen.
	if _learning.is_open():
		_learning.card.parent_close()
		if not from_pause:
			return
	ParentScreen.active = true  # From now on, so the map can't close in the two frames below.
	_was_paused = get_tree().paused
	get_tree().paused = true
	pause.set_process_input(false)
	Speech.hold(true)
	await get_tree().process_frame  # One drawn frame without the pause screen, for the still behind.
	await get_tree().process_frame
	parent_screen.open()


func _on_parent_closed() -> void:
	pause.set_process_input(_can_pause)
	Speech.hold(false)
	session.refresh_limit()
	get_tree().paused = _was_paused or session.visible
	_was_paused = false


func _on_extend() -> void:
	_was_paused = map.is_open  # The game still waits behind the map.
	session.extend()
	parent_screen.close()


## The title screen instead of everything else: no album, no pause, and the rest timer doesn't run.
func open_title(friend: Companion) -> TitleScreen:
	_title = TitleScreen.new()
	_title.setup(friend)
	add_child(_title)
	_show_play_things(false)
	_allow_pause(false)
	_title.played.connect(_allow_pause.bind(true))
	return _title


func close_title() -> void:
	_title.close()
	_title = null
	_show_play_things(true)


func _show_play_things(on: bool) -> void:
	_album.show_button(on)
	map.show_button(on)
	session.process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_DISABLED


func _allow_pause(on: bool) -> void:
	_can_pause = on
	pause.set_process_input(on)


func fade_in() -> void:
	var cover: ColorRect = _cover(1.0)
	fading = true
	var tween: Tween = create_tween()
	tween.tween_property(cover, "color:a", 0.0, 1.5)
	tween.tween_callback(func() -> void: fading = false)
	tween.tween_callback(cover.get_parent().queue_free)


## The screen stays covered: the next town opens behind it.
func fade_out() -> void:
	await create_tween().tween_property(_cover(0.0), "color:a", 1.0, 1.2).finished


func _cover(alpha: float) -> ColorRect:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = FADE_LAYER
	var rect: ColorRect = ColorRect.new()
	rect.color = Color(UiTokens.BG_SKY, alpha)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	add_child(layer)
	return rect
