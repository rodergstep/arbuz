class_name WorldStill
extends TextureRect
## What stands behind a screen: one small blurred still of the world. Meanwhile the live world isn't
## drawn, so the Mac draws one picture instead of two.

const BLUR: Shader = preload("res://game/ui/blur_behind.gdshader")

var _blur: ShaderMaterial = ShaderMaterial.new()
var _world_was_off: bool = false
var _frozen: bool = false


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_blur.shader = BLUR
	material = _blur
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	thaw()


## Takes the still and fades the blur in.
func freeze() -> void:
	if _frozen:
		return
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	image.resize(640, 640 * image.get_height() / image.get_width(), Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RGB8)
	image.generate_mipmaps()
	texture = ImageTexture.create_from_image(image)
	_world_was_off = get_viewport().disable_3d
	get_viewport().disable_3d = true
	_frozen = true
	_blur.set_shader_parameter(&"amount", 0.0)
	create_tween().tween_property(_blur, "shader_parameter/amount", 1.0, UiTokens.MOTION_TRANSITION)


func thaw() -> void:
	if not _frozen:
		return
	_frozen = false
	texture = null
	get_viewport().disable_3d = _world_was_off
