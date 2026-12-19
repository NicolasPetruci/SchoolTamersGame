extends GdUnitTestSuite
## Grade da punição (Story 4.6, T2): `ScheduleGenerator.generate_mandatory`, a
## grade que o `LessonService.ensure_schedule` gera na punição, o XP fixo da aula
## obrigatória e a ligação com o tempo (Calendar). Disciplinas reais do ContentDB.

const P := CalendarState.Period

var data: PlayerData
var order: Array = []


func before_test() -> void:
	data = PlayerData.new()
	data.student = StudentData.new()
	order = []
	GameEvents.lesson_missed.connect(_on_missed)
	GameEvents.warnings_changed.connect(_on_warnings)
	GameEvents.detention_started.connect(_on_started)
	GameEvents.day_advanced.connect(_on_day)
	GameEvents.week_started.connect(_on_week)
	GameEvents.period_changed.connect(_on_period)


func after_test() -> void:
	StoryDirector.beats_override = null
	GameEvents.lesson_missed.disconnect(_on_missed)
	GameEvents.warnings_changed.disconnect(_on_warnings)
	GameEvents.detention_started.disconnect(_on_started)
	GameEvents.day_advanced.disconnect(_on_day)
	GameEvents.week_started.disconnect(_on_week)
	GameEvents.period_changed.disconnect(_on_period)


func _on_missed(lesson_id: StringName) -> void:
	order.append("missed:%s" % lesson_id)


func _on_warnings(count: int) -> void:
	order.append("warnings:%d" % count)


func _on_started(until_day: int) -> void:
	order.append("detention:%d" % until_day)


func _on_day(day: int) -> void:
	order.append("day:%d" % day)


func _on_week(week: int) -> void:
	order.append("week:%d" % week)


func _on_period(day: int, period: int) -> void:
	order.append("period:%d:%d" % [day, period])


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _pending_lesson(day: int, period: int = P.MANHA, mandatory: bool = false) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.period = period
	lesson.lesson_id = &"historia"
	lesson.mandatory = mandatory
	data.calendar.lessons.append(lesson)
	return lesson


func _mandatory_days() -> Array[int]:
	var days: Array[int] = []
	for lesson in data.calendar.lessons:
		if lesson.mandatory:
			days.append(lesson.day)
	return days


## Começa a punição no dia `day` (manhã) com a semana dele já gerada.
func _start_detention_on(day: int, seed_value: int) -> void:
	data.calendar.day = day
	data.calendar.schedule_week = CalendarRules.week_of(day)
	data.calendar.warnings = 9
	WarningService.on_lesson_missed(data, _pending_lesson(day), _rng(seed_value))


## Passa os períodos como o Calendar, mas com o RNG do teste, e assiste a aula
## obrigatória de cada dia. Devolve os dias que tiveram aula.
func _attend_the_whole_detention(rng: RandomNumberGenerator) -> Array[int]:
	var calendar := data.calendar
	var days: Array[int] = []
	var guard := 0
	while WarningService.is_detained(calendar) and guard < 200:
		guard += 1
		var lesson := LessonService.current_lesson(calendar)
		if lesson != null:
			assert_bool(lesson.mandatory).is_true()
			days.append(lesson.day)
			LessonService.complete(data, lesson, 3, false, rng)
		LessonService.mark_missed(calendar)
		var result := CalendarRules.advance_period(calendar)
		if result["week_started"]:
			LessonService.ensure_schedule(data, rng)
	return days


# --- generate_mandatory ---

func test_generate_mandatory_gives_one_quiz_a_day() -> void:
	var calendar := CalendarState.new()
	for seed_value in 30:
		calendar.seen_disciplines.clear()
		var lessons := ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 4, 7, {}, _rng(seed_value))
		assert_int(lessons.size()).is_equal(4)
		var ids := {}
		for i in lessons.size():
			assert_int(lessons[i].day).is_equal(4 + i)
			assert_int(lessons[i].period).is_equal(P.MANHA)
			assert_bool(lessons[i].mandatory).is_true()
			assert_str(lessons[i].skill_id).is_equal(&"")
			assert_int(ContentDB.lesson(lessons[i].lesson_id).activity).is_equal(LessonData.Activity.QUIZ)
			ids[lessons[i].lesson_id] = true
		assert_int(ids.size()).is_equal(4)


