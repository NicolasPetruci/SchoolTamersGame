extends GdUnitTestSuite
## Calendar e as aulas (Story 4.5, T3): o período que passa marca a aula
## pendente como perdida (uma vez só, com lesson_missed antes de qualquer outro
## sinal) e a semana nova já chega com a grade pronta quando week_started sai.

const P := CalendarState.Period

var data: PlayerData
## Sequência de eventos na ordem em que chegaram.
var events: Array = []
var lessons_at_week_signal := -1
var week_at_week_signal := 0


func before_test() -> void:
	data = PlayerData.new()
	events = []
	lessons_at_week_signal = -1
	week_at_week_signal = 0
	GameEvents.day_advanced.connect(_on_day)
	GameEvents.week_started.connect(_on_week)
	GameEvents.period_changed.connect(_on_period)
	GameEvents.lesson_missed.connect(_on_missed)


func after_test() -> void:
	GameEvents.day_advanced.disconnect(_on_day)
	GameEvents.week_started.disconnect(_on_week)
	GameEvents.period_changed.disconnect(_on_period)
	GameEvents.lesson_missed.disconnect(_on_missed)


func _on_day(day: int) -> void:
	events.append("day:%d" % day)


func _on_week(week: int) -> void:
	events.append("week:%d" % week)
	lessons_at_week_signal = data.calendar.lessons.size()
	week_at_week_signal = data.calendar.schedule_week


func _on_period(day: int, period: int) -> void:
	events.append("period:%d:%d" % [day, period])


func _on_missed(lesson_id: StringName) -> void:
	events.append("missed:%s" % lesson_id)


func _lesson(day: int, period: int) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.period = period
	lesson.lesson_id = &"historia"
	data.calendar.lessons.append(lesson)
	return lesson


func test_pending_lesson_is_missed_once_before_the_period_signal() -> void:
	data.calendar.day = 2
	var lesson := _lesson(2, P.MANHA)
	Calendar.advance_period(data)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_array(events).is_equal(["missed:historia", "period:2:%d" % P.TARDE])
	events.clear()
	Calendar.advance_period(data)
	assert_array(events).is_equal(["period:2:%d" % P.NOITE])


func test_missed_comes_before_day_advanced() -> void:
	data.calendar.day = 2
	data.calendar.period = P.NOITE
	_lesson(2, P.NOITE)
	Calendar.advance_period(data)
	assert_array(events).is_equal(["missed:historia", "day:3", "period:3:%d" % P.MANHA])


func test_attended_lesson_is_not_missed() -> void:
	data.calendar.day = 2
	var lesson := _lesson(2, P.MANHA)
	lesson.status = ScheduledLesson.Status.ASSISTIDA
	Calendar.advance_period(data)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)
	assert_array(events).is_equal(["period:2:%d" % P.TARDE])


func test_lesson_of_another_period_is_left_alone() -> void:
	data.calendar.day = 2
	var lesson := _lesson(2, P.TARDE)
	Calendar.advance_period(data)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)


func test_new_week_has_its_schedule_before_week_started() -> void:
	data.calendar.day = 7
	data.calendar.period = P.NOITE
	data.calendar.schedule_week = 1
	Calendar.advance_period(data)
	assert_array(events).is_equal(["day:8", "week:2", "period:8:%d" % P.MANHA])
	assert_int(week_at_week_signal).is_equal(2)
	assert_int(lessons_at_week_signal).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
	for lesson in data.calendar.lessons:
		assert_int(lesson.day).is_between(8, 14)


func test_ordinary_step_does_not_generate_a_schedule() -> void:
	Calendar.advance_period(data)
	assert_int(data.calendar.schedule_week).is_equal(0)
	assert_array(data.calendar.lessons).is_empty()
