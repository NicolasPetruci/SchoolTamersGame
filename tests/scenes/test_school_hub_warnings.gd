extends GdUnitTestSuite
## Advertências, fila de avisos e aviso antes de faltar no hub (Story 4.6, T6):
## os 3 caminhos (descansar, dormir, cais), ordem da fila (punição -> advertências ->
## escolha -> pontos -> beat -> evento), cancelar marcando como visto, banner de
## semana segurando avisos, bloqueio com escolha pendente e a 10ª por sono e por
## volta da região. Textos em pt-BR fixos.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const CreatureChoiceUiScript := preload("res://scenes/school/creature_choice_ui.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	_calls = []
	_player = PlayerData.new()
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar", 3)
	c.creature_name = "Brisa"
	_player.inventory.tamed_creatures.append(c)
	_player.student = _student()
	## Grade neutra (sem aulas nem evento sorteados).
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


func _student() -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.student_class_id = &"espadachim"
	s.vida = Stat.new(10)
	s.vigor = Stat.new(6)
	s.energia = Stat.new(4)
	return s


func _lesson(day: int, period: int, id: StringName = &"alquimia", mandatory: bool = false) -> ScheduledLesson:
	var l := ScheduledLesson.new()
	l.day = day
	l.period = period
	l.lesson_id = id
	l.mandatory = mandatory
	return l


func _event(day: int, period: int, id: StringName = &"feira_da_cantina") -> ScheduledEvent:
	var e := ScheduledEvent.new()
	e.day = day
	e.period = period
	e.event_id = id
	return e


func _beat(id: StringName = &"a_primeiro") -> StoryBeatData:
	var b := StoryBeatData.new()
	b.id = id
	b.day = 2
	b.period = CalendarState.Period.TARDE
	b.title_key = "STORY.DEMO_PRIMEIRO_AVISO_TITLE"
	b.text_key = "STORY.DEMO_PRIMEIRO_AVISO_TEXT"
	return b


func _hub(arrival: StringName = TravelArrival.SCHOOL_DOCK) -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = arrival
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(hub)
	return hub


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _open_dialogs() -> Array[ChoiceDialog]:
	var out: Array[ChoiceDialog] = []
	for node in get_tree().get_nodes_in_group(&"overworld_dialog"):
		if not node.is_queued_for_deletion():
			out.append(node)
	return out


func _choice_ui(hub: Node) -> CreatureChoiceUi:
	for child in hub.get_children():
		if is_instance_of(child, CreatureChoiceUiScript) and not child.is_queued_for_deletion():
			return child
	return null


func _dorm_choose(hub: Node, label: String) -> void:
	hub._on_place_open_requested(&"dorm")
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	for button in dialogs[0].buttons():
		if button.text == label:
			button.pressed.emit()
			return
	fail("Sem a opção '%s' no dormitório" % label)


# --- Aviso antes de faltar: 3 caminhos ---

func test_rest_with_lesson_at_risk_warns_and_back_does_nothing() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	_player.student.vida.current_value = 2
	_player.inventory.tamed_creatures[0].vida.current_value = 1
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Vou perder a aula de Alquimia. Custa 1 advertência: ficarei com 1 de 10.")
	assert_str(dialogs[0].buttons()[0].text).is_equal("Voltar")
	assert_str(dialogs[0].buttons()[1].text).is_equal("Faltar mesmo assim")
	assert_bool(dialogs[0].buttons()[0].has_focus()).is_true()
	## Voltar não gasta período, não cura e não dá advertência.
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_player.student.vida.current_value).is_equal(2)
	assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(1)
	assert_int(_player.calendar.warnings).is_equal(0)


func test_rest_confirming_skip_advances_heals_and_shows_warning_notice() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	_player.student.vida.current_value = 2
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	await _frames(2)
	_open_dialogs()[0].buttons()[1].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(_player.student.vida.current_value).is_equal(10)
	assert_int(_player.calendar.warnings).is_equal(1)
	## Primeiro o aviso do dormitório, depois o das advertências novas.
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Descansei um pouco. Todos estão bem, e o tempo passou.")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Faltei a uma aula. Advertências: 1 de 10.")
	assert_int(_player.calendar.warnings_seen).is_equal(0)
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.warnings_seen).is_equal(1)


