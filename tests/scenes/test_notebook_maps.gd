extends GdUnitTestSuite
## O Caderno ligado ao hub e à região (Story 4.7, T4/T5): Tab abre só com o mapa livre,
## nada abre por cima dele (bolsa, lugares, debug, fila de avisos), a aba lembrada
## sobrevive à troca de mapa, e na região o mundo para e volta (ou fica parado para o
## combate que começa com o Caderno aberto). A tecla de abrir chega ao `_input` dos mapas
## (a Tab física também é o ui_focus_next, que a GUI comeria antes do `_unhandled_input`),
## por isso entra por push_input; os atalhos de debug seguem no _unhandled_input.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const MainScene := preload("res://scenes/main/main.tscn")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous_beats: Variant = null
var _previous_tab := 0
var _previous_cursors: Dictionary = {}
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	_previous_tab = GameState.notebook_tab
	_previous_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_tab = 0
	GameState.notebook_cursors = {}
	## O padrão do Godot é um OfflineMultiplayerPeer, que o main.gd leria como multiplayer.
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	## Grade neutra (sem aulas nem evento sorteado).
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	GameState.notebook_tab = _previous_tab
	GameState.notebook_cursors = _previous_cursors
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


func _hub() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _main() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.REGION
	var main: Node2D = auto_free(MainScene.instantiate())
	main.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(main)
	return main


func _action(action: StringName, pressed: bool = true) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func _tab_key(echo: bool = false) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.keycode = KEY_TAB
	key.pressed = true
	key.echo = echo
	return key


## O Tab que chega ao mapa pelo caminho completo (_input, GUI, _unhandled_input).
func _press_tab(map: Node, echo: bool = false) -> void:
	if echo:
		map.get_viewport().push_input(_tab_key(true))
		return
	map.get_viewport().push_input(_action(&"open_notebook"))


## Um botão visível com o foco, como o de qualquer tela por baixo: a GUI come a Tab física
## (ui_focus_next) quando ela não é tratada antes.
func _focused_button() -> Button:
	var button: Button = auto_free(Button.new())
	add_child(button)
	button.grab_focus()
	return button


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _open_dialogs() -> Array[ChoiceDialog]:
	var out: Array[ChoiceDialog] = []
	for node in get_tree().get_nodes_in_group(&"overworld_dialog"):
		if not node.is_queued_for_deletion():
			out.append(node)
	return out


# --- Guarda comum ---

func test_notebook_allowed_follows_dialog_and_movement_blockers() -> void:
	assert_bool(OverworldUi.notebook_allowed(get_tree())).is_true()
	var marker: Node = auto_free(Node.new())
	add_child(marker)
	marker.add_to_group(&"blocks_player_movement")
	assert_bool(OverworldUi.notebook_allowed(get_tree())).is_false()
	marker.remove_from_group(&"blocks_player_movement")
	var dialog := OverworldUi.open_choice(self, "Texto", ["OK"])
	assert_bool(OverworldUi.notebook_allowed(get_tree())).is_false()
	dialog.cancel()


# --- Hub ---

func test_hub_tab_opens_and_closes_the_notebook() -> void:
	var hub := _hub()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_true()
	assert_int(hub.notebook_ui.layer).is_equal(12)
	hub.get_viewport().push_input(_action(&"open_notebook"))
	assert_bool(hub.notebook_ui.is_open()).is_false()


func test_hub_real_tab_key_opens_even_with_a_focused_button() -> void:
	var hub := _hub()
	var button := _focused_button()
	assert_object(hub.get_viewport().gui_get_focus_owner()).is_same(button)
	hub.get_viewport().push_input(_tab_key())
	assert_bool(hub.notebook_ui.is_open()).is_true()
	## Com ele aberto, a mesma Tab fecha e o mapa não a reabre no mesmo evento.
	hub.get_viewport().push_input(_tab_key())
	assert_bool(hub.notebook_ui.is_open()).is_false()


func test_hub_tab_echo_does_not_open() -> void:
	var hub := _hub()
	_press_tab(hub, true)
	assert_bool(hub.notebook_ui.is_open()).is_false()


func test_hub_blocked_by_dialog() -> void:
	var hub := _hub()
	var dialog := OverworldUi.open_choice(hub, "Texto", ["OK"])
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	dialog.cancel()


func test_hub_blocked_by_week_banner() -> void:
	var hub := _hub()
	hub._overworld_ui._show_banner(2)
	assert_bool(hub._overworld_ui.has_banner()).is_true()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()


