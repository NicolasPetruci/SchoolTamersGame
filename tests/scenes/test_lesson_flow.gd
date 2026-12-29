extends GdUnitTestSuite
## Fluxo das aulas no hub (Story 4.5, T6 e T7): as Salas, o quiz e a luta de
## treino ponta a ponta, a subida de nível, o evento da semana e o dormitório
## que gasta tempo. O hub de verdade na árvore, botões reais e textos em pt-BR.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const TransitionScript := preload("res://scenes/common/travel_transition.gd")
const CombatScript := preload("res://scenes/combat/combat.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _player: PlayerData
var _injected_events: Array[StringName] = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.student = _student()
	## Grade neutra: sem aula nem evento sorteados para não atrapalhar.
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)
	## O documento das salas (Story 10.6) já pego: estes testes conferem as opções das
	## aulas; a escolha a mais tem teste próprio em test_lore_documents_world.gd.
	_player.documents[&"anotacoes_de_sadal"] = 1


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null
	for id in _injected_events:
		ContentDB._school_events.erase(id)
	_injected_events.clear()


func _student() -> StudentData:
	var result := StudentData.new()
	result.student_name = "Lia"
	result.student_class_id = &"espadachim"
	result.vida = Stat.new(10)
	result.vigor = Stat.new(6)
	result.energia = Stat.new(4)
	return result


func _lesson(day: int, period: int, id: StringName, skill: StringName = &"", status: int = ScheduledLesson.Status.PENDENTE) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.period = period
	lesson.lesson_id = id
	lesson.skill_id = skill
	lesson.status = status
	return lesson


func _event(day: int, period: int, id: StringName = &"feira_da_cantina") -> ScheduledEvent:
	var event := ScheduledEvent.new()
	event.day = day
	event.period = period
	event.event_id = id
	return event


func _grid(lessons: Array[ScheduledLesson], event: ScheduledEvent = null) -> void:
	_player.calendar.lessons = lessons
	_player.calendar.week_event = event


func _hub() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Diálogos do overworld abertos (do hub ou do fluxo das aulas).
func _open_dialogs() -> Array[ChoiceDialog]:
	var out: Array[ChoiceDialog] = []
	for node in get_tree().get_nodes_in_group(&"overworld_dialog"):
		if not node.is_queued_for_deletion():
			out.append(node)
	return out


func _button_texts(dialog: ChoiceDialog) -> Array[String]:
	var out: Array[String] = []
	for button in dialog.buttons():
		out.append(button.text)
	return out


func _child_of_type(hub: Node, type: Variant) -> Node:
	for child in hub._lesson_flow.get_children():
		if is_instance_of(child, type) and not child.is_queued_for_deletion():
			return child
	return null


## Responde as 3 perguntas, acertando as `hits` primeiras e errando o resto.
func _play_quiz(quiz: QuizUi, hits: int) -> void:
	for i in LessonData.QUESTION_COUNT:
		var right := quiz.right_index()
		var pick := right if i < hits else (right + 1) % 3
		quiz.answers()[pick].pressed.emit()
		quiz.continue_button().pressed.emit()


## Abre as Salas, aperta "Assistir à aula" e espera o quiz abrir.
func _attend_quiz(hub: Node2D) -> QuizUi:
	hub._on_place_open_requested(&"classrooms")
	_open_dialogs()[0].buttons()[0].pressed.emit()
	await _frames(2)
	return _child_of_type(hub, QuizUi)


func _press_ok() -> void:
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)


# --- Salas ---

func test_classrooms_lists_the_week_with_kind_and_status() -> void:
	_grid([
		_lesson(2, CalendarState.Period.TARDE, &"tatica_militar", &"defesa_rapida", ScheduledLesson.Status.PERDIDA),
		_lesson(1, CalendarState.Period.MANHA, &"alquimia"),
	])
	var hub := _hub()
	hub._on_place_open_requested(&"classrooms")
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	var expected := "Aulas da semana\n\nSeg, Manhã: Alquimia (XP), pendente\nTer, Tarde: Tática Militar (skill: Defesa Rápida), perdida"
	assert_str(dialogs[0].text()).is_equal(expected)
	assert_array(_button_texts(dialogs[0])).is_equal(["Assistir à aula", "Cancelar"])


func test_classrooms_without_a_current_lesson_only_has_ok() -> void:
	_grid([_lesson(1, CalendarState.Period.TARDE, &"alquimia")])
	var hub := _hub()
	hub._on_place_open_requested(&"classrooms")
	var dialogs := _open_dialogs()
	assert_array(_button_texts(dialogs[0])).is_equal(["OK"])
	assert_str(dialogs[0].text()).contains("Seg, Tarde: Alquimia (XP), pendente")


