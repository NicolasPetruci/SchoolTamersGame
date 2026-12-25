extends GdUnitTestSuite
## Story 8.1: as salas pelo Steam (systems/net/steam_service.gd), sempre com o
## Steam falso.

const Service := preload("res://systems/net/steam_service.gd")
const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const ROOM := 500

var fake: FakeSteam
var service: Service
var reasons: Array[String] = []
var listed: Array = []
var transports: Array = []


func before_test() -> void:
	fake = FakeSteam.new()
	service = auto_free(fake.service())
	add_child(service)
	reasons = []
	listed = []
	transports = []
	service.failed.connect(func(reason: String) -> void: reasons.append(reason))
	service.rooms_listed.connect(func(rooms: Array[Dictionary]) -> void: listed.append(rooms))
	service.transport_ready.connect(func(_peer: MultiplayerPeer, hosting: bool) -> void: transports.append(hosting))


func _start() -> void:
	assert_str(service.ensure_started()).is_equal("")


func _host() -> void:
	_start()
	service.create_room()
	fake.lobby_created.emit(1, ROOM)


func _connecting() -> void:
	_start()
	fake.add_lobby(ROOM, "ferro")
	service.join_room(ROOM)
	fake.lobby_joined.emit(ROOM, 0, false, 1)


# --- Iniciar ---

func test_nothing_starts_on_its_own() -> void:
	service._process(1.0)
	assert_int(fake.init_calls).is_equal(0)
	assert_int(fake.callback_calls).is_equal(0)
	assert_int(service.state).is_equal(Service.State.OFF)


func test_start_runs_once_and_callbacks_run_per_frame() -> void:
	_start()
	_start()
	assert_int(fake.init_calls).is_equal(1)
	assert_int(service.state).is_equal(Service.State.IDLE)
	service._process(0.1)
	service._process(0.1)
	assert_int(fake.callback_calls).is_equal(2)


func test_missing_extension() -> void:
	service.find_api = func() -> Object: return null
	assert_str(service.ensure_started()).is_equal("MULTI.ERR_NO_EXTENSION")
	assert_int(service.state).is_equal(Service.State.OFF)


func test_closed_steam_can_be_retried() -> void:
	fake.init_status = 2
	assert_str(service.ensure_started()).is_equal("MULTI.ERR_NO_STEAM")
	assert_int(service.state).is_equal(Service.State.OFF)
	fake.init_status = 0
	_start()
	assert_int(fake.init_calls).is_equal(2)


func test_other_init_failure_and_offline() -> void:
	fake.init_status = 1
	assert_str(service.ensure_started()).is_equal("MULTI.ERR_STEAM_INIT")
	fake.init_status = 0
	fake.online = false
	assert_str(service.ensure_started()).is_equal("MULTI.ERR_OFFLINE")
	fake.online = true
	_start()


func test_steam_closed_after_start_is_started_again() -> void:
	_host()
	fake.running = false
	assert_str(service.ensure_started()).is_equal("MULTI.ERR_NO_STEAM")
	assert_array(fake.left).contains_exactly([ROOM])
	assert_int(fake.shutdown_calls).is_equal(1)
	assert_int(service.state).is_equal(Service.State.OFF)
	fake.running = true
	_start()
	## Os sinais não ficam ligados duas vezes.
	assert_int(fake.lobby_created.get_connections().size()).is_equal(1)


func test_no_room_actions_before_starting() -> void:
	assert_bool(service.create_room()).is_false()
	assert_bool(service.search()).is_false()
	assert_bool(service.join_room(ROOM)).is_false()
	service.leave()
	assert_array(fake.left).is_empty()


# --- Criar ---

func test_create_publishes_the_room_and_hands_the_host_peer() -> void:
	_start()
	assert_bool(service.create_room()).is_true()
	assert_array(fake.created).is_equal([[2, 2]])
	fake.lobby_created.emit(1, ROOM)
	assert_int(service.state).is_equal(Service.State.HOSTING)
	assert_dict(fake.lobbies[ROOM].data).is_equal({"game": "school_tamers", "version": ProjectSettings.get_setting("application/config/version"), "league": "ferro", "range": "0"})
	assert_int(fake.peers[0].hosted).is_equal(ROOM)
	assert_array(transports).is_equal([true])


func test_the_host_own_join_event_does_nothing_before_or_after_creation() -> void:
	_start()
	service.create_room()
	fake.lobbies[ROOM] = {"data": {}, "members": 1, "limit": 2, "owner": FakeSteam.ME}
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	fake.lobby_created.emit(1, ROOM)
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	assert_int(service.state).is_equal(Service.State.HOSTING)
	assert_array(fake.left).is_empty()
	assert_int(fake.peers.size()).is_equal(1)
	assert_int(fake.peers[0].connected_to).is_equal(0)


