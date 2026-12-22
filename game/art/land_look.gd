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
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"map", field.masks())
	mat.set_shader_parameter(&"reach", field.reach)
	mat.set_shader_parameter(&"cells", float(field.side))
	return mat


## The streets, lawns, beach and cliffs of a shaped town.
static func town(land: HarbourLand) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/town_land.gdshader")
	for pair: Array in [
		["meadow", "meadow"],
		["asphalt", "asphalt"],
		["paving", "paving"],
		["dust", "road_dust"],
		["stones", "road_stones"]
	]:
		for map: String in ["albedo", "normal", "orm"]:
			mat.set_shader_parameter(
				StringName("%s_%s" % [pair[0], map]), RealMaterials.texture(pair[1], map + ".jpg")
			)
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"map", land.field.masks())
	mat.set_shader_parameter(&"street_map", land.street_map())
	mat.set_shader_parameter(&"reach", land.field.reach)
	mat.set_shader_parameter(&"cells", float(land.field.side))
	mat.set_shader_parameter(&"half_street", HarbourLand.STREET)
	mat.set_shader_parameter(&"crossings", land.crossings())
	return mat


## The sea along a shaped coast.
static func sea(surface: MeshInstance3D, land: HarbourLand) -> ShaderMaterial:
	var field: LandField = land.field
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/wide_sea.gdshader")
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"coast", field.masks())
	mat.set_shader_parameter(&"wide_coast", land.sea_map())
	var part: Rect2 = HarbourLand.SEA_MAP
	mat.set_shader_parameter(
		&"wide_part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y)
	)
	mat.set_shader_parameter(&"reach", field.reach)
	mat.set_shader_parameter(&"cells", float(field.side))
	surface.material_override = mat
	return mat


## The far fields: near the shaped ground they are the same meadow.
static func fields(home: float, downs: bool = false) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/far_land.gdshader")
	mat.set_shader_parameter(&"home", home)
	mat.set_shader_parameter(&"downs", 1.0 if downs else 0.0)
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	for map: String in ["albedo", "normal", "orm"]:
		mat.set_shader_parameter(StringName("meadow_" + map), RealMaterials.texture("meadow", map + ".jpg"))
	return mat


## Water on this mesh: a stream along its UV, or still.
static func wet(surface: MeshInstance3D, stream: bool) -> void:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/river.gdshader")
	mat.set_shader_parameter(&"dice", GroundLook.dice_image())
	mat.set_shader_parameter(&"ribbon", stream)
	mat.set_shader_parameter(&"flow", 0.55 if stream else 0.10)
	mat.set_shader_parameter(&"quiet", true)
	mat.set_shader_parameter(&"deep", Color(0.17, 0.21, 0.13) if stream else Color(0.10, 0.14, 0.09))
	mat.set_shader_parameter(&"shallow", Color(0.36, 0.38, 0.23) if stream else Color(0.21, 0.24, 0.13))
	mat.set_shader_parameter(&"clearness", 0.75 if stream else 0.45)
	surface.material_override = mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## The water breaks white only round these (x, z, radius).
static func foam(surface: MeshInstance3D, breaks: Array[Vector3]) -> void:
	var list: PackedVector3Array = PackedVector3Array(breaks)
	list.resize(mini(list.size(), 24))
	var mat: ShaderMaterial = surface.material_override
	mat.set_shader_parameter(&"break_count", list.size())
	list.resize(24)
	mat.set_shader_parameter(&"breaks", list)
