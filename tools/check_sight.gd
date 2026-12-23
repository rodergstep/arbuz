extends SceneTree
## Is he, or his car, ever hidden from the play camera? Sight lines run from where the camera stands to
## his head and middle (or the car's roof and middle) at every named place, thing, bush and door, along all
## walkable ways and along every street, and are cut with the real triangles of everything that does not
## fade out by itself, from all eight sides, because the camera turns with him.
## Lists the hidden points; nothing is drawn and the real save is not touched.
##   Godot --headless --audio-driver Dummy --path . --script res://tools/check_sight.gd -- --town=ukraine

## Metres between the points along a way.
const STEP: float = 2.0
## Smaller things may cover him for a moment.
const SMALL: float = 0.9
const TOWNS: Dictionary[String, String] = {
	"ukraine": "res://game/world/ukraine_village/hill_village.tscn",
	"england": "res://game/world/england/harbour_town.tscn",
}

var _camera: GDScript
var _things: Array[Dictionary] = []
## Where the bushes stand: he may stand on every side of each.
var _bushes: PackedVector3Array = PackedVector3Array()
var _meshes: Dictionary[Mesh, TriangleMesh] = {}


func _initialize() -> void:
	var save: Node = root.get_node("SaveSystem")
	save.set("save_dir", "user://dev_saves/sight")
	save.call("load_profile")
	root.get_node("EventLog").set("log_dir", "user://dev_logs")
	_run.call_deferred()


func _run() -> void:
	var wanted: String = "ukraine"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--town="):
			wanted = arg.trim_prefix("--town=")
	var town: Node3D = (load(TOWNS[wanted]) as PackedScene).instantiate()
	root.add_child(town)
	for i: int in 5:
		await physics_frame
	_gather(town)
	_camera = load("res://game/world/play_camera.gd")
	var on_foot: Vector3 = _camera.call("walk_offset")
	var in_car: Vector3 = _camera.call("drive_offset")
	var walks: Dictionary[String, Vector3] = _spots(town)
	var drives: Dictionary[String, Vector3] = {}
	for way: Array in town.call("ways_to_check"):
		var points: PackedVector3Array = way[1]
		var since: float = STEP
		for i: int in points.size():
			since += points[i].distance_to(points[maxi(i - 1, 0)])
			if since >= STEP:
				since = 0.0
				var key: String = "%s %d" % [way[0], i]
				walks[key] = points[i]
				if way[2]:
					drives[key] = points[i]
	var hidden: int = 0
	for side: int in 8:
		var turn: Basis = Basis(Vector3.UP, side * PI / 4.0)
		hidden += _look(walks, turn * on_foot, [1.15, 0.6], "walk %d°" % (side * 45))
		hidden += _look(drives, turn * in_car, [1.25, 0.7], "drive %d°" % (side * 45))
	print("SIGHT %s: %d points, %d hidden" % [wanted, walks.size() + drives.size(), hidden])
	quit(mini(hidden, 1))


## Everything he walks to: named places, treasures, learning spots, things to click and the bushes' sides.
func _spots(town: Node3D) -> Dictionary[String, Vector3]:
	var out: Dictionary[String, Vector3] = {}
	var places: Dictionary = town.get("places")
	for key: StringName in places:
		if not String(key).begins_with("ferry"):
			out["place " + key] = places[key]
	for row: Array in town.get("treasures"):
		out["treasure " + row[0]] = row[1]
	for row: Array in town.get("learning_spots"):
		out["spot %s %s" % [row[0], row[1]]] = row[1]
	for bush: Vector3 in _bushes:
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			if town.call("may_stand", bush + side * 1.3):
				out["bush %s %s" % [bush.snappedf(0.1), side]] = _place(bush + side * 1.3)
	for node: Node in town.find_children("*", "Area3D", true, false):
		if node.has_method("picture_view"):
			var at: Vector3 = (node as Node3D).global_position
			out["thing %s %s" % [node.get("word_id"), at.snappedf(0.1)]] = _place(at + Vector3(0, 0, 1.3))
	return out


## (By path: a tool script is read before the game's autoloads exist.)
func _place(at: Vector3) -> Vector3:
	return (load("res://game/world/land.gd") as GDScript).call("place", at)


