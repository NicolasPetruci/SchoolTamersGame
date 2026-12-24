extends GdUnitTestSuite
## Hub da escola (Story 4.3, revisão): os handlers de verdade, com a cena
## instanciada e a troca de cena injetada (`travel_runner`): dormitório
## (Descansar cura, Salvar abre os slots), cais (recusas e a saída), chegada da
## derrota (aviso), bolsa e limpeza do `at_school`. Textos em pt-BR fixos.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const HubScript := preload("res://scenes/school/school_hub.gd")
const TransitionScript := preload("res://scenes/common/travel_transition.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _player: PlayerData
var _calls: Array = []
var _previous_beats: Variant = null


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_calls = []
	_previous_beats = StoryDirector.beats_override
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	## Grade neutra (sem aulas): nenhuma aula nem evento sorteado aparece nos testes.
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


## O hub com `_player` registrado e a chegada dada; a troca de cena só anota.
func _hub(arrival: StringName = TravelArrival.SCHOOL_DOCK) -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = arrival
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(hub)
	return hub


func _dialogs(hub: Node) -> Array[ChoiceDialog]:
	var out: Array[ChoiceDialog] = []
	for child in hub.get_children():
		if child is ChoiceDialog and not child.is_queued_for_deletion():
			out.append(child)
	return out


## Abre o dormitório pelo lugar e aperta o botão de texto `label`.
func _dorm_choose(hub: Node, label: String) -> void:
	hub._on_place_open_requested(&"dorm")
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	for button in dialogs[0].buttons():
		if button.text == label:
			button.pressed.emit()
			return
	fail("Sem a opção '%s' no dormitório" % label)


func test_dorm_rest_heals_the_team_and_the_stable() -> void:
	var stored := CreatureFactory.from_species(&"serpente_basilisco")
	stored.vida.current_value = 1
	_player.inventory.stable_creatures.append(stored)
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(_player.inventory.tamed_creatures[0].vida.max_value)
	assert_int(stored.vida.current_value).is_equal(stored.vida.max_value)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Descansei um pouco. Todos estão bem, e o tempo passou.")


func test_dorm_rest_spends_one_period() -> void:
	var hub := _hub()
	_dorm_choose(hub, "Descansar")
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)


func test_dorm_save_opens_the_slots_screen_in_save_mode() -> void:
	var hub := _hub()
	_dorm_choose(hub, "Salvar")
	var slots: SaveSlotsUI = hub._save_slots
	assert_bool(is_instance_valid(slots)).is_true()
	assert_bool(slots.is_inside_tree()).is_true()
	assert_int(slots.mode).is_equal(SaveSlotsUI.Mode.SAVE)
	## A tela de slots segura o avatar e as teclas de debug.
	assert_bool(slots.is_in_group(&"blocks_player_movement")).is_true()
	assert_bool(hub._can_open_place()).is_false()
	slots.back_button().pressed.emit()


func test_dorm_cancel_does_nothing() -> void:
	var hub := _hub()
	_dorm_choose(hub, "Cancelar")
	assert_int(_dialogs(hub).size()).is_equal(0)
	assert_bool(is_instance_valid(hub._save_slots)).is_false()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_dock_leaves_for_the_region_with_the_region_arrival() -> void:
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(1)
	assert_array(_calls[0]).is_equal(["TRAVEL.DEPARTING", "res://scenes/region/region.tscn"])
	assert_bool(GameState.travel_arrival == TravelArrival.REGION).is_true()
	assert_int(_player.calendar.last_exploration_day).is_equal(_player.calendar.day)
	## Sair não mexe no relógio.
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_bool(hub._can_open_place()).is_false()


func test_dock_no_answer_stays() -> void:
	var hub := _hub()
	hub._on_dock_dialog_chosen(1)
	hub._on_dock_dialog_chosen(-1)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.last_exploration_day).is_equal(0)


func test_dock_refuses_when_already_explored_today() -> void:
	_player.calendar.last_exploration_day = _player.calendar.day
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(0)
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Já explorei hoje. Amanhã eu saio de novo.")


