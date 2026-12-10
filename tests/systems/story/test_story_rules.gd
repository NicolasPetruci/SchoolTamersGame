extends GdUnitTestSuite
## StoryRules (Story 4.4, T1): correspondência do beat com (dia, período), disparo
## único, pendentes e reagendamento. Regras puras: o calendário é um CalendarState
## montado no teste, sem autoload.

var calendar: CalendarState


func before_test() -> void:
	calendar = CalendarState.new()


func _beat(id: StringName, day: int = 2, period: int = CalendarState.Period.TARDE, requires: Array[StringName] = []) -> StoryBeatData:
	var beat := StoryBeatData.new()
	beat.id = id
	beat.day = day
	beat.period = period
	beat.requires_beats = requires
	return beat


func test_due_only_on_exact_day_and_period() -> void:
	var beat := _beat(&"aviso")
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_true()
	assert_bool(StoryRules.is_due(beat, calendar, 1, CalendarState.Period.TARDE)).is_false()
	assert_bool(StoryRules.is_due(beat, calendar, 3, CalendarState.Period.TARDE)).is_false()


func test_wrong_period_does_not_match() -> void:
	var beat := _beat(&"aviso")
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.MANHA)).is_false()
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.NOITE)).is_false()


func test_fired_beat_is_not_due() -> void:
	var beat := _beat(&"aviso")
	StoryRules.mark_fired(calendar, &"aviso")
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_false()


func test_pending_beat_is_not_due_again() -> void:
	var beat := _beat(&"aviso")
	StoryRules.mark_pending(calendar, &"aviso")
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_false()


func test_missing_requirement_blocks_the_beat() -> void:
	var beat := _beat(&"segundo", 2, CalendarState.Period.TARDE, [&"primeiro"])
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_false()
	StoryRules.mark_fired(calendar, &"primeiro")
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_true()


func test_pending_requirement_counts_as_met() -> void:
	## Requisito pendente (na fila de beats a ver) libera o dependente: o dependente
	## fica na fila logo depois dele.
	var beat := _beat(&"segundo", 2, CalendarState.Period.TARDE, [&"primeiro"])
	StoryRules.mark_pending(calendar, &"primeiro")
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_true()


func test_requirement_that_never_happened_keeps_the_beat_out_for_good() -> void:
	## O requisito não está em fired nem em pending: o dependente não é devido agora
	## e, passado o dia, nunca mais.
	var beat := _beat(&"segundo", 2, CalendarState.Period.TARDE, [&"primeiro"])
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_false()
	assert_bool(StoryRules.is_due(beat, calendar, 3, CalendarState.Period.TARDE)).is_false()


func test_rescheduled_beat_is_due_on_the_next_day_only() -> void:
	var beat := _beat(&"aviso")
	StoryRules.mark_fired(calendar, &"aviso")
	StoryRules.reschedule(calendar, beat, 3)
	assert_int(StoryRules.day_of(beat, calendar)).is_equal(3)
	assert_bool(StoryRules.is_due(beat, calendar, 2, CalendarState.Period.TARDE)).is_false()
	assert_bool(StoryRules.is_due(beat, calendar, 3, CalendarState.Period.TARDE)).is_true()


func test_reschedule_removes_the_beat_from_fired() -> void:
	var beat := _beat(&"aviso")
	StoryRules.mark_fired(calendar, &"aviso")
	StoryRules.reschedule(calendar, beat, 3)
	assert_array(calendar.fired_beats).is_empty()


func test_reschedule_removes_the_beat_from_pending_too() -> void:
	var beat := _beat(&"aviso")
	StoryRules.mark_pending(calendar, &"aviso")
	StoryRules.reschedule(calendar, beat, 3)
	assert_array(calendar.pending_beats).is_empty()
	assert_int(StoryRules.day_of(beat, calendar)).is_equal(3)


func test_day_of_is_the_beat_day_without_reschedule() -> void:
	assert_int(StoryRules.day_of(_beat(&"aviso", 4), calendar)).is_equal(4)


func test_due_beats_are_sorted_by_id() -> void:
	var beats: Array[StoryBeatData] = [_beat(&"zeta"), _beat(&"alfa"), _beat(&"meio")]
	var due := StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.TARDE)
	var ids: Array[StringName] = []
	for beat in due:
		ids.append(beat.id)
	assert_array(ids).is_equal([&"alfa", &"meio", &"zeta"])


func test_due_beats_skip_the_ones_not_due() -> void:
	var beats: Array[StoryBeatData] = [_beat(&"ok"), _beat(&"outro_dia", 5)]
	StoryRules.mark_fired(calendar, &"ja_foi")
	var due := StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.TARDE)
	assert_int(due.size()).is_equal(1)
	assert_str(String(due[0].id)).is_equal("ok")