func test_sleep_with_afternoon_lesson_warns_and_back_keeps_day_and_health() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.TARDE, &"medicina")]
	_player.student.vida.current_value = 3
	var hub := _hub()
	_dorm_choose(hub, "Dormir até amanhã")
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Vou perder a aula de Medicina. Custa 1 advertência: ficarei com 1 de 10.")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_player.student.vida.current_value).is_equal(3)
	assert_int(_player.calendar.warnings).is_equal(0)


func test_sleep_without_lesson_today_does_not_warn_even_with_lesson_tomorrow() -> void:
	_player.calendar.lessons = [_lesson(2, CalendarState.Period.MANHA, &"medicina")]
	var hub := _hub()
	_dorm_choose(hub, "Dormir até amanhã")
	assert_int(_player.calendar.day).is_equal(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_str(_open_dialogs()[0].text()).is_equal("Dormi bem. Todos estão recuperados.")


func test_sleep_during_detention_heals_student_with_empty_team_and_extends_detention() -> void:
	_player.inventory.tamed_creatures.clear()
	_player.inventory.stable_creatures.clear()
	_player.calendar.warnings = 10
	_player.calendar.warnings_seen = 10
	_player.calendar.detention_until = 5
	_player.calendar.detention_announced = true
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia", true)]
	_player.student.vida.current_value = 2
	var hub := _hub()
	_dorm_choose(hub, "Dormir até amanhã")
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Vou perder a aula obrigatória de Alquimia. Minha punição aumenta 1 dia.")
	dialogs[0].buttons()[1].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.day).is_equal(2)
	assert_int(_player.calendar.detention_until).is_equal(6)
	assert_int(_player.student.vida.current_value).is_equal(10)


func test_dock_with_lesson_at_risk_warns_after_yes_and_back_does_not_leave() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	await _frames(2)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.last_exploration_day).is_equal(0)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Vou perder a aula de Alquimia. Custa 1 advertência: ficarei com 1 de 10.")
	assert_bool(dialogs[0].buttons()[0].has_focus()).is_true()
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.last_exploration_day).is_equal(0)
	## Confirmar agora sai de verdade.
	hub._on_dock_dialog_chosen(0)
	await _frames(2)
	_open_dialogs()[0].buttons()[1].pressed.emit()
	await _frames(2)
	assert_int(_calls.size()).is_equal(1)
	assert_int(_player.calendar.last_exploration_day).is_equal(1)


func test_dock_refused_does_not_show_skip_warning() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	_player.calendar.last_exploration_day = 1
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	await _frames(2)
	assert_int(_calls.size()).is_equal(0)
	assert_str(_open_dialogs()[0].text()).is_equal("Já explorei hoje. Amanhã eu saio de novo.")


func test_skip_warning_revalidates_period_before_acting() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	await _frames(2)
	var warning_dialog := _open_dialogs()[0]
	## Período mudou enquanto o aviso estava na tela: confirmar não age.
	_player.calendar.period = CalendarState.Period.TARDE
	warning_dialog.buttons()[1].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(_player.calendar.warnings).is_equal(0)


# --- Fila de avisos: ordem, cancelar, banner, escolha ---

func test_queue_order_detention_then_choice_then_ended_then_beat_then_event() -> void:
	var beat := _beat(&"a_primeiro")
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	var seized := CreatureFactory.from_species(&"serpente_basilisco", 2)
	seized.creature_name = "Fagulha"
	seized.vida.current_value = 1
	_player.inventory.tamed_creatures.clear()
	_player.inventory.seized_creatures.append(seized)
	_player.calendar.day = 12
	_player.calendar.schedule_week = CalendarRules.week_of(12)
	_player.calendar.warnings = 10
	_player.calendar.warnings_seen = 8
	_player.calendar.detention_until = 21
	_player.calendar.detention_announced = false
	_player.calendar.pending_beats.append(&"a_primeiro")
	_player.calendar.week_event = _event(12, CalendarState.Period.MANHA)

	var hub := _hub()
	## 1. Punição começou (antes da escolha, do beat e do evento; não abre advertências separadas).
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(
			"Cheguei a 10 advertências. A escola recolheu todas as minhas criaturas.\n\nPelos próximos 9 dias, só aula obrigatória, e o cais fica fechado. Cada falta soma mais 1 dia.")
	assert_bool(_player.calendar.detention_announced).is_false()
	## A punição passa enquanto o aviso está na tela: ao fechar, falta escolher a criatura.
	_player.calendar.day = 22
	_player.calendar.week_event = _event(22, CalendarState.Period.MANHA)
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)
	assert_bool(_player.calendar.detention_announced).is_true()
	assert_int(_player.calendar.warnings_seen).is_equal(10)

	## 2. Escolha da criatura (antes do beat e do evento).
	assert_int(_open_dialogs().size()).is_equal(0)
	var choice := _choice_ui(hub)
	assert_object(choice).is_not_null()
	assert_bool(choice.is_open()).is_true()
	choice.creature_buttons()[0].pressed.emit()
	choice.confirm_button().pressed.emit()
	await _frames(3)

	## 3. Aviso de punição encerrada, criatura voltou curada e advertências zeraram.
	assert_int(_player.inventory.tamed_creatures.size()).is_equal(1)
	assert_object(_player.inventory.tamed_creatures[0]).is_same(seized)
	assert_int(seized.vida.current_value).is_equal(seized.vida.max_value)
	assert_int(_player.calendar.warnings).is_equal(0)
	assert_int(_player.calendar.detention_until).is_equal(0)
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Fagulha voltou comigo. Minhas advertências zeraram.")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)

	## 4. Beat da história.
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("Um bilhete na porta do dormitório")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)

	## 5. Evento da semana.
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("Feira na cantina")