func test_dock_refuses_with_the_whole_team_fallen_and_keeps_the_day_free() -> void:
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.last_exploration_day).is_equal(0)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Meus monstros estão sem forças. Melhor descansar no dormitório antes de sair.")


func test_fainted_arrival_wakes_in_the_dorm_and_shows_the_notice() -> void:
	var hub := _hub(TravelArrival.SCHOOL_DORM)
	assert_vector(hub.player.position).is_equal(HubScript.cell_to_iso(HubScript.spawn_cell(&"dorm")))
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Desmaiei na exploração e acordei no dormitório. Perdi o resto do dia.")


func test_fainted_notice_waits_for_the_arrival_transition() -> void:
	var transition := _hold_transition()
	var hub := _hub(TravelArrival.SCHOOL_DORM)
	await _frames(3)
	assert_int(_dialogs(hub).size()).is_equal(0)
	_release_transition(transition)
	assert_int(_dialogs(hub).size()).is_equal(1)


func test_dock_arrival_has_no_notice_and_stands_at_the_dock() -> void:
	var hub := _hub(TravelArrival.SCHOOL_DOCK)
	assert_int(_dialogs(hub).size()).is_equal(0)
	assert_vector(hub.player.position).is_equal(HubScript.cell_to_iso(HubScript.spawn_cell(&"dock")))


func test_at_school_is_true_inside_and_false_after_leaving_the_hub() -> void:
	GameState.set_at_school(false)
	var hub := _hub()
	assert_bool(GameState.at_school()).is_true()
	remove_child(hub)
	assert_bool(GameState.at_school()).is_false()
	hub.free()


func test_bag_toggle_follows_the_guards() -> void:
	var hub := _hub()
	assert_bool(hub._can_toggle_bag()).is_true()
	var dialog := OverworldUi.open_choice(hub, "Texto", ["OK"])
	assert_bool(hub._can_toggle_bag()).is_false()
	dialog.cancel()
	assert_bool(hub._can_toggle_bag()).is_true()
	var marker: Node = auto_free(Node.new())
	add_child(marker)
	marker.add_to_group(TransitionScript.GROUP)
	assert_bool(hub._can_toggle_bag()).is_false()
	marker.remove_from_group(TransitionScript.GROUP)
	marker.add_to_group(&"blocks_player_movement")
	assert_bool(hub._can_toggle_bag()).is_false()


func test_pending_week_banner_shows_in_the_hub_after_arriving() -> void:
	GameState.pending_week_banner = 2
	var hub := _hub(TravelArrival.SCHOOL_DOCK)
	assert_int(GameState.pending_week_banner).is_equal(0)
	var found := false
	for child in hub.get_children():
		if child is OverworldUi and child.has_banner():
			found = true
			assert_str(child.banner_subtitle()).is_equal("Semana 2")
	assert_bool(found).is_true()


# --- Beats da história (Story 4.4) ---

func _beat(id: StringName, title_key: String = "STORY.DEMO_PRIMEIRO_AVISO_TITLE", text_key: String = "STORY.DEMO_PRIMEIRO_AVISO_TEXT") -> StoryBeatData:
	var beat := StoryBeatData.new()
	beat.id = id
	beat.day = 2
	beat.period = CalendarState.Period.TARDE
	beat.title_key = title_key
	beat.text_key = text_key
	return beat


func _use_beats(beats: Array[StoryBeatData]) -> void:
	StoryDirector.beats_override = beats


func _expected_beat_text(beat: StoryBeatData) -> String:
	return "%s\n\n%s" % [tr(beat.title_key), tr(beat.text_key)]


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Fecha o diálogo do beat pelo botão e deixa o próximo abrir (no fim do quadro).
func _continue(dialog: ChoiceDialog) -> void:
	dialog.buttons()[0].pressed.emit()
	await _frames(2)


## Transição de chegada controlada pelo teste: só um nó no grupo da transição (o hub
## espera por ele), sem tween nem tempo real. Sai da árvore por `_release_transition`.
func _hold_transition() -> Node:
	var transition: Node = auto_free(Node.new())
	get_tree().root.add_child(transition)
	transition.add_to_group(TransitionScript.GROUP)
	return transition


