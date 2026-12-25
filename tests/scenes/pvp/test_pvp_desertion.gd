extends GdUnitTestSuite
## Story 8.7: a marca de partida aberta, quem saiu, quem ficou e a cobrança na
## abertura da tela do PvP, com o Steam falso. Os dois processos ficam na fumaça.

const MatchScene := preload("res://scenes/pvp/pvp_match.tscn")
const MenuScene := preload("res://scenes/multiplayer_menu/multiplayer_menu.tscn")
const Service := preload("res://systems/net/steam_service.gd")
const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const Bridge := preload("res://systems/net/combat_net_bridge.gd")
const DIR := "user://test_saves_pvp_desertion"
const PATH := DIR + "/slot_1.json"
const LOBBY := "res://scenes/multiplayer_menu/multiplayer_menu.tscn"
const MENU := "res://scenes/main_menu/main_menu.tscn"

var pvp: Node
var menu: Control
var fake: FakeSteam
var _real_saves: SaveService
var _original := ""


func before_test() -> void:
	_clear_dir()
	_real_saves = SaveManager.service
	SaveManager.service = SaveService.new(DIR)
	_write_slot(1, "Lia", 42, 2)
	_original = FileAccess.get_file_as_string(PATH)
	fake = FakeSteam.new()
	NetworkManager.use_steam_service(fake.service())
	NetworkManager.start_online()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	NetworkManager.is_host = false
	GameState.pvp_slot = 1
	pvp = null
	menu = null


func after_test() -> void:
	## A queda da partida adia o desligamento.
	await get_tree().process_frame
	if is_instance_valid(menu):
		menu.free()
	NetworkManager.disconnect_game()
	NetworkManager.use_steam_service(Service.new())
	SaveManager.service = _real_saves
	GameState.pvp_team = {}
	GameState.pvp_slot = 0
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for folder in DirAccess.get_directories_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, folder])
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])


func _write_slot(slot: int, player_name: String, points: int, streak: int, open: bool = false) -> void:
	var player := PlayerData.new()
	player.player_name = player_name
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	player.ranked.points = points
	player.ranked.streak = streak
	player.ranked.open_match = open
	SaveManager.service.write(slot, player, Vector2.ZERO)


func _ranked(slot: int = 1) -> RankedState:
	return SaveManager.ranked_of(slot)


func _open_match() -> void:
	pvp = auto_free(MatchScene.instantiate())
	pvp.leave_runner = func() -> void: pass
	add_child(pvp)


## A luta começada, valendo pontos ou não.
func _fight(counts: bool = true) -> void:
	_open_match()
	pvp.counts_points = counts
	pvp._on_fight_started()


func _open_menu() -> void:
	menu = MenuScene.instantiate()
	menu.scene_runner = func(_path: String) -> void: pass
	add_child(menu)


func _reopen_menu() -> void:
	menu.free()
	_open_menu()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func _assert_marked() -> void:
	assert_bool(_ranked().open_match).is_true()
	assert_int(_ranked().points).is_equal(42)
	assert_int(_ranked().streak).is_equal(2)


## Sem marca e sem mudança: o arquivo volta a ser o de antes da partida.
func _assert_untouched() -> void:
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(_original)


func test_the_client_marks_only_at_the_first_state_of_the_host() -> void:
	_open_match()
	## Um par ligado, sem rede: o combate do cliente só precisa saber que há um.
	multiplayer.multiplayer_peer.peer_connected.emit(1)
	NetworkManager.via_steam = true
	var player := PlayerData.new()
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	var team := TeamValidator.pack(player)
	assert_bool(pvp._start_combat("client", 7, [team, team], 0)).is_true()
	assert_bool(pvp.counts_points).is_true()
	_assert_untouched()
	pvp.combat.net_state_synced.emit({})
	_assert_marked()


func test_local_match_never_marks_nor_punishes() -> void:
	_fight(false)
	_assert_untouched()
	pvp._on_player_disconnected(2)
	assert_str(pvp.dialog.text()).is_equal("O oponente saiu. A partida de teste local acabou.")
	_assert_untouched()


