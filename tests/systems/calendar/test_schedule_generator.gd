extends GdUnitTestSuite
## ScheduleGenerator (Story 4.5, T3): a grade da semana (4 aulas em 4 dias, treino
## à tarde e quizzes de manhã) e o evento da semana. Regras puras: tudo montado
## em código, sem ContentDB, e o RNG vem do teste.

const P := CalendarState.Period

var calendar: CalendarState
var disciplines: Array[LessonData]


func before_test() -> void:
	calendar = CalendarState.new()
	disciplines = _build_disciplines()


## 16 quizzes (q01..q16; q01 ensina "skill_q") e 2 treinos (t01 ensina "skill_t", t02).
func _build_disciplines() -> Array[LessonData]:
	var result: Array[LessonData] = []
	for i in range(1, 17):
		var skill := &"skill_q" if i == 1 else &""
		result.append(_lesson(StringName("q%02d" % i), LessonData.Activity.QUIZ, skill))
	result.append(_lesson(&"t01", LessonData.Activity.TREINO, &"skill_t"))
	result.append(_lesson(&"t02", LessonData.Activity.TREINO, &""))
	return result


func _lesson(id: StringName, activity: LessonData.Activity, skill: StringName) -> LessonData:
	var lesson := LessonData.new()
	lesson.id = id
	lesson.activity = activity
	lesson.skill_id = skill
	return lesson


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _generate(seed_value: int, teachable: Array[StringName] = [], blocked: Dictionary = {}) -> Array[ScheduledLesson]:
	return ScheduleGenerator.generate(calendar, disciplines, teachable, blocked, _rng(seed_value))


func _signature(lessons: Array[ScheduledLesson]) -> Array:
	var result := []
	for lesson in lessons:
		result.append("%d/%d/%s/%s" % [lesson.day, lesson.period, lesson.lesson_id, lesson.skill_id])
	return result


func _count_by_skill(lessons: Array[ScheduledLesson]) -> int:
	var count := 0
	for lesson in lessons:
		if lesson.skill_id != &"":
			count += 1
	return count


func test_week_has_four_lessons_on_four_days_in_200_seeds() -> void:
	for seed_value in 200:
		var lessons := _generate(seed_value)
		assert_int(lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
		var days := {}
		var trainings := 0
		var quizzes := 0
		for i in lessons.size():
			var lesson := lessons[i]
			days[lesson.day] = true
			assert_int(lesson.day).is_between(2, 7)
			assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)
			if lesson.period == P.TARDE:
				trainings += 1
			elif lesson.period == P.MANHA:
				quizzes += 1
			if i > 0:
				var before := lessons[i - 1]
				assert_bool(before.day * 3 + before.period < lesson.day * 3 + lesson.period).is_true()
		assert_int(days.size()).is_equal(4)
		assert_int(trainings).is_equal(1)
		assert_int(quizzes).is_equal(3)


func test_training_is_in_the_afternoon_and_quizzes_in_the_morning() -> void:
	for seed_value in 50:
		for lesson in _generate(seed_value):
			var is_training := lesson.lesson_id == &"t01" or lesson.lesson_id == &"t02"
			assert_int(lesson.period).is_equal(P.TARDE if is_training else P.MANHA)


func test_exactly_one_skill_lesson_in_the_right_discipline() -> void:
	var teachable: Array[StringName] = [&"skill_q", &"skill_t"]
	var seen_skills := {}
	for seed_value in 200:
		var lessons := _generate(seed_value, teachable)
		assert_int(_count_by_skill(lessons)).is_equal(1)
		assert_int(lessons.size()).is_equal(4)
		for lesson in lessons:
			if lesson.skill_id != &"":
				seen_skills[lesson.skill_id] = true
				var expected := &"q01" if lesson.skill_id == &"skill_q" else &"t01"
				assert_str(lesson.lesson_id).is_equal(expected)
	assert_int(seen_skills.size()).is_equal(2)


func test_skill_lesson_that_is_a_training_leaves_no_other_training() -> void:
	var teachable: Array[StringName] = [&"skill_t"]
	for seed_value in 100:
		var lessons := _generate(seed_value, teachable)
		var trainings := lessons.filter(func(l: ScheduledLesson) -> bool: return l.period == P.TARDE)
		assert_int(trainings.size()).is_equal(1)
		assert_str(trainings[0].lesson_id).is_equal(&"t01")
		assert_str(trainings[0].skill_id).is_equal(&"skill_t")


func test_skill_lesson_that_is_a_quiz_adds_an_xp_training() -> void:
	var teachable: Array[StringName] = [&"skill_q"]
	for seed_value in 100:
		var lessons := _generate(seed_value, teachable)
		var trainings := lessons.filter(func(l: ScheduledLesson) -> bool: return l.period == P.TARDE)
		assert_int(trainings.size()).is_equal(1)
		assert_str(trainings[0].skill_id).is_equal(&"")