func test_classrooms_without_lessons_says_so() -> void:
	var hub := _hub()
	hub._on_place_open_requested(&"classrooms")
	var dialogs := _open_dialogs()
	assert_str(dialogs[0].text()).is_equal("Aulas da semana\n\nEsta semana não tem mais aula.")
	assert_array(_button_texts(dialogs[0])).is_equal(["OK"])


func test_classrooms_cancel_does_not_start_the_lesson() -> void:
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")])
	var hub := _hub()
	hub._on_place_open_requested(&"classrooms")
	_open_dialogs()[0].buttons()[1].pressed.emit()
	await _frames(2)
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	assert_object(_child_of_type(hub, QuizUi)).is_null()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


# --- Quiz ponta a ponta ---

func test_quiz_end_to_end_gives_xp_and_spends_one_period() -> void:
	var lesson := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	_grid([lesson])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	assert_object(quiz).is_not_null()
	assert_bool(hub._lesson_flow.is_busy()).is_true()
	assert_bool(hub._can_open_place()).is_false()
	assert_bool(hub._can_toggle_bag()).is_false()
	_play_quiz(quiz, 2)
	await _frames(2)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Acertei 2 de 3. Ganhei 30 de XP.")
	## O tempo só passa depois do resultado.
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)
	assert_int(_player.student.current_xp).is_equal(30)
	await _press_ok()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(_player.calendar.day).is_equal(1)
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	assert_bool(hub._can_open_place()).is_true()


func test_skill_quiz_with_three_of_three_learns_the_skill_into_the_actives() -> void:
	_grid([_lesson(1, CalendarState.Period.MANHA, &"medicina", &"cura_rapida")])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	_play_quiz(quiz, 3)
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Aprendi uma skill nova: Cura Rápida!")
	await _press_ok()
	assert_array(_player.student.known_skills).contains([&"cura_rapida"])
	assert_array(_player.student.active_skill_ids()).contains([&"cura_rapida"])
	assert_int(_player.student.current_xp).is_equal(0)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)


func test_skill_quiz_missing_one_does_not_learn() -> void:
	_grid([_lesson(1, CalendarState.Period.MANHA, &"medicina", &"cura_rapida")])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	_play_quiz(quiz, 2)
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Ainda não foi dessa vez. Para aprender Cura Rápida, preciso acertar tudo.")
	await _press_ok()
	assert_array(_player.student.known_skills).is_empty()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)


func test_level_up_opens_the_screen_and_time_passes_only_after_confirming() -> void:
	_player.student.current_xp = 55
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	_play_quiz(quiz, 1)
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Acertei 1 de 3. Ganhei 20 de XP.\nSubi para o nível 2!")
	await _press_ok()
	var screen: StudentLevelUpUi = _child_of_type(hub, StudentLevelUpUi)
	assert_object(screen).is_not_null()
	assert_bool(screen.is_open()).is_true()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_bool(screen.confirm_button().disabled).is_true()
	screen.apply_suggestion()
	screen.confirm_button().pressed.emit()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(_player.student.pending_attribute_points).is_equal(0)
	assert_bool(hub._lesson_flow.is_busy()).is_false()


func test_arriving_with_pending_points_opens_the_screen_before_the_beat() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"a_primeiro"
	beat.day = 2
	beat.period = CalendarState.Period.TARDE
	beat.title_key = "STORY.PROVOCACAO_TITLE"
	beat.text_key = "STORY.PROVOCACAO_TEXT"
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats.append(&"a_primeiro")
	_player.student.level = 2
	_player.student.pending_attribute_points = 2
	var hub := _hub()
	var screen: StudentLevelUpUi = _child_of_type(hub, StudentLevelUpUi)
	assert_object(screen).is_not_null()
	assert_bool(hub._lesson_flow.is_busy()).is_true()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	screen.apply_suggestion()
	screen.confirm_button().pressed.emit()
	await _frames(3)
	## Abrir a tela não gasta período; o beat vem depois dela.
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_bool(hub._lesson_flow.is_busy()).is_false()


# --- Luta de treino ---

func _start_training(hub: Node2D, lesson: ScheduledLesson) -> CanvasLayer:
	hub._lesson_flow.start_lesson(lesson)
	return hub._lesson_flow.get_node_or_null("Combat")