func _release_transition(transition: Node) -> void:
	get_tree().root.remove_child(transition)


func test_two_pending_beats_play_one_at_a_time_and_only_closing_fires() -> void:
	var first := _beat(&"a_primeiro")
	var second := _beat(&"b_segundo")
	_use_beats([first, second])
	_player.calendar.pending_beats.append_array([&"a_primeiro", &"b_segundo"])
	var hub := _hub()
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(first))
	assert_str(dialogs[0].buttons()[0].text).is_equal("Continuar")
	## Mostrar não é ver: só fechar passa o beat para fired_beats.
	assert_array(_player.calendar.fired_beats).is_empty()
	assert_array(_player.calendar.pending_beats).is_equal([&"a_primeiro", &"b_segundo"])
	await _continue(dialogs[0])
	assert_array(_player.calendar.fired_beats).is_equal([&"a_primeiro"])
	assert_array(_player.calendar.pending_beats).is_equal([&"b_segundo"])
	dialogs = _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(second))
	await _continue(dialogs[0])
	assert_int(_dialogs(hub).size()).is_equal(0)
	assert_bool(is_instance_valid(hub._beat_dialog)).is_false()
	assert_array(_player.calendar.fired_beats).is_equal([&"a_primeiro", &"b_segundo"])
	assert_array(_player.calendar.pending_beats).is_empty()


func test_due_beat_at_school_goes_pending_and_the_dialog_opens_on_the_next_frame() -> void:
	var beat := _beat(&"a_primeiro")
	_use_beats([beat])
	var hub := _hub()
	for i in 4:
		Calendar.advance_period(_player)
	## Dentro da emissão do period_changed nada abre: o diálogo espera o fim do quadro.
	assert_array(_player.calendar.pending_beats).contains_exactly([&"a_primeiro"])
	assert_array(_player.calendar.fired_beats).is_empty()
	assert_int(_dialogs(hub).size()).is_equal(0)
	await _frames(1)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(beat))
	assert_array(_player.calendar.fired_beats).is_empty()
	await _continue(dialogs[0])
	assert_array(_player.calendar.fired_beats).contains_exactly([&"a_primeiro"])
	assert_array(_player.calendar.pending_beats).is_empty()
	assert_int(_dialogs(hub).size()).is_equal(0)


func test_leaving_the_hub_with_the_beat_dialog_open_keeps_it_pending() -> void:
	_use_beats([_beat(&"a_primeiro")])
	_player.calendar.pending_beats.append(&"a_primeiro")
	var hub := _hub()
	assert_int(_dialogs(hub).size()).is_equal(1)
	remove_child(hub)
	assert_array(_player.calendar.pending_beats).contains_exactly([&"a_primeiro"])
	assert_array(_player.calendar.fired_beats).is_empty()
	assert_bool(GameEvents.beat_pending.is_connected(hub._on_game_events_beat_pending)).is_false()
	hub.free()


func test_hub_reconnects_the_beat_signal_when_it_reenters_the_tree() -> void:
	var hub := _hub()
	assert_bool(GameEvents.beat_pending.is_connected(hub._on_game_events_beat_pending)).is_true()
	remove_child(hub)
	assert_bool(GameEvents.beat_pending.is_connected(hub._on_game_events_beat_pending)).is_false()
	add_child(hub)
	assert_bool(GameEvents.beat_pending.is_connected(hub._on_game_events_beat_pending)).is_true()


func test_loaded_player_with_a_pending_beat_sees_it_in_the_hub() -> void:
	var beat := _beat(&"a_primeiro")
	_use_beats([beat])
	_player = SaveSerializer.player_from_dict({"calendar": {"day": 2, "period": 1, "pending_beats": ["a_primeiro"]}})
	## O load de verdade: o save pendente entra pelo player.gd, que registra o jogador.
	var loaded := SaveGameData.new()
	loaded.player_data = _player
	SaveManager.pending_load_data = loaded
	var hub := _hub(TravelArrival.NONE)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(beat))