func test_no_skill_lesson_when_nothing_to_teach() -> void:
	for seed_value in 200:
		assert_int(_count_by_skill(_generate(seed_value))).is_equal(0)


func test_same_seed_same_schedule() -> void:
	var teachable: Array[StringName] = [&"skill_q", &"skill_t"]
	for seed_value in 50:
		calendar = CalendarState.new()
		var first := _signature(_generate(seed_value, teachable))
		calendar = CalendarState.new()
		var second := _signature(_generate(seed_value, teachable))
		assert_array(second).is_equal(first)


func test_quiz_disciplines_do_not_repeat_across_weeks_until_exhausted() -> void:
	## 6 semanas x 3 quizzes = 18 vagas para 16 quizzes: as 5 primeiras semanas (15) não repetem.
	for seed_value in 20:
		calendar = CalendarState.new()
		var seen := {}
		for week in range(2, 7):
			calendar.day = (week - 1) * 7 + 1
			var lessons := ScheduleGenerator.generate(calendar, disciplines, [], {}, _rng(seed_value + week))
			for lesson in lessons:
				if lesson.period == P.MANHA:
					assert_bool(seen.has(lesson.lesson_id)).is_false()
					seen[lesson.lesson_id] = true
		assert_int(seen.size()).is_equal(15)


func test_exhausted_disciplines_reset_without_repeating_in_the_same_week() -> void:
	for seed_value in 50:
		calendar = CalendarState.new()
		for week in range(2, 12):
			calendar.day = (week - 1) * 7 + 1
			var lessons := ScheduleGenerator.generate(calendar, disciplines, [], {}, _rng(seed_value * 31 + week))
			var ids := {}
			for lesson in lessons:
				ids[lesson.lesson_id] = true
			assert_int(ids.size()).is_equal(4)


func test_unseen_discipline_that_did_not_fit_stays_unseen_and_comes_first_next_week() -> void:
	## Só a manhã do dia 2 livre: das 2 inéditas (q15, q16) só 1 cabe. A que ficou de
	## fora continua inédita, o ciclo não recomeça, e ela abre a semana seguinte.
	var blocked := {}
	for day in range(3, 8):
		blocked[Vector2i(day, P.MANHA)] = true
	for seed_value in 30:
		calendar = CalendarState.new()
		calendar.day = 1
		for i in range(1, 15):
			calendar.seen_disciplines.append(StringName("q%02d" % i))
		var lessons := _generate(seed_value, [], blocked)
		var mornings := lessons.filter(func(l: ScheduledLesson) -> bool: return l.period == P.MANHA)
		assert_int(mornings.size()).is_equal(1)
		var chosen: StringName = mornings[0].lesson_id
		assert_array([&"q15", &"q16"]).contains([chosen])
		var dropped: StringName = &"q16" if chosen == &"q15" else &"q15"
		assert_int(calendar.seen_disciplines.size()).is_equal(15)
		assert_bool(calendar.seen_disciplines.has(dropped)).is_false()
		calendar.day = 8
		var next := ScheduleGenerator.generate(calendar, disciplines, [], {}, _rng(seed_value + 1000))
		var ids: Array[StringName] = []
		for lesson in next:
			ids.append(lesson.lesson_id)
		assert_bool(ids.has(dropped)).is_true()


func test_all_quiz_disciplines_pass_before_any_repeat_in_many_seeds() -> void:
	## 16 quizzes, 3 por semana: as 5 primeiras semanas dão 15 distintas e a 6ª traz a
	## que falta (mais 2 do ciclo novo, que não repetem entre si nem a inédita).
	for seed_value in 40:
		calendar = CalendarState.new()
		var passed := {}
		for week in range(1, 6):
			calendar.day = (week - 1) * 7 + 1
			for lesson in ScheduleGenerator.generate(calendar, disciplines, [], {}, _rng(seed_value * 17 + week)):
				if lesson.period == P.MANHA:
					assert_bool(passed.has(lesson.lesson_id)).is_false()
					passed[lesson.lesson_id] = true
		assert_int(passed.size()).is_equal(15)
		calendar.day = 29
		var sixth := ScheduleGenerator.generate(calendar, disciplines, [], {}, _rng(seed_value * 17 + 6))
		var morning_ids := {}
		for lesson in sixth:
			if lesson.period == P.MANHA:
				morning_ids[lesson.lesson_id] = true
		assert_int(morning_ids.size()).is_equal(3)
		var missing := 0
		for lesson in disciplines:
			if lesson.activity == LessonData.Activity.QUIZ and not passed.has(lesson.id):
				missing += 1
				assert_bool(morning_ids.has(lesson.id)).is_true()
		assert_int(missing).is_equal(1)


