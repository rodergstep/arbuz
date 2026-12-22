class_name RealMaterials
extends RefCounted
## The realistic look's materials: scanned CC0 sets (albedo, normal, ORM) shared by every model in
## assets/models/village. Those files carry only material names; bind() puts the real ones on.

const MATERIALS_DIR: String = "res://assets/materials"
const MODELS_DIR: String = "res://assets/models/village"
## Older models that have a realistic version: where a realistic town asks for the left one, it gets
## the right one (same place, same collision).
const REPLACES: Dictionary[String, String] = {
	"hata": "hata",
	"tree": "tree_a",
	"oak": "tree_b",
	"cherry_tree": "tree_a",
	"willow": "tree_b",
	"poplar": "poplar",
	"fence": "wattle_far",
	"pot_fence": "wattle",
	"poppies": "poppies",
	"haystack": "haystack",
	"bush": "bush",
	"hedge": "bush",
	"hen": "hen",
	"well": "well",
	"tractor": "tractor",
	"car_own": "car",
	"sunflower": "sunflower",
	"gate": "gate",
	"zhuravel": "zhuravel",
	"pumpkin": "pumpkin",
	"wheat": "wheat",
	"stork_nest": "stork_nest",
	"reeds": "reeds",
	"bank_stones": "bank_stones",
}
## The English town's models: they wait together for the parent's yes (`english`).
const ENGLISH: Dictionary[String, String] = {
	"bakery": "bakery",
	"cafe": "cafe",
	"phone_box": "phone_box",
	"post_box": "post_box",
	"lamp": "lamp",
	"planter": "planter",
	"cafe_table": "cafe_table",
	"double_decker": "bus",
	"english_house": "english_house",
	"terrace": "terrace",
	"house_cream": "house_cream",
	"town_a": "town_a",
	"town_b": "town_b",
	"town_c": "town_c",
	"town_d": "town_d",
	"town_e": "town_e",
	"town_f": "town_f",
	"hut_red": "hut_red",
	"hut_blue": "hut_blue",
	"hut_yellow": "hut_yellow",
	"house_stone": "house_stone",
	"toy_shop": "toy_shop",
	"clock_tower": "clock_tower",
	"bus_stop": "bus_stop",
	"barn": "barn",
	"ferry": "ferry",
	"taxi": "taxi",
	"bench": "bench",
	"iron_fence": "iron_fence",
	"box_hedge": "box_hedge",
	"flower_bed": "flower_bed",
	"duck": "duck",
	"dog": "dog",
	"cow": "cow",
	"sheep": "sheep",
	"pig": "pig",
	"cat": "cat",
	"lion": "lion",
}
## Of these, the animals of both towns and the cards also come with the new characters.
const ANIMALS: Array[String] = ["duck", "dog", "cow", "sheep", "pig", "cat", "lion"]
## Those that also stand alone or move about (one mesh, no joints).
const THINGS: Array[String] = [
	"hata", "tree", "fence", "hen", "well", "tractor", "car_own", "sunflower", "bush", "haystack"
]
## New models that come and go with the new characters (PeopleModel.fresh).
const WAITING: Array[String] = ["car_own"]
## Things of Props with a real model in the village folder; they come and go with the new characters too.
const PROPS: Array[String] = [
	"cap",
	"sun_hat",
	"crown",
	"ball",
	"bulb_horn",
	"bell",
	"paint_pot_red",
	"paint_pot_blue",
	"paint_pot_yellow",
	"paint_pot_green",
	"bread",
	"cake",
	"balloon_red",
	"balloon_blue",
	"balloon_yellow",
	"balloon_green",
	"bridge",
	"boat",
	"flower",
	"teddy",
	"kite",
	"star",
	"umbrella",
	"teapot",
	"bird",
	"bird_flying",
	"butterfly",
	"apple",
	"egg",
	"flour",
	"milk",
	"cup",
	"sun",
	"door",
	"letter",
	"clock",
	"toy",
	"arrow_left",
	"arrow_right",
	"bus",
	"shoes",
	"newspaper",
]
## Smooth coloured surfaces: [colour, roughness, metal, lacquer].
const COATS: Dictionary[String, Array] = {
	"enamel_red": [Color(0.66, 0.035, 0.03), 0.3, 0.0, 0.8],
	"enamel_blue": [Color(0.04, 0.17, 0.62), 0.3, 0.0, 0.8],
	"enamel_yellow": [Color(0.93, 0.66, 0.0), 0.3, 0.0, 0.8],
	"enamel_green": [Color(0.05, 0.38, 0.10), 0.3, 0.0, 0.8],
	"enamel_white": [Color(0.90, 0.89, 0.85), 0.3, 0.0, 0.8],
	"enamel_orange": [Color(0.94, 0.30, 0.01), 0.3, 0.0, 0.8],
	"wet_red": [Color(0.74, 0.04, 0.035), 0.08, 0.0, 1.0],
	"wet_blue": [Color(0.05, 0.22, 0.74), 0.08, 0.0, 1.0],
	"wet_yellow": [Color(0.96, 0.72, 0.01), 0.08, 0.0, 1.0],
	"wet_green": [Color(0.06, 0.46, 0.13), 0.08, 0.0, 1.0],
	"ball_red": [Color(0.70, 0.045, 0.04), 0.42, 0.0, 0.25],
	"ball_white": [Color(0.88, 0.86, 0.80), 0.42, 0.0, 0.25],
	"varnish": [Color(0.36, 0.17, 0.06), 0.35, 0.0, 0.6],
	"bristle": [Color(0.50, 0.38, 0.22), 0.9, 0.0, 0.0],
	"tin": [Color(0.72, 0.73, 0.74), 0.32, 1.0, 0.0],
	"star_gold": [Color(1.0, 0.82, 0.05), 0.35, 0.0, 0.7],
	"cat_eye": [Color(0.42, 0.62, 0.10), 0.1, 0.0, 1.0],
	"lion_eye": [Color(0.86, 0.46, 0.05), 0.1, 0.0, 1.0],
	"blush": [Color(0.93, 0.36, 0.16), 0.5, 0.0, 0.0],
	"gold": [Color(1.0, 0.72, 0.26), 0.2, 1.0, 0.0],
	"pearl": [Color(0.93, 0.90, 0.85), 0.16, 0.0, 0.8],
	"gem_red": [Color(0.55, 0.01, 0.03), 0.04, 0.2, 1.0],
	"gem_blue": [Color(0.02, 0.10, 0.55), 0.04, 0.2, 1.0],
	"gloss_red": [Color(0.60, 0.022, 0.02), 0.32, 0.0, 0.6],
	"gloss_blue": [Color(0.035, 0.11, 0.24), 0.34, 0.0, 0.6],
	"gloss_green": [Color(0.03, 0.17, 0.09), 0.34, 0.0, 0.6],
	"gloss_white": [Color(0.86, 0.85, 0.80), 0.4, 0.0, 0.3],
	"gloss_cream": [Color(0.88, 0.79, 0.58), 0.4, 0.0, 0.3],
	"gloss_yellow": [Color(0.90, 0.58, 0.03), 0.34, 0.0, 0.6],
	"taxi_yellow": [Color(0.96, 0.72, 0.01), 0.32, 0.0, 1.0],
	"hedge_heart": [Color(0.050, 0.105, 0.022), 1.0, 0.0, 0.0],
	"iron_black": [Color(0.022, 0.024, 0.026), 0.4, 0.0, 0.4],
	"brass": [Color(0.92, 0.66, 0.28), 0.24, 1.0, 0.0],
	"gilt": [Color(1.0, 0.74, 0.32), 0.3, 1.0, 0.0],
	"lead": [Color(0.30, 0.31, 0.33), 0.55, 0.3, 0.0],
}
## name: [scanned set, tint, metres per repeat, normal strength]. The tint multiplies the scan.
const SURFACES: Dictionary[String, Array] = {
	"whitewash": ["whitewash", Color(1.0, 0.99, 0.96), 1.6, 1.0],
	"band": ["whitewash", Color(0.20, 0.42, 0.72), 1.6, 1.0],
	"band_ochre": ["whitewash", Color(0.66, 0.42, 0.16), 1.6, 1.0],
	"wash_yellow": ["whitewash", Color(0.96, 0.84, 0.58), 1.6, 1.0],
	"wash_blue": ["whitewash", Color(0.66, 0.80, 0.90), 1.6, 1.0],
	"painted_green": ["whitewash", Color(0.12, 0.34, 0.20), 0.5, 0.5],
	"painted_red": ["whitewash", Color(0.46, 0.13, 0.08), 0.5, 0.5],
	"turf": ["meadow", Color(0.72, 0.82, 0.52), 2.4, 1.0],
	"clay": ["whitewash", Color(0.62, 0.46, 0.32), 1.2, 1.4],
	"terracotta": ["whitewash", Color(0.66, 0.34, 0.20), 0.8, 0.6],
	"stone": ["whitewash", Color(0.62, 0.60, 0.56), 0.9, 1.6],
	"thatch": ["thatch", Color(1.0, 0.98, 0.92), 1.7, 1.5],
	"wood": ["wood", Color(1.25, 1.20, 1.10), 1.1, 1.0],
	"wattle": ["wood", Color(1.55, 1.42, 1.16), 0.6, 0.8],
	"log_end": ["wood", Color(1.35, 1.10, 0.78), 0.5, 0.8],
	"painted": ["whitewash", Color(0.16, 0.40, 0.70), 0.5, 0.5],
	"trim": ["whitewash", Color(0.97, 0.97, 0.94), 0.5, 0.4],
	"cloth_blue": ["cloth", Color(0.10, 0.26, 0.66), 0.10, 0.8],
	"cloth_navy": ["cloth", Color(0.04, 0.10, 0.30), 0.10, 0.8],
	"ribbon_red": ["cloth", Color(0.66, 0.05, 0.05), 0.08, 0.5],
	"bark": ["bark", Color(1.35, 1.30, 1.20), 1.0, 1.3],
	"brick": ["brick", Color(1.0, 1.0, 1.0), 1.15, 1.3],
	"slate": ["slate", Color(1.0, 1.0, 1.0), 3.4, 1.4],
	"ashlar": ["ashlar", Color(1.0, 0.98, 0.94), 2.2, 1.4],
	"sandstone": ["whitewash", Color(0.76, 0.68, 0.54), 0.9, 1.3],
	"granite": ["whitewash", Color(0.60, 0.60, 0.59), 0.5, 1.5],
	"brick_dark": ["brick", Color(0.74, 0.72, 0.74), 1.15, 1.3],
	"stucco": ["whitewash", Color(0.93, 0.86, 0.70), 1.6, 1.0],
	"boards_red": ["wood", Color(0.86, 0.20, 0.13), 1.1, 1.0],
	"teddy": ["cloth", Color(0.58, 0.36, 0.17), 0.05, 1.5],
	"awning_blue": ["cloth", Color(0.05, 0.16, 0.42), 0.12, 0.5],
	"board_blue": ["wood", Color(0.40, 1.10, 2.60), 1.1, 1.0],
	"board_yellow": ["wood", Color(3.0, 2.0, 0.22), 1.1, 1.0],
	"soil": ["road_dust", Color(0.42, 0.36, 0.30), 1.0, 1.4],
	"awning_yellow": ["cloth", Color(0.86, 0.50, 0.05), 0.12, 0.5],
	"awning_green": ["cloth", Color(0.05, 0.32, 0.15), 0.12, 0.5],
	"awning_white": ["cloth", Color(0.93, 0.90, 0.82), 0.12, 0.5],
	"crust": ["whitewash", Color(0.72, 0.38, 0.13), 0.3, 1.0],
}
## Plants built as geometry: [root colour, tip colour, dry share, light through, bend, roughness].
const PLANTS: Dictionary[String, Array] = {
	"grass": [Color(0.20, 0.29, 0.08), Color(0.52, 0.62, 0.22), 0.13, 0.55, 0.07, 0.6],
	"stem": [Color(0.22, 0.32, 0.10), Color(0.42, 0.54, 0.20), 0.0, 0.3, 0.07, 0.6],
	"poppy": [Color(0.74, 0.05, 0.03), Color(0.80, 0.07, 0.03), 0.0, 0.35, 0.07, 0.5],
	"daisy": [Color(0.96, 0.95, 0.90), Color(0.97, 0.96, 0.92), 0.0, 0.5, 0.07, 0.6],
	"cornflower": [Color(0.18, 0.28, 0.86), Color(0.22, 0.34, 0.92), 0.0, 0.6, 0.07, 0.6],
	"lilac": [Color(0.42, 0.30, 0.72), Color(0.58, 0.42, 0.84), 0.0, 0.5, 0.07, 0.6],
	"pollen": [Color(0.95, 0.70, 0.10), Color(0.98, 0.76, 0.14), 0.0, 0.1, 0.07, 0.8],
	"ray": [Color(0.80, 0.34, 0.01), Color(0.94, 0.55, 0.01), 0.0, 0.25, 0.07, 0.55],
	"florets": [Color(0.16, 0.085, 0.03), Color(0.20, 0.11, 0.04), 0.0, 0.0, 0.07, 0.9],
	"broadleaf": [Color(0.16, 0.27, 0.07), Color(0.26, 0.40, 0.11), 0.0, 0.5, 0.07, 0.55],
	"cabbage": [Color(0.20, 0.34, 0.16), Color(0.62, 0.80, 0.46), 0.0, 0.35, 0.03, 0.55],
	"lily_leaf": [Color(0.05, 0.12, 0.03), Color(0.22, 0.36, 0.10), 0.0, 0.2, 0.0, 0.35],
	"petal_red": [Color(0.62, 0.03, 0.03), Color(0.80, 0.07, 0.04), 0.0, 0.4, 0.07, 0.5],
	"petal_yellow": [Color(0.85, 0.52, 0.03), Color(0.97, 0.74, 0.08), 0.0, 0.4, 0.07, 0.5],
	"petal_gold": [Color(0.84, 0.50, 0.0), Color(0.80, 0.63, 0.0), 0.0, 0.25, 0.07, 0.5],
	"heart": [Color(0.42, 0.17, 0.02), Color(0.62, 0.28, 0.03), 0.0, 0.1, 0.07, 0.85],
	"reed": [Color(0.15, 0.22, 0.07), Color(0.46, 0.53, 0.20), 0.16, 0.5, 0.22, 0.6],
	"wheat": [Color(0.62, 0.52, 0.22), Color(0.96, 0.78, 0.38), 0.0, 0.45, 0.16, 0.7],
	"petal_white": [Color(0.86, 0.84, 0.78), Color(0.95, 0.94, 0.90), 0.0, 0.4, 0.07, 0.5],
	"petal_pink": [Color(0.86, 0.50, 0.52), Color(0.90, 0.32, 0.42), 0.0, 0.4, 0.07, 0.5],
	"seed": [Color(0.12, 0.12, 0.08), Color(0.14, 0.14, 0.09), 0.0, 0.0, 0.07, 0.7],
}

