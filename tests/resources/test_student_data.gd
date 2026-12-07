extends GdUnitTestSuite
## Repertório do aluno (Story 2.6, FR20): conhece até 10 skills, leva até 4
## ativas, escolhidas fora de combate; save antigo cai nas 4 primeiras.

const SAVE_PATH := "user://test_student_data_repertoire.tres"


func after_test() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _student(known: Array = []) -> StudentData:
	var s := StudentData.new()
	for id in known:
		s.learn_skill(id)
	return s


# --- learn_skill ---

func test_learn_skill_adds_and_activates_while_there_is_room() -> void:
	var s := _student([&"a", &"b", &"c", &"d", &"e"])
	assert_array(s.known_skills).is_equal([&"a", &"b", &"c", &"d", &"e"])
	assert_array(s.active_skills).is_equal([&"a", &"b", &"c", &"d"])


func test_learn_skill_refuses_empty_and_duplicate() -> void:
	var s := _student([&"a"])
	assert_bool(s.learn_skill(&"")).is_false()
	assert_bool(s.learn_skill(&"a")).is_false()
	assert_array(s.known_skills).is_equal([&"a"])
	assert_array(s.active_skills).is_equal([&"a"])


func test_learn_skill_refuses_the_eleventh() -> void:
	var s := StudentData.new()
	for i in StudentData.MAX_KNOWN_SKILLS:
		assert_bool(s.learn_skill(StringName("s%d" % i))).is_true()
	assert_bool(s.learn_skill(&"extra")).is_false()
	assert_int(s.known_skills.size()).is_equal(10)
	assert_bool(s.known_skills.has(&"extra")).is_false()


# --- set_active_skills ---

func test_set_active_skills_keeps_known_order() -> void:
	var s := _student([&"a", &"b", &"c", &"d", &"e", &"f"])
	var ids: Array[StringName] = [&"f", &"b", &"e"]
	assert_str(s.set_active_skills(ids)).is_empty()
	assert_array(s.active_skills).is_equal([&"b", &"e", &"f"])
	assert_array(s.active_skill_ids()).is_equal([&"b", &"e", &"f"])


func test_set_active_skills_refusals_change_nothing() -> void:
	var s := _student([&"a", &"b", &"c", &"d", &"e"])
	var before := s.active_skills.duplicate()
	var too_many: Array[StringName] = [&"a", &"b", &"c", &"d", &"e"]
	var repeated: Array[StringName] = [&"a", &"a"]
	var unknown: Array[StringName] = [&"a", &"z"]
	var empty: Array[StringName] = []
	assert_str(s.set_active_skills(too_many)).is_equal(StudentData.REASON_TOO_MANY)
	assert_str(s.set_active_skills(repeated)).is_equal(StudentData.REASON_DUPLICATE)
	assert_str(s.set_active_skills(unknown)).is_equal(StudentData.REASON_UNKNOWN_SKILL)
	assert_str(s.set_active_skills(empty)).is_equal(StudentData.REASON_NONE)
	assert_array(s.active_skills).is_equal(before)


func test_empty_selection_is_fine_without_known_skills() -> void:
	var s := StudentData.new()
	var empty: Array[StringName] = []
	assert_str(s.set_active_skills(empty)).is_empty()
	assert_array(s.active_skill_ids()).is_empty()


func test_locked_repertoire_refuses_change() -> void:
	var s := _student([&"a", &"b", &"c", &"d", &"e"])
	s.active_skills_locked = true
	var ids: Array[StringName] = [&"e"]
	assert_str(s.set_active_skills(ids)).is_equal(StudentData.REASON_IN_COMBAT)
	assert_array(s.active_skills).is_equal([&"a", &"b", &"c", &"d"])
	s.active_skills_locked = false
	assert_str(s.set_active_skills(ids)).is_empty()


# --- active_skill_ids ---

func test_old_save_falls_back_to_first_four_known() -> void:
	var s := StudentData.new()
	s.known_skills.assign([&"a", &"b", &"c", &"d", &"e"])
	assert_array(s.active_skills).is_empty()
	assert_array(s.active_skill_ids()).is_equal([&"a", &"b", &"c", &"d"])


func test_active_skill_ids_ignores_ids_no_longer_known() -> void:
	var s := StudentData.new()
	s.known_skills.assign([&"a", &"b"])
	s.active_skills.assign([&"b", &"x"])
	assert_array(s.active_skill_ids()).is_equal([&"b"])


# --- save ---

func test_lock_is_not_saved_and_actives_are() -> void:
	var s := _student([&"a", &"b", &"c", &"d", &"e"])
	var ids: Array[StringName] = [&"c", &"e"]
	s.set_active_skills(ids)
	s.active_skills_locked = true
	assert_int(ResourceSaver.save(s, SAVE_PATH)).is_equal(OK)
	var loaded := ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as StudentData
	assert_object(loaded).is_not_null()
	assert_array(loaded.known_skills).is_equal([&"a", &"b", &"c", &"d", &"e"])
	assert_array(loaded.active_skills).is_equal([&"c", &"e"])
	assert_bool(loaded.active_skills_locked).is_false()


# --- Revisão da 2.6 ---

func test_learning_while_locked_keeps_combat_actives() -> void:
	var s := _student([&"a", &"b"])
	s.active_skills_locked = true
	assert_bool(s.learn_skill(&"c")).is_true()
	assert_array(s.known_skills).is_equal([&"a", &"b", &"c"])
	assert_array(s.active_skill_ids()).is_equal([&"a", &"b"])


func test_learning_on_old_save_while_locked_does_not_shift_actives() -> void:
	var s := StudentData.new()
	s.known_skills.assign([&"a", &"b", &"c", &"d"])
	s.active_skills_locked = true
	s.learn_skill(&"e")
	assert_array(s.active_skill_ids()).is_equal([&"a", &"b", &"c", &"d"])


func test_only_the_lock_owner_unlocks() -> void:
	var s := _student([&"a"])
	var first := RefCounted.new()
	var second := RefCounted.new()
	s.lock_repertoire(first)
	s.lock_repertoire(second)
	s.unlock_repertoire(first)
	assert_bool(s.active_skills_locked).is_true()
	s.unlock_repertoire(second)
	assert_bool(s.active_skills_locked).is_false()


func test_all_stale_actives_fall_back_to_first_known() -> void:
	var s := StudentData.new()
	s.known_skills.assign([&"a", &"b"])
	s.active_skills.assign([&"x", &"y"])
	assert_array(s.active_skill_ids()).is_equal([&"a", &"b"])


func test_actives_survive_the_player_save_copy() -> void:
	var player := PlayerData.new()
	player.student = _student([&"a", &"b", &"c"])
	var ids: Array[StringName] = [&"b"]
	player.student.set_active_skills(ids)
	player.student.active_skills_locked = true
	## Como o save do protótipo (.tres), que a Story 4.1 importa: cópia funda
	## pelo ResourceSaver. O JSON tem o seu teste no test_save_serializer.
	assert_int(ResourceSaver.save(player.duplicate(true), SAVE_PATH)).is_equal(OK)
	var loaded := ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	assert_array(loaded.student.active_skill_ids()).is_equal([&"b"])
	assert_bool(loaded.student.active_skills_locked).is_false()