func test_generate_mandatory_goes_to_the_afternoon_when_the_morning_is_blocked() -> void:
	var calendar := CalendarState.new()
	var blocked := {Vector2i(5, P.MANHA): true, Vector2i(6, P.MANHA): true, Vector2i(6, P.TARDE): true}
	var lessons := ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 4, 7, blocked, _rng(1))
	var slots := {}
	for lesson in lessons:
		slots[lesson.day] = lesson.period
	assert_int(slots[4]).is_equal(P.MANHA)
	assert_int(slots[5]).is_equal(P.TARDE)
	assert_bool(slots.has(6)).is_false()
	assert_int(slots[7]).is_equal(P.MANHA)


func test_generate_mandatory_skips_a_morning_that_already_passed() -> void:
	var calendar := CalendarState.new()
	calendar.day = 8
	calendar.period = P.TARDE
	var lessons := ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 8, 8, {}, _rng(1))
	assert_int(lessons.size()).is_equal(1)
	assert_int(lessons[0].period).is_equal(P.TARDE)


func test_generate_mandatory_does_not_repeat_what_is_already_in_the_week() -> void:
	var calendar := CalendarState.new()
	var present: Array[StringName] = []
	for lesson in ContentDB.lessons():
		if lesson.activity == LessonData.Activity.QUIZ and present.size() < 4:
			present.append(lesson.id)
	for i in present.size():
		var scheduled := ScheduledLesson.new()
		scheduled.day = 2 + i
		scheduled.lesson_id = present[i]
		calendar.lessons.append(scheduled)
	for seed_value in 30:
		calendar.seen_disciplines.clear()
		var lessons := ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 6, 7, {}, _rng(seed_value))
		for lesson in lessons:
			assert_bool(present.has(lesson.lesson_id)).is_false()
		assert_bool(lessons[0].lesson_id != lessons[1].lesson_id).is_true()


func test_generate_mandatory_feeds_the_discipline_cycle_and_restarts_it_when_complete() -> void:
	var calendar := CalendarState.new()
	var lessons := ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 2, 4, {}, _rng(3))
	assert_int(calendar.seen_disciplines.size()).is_equal(3)
	for lesson in lessons:
		assert_bool(calendar.seen_disciplines.has(lesson.lesson_id)).is_true()
	## Ciclo quase completo: só falta a última; ela vem primeiro e o ciclo recomeça.
	calendar.seen_disciplines.clear()
	var quizzes: Array[StringName] = []
	for lesson in ContentDB.lessons():
		if lesson.activity == LessonData.Activity.QUIZ:
			quizzes.append(lesson.id)
	var missing: StringName = quizzes.pop_back()
	calendar.seen_disciplines.assign(quizzes)
	lessons = ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 2, 3, {}, _rng(4))
	assert_str(lessons[0].lesson_id).is_equal(missing)
	## O ciclo novo começa só com a que veio depois de fechar o velho.
	assert_array(calendar.seen_disciplines).is_equal([lessons[1].lesson_id])


func test_generate_mandatory_is_deterministic_per_seed() -> void:
	var first := CalendarState.new()
	var second := CalendarState.new()
	var a := ScheduleGenerator.generate_mandatory(first, ContentDB.lessons(), 2, 9, {}, _rng(7))
	var b := ScheduleGenerator.generate_mandatory(second, ContentDB.lessons(), 2, 9, {}, _rng(7))
	assert_int(a.size()).is_equal(8)
	for i in a.size():
		assert_str(a[i].lesson_id).is_equal(b[i].lesson_id)


func test_generate_mandatory_repeats_a_quiz_when_the_week_runs_out_of_disciplines() -> void:
	var few: Array[LessonData] = []
	for lesson in ContentDB.lessons():
		if lesson.activity == LessonData.Activity.QUIZ and few.size() < 2:
			few.append(lesson)
	assert_int(few.size()).is_equal(2)
	for seed_value in 20:
		var calendar := CalendarState.new()
		var lessons := ScheduleGenerator.generate_mandatory(calendar, few, 1, 5, {}, _rng(seed_value))
		## Um dia sem aula deixaria a punição sem a aula do dia: repete em vez de pular.
		assert_int(lessons.size()).is_equal(5)
		for i in lessons.size():
			assert_int(lessons[i].day).is_equal(1 + i)
			assert_bool(lessons[i].mandatory).is_true()
			assert_bool(few.any(func(l: LessonData) -> bool: return l.id == lessons[i].lesson_id)).is_true()