## How bright the walls inside a shop are by day; at night they glow (DayNight).
const SHOP_LIGHT: float = 0.35
## His own car, until he paints it another colour.
const CAR_RED: Color = Color(0.70, 0.035, 0.03)

## The realistic English town; off in the old look (Looks).
static var english: bool = true
static var _cache: Dictionary[String, Material] = {}
static var _meshes: Dictionary[String, ArrayMesh] = {}


static func texture(set_name: String, map: String) -> Texture2D:
	return load("%s/%s/%s" % [MATERIALS_DIR, set_name, map])


## The material for a surface name used in tools/blender/build_village.py.
static func get_material(surface: String) -> Material:
	if not _cache.has(surface):
		_cache[surface] = _make(surface)
	return _cache[surface]


static func _make(surface: String) -> Material:
	if PLANTS.has(surface):
		return _plant(PLANTS[surface])
	if surface == "leaves":
		var leaves: ShaderMaterial = ShaderMaterial.new()
		leaves.shader = preload("res://game/art/leaves.gdshader")
		leaves.set_shader_parameter(&"albedo_tex", texture("leaves", "albedo.png"))
		leaves.set_shader_parameter(&"normal_tex", texture("leaves", "normal.png"))
		return leaves
	if COATS.has(surface):
		return _coat(COATS[surface])
	if SURFACES.has(surface):
		return _scanned(SURFACES[surface])
	return _plain(surface)


