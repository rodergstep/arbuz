class_name LearningCard
extends CanvasLayer
## A learning moment, in English (Ukrainian only the first time he meets the word): a big card
## with a live picture of the real thing in the world and the English word, then asks him to say it, then
## short English sentences that use the word, each acted out as a little scene in the picture
## while it is spoken (CardStage; the live picture stays when a sentence has no scene). Tap, click or
## Space skips. The game waits behind it.

signal opened
signal closed(word_id: StringName, skipped: bool)

## Where things sit on the card picture (assets/ui/learning_card.png, made by tools/blender/render_ui.py).
const CARD_SIZE: Vector2 = Vector2(1160, 610)
const PICTURE: Rect2 = Rect2(53, 53, 694, 504)
const WORDS: Rect2 = Rect2(774, 98, 346, 414)
const PICTURE_WINDOW: Shader = preload("res://game/ui/picture_window.gdshader")
const MAX_SENTENCES: int = 2
## Things that guide him in the world (Tygrytsa's pointer) and don't belong in the picture.
const GUIDE_LAYER: int = 11
const LINE_PAUSE: float = 0.5
const SILENT_LINE_SECONDS: float = 2.2

var is_open: bool = false

var _panel: Control
var _still: WorldStill
var _viewport: SubViewport
var _camera: Camera3D
var _word_en: Label
var _word_uk: Label
var _first_time: bool = false
var _mic: MicBubble
var _sentence: Label
var _entry: WordEntry
var _skipped: bool = false
var _run: int = 0
var _stage: CardStage


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	_still = WorldStill.new()
	root.add_child(_still)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	_panel = Control.new()
	_panel.custom_minimum_size = CARD_SIZE
	_panel.pivot_offset = CARD_SIZE / 2.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_panel)
	for look: StringName in [&"CardShadow", &"CardPanel"]:
		var layer_panel: Panel = Panel.new()
		layer_panel.theme_type_variation = look
		layer_panel.size = CARD_SIZE
		layer_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		layer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(layer_panel)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(PICTURE.size)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var picture: TextureRect = TextureRect.new()
	picture.texture = _viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = PICTURE.position
	picture.size = PICTURE.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass: ShaderMaterial = ShaderMaterial.new()
	glass.shader = PICTURE_WINDOW
	glass.set_shader_parameter(&"size", PICTURE.size)
	picture.material = glass
	_panel.add_child(picture)
	_camera = Camera3D.new()
	_camera.fov = 45.0
	_camera.set_cull_mask_value(GUIDE_LAYER, false)
	_viewport.add_child(_camera)
	var words: VBoxContainer = VBoxContainer.new()
	words.position = WORDS.position
	words.size = WORDS.size
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6)
	_panel.add_child(words)
	_word_en = _label(&"CardWord")
	words.add_child(_word_en)
	_word_uk = _label(&"CardWordUk")
	words.add_child(_word_uk)
	_mic = MicBubble.new()
	_mic.shown = false
	words.add_child(_mic)
	_sentence = _label(&"CardSentence")
	_sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sentence.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sentence.custom_minimum_size = Vector2(WORDS.size.x, 126)
	words.add_child(_sentence)
	visible = false


