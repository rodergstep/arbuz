class_name PauseOverlay
extends CanvasLayer
## Pause is always available (Esc / P / Start), also over a learning card. A soft dim and one
## big play button; any click, Space or the pause key resumes. The only text is one small line for
## the parents: how to open their screen (settings, start over).

## Away this long (seconds) it pauses. Going to the whole screen, the Mac says "away" and "back" at once.
const AWAY: float = 0.4
const PLAY_SIZE: float = 260.0
const PARENT_HINT: String = "Для батьків: налаштування і нова гра — тримайте Ctrl + Shift + P 3 секунди"

## True while the pause screen is up; other always-processing UI (the learning card) waits.
static var active: bool = false
## The game was started to be played (boot.gd): it pauses when another program comes to the front. Dev tools
## run behind other windows and must not stop.
static var when_away: bool = false

var _root: Control
var _tree_was_paused: bool = false
var _behind: WorldStill
## For how long another program has been in front; below zero: none is.
var _away_for: float = -1.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	visible = false
	_build()


## A turned wooden button with a golden arrow over the softly blurred world; it breathes slowly.
func _build() -> void:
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
	_root.add_child(parent_hint())


## The small line at the bottom for the parents (also on the title screen).
static func parent_hint() -> Label:
	var hint: Label = Label.new()
	hint.text = PARENT_HINT
	hint.theme_type_variation = &"ParentText"
	hint.add_theme_color_override("font_color", UiTokens.BG_PAPER)
	hint.add_theme_color_override("font_outline_color", UiTokens.INK)
	hint.add_theme_constant_override("outline_size", 10)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 28)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hint


func set_paused(paused: bool) -> void:
	if paused == visible:
		return
	if paused:
		_tree_was_paused = get_tree().paused
		get_tree().paused = true
		Speech.hold(true)
		VoiceListener.cancel()
		_behind.freeze()
	else:
		_behind.thaw()
		Speech.hold(false)
		get_tree().paused = _tree_was_paused
	visible = paused
	active = paused
	EventLog.log_event(&"pause" if paused else &"resume")


## He clicked or switched to something else: the game waits, and nothing talks or listens meanwhile.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away_for = 0.0
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away_for = -1.0


func _process(delta: float) -> void:
	if _away_for < 0.0:
		return
	# One long frame (a town being built) is not a long time away.
	_away_for += minf(delta, 0.05)
	if _away_for < AWAY:
		return
	_away_for = -1.0
	# (Without input the title or the parent's screen is up, and the game waits already.)
	if when_away and is_processing_input():
		set_paused(true)


func _input(event: InputEvent) -> void:
	# The P of the parents' Ctrl + Shift + P neither pauses nor resumes: that is the ParentGate's.
	if event is InputEventKey and event.ctrl_pressed and event.shift_pressed:
		return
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
