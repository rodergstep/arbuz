class_name CardView
extends RefCounted
## Finds a clear view for a learning card: the picture must show the word's own thing, so when a house,
## a fence, a tree or one of the heroes stands in between, the camera walks round the thing until it
## sees it.

## Things without a collision that can still hide something (fences, trunks) are in this group.
const HIDES: StringName = &"hides_things"
## Heroes without a body of their own (Tygrytsa) are in this group.
const PEOPLE: StringName = &"card_people"
const TURNS: Array[float] = [0, 25, -25, 50, -50, 80, -80, 115, -115, 150, -150, 180]
const PERSON_WIDTH: float = 0.75


## The best camera place for looking at `target`, starting from `view_from`.
static func clear(
	tree: SceneTree, space: PhysicsDirectSpaceState3D, target: Vector3, view_from: Vector3
) -> Vector3:
	var arm: Vector3 = view_from - target
	for turn: float in TURNS:
		var from: Vector3 = target + arm.rotated(Vector3.UP, deg_to_rad(turn))
		if sees(tree, space, target, from):
			return from
	# Shut in on all sides: look from above.
	return target + Vector3(arm.x * 0.3, arm.length() * 0.95, arm.z * 0.3)


static func sees(tree: SceneTree, space: PhysicsDirectSpaceState3D, target: Vector3, from: Vector3) -> bool:
	# What is this close to the middle of the thing belongs to the thing itself.
	var own: float = from.distance_to(target) * 0.4
	var end: Vector3 = target + (from - target).normalized() * own
	var mask: int = Blocks.LAYER_WORLD | Blocks.LAYER_HERO | Blocks.LAYER_CAR
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, end, mask)
	query.hit_from_inside = true
	if not space.intersect_ray(query).is_empty():
		return false
	for node: Node in tree.get_nodes_in_group(HIDES):
		var thing: VisualInstance3D = node as VisualInstance3D
		var inside: Transform3D = thing.global_transform.affine_inverse()
		if thing.get_aabb().grow(0.08).intersects_segment(inside * from, inside * end):
			return false
	for node: Node in tree.get_nodes_in_group(PEOPLE):
		var person: Vector3 = (node as Node3D).global_position + Vector3(0, 0.7, 0)
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(person, from, end)
		if near.distance_to(person) < PERSON_WIDTH:
			return false
	return true
