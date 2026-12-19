extends GdUnitTestSuite
## WarningService (Story 4.6, T1): advertências por falta e por cota, a punição da
## décima, o confisco, a falta na punição, a escolha da criatura e o ano letivo.
## Usa um PlayerData próprio e as disciplinas reais do ContentDB.

const P := CalendarState.Period

var data: PlayerData
var counts: Array[int] = []
var started: Array[int] = []
var ended := 0


func before_test() -> void:
	data = PlayerData.new()
	counts = []
	started = []
	ended = 0
	GameEvents.warnings_changed.connect(_on_warnings_changed)
	GameEvents.detention_started.connect(_on_detention_started)
	GameEvents.detention_ended.connect(_on_detention_ended)


func after_test() -> void:
	StoryDirector.beats_override = null
	GameEvents.warnings_changed.disconnect(_on_warnings_changed)
	GameEvents.detention_started.disconnect(_on_detention_started)
	GameEvents.detention_ended.disconnect(_on_detention_ended)


func _on_warnings_changed(count: int) -> void:
	counts.append(count)


func _on_detention_started(until_day: int) -> void:
	started.append(until_day)


func _on_detention_ended() -> void:
	ended += 1


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _lesson(day: int, period: int = P.MANHA, mandatory: bool = false) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.period = period
	lesson.lesson_id = &"historia"
	lesson.mandatory = mandatory
	data.calendar.lessons.append(lesson)
	return lesson


func _creature(creature_name: String) -> CreatureData:
	var creature := CreatureData.new()
	creature.creature_name = creature_name
	creature.vida = Stat.new(10)
	return creature


func _names(list: Array[CreatureData]) -> Array:
	var out := []
	for creature in list:
		out.append(creature.creature_name)
	return out


## Time A e B, estábulo X e Y, no dia 3 (semana 1) com a grade da semana já gerada.
func _prepare_nine_warnings() -> void:
	data.calendar.day = 3
	data.calendar.schedule_week = 1
	data.calendar.warnings = 9
	data.inventory.tamed_creatures.append(_creature("A"))
	data.inventory.tamed_creatures.append(_creature("B"))
	data.inventory.stable_creatures.append(_creature("X"))
	data.inventory.stable_creatures.append(_creature("Y"))


## Leva o save até a décima advertência, no dia 3, e devolve o que mudou.
func _start_detention(seed_value: int = 1) -> Dictionary:
	_prepare_nine_warnings()
	return WarningService.on_lesson_missed(data, _lesson(3), _rng(seed_value))


# --- Advertência por falta e por cota ---

func test_missed_lesson_adds_one_warning() -> void:
	var changes := WarningService.on_lesson_missed(data, _lesson(2), _rng(1))
	assert_int(data.calendar.warnings).is_equal(1)
	assert_bool(changes["warnings_changed"]).is_true()
	assert_bool(changes["detention_started"]).is_false()
	assert_int(data.calendar.detention_until).is_equal(0)
	WarningService.on_lesson_missed(data, _lesson(3), _rng(1))
	assert_int(data.calendar.warnings).is_equal(2)


func test_quota_warning_adds_two() -> void:
	var changes := WarningService.add_quota_warning(data, _rng(1))
	assert_int(data.calendar.warnings).is_equal(2)
	assert_bool(changes["warnings_changed"]).is_true()
	assert_bool(changes["detention_started"]).is_false()


func test_rules_do_not_emit_and_announce_emits_the_ready_state() -> void:
	var changes := WarningService.add_quota_warning(data, _rng(1))
	assert_array(counts).is_empty()
	WarningService.announce(data, changes)
	assert_array(counts).is_equal([2])
	assert_array(started).is_empty()
	WarningService.announce(data, {"warnings_changed": false, "detention_started": false})
	assert_array(counts).is_equal([2])


func test_announce_of_the_tenth_sends_the_count_then_the_detention() -> void:
	var changes := _start_detention()
	WarningService.announce(data, changes)
	assert_array(counts).is_equal([10])
	assert_array(started).is_equal([13])