static func _scanned(row: Array) -> ORMMaterial3D:
	var mat: ORMMaterial3D = ORMMaterial3D.new()
	mat.albedo_texture = texture(row[0], "albedo.jpg")
	mat.albedo_color = row[1]
	mat.orm_texture = texture(row[0], "orm.jpg")
	mat.normal_enabled = true
	mat.normal_texture = texture(row[0], "normal.jpg")
	mat.normal_scale = row[3]
	mat.uv1_scale = Vector3.ONE / float(row[2])
	# Sewn things have no unwrapped seams.
	mat.uv1_triplanar = row[0] == "cloth"
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


static func _coat(row: Array) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = row[0]
	mat.roughness = row[1]
	mat.metallic = row[2]
	mat.clearcoat_enabled = row[3] > 0.0
	mat.clearcoat = row[3]
	mat.clearcoat_roughness = 0.1
	return mat


## Glass, iron, curtains and soot need no scan.
static func _plain(surface: String) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.roughness = 0.8
	match surface:
		"glass", "cab_glass":
			mat.albedo_color = Color(0.05, 0.07, 0.09)
			mat.roughness = 0.06
			mat.metallic_specular = 0.8
		"iron":
			mat.albedo_color = Color(0.22, 0.21, 0.20)
			mat.metallic = 1.0
			mat.roughness = 0.55
		"curtain":
			mat.albedo_color = Color(0.86, 0.84, 0.78)
		"feather":
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.albedo_color = Color(0.80, 0.77, 0.72)
			mat.roughness = 0.95
		"comb":
			mat.albedo_color = Color(0.70, 0.05, 0.04)
			mat.roughness = 0.5
		"beak":
			mat.albedo_color = Color(0.86, 0.56, 0.16)
			mat.roughness = 0.5
		"eye":
			mat.albedo_color = Color(0.02, 0.015, 0.01)
			mat.roughness = 0.08
		"straw":
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color = Color(0.86, 0.66, 0.34)
			mat.roughness = 0.7
		"rope":
			mat.albedo_color = Color(0.62, 0.50, 0.32)
			mat.roughness = 0.95
		"wing":
			# Butterfly scales: dark veins and edge in the vertex colours, the bright field is tinted.
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.7
			mat.backlight_enabled = true
			mat.backlight = Color(0.35, 0.3, 0.25)
		"rubber":
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color = Color(0.045, 0.043, 0.04)
			mat.roughness = 0.85
		"paint_blue", "paint_cream":
			# Old machine paint: glossy on top, dull and a little uneven underneath.
			mat.albedo_color = Color(0.05, 0.20, 0.46) if surface == "paint_blue" else Color(0.86, 0.80, 0.64)
			mat.roughness = 0.42
			mat.roughness_texture = texture("whitewash", "orm.jpg")
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE * 0.8
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.5
			mat.clearcoat_roughness = 0.25
		"car_paint":
			mat.albedo_color = CAR_RED
			mat.roughness = 0.34
			mat.metallic_specular = 0.5
			mat.clearcoat_enabled = true
			mat.clearcoat = 1.0
			mat.clearcoat_roughness = 0.06
		"chrome", "wheel":
			mat.albedo_color = Color(0.86, 0.87, 0.88) if surface == "chrome" else Color(0.80, 0.78, 0.72)
			mat.metallic = 1.0 if surface == "chrome" else 0.0
			mat.roughness = 0.14 if surface == "chrome" else 0.35
		"pane":
			# Shop windows and the phone box: he must see what is inside.
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.35, 0.42, 0.45, 0.13)
			mat.roughness = 0.03
			mat.metallic_specular = 0.7
		"indoors":
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color = Color(0.86, 0.66, 0.42)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.62, 0.30)
			mat.emission_energy_multiplier = SHOP_LIGHT
		"down":
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 1.0
		"hide":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.72
		"gourd":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.5
		"fleece", "bread":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.95 if surface == "fleece" else 0.62
		"balloon":
			# Tight rubber: a sharp mirror of the sky, a little light through it.
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.28
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.7
			mat.clearcoat_roughness = 0.08
			mat.backlight_enabled = true
			mat.backlight = Color(0.16, 0.14, 0.12)
		"string":
			mat.albedo_color = Color(0.86, 0.83, 0.76)
			mat.roughness = 0.9
		"icing", "glaze", "china", "berry":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = {"icing": 0.6, "glaze": 0.22, "china": 0.15, "berry": 0.12}[surface]
		"milk", "flour", "eggshell", "sackcloth", "paper", "tea", "leaf_skin", "shoe":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = (
				{"milk": 0.25, "flour": 1.0, "eggshell": 0.45, "tea": 0.05, "leaf_skin": 0.4, "shoe": 0.5}
				. get(surface, 0.9)
			)
			if surface == "sackcloth":
				mat.normal_enabled = true
				mat.normal_texture = texture("cloth", "normal.jpg")
				mat.uv1_triplanar = true
				mat.uv1_scale = Vector3.ONE * 5.0
		"sunshine":
			# The sun is light itself: no side of it is dark.
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.6
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.55, 0.0)
			mat.emission_energy_multiplier = 0.45
		"flame":
			mat.albedo_color = Color(1.0, 0.74, 0.30)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.62, 0.20)
			mat.emission_energy_multiplier = 2.0
		"party_cloth":
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.9
			mat.normal_enabled = true
			mat.normal_texture = texture("cloth", "normal.jpg")
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE * 7.0
			mat.backlight_enabled = true
			mat.backlight = Color(0.2, 0.19, 0.17)
		"horn":
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.4
		"fur":
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.9
		"lantern", "lamp_sign", "clock_face":
			mat.albedo_color = Color(0.92, 0.90, 0.82)
			mat.roughness = 0.25
		"lamp_red", "lamp_amber":
			mat.albedo_color = Color(0.55, 0.01, 0.01) if surface == "lamp_red" else Color(0.90, 0.36, 0.02)
			mat.roughness = 0.12
		"headlamp":
			mat.albedo_color = Color(0.74, 0.78, 0.80)
			mat.metallic = 0.55
			mat.roughness = 0.12
		"lamp":
			mat.albedo_color = Color(0.92, 0.92, 0.88)
			mat.roughness = 0.1
		"soot":
			mat.albedo_color = Color(0.05, 0.045, 0.04)
		_:
			push_warning("RealMaterials: no material called %s" % surface)
	return mat


