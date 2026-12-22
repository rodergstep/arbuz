class_name BigButton
extends Button
## The child's button: a picture of a real thing, no text. It lifts a little under the pointer or
## the focus, squashes when pressed and springs back, and always answers with a sound.

const TARGET: Vector2 = Vector2(136, 136)
const LIFT: Vector2 = Vector2(1.08, 1.08)
const SQUASH: Vector2 = Vector2(0.94, 0.94)
const TAP_SECONDS: float = 0.12

var _picture: TextureRect
var _tween: Tween


static func make(picture: Texture2D, side: float = TARGET.x) -> BigButton:
	var button: BigButton = BigButton.new()
	button.theme_type_variation = &"BigButton"
	button.custom_minimum_size = Vector2.ONE * side
	button.size = Vector2.ONE * side
	button._picture = TextureRect.new()
	button._picture.texture = picture
	button._picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	button._picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button._picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button._picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button._picture.size = Vector2.ONE * side
	button._picture.pivot_offset = Vector2.ONE * side / 2.0
	button.add_child(button._picture)
	return button


## Puts a live picture behind the button's own (a frame that is open in the middle); it moves with it.
func put_behind(thing: Control) -> void:
	thing.show_behind_parent = true
	_picture.add_child(thing)


func _ready() -> void:
	mouse_entered.connect(_settle)
	mouse_exited.connect(_settle)
	focus_entered.connect(_settle)
	focus_exited.connect(_settle)
	button_up.connect(_settle)
	visibility_changed.connect(_settle)
	button_down.connect(_press)


func _press() -> void:
	Sfx.play(&"pop")
	_scale_to(SQUASH, Tween.TRANS_QUAD, TAP_SECONDS * 0.5)


func _settle() -> void:
	var lifted: bool = is_visible_in_tree() and (is_hovered() or has_focus())
	_scale_to(LIFT if lifted else Vector2.ONE, Tween.TRANS_BACK, TAP_SECONDS * 2.0)


func _scale_to(target: Vector2, curve: Tween.TransitionType, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	if not is_inside_tree():
		_picture.scale = target
		return
	_tween = create_tween()
	_tween.tween_property(_picture, "scale", target, seconds).set_trans(curve).set_ease(Tween.EASE_OUT)