func test_nine_plus_a_quota_starts_one_detention_only() -> void:
	_prepare_nine_warnings()
	var changes := WarningService.add_quota_warning(data, _rng(1))
	assert_int(data.calendar.warnings).is_equal(10)
	assert_bool(changes["warnings_changed"]).is_true()
	assert_bool(changes["detention_started"]).is_true()
	assert_int(data.calendar.detention_until).is_equal(13)
	## Mais faltas e cotas durante a punição não somam nem começam outra.
	var again := WarningService.on_lesson_missed(data, _lesson(4), _rng(1))
	assert_bool(again["warnings_changed"]).is_false()
	assert_bool(again["detention_started"]).is_false()
	again = WarningService.add_quota_warning(data, _rng(1))
	assert_bool(again["detention_started"]).is_false()
	assert_int(data.calendar.warnings).is_equal(10)
	assert_int(data.calendar.detention_until).is_equal(13)


func test_warning_after_the_detention_ended_but_before_the_choice_does_not_count() -> void:
	_start_detention()
	data.calendar.day = 14
	assert_bool(WarningService.add_quota_warning(data)["warnings_changed"]).is_false()
	assert_int(data.calendar.warnings).is_equal(10)


func test_tenth_warning_is_locked_at_the_limit() -> void:
	data.calendar.warnings = 9
	data.calendar.day = 2
	WarningService.add_quota_warning(data, _rng(1))
	assert_int(data.calendar.warnings).is_equal(BalanceConfig.current().warnings_limit)


# --- A décima: punição e confisco ---

func test_tenth_warning_sets_the_detention_window() -> void:
	_start_detention()
	assert_int(data.calendar.warnings).is_equal(10)
	assert_int(data.calendar.detention_until).is_equal(3 + BalanceConfig.current().detention_days)
	assert_bool(data.calendar.detention_announced).is_false()
	assert_bool(WarningService.is_detained(data.calendar)).is_true()


func test_tenth_warning_seizes_team_then_stable_after_the_old_ones() -> void:
	_prepare_nine_warnings()
	var old := _creature("OLD")
	data.inventory.seized_creatures.append(old)
	var team := data.inventory.tamed_creatures
	var stable := data.inventory.stable_creatures
	WarningService.on_lesson_missed(data, _lesson(3), _rng(1))
	assert_array(_names(data.inventory.seized_creatures)).is_equal(["OLD", "A", "B", "X", "Y"])
	assert_array(data.inventory.tamed_creatures).is_empty()
	assert_array(data.inventory.stable_creatures).is_empty()
	assert_bool(data.inventory.tamed_creatures == team).is_true()
	assert_bool(data.inventory.stable_creatures == stable).is_true()


func test_seizure_skips_duplicates_and_nulls() -> void:
	_prepare_nine_warnings()
	var shared := data.inventory.tamed_creatures[0]
	data.inventory.seized_creatures.append(shared)
	data.inventory.stable_creatures.append(shared)
	data.inventory.stable_creatures.append(null)
	WarningService.on_lesson_missed(data, _lesson(3), _rng(1))
	assert_array(_names(data.inventory.seized_creatures)).is_equal(["A", "B", "X", "Y"])
	for creature in data.inventory.seized_creatures:
		assert_object(creature).is_not_null()


func test_tenth_warning_swaps_pending_lessons_for_mandatory_ones() -> void:
	_prepare_nine_warnings()
	var attended := _lesson(2)
	attended.status = ScheduledLesson.Status.ASSISTIDA
	var pending_later := _lesson(5)
	var missing := _lesson(3)
	missing.status = ScheduledLesson.Status.PERDIDA
	var event := ScheduledEvent.new()
	event.day = 4
	data.calendar.week_event = event
	WarningService.on_lesson_missed(data, missing, _rng(1))
	assert_bool(data.calendar.lessons.has(pending_later)).is_false()
	assert_bool(data.calendar.lessons.has(attended)).is_true()
	assert_bool(data.calendar.lessons.has(missing)).is_true()
	assert_object(data.calendar.week_event).is_null()
	## Dias 4 a 7 (fim da semana) ficam com 1 obrigatória cada.
	var mandatory_days: Array[int] = []
	for lesson in data.calendar.lessons:
		if lesson.mandatory:
			mandatory_days.append(lesson.day)
			assert_int(lesson.period).is_equal(P.MANHA)
			assert_str(lesson.skill_id).is_equal(&"")
			assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)
	assert_array(mandatory_days).is_equal([4, 5, 6, 7])


