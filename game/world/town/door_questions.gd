class_name DoorQuestions
extends Node
## The town's password door and what it asks. Teach before test: only words he has already met; if there is
## none yet, one is taught right here first.

const OPTIONS: int = 3

var town: Town
var door: PasswordDoor
var _last_word: StringName = &""


func setup(the_town: Town) -> void:
	town = the_town
	door = PasswordDoor.new()
	door.leaf = town.door_leaf
	town.add_child(door)
	door.position = town.door_pos + Vector3(0, 0, 0.1)
	door.cards_shown.connect(_on_cards_shown)
	door.cards_hidden.connect(_on_cards_hidden)
	door.opened.connect(func(_word: StringName, _wrong: int) -> void: town.quest.notify_door_opened())
	door.wants_question.connect(_on_wants_question)


## If he is already standing at the door when the quest gets there, ask now.
func ask_if_waiting() -> void:
	if door.is_hero_inside() and not door.is_active():
		_on_wants_question.call_deferred()


func _on_cards_shown() -> void:
	town.hero.stop()
	town.hero.keyboard_enabled = false
	town.quest.notify_door_question()


## He answered, or walked away from the asking door: then the quest calls him back to it.
func _on_cards_hidden() -> void:
	town.hero.keyboard_enabled = true
	town.quest.notify_door_left()


## The door only asks when the quest is at it (walking to the door, or the door step), so
## passing by during another task never pops the cards up.
func _quest_is_here() -> bool:
	var step: QuestStep = town.quest.current() if town.quest != null else null
	if step == null:
		return false
	return step.kind == QuestStep.Kind.OPEN_DOOR or town.quest.next_is(QuestStep.Kind.OPEN_DOOR)


func _on_wants_question() -> void:
	if not _quest_is_here():
		return
	var words: Array[StringName] = town.door_words
	var taught: Array[StringName] = town.learning.taught_words().filter(
		func(w: StringName) -> bool: return words.has(w) and w != _last_word
	)
	if not taught.is_empty():
		# Smart repetition: the word he most needs (lowest box, longest ago) comes first.
		ask(LearningTracker.most_needed(taught)[0])
		return
	# Nothing taught yet: teach a word right here, then ask it.
	var fresh: Array[StringName] = words.filter(func(w: StringName) -> bool: return w != _last_word)
	var word: StringName = fresh.pick_random()
	Speech.line("line:teach", null, true)
	var picture: Array = town.picture_of(word)
	if town.learning.request(word, picture[0], picture[1]):
		town.learning.moment_closed.connect(_on_taught, CONNECT_ONE_SHOT)
	else:
		ask(word)


func _on_taught(word_id: StringName) -> void:
	if door.is_hero_inside():
		ask(word_id)


func ask(answer_id: StringName) -> void:
	var answer: WordEntry = WordDB.get_word(answer_id)
	if answer == null:
		return
	_last_word = answer_id
	var pool: Array[StringName] = town.learning.taught_words().filter(
		func(w: StringName) -> bool: return w != answer_id
	)
	pool.shuffle()
	var rest: Array[StringName] = town.door_words.filter(
		func(w: StringName) -> bool: return w != answer_id and not pool.has(w)
	)
	rest.shuffle()
	pool.append_array(rest)
	var others: Array[WordEntry] = []
	for w: StringName in pool:
		if others.size() >= OPTIONS - 1:
			break
		var entry: WordEntry = WordDB.get_word(w)
		if entry != null:
			others.append(entry)
	var picture: Array = town.picture_of(answer_id)
	door.ask(answer, others, picture[0], picture[1])
