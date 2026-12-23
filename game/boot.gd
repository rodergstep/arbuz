extends Node
## Starts the game in the right place: the Ukrainian village (prologue) until the prologue is
## done, then the English town. The town opens behind the title screen, on the whole screen, so that a
## click never lands beside the game. `--windowed` keeps the window; the tools (`--script`) keep it too,
## and go on behind other windows.

const WINDOWED: String = "--windowed"


func _ready() -> void:
	Town.with_title = true
	var by_tool: bool = get_tree().get_script() != null
	PauseOverlay.when_away = not by_tool
	if not (by_tool or OS.get_cmdline_user_args().has(WINDOWED) or DisplayServer.get_name() == "headless"):
		# The exclusive kind also keeps the Mac's Dock and menu bar away from the edges.
		get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	var town: String = Town.ENGLAND if SaveSystem.has_encountered(Town.PROLOGUE_DONE) else Town.VILLAGE
	get_tree().change_scene_to_file.call_deferred(town)