func test_hub_blocked_by_open_bag() -> void:
	var hub := _hub()
	hub.bag_ui.toggle()
	assert_bool(hub.bag_ui.visible).is_true()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()


func test_hub_blocked_by_open_station() -> void:
	var hub := _hub()
	hub.incubator_ui.open(_player)
	assert_bool(hub.incubator_ui.is_open()).is_true()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub.incubator_ui.close()


func test_hub_blocked_by_pending_creature_choice() -> void:
	var hub := _hub()
	_player.calendar.detention_until = 1
	_player.calendar.day = 2
	assert_bool(hub._must_choose_creature()).is_true()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()


func test_hub_blocked_by_busy_lesson_flow() -> void:
	var hub := _hub()
	hub._lesson_flow._busy = true
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub._lesson_flow._busy = false


func test_hub_blocked_while_traveling_and_with_save_slots() -> void:
	var hub := _hub()
	hub._traveling = true
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub._traveling = false
	hub._on_place_open_requested(&"dorm")
	var dialogs := _open_dialogs()
	for button in dialogs[0].buttons():
		if button.text == "Salvar":
			button.pressed.emit()
	assert_bool(hub._save_slots_open()).is_true()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub._save_slots.back_button().pressed.emit()


func test_hub_space_does_not_open_the_bag_with_the_notebook_open() -> void:
	var hub := _hub()
	_press_tab(hub)
	hub.get_viewport().push_unhandled_input(_action(&"toggle_bag"))
	assert_bool(hub.bag_ui.visible).is_false()
	assert_bool(hub._can_toggle_bag()).is_false()


func test_hub_places_do_not_open_with_the_notebook_open() -> void:
	var hub := _hub()
	_press_tab(hub)
	assert_bool(hub._can_open_place()).is_false()
	hub._on_place_open_requested(&"dorm")
	assert_int(_open_dialogs().size()).is_equal(0)
	hub._on_place_open_requested(&"incubators")
	assert_bool(hub.incubator_ui.is_open()).is_false()
	for child in hub.get_children():
		if child is StaticBody2D and child.has_method("_allowed"):
			assert_bool(child._allowed()).is_false()


func test_hub_debug_keys_do_nothing_with_the_notebook_open() -> void:
	var hub := _hub()
	_press_tab(hub)
	var day := _player.calendar.day
	var period := _player.calendar.period
	hub.get_viewport().push_unhandled_input(_action(&"debug_day_next"))
	hub.get_viewport().push_unhandled_input(_action(&"debug_period_next"))
	hub.get_viewport().push_unhandled_input(_action(&"debug_give_egg"))
	hub.get_viewport().push_unhandled_input(_action(&"debug_give_adornment"))
	assert_int(_player.calendar.day).is_equal(day)
	assert_int(_player.calendar.period).is_equal(period)
	assert_int(_open_dialogs().size()).is_equal(0)


