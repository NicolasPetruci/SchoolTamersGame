extends GdUnitTestSuite
## Story 8.1: a tela do PvP nos vários estados, com o Steam falso. Também cobre o
## NetworkManager ligando o peer das salas ao `multiplayer`.

const MenuScene := preload("res://scenes/multiplayer_menu/multiplayer_menu.tscn")
const Service := preload("res://systems/net/steam_service.gd")
const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const DIR := "user://test_saves_pvp_menu"
const ROOM := 500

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
	GameState.pvp_team = []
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


func _open_with_rooms() -> void:
	_open()
	fake.add_lobby(ROOM, "Bia")
	fake.lobby_match_list.emit([ROOM])


func _focused() -> Control:
	return menu.get_viewport().gui_get_focus_owner()


func _cancel_key() -> void:
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	menu.get_viewport().push_input(event)


func test_without_steam_says_why_and_retries() -> void:
	fake.init_status = 2
	_open()
	assert_str(menu._status_label.text).is_equal("O Steam está fechado. Abra o Steam, entre na sua conta e tente de novo.")
	assert_bool(menu._create_button.disabled).is_true()
	assert_bool(menu._retry_button.visible).is_true()
	assert_object(_focused()).is_same(menu._retry_button)
	## Trocar de save não apaga o aviso.
	menu._slot_buttons[1].pressed.emit()
	assert_str(menu._status_label.text).starts_with("O Steam está fechado")
	fake.init_status = 0
	menu._retry_button.pressed.emit()
	assert_bool(menu._retry_button.visible).is_false()
	assert_str(menu._status_label.text).is_equal("Procurando salas...")


func test_empty_list_and_initial_focus() -> void:
	_open()
	assert_bool(menu._cancel_button.visible).is_true()
	fake.lobby_match_list.emit([])
	assert_bool(menu._empty_label.visible).is_true()
	assert_str(menu._empty_label.text).is_equal("Nenhuma sala aberta. Crie a sua ou atualize a lista.")
	assert_bool(menu._cancel_button.visible).is_false()
	assert_object(_focused()).is_same(menu._create_button)


func test_focus_ring_goes_around_and_skips_disabled_and_hidden() -> void:
	_open_with_rooms()
	var ring: Array[Button] = menu._focus_ring()
	assert_object(ring[0]).is_same(menu._slot_buttons[1])
	assert_array(ring).not_contains([menu._slot_buttons[2], menu._cancel_button, menu._retry_button])
	assert_object(ring[0].get_node(ring[0].focus_neighbor_top)).is_same(menu._back_button)
	assert_object(menu._back_button.get_node(menu._back_button.focus_next)).is_same(ring[0])


func test_refresh_keeps_the_focus() -> void:
	_open_with_rooms()
	menu._refresh_button.grab_focus()
	menu._refresh_button.pressed.emit()
	assert_object(_focused()).is_same(menu._cancel_button)
	fake.lobby_match_list.emit([ROOM])
	assert_object(_focused()).is_same(menu._refresh_button)
	assert_int(menu._room_buttons.size()).is_equal(1)


func test_room_name_is_plain_text() -> void:
	_open()
	fake.add_lobby(ROOM, "MULTI.CANCEL[b]")
	fake.add_lobby(ROOM + 1, "\n")
	fake.lobby_match_list.emit([ROOM, ROOM + 1])
	assert_str(menu._room_buttons[0].text).is_equal("Entrar na sala de MULTI.CANCEL[b]")
	assert_int(menu._room_buttons[0].auto_translate_mode).is_equal(Node.AUTO_TRANSLATE_MODE_DISABLED)
	assert_str(menu._room_buttons[1].text).is_equal("Entrar na sala de outro jogador")


