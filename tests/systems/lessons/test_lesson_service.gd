extends GdUnitTestSuite
## LessonService (Story 4.5, T3): a grade da semana no PlayerData, a aula do
## período, o quiz embaralhado, o resultado da aula e o evento da semana. Usa
## um PlayerData próprio e as disciplinas reais do ContentDB.

const P := CalendarState.Period

var data: PlayerData
var attended: Array[StringName] = []


func before_test() -> void:
	data = PlayerData.new()
	data.student = StudentData.new()
	attended = []
	GameEvents.lesson_attended.connect(_on_lesson_attended)


func after_test() -> void:
	StoryDirector.beats_override = null
	GameEvents.lesson_attended.disconnect(_on_lesson_attended)


func _on_lesson_attended(lesson_id: StringName) -> void:
	attended.append(lesson_id)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _scheduled(lesson_id: StringName, skill_id: StringName = &"", day: int = 2, period: int = P.MANHA) -> ScheduledLesson:
	var scheduled := ScheduledLesson.new()
	scheduled.day = day
	scheduled.period = period
	scheduled.lesson_id = lesson_id
	scheduled.skill_id = skill_id
	return scheduled


# --- ensure_schedule ---

func test_ensure_schedule_generates_once_per_week() -> void:
	assert_bool(LessonService.ensure_schedule(data, _rng(1))).is_true()
	assert_int(data.calendar.schedule_week).is_equal(1)
	assert_int(data.calendar.lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
	var first: Array = data.calendar.lessons.duplicate()
	assert_bool(LessonService.ensure_schedule(data, _rng(2))).is_false()
	assert_array(data.calendar.lessons).is_equal(first)
	data.calendar.day = 8
	assert_bool(LessonService.ensure_schedule(data, _rng(3))).is_true()
	assert_int(data.calendar.schedule_week).is_equal(2)
	for lesson in data.calendar.lessons:
		assert_int(lesson.day).is_between(8, 14)


func test_ensure_schedule_null_is_safe() -> void:
	assert_bool(LessonService.ensure_schedule(null)).is_false()


func test_ensure_schedule_without_rng_uses_the_world_rng() -> void:
	assert_bool(LessonService.ensure_schedule(data)).is_true()
	assert_int(data.calendar.lessons.size()).is_greater(0)


func test_ensure_schedule_keeps_lessons_and_event_off_blocking_beats() -> void:
	var beats: Array[StoryBeatData] = []
	var blocked := {}
	for day in range(2, 6):
		var beat := StoryBeatData.new()
		beat.id = StringName("bloqueio_%d" % day)
		beat.day = day
		beat.period = P.MANHA
		beat.blocks_period = true
		beats.append(beat)
		blocked[Vector2i(day, P.MANHA)] = true
	StoryDirector.beats_override = beats
	for seed_value in 40:
		data = PlayerData.new()
		data.student = StudentData.new()
		assert_bool(LessonService.ensure_schedule(data, _rng(seed_value))).is_true()
		assert_int(data.calendar.lessons.size()).is_greater(0)
		for lesson in data.calendar.lessons:
			assert_bool(blocked.has(Vector2i(lesson.day, lesson.period))).is_false()
		var event := data.calendar.week_event
		assert_object(event).is_not_null()
		assert_bool(blocked.has(Vector2i(event.day, event.period))).is_false()
	StoryDirector.beats_override = null


func test_ensure_schedule_picks_an_event() -> void:
	LessonService.ensure_schedule(data, _rng(4))
	assert_object(data.calendar.week_event).is_not_null()
	assert_bool(ContentDB.has_school_event(data.calendar.week_event.event_id)).is_true()
	assert_bool(data.calendar.week_event.done).is_false()


func test_ensure_schedule_teaches_one_unknown_skill() -> void:
	for seed_value in 30:
		data = PlayerData.new()
		data.student = StudentData.new()
		LessonService.ensure_schedule(data, _rng(seed_value))
		var with_skill := data.calendar.lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"")
		assert_int(with_skill.size()).is_equal(1)
		assert_str(ContentDB.lesson(with_skill[0].lesson_id).skill_id).is_equal(with_skill[0].skill_id)


## Story 5.4: com 5 aulas de skill, a grade segue com uma por semana e as 5 saem.
func test_every_week_has_one_of_the_five_skill_lessons() -> void:
	var seen := {}
	for seed_value in 80:
		data.calendar = CalendarState.new()
		LessonService.ensure_schedule(data, _rng(seed_value))
		assert_int(data.calendar.lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
		var with_skill := data.calendar.lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"")
		assert_int(with_skill.size()).is_equal(1)
		seen[with_skill[0].skill_id] = with_skill[0].lesson_id
		assert_bool(data.calendar.lessons.any(func(l: ScheduledLesson) -> bool:
			return ContentDB.lesson(l.lesson_id).activity == LessonData.Activity.TREINO)).is_true()
	assert_int(seen.size()).is_equal(5)
	assert_str(String(seen[&"apaziguar"])).is_equal("psicologia")