func test_answered_week_event_is_kept() -> void:
	_prepare_nine_warnings()
	var event := ScheduledEvent.new()
	event.done = true
	data.calendar.week_event = event
	WarningService.on_lesson_missed(data, _lesson(3), _rng(1))
	assert_object(data.calendar.week_event).is_same(event)


func test_mandatory_lessons_stop_at_the_week_end_when_the_detention_goes_beyond() -> void:
	data.calendar.day = 2
	data.calendar.schedule_week = 1
	data.calendar.warnings = 9
	data.inventory.tamed_creatures.append(_creature("A"))
	WarningService.on_lesson_missed(data, _lesson(2), _rng(2))
	var days: Array[int] = []
	for lesson in data.calendar.lessons:
		if lesson.mandatory:
			days.append(lesson.day)
	assert_array(days).is_equal([3, 4, 5, 6, 7])


func test_tenth_on_the_last_day_of_the_week_leaves_the_mandatory_for_the_next_week() -> void:
	data.calendar.day = 7
	data.calendar.schedule_week = 1
	data.calendar.warnings = 9
	WarningService.on_lesson_missed(data, _lesson(7), _rng(1))
	for lesson in data.calendar.lessons:
		assert_bool(lesson.mandatory).is_false()
	assert_int(data.calendar.detention_until).is_equal(17)


func test_tenth_blocked_morning_uses_the_afternoon() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"bloqueio"
	beat.day = 4
	beat.period = P.MANHA
	beat.blocks_period = true
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	_start_detention()
	var lesson := LessonService.lesson_at(data.calendar, 4, P.TARDE)
	assert_object(lesson).is_not_null()
	assert_bool(lesson.mandatory).is_true()
	assert_object(LessonService.lesson_at(data.calendar, 4, P.MANHA)).is_null()


func test_tenth_without_inventory_does_not_break() -> void:
	data.inventory = null
	data.calendar.warnings = 9
	data.calendar.day = 2
	var changes := WarningService.add_quota_warning(data, _rng(1))
	assert_bool(changes["detention_started"]).is_true()
	assert_int(data.calendar.detention_until).is_equal(12)


# --- Falta na punição ---

func test_missing_a_mandatory_lesson_stretches_the_detention_without_a_warning() -> void:
	_start_detention()
	var mandatory := LessonService.lesson_at(data.calendar, 4, P.MANHA)
	mandatory.status = ScheduledLesson.Status.PERDIDA
	var changes := WarningService.on_lesson_missed(data, mandatory, _rng(1))
	assert_int(data.calendar.detention_until).is_equal(14)
	assert_int(data.calendar.warnings).is_equal(10)
	assert_bool(changes["warnings_changed"]).is_false()
	assert_bool(changes["detention_started"]).is_false()
	assert_bool(changes["detention_extended"]).is_true()


func test_stretch_adds_the_lesson_of_the_new_last_day_when_it_is_in_the_grade_week() -> void:
	data.calendar.day = 2
	data.calendar.schedule_week = 1
	data.calendar.detention_until = 5
	var mandatory := _lesson(2, P.MANHA, true)
	mandatory.status = ScheduledLesson.Status.PERDIDA
	WarningService.on_lesson_missed(data, mandatory, _rng(1))
	assert_int(data.calendar.detention_until).is_equal(6)
	var added := LessonService.lesson_at(data.calendar, 6, P.MANHA)
	assert_object(added).is_not_null()
	assert_bool(added.mandatory).is_true()


