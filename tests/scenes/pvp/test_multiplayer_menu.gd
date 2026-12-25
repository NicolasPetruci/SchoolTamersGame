extends GdUnitTestSuite
## Stories 8.1 e 8.2: a tela do PvP nos vários estados, com o Steam falso. Também cobre o
## NetworkManager ligando o peer das salas ao `multiplayer`.

const MenuScene := preload("res://scenes/multiplayer_menu/multiplayer_menu.tscn")
const Service := preload("res://systems/net/steam_service.gd")
const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const DIR := "user://test_saves_pvp_menu"
const ROOM := 500
const MY_ROOM := 900

var fake: FakeSteam
var menu: Control
var scenes: Array[String] = []
var _real_saves: SaveService


func before_test() -> void:
	_clear_dir()
	_real_saves = SaveManager.service
	SaveManager.service = SaveService.new(DIR)
	var player := PlayerData.new()
	player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"slime"))
	player.ranked.league = &"ouro"
	player.ranked.points = 42
	player.ranked.streak = 2
	SaveManager.service.write(1, player, Vector2.ZERO)
	fake = FakeSteam.new()
	NetworkManager.use_steam_service(fake.service())
	scenes = []
	menu = null


func after_test() -> void:
	if is_instance_valid(menu):
		menu.free()
	NetworkManager.disconnect_game()
	NetworkManager.use_steam_service(Service.new())
	SaveManager.service = _real_saves
	GameState.pvp_team = {}
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])


func _open(local: bool = true) -> void:
	menu = MenuScene.instantiate()
	menu.local_tools = local
	menu.scene_runner = func(path: String) -> void: scenes.append(path)
	add_child(menu)


func _focused() -> Control:
	return menu.get_viewport().gui_get_focus_owner()


func _cancel_key() -> void:
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	menu.get_viewport().push_input(event)


## Procura sem achar ninguém: fica hospedando.
func _hosting() -> void:
	_open()
	menu._search_button.pressed.emit()
	fake.lobby_match_list.emit([])
	fake.lobby_created.emit(1, MY_ROOM)


## Procura que acha a sala ROOM e entra nela.
func _joining() -> void:
	_open()
	fake.add_lobby(ROOM, "ouro")
	menu._search_button.pressed.emit()
	fake.lobby_match_list.emit([ROOM])


func test_shows_the_ranking_of_the_save() -> void:
	_open()
	assert_str(menu._league_label.text).is_equal("Liga: Ouro")
	assert_str(menu._points_label.text).is_equal("Pontos: 42")
	assert_str(menu._streak_label.text).is_equal("Vitórias seguidas: 2")
	assert_object(_focused()).is_same(menu._search_button)


func test_without_steam_says_why_and_retries() -> void:
	fake.init_status = 2
	_open()
	assert_str(menu._status_label.text).is_equal("O Steam está fechado. Abra o Steam, entre na sua conta e tente de novo.")
	assert_bool(menu._search_button.visible).is_false()
	assert_bool(menu._retry_button.visible).is_true()
	assert_object(_focused()).is_same(menu._retry_button)
	## Trocar de save não apaga o aviso.
	menu._slot_buttons[1].pressed.emit()
	assert_str(menu._status_label.text).starts_with("O Steam está fechado")
	fake.init_status = 0
	menu._retry_button.pressed.emit()
	assert_bool(menu._retry_button.visible).is_false()
	assert_bool(menu._search_button.visible).is_true()
	assert_object(_focused()).is_same(menu._search_button)


func test_focus_ring_goes_around_and_skips_disabled_and_hidden() -> void:
	_open()
	var ring: Array[Button] = menu._focus_ring()
	assert_object(ring[0]).is_same(menu._slot_buttons[1])
	assert_array(ring).not_contains([menu._slot_buttons[2], menu._cancel_button, menu._retry_button])
	assert_object(ring[0].get_node(ring[0].focus_neighbor_top)).is_same(menu._back_button)
	assert_object(menu._back_button.get_node(menu._back_button.focus_next)).is_same(ring[0])


func test_search_shows_time_and_neighbor_leagues() -> void:
	_hosting()
	assert_object(_focused()).is_same(menu._cancel_button)
	assert_bool(menu._search_button.visible).is_false()
	assert_bool(menu._slot_buttons[1].disabled).is_true()
	assert_str(fake.lobbies[MY_ROOM].data.league).is_equal("ouro")
	menu._process(5.0)
	assert_str(menu._status_label.text).is_equal("Procurando oponente... 0:05")
	menu._process(60.0)
	assert_str(menu._status_label.text).is_equal("Procurando oponente... 1:05\nAgora aceitando também ligas vizinhas.")