func test_ensure_schedule_skips_known_skills() -> void:
	data.student.known_skills.assign([&"cura_rapida", &"atrapalhar", &"ataque_rapido", &"apaziguar"])
	for seed_value in 20:
		data.calendar = CalendarState.new()
		LessonService.ensure_schedule(data, _rng(seed_value))
		var with_skill := data.calendar.lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"")
		assert_int(with_skill.size()).is_equal(1)
		assert_str(with_skill[0].skill_id).is_equal(&"defesa_rapida")


func test_ensure_schedule_has_no_skill_lesson_without_student_or_when_all_known() -> void:
	data.student = null
	LessonService.ensure_schedule(data, _rng(1))
	assert_int(data.calendar.lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"").size()).is_equal(0)
	data = PlayerData.new()
	data.student = StudentData.new()
	data.student.known_skills.assign([&"cura_rapida", &"atrapalhar", &"ataque_rapido", &"defesa_rapida", &"apaziguar"])
	LessonService.ensure_schedule(data, _rng(1))
	assert_int(data.calendar.lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"").size()).is_equal(0)


func test_ensure_schedule_has_no_skill_lesson_with_a_full_repertoire() -> void:
	var ids: Array[StringName] = []
	for i in StudentData.MAX_KNOWN_SKILLS:
		ids.append(StringName("fake_%d" % i))
	data.student.known_skills.assign(ids)
	LessonService.ensure_schedule(data, _rng(1))
	assert_int(data.calendar.lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"").size()).is_equal(0)


# --- Consultas ---

func test_lesson_at_and_current_lesson() -> void:
	var lesson := _scheduled(&"historia", &"", 3, P.MANHA)
	data.calendar.lessons.append(lesson)
	assert_object(LessonService.lesson_at(data.calendar, 3, P.MANHA)).is_same(lesson)
	assert_object(LessonService.lesson_at(data.calendar, 3, P.TARDE)).is_null()
	assert_object(LessonService.current_lesson(data.calendar)).is_null()
	data.calendar.day = 3
	assert_object(LessonService.current_lesson(data.calendar)).is_same(lesson)
	lesson.status = ScheduledLesson.Status.ASSISTIDA
	assert_object(LessonService.current_lesson(data.calendar)).is_null()
	assert_object(LessonService.lesson_at(data.calendar, 3, P.MANHA)).is_same(lesson)


func test_has_class_on_ignores_the_status() -> void:
	var lesson := _scheduled(&"historia", &"", 3, P.MANHA)
	data.calendar.lessons.append(lesson)
	assert_bool(LessonService.has_class_on(data.calendar, 3)).is_true()
	lesson.status = ScheduledLesson.Status.PERDIDA
	assert_bool(LessonService.has_class_on(data.calendar, 3)).is_true()
	assert_bool(LessonService.has_class_on(data.calendar, 4)).is_false()
	assert_bool(LessonService.has_class_on(null, 3)).is_false()


func test_current_event_only_when_pending_and_now() -> void:
	var event := ScheduledEvent.new()
	event.day = 2
	event.period = P.TARDE
	event.event_id = &"feira_da_cantina"
	data.calendar.week_event = event
	assert_object(LessonService.current_event(data.calendar)).is_null()
	data.calendar.day = 2
	data.calendar.period = P.TARDE
	assert_object(LessonService.current_event(data.calendar)).is_same(event)
	event.done = true
	assert_object(LessonService.current_event(data.calendar)).is_null()
	data.calendar.week_event = null
	assert_object(LessonService.current_event(data.calendar)).is_null()


func test_mark_missed_flags_only_the_pending_lesson_of_the_period() -> void:
	var lesson := _scheduled(&"historia", &"", 1, P.MANHA)
	data.calendar.lessons.append(lesson)
	assert_object(LessonService.mark_missed(data.calendar)).is_same(lesson)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_object(LessonService.mark_missed(data.calendar)).is_null()
	data.calendar.period = P.TARDE
	assert_object(LessonService.mark_missed(data.calendar)).is_null()


# --- quiz ---

func test_quiz_has_three_shuffled_questions_and_the_right_index() -> void:
	var lesson := ContentDB.lesson(&"historia")
	var orders := {}
	for seed_value in 60:
		var quiz := LessonService.quiz(lesson, _rng(seed_value))
		assert_int(quiz.size()).is_equal(LessonData.QUESTION_COUNT)
		var questions := {}
		var order := ""
		for entry in quiz:
			questions[entry["question"]] = true
			order += String(entry["question"]).right(2)
			var answers: Array = entry["answers"]
			assert_int(answers.size()).is_equal(3)
			assert_int(answers.duplicate().filter(func(a: String) -> bool: return answers.count(a) == 1).size()).is_equal(3)
			assert_str(answers[entry["right"]]).ends_with("_A")
			assert_str(answers[entry["right"]]).starts_with(String(entry["question"]))
		assert_int(questions.size()).is_equal(3)
		orders[order] = true
	assert_int(orders.size()).is_greater(1)


