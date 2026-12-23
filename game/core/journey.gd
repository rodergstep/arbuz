class_name Journey
extends RefCounted
## The whole way through the game, place by place, and how far he has come: what the map (JourneyMap)
## shows. A place is finished when its chapter is (the chapter's done_key in the save).

## In the order of the story: [id, the save key of its chapter, where it stands on the map's picture].
## The positions are the ones of tools/blender/render_map.py.
const PLACES: Array[Array] = [
	[&"village", "chapter:prologue", Vector2(178, 420)],
	[&"bakery", "chapter:bakery", Vector2(448, 500)],
	[&"toys", "chapter:balloons", Vector2(560, 262)],
	[&"farm", "chapter:animals", Vector2(752, 500)],
	[&"clock", "chapter:clock", Vector2(862, 280)],
	[&"party", "chapter:festival", Vector2(1022, 462)],
]
## Remembered once he has seen a finished place get its star.
const STAR: String = "star:"

## Set when he travels to another town: it opens with the map.
static var arriving: bool = false


static func is_done(index: int) -> bool:
	return SaveSystem.has_encountered(PLACES[index][1])


## The first place he hasn't finished; the last one when everything is.
static func next() -> int:
	for i: int in PLACES.size():
		if not is_done(i):
			return i
	return PLACES.size() - 1


## Something is finished: there is a way to show.
static func begun() -> bool:
	return next() > 0


static func all_done() -> bool:
	return is_done(next())


static func has_star(index: int) -> bool:
	return SaveSystem.has_encountered(STAR + String(PLACES[index][0]))


static func give_star(index: int) -> void:
	SaveSystem.mark_encountered(STAR + String(PLACES[index][0]))