func _gather(town: Node3D) -> void:
	var names: Dictionary[Mesh, String] = {}
	var known: Dictionary = (load("res://game/art/real_materials.gd") as GDScript).get("_meshes")
	for key: String in known:
		names[known[key]] = key.get_slice("|", 0)
	for node: Node in town.find_children("*", "GeometryInstance3D", true, false):
		var part: GeometryInstance3D = node
		if (
			part is MultiMeshInstance3D
			and names.get((part as MultiMeshInstance3D).multimesh.mesh, "") == "bush"
		):
			var row: MultiMesh = (part as MultiMeshInstance3D).multimesh
			for i: int in row.instance_count:
				_bushes.append((part.global_transform * row.get_instance_transform(i)).origin)
		if part.is_in_group(&"fades") or float(_shader_flag(part)) > 0.5:
			continue
		if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if part.visibility_range_begin > 1.0:
			continue
		if part is MultiMeshInstance3D:
			var many: MultiMesh = (part as MultiMeshInstance3D).multimesh
			for i: int in many.instance_count:
				_add(
					names.get(many.mesh, "?"),
					many.mesh,
					part.global_transform * many.get_instance_transform(i)
				)
		elif part is MeshInstance3D and (part as MeshInstance3D).mesh != null:
			var one: MeshInstance3D = part
			if one.is_visible_in_tree() and not _moves(one, town):
				_add(names.get(one.mesh, String(one.name)), one.mesh, one.global_transform)


func _shader_flag(part: GeometryInstance3D) -> float:
	var flag: Variant = part.get_instance_shader_parameter(&"occlude")
	return 0.0 if flag == null else float(flag)


## People, animals and vehicles walk away again.
func _moves(node: Node, town: Node) -> bool:
	var at: Node = node
	while at != town and at != null:
		if at is CharacterBody3D or at == town.get("companion") or at.has_method("add_wanderer"):
			return true
		at = at.get_parent()
	return false


func _add(model: String, mesh: Mesh, at: Transform3D) -> void:
	var box: AABB = at * mesh.get_aabb()
	# The ground itself is checked too; grass, flowers and small things are not in the way.
	if maxf(box.size.x, box.size.z) < 40.0 and (box.size.y < SMALL or model.begins_with("grass")):
		return
	if model.begins_with("wheat") or model == "reeds" or model.begins_with("tree_far"):
		return
	_things.append({"name": model, "mesh": mesh, "at": at, "box": box})


func _look(points: Dictionary[String, Vector3], offset: Vector3, heights: Array[float], how: String) -> int:
	var hidden: int = 0
	for key: String in points:
		var eye: Vector3 = points[key] + offset
		eye.y += float(_camera.call("lift", points[key], offset))
		var by: Dictionary[String, bool] = {}
		for high: float in heights:
			for thing: Dictionary in _things:
				if _cuts(thing, eye, points[key] + Vector3(0, high, 0)):
					by[thing["name"]] = true
			for thing: Dictionary in _things:
				if (
					not String(thing["name"]).begins_with("@")
					and String(thing["name"]) != "bush"
					and (thing["box"] as AABB).get_shortest_axis_size() > 0.9
					and (thing["box"] as AABB).grow(-0.4).has_point(eye)
				):
					if (thing["box"] as AABB).size.x < 20.0:
						by["inside " + thing["name"]] = true
		if not by.is_empty():
			hidden += 1
			print("HIDDEN %s %s at %s by %s" % [how, key, points[key].snappedf(0.1), ", ".join(by.keys())])
	return hidden


func _cuts(thing: Dictionary, from: Vector3, to: Vector3) -> bool:
	if not (thing["box"] as AABB).intersects_segment(from, to):
		return false
	# What he has come to look at stands right by him.
	var at: Vector3 = (thing["at"] as Transform3D).origin
	if Vector2(at.x - to.x, at.z - to.z).length() < 1.4:
		return false
	var mesh: Mesh = thing["mesh"]
	if not _meshes.has(mesh):
		_meshes[mesh] = mesh.generate_triangle_mesh()
	if _meshes[mesh] == null:
		return false
	var back: Transform3D = (thing["at"] as Transform3D).affine_inverse()
	return not _meshes[mesh].intersect_segment(back * from, back * to).is_empty()