func test_quiz_same_seed_same_order() -> void:
	var lesson := ContentDB.lesson(&"historia")
	assert_array(LessonService.quiz(lesson, _rng(5))).is_equal(LessonService.quiz(lesson, _rng(5)))


# --- complete ---

func test_quiz_xp_from_zero_to_three_correct() -> void:
	var expected := [10, 20, 30, 40]
	for correct in 4:
		data = PlayerData.new()
		data.student = StudentData.new()
		var result := LessonService.complete(data, _scheduled(&"historia"), correct, false, _rng(1))
		assert_int(result["xp"]).is_equal(expected[correct])
		assert_int(data.student.current_xp).is_equal(expected[correct])
		assert_int(result["levels"]).is_equal(0)
		assert_str(result["skill_id"]).is_equal("")
		assert_bool(result["learned"]).is_false()


func test_quiz_correct_is_clamped() -> void:
	assert_int(LessonService.complete(data, _scheduled(&"historia"), 9, false, _rng(1))["xp"]).is_equal(40)
	assert_int(LessonService.complete(data, _scheduled(&"historia"), -4, false, _rng(1))["xp"]).is_equal(10)


func test_training_won_and_lost() -> void:
	var won := LessonService.complete(data, _scheduled(&"tatica_militar", &"", 2, P.TARDE), 0, true, _rng(1))
	assert_int(won["xp"]).is_equal(40)
	var lost := LessonService.complete(data, _scheduled(&"tatica_militar", &"", 3, P.TARDE), 0, false, _rng(1))
	assert_int(lost["xp"]).is_equal(10)
	assert_int(data.student.current_xp).is_equal(50)


func test_xp_that_pays_a_level_rolls_points() -> void:
	data.student.current_xp = 50
	var result := LessonService.complete(data, _scheduled(&"historia"), 3, false, _rng(1))
	assert_int(result["levels"]).is_equal(1)
	assert_int(result["points"]).is_between(1, 4)
	assert_int(data.student.level).is_equal(2)
	assert_int(data.student.pending_attribute_points).is_equal(result["points"])


func test_quiz_skill_is_learned_only_with_all_correct() -> void:
	var failed := LessonService.complete(data, _scheduled(&"medicina", &"cura_rapida"), 2, false, _rng(1))
	assert_bool(failed["learned"]).is_false()
	assert_str(failed["skill_id"]).is_equal("cura_rapida")
	assert_int(failed["xp"]).is_equal(0)
	assert_array(data.student.known_skills).is_empty()
	var passed := LessonService.complete(data, _scheduled(&"medicina", &"cura_rapida", 3), 3, false, _rng(1))
	assert_bool(passed["learned"]).is_true()
	assert_str(passed["skill_id"]).is_equal("cura_rapida")
	assert_int(passed["xp"]).is_equal(0)
	assert_array(data.student.known_skills).contains([&"cura_rapida"])
	assert_int(data.student.current_xp).is_equal(0)


func test_training_skill_is_learned_only_by_winning() -> void:
	var lost := LessonService.complete(data, _scheduled(&"tatica_militar", &"defesa_rapida", 2, P.TARDE), 3, false, _rng(1))
	assert_bool(lost["learned"]).is_false()
	var won := LessonService.complete(data, _scheduled(&"tatica_militar", &"defesa_rapida", 3, P.TARDE), 0, true, _rng(1))
	assert_bool(won["learned"]).is_true()
	assert_array(data.student.known_skills).contains([&"defesa_rapida"])


func test_known_skill_lesson_turns_into_xp() -> void:
	data.student.known_skills.assign([&"cura_rapida"])
	var result := LessonService.complete(data, _scheduled(&"medicina", &"cura_rapida"), 2, false, _rng(1))
	assert_str(result["skill_id"]).is_equal("")
	assert_bool(result["learned"]).is_false()
	assert_int(result["xp"]).is_equal(30)
	assert_int(data.student.current_xp).is_equal(30)


func test_xp_returned_is_what_the_student_really_gained() -> void:
	var config := BalanceConfig.current()
	data.student.level = config.student_max_level
	data.student.current_xp = StudentProgression.xp_for_level(config.student_max_level, config)
	var result := LessonService.complete(data, _scheduled(&"historia"), 3, false, _rng(1))
	assert_int(result["xp"]).is_equal(0)
	assert_int(result["levels"]).is_equal(0)
	assert_int(data.student.current_xp).is_equal(StudentProgression.xp_for_level(config.student_max_level, config))