func test_mark_fired_leaves_pending_and_does_not_duplicate() -> void:
	StoryRules.mark_pending(calendar, &"aviso")
	StoryRules.mark_fired(calendar, &"aviso")
	StoryRules.mark_fired(calendar, &"aviso")
	assert_array(calendar.pending_beats).is_empty()
	assert_array(calendar.fired_beats).is_equal([&"aviso"])


func test_mark_pending_does_not_duplicate() -> void:
	StoryRules.mark_pending(calendar, &"aviso")
	StoryRules.mark_pending(calendar, &"aviso")
	assert_array(calendar.pending_beats).is_equal([&"aviso"])


func _ids(beats: Array[StoryBeatData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for beat in beats:
		ids.append(beat.id)
	return ids


func test_same_period_dependency_comes_after_its_requirement_even_with_a_smaller_id() -> void:
	## "a_segundo" vem antes de "b_primeiro" na ordem alfabética, mas pede o outro.
	var beats: Array[StoryBeatData] = [
		_beat(&"a_segundo", 2, CalendarState.Period.TARDE, [&"b_primeiro"]),
		_beat(&"b_primeiro"),
	]
	var due := StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.TARDE)
	assert_array(_ids(due)).is_equal([&"b_primeiro", &"a_segundo"])


func test_same_period_chain_of_three_is_ordered_by_dependency() -> void:
	var beats: Array[StoryBeatData] = [
		_beat(&"a_terceiro", 2, CalendarState.Period.TARDE, [&"b_segundo"]),
		_beat(&"b_segundo", 2, CalendarState.Period.TARDE, [&"c_primeiro"]),
		_beat(&"c_primeiro"),
	]
	var due := StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.TARDE)
	assert_array(_ids(due)).is_equal([&"c_primeiro", &"b_segundo", &"a_terceiro"])


func test_same_period_dependency_on_a_missing_requirement_is_left_out() -> void:
	var beats: Array[StoryBeatData] = [
		_beat(&"segundo", 2, CalendarState.Period.TARDE, [&"nunca_aconteceu"]),
		_beat(&"solto"),
	]
	var due := StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.TARDE)
	assert_array(_ids(due)).is_equal([&"solto"])


func test_same_period_cycle_does_not_loop_and_is_left_out() -> void:
	var beats: Array[StoryBeatData] = [
		_beat(&"a", 2, CalendarState.Period.TARDE, [&"b"]),
		_beat(&"b", 2, CalendarState.Period.TARDE, [&"a"]),
	]
	assert_array(StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.TARDE)).is_empty()


func test_pending_requirement_and_dependent_in_the_next_period_is_due() -> void:
	var beats: Array[StoryBeatData] = [
		_beat(&"primeiro", 2, CalendarState.Period.TARDE),
		_beat(&"segundo", 2, CalendarState.Period.NOITE, [&"primeiro"]),
	]
	StoryRules.mark_pending(calendar, &"primeiro")
	var due := StoryRules.due_beats(beats, calendar, 2, CalendarState.Period.NOITE)
	assert_array(_ids(due)).is_equal([&"segundo"])


func _blocking(id: StringName, day: int, period: int, blocks: bool = true) -> StoryBeatData:
	var beat := _beat(id, day, period)
	beat.blocks_period = blocks
	return beat


func test_blocked_slots_has_the_blocking_beats_only() -> void:
	var beats: Array[StoryBeatData] = [
		_blocking(&"a", 3, CalendarState.Period.TARDE),
		_blocking(&"b", 4, CalendarState.Period.MANHA, false),
	]
	var blocked := StoryRules.blocked_slots(beats, calendar)
	assert_int(blocked.size()).is_equal(1)
	assert_bool(blocked.has(Vector2i(3, CalendarState.Period.TARDE))).is_true()


func test_blocked_slots_follows_the_rescheduled_day() -> void:
	var beat := _blocking(&"a", 3, CalendarState.Period.TARDE)
	var beats: Array[StoryBeatData] = [beat]
	StoryRules.reschedule(calendar, beat, 5)
	var blocked := StoryRules.blocked_slots(beats, calendar)
	assert_bool(blocked.has(Vector2i(5, CalendarState.Period.TARDE))).is_true()
	assert_bool(blocked.has(Vector2i(3, CalendarState.Period.TARDE))).is_false()


func test_blocked_slots_skips_beats_already_seen() -> void:
	var beats: Array[StoryBeatData] = [_blocking(&"a", 3, CalendarState.Period.TARDE)]
	StoryRules.mark_fired(calendar, &"a")
	assert_dict(StoryRules.blocked_slots(beats, calendar)).is_empty()