func test_training_fight_setup_follows_the_overworld_combat_entry() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	_player.inventory.tamed_creatures[0].vida.current_value = 1
	_player.student.vida.current_value = 2
	var combat := _start_training(hub, lesson)
	assert_object(combat).is_not_null()
	assert_bool(combat.grants_creature_xp).is_false()
	assert_object(combat.student).is_same(_player.student)
	assert_bool(hub._lesson_flow.is_busy()).is_true()
	assert_bool(hub._overworld_ui.calendar_strip.visible).is_false()
	assert_bool(hub.player.is_physics_processing()).is_false()
	assert_bool(hub._can_open_place()).is_false()
	## Entrou curado: time e aluno.
	assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(_player.inventory.tamed_creatures[0].vida.max_value)
	assert_int(_player.student.vida.current_value).is_equal(10)
	combat.outcome = CombatScript.Outcome.FUGA
	combat.finished.emit(false)
	await _frames(3)


func test_won_training_gives_xp_and_the_skill_and_heals_everyone() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar", &"defesa_rapida")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var creature := _player.inventory.tamed_creatures[0]
	var xp_before := creature.current_xp
	var combat := _start_training(hub, lesson)
	_player.inventory.tamed_creatures[0].vida.current_value = 1
	_player.student.vigor.current_value = 0
	combat.outcome = CombatScript.Outcome.VITORIA
	combat.finished.emit(true)
	await _frames(3)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Aprendi uma skill nova: Defesa Rápida!")
	## A skill nova entra nas ativas: o repertório já estava destravado.
	assert_array(_player.student.active_skill_ids()).contains([&"defesa_rapida"])
	assert_int(creature.vida.current_value).is_equal(creature.vida.max_value)
	assert_int(_player.student.vigor.current_value).is_equal(6)
	assert_int(creature.current_xp).is_equal(xp_before)
	await _press_ok()
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.NOITE)
	assert_bool(hub._overworld_ui.calendar_strip.visible).is_true()
	assert_bool(hub.player.is_physics_processing()).is_true()
	assert_bool(hub._lesson_flow.is_busy()).is_false()


func test_won_xp_training_gives_forty_xp() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	combat.outcome = CombatScript.Outcome.VITORIA
	combat.finished.emit(true)
	await _frames(3)
	assert_str(_open_dialogs()[0].text()).is_equal("Venci a luta de treino. Ganhei 40 de XP.")
	assert_int(_player.student.current_xp).is_equal(40)


func test_lost_training_keeps_the_day_gives_ten_xp_and_does_not_faint() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar", &"defesa_rapida")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	combat.outcome = CombatScript.Outcome.DERROTA
	combat.finished.emit(false)
	await _frames(3)
	assert_str(_open_dialogs()[0].text()).is_equal("Ainda não foi dessa vez. Para aprender Defesa Rápida, preciso vencer a luta.")
	assert_array(_player.student.known_skills).is_empty()
	await _press_ok()
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.NOITE)
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)


func test_lost_xp_training_text() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	combat.outcome = CombatScript.Outcome.DERROTA
	combat.finished.emit(false)
	await _frames(3)
	assert_str(_open_dialogs()[0].text()).is_equal("Não venci a luta de treino. Ganhei 10 de XP.")


func test_training_without_creatures_does_not_open_the_fight() -> void:
	_player.inventory.tamed_creatures.clear()
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	assert_object(combat).is_null()
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Não venci a luta de treino. Ganhei 10 de XP.")


func test_training_enemy_is_a_wild_species_from_the_pool() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	var enemies: Array = combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY)
	assert_int(enemies.size()).is_equal(1)
	assert_bool(BalanceConfig.current().wild_species_pool.has(enemies[0].creature.species_id)).is_true()
	combat.outcome = CombatScript.Outcome.FUGA
	combat.finished.emit(false)
	await _frames(3)


# --- Evento da semana ---

func _event_title_text() -> String:
	return "Feira na cantina\n\nA cantina montou barracas no pátio. Quem ajudar a servir leva poções para casa."


func test_event_without_a_lesson_offers_join_or_skip() -> void:
	_grid([], _event(1, CalendarState.Period.MANHA))
	var hub := _hub()
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_event_title_text())
	assert_array(_button_texts(dialogs[0])).is_equal(["Participar", "Deixar passar"])
	assert_bool(hub._lesson_flow.is_busy()).is_true()


