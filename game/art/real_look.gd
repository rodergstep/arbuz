class_name RealLook
extends RefCounted
## Light and air for the realistic look (ADR-0005): a photographed sky lights and reflects in everything,
## one warm sun from the side, bounced light, soft contact shadows, a little haze. AgX keeps highlights
## from burning out. Nothing here is a colour filter: if the picture looks wrong, fix the material first.

const SKY_PHOTO: Texture2D = preload("res://assets/sky/village_day.hdr")
## Where the sun stands in the photo, so its glow and our sunlight agree (fraction of a full turn).
const SKY_SUN_AT: float = 0.5947
const SUN_HEIGHT: float = 36.0
## From the play camera (looking north) the sun is on the left, a little behind: shadows fall to the
## right and away, and show the shape of things.
const SUN_YAW: float = -58.0
## The 3D picture is drawn with at most this many pixels and upscaled: a full-screen Retina window
## would otherwise cost several times as much for a difference nobody sees. The interface stays sharp.
const MAX_3D_PIXELS: float = 1440.0 * 900.0


static func build(town: Node3D, look: Dictionary) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky(look)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.08
	env.sdfgi_enabled = true
	# Each time the camera has moved four cells, one frame pays about 4 ms to redraw a layer of the light
	# grid: two layers with larger cells look the same here and do it less often.
	env.sdfgi_cascades = 2
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_energy = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.74, 0.83, 0.92)
	env.fog_light_energy = 0.9
	env.fog_sun_scatter = 0.12
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	town.add_child(world_env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 2.6
	sun.rotation_degrees = Vector3(-SUN_HEIGHT, SUN_YAW, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 44.0
	sun.directional_shadow_split_1 = 0.28
	sun.directional_shadow_blend_splits = false
	# 0: a wider sun leaves grain in the shadows; the blur below softens them.
	sun.light_angular_distance = 0.0
	# Soft enough that leaf shadows read as dappled light, not as dirt on faces.
	sun.shadow_blur = 2.2
	town.add_child(sun)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.gi_set_use_half_resolution(true)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_8)
	RenderingServer.environment_set_sdfgi_frames_to_update_light(
		RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_16_FRAMES
	)
	town.get_window().msaa_3d = Viewport.MSAA_2X
	town.get_window().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_fit_resolution(town.get_window())
	var fit: Callable = _fit_resolution.bind(town.get_window())
	if not town.get_window().size_changed.is_connected(fit):
		town.get_window().size_changed.connect(fit)


static func sky(look: Dictionary) -> Sky:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://game/art/panorama_sky.gdshader")
	mat.set_shader_parameter(&"panorama", SKY_PHOTO)
	mat.set_shader_parameter(&"energy", 1.0)
	var yaw: float = deg_to_rad(SUN_YAW)
	mat.set_shader_parameter(&"yaw", SKY_SUN_AT - (atan2(sin(yaw), -cos(yaw)) / TAU + 0.5))
	for part: String in ["horizon", "top"]:
		var colour: Color = look["sky_" + part]
		mat.set_shader_parameter(StringName(part + "_color"), colour)
		mat.set_shader_parameter(StringName("day_" + part), colour)
	var sky: Sky = Sky.new()
	sky.sky_material = mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	return sky


## A hilly town draws far more leaves and blades: smoothing the finished picture (SMAA) shimmers no more
## than two samples a pixel do and costs 3 to 5 ms less of each frame.
static func smooth_cheaply(window: Window) -> void:
	window.msaa_3d = Viewport.MSAA_DISABLED
	window.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA


static func _fit_resolution(window: Window) -> void:
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	# 0 is the sharpest: grass turned gritty.
	window.fsr_sharpness = 1.0
	window.scaling_3d_scale = clampf(sqrt(MAX_3D_PIXELS / maxf(window.size.x * window.size.y, 1.0)), 0.4, 1.0)
