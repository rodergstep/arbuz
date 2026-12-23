class_name QuestRunner
extends Node
## Runs a ChapterData in a scene. The scene reports what happened (car entered, marker reached,
## door opened); the runner decides when a step is done and what comes next. It talks to the
## scene only through the QuestHost methods: place_marker, clear_marker, set_hint, say_when_free,
## exit_car, in_car, place(name), start_find, start_talk(talk_id), play_ferry, start_collect(step),
## show_journey.

signal step_started(index: int, step: QuestStep)
signal chapter_finished(chapter_id: StringName)

var chapter: ChapterData
var host: Node
var index: int = -1

var _visits: Dictionary[int, int] = {}


func start(data: ChapterData, scene: Node) -> void:
	chapter = data
	host = scene
	_go(0)


func current() -> QuestStep:
	if chapter == null or index < 0 or index >= chapter.steps.size():
		return null
	return chapter.steps[index]


## True while the task is on foot: his car can't finish it.
func wants_him_on_foot() -> bool:
	var step: QuestStep = current()
	if step == null:
		return false
	return not step.kind in [QuestStep.Kind.GET_IN_CAR, QuestStep.Kind.DRIVE_TO, QuestStep.Kind.FERRY]


func notify_car_entered() -> void:
	if _is(QuestStep.Kind.GET_IN_CAR):
		_advance()


## body_kind: &"hero" or &"car".
func notify_marker_reached(body_kind: StringName) -> void:
	var step: QuestStep = current()
	if step == null:
		return
	EventLog.log_event(&"marker_reached", {"step": index, "by": String(body_kind)})
	match step.kind:
		QuestStep.Kind.GET_IN_CAR:
			if body_kind == &"hero" and not step.arrive_line.is_empty():
				Speech.line(step.arrive_line, null, true)
		QuestStep.Kind.DRIVE_TO:
			if body_kind == &"car":
				Sfx.play(&"chime")
				# Stay in the car when the ferry comes next.
				if not _next_is(QuestStep.Kind.FERRY):
					host.call("exit_car")
				_advance()
		QuestStep.Kind.WALK_TO:
			if body_kind == &"hero":
				_advance()
		QuestStep.Kind.TALK_TO:
			if body_kind == &"hero":
				host.call("clear_marker")
				host.call("start_talk", step.talk_id)


func notify_door_question() -> void:
	if _is(QuestStep.Kind.WALK_TO) and _next_is(QuestStep.Kind.OPEN_DOOR):
		_advance()


func notify_door_opened() -> void:
	if _is(QuestStep.Kind.OPEN_DOOR):
		_advance()


## He walked away from the asking door: the marker and the hint call him back to it.
func notify_door_left() -> void:
	if not _is(QuestStep.Kind.OPEN_DOOR) or index == 0:
		return
	var walk: QuestStep = chapter.steps[index - 1]
	if walk.kind != QuestStep.Kind.WALK_TO or walk.places.is_empty():
		return
	index -= 1
	EventLog.log_event(&"step", {"step": index, "kind": "WALK_TO", "again": true})
	host.call("place_marker", host.call("place", walk.places[0]))
	host.call("set_hint", host.get("marker"), walk.hint_line)


func notify_talk_done() -> void:
	if _is(QuestStep.Kind.TALK_TO):
		_advance()


func notify_ferry_done() -> void:
	if _is(QuestStep.Kind.FERRY):
		_advance()


func notify_collected() -> void:
	if _is(QuestStep.Kind.COLLECT):
		_advance()


func notify_found() -> void:
	if _is(QuestStep.Kind.FIND_OBJECT):
		_advance()


func _is(kind: QuestStep.Kind) -> bool:
	var step: QuestStep = current()
	return step != null and step.kind == kind


## True when the step after the current one is of this kind.
func next_is(kind: QuestStep.Kind) -> bool:
	return _next_is(kind)


func _next_is(kind: QuestStep.Kind) -> bool:
	return index + 1 < chapter.steps.size() and chapter.steps[index + 1].kind == kind


func _advance() -> void:
	if index + 1 < chapter.steps.size():
		_go(index + 1)
		return
	host.call("clear_marker")
	host.call("set_hint", null, "")
	chapter_finished.emit(chapter.id)
	EventLog.log_event(&"chapter_finished", {"chapter": String(chapter.id)})
	if not chapter.done_key.is_empty():
		SaveSystem.mark_encountered(chapter.done_key)
	if not chapter.next_chapter.is_empty():
		_visits.clear()
		chapter = load(chapter.next_chapter)
		# Between two chapters: the map shows how far he has come, then the next one starts.
		index = -1
		await host.call("show_journey")
		_go(0)
		return
	if chapter.loop:
		index = -1
		var tween: Tween = create_tween()
		tween.tween_interval(chapter.loop_delay)
		tween.tween_callback(_restart)


func _restart() -> void:
	if not chapter.loop_line.is_empty():
		host.call("say_when_free", chapter.loop_line)
	_go(0)


func _go(next: int) -> void:
	index = next
	var step: QuestStep = chapter.steps[next]
	if step.kind == QuestStep.Kind.GET_IN_CAR and host.call("in_car"):
		_advance()  # He sits in it already.
		return
	var visit: int = _visits.get(next, 0)
	_visits[next] = visit + 1
	EventLog.log_event(&"step", {"step": next, "kind": QuestStep.Kind.keys()[step.kind]})
	if not step.start_line.is_empty():
		host.call("say_when_free", step.start_line)
	match step.kind:
		QuestStep.Kind.GET_IN_CAR:
			host.call("place_marker", host.call("place", &"car") + Vector3(-2.2, 0, 0), &"car")
		QuestStep.Kind.DRIVE_TO, QuestStep.Kind.WALK_TO, QuestStep.Kind.TALK_TO:
			if not step.places.is_empty():
				var place: StringName = step.places[visit % step.places.size()]
				host.call("place_marker", host.call("place", place))
			else:
				host.call("clear_marker")
		QuestStep.Kind.OPEN_DOOR:
			host.call("clear_marker")
		QuestStep.Kind.FIND_OBJECT:
			host.call("clear_marker")
			host.call("start_find")
			step_started.emit(next, step)
			return
		QuestStep.Kind.COLLECT:
			host.call("clear_marker")
			host.call("start_collect", step)
			step_started.emit(next, step)
			return
		QuestStep.Kind.FERRY:
			host.call("clear_marker")
			host.call("set_hint", null, "")
			host.call("play_ferry")
			step_started.emit(next, step)
			return
	host.call("set_hint", host.get("marker"), step.hint_line)
	step_started.emit(next, step)