func test_event_join_gives_the_item_and_spends_one_period() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	_grid([], event)
	var hub := _hub()
	_open_dialogs()[0].buttons()[0].pressed.emit()
	await _frames(2)
	var item := ContentDB.item(&"pocao_pequena")
	assert_str(_open_dialogs()[0].text()).is_equal("Recebi 2 × Poção de Cura.")
	assert_int(_player.inventory.count_of(item)).is_equal(2)
	assert_bool(event.done).is_true()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	await _press_ok()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	await _frames(2)
	assert_int(_open_dialogs().size()).is_equal(0)


func test_event_skip_does_not_spend_a_period() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	_grid([], event)
	var hub := _hub()
	_open_dialogs()[0].buttons()[1].pressed.emit()
	await _frames(3)
	assert_bool(event.done).is_true()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(hub._lesson_flow.is_busy()).is_false()


func test_event_cancel_equals_the_last_option() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	_grid([], event)
	var hub := _hub()
	_open_dialogs()[0].cancel()
	await _frames(3)
	assert_bool(event.done).is_true()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_bool(hub._lesson_flow.is_busy()).is_false()


func test_event_over_a_lesson_warns_the_seizure_when_the_absence_would_be_the_tenth() -> void:
	_player.calendar.warnings = 9
	_player.calendar.warnings_seen = 9
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")], _event(1, CalendarState.Period.MANHA))
	_hub()
	var dialogs := _open_dialogs()
	assert_str(dialogs[0].text()).is_equal(_event_title_text() + "\n\nAgora também tem aula de Alquimia. Se eu for, falto à aula: 1 advertência (10 de 10). A escola vai recolher minhas criaturas.")


func test_event_with_a_lesson_offers_three_choices() -> void:
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")], _event(1, CalendarState.Period.MANHA))
	_hub()
	var dialogs := _open_dialogs()
	assert_str(dialogs[0].text()).is_equal(_event_title_text() + "\n\nAgora também tem aula de Alquimia. Se eu for, falto à aula: 1 advertência (1 de 10).")
	assert_array(_button_texts(dialogs[0])).is_equal(["Ir ao evento", "Ir à aula", "Nenhum dos dois"])


func test_event_with_a_lesson_going_to_the_event_misses_the_lesson() -> void:
	var lesson := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	_grid([lesson], _event(1, CalendarState.Period.MANHA))
	_hub()
	_open_dialogs()[0].buttons()[0].pressed.emit()
	await _frames(2)
	await _press_ok()
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)


func test_event_with_a_lesson_going_to_the_lesson_opens_the_quiz() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	var lesson := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	_grid([lesson], event)
	var hub := _hub()
	_open_dialogs()[0].buttons()[1].pressed.emit()
	await _frames(2)
	assert_bool(event.done).is_true()
	assert_object(_child_of_type(hub, QuizUi)).is_not_null()
	assert_bool(hub._lesson_flow.is_busy()).is_true()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)


func test_event_with_a_lesson_neither_keeps_the_lesson_for_the_classrooms() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	var lesson := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	_grid([lesson], event)
	var hub := _hub()
	_open_dialogs()[0].buttons()[2].pressed.emit()
	await _frames(3)
	assert_bool(event.done).is_true()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	assert_int(_open_dialogs().size()).is_equal(0)


func test_event_with_a_lesson_cancel_equals_neither() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	var lesson := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	_grid([lesson], event)
	_hub()
	_open_dialogs()[0].cancel()
	await _frames(3)
	assert_bool(event.done).is_true()
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_event_without_content_is_declined_silently() -> void:
	var event := _event(1, CalendarState.Period.MANHA, &"evento_que_nao_existe")
	_grid([], event)
	var hub := _hub()
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(event.done).is_true()
	assert_bool(hub._lesson_flow.is_busy()).is_false()


func test_pending_beat_opens_before_the_event() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"a_primeiro"
	beat.day = 2
	beat.period = CalendarState.Period.TARDE
	beat.title_key = "STORY.PROVOCACAO_TITLE"
	beat.text_key = "STORY.PROVOCACAO_TEXT"
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats.append(&"a_primeiro")
	_grid([], _event(1, CalendarState.Period.MANHA))
	_hub()
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Os três herdeiros\n\nCássio, Liriel e Nyx vieram medir quem chegou.")
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)
	dialogs = _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_event_title_text())