## Opens the card for a word; focus is the point to picture, view_from where the picture's
## camera stands.
func open(entry: WordEntry, focus: Vector3, view_from: Vector3) -> void:
	_entry = entry
	_run += 1
	is_open = true
	opened.emit()
	_still.freeze()
	_skipped = false
	_viewport.world_3d = get_viewport().world_3d
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var target: Vector3 = focus + Vector3(0, 0.8, 0)
	var space: PhysicsDirectSpaceState3D = _viewport.world_3d.direct_space_state
	_camera.global_position = CardView.clear(get_tree(), space, target, view_from)
	_camera.look_at(target)
	_camera.current = true
	# As many real pixels as the window shows, so the picture stays crisp on a big screen.
	var zoom: float = clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 2.0)
	_viewport.size = Vector2i(PICTURE.size * zoom)
	if not _is_there(entry.id, focus):
		# A door or a person teaches this word: the thing itself must be seen from the first moment.
		for sentence: String in entry.examples_en:
			if CardStage.has_scene(sentence):
				_act_out(sentence)
				break
	_word_en.text = entry.en
	_fit_word()
	var key: String = "word:%s" % entry.id
	_first_time = not SaveSystem.has_encountered(key)
	_word_uk.text = entry.uk
	_word_uk.visible = _first_time
	_sentence.text = ""
	visible = true
	_panel.scale = Vector2(0.86, 0.86)
	var tween: Tween = create_tween().set_parallel()
	(
		tween
		. tween_property(_panel, "scale", Vector2.ONE, UiTokens.MOTION_TRANSITION)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	Sfx.play(&"chime")
	EventLog.log_event(&"learning_moment", {"word_id": String(entry.id)})
	LearningTracker.record_heard(entry.id)
	_play(_run)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_run += 1
	Speech.stop()
	VoiceListener.cancel()
	_mic.shown = false
	visible = false
	_still.thaw()
	_leave_stage()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	EventLog.log_event(&"learning_moment_closed", {"word_id": String(_entry.id), "skipped": _skipped})
	closed.emit(_entry.id, _skipped)


## No skip for the child: the card finishes when he has said the word and heard the sentences.
## A parent can close it with the parent gate (Ctrl + Shift + P held), see ParentGate.
func parent_close() -> void:
	if is_open:
		_skipped = true
		EventLog.log_event(&"learning_moment_parent_closed", {"word_id": String(_entry.id)})
		close()


func _play(run: int) -> void:
	# The first time he meets a word: Ukrainian first (and the Ukrainian word on the card).
	# "This is a push" is no English: of an action he hears that he can do it.
	var action: bool = _entry.topic == &"actions"
	if _first_time:
		var first: String = "card:i_can" if action else "card:first"
		await _line(Speech.text(first, Speech.LANG_UK, _entry), Speech.LANG_UK, run)
	if run == _run:
		SaveSystem.mark_encountered("word:%s" % _entry.id)
	var this_is: String = "card:i_can" if action else "card:this_is"
	await _line(Speech.text(this_is, Speech.LANG_EN, _entry), Speech.LANG_EN, run)
	await _line(_entry.en, Speech.LANG_EN, run)
	# Say it back: the card waits until he says the word (any sound counts, never judged),
	# asking again gently. Without a microphone it praises after one wait so nobody gets stuck.
	await _line(Speech.text("card:say_it", Speech.LANG_EN, _entry), Speech.LANG_EN, run)
	var heard: bool = await SayItBack.wait_for_word(self, _entry, _mic, func() -> bool: return run == _run)
	if run != _run:
		return
	if heard:
		Sfx.play(&"chime")
		_celebrate()
	await _line(Speech.text(SayItBack.praise_key(heard), Speech.LANG_EN, _entry), Speech.LANG_EN, run)
	var sentences: PackedStringArray = _entry.examples_en.duplicate()
	if sentences.size() > MAX_SENTENCES:
		sentences = sentences.slice(0, MAX_SENTENCES)
	var own_sound: String = _sentence_with_sound(sentences)
	for sentence: String in sentences:
		if run != _run:
			return
		_sentence.text = sentence
		_act_out(sentence)
		await _line(sentence, Speech.LANG_EN, run)
		var stay: float = 1.5 if _stage != null else 0.0
		if run == _run and sentence == own_sound:
			var sound: StringName = Sfx.of_word(_entry.id)
			Sfx.play(sound)
			stay = clampf(Sfx.seconds(sound) + 0.4, 1.5, 3.2)
		if run == _run and stay > 0.0:
			# Let the little scene play on for a moment after the words.
			await get_tree().create_timer(stay, true).timeout
	if run == _run:
		await get_tree().create_timer(1.2, true).timeout
	# Never closes behind the pause screen: that would leave the town paused with no card.
	while run == _run and PauseOverlay.active:
		await get_tree().create_timer(0.2, true).timeout
	if run == _run:
		close()


## After which sentence the thing itself is heard ("The cow says moo." Moo!), "" when it makes no sound.
func _sentence_with_sound(sentences: PackedStringArray) -> String:
	if sentences.is_empty() or Sfx.of_word(_entry.id) == &"":
		return ""
	for sentence: String in sentences:
		if sentence.contains(" says "):
			return sentence
	return sentences[0]


## Speaks one line and waits until it is done (or for a fixed time when there is no voice).
func _line(text: String, lang: StringName, run: int) -> void:
	if run != _run:
		return
	Speech.say(text, lang)
	if not Speech.can_speak(lang):
		await get_tree().create_timer(SILENT_LINE_SECONDS, true).timeout
	else:
		# The voice starts a moment after the request; then wait until it finishes.
		await get_tree().create_timer(0.3, true).timeout
		while run == _run and Speech.is_speaking():
			await get_tree().create_timer(0.1, true).timeout
	while run == _run and PauseOverlay.active:
		await get_tree().create_timer(0.2, true).timeout
	if run == _run:
		await get_tree().create_timer(LINE_PAUSE, true).timeout


## True when the thing the word names stands where the live picture looks.
func _is_there(word_id: StringName, focus: Vector3) -> bool:
	if word_id == &"car":
		return true  # His own car, which the town finds itself.
	for node: Node in get_tree().get_nodes_in_group(Clickable.GROUP):
		var thing: Clickable = node as Clickable
		if thing != null and thing.word_id == word_id and thing.is_visible_in_tree():
			if (
				thing.global_position.distance_to(focus) < 6.0
				or thing.picture_focus().distance_to(focus) < 3.0
			):
				return true
	return false


## Shows the sentence happening in the picture, in the stage's own little world.
func _act_out(sentence: String) -> void:
	if not CardStage.has_scene(sentence):
		return
	if _stage == null:
		_viewport.world_3d = World3D.new()
		_stage = CardStage.new()
		_viewport.add_child(_stage)
	_stage.show_sentence(sentence, _camera)


func _leave_stage() -> void:
	if _stage == null:
		return
	_viewport.remove_child(_stage)
	_stage.queue_free()
	_stage = null


## He said it: the word glows warmly for a moment. Nothing moves or changes size, so the text
## never jumps (playtest: a growing word looked like jumping).
func _celebrate() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_word_en, "modulate", Color(1.25, 1.15, 0.8), 0.2)
	tween.tween_property(_word_en, "modulate", Color.WHITE, 0.6)


## Long words ("butterfly", "clock maker") get smaller letters once, before the card is seen.
func _fit_word() -> void:
	_word_en.remove_theme_font_size_override("font_size")
	var font: Font = _word_en.get_theme_font("font")
	var font_size: int = _word_en.get_theme_font_size("font_size")
	var width: float = font.get_string_size(_word_en.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > WORDS.size.x - 8.0:
		var fitted: int = floori(font_size * (WORDS.size.x - 8.0) / width)
		_word_en.add_theme_font_size_override("font_size", fitted)


func _label(look: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = look
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