func test_xp_returned_is_zero_without_a_student() -> void:
	data.student = null
	var quiz := LessonService.complete(data, _scheduled(&"historia"), 3, false, _rng(1))
	assert_int(quiz["xp"]).is_equal(0)
	var training := LessonService.complete(data, _scheduled(&"tatica_militar", &"", 3, P.TARDE), 0, true, _rng(1))
	assert_int(training["xp"]).is_equal(0)


func test_complete_marks_attended_emits_once_and_is_idempotent() -> void:
	var lesson := _scheduled(&"historia")
	LessonService.complete(data, lesson, 3, false, _rng(1))
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)
	assert_array(attended).is_equal([&"historia"])
	var again := LessonService.complete(data, lesson, 3, false, _rng(1))
	assert_int(again["xp"]).is_equal(0)
	assert_int(again["levels"]).is_equal(0)
	assert_int(data.student.current_xp).is_equal(40)
	assert_array(attended).is_equal([&"historia"])


func test_complete_does_not_touch_missed_lessons() -> void:
	var lesson := _scheduled(&"historia")
	lesson.status = ScheduledLesson.Status.PERDIDA
	var result := LessonService.complete(data, lesson, 3, false, _rng(1))
	assert_int(result["xp"]).is_equal(0)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_int(data.student.current_xp).is_equal(0)


func test_complete_does_not_advance_time() -> void:
	LessonService.complete(data, _scheduled(&"historia", &"", 1), 3, false, _rng(1))
	assert_int(data.calendar.day).is_equal(1)
	assert_int(data.calendar.period).is_equal(P.MANHA)


func test_complete_without_student_does_not_break() -> void:
	data.student = null
	var lesson := _scheduled(&"medicina", &"cura_rapida")
	var result := LessonService.complete(data, lesson, 3, false, _rng(1))
	assert_bool(result["learned"]).is_false()
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)
	assert_int(LessonService.complete(null, _scheduled(&"historia"), 3, false, _rng(1))["xp"]).is_equal(0)
	assert_int(LessonService.complete(data, null, 3, false, _rng(1))["xp"]).is_equal(0)


# --- Evento ---

func _event(event_id: StringName = &"feira_da_cantina") -> ScheduledEvent:
	var event := ScheduledEvent.new()
	event.day = 2
	event.period = P.TARDE
	event.event_id = event_id
	return event


func test_take_event_gives_the_items_once() -> void:
	var event := _event()
	var potion := ContentDB.item(&"pocao_pequena")
	assert_bool(LessonService.take_event(data, event)).is_true()
	assert_bool(event.done).is_true()
	assert_int(data.inventory.count_of(potion)).is_equal(2)
	assert_bool(LessonService.take_event(data, event)).is_false()
	assert_int(data.inventory.count_of(potion)).is_equal(2)


func test_take_event_does_not_advance_time() -> void:
	LessonService.take_event(data, _event())
	assert_int(data.calendar.day).is_equal(1)
	assert_int(data.calendar.period).is_equal(P.MANHA)


func test_decline_event_marks_done_without_items() -> void:
	var event := _event()
	LessonService.decline_event(event)
	assert_bool(event.done).is_true()
	assert_int(data.inventory.count_of(ContentDB.item(&"pocao_pequena"))).is_equal(0)
	assert_bool(LessonService.take_event(data, event)).is_false()
	LessonService.decline_event(null)
	assert_bool(LessonService.take_event(data, null)).is_false()


# --- Apaziguar (Story 5.4) ---

const APAZIGUAR_SAVE_DIR := "user://test_apaziguar_save"


func test_psychology_teaches_apaziguar_and_it_survives_the_save() -> void:
	assert_str(String(ContentDB.lesson(&"psicologia").skill_id)).is_equal("apaziguar")
	var result := LessonService.complete(data, _scheduled(&"psicologia", &"apaziguar"), LessonData.QUESTION_COUNT, false, _rng(1))
	assert_bool(result["learned"]).is_true()
	assert_array(data.student.active_skill_ids()).contains([&"apaziguar"])
	var service := SaveService.new(APAZIGUAR_SAVE_DIR)
	assert_bool(service.write(1, data, Vector2.ZERO)).is_true()
	var loaded: Dictionary = service.read(1)
	assert_bool(loaded.ok).is_true()
	var student: StudentData = loaded.value.player_data.student
	assert_array(student.known_skills).contains([&"apaziguar"])
	assert_array(student.active_skill_ids()).contains([&"apaziguar"])
	for file in DirAccess.get_files_at(APAZIGUAR_SAVE_DIR):
		DirAccess.remove_absolute("%s/%s" % [APAZIGUAR_SAVE_DIR, file])
	DirAccess.remove_absolute(APAZIGUAR_SAVE_DIR)
