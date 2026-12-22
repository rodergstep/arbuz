extends Node
## Starts the game in the right place: the Ukrainian village (prologue) until the prologue is
## done, then the English town.


func _ready() -> void:
	var town: String = Town.ENGLAND if SaveSystem.has_encountered(Town.PROLOGUE_DONE) else Town.VILLAGE
	get_tree().change_scene_to_file.call_deferred(town)
