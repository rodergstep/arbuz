class_name Toys
extends Node3D
## The town's toys: puddles, a swing, the ball and the duck by the toy shop. A click (or the big button
## beside one) lets him play: he runs there and jumps in, sits down, kicks, or pushes. The first time in a
## session the toy's learning card follows the fun; after that a short line names what he does. Running
## through a puddle, driving through it and bumping into the ball answer too.

## So near he kicks, jumps in, or sits down (metres).
const KICK_AT: float = 1.3
const JUMP_AT: float = 0.45
const SIT_AT: float = 0.7
const HOLD_AT: float = 0.4
## A kick with a click is a real shot.
const KICK_SPEED: float = 6.0
const KICK_HOP: float = 2.4
## The fun first, then its card (seconds).
const CARD_AFTER: Dictionary[StringName, float] = {
	&"puddle": 0.9, &"ball": 1.2, &"swing": 5.0, &"push": 4.6, &"pull": 4.6
}
## Between two lines about the same toy, when he asked for it and when it just happened (milliseconds).
const LINE_EVERY: int = 5000
const LINE_BY_CHANCE: int = 25000
const LINES: Dictionary[StringName, Array] = {
	&"puddle": ["toy:puddle", "toy:puddle_more"],
	&"ball": ["toy:ball", "toy:ball_more"],
	&"swing": ["toy:swing", "toy:swing_more"],
	&"push": ["toy:push", "toy:push_more"],
	&"pull": ["toy:pull", "toy:pull_more"],
}
## She jumps in after him.
const FRIEND_NEAR: float = 4.0
const FRIEND_LATER: float = 0.4
## His car splashes when it is faster than this (metres a second).
const CAR_FAST: float = 1.0

var town: Town
var puddles: Array[Puddle] = []

## What he is on his way to.
var _goal: Clickable
var _sent_to: Vector3
var _said: Dictionary[StringName, int] = {}
var _turn: Dictionary[StringName, int] = {}
var _car_in: Puddle
## Seconds until a toy's card, and whether he asked for it (else it only comes when one is due).
var _card_in: Dictionary[Clickable, float] = {}
var _asked: Dictionary[Clickable, bool] = {}
## The button is still down from the click on a toy: that isn't "follow the pointer".
var _held: bool = false


## `rows`: [&"puddle", where, half its size], [&"swing", where, which way it faces (degrees)] and
## [&"push_duck", where he pushes it from, where to].
func setup(the_town: Town, rows: Array[Array]) -> void:
	town = the_town
	for row: Array in rows:
		if row[0] == &"swing":
			var swing: Swing = Swing.new()
			swing.stand(row[1], row[2])
			add_child(swing)
		elif row[0] == &"push_duck":
			var duck: PushDuck = PushDuck.new()
			add_child(duck)
			duck.stand(row[1], row[2])
		else:
			var puddle: Puddle = Puddle.new()
			puddle.lay(row[1], row[2])
			add_child(puddle)
			puddle.global_position = row[1]
			puddles.append(puddle)
	for node: Node in town.get_children():
		var ball: RollingBall = _ball_of(node as Clickable)
		if ball != null:
			ball.kicked.connect(_on_bumped.bind(node))
	for who: Walker in [town.hero, town.companion]:
		who.landed.connect(_on_landed.bind(who))
		var gait: PeopleGait = who.find_child("Gait", true, false) as PeopleGait
		gait.stepped.connect(_on_step.bind(who))


static func _ball_of(thing: Clickable) -> RollingBall:
	if thing == null:
		return null
	for part: Node in thing.get_children():
		if part is RollingBall:
			return part
	return null


## He clicked a thing: true when it is a toy and he goes to play with it.
func play(thing: Clickable) -> bool:
	var is_toy: bool = thing is Puddle or thing is Swing or thing is PushDuck or _ball_of(thing) != null
	if not is_toy or (town.car.driving and not thing is Puddle):
		return false
	_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	Sfx.play(&"pop")
	EventLog.log_event(&"toy", {"word_id": String(thing.word_id)})
	if town.car.driving:
		town.car.drive_to(thing.global_position)
		return true
	var swing: Swing = thing as Swing
	if swing != null and swing.rider != null:
		swing.push()
		_say(thing.word_id, "", LINE_EVERY)
		return true
	var duck: PushDuck = thing as PushDuck
	if duck != null and duck.helper != null:
		_say(duck.word_id, "", LINE_EVERY)
		return true
	_goal = thing
	_send()
	return true


## He wants to go somewhere else.
func forget() -> void:
	_goal = null


## True while the button is still held from the click on a toy.
func is_held() -> bool:
	return _held


func _spot() -> Vector3:
	if _goal is PushDuck:
		return (_goal as PushDuck).step()
	return (_goal as Swing).step() if _goal is Swing else _goal.global_position


func _send() -> void:
	_sent_to = _spot()
	town.hero.go_to(_sent_to)


