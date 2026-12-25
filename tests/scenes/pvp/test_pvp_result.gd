extends GdUnitTestSuite
## Story 8.6: o resultado aplicado uma vez, a gravação no save escolhido e a
## tela. Os dois processos ficam na fumaça.

const MatchScene := preload("res://scenes/pvp/pvp_match.tscn")
const Screen := preload("res://scenes/pvp/pvp_result_screen.gd")
const Service := preload("res://systems/net/steam_service.gd")
const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const Bridge := preload("res://systems/net/combat_net_bridge.gd")
const DIR := "user://test_saves_pvp_result"
const PATH := DIR + "/slot_1.json"

var pvp: Node
var fake: FakeSteam
var leaves := 0
var _real_saves: SaveService


func before_test() -> void:
	_clear_dir()
	_real_saves = SaveManager.service
	SaveManager.service = SaveService.new(DIR)
	var player := PlayerData.new()
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	player.ranked.points = 42
	player.ranked.streak = 1
	SaveManager.service.write(1, player, Vector2.ZERO)
	fake = FakeSteam.new()
	NetworkManager.use_steam_service(fake.service())
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	NetworkManager.is_host = false
	GameState.pvp_slot = 1
	pvp = auto_free(MatchScene.instantiate())
	leaves = 0
	pvp.leave_runner = func() -> void: leaves += 1
	add_child(pvp)


func after_test() -> void:
	NetworkManager.disconnect_game()
	NetworkManager.use_steam_service(Service.new())
	SaveManager.service = _real_saves
	GameState.pvp_team = {}
	GameState.pvp_slot = 0
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])
	for folder in DirAccess.get_directories_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, folder])


## O cliente com a luta acabada, à espera das rolagens.
func _wait_result(victory: bool, counts: bool = true) -> void:
	pvp.over = true
	pvp._victory = victory
	pvp.awaiting_result = true
	pvp.counts_points = counts


func _message(winner: int, host_roll: int, client_roll: int) -> Dictionary:
	return {"winner": winner, "rolls": [host_roll, client_roll]}


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	pvp.get_viewport().push_input(event)


func test_result_is_saved_before_the_animation_and_applied_once() -> void:
	_wait_result(true)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	## Gravado com o dado ainda rodando.
	assert_bool(pvp.result_screen.animating).is_true()
	assert_int(SaveManager.ranked_of(1).points).is_equal(51)
	assert_bool(SaveManager.ranked_of(1).upload_pending).is_true()
	var text := FileAccess.get_file_as_string(PATH)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	pvp._apply_result([14, 7] as Array[int], Bridge.CLIENT_SIDE)
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(text)
	assert_array(fake.boards).is_empty()


func test_screen_shows_the_account() -> void:
	_wait_result(true)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	var screen: Screen = pvp.result_screen
	screen._process(0.1)
	assert_float(screen._math.modulate.a).is_equal(0.0)
	screen._process(1.0)
	assert_bool(screen.animating).is_false()
	assert_str(screen._title.text).is_equal("Vitória!")
	assert_str(screen._die.text).is_equal("7")
	assert_str(screen._math.text).is_equal("1d10: 7 + 2 vitórias seguidas = +9")
	assert_str(screen._points.text).is_equal("Pontos: 42 → 51")
	assert_str(screen._league.text).is_equal("Liga: Ferro · Vitórias seguidas: 2")
	assert_str(screen._next.text).is_equal("Para chegar a Prata: mais 49 pontos e 1 vitória seguida.")
	assert_str(screen._rival.text).is_equal("Adversário rolou 1d20: 14")
	assert_bool(screen._notice.visible).is_false()
	assert_object(screen.banner).is_null()


func test_loss_and_floor_texts() -> void:
	_wait_result(false)
	pvp.rpc_result(_message(Bridge.HOST_SIDE, 3, 20))
	var screen: Screen = pvp.result_screen
	screen.skip()
	assert_str(screen._title.text).is_equal("Derrota")
	assert_str(screen._math.text).is_equal("1d20: −20")
	assert_str(screen._points.text).is_equal("Pontos: 42 → 22")
	assert_int(SaveManager.ranked_of(1).streak).is_equal(0)