func test_pending_beat_added_later_without_signal_is_picked_up_by_process() -> void:
	var beat := _beat(&"a_primeiro")
	_use_beats([beat])
	var hub := _hub()
	assert_int(_dialogs(hub).size()).is_equal(0)
	_player.calendar.pending_beats.append(&"a_primeiro")
	await _frames(2)
	assert_int(_dialogs(hub).size()).is_equal(1)


func test_fainted_arrival_shows_the_defeat_notice_before_the_pending_beat() -> void:
	var beat := _beat(&"a_primeiro")
	_use_beats([beat])
	_player.calendar.pending_beats.append(&"a_primeiro")
	var hub := _hub(TravelArrival.SCHOOL_DORM)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Desmaiei na exploração e acordei no dormitório. Perdi o resto do dia.")
	assert_array(_player.calendar.pending_beats).contains_exactly([&"a_primeiro"])
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(2)
	dialogs = _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(beat))
	assert_array(_player.calendar.fired_beats).is_empty()
	await _continue(dialogs[0])
	assert_array(_player.calendar.fired_beats).contains_exactly([&"a_primeiro"])


func test_dock_arrival_shows_the_pending_beat_right_away() -> void:
	var beat := _beat(&"a_primeiro")
	_use_beats([beat])
	_player.calendar.pending_beats.append(&"a_primeiro")
	var hub := _hub(TravelArrival.SCHOOL_DOCK)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(beat))


func test_pending_beat_waits_for_the_arrival_transition() -> void:
	_use_beats([_beat(&"a_primeiro")])
	_player.calendar.pending_beats.append(&"a_primeiro")
	var transition := _hold_transition()
	var hub := _hub(TravelArrival.SCHOOL_DOCK)
	## Vários quadros com a transição no ar (o `_process` re-tenta a cada um): nada abre.
	await _frames(5)
	assert_int(_dialogs(hub).size()).is_equal(0)
	_release_transition(transition)
	assert_int(_dialogs(hub).size()).is_equal(1)


func test_beat_pending_while_another_dialog_is_open_waits_for_it() -> void:
	var beat := _beat(&"a_primeiro")
	_use_beats([beat])
	var hub := _hub()
	var other := OverworldUi.open_choice(hub, "Outro", ["OK"])
	for i in 4:
		Calendar.advance_period(_player)
	await _frames(2)
	assert_int(_dialogs(hub).size()).is_equal(1)
	assert_array(_player.calendar.pending_beats).contains_exactly([&"a_primeiro"])
	other.cancel()
	await _frames(2)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal(_expected_beat_text(beat))


## Cais com punição em curso (Story 4.6): a recusa diz quantos dias faltam (hoje
## só entra na conta se for dia de aula obrigatória), e a cena não troca.
func test_dock_refused_while_detained_keeps_the_scene_and_the_day() -> void:
	_player.calendar.detention_until = _player.calendar.day + 3
	_player.calendar.detention_announced = true
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(0)
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
	assert_int(_player.calendar.last_exploration_day).is_equal(0)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Estou de castigo: o cais fica fechado para mim por mais 3 dias.")


## No último dia da punição a recusa diz que é o último, sem "por mais 1 dias".
func test_dock_refused_on_the_last_detention_day_says_it_is_the_last() -> void:
	_player.calendar.day = 4
	_player.calendar.schedule_week = CalendarRules.week_of(4)
	_player.calendar.detention_until = 4
	_player.calendar.detention_announced = true
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Estou de castigo: hoje é o último dia com o cais fechado.")


## Punição acabou e a criatura ainda não voltou: o cais pede a criatura.
func test_dock_refused_while_waiting_for_the_creature() -> void:
	_player.calendar.day = 5
	_player.calendar.detention_until = 4
	_player.calendar.detention_announced = true
	_player.inventory.seized_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.last_exploration_day).is_equal(0)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Preciso buscar minha criatura na escola antes de sair.")
