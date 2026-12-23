class_name TitleScreen
extends CanvasLayer
## The beginning: his town alive behind, Tygrytsa waves at him, one big play button. The button, a click
## anywhere, Space, Enter or the pad's button plays. While he does nothing she asks again and the
## button grows livelier. The name and the line at the bottom are for the parents.

signal played

const PLAY_SIZE: float = 270.0
## The wooden sign with the game's name, in pixels at 1280x720.
const SIGN: Vector2 = Vector2(608, 120)
## A click that comes with the opening of the app is not his.
const DEAF: float = 0.6
## Seconds until she first asks, then asks again (nobody is nagged after that; the button goes on).
const ASKS: Array[float] = [1.4, 16.0, 40.0]
const WAVES_EVERY: float = 6.5

var _friend: Companion
var _button: BigButton
var _light: TextureRect
var _breath: Tween
var _age: float = 0.0
var _asked: int = 0
var _next_wave: float = 0.5
var _done: bool = false


func setup(friend: Companion) -> void:
	_friend = friend


func _ready() -> void:
	layer = 7
	var page: Control = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.gui_input.connect(_on_page_input)
	add_child(page)
	page.add_child(_make_sign())
	var place: Control = Control.new()
	place.anchor_left = 0.76
	place.anchor_right = 0.76
	place.anchor_top = 0.56
	place.anchor_bottom = 0.56
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(place)
	_light = TextureRect.new()
	_light.texture = preload("res://assets/ui/goal_light.png")
	_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_light.size = Vector2.ONE * PLAY_SIZE * 1.9
	_light.position = -_light.size / 2.0
	_light.pivot_offset = _light.size / 2.0
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.modulate.a = 0.0
	place.add_child(_light)
	_button = BigButton.make(preload("res://assets/ui/button_play.png"), PLAY_SIZE)
	_button.focus_mode = Control.FOCUS_NONE  # There is nothing else to choose: the keys work anyway.
	_button.position = -Vector2.ONE * PLAY_SIZE / 2.0
	_button.pivot_offset = Vector2.ONE * PLAY_SIZE / 2.0
	_button.pressed.connect(_play)
	place.add_child(_button)
	page.add_child(PauseOverlay.parent_hint())
	_breathe(1.04)
	EventLog.log_event(&"title_open")


func _make_sign() -> Control:
	var board: TextureRect = TextureRect.new()
	board.texture = preload("res://assets/ui/title_sign.png")
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.anchor_left = 0.5
	board.anchor_right = 0.5
	board.offset_left = -SIGN.x / 2.0
	board.offset_right = SIGN.x / 2.0
	board.offset_top = 24.0
	board.offset_bottom = 24.0 + SIGN.y
	return board


func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if _age >= _next_wave:
		_next_wave = _age + WAVES_EVERY
		_friend.greet()
	if _asked < ASKS.size() and _age >= ASKS[_asked]:
		_ask()


func _ask() -> void:
	_asked += 1
	Speech.line("title:play")
	if _asked > 1:
		_breathe(1.04 + 0.03 * _asked)
		create_tween().tween_property(_light, "modulate:a", 0.4 * _asked - 0.2, 1.0)


func _breathe(most: float) -> void:
	if _breath != null:
		_breath.kill()
	_breath = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_breath.tween_property(_button, "scale", Vector2.ONE * most, 1.1)
	_breath.tween_property(_button, "scale", Vector2.ONE, 1.1)


func _on_page_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		Sfx.play(&"pop")
		_play()


func _unhandled_input(event: InputEvent) -> void:
	if _done or event.is_echo():
		return
	for action: StringName in [&"use", &"jump", &"ui_accept"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			Sfx.play(&"pop")
			_play()
			return


func _play() -> void:
	if _done or _age < DEAF:
		return
	_done = true
	EventLog.log_event(&"title_play", {"seconds": snappedf(_age, 0.1)})
	played.emit()


## Fades away; the town is his.
func close() -> void:
	_done = true
	_breath.kill()
	for thing: Node in get_children():
		if thing is Control:
			(thing as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			create_tween().tween_property(thing, "modulate:a", 0.0, UiTokens.MOTION_TRANSITION)
	_button.disabled = true
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_callback(queue_free).set_delay(UiTokens.MOTION_TRANSITION)