func test_result_takes_the_mark_and_the_points_in_one_write() -> void:
	_fight()
	_assert_marked()
	var marked := FileAccess.get_file_as_string(PATH)
	pvp.over = true
	pvp._victory = true
	pvp.awaiting_result = true
	pvp.rpc_result({"winner": Bridge.CLIENT_SIDE, "rolls": [14, 7]})
	assert_bool(_ranked().open_match).is_false()
	assert_int(_ranked().points).is_equal(52)
	## O arquivo anterior é o marcado: não houve gravação no meio.
	assert_str(FileAccess.get_file_as_string(PATH + ".bak")).is_equal(marked)
	_open_menu()
	assert_object(menu.penalty_dialog).is_null()
	assert_int(_ranked().points).is_equal(52)


func test_opponent_leaving_changes_nothing_and_returns_to_the_lobby() -> void:
	_fight()
	pvp._on_player_disconnected(2)
	assert_str(pvp.dialog.text()).is_equal("O oponente saiu. Esta partida não vale pontos para você.")
	assert_str(pvp.dialog.buttons()[0].text).is_equal("Voltar ao lobby")
	assert_str(pvp.exit_scene).is_equal(LOBBY)
	_assert_untouched()


func test_own_connection_lost_keeps_the_mark() -> void:
	fake.online = false
	_fight()
	pvp._on_player_disconnected(-1)
	assert_str(pvp.dialog.text()).is_equal("Sua conexão caiu. Isso conta como sair da partida: a perda é aplicada na próxima abertura do PvP.")
	assert_str(pvp.exit_scene).is_equal(MENU)
	pvp.dialog.buttons()[0].pressed.emit()
	_assert_marked()


func test_steam_closed_counts_as_own_connection_lost() -> void:
	_fight()
	fake.running = false
	pvp._on_player_disconnected(-1)
	_assert_marked()


func test_leaving_in_the_middle_keeps_the_mark_even_with_the_peer_dropping() -> void:
	_fight()
	pvp.leave()
	pvp._on_player_disconnected(-1)
	assert_bool(pvp.over).is_true()
	assert_object(pvp.dialog).is_null()
	_assert_marked()


func test_closing_the_window_keeps_the_mark() -> void:
	_fight()
	pvp.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	pvp._on_player_disconnected(2)
	assert_object(pvp.dialog).is_null()
	_assert_marked()


## Entre o fim da luta e as rolagens a marca ainda vale: fechar ali é sair.
func test_closing_while_waiting_the_result_keeps_the_mark() -> void:
	_fight()
	pvp.over = true
	pvp.awaiting_result = true
	pvp.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	pvp._on_player_disconnected(-1)
	_assert_marked()


func test_result_that_never_comes_takes_the_mark() -> void:
	_fight()
	pvp.over = true
	pvp.awaiting_result = true
	pvp._on_result_timeout()
	_assert_untouched()


func test_refused_result_takes_the_mark() -> void:
	_fight()
	pvp.over = true
	pvp._victory = false
	pvp.awaiting_result = true
	pvp.rpc_result({"winner": Bridge.CLIENT_SIDE, "rolls": [3, 7]})
	_assert_untouched()


func test_match_cancelled_by_the_host_takes_the_mark() -> void:
	_fight()
	pvp.rpc_refused({"reason": "x"})
	_assert_untouched()


func test_drop_before_the_fight_does_not_punish() -> void:
	_open_match()
	pvp.counts_points = true
	fake.online = false
	pvp._on_player_disconnected(-1)
	assert_str(pvp.dialog.text()).is_equal("O outro jogador saiu. A partida acabou.")
	_assert_untouched()


func test_match_goes_on_without_the_mark_if_it_cannot_be_written() -> void:
	DirAccess.make_dir_absolute(PATH + ".tmp")
	fake.online = false
	_fight()
	assert_bool(pvp.over).is_false()
	pvp._on_player_disconnected(-1)
	assert_str(pvp.dialog.text()).is_equal("O outro jogador saiu. A partida acabou.")
	_assert_untouched()


