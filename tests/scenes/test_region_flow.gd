extends GdUnitTestSuite
## Mapa de exploração do main.gd (main.tscn: multiplayer e fumaças; a região da
## 5.1 o herda). Os handlers da volta, da derrota e das guardas de luta/bolsa,
## com a cena instanciada na árvore (como as
## fumaças) e a troca de cena injetada (`travel_runner`). Textos em pt-BR fixos.

const MainScene := preload("res://scenes/main/main.tscn")
const TransitionScript := preload("res://scenes/common/travel_transition.gd")
const HUB_SCENE := "res://scenes/school/school_hub.tscn"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	## O padrão do Godot é um OfflineMultiplayerPeer, que o main.gd leria como
	## "multiplayer ativo" (o menu e as fumaças zeram o peer para jogar solo).
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_calls = []
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


func _main() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.REGION
	var main: Node2D = auto_free(MainScene.instantiate())
	main.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(main)
	return main


func _open_dialog(parent: Node) -> ChoiceDialog:
	var dialog := ChoiceDialog.new()
	parent.add_child(dialog)
	dialog.open("Texto", ["OK"])
	return dialog


func test_region_always_marks_not_at_school() -> void:
	GameState.set_at_school(true)
	_main()
	assert_bool(GameState.at_school()).is_false()


func test_return_confirmed_comes_back_and_asks_for_the_hub_at_the_dock() -> void:
	_player.calendar.last_exploration_day = 1
	var main := _main()
	main._on_return_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(1)
	assert_array(_calls[0]).is_equal(["TRAVEL.ARRIVING", HUB_SCENE])
	assert_bool(GameState.travel_arrival == TravelArrival.SCHOOL_DOCK).is_true()
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.NOITE)


func test_return_refused_or_cancelled_does_nothing() -> void:
	var main := _main()
	main._on_return_dialog_chosen(1)
	main._on_return_dialog_chosen(-1)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_return_answer_during_a_fight_is_ignored() -> void:
	var main := _main()
	main.in_combat = true
	main._on_return_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()


func test_return_twice_travels_once() -> void:
	var main := _main()
	main._on_return_dialog_chosen(0)
	main._on_return_dialog_chosen(0)
	assert_int(_calls.size()).is_equal(1)


func test_faint_heals_wakes_next_morning_and_asks_for_the_hub_at_the_dorm() -> void:
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	_player.calendar.period = CalendarState.Period.TARDE
	var main := _main()
	main._faint()
	assert_int(_calls.size()).is_equal(1)
	assert_array(_calls[0]).is_equal(["TRAVEL.WAKING", HUB_SCENE])
	assert_bool(GameState.travel_arrival == TravelArrival.SCHOOL_DORM).is_true()
	assert_int(_player.calendar.day).is_equal(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(_player.inventory.tamed_creatures[0].vida.max_value)


func test_week_flip_on_the_way_back_is_kept_for_the_hub() -> void:
	_player.calendar.day = 7
	_player.calendar.period = CalendarState.Period.TARDE
	var main := _main()
	main._on_return_dialog_chosen(0)
	assert_int(_player.calendar.day).is_equal(8)
	assert_int(GameState.pending_week_banner).is_equal(2)
	assert_bool(main._overworld_ui.has_banner()).is_false()


func test_week_flip_on_the_faint_is_kept_for_the_hub() -> void:
	_player.calendar.day = 7
	_player.calendar.period = CalendarState.Period.NOITE
	var main := _main()
	main._faint()
	assert_int(GameState.pending_week_banner).is_equal(2)
	assert_bool(main._overworld_ui.has_banner()).is_false()


func test_wild_bump_with_a_dialog_open_does_not_start_a_fight() -> void:
	var main := _main()
	var dialog := _open_dialog(main)
	main._on_wild_monster_bumped(main.wild_monsters[0])
	assert_bool(main.in_combat).is_false()
	assert_bool(dialog.is_open()).is_true()
	dialog.cancel()


func test_wild_bump_while_traveling_does_not_start_a_fight() -> void:
	var main := _main()
	main._on_return_dialog_chosen(0)
	main._on_wild_monster_bumped(main.wild_monsters[0])
	assert_bool(main.in_combat).is_false()


func test_debug_fight_with_a_dialog_open_or_traveling_does_not_start() -> void:
	var main := _main()
	var dialog := _open_dialog(main)
	main._start_debug_combat()
	assert_bool(main.in_combat).is_false()
	dialog.cancel()
	main._on_return_dialog_chosen(0)
	main._start_debug_combat()
	assert_bool(main.in_combat).is_false()


func test_entering_a_fight_closes_an_open_dialog_as_cancelled() -> void:
	var main := _main()
	var picked: Array[int] = []
	var dialog := _open_dialog(main)
	dialog.chosen.connect(func(index: int) -> void: picked.append(index))
	main._enter_combat()
	assert_array(picked).is_equal([-1])
	assert_bool(OverworldUi.dialog_open(get_tree())).is_false()


func test_bag_toggle_follows_the_guards() -> void:
	var main := _main()
	assert_bool(main._can_toggle_bag()).is_true()
	var dialog := _open_dialog(main)
	assert_bool(main._can_toggle_bag()).is_false()
	dialog.cancel()
	assert_bool(main._can_toggle_bag()).is_true()
	var marker: Node = auto_free(Node.new())
	add_child(marker)
	marker.add_to_group(TransitionScript.GROUP)
	assert_bool(main._can_toggle_bag()).is_false()
	marker.remove_from_group(TransitionScript.GROUP)
	main._on_return_dialog_chosen(0)
	assert_bool(main._can_toggle_bag()).is_false()
