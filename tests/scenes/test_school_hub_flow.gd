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


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_calls = []
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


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


func test_dorm_rest_heals_the_team_and_the_stable() -> void:
	var stored := CreatureFactory.from_species(&"serpente_basilisco")
	stored.vida.current_value = 1
	_player.inventory.stable_creatures.append(stored)
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	var hub := _hub()
	hub._on_dorm_dialog_chosen(0)
	assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(_player.inventory.tamed_creatures[0].vida.max_value)
	assert_int(stored.vida.current_value).is_equal(stored.vida.max_value)
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).is_equal("Descansei. Todas as criaturas estão bem.")


func test_dorm_rest_does_not_spend_a_period() -> void:
	var hub := _hub()
	hub._on_dorm_dialog_chosen(0)
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_dorm_save_opens_the_slots_screen_in_save_mode() -> void:
	var hub := _hub()
	hub._on_dorm_dialog_chosen(1)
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
	hub._on_dorm_dialog_chosen(2)
	assert_int(_dialogs(hub).size()).is_equal(0)
	assert_bool(is_instance_valid(hub._save_slots)).is_false()


func test_dock_leaves_for_the_region_with_the_region_arrival() -> void:
	var hub := _hub()
	hub._on_dock_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(1)
	assert_array(_calls[0]).is_equal(["TRAVEL.DEPARTING", "res://scenes/main/main.tscn"])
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
	var transition: TravelTransition = auto_free(TransitionScript.new())
	get_tree().root.add_child(transition)
	transition.start("TRAVEL.WAKING", func() -> void: pass, 50.0)
	var hub := _hub(TravelArrival.SCHOOL_DORM)
	assert_int(_dialogs(hub).size()).is_equal(0)
	await await_millis(400)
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