func test_promotion_shows_the_banner() -> void:
	var ranked := SaveManager.ranked_of(1)
	ranked.points = 97
	ranked.streak = 2
	SaveManager.save_ranked(1, ranked)
	_wait_result(true)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 1, 7))
	assert_object(pvp.result_screen.banner).is_null()
	pvp.result_screen.skip()
	assert_str(pvp.result_screen.banner.title_text()).is_equal("PROMOÇÃO!")
	assert_str(pvp.result_screen.banner.subtitle_text()).is_equal("Liga Prata")
	assert_str(pvp.result_screen._points.text).is_equal("Pontos: 97 → 107; na nova liga: 7")


func test_local_match_shows_the_account_and_writes_nothing() -> void:
	var before := FileAccess.get_file_as_string(PATH)
	_wait_result(true, false)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	pvp.result_screen.skip()
	assert_str(pvp.result_screen._points.text).is_equal("Pontos: 42 → 51")
	assert_str(pvp.result_screen._notice.text).is_equal("Partida de teste local: os pontos não são gravados.")
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)


func test_failed_write_is_told() -> void:
	DirAccess.make_dir_absolute(PATH + ".tmp")
	_wait_result(true)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	pvp.result_screen.skip()
	assert_str(pvp.result_screen._notice.text).is_equal("Não foi possível gravar os pontos neste save.")
	assert_int(SaveManager.ranked_of(1).points).is_equal(42)


func test_winner_that_does_not_match_the_fight_is_refused() -> void:
	var before := FileAccess.get_file_as_string(PATH)
	_wait_result(false)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 3, 7))
	assert_object(pvp.result_screen).is_null()
	assert_str(pvp.dialog.text()).is_equal("O resultado enviado pelo outro jogador não confere. Seus pontos não mudaram.")
	## Um segundo envio, agora plausível, também não vale.
	pvp.rpc_result(_message(Bridge.HOST_SIDE, 3, 7))
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)


func test_result_out_of_time_or_on_the_host_is_ignored() -> void:
	var before := FileAccess.get_file_as_string(PATH)
	## Antes de a luta acabar.
	pvp.counts_points = true
	pvp.rpc_result(_message(Bridge.HOST_SIDE, 3, 7))
	_wait_result(true)
	NetworkManager.is_host = true
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 3, 7))
	assert_object(pvp.result_screen).is_null()
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)


func test_connection_lost_before_the_rolls_changes_nothing() -> void:
	var before := FileAccess.get_file_as_string(PATH)
	_wait_result(true)
	pvp._on_player_disconnected(-1)
	assert_str(pvp.dialog.text()).is_equal("O resultado não chegou. Seus pontos não mudaram.")
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 3, 7))
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)


func test_any_button_skips_without_leaving_and_back_has_focus() -> void:
	_wait_result(true)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	var screen: Screen = pvp.result_screen
	assert_object(pvp.get_viewport().gui_get_focus_owner()).is_same(screen._back_button)
	_press(&"ui_accept")
	assert_bool(screen.animating).is_false()
	assert_int(leaves).is_equal(0)
	_press(&"ui_cancel")
	await get_tree().process_frame
	assert_int(leaves).is_equal(1)


func test_slot_without_save_shows_and_says_it_failed() -> void:
	DirAccess.remove_absolute(PATH)
	_wait_result(true)
	pvp.rpc_result(_message(Bridge.CLIENT_SIDE, 14, 7))
	pvp.result_screen.skip()
	assert_str(pvp.result_screen._points.text).is_equal("Pontos: 42 → 51")
	assert_bool(pvp.result_screen._notice.visible).is_true()
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_steam_is_told_apart_from_the_local_game() -> void:
	NetworkManager._on_steam_transport_ready(OfflineMultiplayerPeer.new(), false)
	assert_bool(NetworkManager.via_steam).is_true()
	NetworkManager.disconnect_game()
	assert_bool(NetworkManager.via_steam).is_false()