func _physics_process(delta: float) -> void:
	_held = _held and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_watch_car()
	_watch_cards(delta)
	if town.hero.is_hauling() and town.is_busy():
		town.hero.get_off()
	if _goal == null:
		return
	var steers: bool = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").length() > 0.1
	if town.car.driving or town.is_busy() or (steers and town.hero.keyboard_enabled):
		_goal = null
		return
	var toy: Clickable = _goal
	var way: Vector3 = _flat(_spot() - town.hero.global_position)
	var there: bool = not town.hero.is_walking()
	if _ball_of(toy) != null and way.length() < KICK_AT:
		_goal = null
		town.hero.stop()
		_ball_of(toy).kick(_ball_of(toy).open_way(way), KICK_SPEED, KICK_HOP)
		_teach(toy)
	elif toy is Puddle and (way.length() < JUMP_AT or (there and (toy as Puddle).holds(_hero_at()))):
		# He may be in the air already: then he jumps as soon as he is down.
		if town.hero.jump():
			_goal = null
			town.hero.stop()
			_teach(toy, Walker.JUMP_LONG)
	elif toy is Swing and way.length() < SIT_AT:
		_goal = null
		town.hero.sit(toy)
		_teach(toy)
	elif toy is PushDuck and way.length() < HOLD_AT:
		# It may still be hopping round.
		if (toy as PushDuck).is_ready():
			_goal = null
			town.hero.haul(toy)
			_teach(toy)
	elif there:
		# No way there: at least its card.
		_goal = null
		_open_card(toy)
	elif _flat(_spot() - _sent_to).length() > 0.6:
		_send()  # The ball rolled on.


func _hero_at() -> Vector3:
	return town.hero.global_position


# --- What answers by itself -------------------------------------------------------------------


func _puddle_at(spot: Vector3, wider: float = 0.0) -> Puddle:
	for puddle: Puddle in puddles:
		if puddle.holds(spot, wider):
			return puddle
	return null


func _on_step(who: Walker) -> void:
	var puddle: Puddle = _puddle_at(who.global_position)
	if puddle == null or not who.is_visible_in_tree():
		return
	puddle.splash(who.global_position, false)
	if who == town.hero and _goal != puddle:
		_by_chance(puddle)


func _on_landed(who: Walker) -> void:
	var puddle: Puddle = _puddle_at(who.global_position)
	if puddle == null:
		return
	puddle.splash(who.global_position, true)
	if who == town.hero:
		_by_chance(puddle)
		var friend: Companion = town.companion
		if _flat(friend.global_position - _hero_at()).length() < FRIEND_NEAR:
			await get_tree().create_timer(FRIEND_LATER, false).timeout
			if not town.car.driving:
				friend.jump()


func _on_bumped(ball: Clickable) -> void:
	_by_chance(ball)


## His car drives into a puddle: water on both sides.
func _watch_car() -> void:
	var car: Car = town.car
	var puddle: Puddle = null
	if car.driving:
		puddle = _puddle_at(car.global_position, 0.8)
	if puddle != null and puddle != _car_in:
		if _flat(car.velocity).length() < CAR_FAST:
			return
		for side: float in [-0.8, 0.8]:
			puddle.splash(car.global_transform * Vector3(side, 0, -0.9), true)
		_by_chance(puddle, "toy:puddle_car")
	_car_in = puddle


## It happened while he was on his way: a card only when one is due, or a word now and then.
func _by_chance(toy: Clickable, line: String = "") -> void:
	if not town.learning.was_taught(toy.word_id):
		if not _card_in.has(toy):
			_card_in[toy] = CARD_AFTER[toy.word_id]
	elif not town.learning.is_open():
		_say(toy.word_id, line, LINE_BY_CHANCE)


# --- The word ---------------------------------------------------------------------------------


## After he has played: the toy's card, or a line when he has seen the card today.
func _teach(toy: Clickable, later: float = 0.0) -> void:
	if town.learning.was_taught(toy.word_id):
		_say(toy.word_id, "", LINE_EVERY)
		return
	# Asked for again before it came: it keeps its time, or many quick clicks would push it away for good.
	if not _asked.has(toy):
		_card_in[toy] = CARD_AFTER[toy.word_id] + later
		_asked[toy] = true


## The fun comes first: a card waits until its time, and until he is down again.
func _watch_cards(delta: float) -> void:
	for toy: Clickable in _card_in.keys():
		_card_in[toy] -= delta
		if _card_in[toy] > 0.0 or town.hero.is_jumping():
			continue
		if toy is PushDuck and (toy as PushDuck).helper != null:
			continue  # Somebody held it up: the card waits for the end of its way.
		var asked: bool = _asked.get(toy, false)
		_card_in.erase(toy)
		_asked.erase(toy)
		# Off the swing again he is on his way to something else: the next ride teaches it.
		var left: bool = toy is Swing and (toy as Swing).rider == null
		left = left or (toy is PushDuck and not (toy as PushDuck).done)
		if left or town.learning.was_taught(toy.word_id):
			continue
		if asked:
			_open_card(toy)
		else:
			town.learning.offer(toy.word_id, toy.picture_focus(), toy.picture_view())


func _open_card(toy: Clickable) -> void:
	town.learning.request(toy.word_id, toy.picture_focus(), toy.picture_view())


func _say(word_id: StringName, line: String, every: int) -> void:
	var now: int = Time.get_ticks_msec()
	if town.is_busy() or Speech.is_speaking() or now - _said.get(word_id, -every) < every:
		return
	_said[word_id] = now
	if line.is_empty():
		var turn: int = _turn.get(word_id, 0)
		_turn[word_id] = turn + 1
		line = LINES[word_id][turn % LINES[word_id].size()]
	LearningTracker.record_heard(word_id)
	Speech.line(line, WordDB.get_word(word_id))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
