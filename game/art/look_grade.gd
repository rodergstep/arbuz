class_name LookGrade
extends RefCounted
## The cinematic layer on top of the painted look (Forward+ renderer, M4 Mac and Windows):
## screen-space ambient occlusion and bounce light, volumetric sun shafts, depth haze, glow,
## soft depth of field, a colour ramp and a final grade. Call apply() once per town.

const POST_SHADER: Shader = preload("res://game/art/post_grade.gdshader")


## env/sun are the town's own; horizon is the sky's horizon colour (fog melts into the sky).
static func apply(world_env: WorldEnvironment, sun: DirectionalLight3D, horizon: Color) -> Environment:
	var env: Environment = world_env.environment
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	add_post(world_env.get_parent())
	# Depth haze: far hills fade into the sky colour.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = horizon.lerp(Color(0.85, 0.88, 1.0), 0.25)
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = 0.2
	# Light shafts through the air (the sun is the only light that feeds it).
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_albedo = Color(1.0, 0.95, 0.85)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.3
	sun.light_volumetric_fog_energy = 1.0
	# Soft contact shadows in every crease, coloured bounce light between surfaces.
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.4
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.25
	env.ssil_enabled = true
	env.ssil_radius = 5.0
	env.ssil_intensity = 1.1
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	# A sweet bloom: highlights glow softly.
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.35
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# Colour: a touch more contrast and warmth, a shadow-to-highlight ramp.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = maxf(env.adjustment_saturation, 1.0) * 1.12
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color(0.0, 0.0, 0.03), Color(0.45, 0.45, 0.45), Color(1.0, 0.98, 0.93)])
	var lut: GradientTexture1D = GradientTexture1D.new()
	lut.gradient = ramp
	env.adjustment_color_correction = lut
	# Sun: sharper PSSM cascades and softer penumbra.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.9
	sun.light_angular_distance = 0.8
	# Depth of field: the hero is in focus, near and far fall softly away (miniature feel).
	var cam: CameraAttributesPractical = CameraAttributesPractical.new()
	cam.dof_blur_far_enabled = true
	cam.dof_blur_far_distance = 24.0
	cam.dof_blur_far_transition = 30.0
	cam.dof_blur_near_enabled = true
	cam.dof_blur_near_distance = 4.0
	cam.dof_blur_near_transition = 3.0
	cam.dof_blur_amount = 0.07
	world_env.camera_attributes = cam
	return env


## The final grade as a full-screen layer under the UI.
static func add_post(parent: Node) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = -1
	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = POST_SHADER
	rect.material = mat
	layer.add_child(rect)
	parent.add_child(layer)
