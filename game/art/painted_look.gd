class_name PaintedLook
extends RefCounted
## Sky, light and air of the painted look (a town without "realistic" in its look).


static func build(town: Node3D, look: Dictionary) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	# Painted sky with drifting clouds; its radiance isn't used for light, so it is computed
	# rarely (ambient light comes from a colour), which keeps it cheap.
	var sky: Sky = Sky.new()
	var sky_mat: ShaderMaterial = ShaderMaterial.new()
	sky_mat.shader = preload("res://game/art/painted_sky.gdshader")
	sky_mat.set_shader_parameter(&"top_color", look["sky_top"])
	sky_mat.set_shader_parameter(&"horizon_color", look["sky_horizon"])
	sky_mat.set_shader_parameter(&"cloud_cover", look["cloud_cover"])
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	# Golden morning (time-of-day preset): warm key light, cool blue-violet fill.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look["ambient"]
	env.ambient_light_energy = 0.42
	env.adjustment_enabled = true
	env.adjustment_saturation = look["saturation"]
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.environment = env
	town.add_child(world_env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = look["sun"]
	sun.light_energy = look["sun_energy"]
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	town.add_child(sun)
	LookGrade.apply(world_env, sun, look["sky_horizon"])
