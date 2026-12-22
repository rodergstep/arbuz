class_name MicBubble
extends Control
## "Your turn!" sign on the learning card while it listens: a microphone in a ring
## that fills with his voice, so he sees that the game hears him. No text.
## It always keeps its place in the layout and only draws while `shown`, so the text around it
## never jumps when it appears or goes away (playtest bug).

const SIZE: float = 116.0
const PICTURE: Texture2D = preload("res://assets/ui/microphone.png")

var shown: bool = false:
	set(value):
		shown = value
		queue_redraw()
var _level: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	VoiceListener.level_changed.connect(func(level: float) -> void: _level = level)


func _process(_delta: float) -> void:
	if shown:
		queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var c: Vector2 = size / 2.0
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)
	var grow: float = clampf(_level / VoiceListener.threshold() - 0.3, 0.0, 1.0)
	draw_circle(c, SIZE * (0.42 + 0.04 * pulse), Color(UiTokens.ACCENT_SUN, 0.28), true, -1.0, true)
	draw_circle(c, SIZE * 0.40, Color(1.0, 0.98, 0.92), true, -1.0, true)
	draw_arc(c, SIZE * 0.40, 0.0, TAU, 64, Color(0.55, 0.40, 0.24), 5.0, true)
	if grow > 0.02:
		var half: float = PI * grow
		draw_arc(c, SIZE * 0.40, PI / 2.0 - half, PI / 2.0 + half, 64, UiTokens.ACCENT_SUN, 10.0, true)
	var side: Vector2 = Vector2.ONE * SIZE * (0.66 + 0.08 * grow)
	draw_texture_rect(PICTURE, Rect2(c - side / 2.0, side), false)
