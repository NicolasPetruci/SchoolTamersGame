extends GdUnitTestSuite
## StoryDirector (Story 4.4, T2 e revisão): o beat devido no period_changed vai
## para a fila de pendentes (na escola ou fora dela); só `mark_seen` o passa para
## fired_beats; `next_pending` entrega o primeiro da fila; `resolve_beat` reagenda o
## beat perdido. Os beats são montados em código (`beats_override`) para o teste
## não depender do conteúdo real.

const P := CalendarState.Period

var _previous_player: PlayerData
var _previous_at_school := false
var _data: PlayerData
var _triggered: Array[StringName] = []
var _pending: Array[StringName] = []


func before_test() -> void:
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_data = PlayerData.new()
	GameState.player = _data
	GameState.set_at_school(true)
	_triggered = []
	_pending = []
	GameEvents.beat_triggered.connect(_on_beat_triggered)
	GameEvents.beat_pending.connect(_on_beat_pending)


func after_test() -> void:
	GameEvents.beat_triggered.disconnect(_on_beat_triggered)
	GameEvents.beat_pending.disconnect(_on_beat_pending)
	StoryDirector.beats_override = null
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)


func _on_beat_triggered(beat_id: StringName) -> void:
	_triggered.append(beat_id)


func _on_beat_pending(beat_id: StringName) -> void:
	_pending.append(beat_id)


func _beat(id: StringName, day: int = 2, period: int = P.TARDE, requires: Array[StringName] = []) -> StoryBeatData:
	var beat := StoryBeatData.new()
	beat.id = id
	beat.day = day
	beat.period = period
	beat.requires_beats = requires
	return beat


func _use(beats: Array[StoryBeatData]) -> void:
	StoryDirector.beats_override = beats


## Avança até a tarde do dia 2 (manhã do dia 1 -> noite do dia 1 -> manhã do dia 2
## -> tarde do dia 2: 4 passos de período, contando o da noite do dia 1).
func _advance_to_day2_afternoon() -> void:
	for i in 4:
		Calendar.advance_period(_data)
	assert_int(_data.calendar.day).is_equal(2)
	assert_int(_data.calendar.period).is_equal(P.TARDE)


func test_due_beat_at_school_goes_pending_and_is_not_fired() -> void:
	_use([_beat(&"aviso")])
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).contains_exactly([&"aviso"])
	assert_array(_data.calendar.fired_beats).is_empty()
	assert_array(_pending).is_equal([&"aviso"])
	assert_array(_triggered).is_empty()


func test_due_beat_away_from_school_goes_pending_too() -> void:
	_use([_beat(&"aviso")])
	GameState.set_at_school(false)
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).contains_exactly([&"aviso"])
	assert_array(_data.calendar.fired_beats).is_empty()
	assert_array(_pending).is_equal([&"aviso"])
	assert_array(_triggered).is_empty()


func test_pending_beat_is_not_queued_again_later() -> void:
	_use([_beat(&"aviso")])
	_advance_to_day2_afternoon()
	for i in 6:
		Calendar.advance_period(_data)
	assert_array(_pending).is_equal([&"aviso"])
	assert_array(_data.calendar.pending_beats).contains_exactly([&"aviso"])


func test_does_not_queue_before_the_moment() -> void:
	_use([_beat(&"aviso")])
	Calendar.advance_period(_data)
	assert_array(_pending).is_empty()
	assert_array(_data.calendar.pending_beats).is_empty()


func test_two_due_beats_are_queued_in_id_order() -> void:
	_use([_beat(&"b_segundo"), _beat(&"a_primeiro")])
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).is_equal([&"a_primeiro", &"b_segundo"])
	assert_array(_pending).is_equal([&"a_primeiro", &"b_segundo"])


func test_same_period_dependency_is_queued_after_its_requirement() -> void:
	_use([_beat(&"a_segundo", 2, P.TARDE, [&"b_primeiro"]), _beat(&"b_primeiro")])
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).is_equal([&"b_primeiro", &"a_segundo"])


func test_dependent_in_a_later_period_is_queued_while_the_requirement_is_pending() -> void:
	_use([_beat(&"primeiro"), _beat(&"segundo", 2, P.NOITE, [&"primeiro"])])
	_advance_to_day2_afternoon()
	Calendar.advance_period(_data)
	assert_array(_data.calendar.pending_beats).is_equal([&"primeiro", &"segundo"])


