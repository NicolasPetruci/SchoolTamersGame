extends GdUnitTestSuite
## Aulas e eventos da escola (Story 4.5, T2): o conteúdo real, as chaves de
## tradução e o validador. Fixtures ruins ficam em tests/fixtures/content/.

const LESSONS_BAD := "res://tests/fixtures/content/lessons_bad/"
const SCHOOL_EVENTS_BAD := "res://tests/fixtures/content/school_events_bad/"


func test_twenty_lessons_in_four_groups_with_two_training() -> void:
	var lessons := ContentDB.lessons()
	assert_int(lessons.size()).is_equal(20)
	var per_group := {}
	var training: Array[StringName] = []
	for lesson in lessons:
		per_group[lesson.group] = per_group.get(lesson.group, 0) + 1
		if lesson.activity == LessonData.Activity.TREINO:
			training.append(lesson.id)
	for group in LessonData.Group.values():
		assert_int(per_group.get(group, 0)).is_equal(4)
	assert_array(training).is_equal([&"tatica_militar", &"tradicoes_marciais"])


func test_every_student_skill_is_taught_by_exactly_one_lesson() -> void:
	var taught := {}
	for lesson in ContentDB.lessons():
		if lesson.skill_id != &"":
			taught[lesson.skill_id] = taught.get(lesson.skill_id, 0) + 1
	for skill_id in ContentDB.student_skill_ids():
		assert_int(taught.get(skill_id, 0)).override_failure_message("skill %s sem aula certa" % skill_id).is_equal(1)
	assert_int(taught.size()).is_equal(ContentDB.student_skill_ids().size())


func test_lesson_and_event_ids_are_sorted() -> void:
	var ids := ContentDB.lesson_ids()
	assert_int(ids.size()).is_equal(20)
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_array(ids).is_equal(sorted)
	var event_ids := ContentDB.school_event_ids()
	var sorted_events := event_ids.duplicate()
	sorted_events.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_array(event_ids).is_equal(sorted_events)


func test_unknown_lesson_and_event_are_null() -> void:
	assert_bool(ContentDB.has_lesson(&"nao_existe")).is_false()
	assert_object(ContentDB.lesson(&"nao_existe")).is_null()
	assert_bool(ContentDB.has_school_event(&"nao_existe")).is_false()
	assert_object(ContentDB.school_event(&"nao_existe")).is_null()


func test_quiz_keys_are_built_from_the_id() -> void:
	var medicina := ContentDB.lesson(&"medicina")
	assert_str(medicina.question_key(1)).is_equal("LESSON.MEDICINA.Q1")
	assert_str(medicina.answer_key(1, "A")).is_equal("LESSON.MEDICINA.Q1_A")


func test_every_lesson_name_teacher_and_quiz_text_is_translated() -> void:
	var saved := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	for lesson in ContentDB.lessons():
		_assert_translated(lesson.name_key)
		_assert_translated(lesson.teacher_key)
		if lesson.activity != LessonData.Activity.QUIZ:
			continue
		for number in range(1, LessonData.QUESTION_COUNT + 1):
			_assert_translated(lesson.question_key(number))
			var texts := {}
			for suffix in LessonData.ANSWER_SUFFIXES:
				var key := lesson.answer_key(number, suffix)
				_assert_translated(key)
				texts[TranslationServer.translate(StringName(key))] = true
			assert_int(texts.size()).override_failure_message("respostas repetidas em %s" % lesson.question_key(number)).is_equal(3)
	TranslationServer.set_locale(saved)


func test_medicina_first_question_and_right_answer_are_literal() -> void:
	var saved := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	var medicina := ContentDB.lesson(&"medicina")
	assert_str(TranslationServer.translate(StringName(medicina.question_key(1)))).is_equal("Quanto de Vida uma Poção de Cura recupera?")
	assert_str(TranslationServer.translate(StringName(medicina.answer_key(1, "A")))).is_equal("1d20")
	TranslationServer.set_locale(saved)