func test_generate_mandatory_with_no_quizzes_or_no_days_is_empty() -> void:
	var calendar := CalendarState.new()
	var none: Array[LessonData] = []
	assert_array(ScheduleGenerator.generate_mandatory(calendar, none, 2, 5, {}, _rng(1))).is_empty()
	assert_array(ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), 5, 4, {}, _rng(1))).is_empty()


func test_generate_leaves_normal_lessons_without_the_mandatory_flag() -> void:
	var calendar := CalendarState.new()
	var no_skills: Array[StringName] = []
	var lessons := ScheduleGenerator.generate(calendar, ContentDB.lessons(), no_skills, {}, _rng(5))
	assert_int(lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
	for lesson in lessons:
		assert_bool(lesson.mandatory).is_false()


# --- ensure_schedule na punição ---

func test_ensure_schedule_in_detention_gives_only_the_mandatory_lessons() -> void:
	data.calendar.day = 8
	data.calendar.detention_until = 11
	data.calendar.week_event = ScheduledEvent.new()
	assert_bool(LessonService.ensure_schedule(data, _rng(1))).is_true()
	assert_int(data.calendar.schedule_week).is_equal(2)
	assert_object(data.calendar.week_event).is_null()
	assert_array(_mandatory_days()).is_equal([8, 9, 10, 11])
	assert_int(data.calendar.lessons.size()).is_equal(4)


func test_ensure_schedule_in_detention_starts_today_in_the_middle_of_the_week() -> void:
	data.calendar.day = 10
	data.calendar.detention_until = 30
	LessonService.ensure_schedule(data, _rng(1))
	assert_array(_mandatory_days()).is_equal([10, 11, 12, 13, 14])


func test_ensure_schedule_in_detention_ends_at_the_week_end() -> void:
	data.calendar.day = 15
	data.calendar.detention_until = 99
	LessonService.ensure_schedule(data, _rng(1))
	assert_array(_mandatory_days()).is_equal([15, 16, 17, 18, 19, 20, 21])


func test_week_after_the_detention_gets_the_normal_grade() -> void:
	data.calendar.day = 15
	data.calendar.detention_until = 14
	LessonService.ensure_schedule(data, _rng(1))
	assert_array(_mandatory_days()).is_empty()
	assert_int(data.calendar.lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)


func test_the_week_the_detention_ends_gets_no_extra_lessons() -> void:
	_start_detention_on(4, 1)
	## Termina no dia 14 (fim da semana 2): a semana 2 só tem as obrigatórias.
	assert_int(data.calendar.detention_until).is_equal(14)
	data.calendar.day = 8
	LessonService.ensure_schedule(data, _rng(2))
	assert_array(_mandatory_days()).is_equal([8, 9, 10, 11, 12, 13, 14])
	assert_int(data.calendar.lessons.size()).is_equal(7)


func test_ensure_schedule_in_detention_uses_the_afternoon_when_a_beat_blocks_the_morning() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"bloqueio"
	beat.day = 9
	beat.period = P.MANHA
	beat.blocks_period = true
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	data.calendar.day = 8
	data.calendar.detention_until = 11
	LessonService.ensure_schedule(data, _rng(1))
	assert_object(LessonService.lesson_at(data.calendar, 9, P.TARDE)).is_not_null()
	assert_object(LessonService.lesson_at(data.calendar, 9, P.MANHA)).is_null()


func test_detention_has_one_quiz_a_day_in_100_seeds_across_two_week_turns() -> void:
	## A décima no dia 6: a punição vai do dia 7 ao 16 (semanas 1, 2 e 3).
	for seed_value in 100:
		data = PlayerData.new()
		var rng := _rng(seed_value)
		_start_detention_on(6, seed_value)
		assert_int(data.calendar.detention_until).is_equal(16)
		assert_array(_mandatory_days()).is_equal([7])
		var days := _attend_the_whole_detention(rng)
		assert_array(days).is_equal([7, 8, 9, 10, 11, 12, 13, 14, 15, 16])
		assert_int(data.calendar.detention_until).is_equal(16)
		for week in [2, 3]:
			var ids := {}
			for lesson in data.calendar.lessons:
				if CalendarRules.week_of(lesson.day) == week:
					assert_bool(ids.has(lesson.lesson_id)).is_false()
					ids[lesson.lesson_id] = true


# --- complete ---

func test_mandatory_lesson_gives_only_the_attendance_xp_whatever_the_hits() -> void:
	var attend := BalanceConfig.current().lesson_xp_attend
	for hits in [0, 1, 3]:
		data = PlayerData.new()
		data.student = StudentData.new()
		var lesson := _pending_lesson(2, P.MANHA, true)
		var result := LessonService.complete(data, lesson, hits, false, _rng(1))
		assert_int(result["xp"]).is_equal(attend)
		assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)