func test_event_waits_for_travel_dialogs_and_lessons() -> void:
	var hub := _hub()
	var event := _event(1, CalendarState.Period.MANHA)
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")], event)
	## Em viagem: nada abre, e o `_process` tenta de novo quando liberar.
	hub._traveling = true
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._traveling = false
	## Com outro diálogo aberto também espera.
	var other := OverworldUi.open_choice(hub, "Outro", ["OK"])
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_bool(event.done).is_false()
	other.cancel()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).contains("Feira na cantina")


func test_event_does_not_open_during_a_lesson() -> void:
	var lesson := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	_grid([lesson])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	assert_object(quiz).is_not_null()
	var event := _event(1, CalendarState.Period.MANHA)
	_player.calendar.week_event = event
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(event.done).is_false()


# --- Dormitório ---

func _open_dorm(hub: Node2D) -> ChoiceDialog:
	hub._on_place_open_requested(&"dorm")
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	return dialogs[0]


func test_dorm_during_the_day_offers_rest_sleep_save_cancel() -> void:
	var hub := _hub()
	assert_array(_button_texts(_open_dorm(hub))).is_equal(["Descansar", "Dormir até amanhã", "Salvar", "Cancelar"])


func test_dorm_rest_spends_one_period_and_heals_the_student() -> void:
	_player.student.vida.current_value = 1
	_player.student.vigor.current_value = 0
	_player.student.energia.current_value = 0
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	var hub := _hub()
	_open_dorm(hub).buttons()[0].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(_player.student.vida.current_value).is_equal(10)
	assert_int(_player.student.vigor.current_value).is_equal(6)
	assert_int(_player.student.energia.current_value).is_equal(4)
	var creature := _player.inventory.tamed_creatures[0]
	assert_int(creature.vida.current_value).is_equal(creature.vida.max_value)
	var dialogs := _open_dialogs()
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Descansei um pouco. Todos estão bem, e o tempo passou.")


func test_dorm_at_night_has_no_rest_and_sleep_works_by_id() -> void:
	_player.calendar.period = CalendarState.Period.NOITE
	_player.student.vida.current_value = 3
	var hub := _hub()
	var dialog := _open_dorm(hub)
	assert_array(_button_texts(dialog)).is_equal(["Dormir até amanhã", "Salvar", "Cancelar"])
	dialog.buttons()[0].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.day).is_equal(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_player.student.vida.current_value).is_equal(10)
	assert_str(_open_dialogs()[0].text()).is_equal("Dormi bem. Todos estão recuperados.")


func test_dorm_sleep_by_day_goes_to_the_next_morning() -> void:
	var hub := _hub()
	_open_dorm(hub).buttons()[1].pressed.emit()
	await _frames(2)
	assert_int(_player.calendar.day).is_equal(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_dorm_save_and_cancel_are_found_by_id_in_both_layouts() -> void:
	var hub := _hub()
	_open_dorm(hub).buttons()[3].pressed.emit()
	await _frames(2)
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	_player.calendar.period = CalendarState.Period.NOITE
	_open_dorm(hub).buttons()[1].pressed.emit()
	await _frames(2)
	assert_bool(is_instance_valid(hub._save_slots)).is_true()
	hub._save_slots.back_button().pressed.emit()


# --- Revisão da Story 4.5 ---

func _beat(id: StringName) -> StoryBeatData:
	var beat := StoryBeatData.new()
	beat.id = id
	beat.day = 2
	beat.period = CalendarState.Period.TARDE
	beat.title_key = "STORY.PROVOCACAO_TITLE"
	beat.text_key = "STORY.PROVOCACAO_TEXT"
	return beat


func _enemies_of(combat: CanvasLayer) -> Array:
	return combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY)


func _end_fight(combat: CanvasLayer) -> void:
	combat.outcome = CombatScript.Outcome.FUGA
	combat.finished.emit(false)
	await _frames(3)


## Um evento cujo item não existe no ContentDB (o validador barra, mas o save e o
## conteúdo podem divergir).
func _inject_event_without_item(id: StringName) -> void:
	var data := SchoolEventData.new()
	data.id = id
	data.title_key = "SCHOOL_EVENT.FEIRA_DA_CANTINA_TITLE"
	data.text_key = "SCHOOL_EVENT.FEIRA_DA_CANTINA_TEXT"
	data.item_id = &"item_que_nao_existe"
	data.item_amount = 1
	ContentDB._school_events[id] = data
	_injected_events.append(id)


func _team_with_levels(levels: Array[int]) -> void:
	_player.inventory.tamed_creatures.clear()
	for level in levels:
		_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar", level))


# --- Treino: nível do inimigo ---