func test_create_wait_cancel_and_late_answer() -> void:
	_open_with_rooms()
	menu._create_button.grab_focus()
	menu._create_button.pressed.emit()
	assert_str(menu._status_label.text).is_equal("Criando a sala...")
	assert_bool(menu._create_button.disabled).is_true()
	assert_bool(menu._room_buttons[0].disabled).is_true()
	assert_object(_focused()).is_same(menu._cancel_button)
	_cancel_key()
	assert_array(scenes).is_empty()
	assert_object(_focused()).is_same(menu._create_button)
	fake.lobby_created.emit(1, ROOM + 1)
	assert_array(fake.left).contains_exactly([ROOM + 1])
	assert_bool(NetworkManager.is_host).is_false()


func test_hosting_until_a_player_connects() -> void:
	_open_with_rooms()
	menu._create_button.pressed.emit()
	fake.lobby_created.emit(1, ROOM + 1)
	assert_str(menu._status_label.text).is_equal("Aguardando o outro jogador entrar...")
	assert_bool(NetworkManager.is_host).is_true()
	assert_object(menu.multiplayer.multiplayer_peer).is_same(fake.peers[0])
	menu.multiplayer.peer_connected.emit(2)
	assert_bool(fake.joinable[ROOM + 1]).is_false()
	assert_array(scenes).is_equal(["res://scenes/pvp/pvp_match.tscn"])


func test_joining_opens_the_match() -> void:
	_open_with_rooms()
	menu._room_buttons[0].pressed.emit()
	assert_str(menu._status_label.text).is_equal("Conectando...")
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	assert_bool(NetworkManager.is_host).is_false()
	menu.multiplayer.connected_to_server.emit()
	assert_array(scenes).is_equal(["res://scenes/pvp/pvp_match.tscn"])


func test_full_room_and_connection_failure_return_to_the_screen() -> void:
	_open_with_rooms()
	menu._room_buttons[0].pressed.emit()
	fake.lobby_joined.emit(ROOM, 0, false, 4)
	assert_str(menu._status_label.text).is_equal("Essa sala está cheia. Escolha outra.")
	assert_bool(menu._create_button.disabled).is_false()
	menu._room_buttons[0].pressed.emit()
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	menu.multiplayer.connection_failed.emit()
	assert_str(menu._status_label.text).is_equal("Não conectou ao outro jogador. Tente de novo.")
	assert_array(fake.left).contains_exactly([ROOM])
	assert_bool(menu._cancel_button.visible).is_false()


func test_slow_connection_closes_the_peer() -> void:
	_open_with_rooms()
	menu._room_buttons[0].pressed.emit()
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	NetworkManager.steam._process(30.0)
	assert_str(menu._status_label.text).is_equal("A conexão demorou demais. Tente de novo.")
	assert_object(menu.multiplayer.multiplayer_peer).is_null()


func test_back_and_ui_cancel_leave_the_room() -> void:
	_open_with_rooms()
	_cancel_key()
	assert_array(scenes).is_equal(["res://scenes/main_menu/main_menu.tscn"])
	menu._create_button.pressed.emit()
	fake.lobby_created.emit(1, ROOM + 1)
	menu._back_button.pressed.emit()
	assert_array(fake.left).contains_exactly([ROOM + 1])


func test_server_disconnect_leaves_the_room() -> void:
	_open_with_rooms()
	menu._room_buttons[0].pressed.emit()
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	menu.multiplayer.connected_to_server.emit()
	menu.multiplayer.server_disconnected.emit()
	assert_array(fake.left).contains_exactly([ROOM])


func test_without_a_team_nothing_is_created() -> void:
	SaveManager.service = SaveService.new(DIR + "_vazio")
	_open_with_rooms()
	menu._create_button.pressed.emit()
	assert_array(fake.created).is_empty()
	assert_str(menu._status_label.text).is_equal("Para jogar, escolha um save com pelo menos uma criatura no time.")


func test_local_test_only_in_debug() -> void:
	_open(false)
	assert_bool(menu._local_row.visible).is_false()
	assert_array(menu._focus_ring()).not_contains([menu._local_host_button])
