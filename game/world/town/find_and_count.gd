class_name FindAndCount
extends Node
## Two tasks with things to look for. Find: he clicks a thing whose word he has learned. Collect: things
## lie at a step's places, and each click counts one aloud ("One apple! Two apples!").

const ITEM_VIEW: Vector3 = Vector3(2.0, 1.8, 2.6)
const COUNT_LINES: Array[String] = ["count:one", "count:two", "count:three"]

var town: Town
## The thing he has to find now; null when there is none.
var target: Clickable
## Things still to collect.
var items: Array[CollectItem] = []
var _wrong: int = 0
var _word: WordEntry
var _count: int = 0
var _total: int = 0
var _found_line: String = ""
var _hint_line: String = ""


func setup(the_town: Town) -> void:
	town = the_town


# --- Find one -------------------------------------------------------------------------------


## Teach before test: asks for a thing he has already learned; if none, teaches one first. Wrong clicks
## say the clicked thing's name and repeat the ask; after 2 the target glows under a marker.
func start_find() -> void:
	var ids: Array[StringName] = []
	for thing: Clickable in _clickables():
		if not ids.has(thing.word_id):
			ids.append(thing.word_id)
	var taught: Array[StringName] = town.learning.taught_words().filter(
		func(w: StringName) -> bool: return ids.has(w)
	)
	if not taught.is_empty():
		_begin_find(LearningTracker.most_needed(taught)[0])
		return
	var word: StringName = ids.pick_random()
	Speech.line("line:teach", null, true)
	var picture: Array = town.picture_of(word)
	if town.learning.request(word, picture[0], picture[1]):
		town.learning.moment_closed.connect(_begin_find, CONNECT_ONE_SHOT)
	else:
		_begin_find(word)


func _begin_find(word_id: StringName) -> void:
	var candidates: Array[Clickable] = _clickables().filter(
		func(c: Clickable) -> bool: return c.word_id == word_id
	)
	target = candidates.pick_random()
	target.set_highlight(true)
	_wrong = 0
	var word: WordEntry = WordDB.get_word(word_id)
	town.say_when_free("find:ask", word)
	town.companion.set_goal(target, "find:hint", word)
	EventLog.log_event(&"find_ask", {"word": String(word_id)})


func on_find_click(thing: Clickable) -> void:
	var word: WordEntry = WordDB.get_word(target.word_id)
	EventLog.log_event(&"find_pick", {"word": String(thing.word_id), "correct": thing.word_id == word.id})
	if thing.word_id == word.id:
		thing.activate()
		Sfx.play(&"chime")
		if _wrong == 0:
			LearningTracker.record_answer(word.id, true)
		Speech.line("find:yes", word, true)
		target.set_highlight(false)
		target = null
		town.clear_marker()
		town.quest.notify_found()
		return
	_wrong += 1
	if _wrong == 1:
		LearningTracker.record_answer(word.id, false)
	thing.activate()
	thing.say_name()
	if _wrong >= 2:
		town.place_marker(target.global_position, target.word_id)
		Speech.line("find:glow", word)
	else:
		Speech.line("find:retry", word)


## The town's own things; what drives and walks about is no target.
func _clickables() -> Array[Clickable]:
	var out: Array[Clickable] = []
	for child: Node in town.get_children():
		if child is Clickable:
			out.append(child)
	return out


# --- Collect and count ------------------------------------------------------------------------


## Teach before test: the first one opens its learning card if he hasn't met the word yet.
func start_collect(step: QuestStep) -> void:
	_word = WordDB.get_word(step.word)
	_total = step.places.size()
	_count = 0
	items.clear()
	for i: int in _total:
		var item: CollectItem = CollectItem.new()
		item.setup(step.word)
		if i < step.home_places.size():
			item.home = town.place(step.home_places[i])
		town.add_child(item)
		item.global_position = town.place(step.places[i])
		items.append(item)
	town.remember_place(step.word, items[0].global_position, ITEM_VIEW)
	var find_line: String = "ch1:find_items" if _total > 1 else "ch1:find_one"
	_found_line = step.found_line if not step.found_line.is_empty() else "count:found"
	_hint_line = step.hint_line if not step.hint_line.is_empty() else "ch1:find_one"
	town.say_when_free(step.find_line if not step.find_line.is_empty() else find_line, _word)
	_point_companion_at_next()


func on_collect_click(item: CollectItem) -> void:
	if item.is_collected() or _word == null or item.word_id != _word.id:
		return
	item.collect()
	items.erase(item)
	_count += 1
	EventLog.log_event(&"collect", {"word": String(item.word_id), "n": _count})
	if _count == 1 and not town.learning.was_taught(item.word_id):
		var pos: Vector3 = item.global_position
		town.learning.request(item.word_id, pos, pos + ITEM_VIEW, true)
	# A single thing is found, not counted: "Here is the milk!" (never "One milk!").
	var key: String = _found_line if _total == 1 else COUNT_LINES[mini(_count, COUNT_LINES.size()) - 1]
	town.say_when_free(key, _word)
	LearningTracker.record_heard(item.word_id)
	if _count < _total:
		_point_companion_at_next()
		return
	# "We found them all!" only after a step with several things (not after each balloon).
	if _total > 1:
		town.say_when_free("ch1:all_found", _word)
	_word = null
	town.companion.set_goal(null)
	town.quest.notify_collected()


func _point_companion_at_next() -> void:
	var from: Vector3 = town.hero.global_position
	var nearest: CollectItem = items[0]
	for item: CollectItem in items:
		if item.global_position.distance_to(from) < nearest.global_position.distance_to(from):
			nearest = item
	town.companion.set_goal(nearest, _hint_line, _word)
