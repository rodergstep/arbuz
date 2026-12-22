class_name Clickable
extends Area3D
## A thing in the world that reacts when clicked (a pop, a squash, its written word for a
## moment). What it teaches is decided by the scene: normally a learning moment for word_id.

signal clicked(word_id: StringName)

## Everything clickable in the town, wherever it hangs in the tree.
const GROUP: StringName = &"clickables"
const LABEL_SECONDS: float = 2.5
## A click counts this near to what he sees of the thing (metres each way), and a tiny thing is never
## smaller than LEAST to click.
const PICK_EDGE: float = 0.12
const LEAST: float = 0.7

@export var word_id: StringName
@export var word_uk: String
@export var word_en: String

var visual: Node3D
## It looks along -z (animals, people, vehicles): its picture is taken from the front.
var has_face: bool = false
var _label: Label3D
var _label_timer: float = 0.0
var _height: float = 2.0
var _footprint: float = 1.0
var _highlight: StandardMaterial3D
var _highlight_time: float = 0.0
var _hop_timer: float = 0.0
var _ring: MeshInstance3D
var _size: Vector3


## Builds the pick area around the given visual; height places the word label.
func setup(id: StringName, uk: String, en: String, art: Node3D, pick_size: Vector3) -> void:
	word_id = id
	word_uk = uk
	word_en = en
	visual = art
	add_to_group(GROUP)
	if Sfx.ANIMAL_KINDS.has(id):
		add_to_group(Sfx.ANIMALS)
	_size = pick_size
	_height = pick_size.y + 0.6
	_footprint = maxf(pick_size.x, pick_size.z) / 2.0
	add_child(art)
	collision_layer = Blocks.LAYER_PICKABLE
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = pick_size
	shape.shape = box
	shape.position.y = pick_size.y / 2.0
	add_child(shape)
	_fit_pick.call_deferred(shape)


## Only a click on the thing itself opens its card: the pick box shrinks to what is drawn.
func _fit_pick(shape: CollisionShape3D) -> void:
	if not is_inside_tree() or visual == null:
		return
	var seen: AABB = AABB()
	var home: Transform3D = global_transform.affine_inverse()
	for node: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node
		var part: AABB = home * mesh.global_transform * mesh.get_aabb()
		seen = part if seen.size == Vector3.ZERO else seen.merge(part)
	if seen.size == Vector3.ZERO:
		return  # The town draws it (a house): the given area stands.
	var size: Vector3 = (seen.size + Vector3.ONE * PICK_EDGE * 2.0).max(Vector3.ONE * LEAST)
	var box: BoxShape3D = shape.shape
	box.size = size.min(_size)
	shape.position = seen.get_center()
	if seen.size.y > _size.y:
		# Of a tall thing (a tree) the lower part counts, as before.
		shape.position.y = seen.position.y + box.size.y / 2.0


## The thing he stands closest to, within `reach` metres of its edge (for keyboard and gamepad).
static func nearest(tree: SceneTree, from: Vector3, reach: float) -> Clickable:
	var best: Clickable = null
	for node: Node in tree.get_nodes_in_group(GROUP):
		var thing: Clickable = node
		var away: float = thing.global_position.distance_to(from) - thing._footprint
		if away < reach and thing.is_visible_in_tree():
			reach = away
			best = thing
	return best


func activate(show_word: bool = true) -> void:
	Sfx.play(&"pop")
	EventLog.log_event(&"object_clicked", {"word_id": String(word_id)})
	clicked.emit(word_id)
	if show_word:
		_show_label()
	if visual != null:
		var tween: Tween = create_tween()
		tween.tween_property(visual, "scale", Vector3(1.15, 0.85, 1.15), 0.08)
		tween.tween_property(visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(
			Tween.EASE_OUT
		)


## The point a learning card looks at (the card itself looks 0.8 m above it): the middle of the thing.
func picture_focus() -> Vector3:
	var box: AABB = _box()
	return global_position if box.size == Vector3.ZERO else box.get_center() - Vector3(0, 0.8, 0)


## A good camera spot for picturing this thing, scaled to its size: a hen fills the picture too.
func picture_view() -> Vector3:
	var box: AABB = _box()
	var distance: float = clampf(_height * 1.3, 2.5, 9.0)
	var target: Vector3 = global_position
	if box.size != Vector3.ZERO:
		distance = clampf(box.size.length() * 1.75, 1.5, 12.0)
		target = box.get_center()
	var side: Vector3 = Vector3(0.55, 0.42, 0.67)
	if has_face:
		side = Basis(Vector3.UP, global_rotation.y) * Vector3(0.62, 0.32, -0.8)
	return target + side.normalized() * distance


## The space it takes up in the world: its look, or its pick area when the town draws it (a house).
func _box() -> AABB:
	var box: AABB = AABB() if visual == null else box_of(visual)
	if box.size == Vector3.ZERO and _size != Vector3.ZERO:
		return AABB(global_position - Vector3(_size.x, 0.0, _size.z) / 2.0, _size)
	return box


## The world box round everything drawn under `art`.
static func box_of(art: Node3D) -> AABB:
	var box: AABB = AABB()
	for node: Node in art.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


## Says the word aloud (used when no learning moment can open).
func say_name() -> void:
	Speech.line("thing:click", WordDB.get_word(word_id), true, "word:%s" % word_id)


## A gentle "this one" sign for find tasks: a soft warm glow that breathes and a small hop now
## and then. Not a giveaway: the glow stays faint (the strong marker comes only after 2 misses).
func set_highlight(on: bool) -> void:
	if on and _highlight == null:
		_highlight = StandardMaterial3D.new()
		_highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_highlight.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_highlight.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_highlight.albedo_color = Color(1.0, 0.85, 0.4, 0.0)
		_highlight_time = 0.0
		_hop_timer = 1.5
		var disc: CylinderMesh = CylinderMesh.new()
		# Wider than the thing itself, so the ring shows even around a house.
		disc.top_radius = _footprint + 0.6
		disc.bottom_radius = _footprint + 0.6
		disc.height = 0.02
		_ring = Blocks.flat_mesh(disc, Color(1.0, 0.85, 0.4), Vector3(0, 0.03, 0))
		var ring_mat: StandardMaterial3D = _ring.mesh.material
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		add_child(_ring)
	elif not on:
		_highlight = null
		if _ring != null:
			_ring.queue_free()
			_ring = null
	if visual != null:
		for mesh: Node in visual.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_overlay = _highlight


func _show_label() -> void:
	if _label == null:
		_label = Blocks.label("", _height, 72)
		add_child(_label)
	_label.text = word_en
	_label.visible = true
	_label_timer = LABEL_SECONDS


func _process(delta: float) -> void:
	if _highlight != null:
		_highlight_time += delta
		var breath: float = 0.5 + 0.5 * sin(_highlight_time * 2.4)
		_highlight.albedo_color.a = 0.22 + 0.18 * breath
		if _ring != null:
			(_ring.mesh.material as StandardMaterial3D).albedo_color.a = 0.25 + 0.2 * breath
			_ring.scale = Vector3.ONE * (1.0 + 0.12 * breath)
		_hop_timer -= delta
		if _hop_timer <= 0.0 and visual != null:
			_hop_timer = 4.0
			var hop: Tween = create_tween()
			hop.tween_property(visual, "position:y", 0.25, 0.18).set_ease(Tween.EASE_OUT)
			hop.tween_property(visual, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE)
	if _label_timer > 0.0:
		_label_timer -= delta
		if _label_timer <= 0.0:
			_label.visible = false
