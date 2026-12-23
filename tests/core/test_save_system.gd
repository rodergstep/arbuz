extends GutTest
## Saves are sacred: the one place this project keeps a test. Every save version must load.

const SaveSystemScript: GDScript = preload("res://game/core/save_system.gd")
const TEST_DIR: String = "user://test_saves"

var _save: Node


func before_each() -> void:
	_clear()
	_save = SaveSystemScript.new()
	_save.save_dir = TEST_DIR
	add_child_autofree(_save)


func after_all() -> void:
	_clear()


func test_v1_fixture_loads_every_encounter() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	DirAccess.copy_absolute("res://tests/fixtures/saves/v1.json", _save.path())
	_save.load_profile()
	assert_true(_save.has_encountered("line:intro"))
	assert_true(_save.has_encountered("word:bridge"))
	assert_false(_save.has_encountered("word:river"))


func test_v1_fixture_migrates_to_v2_with_empty_word_stats() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	DirAccess.copy_absolute("res://tests/fixtures/saves/v1.json", _save.path())
	_save.load_profile()
	assert_eq(_save.words.size(), 0)
	assert_true(_save.save_now())
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_save.path()))
	assert_eq(int(written["version"]), 2)


func test_v2_fixture_loads_word_stats() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	DirAccess.copy_absolute("res://tests/fixtures/saves/v2.json", _save.path())
	_save.load_profile()
	assert_eq(int(_save.words["bridge"]["box"]), 2)
	assert_eq(int(_save.words["duck"]["wrong"]), 1)
	assert_true(_save.has_encountered("word:bridge"))


func test_encounters_survive_a_restart() -> void:
	_save.mark_encountered("word:car")
	var again: Node = SaveSystemScript.new()
	again.save_dir = TEST_DIR
	add_child_autofree(again)
	again.load_profile()
	assert_true(again.has_encountered("word:car"))


func test_corrupt_file_starts_fresh() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var f: FileAccess = FileAccess.open(_save.path(), FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	_save.load_profile()
	assert_false(_save.has_encountered("line:intro"))
	_save.save_now()
	assert_eq(_kept("damaged"), ["{not json"])


func test_newer_save_is_copied_before_it_is_replaced() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var f: FileAccess = FileAccess.open(_save.path(), FileAccess.WRITE)
	f.store_string('{"version": 99, "encountered": ["word:car"], "stickers": 3}')
	f.close()
	_save.load_profile()
	assert_true(_save.has_encountered("word:car"))
	_save.save_now()
	assert_eq(_kept("newer").size(), 1)
	assert_string_contains(_kept("newer")[0], "stickers")


## What the copies of this kind hold.
func _kept(why: String) -> Array[String]:
	var out: Array[String] = []
	for file_name: String in DirAccess.get_files_at(TEST_DIR):
		if file_name.contains("." + why + "-"):
			out.append(FileAccess.get_file_as_string(TEST_DIR + "/" + file_name))
	return out


func _clear() -> void:
	if not DirAccess.dir_exists_absolute(TEST_DIR):
		return
	for file_name: String in DirAccess.get_files_at(TEST_DIR):
		DirAccess.remove_absolute(TEST_DIR + "/" + file_name)
	DirAccess.remove_absolute(TEST_DIR)


func test_a_run_from_godot_never_writes_the_real_save() -> void:
	var fresh: Node = autofree(SaveSystemScript.new())
	assert_ne(fresh.save_dir, SaveSystemScript.DEFAULT_DIR)
	fresh.save_dir = SaveSystemScript.DEFAULT_DIR + "/"
	fresh.profile_id = "guard_test"
	assert_false(fresh.save_now())
	assert_push_error("only the built app")
	assert_false(FileAccess.file_exists(fresh.path()))