func test_warnings_and_detention_notices_mark_seen_when_canceled() -> void:
	_player.calendar.warnings = 3
	_player.calendar.warnings_seen = 1
	_hub()
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Levei 2 advertências novas. Agora são 3 de 10.")
	assert_int(_player.calendar.warnings_seen).is_equal(1)
	dialogs[0].cancel()
	await _frames(2)
	assert_int(_player.calendar.warnings_seen).is_equal(3)
	assert_int(_open_dialogs().size()).is_equal(0)

	## O mesmo para o anúncio de punição.
	_player.calendar.warnings = 10
	_player.calendar.detention_until = 11
	_player.calendar.detention_announced = false
	await _frames(2)
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	dialogs[0].cancel()
	await _frames(2)
	assert_bool(_player.calendar.detention_announced).is_true()
	assert_int(_player.calendar.warnings_seen).is_equal(10)


func test_week_banner_holds_warning_and_detention_notices() -> void:
	var hub := _hub()
	GameEvents.week_started.emit(2)
	assert_bool(hub._overworld_ui.has_banner()).is_true()
	_player.calendar.warnings = 2
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._overworld_ui._week_banner.queue_free()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).is_equal("Levei 2 advertências novas. Agora são 2 de 10.")


func test_places_bag_and_debug_keys_are_blocked_while_must_choose_creature() -> void:
	var seized := CreatureFactory.from_species(&"lobo_negro_do_mar", 2)
	_player.inventory.tamed_creatures.clear()
	_player.inventory.seized_creatures.append(seized)
	_player.calendar.day = 12
	_player.calendar.schedule_week = CalendarRules.week_of(12)
	_player.calendar.detention_until = 11
	_player.calendar.detention_announced = true
	## Segura a abertura da tela com o banner para testar a guarda mesmo sem a tela ainda aberta.
	GameState.pending_week_banner = 2
	var hub := _hub()
	assert_bool(hub._can_open_place()).is_false()
	assert_bool(hub._can_toggle_bag()).is_false()
	var next_period := InputEventAction.new()
	next_period.action = &"debug_period_next"
	next_period.pressed = true
	hub._unhandled_input(next_period)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_must_choose_with_no_seized_creatures_finishes_silently() -> void:
	_player.inventory.seized_creatures.clear()
	_player.calendar.day = 12
	_player.calendar.schedule_week = CalendarRules.week_of(12)
	_player.calendar.warnings = 10
	_player.calendar.warnings_seen = 10
	_player.calendar.detention_until = 11
	_player.calendar.detention_announced = true
	var hub := _hub()
	await _frames(2)
	assert_object(_choice_ui(hub)).is_null()
	assert_int(_player.calendar.detention_until).is_equal(0)
	assert_int(_player.calendar.warnings).is_equal(0)
	assert_int(_open_dialogs().size()).is_equal(0)


# --- Décima advertência: por sono e por chegada da região ---

