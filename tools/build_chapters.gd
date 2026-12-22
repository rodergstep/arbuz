extends SceneTree
## Writes the chapter data files under content/chapters/ from the definitions below.
## Run: godot --headless --path . --script res://tools/build_chapters.gd
## (Edit the .tres in the inspector afterwards if you like; this is the starting point.)


func _initialize() -> void:
	var chapter: ChapterData = ChapterData.new()
	chapter.id = &"village_practice"
	chapter.loop = true
	chapter.loop_line = "line:again"
	chapter.loop_delay = 6.0
	chapter.steps = [
		_step(QuestStep.Kind.GET_IN_CAR, [], "", "hint:to_car", "line:here_car"),
		# Drive spots sit on the car's side of the river with a clear straight line from the
		# previous spot, so driving straight at the marker never hits water, a house or a tree.
		_at(
			[&"drive_west", &"drive_north", &"drive_home"],
			QuestStep.Kind.DRIVE_TO,
			"line:drive",
			"hint:drive"
		),
		_at([&"at_door"], QuestStep.Kind.WALK_TO, "line:to_door", "hint:to_door"),
		_step(QuestStep.Kind.OPEN_DOOR, [], "", ""),
		_step(QuestStep.Kind.FIND_OBJECT, [], "", ""),
	]
	var err: Error = ResourceSaver.save(chapter, "res://content/chapters/village_practice.tres")
	print("village_practice.tres: ", error_string(err))
	# The prologue: learn to walk, meet the postman (hello, a letter, bye), drive to the ferry,
	# sail to England. Played once; then the English chapters.
	var meet_postman: QuestStep = _at(
		[&"meet_postman"], QuestStep.Kind.TALK_TO, "line:to_postman", "hint:to_postman"
	)
	meet_postman.talk_id = &"postman_letter"
	var prologue: ChapterData = ChapterData.new()
	prologue.id = &"prologue"
	prologue.done_key = "chapter:prologue"
	prologue.steps = [
		_at([&"first_walk"], QuestStep.Kind.WALK_TO, "line:walk_tutorial", "hint:walk"),
		meet_postman,
		_step(QuestStep.Kind.GET_IN_CAR, [], "", "hint:to_car", "line:here_car"),
		_at([&"landing"], QuestStep.Kind.DRIVE_TO, "line:to_ferry", "hint:to_ferry"),
		_step(QuestStep.Kind.FERRY, [], "", ""),
	]
	var err2: Error = ResourceSaver.save(prologue, "res://content/chapters/prologue.tres")
	print("prologue.tres: ", error_string(err2))
	# England practice loop (until Chapter 1): drive round the town, the bakery door, a find.
	var england: ChapterData = ChapterData.new()
	england.id = &"england_practice"
	england.loop = true
	england.loop_line = "line:again"
	england.steps = [
		_step(QuestStep.Kind.GET_IN_CAR, [], "", "hint:to_car", "line:here_car"),
		_step(
			QuestStep.Kind.DRIVE_TO,
			[&"drive_east", &"drive_south", &"drive_west"],
			"line:drive",
			"hint:drive"
		),
		_step(QuestStep.Kind.WALK_TO, [&"at_door"], "line:to_door", "hint:to_door"),
		_step(QuestStep.Kind.OPEN_DOOR, [], "", ""),
		_step(QuestStep.Kind.FIND_OBJECT, [], "", ""),
	]
	var err3: Error = ResourceSaver.save(england, "res://content/chapters/england_practice.tres")
	print("england_practice.tres: ", error_string(err3))
	# Chapter 1: the baker lost her apples, eggs, milk and flour; find and count them, bring
	# them back through the bakery door, and she bakes a cake.
	var ch1: ChapterData = ChapterData.new()
	ch1.id = &"chapter1_bakery"
	ch1.done_key = "chapter:bakery"
	ch1.next_chapter = "res://content/chapters/chapter2_balloons.tres"
	var intro: QuestStep = _step(QuestStep.Kind.TALK_TO, [&"by_baker"], "ch1:to_baker", "hint:to_baker")
	intro.talk_id = &"baker_intro"
	var thanks: QuestStep = _step(QuestStep.Kind.TALK_TO, [&"by_baker"], "", "hint:to_baker")
	thanks.talk_id = &"baker_thanks"
	ch1.steps = [
		intro,
		_collect(&"apple", [&"apple_1", &"apple_2", &"apple_3"]),
		_collect(&"egg", [&"egg_1", &"egg_2"]),
		_collect(&"milk", [&"milk"]),
		_collect(&"flour", [&"flour"]),
		_step(QuestStep.Kind.WALK_TO, [&"at_door"], "ch1:back_to_baker", "hint:to_door"),
		_step(QuestStep.Kind.OPEN_DOOR, [], "", ""),
		thanks,
	]
	var err4: Error = ResourceSaver.save(ch1, "res://content/chapters/chapter1_bakery.tres")
	print("chapter1_bakery.tres: ", error_string(err4))
	# Chapter 2: the toy maker's balloons flew away; find the red, blue, yellow and green one
	# (each with its own pattern), bring them back.
	var ch2: ChapterData = ChapterData.new()
	ch2.id = &"chapter2_balloons"
	ch2.done_key = "chapter:balloons"
	ch2.next_chapter = "res://content/chapters/chapter3_animals.tres"
	var toy_spot: Array[StringName] = [&"by_toy_maker"]
	var hello: QuestStep = _step(QuestStep.Kind.TALK_TO, toy_spot, "ch2:to_toy_maker", "hint:to_toy_maker")
	hello.talk_id = &"toy_intro"
	var bye: QuestStep = _step(QuestStep.Kind.TALK_TO, toy_spot, "ch2:back_to_toy_maker", "hint:to_toy_maker")
	bye.talk_id = &"toy_thanks"
	ch2.steps = [
		hello,
		_balloon(&"red"),
		_balloon(&"blue"),
		_balloon(&"yellow"),
		_balloon(&"green"),
		bye,
	]
	var err5: Error = ResourceSaver.save(ch2, "res://content/chapters/chapter2_balloons.tres")
	print("chapter2_balloons.tres: ", error_string(err5))
	# Chapter 3: the farm animals ran away; find the cow, the sheep, the duck and the pig, each
	# says its sound and name and trots home to the farm.
	var ch3: ChapterData = ChapterData.new()
	ch3.id = &"chapter3_animals"
	ch3.done_key = "chapter:animals"
	ch3.next_chapter = "res://content/chapters/chapter4_clock.tres"
	var farm_spot: Array[StringName] = [&"by_farmer"]
	var meet: QuestStep = _step(QuestStep.Kind.TALK_TO, farm_spot, "ch3:to_farmer", "hint:to_farmer")
	meet.talk_id = &"farmer_intro"
	var done: QuestStep = _step(QuestStep.Kind.TALK_TO, farm_spot, "ch3:back_to_farmer", "hint:to_farmer")
	done.talk_id = &"farmer_thanks"
	ch3.steps = [
		meet,
		_animal(&"cow"),
		_animal(&"sheep"),
		_animal(&"duck"),
		_animal(&"pig"),
		done,
	]
	var err6: Error = ResourceSaver.save(ch3, "res://content/chapters/chapter3_animals.tres")
	print("chapter3_animals.tres: ", error_string(err6))
	# Chapter 4: the clock tower stopped and its numbers fell off; find numbers one to five,
	# then count to ten together and the clock works again.
	var ch4: ChapterData = ChapterData.new()
	ch4.id = &"chapter4_clock"
	ch4.done_key = "chapter:clock"
	ch4.next_chapter = "res://content/chapters/chapter5_festival.tres"
	var clock_spot: Array[StringName] = [&"by_clock_maker"]
	var start: QuestStep = _step(
		QuestStep.Kind.TALK_TO, clock_spot, "ch4:to_clock_maker", "hint:to_clock_maker"
	)
	start.talk_id = &"clock_intro"
	var finish: QuestStep = _step(
		QuestStep.Kind.TALK_TO, clock_spot, "ch4:back_to_clock_maker", "hint:to_clock_maker"
	)
	finish.talk_id = &"clock_thanks"
	ch4.steps = [
		start,
		_number(&"one"),
		_number(&"two"),
		_number(&"three"),
		_number(&"four"),
		_number(&"five"),
		finish,
	]
	var err7: Error = ResourceSaver.save(ch4, "res://content/chapters/chapter4_clock.tres")
	print("chapter4_clock.tres: ", error_string(err7))
	# The finale: the festival on the square; every friend he helped says thank you.
	var ch5: ChapterData = ChapterData.new()
	ch5.id = &"chapter5_festival"
	ch5.done_key = "chapter:festival"
	ch5.next_chapter = "res://content/chapters/england_practice.tres"
	var party: QuestStep = _step(QuestStep.Kind.TALK_TO, [&"party"], "ch5:to_party", "hint:to_party")
	party.talk_id = &"festival"
	ch5.steps = [party]
	var err8: Error = ResourceSaver.save(ch5, "res://content/chapters/chapter5_festival.tres")
	print("chapter5_festival.tres: ", error_string(err8))
	var all_ok: bool = [err, err2, err3, err4, err5, err6, err7, err8].all(
		func(e: Error) -> bool: return e == OK
	)
	quit(0 if all_ok else 1)