func test_quiz_right_answers_match_the_real_game_numbers() -> void:
	var saved := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	var medicina := ContentDB.lesson(&"medicina")
	var potion := ContentDB.item(&"pocao_pequena") as HealingItemData
	assert_object(potion).is_not_null()
	assert_bool(potion.effect.uses_dice).is_true()
	assert_str(TranslationServer.translate(StringName(medicina.answer_key(1, "A")))).is_equal("1d%d" % potion.effect.magnitude)
	var quick_heal := ContentDB.student_skill(&"cura_rapida")
	var percent := "%d%%" % roundi(quick_heal.heal_percent * 100.0)
	assert_str(TranslationServer.translate(StringName(medicina.answer_key(2, "A")))).is_equal(percent)
	var magic := ContentDB.lesson(&"magia_arcana")
	var hinder := ContentDB.student_skill(&"atrapalhar")
	assert_str(TranslationServer.translate(StringName(magic.answer_key(3, "A")))).is_equal("Tira 1d%d do acerto" % hinder.penalty_die)
	TranslationServer.set_locale(saved)


func test_school_events_have_translated_text_and_right_items() -> void:
	assert_array(ContentDB.school_event_ids()).is_equal([&"feira_da_cantina", &"ronda_do_observatorio"])
	var saved := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	var feira := ContentDB.school_event(&"feira_da_cantina")
	assert_str(String(feira.item_id)).is_equal("pocao_pequena")
	assert_int(feira.item_amount).is_equal(2)
	var ronda := ContentDB.school_event(&"ronda_do_observatorio")
	assert_str(String(ronda.item_id)).is_equal("tocha")
	assert_int(ronda.item_amount).is_equal(2)
	for event in ContentDB.school_events():
		_assert_translated(event.title_key)
		_assert_translated(event.text_key)
	TranslationServer.set_locale(saved)


func test_real_lessons_and_events_are_valid() -> void:
	assert_array(Array(ContentDB.validate_kind(ContentDB.LESSONS_DIR, "LessonData"))).is_empty()
	assert_array(Array(ContentDB.validate_kind(ContentDB.SCHOOL_EVENTS_DIR, "SchoolEventData"))).is_empty()
	assert_array(Array(ContentDB.validate_lesson_skills(ContentDB.LESSONS_DIR))).is_empty()
	assert_array(Array(ContentDB.validate())).is_empty()


func test_validator_flags_bad_lessons() -> void:
	var errors := ContentDB.validate_kind(LESSONS_BAD, "LessonData")
	var text := "\n".join(errors)
	assert_str(text).contains("tem id 'outro' diferente do nome do arquivo")
	assert_str(text).contains("aula 'skill_inexistente' ensina a skill 'nao_existe', que nao existe")
	assert_str(text).contains("aula 'chaves_vazias' sem name_key")
	assert_str(text).contains("aula 'chaves_vazias' sem teacher_key")
	assert_str(text).contains("aula 'grupo_invalido' com grupo invalido 9")
	assert_str(text).contains("aula 'atividade_invalida' com atividade invalida 9")
	assert_int(errors.size()).is_equal(6)


func test_validator_flags_skill_taught_twice() -> void:
	var errors := ContentDB.validate_lesson_skills(LESSONS_BAD)
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("skill 'cura_rapida' ensinada por mais de uma aula")


func test_validator_flags_bad_school_events() -> void:
	var errors := ContentDB.validate_kind(SCHOOL_EVENTS_BAD, "SchoolEventData")
	var text := "\n".join(errors)
	assert_str(text).contains("tem id 'outro' diferente do nome do arquivo")
	assert_str(text).contains("evento 'item_inexistente' com item 'nao_existe', que nao existe")
	assert_str(text).contains("evento 'quantidade_zero' com quantidade 0 (use 1 ou mais)")
	assert_str(text).contains("evento 'titulo_vazio' sem title_key")
	assert_str(text).contains("evento 'texto_vazio' sem text_key")
	assert_int(errors.size()).is_equal(5)


func _assert_translated(key: String) -> void:
	var text := TranslationServer.translate(StringName(key))
	assert_str(text).override_failure_message("sem traducao: %s" % key).is_not_equal(key)
	assert_bool(text.strip_edges().is_empty()).override_failure_message("traducao vazia: %s" % key).is_false()
