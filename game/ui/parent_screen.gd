class_name ParentScreen
extends CanvasLayer
## Parent-only settings behind the ParentGate. Text is allowed here (parents read Ukrainian): session
## length, volume, music, microphone, camera, "play 15 more minutes" after the goodbye, "start over" and quit.

signal closed
signal extend_requested
## True: the camera follows behind him; false: it always looks north.
signal camera_switched(behind: bool)

const PANEL_SIZE: Vector2 = Vector2(1180, 660)
const LENGTHS: Array[int] = [10, 15, 20, 30]

const START_OVER: String = "Почати гру спочатку"
const START_OVER_SURE: String = "Точно? Натисніть ще раз"
const START_OVER_FAILED: String = "Не вдалося зберегти копію"

## True while it is up; what plays by itself underneath (the journey map) waits.
static var active: bool = false

var _length_buttons: Array[Button] = []
var _volume_label: Label
var _mic_button: Button
var _music_button: Button
var _camera_button: Button
var _start_over: Button
var _behind: WorldStill


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_behind = WorldStill.new()
	add_child(_behind)
	var center: CenterContainer = panel(self)
	# Two columns so everything fits on one screen: settings on the left, actions on the right.
	var page: VBoxContainer = VBoxContainer.new()
	page.add_theme_constant_override("separation", 20)
	center.add_child(page)
	page.add_child(_text("Для батьків", UiTokens.SIZE_SUBTITLE))
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 60)
	page.add_child(columns)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	columns.add_child(box)
	var actions: VBoxContainer = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 18)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(actions)
	box.add_child(_text("Тривалість гри, хвилин", UiTokens.SIZE_BODY))
	var lengths: HBoxContainer = HBoxContainer.new()
	lengths.add_theme_constant_override("separation", 16)
	box.add_child(lengths)
	for minutes: int in LENGTHS:
		var b: Button = _button(str(minutes))
		b.toggle_mode = true
		b.pressed.connect(_set_length.bind(minutes))
		lengths.add_child(b)
		_length_buttons.append(b)
	box.add_child(_text("Гучність", UiTokens.SIZE_BODY))
	var volume: HBoxContainer = HBoxContainer.new()
	volume.add_theme_constant_override("separation", 16)
	box.add_child(volume)
	var down: Button = _button("−")
	down.pressed.connect(_change_volume.bind(-0.1))
	volume.add_child(down)
	_volume_label = _text("", UiTokens.SIZE_BODY)
	_volume_label.custom_minimum_size.x = 120
	volume.add_child(_volume_label)
	var up: Button = _button("+")
	up.pressed.connect(_change_volume.bind(0.1))
	volume.add_child(up)
	_music_button = _button("")
	_music_button.toggle_mode = true
	_music_button.toggled.connect(_set_music)
	volume.add_child(_music_button)
	box.add_child(_text("Мікрофон (лише гучність, нічого не записується)", UiTokens.SIZE_BODY))
	_mic_button = _button("")
	_mic_button.toggle_mode = true
	_mic_button.toggled.connect(_set_microphone)
	var last: HBoxContainer = HBoxContainer.new()
	last.add_theme_constant_override("separation", 16)
	box.add_child(last)
	last.add_child(_mic_button)
	_camera_button = _button("")
	_camera_button.toggle_mode = true
	_camera_button.toggled.connect(_set_camera)
	last.add_child(_camera_button)
	var progress: ProgressView = ProgressView.new()
	add_child(progress)
	var progress_button: Button = _button("Прогрес: слова")
	progress_button.pressed.connect(progress.open)
	actions.add_child(progress_button)
	var extend: Button = _button("Грати ще 15 хвилин")
	extend.pressed.connect(func() -> void: extend_requested.emit())
	actions.add_child(extend)
	# Start the game from the very beginning: pressed twice (the first press asks to confirm).
	_start_over = _button(START_OVER)
	_start_over.pressed.connect(_on_start_over)
	actions.add_child(_start_over)
	var close_button: Button = _button("Закрити")
	close_button.pressed.connect(close)
	actions.add_child(close_button)
	# The game fills the whole screen: there is no window to close.
	var quit: Button = _button("Вийти з гри")
	quit.pressed.connect(func() -> void: get_tree().quit())
	actions.add_child(quit)
	visible = false
	active = false


## The wooden frame with paper that the parents' screens stand on; returns the place for the contents.
static func panel(screen: CanvasLayer) -> CenterContainer:
	var middle: CenterContainer = CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(middle)
	var board: Panel = Panel.new()
	board.theme_type_variation = &"ParentPanel"
	board.custom_minimum_size = PANEL_SIZE
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	middle.add_child(board)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.add_child(center)
	return center


func _on_start_over() -> void:
	if _start_over.text != START_OVER_SURE:
		_start_over.text = START_OVER_SURE
		return
	if not SaveSystem.start_over():
		_start_over.text = START_OVER_FAILED
		return
	Speech.stop()
	Speech.hold(false)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://game/boot.tscn")


func open() -> void:
	_start_over.text = START_OVER  # A first press from an earlier visit doesn't count.
	_refresh()
	visible = true
	active = true
	_behind.freeze()
	_length_buttons[maxi(0, LENGTHS.find(int(SaveSystem.settings["session_minutes"])))].grab_focus()


func close() -> void:
	visible = false
	active = false
	_behind.thaw()
	closed.emit()


func _set_length(minutes: int) -> void:
	SaveSystem.settings["session_minutes"] = minutes
	SaveSystem.save_now()
	_refresh()


func _change_volume(step: float) -> void:
	var v: float = clampf(float(SaveSystem.settings["volume"]) + step, 0.0, 1.0)
	SaveSystem.settings["volume"] = snappedf(v, 0.05)
	SaveSystem.save_now()
	Speech.apply_volume()
	_refresh()


func _set_microphone(on: bool) -> void:
	SaveSystem.settings["microphone"] = on
	SaveSystem.save_now()
	if not on:
		VoiceListener.cancel()
	_refresh()


func _set_music(on: bool) -> void:
	SaveSystem.settings["music"] = on
	SaveSystem.save_now()
	_refresh()


func _set_camera(behind: bool) -> void:
	SaveSystem.settings[TurningCamera.SETTING] = behind
	SaveSystem.save_now()
	camera_switched.emit(behind)
	_refresh()


func _refresh() -> void:
	_camera_button.set_pressed_no_signal(PlayCamera.turning)
	_camera_button.text = "Камера: за ним" if PlayCamera.turning else "Камера: збоку"
	var current: int = int(SaveSystem.settings["session_minutes"])
	for i: int in LENGTHS.size():
		_length_buttons[i].button_pressed = LENGTHS[i] == current
	var mic: bool = bool(SaveSystem.settings.get("microphone", true))
	_mic_button.set_pressed_no_signal(mic)
	_mic_button.text = "Увімкнено" if mic else "Вимкнено"
	var music: bool = bool(SaveSystem.settings.get("music", true))
	_music_button.set_pressed_no_signal(music)
	_music_button.text = "Музика: так" if music else "Музика: ні"
	_volume_label.text = "%d%%" % roundi(float(SaveSystem.settings["volume"]) * 100.0)


func _text(text: String, size: int) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = &"ParentTitle" if size == UiTokens.SIZE_SUBTITLE else &"ParentText"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _button(text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 72)
	b.theme_type_variation = &"ParentButton"
	return b
