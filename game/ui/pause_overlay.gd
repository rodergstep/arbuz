class_name PauseOverlay
extends CanvasLayer
## Pause is always available (Esc / P / Start), also over a learning card. A soft dim and one
## big play button; any click, Space or the pause key resumes. No text.

const PLAY_SIZE: float = 260.0

## True while the pause screen is up; other always-processing UI (the learning card) waits.
static var active: bool = false

var _root: Control
var _tree_was_paused: bool = false
var _behind: WorldStill


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	visible = false
	if UiTokens.crafted:
		_build_crafted()
		return
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.12, 0.2, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var play: Polygon2D = Polygon2D.new()
	play.color = Color(1.0, 0.96, 0.88)
	play.polygon = PackedVector2Array([Vector2(-60, -80), Vector2(90, 0), Vector2(-60, 80)])
	_root.add_child(play)
	var to_middle: Callable = func() -> void: play.position = _root.size / 2.0
	_root.resized.connect(to_middle)
	to_middle.call()


## A turned wooden button with a golden arrow over the softly blurred world; it breathes slowly.
func _build_crafted() -> void:
	_behind = WorldStill.new()
	_root.add_child(_behind)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var play: TextureRect = TextureRect.new()
	play.texture = load("res://assets/ui/button_play.png")
	play.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play.custom_minimum_size = Vector2.ONE * PLAY_SIZE
	play.pivot_offset = Vector2.ONE * PLAY_SIZE / 2.0
	play.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(play)
	var breath: Tween = play.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breath.tween_property(play, "scale", Vector2.ONE * 1.05, 1.1)
	breath.tween_property(play, "scale", Vector2.ONE, 1.1)


func toggle() -> void:
	set_paused(not visible)


func set_paused(paused: bool) -> void:
	if paused == visible:
		return
	if paused:
		_tree_was_paused = get_tree().paused
		get_tree().paused = true
		Speech.stop()
		if _behind != null:
			_behind.freeze()
	else:
		if _behind != null:
			_behind.thaw()
		get_tree().paused = _tree_was_paused
	visible = paused
	active = paused
	EventLog.log_event(&"pause" if paused else &"resume")


func _input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed(&"pause"):
			get_viewport().set_input_as_handled()
			set_paused(true)
		return
	var resume: bool = event.is_action_pressed(&"use") or event.is_action_pressed(&"pause")
	resume = resume or (event is InputEventMouseButton and event.pressed)
	if resume:
		get_viewport().set_input_as_handled()
		set_paused(false)