func test_stretch_to_the_next_week_waits_for_the_week_to_turn() -> void:
	data.calendar.day = 7
	data.calendar.schedule_week = 1
	data.calendar.detention_until = 7
	var mandatory := _lesson(7, P.MANHA, true)
	mandatory.status = ScheduledLesson.Status.PERDIDA
	WarningService.on_lesson_missed(data, mandatory, _rng(1))
	assert_int(data.calendar.detention_until).is_equal(8)
	assert_int(data.calendar.lessons.size()).is_equal(1)


func test_stretch_adds_no_second_lesson_on_a_day() -> void:
	data.calendar.day = 2
	data.calendar.schedule_week = 1
	data.calendar.detention_until = 5
	_lesson(6, P.MANHA, true)
	var mandatory := _lesson(2, P.MANHA, true)
	mandatory.status = ScheduledLesson.Status.PERDIDA
	WarningService.on_lesson_missed(data, mandatory, _rng(1))
	var days: Array[int] = []
	for lesson in data.calendar.lessons:
		days.append(lesson.day)
	assert_array(days).is_equal([6, 2])


func test_stretch_inserts_the_new_lesson_in_order() -> void:
	data.calendar.day = 2
	data.calendar.schedule_week = 1
	data.calendar.detention_until = 5
	var mandatory := _lesson(2, P.MANHA, true)
	mandatory.status = ScheduledLesson.Status.PERDIDA
	_lesson(3, P.MANHA, true)
	_lesson(4, P.MANHA, true)
	_lesson(5, P.MANHA, true)
	WarningService.on_lesson_missed(data, mandatory, _rng(1))
	var days: Array[int] = []
	for lesson in data.calendar.lessons:
		days.append(lesson.day)
	assert_array(days).is_equal([2, 3, 4, 5, 6])


func test_a_missed_mandatory_lesson_without_detention_does_nothing() -> void:
	var changes := WarningService.on_lesson_missed(data, _lesson(2, P.MANHA, true), _rng(1))
	assert_int(data.calendar.detention_until).is_equal(0)
	assert_int(data.calendar.warnings).is_equal(0)
	assert_bool(changes["detention_extended"]).is_false()


# --- Consultas ---

func test_detention_queries_at_the_edges() -> void:
	var calendar := data.calendar
	assert_bool(WarningService.is_punished(calendar)).is_false()
	calendar.detention_until = 12
	calendar.day = 12
	assert_bool(WarningService.is_detained(calendar)).is_true()
	assert_bool(WarningService.must_choose_creature(calendar)).is_false()
	assert_bool(WarningService.is_punished(calendar)).is_true()
	calendar.day = 13
	assert_bool(WarningService.is_detained(calendar)).is_false()
	assert_bool(WarningService.must_choose_creature(calendar)).is_true()
	assert_bool(WarningService.is_punished(calendar)).is_true()
	calendar.detention_until = 0
	assert_bool(WarningService.is_detained(calendar)).is_false()
	assert_bool(WarningService.must_choose_creature(calendar)).is_false()


func test_null_is_safe() -> void:
	assert_bool(WarningService.is_detained(null)).is_false()
	assert_bool(WarningService.must_choose_creature(null)).is_false()
	assert_bool(WarningService.is_punished(null)).is_false()
	assert_bool(WarningService.on_lesson_missed(null, _lesson(2))["warnings_changed"]).is_false()
	assert_bool(WarningService.on_lesson_missed(data, null)["warnings_changed"]).is_false()
	assert_bool(WarningService.add_quota_warning(null)["warnings_changed"]).is_false()
	assert_bool(WarningService.choose_creature(null, _creature("A"))).is_false()
	assert_bool(WarningService.choose_creature(data, null)).is_false()
	assert_bool(WarningService.finish_without_choice(null)).is_false()
	assert_bool(WarningService.reset_school_year(null, 1)).is_false()
	WarningService.announce(null, {"warnings_changed": true})
	assert_array(counts).is_empty()
	data.calendar = null
	assert_bool(WarningService.add_quota_warning(data)["warnings_changed"]).is_false()


