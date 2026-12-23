class_name MapCar
extends Control
## His own car, small, on the journey map: a live picture in the paint he chose, seen like the houses.

## The camera of tools/blender/render_map.py looks down at this angle.
const TILT: float = 43.0
const VIEW: Vector2i = Vector2i(120, 100)
## Metres across the picture.
const ACROSS: float = 5.0

var _car: Node3D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color(0.05, 0.1, 0.0, 0.5), Color(0.05, 0.1, 0.0, 0.0)])
	fade.offsets = PackedFloat32Array([0.35, 1.0])
	var round_fade: GradientTexture2D = GradientTexture2D.new()
	round_fade.gradient = fade
	round_fade.fill = GradientTexture2D.FILL_RADIAL
	round_fade.fill_from = Vector2(0.5, 0.5)
	round_fade.fill_to = Vector2(1.0, 0.5)
	var shadow: TextureRect = TextureRect.new()
	shadow.texture = round_fade
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.size = Vector2(92, 58)
	shadow.position = Vector2(-42, -26)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)
	var frame: SubViewportContainer = SubViewportContainer.new()
	frame.stretch = true
	frame.size = Vector2(VIEW)
	# The car's wheels stand on this control's own point.
	frame.position = -Vector2(VIEW) / 2.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var world: SubViewport = SubViewport.new()
	world.own_world_3d = true
	world.transparent_bg = true
	world.msaa_3d = Viewport.MSAA_4X
	frame.add_child(world)
	_car = Models.make("car_own")
	_paint()
	world.add_child(_car)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -40, 0)
	sun.light_energy = 1.3
	world.add_child(sun)
	world.add_child(Album.daylight())
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = ACROSS
	var back: Vector3 = Vector3(0, sin(deg_to_rad(TILT)), cos(deg_to_rad(TILT))) * 10.0
	camera.look_at_from_position(back, Vector3.ZERO)
	world.add_child(camera)


func _paint() -> void:
	if not SaveSystem.settings.has("car_color"):
		return
	var shell: MeshInstance3D = _car.get_child(0)
	var paint: Material = RealMaterials.get_material("car_paint")
	for i: int in shell.mesh.get_surface_count():
		if shell.mesh.surface_get_material(i) == paint:
			var mine: StandardMaterial3D = paint.duplicate()
			mine.albedo_color = Color.html(String(SaveSystem.settings["car_color"]))
			shell.set_surface_override_material(i, mine)


## Turns it along a direction on the picture.
func face(way: Vector2) -> void:
	_car.rotation.y = atan2(way.x, way.y / sin(deg_to_rad(TILT)))