func test_missing_required_beat_is_not_queued() -> void:
	_use([_beat(&"segundo", 2, P.TARDE, [&"primeiro"])])
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).is_empty()
	assert_array(_pending).is_empty()


func test_next_pending_returns_the_first_with_data_without_removing_it() -> void:
	_use([_beat(&"b_segundo"), _beat(&"a_primeiro")])
	_advance_to_day2_afternoon()
	var beat := StoryDirector.next_pending(_data)
	assert_object(beat).is_not_null()
	assert_str(String(beat.id)).is_equal("a_primeiro")
	assert_array(_data.calendar.pending_beats).is_equal([&"a_primeiro", &"b_segundo"])


func test_next_pending_without_argument_uses_the_game_state_player() -> void:
	_use([_beat(&"aviso")])
	_advance_to_day2_afternoon()
	assert_str(String(StoryDirector.next_pending().id)).is_equal("aviso")


func test_next_pending_drops_ids_without_data_and_goes_on() -> void:
	_use([_beat(&"com_dado")])
	_data.calendar.pending_beats.append_array([&"sem_dado", &"com_dado"])
	var beat := StoryDirector.next_pending(_data)
	assert_str(String(beat.id)).is_equal("com_dado")
	assert_array(_data.calendar.pending_beats).is_equal([&"com_dado"])


func test_next_pending_is_null_when_the_queue_is_empty_or_has_no_data() -> void:
	_use([_beat(&"aviso")])
	assert_object(StoryDirector.next_pending(_data)).is_null()
	_data.calendar.pending_beats.append(&"sem_dado")
	assert_object(StoryDirector.next_pending(_data)).is_null()
	assert_array(_data.calendar.pending_beats).is_empty()


func test_mark_seen_moves_pending_to_fired_and_emits_once() -> void:
	_use([_beat(&"aviso")])
	_advance_to_day2_afternoon()
	StoryDirector.mark_seen(_data, &"aviso")
	assert_array(_data.calendar.pending_beats).is_empty()
	assert_array(_data.calendar.fired_beats).contains_exactly([&"aviso"])
	assert_array(_triggered).is_equal([&"aviso"])
	StoryDirector.mark_seen(_data, &"aviso")
	assert_array(_triggered).is_equal([&"aviso"])
	for i in 6:
		Calendar.advance_period(_data)
	assert_array(_pending).is_equal([&"aviso"])


func test_mark_seen_ignores_an_id_that_is_not_pending() -> void:
	_use([_beat(&"aviso")])
	StoryDirector.mark_seen(_data, &"aviso")
	assert_array(_data.calendar.fired_beats).is_empty()
	assert_array(_triggered).is_empty()


func test_come_back_crossing_the_beat_period_leaves_it_pending() -> void:
	_use([_beat(&"aviso")])
	_data.calendar.day = 2
	_data.calendar.period = P.MANHA
	GameState.set_at_school(false)
	Exploration.come_back(_data)
	assert_array(_data.calendar.pending_beats).contains_exactly([&"aviso"])
	assert_array(_data.calendar.fired_beats).is_empty()
	assert_array(_triggered).is_empty()


func test_period_signal_from_another_player_data_is_ignored() -> void:
	_use([_beat(&"aviso")])
	var other := PlayerData.new()
	for i in 4:
		Calendar.advance_period(other)
	assert_int(other.calendar.day).is_equal(2)
	assert_int(other.calendar.period).is_equal(P.TARDE)
	## O GameState.player continua no dia 1, manhã: o sinal não é dele.
	assert_array(_data.calendar.pending_beats).is_empty()
	assert_array(_pending).is_empty()


func test_empty_override_means_no_beats_even_with_the_demo_in_the_content_db() -> void:
	assert_bool(ContentDB.has_story_beat(&"demo_primeiro_aviso")).is_true()
	var none: Array[StoryBeatData] = []
	StoryDirector.beats_override = none
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).is_empty()


func test_null_override_uses_the_content_db() -> void:
	StoryDirector.beats_override = null
	_advance_to_day2_afternoon()
	assert_array(_data.calendar.pending_beats).contains_exactly([&"demo_primeiro_aviso"])


