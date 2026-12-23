class_name MapPlace
extends BigButton
## One place on the journey map: a toy house. Bare wood while it lies ahead, painted once he gets there,
## with the light he knows from the world when it is next, and a gold star when it is finished.

const HIT: Vector2 = Vector2(168, 168)
## The middle of the button is this far above the ground point.
const RISE: float = 56.0
## The pictures of tools/blender/render_map.py, and the ground point in them.
const PICTURE: Vector2 = Vector2(360, 300)
const FOOT: Vector2 = Vector2(180, 200)
const LIGHT: Vector2 = Vector2(300, 206)
const STAR: float = 68.0
const STAR_AT: Vector2 = Vector2(118, -14)

var index: int = 0
## Lies under every house, so the map draws it before them.
var light: TextureRect

var _painted: TextureRect
var _star: TextureRect
var _breath: Tween
var _hop: Tween


static func at(place: int) -> MapPlace:
	var out: MapPlace = MapPlace.new()
	out._build(place)
	return out


func _build(place: int) -> void:
	index = place
	name = String(Journey.PLACES[place][0]).capitalize()
	var ground: Vector2 = Journey.PLACES[place][2]
	theme_type_variation = &"BookButton"
	custom_minimum_size = HIT
	size = HIT
	position = ground - Vector2(HIT.x / 2.0, HIT.y / 2.0 + RISE)
	var file: String = "res://assets/ui/map/%s%s.png"
	_picture = _image(load(file % [Journey.PLACES[place][0], "_wood"]), PICTURE)
	_picture.position = ground - position - FOOT
	_picture.pivot_offset = FOOT
	add_child(_picture)
	_painted = _image(load(file % [Journey.PLACES[place][0], ""]), PICTURE)
	_painted.modulate.a = 0.0
	_picture.add_child(_painted)
	_star = _image(preload("res://assets/ui/sticker_star.png"), Vector2.ONE * STAR)
	_star.position = STAR_AT
	_star.pivot_offset = Vector2.ONE * STAR / 2.0
	_star.visible = false
	add_child(_star)
	light = _image(preload("res://assets/ui/goal_light.png"), LIGHT)
	light.position = ground - LIGHT / 2.0
	light.pivot_offset = LIGHT / 2.0
	light.visible = false


static func _image(texture: Texture2D, area: Vector2) -> TextureRect:
	var image: TextureRect = TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = area
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


## Shows it as it is, with nothing moving.
func show_state(painted: bool, star: bool) -> void:
	_painted.modulate.a = float(painted)
	_picture.self_modulate.a = float(not painted)
	_star.visible = star


## The colours come: it isn't bare wood any more.
func paint(seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_painted, "modulate:a", 1.0, seconds)
	# The wood stays until the colours cover it, so nothing shines through.
	tween.tween_property(_picture, "self_modulate:a", 0.0, 0.1)
	hop()


## The gold star lands on it.
func land_star(seconds: float) -> void:
	_star.visible = true
	_star.scale = Vector2.ONE * 2.6
	_star.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(_star, "modulate:a", 1.0, seconds * 0.3)
	(
		tween
		. parallel()
		. tween_property(_star, "scale", Vector2.ONE, seconds)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)


## How strongly it calls him: 0 not at all, then stronger with every hint.
func call_him(strength: int) -> void:
	if _breath != null:
		_breath.kill()
	light.visible = strength > 0
	if strength <= 0:
		return
	var swell: float = 1.04 + 0.05 * strength
	light.modulate = Color(1.0, 1.0, 0.8, 0.0)
	_breath = light.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_breath.tween_property(light, "modulate:a", 1.0, 0.7)
	_breath.parallel().tween_property(light, "scale", Vector2.ONE * swell, 0.7)
	_breath.tween_property(light, "modulate:a", 0.8, 0.7)
	_breath.parallel().tween_property(light, "scale", Vector2.ONE, 0.7)
	_breath.tween_interval(0.5)
	_breath.tween_callback(hop)


## Its answer to a tap, and to being painted: a hop.
func hop() -> void:
	if _hop != null:
		_hop.kill()
	var rest: float = Journey.PLACES[index][2].y - position.y - FOOT.y
	_hop = create_tween()
	_hop.tween_property(_picture, "position:y", rest - 16.0, 0.14).set_ease(Tween.EASE_OUT)
	_hop.tween_property(_picture, "position:y", rest, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(
		Tween.EASE_OUT
	)


## It lies ahead: a little shake of the head.
func wiggle() -> void:
	if _hop != null:
		_hop.kill()
	_hop = create_tween()
	for angle: float in [0.05, -0.05, 0.03, 0.0]:
		_hop.tween_property(_picture, "rotation", angle, 0.075)
