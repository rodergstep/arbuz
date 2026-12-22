class_name Looks
extends RefCounted
## Which look the game wears. The new one (realistic town, new people, animals and things, wooden
## and linen screens) is the default. The old look stays as a backup: start the game, or any
## tool in tools/, with the argument --old-look.

const OLD: String = "--old-look"


## Call before a town loads.
static func read(args: PackedStringArray) -> void:
	var on: bool = not args.has(OLD)
	PeopleModel.fresh = on
	RealMaterials.english = on
	UiTokens.crafted = on
