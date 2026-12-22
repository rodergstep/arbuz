class_name Talks
extends Node
## Plays the conversations of content/talks/talks.csv: each row is one thing that happens (what the kinds
## mean: docs/contracts/content-resources.md). His own part is never judged; any sound counts.

## Everybody cheers at the end of a party.
signal cheered

const PATH: String = "res://content/talks/talks.csv"
const CARD_VIEW: Vector3 = Vector3(2.5, 2.2, 3.0)

var town: Town
var running: bool = false
var _mic: MicBubble
var _talks: Dictionary[StringName, Array] = {}


func setup(the_town: Town) -> void:
	town = the_town
	_load()
	_build_mic()


## His turn to speak: the microphone sign at the bottom of the screen.
func _build_mic() -> void:
	var hud: CanvasLayer = CanvasLayer.new()
	hud.layer = 4
	add_child(hud)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	center.position.y -= 160
	hud.add_child(center)
	_mic = MicBubble.new()
	center.add_child(_mic)


func _load() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	while not file.eof_reached():
		var cells: PackedStringArray = file.get_csv_line()
		if cells.size() < header.size():
			continue
		var row: Dictionary[String, String] = {}
		for i: int in header.size():
			row[header[i]] = cells[i]
		_talks.get_or_add(StringName(row["talk"]), []).append(row)


func start(talk_id: StringName) -> void:
	running = true
	town.hero.stop()
	town.hero.keyboard_enabled = false
	town.set_hint(null, "")
	Speech.stop()
	EventLog.log_event(&"talk", {"id": String(talk_id)})
	for row: Dictionary[String, String] in _talks.get(talk_id, []):
		await _play(row)
	running = false
	town.hero.keyboard_enabled = true
	town.quest.notify_talk_done()


func _play(row: Dictionary[String, String]) -> void:
	var npc: StoryNpc = town.friends.get(row["who"])
	var word: WordEntry = null if row["word"].is_empty() else WordDB.get_word(row["word"])
	match row["do"]:
		"card":
			var pos: Vector3 = npc.global_position
			if town.learning.request(word.id, pos, pos + CARD_VIEW, true):
				await town.learning.moment_closed
			return
		"greet":
			npc.face(town.hero.global_position)
			npc.wave(2.5)
		"thank":
			npc.wave(3.0)
			Sfx.play(&"chime")
		"party":
			for friend: StoryNpc in town.friends.values():
				friend.wave(4.0)
			cheered.emit()
	Speech.line(row["line"], word)
	await SayItBack.wait_until_quiet(self, _alive)
	if row["do"] == "ask":
		LearningTracker.record_heard(word.id)
		var heard: bool = await SayItBack.wait_for_word(self, word, _mic, _alive)
		await SayItBack.praise(self, word, heard, _alive)


func _alive() -> bool:
	return is_inside_tree()