func test_create_failure_and_peer_failure() -> void:
	_start()
	service.create_room()
	fake.lobby_created.emit(2, 0)
	assert_array(reasons).is_equal(["MULTI.ERR_CREATE"])
	assert_int(service.state).is_equal(Service.State.IDLE)
	fake.peer_result = ERR_CANT_CREATE
	service.create_room()
	fake.lobby_created.emit(1, ROOM)
	assert_array(fake.left).contains_exactly([ROOM])
	assert_array(transports).is_empty()
	assert_int(service.state).is_equal(Service.State.IDLE)


func test_create_timeout_abandons_the_late_room() -> void:
	_start()
	service.create_room()
	service._process(14.0)
	assert_array(reasons).is_empty()
	service._process(2.0)
	assert_array(reasons).is_equal(["MULTI.ERR_TIMEOUT"])
	fake.lobby_created.emit(1, ROOM)
	assert_array(fake.left).contains_exactly([ROOM])
	assert_int(service.state).is_equal(Service.State.IDLE)
	assert_array(transports).is_empty()


func test_cancel_while_creating_abandons_the_late_room() -> void:
	_start()
	service.create_room()
	service.leave()
	fake.lobby_created.emit(1, ROOM)
	assert_array(fake.left).contains_exactly([ROOM])
	assert_int(service.state).is_equal(Service.State.IDLE)


func test_second_answer_after_recreating_is_abandoned() -> void:
	_start()
	service.create_room()
	service.leave()
	service.create_room()
	fake.lobby_created.emit(1, ROOM)
	fake.lobby_created.emit(1, ROOM + 1)
	assert_int(service.room_id()).is_equal(ROOM)
	assert_array(fake.left).contains_exactly([ROOM + 1])


func test_match_start_closes_the_room_and_leaving_exits_it() -> void:
	_host()
	service.notify_connected()
	assert_int(service.state).is_equal(Service.State.IN_MATCH)
	assert_bool(fake.joinable[ROOM]).is_false()
	service.leave()
	assert_array(fake.left).contains_exactly([ROOM])


func test_leaving_the_tree_leaves_the_room() -> void:
	_host()
	remove_child(service)
	assert_array(fake.left).contains_exactly([ROOM])
	add_child(service)


# --- Listar ---

func test_list_asks_with_filters_and_keeps_only_rooms_with_space() -> void:
	_start()
	fake.add_lobby(1, "ferro")
	fake.add_lobby(2, "ferro", 2)
	fake.add_lobby(3, "ferro", 1, 999, "0.1.0")
	fake.add_lobby(4, "ferro", 1, 999, "", "spacewar")
	assert_bool(service.search()).is_true()
	assert_array(fake.filters).contains([["string", "game", "school_tamers", 0], ["string", "version", ProjectSettings.get_setting("application/config/version"), 0], ["slots", 1], ["distance", 3]])
	fake.lobby_match_list.emit([1, 2, 3, 4])
	assert_array(listed[0]).is_equal([{"id": 1, "league": &"ferro", "range": 0}])
	assert_int(service.state).is_equal(Service.State.IDLE)


func test_malicious_name_is_cut_and_stripped() -> void:
	assert_str(Service.clean_name("\u202e[b]x[/b]\n\u0007\u200b")).is_equal("[b]x[/b]")
	assert_str(Service.clean_name("a".repeat(500))).is_equal("a".repeat(24))
	assert_str(Service.clean_name(" \t\n ")).is_equal("")


func test_list_timeout_and_cancel_ignore_the_late_answer() -> void:
	_start()
	service.search()
	service._process(20.0)
	assert_array(reasons).is_equal(["MULTI.ERR_LIST"])
	fake.lobby_match_list.emit([])
	service.search()
	service.leave()
	fake.lobby_match_list.emit([])
	assert_array(listed).is_empty()


func test_create_while_listing_drops_the_list() -> void:
	_start()
	service.search()
	assert_bool(service.create_room()).is_true()
	fake.lobby_match_list.emit([])
	assert_array(listed).is_empty()
	assert_int(service.state).is_equal(Service.State.CREATING)


func test_search_while_hosting_keeps_the_room() -> void:
	_host()
	assert_bool(service.search(&"ferro")).is_true()
	assert_array(fake.filters).contains([["string", "league", "ferro", 0]])
	fake.lobby_match_list.emit([ROOM])
	assert_array(listed[0]).is_equal([{"id": ROOM, "league": &"ferro", "range": 0}])
	assert_int(service.state).is_equal(Service.State.HOSTING)
	## Resposta repetida, sem pedido à espera: ignorada.
	fake.lobby_match_list.emit([ROOM])
	assert_int(listed.size()).is_equal(1)
	## A sala do próprio não traz o filtro de liga quando todas valem.
	fake.filters.clear()
	service.search()
	assert_array(fake.filters).not_contains([["string", "league", "ferro", 0]])


