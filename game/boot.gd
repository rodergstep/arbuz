extends Node
## Starts the game in the right place: the Ukrainian village (prologue) until the prologue is
## done, then the English town.


func _ready() -> void:
	Looks.read(OS.get_cmdline_user_args())
	var scene: String = (
		Looks.england() if SaveSystem.has_encountered(GreyboxVillage.PROLOGUE_DONE) else Looks.village()
	)
	get_tree().change_scene_to_file.call_deferred(scene)