func test_cancel_leaves_no_room_and_returns_the_focus() -> void:
	_hosting()
	_cancel_key()
	assert_array(scenes).is_empty()
	assert_array(fake.left).contains([MY_ROOM])
	assert_bool(NetworkManager.is_host).is_false()
	assert_object(menu.multiplayer.multiplayer_peer).is_null()
	assert_bool(menu.matchmaker.active).is_false()
	assert_object(_focused()).is_same(menu._search_button)
	assert_str(menu._status_label.text).is_equal("")
	## A resposta atrasada de uma sala pedida é largada.
	menu._search_button.pressed.emit()
	fake.lobby_match_list.emit([])
	menu._cancel_button.pressed.emit()
	fake.left.clear()
	fake.lobby_created.emit(1, MY_ROOM + 1)
	assert_array(fake.left).contains_exactly([MY_ROOM + 1])


func test_hosting_until_a_player_connects() -> void:
	_hosting()
	assert_bool(NetworkManager.is_host).is_true()
	assert_object(menu.multiplayer.multiplayer_peer).is_same(fake.peers[0])
	menu.multiplayer.peer_connected.emit(2)
	assert_bool(fake.joinable[MY_ROOM]).is_false()
	assert_bool(menu.matchmaker.active).is_false()
	assert_array(scenes).is_equal(["res://scenes/pvp/pvp_match.tscn"])


func test_joining_opens_the_match() -> void:
	_joining()
	menu._process(1.0)
	assert_str(menu._status_label.text).is_equal("Oponente encontrado. Conectando... 0:01")
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	assert_bool(NetworkManager.is_host).is_false()
	menu.multiplayer.connected_to_server.emit()
	assert_array(scenes).is_equal(["res://scenes/pvp/pvp_match.tscn"])


func test_full_room_and_connection_failure_keep_searching_without_error() -> void:
	_joining()
	fake.lobby_joined.emit(ROOM, 0, false, 4)
	assert_bool(menu.matchmaker.active).is_true()
	menu._process(1.0)
	assert_str(menu._status_label.text).is_equal("Procurando oponente... 0:01")
	menu._process(35.0)
	fake.lobby_match_list.emit([ROOM])
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	menu.multiplayer.connection_failed.emit()
	menu._process(0.1)
	assert_str(menu._status_label.text).starts_with("Procurando oponente...")
	assert_bool(menu._cancel_button.visible).is_true()
	assert_object(menu.multiplayer.multiplayer_peer).is_null()


func test_steam_closing_during_the_search_is_reported() -> void:
	_hosting()
	fake.running = false
	fake.init_status = 2
	menu._process(6.0)
	assert_str(menu._status_label.text).starts_with("O Steam está fechado")
	assert_bool(menu._retry_button.visible).is_true()
	assert_object(menu.multiplayer.multiplayer_peer).is_null()


func test_back_and_ui_cancel_leave_the_room() -> void:
	_open()
	_cancel_key()
	assert_array(scenes).is_equal(["res://scenes/main_menu/main_menu.tscn"])
	menu._search_button.pressed.emit()
	fake.lobby_match_list.emit([])
	fake.lobby_created.emit(1, MY_ROOM)
	menu._back_button.pressed.emit()
	assert_array(fake.left).contains([MY_ROOM])


func test_server_disconnect_leaves_the_room() -> void:
	_joining()
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	menu.multiplayer.connected_to_server.emit()
	menu.multiplayer.server_disconnected.emit()
	assert_array(fake.left).contains_exactly([ROOM])


func test_without_a_team_nothing_is_searched() -> void:
	SaveManager.service = SaveService.new(DIR + "_vazio")
	_open()
	menu._search_button.pressed.emit()
	assert_int(fake.list_requests).is_equal(0)
	assert_str(menu._status_label.text).is_equal("Para jogar, escolha um save com pelo menos uma criatura no time.")
	assert_str(menu._league_label.text).is_equal("Liga: Ferro")


func test_local_test_only_in_debug() -> void:
	_open(false)
	assert_bool(menu._local_row.visible).is_false()
	assert_array(menu._focus_ring()).not_contains([menu._local_host_button])


func test_opening_the_screen_retries_the_pending_score_of_the_chosen_save() -> void:
	var ranked := SaveManager.ranked_of(1)
	ranked.upload_pending = true
	SaveManager.save_ranked(1, ranked)
	_open()
	assert_int(GameState.pvp_slot).is_equal(1)
	fake.leaderboard_find_result.emit(77, 1)
	assert_array(fake.uploads).is_equal([[2000042, false, 77]])
	fake.leaderboard_score_uploaded.emit(true, 77, {})
	assert_bool(SaveManager.ranked_of(1).upload_pending).is_false()