func test_resolve_lost_with_retry_queues_again_the_day_after_the_beat() -> void:
	var beat := _beat(&"luta")
	beat.retry_next_day = true
	_use([beat])
	_advance_to_day2_afternoon()
	StoryDirector.mark_seen(_data, &"luta")
	StoryDirector.resolve_beat(_data, &"luta", false)
	assert_array(_data.calendar.fired_beats).is_empty()
	assert_int(int(_data.calendar.beat_retry_days[&"luta"])).is_equal(3)
	## Dia 2 noite, dia 3 manhã: ainda não; dia 3 tarde: volta.
	for i in 2:
		Calendar.advance_period(_data)
	assert_array(_pending).is_equal([&"luta"])
	Calendar.advance_period(_data)
	assert_int(_data.calendar.day).is_equal(3)
	assert_int(_data.calendar.period).is_equal(P.TARDE)
	assert_array(_pending).is_equal([&"luta", &"luta"])
	assert_array(_data.calendar.pending_beats).contains_exactly([&"luta"])


func test_resolve_after_the_faint_still_retries_the_day_after_the_beat() -> void:
	var beat := _beat(&"luta")
	beat.retry_next_day = true
	_use([beat])
	_advance_to_day2_afternoon()
	StoryDirector.mark_seen(_data, &"luta")
	## O desmaio já avançou o dia (dia 3 manhã) antes de a luta ser resolvida.
	Calendar.advance_to_next_day(_data)
	assert_int(_data.calendar.day).is_equal(3)
	StoryDirector.resolve_beat(_data, &"luta", false)
	assert_int(int(_data.calendar.beat_retry_days[&"luta"])).is_equal(3)


func test_resolve_of_a_beat_that_was_not_fired_does_not_reschedule() -> void:
	var beat := _beat(&"luta")
	beat.retry_next_day = true
	_use([beat])
	_advance_to_day2_afternoon()
	## Pendente: ainda não foi visto.
	StoryDirector.resolve_beat(_data, &"luta", false)
	assert_bool(_data.calendar.beat_retry_days.has(&"luta")).is_false()
	assert_array(_data.calendar.pending_beats).contains_exactly([&"luta"])


func test_resolve_lost_without_retry_changes_nothing() -> void:
	_use([_beat(&"aviso")])
	_advance_to_day2_afternoon()
	StoryDirector.mark_seen(_data, &"aviso")
	StoryDirector.resolve_beat(_data, &"aviso", false)
	assert_array(_data.calendar.fired_beats).contains_exactly([&"aviso"])
	assert_bool(_data.calendar.beat_retry_days.has(&"aviso")).is_false()


func test_resolve_won_changes_nothing_even_with_retry() -> void:
	var beat := _beat(&"luta")
	beat.retry_next_day = true
	_use([beat])
	_advance_to_day2_afternoon()
	StoryDirector.mark_seen(_data, &"luta")
	StoryDirector.resolve_beat(_data, &"luta", true)
	assert_array(_data.calendar.fired_beats).contains_exactly([&"luta"])
	assert_bool(_data.calendar.beat_retry_days.has(&"luta")).is_false()


func test_resolve_unknown_beat_changes_nothing() -> void:
	_use([_beat(&"aviso")])
	StoryDirector.resolve_beat(_data, &"nao_existe", false)
	assert_bool(_data.calendar.beat_retry_days.is_empty()).is_true()


func test_without_player_nothing_breaks() -> void:
	_use([_beat(&"aviso")])
	GameState.player = null
	GameEvents.period_changed.emit(2, P.TARDE)
	assert_object(StoryDirector.next_pending()).is_null()
	assert_array(_triggered).is_empty()
	assert_array(_pending).is_empty()


func test_blocked_slots_uses_the_override_beats() -> void:
	var beat := _beat(&"a", 3, P.MANHA)
	beat.blocks_period = true
	var open_beat := _beat(&"b", 4, P.MANHA)
	var beats: Array[StoryBeatData] = [beat, open_beat]
	_use(beats)
	var blocked := StoryDirector.blocked_slots(_data)
	assert_int(blocked.size()).is_equal(1)
	assert_bool(blocked.has(Vector2i(3, P.MANHA))).is_true()
	StoryRules.mark_fired(_data.calendar, &"a")
	assert_dict(StoryDirector.blocked_slots(_data)).is_empty()
	assert_dict(StoryDirector.blocked_slots(null)).is_empty()

