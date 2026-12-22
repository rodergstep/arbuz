class_name DayNight
extends Node
## Evening and night (roadmap step 26): after a while the sun goes down (a golden sky, "Look!
## It's evening."), then it is night (a soft blue sky, warm lights in the lamps and windows, a
## moon; "It's night! Good night, moon!" and the first time a card teaches "night"), and later
## the morning comes back ("Good morning! It's day!"). Never really dark: the world stays easy to see.

const EVENING_AT: float = 420.0
const NIGHT_AT: float = 470.0
## How much the night sky lights the ground (1 = the day's share).
const NIGHT_GLOW: float = 5.6
## By moonlight the eye sees little colour (1 = the day's colours).
const NIGHT_COLOUR: float = 0.8
const MORNING_AT: float = 590.0

var town: GreyboxVillage
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ShaderMaterial
var _clock: float = 0.0
var _phase: int = 0
var _day: Dictionary = {}
var _lights: Array[OmniLight3D] = []
var _moon: Node3D
var _bright_target: float = 1.0


## lights: where warm lights come on at night (lamps, windows).
func setup(the_town: GreyboxVillage, lights: Array[Vector3]) -> void:
	town = the_town
	for node: Node in town.find_children("*", "DirectionalLight3D", false, false):
		_sun = node
	for node: Node in town.find_children("*", "WorldEnvironment", false, false):
		_env = (node as WorldEnvironment).environment
	if _env != null and _env.sky != null:
		_sky = _env.sky.sky_material as ShaderMaterial
	_day = _read()
	if PaintedMaterials.realistic:
		# The window materials are shared and outlive a town: start with the lamps out.
		_set_moonlight(0.0)
	for spot: Vector3 in lights:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.8, 0.5)
		light.omni_range = 7.0
		light.light_energy = 0.0
		light.visible = false
		town.add_child(light)
		light.global_position = spot
		_lights.append(light)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_clock += delta
	if _env != null and not is_equal_approx(_env.adjustment_brightness, _bright_target):
		_env.adjustment_brightness = move_toward(_env.adjustment_brightness, _bright_target, delta * 0.06)
	if _phase == 0 and _clock >= EVENING_AT:
		_phase = 1
		if PaintedMaterials.realistic:
			_blend(
				Color(1.0, 0.70, 0.44),
				0.95,
				Color(0.62, 0.52, 0.72),
				Color(0.96, 0.76, 0.62),
				Color(0.62, 0.66, 0.88),
				0.0,
				1.08
			)
		else:
			_blend(
				Color(1.0, 0.62, 0.38),
				0.75,
				Color(0.62, 0.52, 0.72),
				Color(0.95, 0.55, 0.35),
				Color(0.42, 0.45, 0.78),
				0.0,
				0.86
			)
		town.say_when_free("daynight:evening")
	elif _phase == 1 and _clock >= NIGHT_AT:
		_phase = 2
		if PaintedMaterials.realistic:
			# Moonlight: weak, cool and soft-edged. The sky's own glow is lifted, so he still sees well.
			_blend(
				Color(0.62, 0.74, 1.0),
				0.30,
				Color(0.42, 0.48, 0.8),
				Color(0.13, 0.19, 0.34),
				Color(0.15, 0.22, 0.50),
				2.6,
				1.0
			)
			_moonlight(1.0)
		else:
			_blend(
				Color(0.62, 0.7, 1.0),
				0.35,
				Color(0.42, 0.48, 0.8),
				Color(0.35, 0.38, 0.62),
				Color(0.14, 0.2, 0.45),
				1.6,
				0.6
			)
		_show_moon(true)
		var pos: Vector3 = town.hero.global_position
		if not town.learning.offer(&"night", pos, pos + Vector3(3, 3, 4)):
			town.say_when_free("daynight:night")
	elif _phase == 2 and _clock >= MORNING_AT:
		_phase = 3
		_restore()
		_show_moon(false)
		town.say_when_free("daynight:morning")


func _read() -> Dictionary:
	var d: Dictionary = {}
	if _sun != null:
		d["sun_color"] = _sun.light_color
		d["sun_energy"] = _sun.light_energy
	if _env != null:
		d["ambient"] = _env.ambient_light_color
		d["colour"] = _env.adjustment_saturation
	if _sky != null:
		d["horizon"] = _sky.get_shader_parameter(&"horizon_color")
		d["top"] = _sky.get_shader_parameter(&"top_color")
	return d


