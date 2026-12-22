class_name Looks
extends RefCounted
## Which look the game wears. The new one (realistic town, new people, animals and things, wooden
## and linen screens) is the default. The old look stays as a backup: start the game, or any
## tool in tools/, with the argument --old-look.

const OLD: String = "--old-look"
const HILL_VILLAGE: String = "res://game/world/ukraine_village/hill_village.tscn"
const HARBOUR_TOWN: String = "res://game/world/england/harbour_town.tscn"
const FLAT_TOWN: String = "res://game/world/england/england_town.tscn"
const FLAT_VILLAGE: String = "res://game/world/greybox/greybox_village.tscn"


## Call before a town loads.
static func read(args: PackedStringArray) -> void:
	var on: bool = not args.has(OLD)
	PeopleModel.fresh = on
	RealMaterials.english = on
	UiTokens.crafted = on


## The Ukrainian village: on its hills, or the old flat one.
static func village() -> String:
	return HILL_VILLAGE if PeopleModel.fresh else FLAT_VILLAGE


## The English town: round its harbour, or the old flat one.
static func england() -> String:
	return HARBOUR_TOWN if RealMaterials.english else FLAT_TOWN
