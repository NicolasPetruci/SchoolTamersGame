extends GdUnitTestSuite
## O Espaço abre o Caderno na Bolsa (Story 4.8, T5): no solo (hub e região) `toggle_bag` abre
## o Caderno direto na aba Bolsa, com as mesmas guardas do Tab; com ele aberto o Espaço
## fecha. A bolsa antiga só alterna onde o Caderno não existe (multiplayer).

const HubScene := preload("res://scenes/school/school_hub.tscn")
const MainScene := preload("res://scenes/main/main.tscn")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous_tab := 0
var _previous_cursors: Dictionary = {}
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_tab = GameState.notebook_tab
	_previous_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_tab = 0
	GameState.notebook_cursors = {}
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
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


func _space(map: Node) -> void:
	map.get_viewport().push_input(_action(&"toggle_bag"))


func test_hub_space_opens_the_notebook_on_the_bag_tab_and_closes_it_again() -> void:
	var hub := _hub()
	_space(hub)
	assert_bool(hub.notebook_ui.is_open()).is_true()
	assert_int(hub.notebook_ui.current_tab()).is_equal(1)
	assert_bool(hub.bag_ui.visible).is_false()
	_space(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	assert_bool(hub.bag_ui.visible).is_false()


func test_hub_space_after_the_unhandled_pass_does_not_open_the_old_bag() -> void:
	var hub := _hub()
	hub.get_viewport().push_unhandled_input(_action(&"toggle_bag"))
	assert_bool(hub.bag_ui.visible).is_false()


func test_hub_space_follows_the_notebook_guards() -> void:
	var hub := _hub()
	hub._traveling = true
	_space(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub._traveling = false
	hub._lesson_flow._busy = true
	_space(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	hub._lesson_flow._busy = false
	hub._overworld_ui._show_banner(2)
	_space(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	assert_bool(hub.bag_ui.visible).is_false()


func test_hub_space_does_not_open_over_a_dialog() -> void:
	var hub := _hub()
	var dialog := OverworldUi.open_choice(hub, "Texto", ["OK"])
	_space(hub)
	assert_bool(hub.notebook_ui.is_open()).is_false()
	dialog.cancel()


func test_region_space_opens_the_notebook_on_the_bag_tab_and_closes_it_again() -> void:
	var main := _main()
	_space(main)
	assert_bool(main.notebook_ui.is_open()).is_true()
	assert_int(main.notebook_ui.current_tab()).is_equal(1)
	assert_bool(main.bag_ui.visible).is_false()
	_space(main)
	assert_bool(main.notebook_ui.is_open()).is_false()


func test_region_space_follows_the_notebook_guards() -> void:
	var main := _main()
	main.in_combat = true
	_space(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	main.in_combat = false
	main._traveling = true
	_space(main)
	assert_bool(main.notebook_ui.is_open()).is_false()
	main._traveling = false
	assert_bool(main.bag_ui.visible).is_false()


func test_region_solo_never_opens_the_old_bag_with_space() -> void:
	var main := _main()
	main.get_viewport().push_unhandled_input(_action(&"toggle_bag"))
	assert_bool(main.bag_ui.visible).is_false()


func test_region_without_the_notebook_the_old_bag_still_toggles() -> void:
	var main := _main()
	main.notebook_ui.queue_free()
	main.notebook_ui = null
	main.get_viewport().push_unhandled_input(_action(&"toggle_bag"))
	assert_bool(main.bag_ui.visible).is_true()
	main.get_viewport().push_unhandled_input(_action(&"toggle_bag"))
	assert_bool(main.bag_ui.visible).is_false()