func test_tenth_warning_by_sleeping_seizes_team_and_announces_detention_once() -> void:
	_player.calendar.warnings = 9
	_player.calendar.warnings_seen = 9
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.TARDE, &"alquimia")]
	var hub := _hub()
	_dorm_choose(hub, "Dormir até amanhã")
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_str(dialogs[0].text()).contains("A escola vai recolher minhas criaturas.")
	dialogs[0].buttons()[1].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.warnings).is_equal(10)
	assert_int(_player.calendar.detention_until).is_equal(11)
	assert_array(_player.inventory.tamed_creatures).is_empty()
	assert_int(_player.inventory.seized_creatures.size()).is_equal(1)
	## O aviso do sono não abre logo antes do confisco: o anúncio da punição vem sozinho (uma vez só).
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("Cheguei a 10 advertências. A escola recolheu todas as minhas criaturas.")
	assert_str(dialogs[0].text()).contains("Pelos próximos 10 dias")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)
	## Não repete o aviso de punição nem abre aviso separado de advertência.
	assert_int(_open_dialogs().size()).is_equal(0)


func test_tenth_warning_on_return_from_region_announces_detention_in_hub() -> void:
	_player.calendar.warnings = 9
	_player.calendar.warnings_seen = 9
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	Exploration.come_back(_player)
	assert_int(_player.calendar.warnings).is_equal(10)
	assert_int(_player.calendar.detention_until).is_equal(11)
	assert_array(_player.inventory.tamed_creatures).is_empty()
	_hub(TravelArrival.SCHOOL_DOCK)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("Cheguei a 10 advertências. A escola recolheu todas as minhas criaturas.")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)


func test_tenth_warning_by_resting_skips_the_rested_notice_and_announces_the_detention() -> void:
	_player.calendar.warnings = 9
	_player.calendar.warnings_seen = 9
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	await _frames(2)
	_open_dialogs()[0].buttons()[1].pressed.emit()
	await _frames(3)
	assert_int(_player.calendar.detention_until).is_equal(11)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("Cheguei a 10 advertências.")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)


# --- Avisos adiados passam pela fila ---

func test_skip_warning_waits_for_the_week_banner_before_opening() -> void:
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	var hub := _hub()
	GameEvents.week_started.emit(2)
	assert_bool(hub._overworld_ui.has_banner()).is_true()
	var at_risk := LessonService.lessons_at_risk(_player.calendar, 1)
	hub._request_skip_warning(_player.calendar, at_risk, hub._on_rest_skip_confirmed)
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._overworld_ui._week_banner.queue_free()
	await _frames(3)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Vou perder a aula de Alquimia. Custa 1 advertência: ficarei com 1 de 10.")
	assert_bool(dialogs[0].buttons()[0].has_focus()).is_true()


func test_skip_warning_does_not_stack_over_a_beat_dialog() -> void:
	var beats: Array[StoryBeatData] = [_beat(&"a_primeiro")]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats.append(&"a_primeiro")
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	var hub := _hub()
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).contains("Um bilhete na porta do dormitório")
	var at_risk := LessonService.lessons_at_risk(_player.calendar, 1)
	hub._request_skip_warning(_player.calendar, at_risk, hub._on_rest_skip_confirmed)
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).contains("Um bilhete na porta do dormitório")
	_open_dialogs()[0].buttons()[0].pressed.emit()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).is_equal("Vou perder a aula de Alquimia. Custa 1 advertência: ficarei com 1 de 10.")


func _punished_waiting_for_the_creature() -> CreatureData:
	var seized := CreatureFactory.from_species(&"lobo_negro_do_mar", 2)
	seized.creature_name = "Brisa"
	_player.inventory.tamed_creatures.clear()
	_player.inventory.seized_creatures.append(seized)
	_player.calendar.day = 12
	_player.calendar.schedule_week = CalendarRules.week_of(12)
	_player.calendar.warnings = 10
	_player.calendar.warnings_seen = 10
	_player.calendar.detention_until = 11
	_player.calendar.detention_announced = true
	return seized


func test_creature_returned_notice_waits_for_the_week_banner() -> void:
	var seized := _punished_waiting_for_the_creature()
	var hub := _hub()
	var choice := _choice_ui(hub)
	assert_object(choice).is_not_null()
	GameEvents.week_started.emit(3)
	assert_bool(hub._overworld_ui.has_banner()).is_true()
	choice.creature_buttons()[0].pressed.emit()
	choice.confirm_button().pressed.emit()
	await _frames(3)
	assert_object(_player.inventory.tamed_creatures[0]).is_same(seized)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._overworld_ui._week_banner.queue_free()
	await _frames(3)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Brisa voltou comigo. Minhas advertências zeraram.")