func _blend(
	sun: Color, sun_k: float, ambient: Color, horizon: Color, top: Color, lamps: float, bright: float = 1.0
) -> void:
	var tween: Tween = create_tween().set_parallel()
	if _sun != null:
		tween.tween_property(_sun, "light_color", sun, 8.0)
		tween.tween_property(_sun, "light_energy", float(_day["sun_energy"]) * sun_k, 8.0)
	if _env != null:
		tween.tween_property(_env, "ambient_light_color", ambient, 8.0)
		tween.tween_property(_env, "fog_light_color", horizon, 8.0)
		# The whole picture dims a little (the painted look keeps its colours): never truly dark.
		_env.adjustment_enabled = true
		_bright_target = bright
	if _sky != null:
		tween.tween_method(
			func(c: Color) -> void: _sky.set_shader_parameter(&"horizon_color", c),
			_day["horizon"],
			horizon,
			8.0
		)
		tween.tween_method(
			func(c: Color) -> void: _sky.set_shader_parameter(&"top_color", c), _day["top"], top, 8.0
		)
	for light: OmniLight3D in _lights:
		light.visible = lamps > 0.0 or light.visible
		tween.tween_property(light, "light_energy", lamps, 6.0)


func _restore() -> void:
	if PaintedMaterials.realistic:
		_moonlight(0.0)
	_blend(_day["sun_color"], 1.0, _day["ambient"], _day["horizon"], _day["top"], 0.0, 1.0)


## The realistic night comes (1) and goes (0): stars and moon in the sky, light from the whole sky, pale
## soft shadows, and lamps burning behind the windows of every hata.
func _moonlight(amount: float) -> void:
	var from: float = 1.0 - amount
	create_tween().tween_method(_set_moonlight, from, amount, 8.0)


func _set_moonlight(k: float) -> void:
	if _sky != null:
		_sky.set_shader_parameter(&"night", k)
	if _env != null:
		_env.ambient_light_energy = lerpf(1.0, NIGHT_GLOW, k)
		_env.set_meta(PeopleFace.LIGHT, PeopleFace.DAY.lerp(PeopleFace.NIGHT, k))
		_env.adjustment_saturation = float(_day.get("colour", 1.0)) * lerpf(1.0, NIGHT_COLOUR, k)
		_env.fog_light_energy = lerpf(0.9, 0.55, k)
		_env.fog_sun_scatter = lerpf(0.12, 0.0, k)
	if _sun != null:
		_sun.shadow_opacity = lerpf(1.0, 0.55, k)
		_sun.shadow_blur = lerpf(2.2, 5.0, k)
	var panes: StandardMaterial3D = RealMaterials.get_material("glass") as StandardMaterial3D
	var curtains: StandardMaterial3D = RealMaterials.get_material("curtain") as StandardMaterial3D
	for lit: StandardMaterial3D in [panes, curtains]:
		lit.emission_enabled = k > 0.0
		lit.emission = Color(1.0, 0.62, 0.24)
		lit.emission_energy_multiplier = k * (1.5 if lit == panes else 1.1)
	# The English town's street lamps, its phone box signs and the walls inside its shops.
	for lit: String in ["lantern", "lamp_sign", "clock_face"]:
		var flame: StandardMaterial3D = RealMaterials.get_material(lit) as StandardMaterial3D
		flame.emission_enabled = k > 0.0
		flame.emission = Color(1.0, 0.72, 0.36)
		flame.emission_energy_multiplier = k * (0.9 if lit == "clock_face" else 3.0)
	var indoors: StandardMaterial3D = RealMaterials.get_material("indoors") as StandardMaterial3D
	indoors.emission_energy_multiplier = lerpf(RealMaterials.SHOP_LIGHT, 1.3, k)


func _show_moon(on: bool) -> void:
	if PaintedMaterials.realistic:
		return
	if on and _moon == null:
		_moon = Props.make(&"moon")
		_moon.scale = Vector3.ONE * 4.0
		town.add_child(_moon)
	if _moon != null:
		_moon.visible = on
		_moon.global_position = town.hero.global_position + Vector3(-14, 18, -30)