func test_solo_save_keeps_the_mark_and_does_not_bring_it_back() -> void:
	_fight()
	var player := SaveManager.load_slot(1).player_data
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	SaveManager.service.write(1, player, Vector2(3, 4))
	_assert_marked()
	_open_menu()
	assert_int(_ranked().points).is_equal(22)
	SaveManager.service.write(1, SaveManager.load_slot(1).player_data, Vector2.ZERO)
	assert_bool(_ranked().open_match).is_false()
	_reopen_menu()
	assert_object(menu.penalty_dialog).is_null()
	assert_int(_ranked().points).is_equal(22)


func test_opening_the_pvp_charges_once_and_tells() -> void:
	_fight()
	pvp.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	pvp.free()
	NetworkManager.disconnect_game()
	_open_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Você saiu de uma partida: −20 pts")
	assert_int(_ranked().points).is_equal(22)
	assert_int(_ranked().streak).is_equal(0)
	assert_bool(_ranked().open_match).is_false()
	assert_bool(_ranked().upload_pending).is_true()
	assert_str(menu._points_label.text).is_equal("Pontos: 22")
	## A pontuação nova vai ao leaderboard (Ferro + 22).
	fake.leaderboard_find_result.emit(5, 1)
	assert_array(fake.uploads).contains_exactly([[22, false, 5]])
	_reopen_menu()
	assert_object(menu.penalty_dialog).is_null()
	assert_int(_ranked().points).is_equal(22)


func test_notice_has_the_focus_and_cancel_closes_only_it() -> void:
	_write_slot(1, "Lia", 42, 2, true)
	_open_menu()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(menu.penalty_dialog.buttons()[0])
	_press(&"ui_cancel")
	await get_tree().process_frame
	assert_bool(is_instance_valid(menu.penalty_dialog)).is_false()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(menu._search_button)


func test_floor_and_zero_say_what_was_really_lost() -> void:
	_write_slot(1, "Lia", 5, 1, true)
	_open_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Você saiu de uma partida: −5 pts (os pontos param em 0)")
	assert_int(_ranked().points).is_equal(0)
	_write_slot(1, "Lia", 0, 1, true)
	_reopen_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Você saiu de uma partida: −0 pts (os pontos já estavam em 0)")
	assert_int(_ranked().streak).is_equal(0)


func test_every_marked_slot_is_charged_and_named() -> void:
	_write_slot(1, "Lia", 42, 2, true)
	_write_slot(3, "Ravi", 30, 0, true)
	_open_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Slot 1 (Lia): Você saiu de uma partida: −20 pts\nSlot 3 (Ravi): Você saiu de uma partida: −20 pts")
	assert_int(_ranked(1).points).is_equal(22)
	assert_int(_ranked(3).points).is_equal(10)


func test_with_more_than_one_save_the_notice_names_the_slot() -> void:
	_write_slot(2, "Ravi", 30, 0, true)
	_open_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Slot 2 (Ravi): Você saiu de uma partida: −20 pts")
	assert_int(_ranked(1).points).is_equal(42)


func test_penalty_that_cannot_be_written_is_not_shown_and_locks_the_slot() -> void:
	_write_slot(1, "Lia", 42, 2, true)
	DirAccess.make_dir_absolute(PATH + ".tmp")
	_open_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Não foi possível gravar a punição no slot 1. Ele não joga PvP até ela ser gravada: abra o PvP de novo.")
	assert_bool(menu._slot_buttons[1].disabled).is_true()
	assert_dict(GameState.pvp_team).is_empty()
	assert_str(menu._status_label.text).starts_with("Não foi possível gravar a punição no slot 1.")
	_assert_marked()
	DirAccess.remove_absolute(PATH + ".tmp")
	_reopen_menu()
	assert_str(menu.penalty_dialog.text()).is_equal("Você saiu de uma partida: −20 pts")
	assert_bool(menu._slot_buttons[1].disabled).is_false()
	assert_int(_ranked().points).is_equal(22)