func _number(number: StringName) -> QuestStep:
	var s: QuestStep = _collect(number, [StringName("number_" + number)])
	s.find_line = "ch4:find_number"
	s.found_line = "ch4:found_number"
	s.hint_line = "ch4:find_number"
	return s


func _animal(animal: StringName) -> QuestStep:
	var s: QuestStep = _collect(animal, [StringName("lost_" + animal)])
	s.find_line = "ch3:find_animal"
	s.found_line = "ch3:found_%s" % animal
	s.hint_line = "ch3:find_animal"
	s.home_places = [StringName("home_" + animal)]
	return s


func _balloon(colour: StringName) -> QuestStep:
	var s: QuestStep = _collect(colour, [StringName("balloon_" + colour)])
	s.find_line = "ch2:find_balloon"
	s.found_line = "ch2:found_balloon"
	s.hint_line = "ch2:find_balloon"
	return s


func _collect(word: StringName, places: Array[StringName]) -> QuestStep:
	var s: QuestStep = _step(QuestStep.Kind.COLLECT, places, "", "")
	s.word = word
	s.count = places.size()
	return s


## Every place is a name; the town says where it is (Town.places).
func _step(
	kind: QuestStep.Kind, places: Array[StringName], start_line: String, hint: String, arrive: String = ""
) -> QuestStep:
	var s: QuestStep = QuestStep.new()
	s.kind = kind
	s.places = places
	s.start_line = start_line
	s.hint_line = hint
	s.arrive_line = arrive
	return s


func _at(places: Array[StringName], kind: QuestStep.Kind, start_line: String, hint: String) -> QuestStep:
	return _step(kind, places, start_line, hint)