func test_a_normal_lesson_still_pays_the_hit_bonus() -> void:
	var config := BalanceConfig.current()
	var lesson := _pending_lesson(2)
	var result := LessonService.complete(data, lesson, 3, false, _rng(1))
	assert_int(result["xp"]).is_equal(config.lesson_xp_attend + config.lesson_xp_per_correct * 3)


func test_attending_in_detention_does_not_change_the_last_day() -> void:
	data.calendar.day = 8
	data.calendar.detention_until = 11
	LessonService.ensure_schedule(data, _rng(1))
	LessonService.complete(data, LessonService.current_lesson(data.calendar), 3, false, _rng(1))
	assert_int(data.calendar.detention_until).is_equal(11)


# --- lessons_at_risk ---

func test_lessons_at_risk_looks_at_the_current_period_and_the_next_ones() -> void:
	data.calendar.day = 3
	data.calendar.period = P.TARDE
	var now := _pending_lesson(3, P.TARDE)
	var next_morning := _pending_lesson(4, P.MANHA)
	var later := _pending_lesson(5, P.MANHA)
	assert_array(LessonService.lessons_at_risk(data.calendar, 1)).is_equal([now])
	assert_array(LessonService.lessons_at_risk(data.calendar, 2)).is_equal([now])
	assert_array(LessonService.lessons_at_risk(data.calendar, 3)).is_equal([now, next_morning])
	assert_array(LessonService.lessons_at_risk(data.calendar, 4)).is_equal([now, next_morning])
	assert_array(LessonService.lessons_at_risk(data.calendar, 5)).is_equal([now, next_morning])
	assert_array(LessonService.lessons_at_risk(data.calendar, 6)).is_equal([now, next_morning, later])


func test_lessons_at_risk_ignores_attended_and_missed_lessons_and_empty_input() -> void:
	data.calendar.day = 3
	var attended := _pending_lesson(3)
	attended.status = ScheduledLesson.Status.ASSISTIDA
	var missed := _pending_lesson(3, P.TARDE)
	missed.status = ScheduledLesson.Status.PERDIDA
	assert_array(LessonService.lessons_at_risk(data.calendar, 3)).is_empty()
	assert_array(LessonService.lessons_at_risk(data.calendar, 0)).is_empty()
	assert_array(LessonService.lessons_at_risk(null, 3)).is_empty()


func test_lessons_at_risk_turns_the_day() -> void:
	data.calendar.day = 3
	data.calendar.period = P.NOITE
	var next_morning := _pending_lesson(4, P.MANHA)
	assert_array(LessonService.lessons_at_risk(data.calendar, 1)).is_empty()
	assert_array(LessonService.lessons_at_risk(data.calendar, 2)).is_equal([next_morning])


# --- Ligação com o tempo (Calendar) ---

func test_calendar_missed_lesson_adds_a_warning_after_lesson_missed() -> void:
	data.calendar.day = 2
	_pending_lesson(2)
	Calendar.advance_period(data)
	assert_int(data.calendar.warnings).is_equal(1)
	assert_array(order).is_equal(["missed:historia", "warnings:1", "period:2:%d" % P.TARDE])


func test_calendar_tenth_warning_signal_order() -> void:
	data.calendar.day = 2
	data.calendar.schedule_week = 1
	data.calendar.warnings = 9
	data.inventory.tamed_creatures.append(CreatureData.new())
	_pending_lesson(2)
	Calendar.advance_period(data)
	assert_array(order).is_equal(["missed:historia", "warnings:10", "detention:12", "period:2:%d" % P.TARDE])
	assert_int(data.calendar.detention_until).is_equal(12)
	assert_array(data.inventory.tamed_creatures).is_empty()
	assert_int(data.inventory.seized_creatures.size()).is_equal(1)


func test_calendar_period_without_a_lesson_adds_no_warning() -> void:
	Calendar.advance_period(data)
	assert_array(order).is_equal(["period:1:%d" % P.TARDE])
	assert_int(data.calendar.warnings).is_equal(0)


