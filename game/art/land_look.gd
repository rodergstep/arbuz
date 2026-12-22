class_name LandLook
extends RefCounted
## Materials of a shaped land: its ground, the far fields and the water.


static func ground(field: LandField) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/land.gdshader")
	for pair: Array in [["meadow", "meadow"], ["dust", "road_dust"], ["stones", "road_stones"]]:
		for map: String in ["albedo", "normal", "orm"]:
			mat.set_shader_parameter(
				StringName("%s_%s" % [pair[0], map]), RealMaterials.texture(pair[1], map + ".jpg")
			)
	mat.set_shader_parameter(&"dice", RealVillage.dice_image())
	mat.set_shader_parameter(&"map", field.masks())
	mat.set_shader_parameter(&"reach", field.reach)
	mat.set_shader_parameter(&"cells", float(field.side))
	return mat


static func fields(home: float) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/fields.gdshader")
	mat.set_shader_parameter(&"home", home)
	return mat


## Water on this mesh: a stream along its UV, or still.
static func wet(surface: MeshInstance3D, stream: bool) -> void:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = RealRiver.WATER
	mat.set_shader_parameter(&"dice", RealVillage.dice_image())
	mat.set_shader_parameter(&"ribbon", stream)
	mat.set_shader_parameter(&"flow", 0.55 if stream else 0.10)
	surface.material_override = mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
