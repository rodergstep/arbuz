class_name CollectItem
extends Area3D
## A thing to find and collect in a chapter (an apple, an egg, the milk, the flour): a gentle
## glow and a hop like a find target; clicking it collects it (it hops into the air and fades).

signal collected(item: CollectItem)

## An animal trotting home, metres a second.
const HOME_SPEED: float = 3.2

var word_id: StringName
## Where it goes when collected (an animal trots home to the farm); unset = it flies away.
var home: Vector3 = Vector3.INF
var _art: Node3D
var _ring: MeshInstance3D
var _solid: StaticBody3D
var _collected: bool = false
var _time: float = 0.0


func setup(id: StringName) -> void:
	word_id = id
	collision_layer = Blocks.LAYER_PICKABLE
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.6, 1.6, 1.6)
	shape.shape = box
	shape.position.y = 0.6
	add_child(shape)
	_art = Props.make(id)
	add_child(_art)
	_solid = Solids.attach(self, String(id), true)
	var ring_mesh: CylinderMesh = CylinderMesh.new()
	ring_mesh.top_radius = 0.8
	ring_mesh.bottom_radius = 0.8
	ring_mesh.height = 0.02
	var ring: MeshInstance3D = Blocks.flat_mesh(ring_mesh, Color(1.0, 0.85, 0.4), Vector3(0, 0.03, 0))
	var ring_mat: StandardMaterial3D = ring.mesh.material
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color.a = 0.35
	add_child(ring)
	_ring = ring


func is_collected() -> bool:
	return _collected


func collect() -> void:
	if _collected:
		return
	_collected = true
	Sfx.play(&"pop")
	collected.emit(self)
	if _solid != null:
		_solid.queue_free()
		_solid = null
	if home != Vector3.INF:
		# Animals go back home and stay there.
		_ring.visible = false
		collision_layer = 0
		var walk: Tween = _walk_home()
		# Animals with a walk animation really walk home, then stand and graze.
		if ModelPainter.play(_art, "Walk"):
			walk.tween_callback(func() -> void: ModelPainter.play(_art, "Idle"))
		return
	var tween: Tween = create_tween()
	tween.tween_property(_art, "position:y", 2.2, 0.5).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_art, "scale", Vector3.ONE * 0.2, 0.5)
	tween.tween_callback(queue_free)


## Round houses and trees like everybody else, looking where it goes.
func _walk_home() -> Tween:
	var way: PathWalk = PathWalk.new()
	way.plan(get_world_3d().navigation_map, global_position, home)
	var walk: Tween = create_tween()
	var from: Vector3 = global_position
	for corner: Vector3 in way.corners(from, home):
		var to: Vector3 = Land.place(Vector3(corner.x, 0, corner.z))
		var leg: Vector3 = to - from
		if Vector2(leg.x, leg.z).length() < 0.05:
			continue
		var yaw: float = atan2(-leg.x, -leg.z)
		var turn: Callable = func(k: float) -> void: _art.rotation.y = lerp_angle(_art.rotation.y, yaw, k)
		walk.tween_property(self, "global_position", to, leg.length() / HOME_SPEED)
		walk.parallel().tween_method(turn, 0.0, 1.0, minf(0.5, leg.length() / HOME_SPEED))
		from = to
	return walk


func _process(delta: float) -> void:
	_time += delta
	if _collected:
		if home != Vector3.INF and _art.find_children("*", "AnimationPlayer", true, false).is_empty():
			_art.position.y = absf(sin(_time * 8.0)) * 0.12
		return
	if home != Vector3.INF:
		return  # A lost animal stands and waits, it doesn't spin like an apple.
	_art.position.y = 0.1 + absf(sin(_time * 2.0)) * 0.15
	_art.rotation.y += delta * 0.8