func test_training_enemy_level_is_the_highest_of_the_team() -> void:
	_team_with_levels([1, 6])
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	var enemies := _enemies_of(combat)
	assert_int(enemies.size()).is_equal(1)
	assert_int(enemies[0].creature.level).is_equal(6)
	await _end_fight(combat)


func test_training_enemy_of_an_all_level_one_team_is_the_lowest_model_level() -> void:
	_team_with_levels([1, 1])
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	var lowest := 99
	for id in BalanceConfig.current().wild_species_pool:
		lowest = mini(lowest, ContentDB.species(id).level)
	var enemies := _enemies_of(combat)
	assert_int(enemies[0].creature.level).is_equal(lowest)
	assert_int(lowest).is_equal(2)
	await _end_fight(combat)


# --- Treino: fuga e nada abre durante a luta ---

func test_fled_training_is_attended_with_ten_xp_heals_and_keeps_the_day() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	var creature := _player.inventory.tamed_creatures[0]
	creature.vida.current_value = 1
	_player.student.vida.current_value = 2
	combat.outcome = CombatScript.Outcome.FUGA
	combat.finished.emit(false)
	await _frames(3)
	assert_str(_open_dialogs()[0].text()).is_equal("Não venci a luta de treino. Ganhei 10 de XP.")
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.ASSISTIDA)
	assert_int(_player.student.current_xp).is_equal(10)
	assert_int(creature.vida.current_value).is_equal(creature.vida.max_value)
	assert_int(_player.student.vida.current_value).is_equal(10)
	await _press_ok()
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.NOITE)
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
	assert_bool(hub._lesson_flow.is_busy()).is_false()


func test_nothing_opens_during_the_training_fight() -> void:
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	assert_object(combat).is_not_null()
	var beats: Array[StoryBeatData] = [_beat(&"a_primeiro")]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats.append(&"a_primeiro")
	_player.calendar.week_event = _event(1, CalendarState.Period.TARDE)
	GameEvents.beat_pending.emit(&"a_primeiro")
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(is_instance_valid(hub._beat_dialog)).is_false()
	assert_bool(_player.calendar.week_event.done).is_false()
	assert_bool(hub.bag_ui.visible).is_false()
	hub._on_place_open_requested(&"classrooms")
	hub._on_place_open_requested(&"incubators")
	hub._on_place_open_requested(&"stable")
	hub._on_place_open_requested(&"dorm")
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(hub.incubator_ui.is_open()).is_false()
	assert_bool(hub.stable_ui.is_open()).is_false()
	var toggle := InputEventAction.new()
	toggle.action = &"toggle_bag"
	toggle.pressed = true
	hub._unhandled_input(toggle)
	assert_bool(hub.bag_ui.visible).is_false()
	await _end_fight(combat)


# --- Grade gerada pelo hub ---