static func _plant(row: Array) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/plants.gdshader")
	mat.set_shader_parameter(&"root_color", row[0])
	mat.set_shader_parameter(&"tip_color", row[1])
	mat.set_shader_parameter(&"dryness", row[2])
	mat.set_shader_parameter(&"through", row[3])
	mat.set_shader_parameter(&"bend", row[4])
	mat.set_shader_parameter(&"rough", row[5])
	return mat


## Bark on a living tree fades with its leaves where the tree hides the hero.
static func _trunk() -> Material:
	if not _cache.has("trunk"):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = preload("res://game/art/real_surface.gdshader")
		mat.set_shader_parameter(&"albedo_tex", texture("bark", "albedo.jpg"))
		mat.set_shader_parameter(&"normal_tex", texture("bark", "normal.jpg"))
		mat.set_shader_parameter(&"orm_tex", texture("bark", "orm.jpg"))
		mat.set_shader_parameter(&"tint", Color(1.5, 1.42, 1.30))
		_cache["trunk"] = mat
	return _cache["trunk"]


## True when the realistic look has its own model for this thing, and shows it.
static func stands_in(model_name: String) -> bool:
	if ENGLISH.has(model_name):
		return _shown(model_name)
	return THINGS.has(model_name) and (PeopleModel.fresh or not WAITING.has(model_name))


