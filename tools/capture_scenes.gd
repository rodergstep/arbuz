extends SceneTree
## Dev helper: pictures of the learning card's sentence scenes (CardStage) without playing up to them. Run:
## godot --audio-driver Dummy --path . --script res://tools/capture_scenes.gd --
## [--painted] [--people=new] [--frames=110] "It is day." ...
## Shots land in build/look/scene_<n>.png. --painted shows England's look.

const SIZE: Vector2i = Vector2i(694, 504)


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	root.set_disable_input(true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/look"))
	_run.call_deferred()


func _run() -> void:
	var stage_script: GDScript = load("res://game/ui/card_stage.gd")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	(load("res://game/art/painted_materials.gd") as GDScript).set("realistic", not args.has("--painted"))
	(load("res://game/art/people_model.gd") as GDScript).set("fresh", args.has("--people=new"))
	var number: int = 0
	var frames: int = 70
	for arg: String in args:
		if arg.begins_with("--frames="):
			frames = int(arg.substr(9))
	for sentence: String in args:
		if sentence.begins_with("--"):
			continue
		if not stage_script.call("has_scene", sentence):
			print("SCENE missing: ", sentence)
			continue
		var view: SubViewport = SubViewport.new()
		view.size = SIZE
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var camera: Camera3D = Camera3D.new()
		camera.fov = 45.0
		view.add_child(camera)
		var stage: Node3D = stage_script.new()
		view.add_child(stage)
		stage.call("show_sentence", sentence, camera)
		for i: int in frames:
			await process_frame
			if i > frames - 10:
				RenderingServer.force_draw(false)
		view.get_texture().get_image().save_png(
			ProjectSettings.globalize_path("res://build/look/scene_%d.png" % number)
		)
		print("SCENE %d %s" % [number, sentence])
		number += 1
		root.remove_child(view)
		view.queue_free()
	quit()