func test_hub_generates_the_week_when_the_grid_was_never_made() -> void:
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_player.calendar.schedule_week = 0
	_player.calendar.lessons = []
	_player.calendar.week_event = null
	var hub := _hub()
	assert_int(_player.calendar.schedule_week).is_equal(1)
	assert_int(_player.calendar.lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
	assert_object(_player.calendar.week_event).is_not_null()
	var strip: CalendarStrip = hub._overworld_ui.calendar_strip
	assert_array(strip.marks()).is_equal([
		ScheduledLesson.Status.PENDENTE, ScheduledLesson.Status.PENDENTE,
		ScheduledLesson.Status.PENDENTE, ScheduledLesson.Status.PENDENTE])


# --- Resultado sem XP de verdade ---

func test_quiz_at_max_level_does_not_claim_xp() -> void:
	var config := BalanceConfig.current()
	_player.student.level = config.student_max_level
	_player.student.current_xp = StudentProgression.xp_for_level(config.student_max_level, config)
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	_play_quiz(quiz, 2)
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Acertei 2 de 3. Já estou no nível máximo.")
	await _press_ok()


func test_quiz_without_a_student_only_tells_the_hits() -> void:
	_player.student = null
	_grid([_lesson(1, CalendarState.Period.MANHA, &"alquimia")])
	var hub := _hub()
	var quiz := await _attend_quiz(hub)
	_play_quiz(quiz, 2)
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Acertei 2 de 3.")
	await _press_ok()


func test_training_at_max_level_does_not_claim_xp() -> void:
	var config := BalanceConfig.current()
	_player.student.level = config.student_max_level
	_player.student.current_xp = StudentProgression.xp_for_level(config.student_max_level, config)
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	var combat := _start_training(hub, lesson)
	combat.outcome = CombatScript.Outcome.VITORIA
	combat.finished.emit(true)
	await _frames(3)
	assert_str(_open_dialogs()[0].text()).is_equal("Venci a luta de treino. Já estou no nível máximo.")
	await _press_ok()
	var lost := _lesson(2, CalendarState.Period.TARDE, &"tradicoes_marciais")
	_grid([lost])
	_player.calendar.day = 2
	_player.calendar.period = CalendarState.Period.TARDE
	combat = _start_training(hub, lost)
	combat.outcome = CombatScript.Outcome.DERROTA
	combat.finished.emit(false)
	await _frames(3)
	assert_str(_open_dialogs()[0].text()).is_equal("Não venci a luta de treino. Já estou no nível máximo.")
	await _press_ok()


func test_training_without_a_student_only_tells_the_result() -> void:
	_player.student = null
	_player.inventory.tamed_creatures.clear()
	var lesson := _lesson(1, CalendarState.Period.TARDE, &"tatica_militar")
	_grid([lesson])
	_player.calendar.period = CalendarState.Period.TARDE
	var hub := _hub()
	_start_training(hub, lesson)
	await _frames(2)
	assert_str(_open_dialogs()[0].text()).is_equal("Não venci a luta de treino.")


# --- Evento: item que sumiu e recompensa ---

func test_event_whose_item_is_gone_is_declined_without_a_dialog() -> void:
	_inject_event_without_item(&"evento_sem_item")
	var event := _event(1, CalendarState.Period.MANHA, &"evento_sem_item")
	_grid([], event)
	var hub := _hub()
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(event.done).is_true()
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_join_that_gives_nothing_ends_without_spending_a_period() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	event.done = true
	_grid([], event)
	var hub := _hub()
	hub._lesson_flow._busy = true
	hub._lesson_flow._join_event(event)
	await _frames(3)
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_open_dialogs().size()).is_equal(0)


func test_event_reward_dialog_opens_after_the_choice_dialog_closes() -> void:
	var event := _event(1, CalendarState.Period.MANHA)
	_grid([], event)
	_hub()
	_open_dialogs()[0].buttons()[0].pressed.emit()
	## Dentro do `chosen` do diálogo que fecha nada novo abre: só no fim do quadro.
	assert_int(_open_dialogs().size()).is_equal(0)
	await _frames(2)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).is_equal("Recebi 2 × Poção de Cura.")
	await _press_ok()


# --- Banner de semana nova ---

func _banner(hub: Node2D) -> void:
	GameEvents.week_started.emit(2)
	assert_bool(hub._overworld_ui.has_banner()).is_true()


func _release_banner(hub: Node2D) -> void:
	hub._overworld_ui._week_banner.queue_free()
	await _frames(3)
	assert_bool(hub._overworld_ui.has_banner()).is_false()


func test_beat_waits_for_the_week_banner() -> void:
	var beats: Array[StoryBeatData] = [_beat(&"a_primeiro")]
	StoryDirector.beats_override = beats
	var hub := _hub()
	_banner(hub)
	assert_bool(hub._overlay_blocked()).is_true()
	_player.calendar.pending_beats.append(&"a_primeiro")
	GameEvents.beat_pending.emit(&"a_primeiro")
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	await _release_banner(hub)
	assert_int(_open_dialogs().size()).is_equal(1)


func test_event_waits_for_the_week_banner() -> void:
	var hub := _hub()
	_banner(hub)
	var event := _event(1, CalendarState.Period.MANHA)
	_player.calendar.week_event = event
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(event.done).is_false()
	await _release_banner(hub)
	assert_int(_open_dialogs().size()).is_equal(1)


func test_dorm_notice_waits_for_the_week_banner_instead_of_vanishing() -> void:
	var hub := _hub()
	_banner(hub)
	hub._open_dorm_notice("DORM.SLEPT")
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	await _release_banner(hub)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).is_equal("Dormi bem. Todos estão recuperados.")


func test_dorm_notice_does_not_open_while_traveling_in_a_lesson_or_over_a_dialog() -> void:
	var hub := _hub()
	hub._traveling = true
	hub._open_dorm_notice("DORM.RESTED")
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._traveling = false
	hub._lesson_flow._busy = true
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._lesson_flow._busy = false
	var other := OverworldUi.open_choice(hub, "Outro", ["OK"])
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).is_equal("Outro")
	other.cancel()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	assert_str(_open_dialogs()[0].text()).is_equal("Descansei um pouco. Todos estão bem, e o tempo passou.")


