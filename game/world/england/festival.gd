class_name Festival
extends Node3D
## The finale on the square: the decoration, and every friend he helped gathered round it. This node
## stands four metres behind the clock tower's middle; all its spots are measured from there.

const BEHIND_TOWER: Vector3 = Vector3(0, 0, -4)
const SPOTS: Dictionary[String, Vector3] = {
	"postman": Vector3(-6, 0, 9.5),
	"baker": Vector3(-4, 0, 7.6),
	"toy_maker": Vector3(-1.8, 0, 6.8),
	"clock_maker": Vector3(1.8, 0, 6.8),
	"farmer": Vector3(4, 0, 7.6),
}
## Where he stands to be greeted.
const HERO: Vector3 = Vector3(0, 0, 12)


## Dresses the square and gathers the friends: they walk in, or already stand there when `walk` is false.
func start(town: Town, walk: bool) -> void:
	var decor: FestivalDecor = FestivalDecor.new()
	add_child(decor)
	town.talks.cheered.connect(decor.cheer)
	town.add_friend("postman", position + SPOTS["postman"] + Vector3(-8, 0, 4))
	for who: String in SPOTS:
		var npc: StoryNpc = town.friends[who]
		var spot: Vector3 = position + SPOTS[who]
		if not walk:
			npc.global_position = spot
			npc.face(position + HERO)
			continue
		# Each friend walks in from just off the square (or from close by, like the clock maker).
		if npc.global_position.distance_to(spot) > 8.0:
			npc.global_position = spot + (SPOTS[who] + BEHIND_TOWER).normalized() * 7.0
		npc.walk_to(spot, 3.0, position + HERO)
	# Everybody and everything has a new place: plan the ways anew when they stand.
	get_tree().create_timer(3.2 if walk else 0.1).timeout.connect(town.plan_ways)