func test_room_metadata_and_members() -> void:
	_start()
	assert_int(service.room_members()).is_equal(0)
	service.create_room(&"ouro", 1)
	fake.lobby_created.emit(1, ROOM)
	assert_str(fake.lobbies[ROOM].data.league).is_equal("ouro")
	assert_str(fake.lobbies[ROOM].data.range).is_equal("1")
	service.set_room_range(3)
	assert_str(fake.lobbies[ROOM].data.range).is_equal("3")
	assert_int(service.room_members()).is_equal(1)


func test_hostile_room_data_is_bounded() -> void:
	_start()
	fake.add_lobby(1, "ferro")
	fake.lobbies[1].data.league = "x".repeat(500)
	fake.lobbies[1].data.range = "99999999999999999999"
	service.search()
	fake.lobby_match_list.emit([1])
	assert_int(String(listed[0][0].league).length()).is_equal(24)
	assert_int(listed[0][0].range).is_between(0, 5)


func test_leaving_reports_only_a_delivered_transport() -> void:
	var count := [0]
	service.room_left.connect(func() -> void: count[0] += 1)
	_start()
	service.create_room()
	service.leave()
	assert_int(count[0]).is_equal(0)
	_host()
	service.leave()
	service.leave()
	assert_int(count[0]).is_equal(1)


# --- Entrar ---

func test_join_connects_the_client_peer() -> void:
	_connecting()
	assert_int(service.state).is_equal(Service.State.CONNECTING)
	assert_int(fake.peers[0].connected_to).is_equal(ROOM)
	assert_array(transports).is_equal([false])
	service.notify_connected()
	assert_int(service.state).is_equal(Service.State.IN_MATCH)
	service._process(100.0)
	assert_array(reasons).is_empty()


func test_join_refusals() -> void:
	_start()
	for case: Array in [[4, "MULTI.ERR_FULL"], [2, "MULTI.ERR_GONE"], [5, "MULTI.ERR_JOIN"]]:
		reasons.clear()
		service.join_room(ROOM)
		fake.lobby_joined.emit(ROOM, 0, false, case[0])
		assert_array(reasons).is_equal([case[1]])
		assert_int(service.state).is_equal(Service.State.IDLE)
	assert_array(fake.peers).is_empty()


func test_room_handed_over_to_us_is_gone() -> void:
	_start()
	fake.add_lobby(ROOM, "ferro", 1, FakeSteam.ME)
	service.join_room(ROOM)
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	assert_array(reasons).is_equal(["MULTI.ERR_GONE"])
	assert_array(fake.left).contains_exactly([ROOM])
	assert_array(fake.peers).is_empty()


func test_join_peer_failure_leaves_the_room() -> void:
	fake.peer_result = ERR_CANT_CONNECT
	_connecting()
	assert_array(reasons).is_equal(["MULTI.ERR_CONNECT"])
	assert_array(fake.left).contains_exactly([ROOM])


func test_timeout_while_joining_and_while_connecting() -> void:
	_start()
	service.join_room(ROOM)
	service._process(21.0)
	assert_array(reasons).is_equal(["MULTI.ERR_TIMEOUT"])
	assert_array(fake.left).contains_exactly([ROOM])
	fake.left.clear()
	_connecting()
	service._process(21.0)
	assert_array(reasons).is_equal(["MULTI.ERR_TIMEOUT", "MULTI.ERR_TIMEOUT"])
	assert_array(fake.left).contains_exactly([ROOM])
	assert_int(service.state).is_equal(Service.State.IDLE)


func test_cancel_while_joining_ignores_and_abandons_the_late_answer() -> void:
	_start()
	## Mesmo que o host tenha saído e a sala tenha virado nossa.
	fake.add_lobby(ROOM, "ferro", 1, FakeSteam.ME)
	service.join_room(ROOM)
	service.leave()
	fake.left.clear()
	fake.lobby_joined.emit(ROOM, 0, false, 1)
	assert_array(fake.left).contains_exactly([ROOM])
	assert_int(service.state).is_equal(Service.State.IDLE)
	assert_array(fake.peers).is_empty()


func test_cancel_while_connecting_leaves_the_room() -> void:
	_connecting()
	service.leave()
	assert_array(fake.left).contains_exactly([ROOM])


func test_host_leaving_while_connecting_fails() -> void:
	_connecting()
	fake.lobby_chat_update.emit(ROOM, 999, 999, 2)
	assert_array(reasons).is_equal(["MULTI.ERR_GONE"])
	assert_array(fake.left).contains_exactly([ROOM])