func test_only_scheduled_xp_quizzes_go_to_seen_disciplines() -> void:
	var teachable: Array[StringName] = [&"skill_q"]
	var lessons := _generate(3, teachable)
	var xp_quizzes: Array[StringName] = []
	for lesson in lessons:
		if lesson.period == P.MANHA and lesson.skill_id == &"":
			xp_quizzes.append(lesson.lesson_id)
	assert_array(calendar.seen_disciplines).contains_exactly_in_any_order(xp_quizzes)
	assert_bool(calendar.seen_disciplines.has(&"q01")).is_false()


func test_skill_quiz_alone_does_not_stall_the_cycle() -> void:
	## Só uma skill, de quiz (q01): ela entra toda semana, nunca fica inédita e não pode
	## segurar o ciclo. Ao fim de cada semana, os quizzes de XP (sem o da skill) não
	## diferem em mais de 1 aparição entre si: nenhum se repete fora de controle.
	var teachable: Array[StringName] = [&"skill_q"]
	for seed_value in 20:
		calendar = CalendarState.new()
		var counts := {}
		for week in range(2, 17):
			calendar.day = (week - 1) * 7 + 1
			var lessons := ScheduleGenerator.generate(calendar, disciplines, teachable, {}, _rng(seed_value * 100 + week))
			var skill_lessons := lessons.filter(func(l: ScheduledLesson) -> bool: return l.skill_id != &"")
			assert_int(skill_lessons.size()).is_equal(1)
			assert_str(skill_lessons[0].lesson_id).is_equal(&"q01")
			for lesson in lessons:
				if lesson.period == P.MANHA and lesson.skill_id == &"":
					counts[lesson.lesson_id] = counts.get(lesson.lesson_id, 0) + 1
			var low := 999
			var high := 0
			for lesson in disciplines:
				if lesson.activity == LessonData.Activity.QUIZ and lesson.id != &"q01":
					var n: int = counts.get(lesson.id, 0)
					low = mini(low, n)
					high = maxi(high, n)
			assert_int(high - low).is_less_equal(1)


func test_never_on_day_one() -> void:
	for seed_value in 100:
		for lesson in _generate(seed_value):
			assert_int(lesson.day).is_greater(1)


func test_beat_blocking_a_slot_keeps_lessons_off_it() -> void:
	var blocked := {Vector2i(3, P.MANHA): true, Vector2i(4, P.TARDE): true}
	for seed_value in 100:
		for lesson in _generate(seed_value, [], blocked):
			assert_bool(blocked.has(Vector2i(lesson.day, lesson.period))).is_false()


func test_mostly_blocked_mornings_still_fit_the_maximum() -> void:
	## Só as manhãs dos dias 2 e 3 livres: 2 quizzes cabem, o treino cabe
	## à tarde, e a 4a aula (quiz) não tem vaga.
	var blocked := {}
	for day in range(4, 8):
		blocked[Vector2i(day, P.MANHA)] = true
	for seed_value in 100:
		var lessons := _generate(seed_value, [], blocked)
		var mornings := lessons.filter(func(l: ScheduledLesson) -> bool: return l.period == P.MANHA)
		var afternoons := lessons.filter(func(l: ScheduledLesson) -> bool: return l.period == P.TARDE)
		assert_int(mornings.size()).is_equal(2)
		assert_int(afternoons.size()).is_equal(1)


func test_backtracking_finds_a_fit_that_a_greedy_pick_would_miss() -> void:
	## Tardes livres: dias 2 e 3. Manhãs livres: dias 2, 4 e 5. Se o treino
	## pegasse o dia 2, só 3 aulas caberiam; as 4 exigem o treino no dia 3.
	var blocked := {}
	for day in range(2, 8):
		if not [2, 4, 5].has(day):
			blocked[Vector2i(day, P.MANHA)] = true
		if not [2, 3].has(day):
			blocked[Vector2i(day, P.TARDE)] = true
	for seed_value in 100:
		var lessons := _generate(seed_value, [], blocked)
		assert_int(lessons.size()).is_equal(4)
		var training := lessons.filter(func(l: ScheduledLesson) -> bool: return l.period == P.TARDE)
		assert_int(training[0].day).is_equal(3)


func test_mid_week_uses_only_future_slots() -> void:
	calendar.day = 4
	calendar.period = P.TARDE
	for seed_value in 100:
		for lesson in _generate(seed_value):
			assert_bool(lesson.day * 3 + lesson.period >= 4 * 3 + P.TARDE).is_true()
			assert_int(lesson.day).is_between(4, 7)