# --- Escolha da criatura ---

func test_choose_creature_heals_returns_it_to_the_team_and_clears_the_punishment() -> void:
	_start_detention()
	data.calendar.day = 14
	data.calendar.warnings_seen = 10
	var chosen := data.inventory.seized_creatures[2]
	chosen.vida.current_value = 1
	assert_bool(WarningService.choose_creature(data, chosen)).is_true()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["X"])
	assert_int(chosen.vida.current_value).is_equal(10)
	assert_array(_names(data.inventory.seized_creatures)).is_equal(["A", "B", "Y"])
	assert_array(data.inventory.stable_creatures).is_empty()
	assert_int(data.calendar.warnings).is_equal(0)
	assert_int(data.calendar.warnings_seen).is_equal(0)
	assert_int(data.calendar.detention_until).is_equal(0)
	assert_bool(data.calendar.detention_announced).is_false()
	assert_int(ended).is_equal(1)
	assert_bool(WarningService.is_punished(data.calendar)).is_false()


func test_choose_creature_refusals() -> void:
	_start_detention()
	var seized := data.inventory.seized_creatures[0]
	## Ainda em punição: a escolha não está pendente.
	data.calendar.day = 13
	assert_bool(WarningService.choose_creature(data, seized)).is_false()
	data.calendar.day = 14
	## Criatura que não está confiscada.
	assert_bool(WarningService.choose_creature(data, _creature("Z"))).is_false()
	assert_int(data.calendar.detention_until).is_equal(13)
	assert_int(ended).is_equal(0)
	assert_array(data.inventory.tamed_creatures).is_empty()
	assert_bool(WarningService.choose_creature(data, seized)).is_true()
	## Uma segunda chamada, sem punição, não age.
	assert_bool(WarningService.choose_creature(data, data.inventory.seized_creatures[0])).is_false()
	assert_int(ended).is_equal(1)


func test_finish_without_choice_only_when_the_choice_is_pending_and_empty() -> void:
	data.calendar.detention_until = 12
	data.calendar.warnings = 10
	data.calendar.day = 12
	assert_bool(WarningService.finish_without_choice(data)).is_false()
	data.calendar.day = 13
	data.inventory.seized_creatures.append(_creature("A"))
	assert_bool(WarningService.finish_without_choice(data)).is_false()
	data.inventory.seized_creatures.clear()
	assert_bool(WarningService.finish_without_choice(data)).is_true()
	assert_int(data.calendar.warnings).is_equal(0)
	assert_int(data.calendar.detention_until).is_equal(0)
	assert_int(ended).is_equal(1)
	assert_bool(WarningService.finish_without_choice(data)).is_false()


# --- Ano letivo ---

func test_school_year_reset_zeroes_the_counter_once_the_year_changes() -> void:
	data.calendar.warnings = 6
	data.calendar.warnings_seen = 4
	data.calendar.day = 336
	assert_bool(WarningService.reset_school_year(data.calendar, 335)).is_false()
	assert_int(data.calendar.warnings).is_equal(6)
	data.calendar.day = 337
	assert_bool(WarningService.reset_school_year(data.calendar, 336)).is_true()
	assert_int(data.calendar.warnings).is_equal(0)
	assert_int(data.calendar.warnings_seen).is_equal(0)
	## Sem advertências não há o que avisar.
	data.calendar.day = 673
	assert_bool(WarningService.reset_school_year(data.calendar, 672)).is_false()


func test_school_year_reset_waits_while_punished() -> void:
	data.calendar.warnings = 10
	data.calendar.detention_until = 340
	data.calendar.day = 337
	assert_bool(WarningService.reset_school_year(data.calendar, 336)).is_false()
	assert_int(data.calendar.warnings).is_equal(10)