static func _shown(model_name: String) -> bool:
	return english or (PeopleModel.fresh and ANIMALS.has(model_name))


## The realistic model that takes an older one's place ("" when there is none).
static func replacement(model_name: String) -> String:
	if ENGLISH.has(model_name):
		return ENGLISH[model_name] if _shown(model_name) else ""
	return REPLACES.get(model_name, "")


static func has_model(model_name: String) -> bool:
	return ResourceLoader.exists("%s/%s.glb" % [MODELS_DIR, model_name])


## A village model as one mesh with its real materials on, ready for a MultiMesh or a single prop.
## Parts named in `exclude` are left out.
static func mesh(model_name: String, exclude: Array[String] = []) -> ArrayMesh:
	var key: String = "%s|%s" % [model_name, exclude]
	if _meshes.has(key):
		return _meshes[key]
	var scene: PackedScene = load("%s/%s.glb" % [MODELS_DIR, model_name])
	var model: Node3D = scene.instantiate()
	var groups: Dictionary[String, SurfaceTool] = {}
	var order: Array[String] = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		if exclude.has(String(part.name)):
			continue
		for i: int in part.mesh.get_surface_count():
			var surface: String = part.mesh.surface_get_material(i).resource_name
			if not groups.has(surface):
				var st: SurfaceTool = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[surface] = st
				order.append(surface)
			groups[surface].append_from(part.mesh, i, part.transform)
	model.free()
	var is_tree: bool = groups.has("leaves")
	var out: ArrayMesh = ArrayMesh.new()
	for surface: String in order:
		var mat: Material = _trunk() if is_tree and surface == "bark" else get_material(surface)
		if not mat is ShaderMaterial or is_tree:
			groups[surface].generate_tangents()
		groups[surface].commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	_meshes[key] = out
	return out