func test_current_slot_is_valid() -> void:
	calendar.day = 6
	calendar.period = P.TARDE
	var found_current := false
	for seed_value in 100:
		for lesson in _generate(seed_value):
			if lesson.day == 6 and lesson.period == P.TARDE:
				found_current = true
	assert_bool(found_current).is_true()


func test_sunday_night_is_empty_without_breaking() -> void:
	calendar.day = 7
	calendar.period = P.NOITE
	assert_array(_generate(1)).is_empty()


func test_second_week_uses_that_weeks_days() -> void:
	calendar.day = 8
	for seed_value in 50:
		for lesson in _generate(seed_value):
			assert_int(lesson.day).is_between(8, 14)


func test_no_disciplines_gives_empty() -> void:
	var none: Array[LessonData] = []
	var lessons := ScheduleGenerator.generate(calendar, none, [], {}, _rng(1))
	assert_array(lessons).is_empty()


# --- Evento da semana ---

func _event(id: StringName) -> SchoolEventData:
	var event := SchoolEventData.new()
	event.id = id
	return event


func _events() -> Array[SchoolEventData]:
	return [_event(&"feira"), _event(&"ronda")]


func _has_lesson_at(lessons: Array[ScheduledLesson], event: ScheduledEvent) -> bool:
	for lesson in lessons:
		if lesson.day == event.day and lesson.period == event.period:
			return true
	return false


func test_event_with_chance_one_always_lands_on_a_lesson() -> void:
	for seed_value in 100:
		var lessons := _generate(seed_value)
		var event := ScheduleGenerator.pick_event(calendar, lessons, _events(), {}, 1.0, _rng(seed_value))
		assert_object(event).is_not_null()
		assert_bool(_has_lesson_at(lessons, event)).is_true()
		assert_bool(event.done).is_false()


func test_event_with_chance_zero_never_lands_on_a_lesson() -> void:
	for seed_value in 100:
		var lessons := _generate(seed_value)
		var event := ScheduleGenerator.pick_event(calendar, lessons, _events(), {}, 0.0, _rng(seed_value))
		assert_object(event).is_not_null()
		assert_bool(_has_lesson_at(lessons, event)).is_false()
		assert_bool(event.period == P.MANHA or event.period == P.TARDE).is_true()
		assert_int(event.day).is_between(2, 7)


func test_event_respects_blocked_and_past_slots() -> void:
	calendar.day = 4
	calendar.period = P.TARDE
	var blocked := {Vector2i(5, P.MANHA): true}
	for seed_value in 100:
		var lessons := _generate(seed_value)
		var event := ScheduleGenerator.pick_event(calendar, lessons, _events(), blocked, 0.0, _rng(seed_value))
		assert_object(event).is_not_null()
		assert_bool(blocked.has(Vector2i(event.day, event.period))).is_false()
		assert_bool(event.day * 3 + event.period >= 4 * 3 + P.TARDE).is_true()


func test_event_falls_back_to_the_other_group_when_one_is_empty() -> void:
	var no_lessons: Array[ScheduledLesson] = []
	var event := ScheduleGenerator.pick_event(calendar, no_lessons, _events(), {}, 1.0, _rng(1))
	assert_object(event).is_not_null()
	var lessons := _generate(1)
	var blocked := {}
	for day in range(1, 8):
		for period in [P.MANHA, P.TARDE]:
			if not _has_lesson_at(lessons, _slot(day, period)):
				blocked[Vector2i(day, period)] = true
	var on_lesson := ScheduleGenerator.pick_event(calendar, lessons, _events(), blocked, 0.0, _rng(1))
	assert_object(on_lesson).is_not_null()
	assert_bool(_has_lesson_at(lessons, on_lesson)).is_true()


func _slot(day: int, period: int) -> ScheduledEvent:
	var slot := ScheduledEvent.new()
	slot.day = day
	slot.period = period
	return slot


func test_event_is_null_without_events_or_slots() -> void:
	var no_events: Array[SchoolEventData] = []
	var lessons := _generate(1)
	assert_object(ScheduleGenerator.pick_event(calendar, lessons, no_events, {}, 0.5, _rng(1))).is_null()
	calendar.day = 7
	calendar.period = P.NOITE
	var none: Array[ScheduledLesson] = []
	assert_object(ScheduleGenerator.pick_event(calendar, none, _events(), {}, 0.5, _rng(1))).is_null()


func test_event_same_seed_same_event() -> void:
	var lessons := _generate(5)
	var first := ScheduleGenerator.pick_event(calendar, lessons, _events(), {}, 0.5, _rng(9))
	var second := ScheduleGenerator.pick_event(calendar, lessons, _events(), {}, 0.5, _rng(9))
	assert_str(second.event_id).is_equal(first.event_id)
	assert_int(second.day).is_equal(first.day)
	assert_int(second.period).is_equal(first.period)