func _joy_button(index: JoyButton, pressed: bool = true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	return event


func test_hub_interact_and_intervene_are_consumed_by_the_notebook() -> void:
	var hub := _hub()
	var opened := [0]
	for child in hub.get_children():
		if child is StaticBody2D and child.has_signal("open_requested"):
			child.open_requested.connect(func() -> void: opened[0] += 1)
			hub.player.global_position = child.global_position
	_press_tab(hub)
	for index in [JOY_BUTTON_X, JOY_BUTTON_Y]:
		hub.get_viewport().push_input(_joy_button(index))
		assert_bool(hub.get_viewport().is_input_handled()).is_true()
	assert_int(opened[0]).is_equal(0)
	assert_bool(hub.incubator_ui.is_open()).is_false()
	assert_int(_open_dialogs().size()).is_equal(0)
	assert_bool(hub.notebook_ui.is_open()).is_true()


func test_hub_blocked_by_a_pending_queue() -> void:
	var hub := _hub()
	hub._pending_notice_key = "DORM.RESTED"
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub._pending_notice_key = ""
	_player.calendar.warnings = 3
	_player.calendar.warnings_seen = 0
	assert_bool(hub._has_queue_work(_player)).is_true()
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	_player.calendar.warnings_seen = 3
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_true()


func test_hub_queue_waits_for_the_notebook_to_close() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"a_primeiro"
	beat.day = 1
	beat.period = CalendarState.Period.MANHA
	beat.title_key = "STORY.DEMO_PRIMEIRO_AVISO_TITLE"
	beat.text_key = "STORY.DEMO_PRIMEIRO_AVISO_TEXT"
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	var hub := _hub()
	await _frames(3)
	_press_tab(hub)
	assert_bool(hub.notebook_ui.is_open()).is_true()
	_player.calendar.pending_beats.append(&"a_primeiro")
	hub._advance_queue()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(0)
	hub.notebook_ui.close()
	await _frames(3)
	assert_int(_open_dialogs().size()).is_equal(1)
	_open_dialogs()[0].cancel()


# --- Região ---

func test_region_tab_opens_and_freezes_the_world_then_restores_it() -> void:
	var main := _main()
	var monster: CharacterBody2D = main.wild_monsters[0]
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_true()
	assert_bool(main.player.is_physics_processing()).is_false()
	assert_bool(monster.is_physics_processing()).is_false()
	assert_bool(main.wild_spawn_timer.paused).is_true()
	main.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(main.notebook_ui.is_open()).is_false()
	assert_bool(main.player.is_physics_processing()).is_true()
	assert_bool(monster.is_physics_processing()).is_true()
	assert_bool(main.wild_spawn_timer.paused).is_false()


func test_region_blocked_by_dialog_bag_banner_travel_and_combat() -> void:
	var main := _main()
	var dialog := OverworldUi.open_choice(main, "Texto", ["OK"])
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	dialog.cancel()
	main.bag_ui.toggle()
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	main.bag_ui.close()
	main._overworld_ui._show_banner(2)
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	main._overworld_ui._week_banner.queue_free()
	main._traveling = true
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	main._traveling = false
	main.in_combat = true
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	main.in_combat = false


func test_region_real_tab_key_opens_even_with_a_focused_button() -> void:
	var main := _main()
	_focused_button()
	main.get_viewport().push_input(_tab_key())
	assert_bool(main.notebook_ui.is_open()).is_true()
	main.get_viewport().push_input(_tab_key())
	assert_bool(main.notebook_ui.is_open()).is_false()


func test_region_space_and_debug_keys_do_nothing_with_the_notebook_open() -> void:
	var main := _main()
	_press_tab(main)
	main.get_viewport().push_unhandled_input(_action(&"toggle_bag"))
	assert_bool(main.bag_ui.visible).is_false()
	main.get_viewport().push_unhandled_input(_action(&"debug_combat"))
	assert_bool(main.in_combat).is_false()


func test_region_combat_started_with_the_notebook_open_closes_it_and_keeps_the_world_frozen() -> void:
	var main := _main()
	var monster: CharacterBody2D = main.wild_monsters[0]
	_press_tab(main)
	main._enter_combat()
	assert_bool(main.notebook_ui.is_open()).is_false()
	assert_bool(main.in_combat).is_true()
	assert_bool(main.player.is_physics_processing()).is_false()
	assert_bool(monster.is_physics_processing()).is_false()
	assert_bool(main.wild_spawn_timer.paused).is_true()
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()


func test_region_closing_during_combat_does_not_unfreeze_the_world() -> void:
	var main := _main()
	var monster: CharacterBody2D = main.wild_monsters[0]
	_press_tab(main)
	main.in_combat = true
	main.notebook_ui.close()
	assert_bool(main.player.is_physics_processing()).is_false()
	assert_bool(monster.is_physics_processing()).is_false()
	assert_bool(main.wild_spawn_timer.paused).is_true()
	main.in_combat = false


func test_region_does_not_open_in_multiplayer() -> void:
	var main := _main()
	get_tree().get_multiplayer().multiplayer_peer = OfflineMultiplayerPeer.new()
	assert_bool(main._is_multiplayer_active()).is_true()
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	get_tree().get_multiplayer().multiplayer_peer = null


func test_region_without_notebook_in_multiplayer_start() -> void:
	get_tree().get_multiplayer().multiplayer_peer = OfflineMultiplayerPeer.new()
	var main := _main()
	assert_object(main.notebook_ui).is_null()
	_press_tab(main)
	get_tree().get_multiplayer().multiplayer_peer = null


# --- Entre mapas ---

func test_remembered_tab_survives_leaving_the_hub_for_the_region() -> void:
	var hub := _hub()
	_press_tab(hub)
	hub.notebook_ui.select_tab(5)
	hub.notebook_ui.close()
	hub.queue_free()
	await _frames(2)
	var main := _main()
	_press_tab(main)
	assert_bool(main.notebook_ui.is_open()).is_true()
	assert_int(main.notebook_ui.current_tab()).is_equal(5)
	assert_str(main.notebook_ui.title_text()).is_equal("Missões")