func test_creature_returned_notice_is_not_shown_when_the_choice_is_refused() -> void:
	_punished_waiting_for_the_creature()
	var hub := _hub()
	var stranger := CreatureFactory.from_species(&"serpente_basilisco", 2)
	hub._on_creature_choice_chosen(stranger)
	await _frames(3)
	for dialog in _open_dialogs():
		assert_str(dialog.text()).not_contains("voltou comigo")
	assert_array(_player.inventory.tamed_creatures).is_empty()
	assert_int(_player.inventory.seized_creatures.size()).is_equal(1)
	assert_int(_player.calendar.detention_until).is_equal(11)


func test_skip_warning_with_an_empty_text_goes_on_without_a_dialog() -> void:
	## Em punição, uma aula comum pendente não custa nada: o texto do aviso sai vazio.
	_player.calendar.warnings = 10
	_player.calendar.warnings_seen = 10
	_player.calendar.detention_until = 5
	_player.calendar.detention_announced = true
	_player.calendar.lessons = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	await _frames(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Descansei um pouco. Todos estão bem, e o tempo passou.")


# --- Dias de punição que faltam (cais e anúncio) ---

func test_detention_days_left_on_the_day_of_the_tenth_warning_is_ten() -> void:
	_player.calendar.day = 5
	_player.calendar.detention_until = 15
	assert_int(WarningService.detention_days_left(_player.calendar)).is_equal(10)


func test_detention_days_left_on_the_first_detention_day_with_mandatory_lesson_is_ten() -> void:
	_player.calendar.day = 6
	_player.calendar.detention_until = 15
	_player.calendar.lessons = [_lesson(6, CalendarState.Period.MANHA, &"alquimia", true)]
	assert_int(WarningService.detention_days_left(_player.calendar)).is_equal(10)


func test_detention_days_left_on_the_last_detention_day_is_one() -> void:
	_player.calendar.day = 15
	_player.calendar.detention_until = 15
	_player.calendar.lessons = [_lesson(15, CalendarState.Period.MANHA, &"alquimia", true)]
	assert_int(WarningService.detention_days_left(_player.calendar)).is_equal(1)


func test_detention_days_left_is_zero_without_calendar_or_detention() -> void:
	assert_int(WarningService.detention_days_left(null)).is_equal(0)
	assert_int(WarningService.detention_days_left(_player.calendar)).is_equal(0)


func test_detention_days_left_never_goes_negative() -> void:
	_player.calendar.day = 17
	_player.calendar.detention_until = 15
	assert_int(WarningService.detention_days_left(_player.calendar)).is_equal(0)


func test_detention_announcement_on_the_day_after_the_tenth_warning_says_ten_days() -> void:
	_player.calendar.day = 6
	_player.calendar.schedule_week = CalendarRules.week_of(6)
	_player.calendar.warnings = 10
	_player.calendar.warnings_seen = 9
	_player.calendar.detention_until = 15
	_player.calendar.detention_announced = false
	_player.calendar.lessons = [_lesson(6, CalendarState.Period.MANHA, &"alquimia", true)]
	_hub()
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("Pelos próximos 10 dias")


# --- Loja e mesada (Story 4.9) ---

func test_shop_place_opens_the_shop_and_blocks_other_places() -> void:
	var hub := _hub()
	await _frames(2)
	hub._on_place_open_requested(&"shop")
	assert_bool(hub.shop_ui.is_open()).is_true()
	assert_bool(hub._station_ui_open()).is_true()
	assert_bool(hub._can_open_place()).is_false()
	assert_array(_open_dialogs()).is_empty()
	hub.shop_ui.close()
	assert_bool(hub._can_open_place()).is_true()


func test_allowance_notice_shows_once_before_the_beat() -> void:
	var beats: Array[StoryBeatData] = [_beat()]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats.assign([&"a_primeiro"])
	Economy.pay_allowance(_player)
	_hub()
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("A mesada do mês chegou: 200 moedas.")
	dialogs[0].buttons()[0].pressed.emit()
	assert_int(_player.economy.allowance_notice).is_equal(0)
	await _frames(2)
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].buttons()[0].text).is_equal("Continuar")


func test_allowance_notice_after_the_new_warnings() -> void:
	_player.calendar.warnings = 1
	Economy.pay_allowance(_player)
	_hub()
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Faltei a uma aula. Advertências: 1 de 10.")
	_open_dialogs()[0].buttons()[0].pressed.emit()
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("A mesada do mês chegou: 200 moedas.")
	_open_dialogs()[0].buttons()[0].pressed.emit()
	await _frames(2)
	assert_array(_open_dialogs()).is_empty()