func test_calendar_missed_mandatory_lesson_stretches_without_warnings_signal() -> void:
	data.calendar.day = 8
	data.calendar.schedule_week = 2
	data.calendar.detention_until = 10
	data.calendar.warnings = 10
	_pending_lesson(8, P.MANHA, true)
	Dice.world.seed = 10
	Calendar.advance_period(data)
	assert_int(data.calendar.detention_until).is_equal(11)
	assert_int(data.calendar.warnings).is_equal(10)
	assert_array(order).is_equal(["missed:historia", "period:8:%d" % P.TARDE])


func test_calendar_missing_on_sunday_stretches_into_monday() -> void:
	## A semana 1 acaba no domingo (dia 7); a punição vai até ele.
	data.calendar.day = 7
	data.calendar.schedule_week = 1
	data.calendar.detention_until = 7
	data.calendar.warnings = 10
	_pending_lesson(7, P.MANHA, true)
	Dice.world.seed = 11
	Calendar.advance_period(data)
	assert_int(data.calendar.detention_until).is_equal(8)
	Calendar.advance_period(data)
	Calendar.advance_period(data)
	assert_int(data.calendar.day).is_equal(8)
	assert_int(data.calendar.schedule_week).is_equal(2)
	assert_array(_mandatory_days()).is_equal([8])
	assert_int(LessonService.current_lesson(data.calendar).day).is_equal(8)
	assert_bool(LessonService.current_lesson(data.calendar).mandatory).is_true()


func test_calendar_sleeping_through_several_nights_stretches_one_day_per_missed_lesson() -> void:
	data.calendar.day = 8
	data.calendar.schedule_week = 2
	data.calendar.detention_until = 10
	data.calendar.warnings = 10
	Dice.world.seed = 12
	for day in [8, 9, 10]:
		_pending_lesson(day, P.MANHA, true)
	Calendar.advance_to_next_day(data)
	Calendar.advance_to_next_day(data)
	Calendar.advance_to_next_day(data)
	assert_int(data.calendar.day).is_equal(11)
	assert_int(data.calendar.detention_until).is_equal(13)
	assert_int(data.calendar.warnings).is_equal(10)
	assert_bool(WarningService.must_choose_creature(data.calendar)).is_false()
	assert_array(_mandatory_days()).is_equal([8, 9, 10, 11, 12, 13])


func test_calendar_advance_to_next_day_swallowing_two_lessons_starts_the_detention_once() -> void:
	data.calendar.day = 2
	data.calendar.schedule_week = 1
	data.calendar.warnings = 8
	_pending_lesson(2, P.MANHA)
	_pending_lesson(2, P.TARDE)
	Dice.world.seed = 13
	Calendar.advance_to_next_day(data)
	assert_int(data.calendar.warnings).is_equal(10)
	assert_int(data.calendar.detention_until).is_equal(12)
	assert_array(order).is_equal([
		"missed:historia", "warnings:9", "period:2:%d" % P.TARDE,
		"missed:historia", "warnings:10", "detention:12", "period:2:%d" % P.NOITE,
		"day:3", "period:3:%d" % P.MANHA,
	])


func test_calendar_new_week_in_detention_has_the_mandatory_grade_before_week_started() -> void:
	data.calendar.day = 7
	data.calendar.period = P.NOITE
	data.calendar.schedule_week = 1
	data.calendar.detention_until = 10
	data.calendar.warnings = 10
	var lessons_at_signal := [-1]
	var handler := func(_week: int) -> void:
		lessons_at_signal[0] = data.calendar.lessons.size()
	GameEvents.week_started.connect(handler)
	Dice.world.seed = 14
	Calendar.advance_period(data)
	GameEvents.week_started.disconnect(handler)
	assert_array(_mandatory_days()).is_equal([8, 9, 10])
	assert_int(lessons_at_signal[0]).is_equal(3)
	assert_object(data.calendar.week_event).is_null()


func test_calendar_school_year_turn_zeroes_the_counter_and_signals_it() -> void:
	data.calendar.day = 336
	data.calendar.period = P.NOITE
	data.calendar.warnings = 4
	data.calendar.warnings_seen = 4
	Calendar.advance_period(data)
	assert_int(data.calendar.day).is_equal(337)
	assert_int(data.calendar.warnings).is_equal(0)
	assert_bool(order.has("warnings:0")).is_true()
	assert_int(order.find("warnings:0")).is_less(order.find("day:337"))
