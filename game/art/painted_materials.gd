class_name PaintedMaterials
extends RefCounted
## Makes materials for the shared painted look (game/art/painted.gdshader). One shader, many
## colours: Godot batches them well, and the look stays consistent across every model.

const SHADER: Shader = preload("res://game/art/painted.gdshader")

const REAL_SHADER: Shader = preload("res://game/art/real_prop.gdshader")

## True while a town in the realistic look is being built and played (set by the town): the same
## colours and images then get natural light instead of the toon bands.
static var realistic: bool = false
static var _cache: Dictionary[String, ShaderMaterial] = {}


static func make(
	color: Color, sway: float = 0.0, variation: float = 0.0, detail: float = 0.0
) -> ShaderMaterial:
	var key: String = "%s|%s|%s|%s|%s" % [color.to_html(), sway, variation, detail, realistic]
	if _cache.has(key):
		return _cache[key]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = REAL_SHADER if realistic else SHADER
	mat.set_shader_parameter(&"base_color", color)
	mat.set_shader_parameter(&"sway", sway)
	mat.set_shader_parameter(&"variation", variation)
	mat.set_shader_parameter(&"detail", detail)
	_cache[key] = mat
	return mat


## The painted look with a hand-painted image instead of a flat colour (the characters' fur and skin).
static func make_textured(texture: Texture2D, sway: float = 0.0) -> ShaderMaterial:
	var key: String = "tex|%s|%s|%s" % [texture.get_instance_id(), sway, realistic]
	if _cache.has(key):
		return _cache[key]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = REAL_SHADER if realistic else SHADER
	mat.set_shader_parameter(&"albedo_tex", texture)
	mat.set_shader_parameter(&"tex_mix", 1.0)
	mat.set_shader_parameter(&"sway", sway)
	_cache[key] = mat
	return mat


## River water (game/art/water.gdshader): one shared material for every river segment.
static func water() -> ShaderMaterial:
	if _cache.has("water"):
		return _cache["water"]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/water.gdshader")
	_cache["water"] = mat
	return mat