# --- Advertências nas Salas e textos de aviso (Story 4.6) ---

func test_classrooms_marks_mandatory_lesson_as_obrigatoria() -> void:
	var mandatory := _lesson(1, CalendarState.Period.MANHA, &"alquimia")
	mandatory.mandatory = true
	_grid([mandatory])
	var hub := _hub()
	hub._on_place_open_requested(&"classrooms")
	var dialogs := _open_dialogs()
	assert_str(dialogs[0].text()).is_equal("Aulas da semana\n\nSeg, Manhã: Alquimia (obrigatória), pendente")


## A décima começa a punição e apaga as outras pendentes: só vale o que falta até o limite.
func test_absence_cost_is_capped_by_the_warnings_left_until_the_limit() -> void:
	var calendar := CalendarState.new()
	var two: Array[ScheduledLesson] = [
		_lesson(1, CalendarState.Period.MANHA, &"alquimia"),
		_lesson(1, CalendarState.Period.TARDE, &"medicina"),
	]
	calendar.warnings = 9
	var info := LessonFlow.absence_cost(calendar, two)
	assert_int(info["cost"]).is_equal(1)
	assert_int(info["total"]).is_equal(10)
	assert_bool(info["seizes"]).is_true()
	calendar.warnings = 3
	info = LessonFlow.absence_cost(calendar, two)
	assert_int(info["cost"]).is_equal(2)
	assert_int(info["total"]).is_equal(5)
	assert_bool(info["seizes"]).is_false()
	calendar.warnings = 10
	calendar.detention_until = 11
	assert_int(LessonFlow.absence_cost(calendar, two)["cost"]).is_equal(0)


func test_skip_warning_text_for_normal_multiple_seize_and_mandatory() -> void:
	var calendar := CalendarState.new()
	var one: Array[ScheduledLesson] = [_lesson(1, CalendarState.Period.MANHA, &"alquimia")]
	assert_str(LessonFlow.skip_warning_text(calendar, one)).is_equal(
			"Vou perder a aula de Alquimia. Custa 1 advertência: ficarei com 1 de 10.")

	calendar.warnings = 3
	var two: Array[ScheduledLesson] = [
		_lesson(1, CalendarState.Period.MANHA, &"alquimia"),
		_lesson(1, CalendarState.Period.TARDE, &"medicina"),
	]
	assert_str(LessonFlow.skip_warning_text(calendar, two)).is_equal(
			"Vou perder 2 aulas (Alquimia, Medicina). Custa 2 advertências: ficarei com 5 de 10.")

	calendar.warnings = 9
	assert_str(LessonFlow.skip_warning_text(calendar, two)).is_equal(
			"Vou perder 2 aulas (Alquimia, Medicina). Custa 1 advertência: ficarei com 10 de 10. A escola vai recolher minhas criaturas.")

	calendar.warnings = 10
	calendar.detention_until = 11
	var mandatory := _lesson(2, CalendarState.Period.MANHA, &"alquimia")
	mandatory.mandatory = true
	assert_str(LessonFlow.skip_warning_text(calendar, [mandatory] as Array[ScheduledLesson])).is_equal(
			"Vou perder a aula obrigatória de Alquimia. Minha punição aumenta 1 dia.")


## Story 7.2: a compra de skill entra por último nas Salas e não gasta período.
func test_classrooms_offers_the_points_only_after_a_record() -> void:
	_grid([_lesson(_player.calendar.day, _player.calendar.period, &"historia")])
	var hub := _hub()
	_player.trials.points = 15
	var period := _player.calendar.period
	hub._on_place_open_requested(&"classrooms")
	var dialog: ChoiceDialog = null
	for child in hub._lesson_flow.get_children():
		if child is ChoiceDialog and not child.is_queued_for_deletion():
			dialog = child
	assert_array(dialog.buttons().map(func(b: Button) -> String: return b.text)) \
			.is_equal(["Assistir à aula", "Cancelar", "Pontos de Provação (15)"])
	dialog.buttons()[2].pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(hub._lesson_flow.is_busy()).is_true()
	assert_bool(hub._can_open_place()).is_false()
	assert_bool(hub._lesson_flow.skill_shop.is_open()).is_true()
	hub._lesson_flow.skill_shop.close()
	assert_bool(hub._lesson_flow.is_busy()).is_false()
	assert_int(_player.calendar.period).is_equal(period)
	assert_int(_player.calendar.lessons[0].status).is_equal(ScheduledLesson.Status.PENDENTE)
