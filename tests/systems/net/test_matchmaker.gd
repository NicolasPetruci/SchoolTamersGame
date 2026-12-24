extends GdUnitTestSuite
## Story 8.2: a procura por liga (systems/net/matchmaker.gd), com um Steam falso
## compartilhado para os dois lados se procurarem de verdade, sem esperar.

const World := preload("res://tests/systems/net/fake_steam_world.gd")
const Service := preload("res://systems/net/steam_service.gd")
const STEP := 0.1

var world: World
var config: BalanceConfig
var reasons: Array[String] = []


func before_test() -> void:
	config = BalanceConfig.new()
	world = World.new()
	reasons = []


func after_test() -> void:
	world.free_all()


func _client(delay: float = 0.1) -> World.Client:
	var client := world.add_client(config, delay)
	client.maker.stopped.connect(func(reason: String) -> void: reasons.append(reason))
	return client


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		world.advance(STEP)


func _matched(a: World.Client, b: World.Client) -> bool:
	return a.rooms.state == Service.State.IN_MATCH and b.rooms.state == Service.State.IN_MATCH


## Os dois na mesma sala, e nenhuma outra aberta.
func _same_single_room(a: World.Client, b: World.Client) -> bool:
	return _matched(a, b) and a.rooms.room_id() == b.rooms.room_id() and world.lobbies.keys() == [a.rooms.room_id()]


func _until_matched(a: World.Client, b: World.Client, limit: float) -> void:
	var start := world.time
	while not _matched(a, b) and world.time - start < limit:
		world.advance(STEP)


## Começa os dois, o segundo `offset` segundos depois, e devolve se acharam.
func _duel(offset: float, delays: Array, visible_after: float, id_step: int, leagues: Array, limit: float) -> bool:
	world.free_all()
	world = World.new()
	world.visible_after = visible_after
	world.id_step = id_step
	var a := _client(delays[0])
	var b := _client(delays[1])
	a.maker.start(leagues[0])
	_run(offset)
	b.maker.start(leagues[1])
	_until_matched(a, b, limit)
	return _same_single_room(a, b) and not a.maker.active and not b.maker.active


func test_two_of_the_same_league_always_meet() -> void:
	var failures: Array[String] = []
	for offset: float in [0.0, 0.1, 1.0, 4.9, 7.0, 33.0]:
		for delays: Array in [[0.1, 0.1], [0.1, 2.0], [2.0, 0.1], [4.0, 4.0]]:
			for visible_after: float in [0.0, 3.0, 8.0]:
				for id_step: int in [1, -1]:
					if not _duel(offset, delays, visible_after, id_step, [&"prata", &"prata"], 60.0):
						failures.append("offset %s atrasos %s visivel %s ids %d" % [offset, delays, visible_after, id_step])
	assert_array(failures).is_empty()
	assert_array(reasons).is_empty()


func test_different_leagues_meet_after_both_waited_enough() -> void:
	var failures: Array[String] = []
	for pair: Array in [[&"ferro", &"prata"], [&"ouro", &"ferro"], [&"ferro", &"infinito"]]:
		for offset: float in [0.0, 9.0, 50.0]:
			for id_step: int in [1, -1]:
				if not _duel(offset, [0.2, 1.0], 1.0, id_step, pair, 160.0):
					failures.append("%s offset %s ids %d" % [pair, offset, id_step])
					continue
				## Nenhum dos dois antes de esperar a distância entre as ligas.
				var needed := config.matchmaking_widen_after_sec * RankedRules.distance(pair[0], pair[1])
				if world.time - offset < needed:
					failures.append("%s offset %s: cedo demais (%.1f s)" % [pair, offset, world.time])
	assert_array(failures).is_empty()


func test_a_third_player_keeps_searching_and_never_errors() -> void:
	for offsets: Array in [[0.0, 0.0], [0.1, 0.2], [6.0, 0.0]]:
		world.free_all()
		world = World.new()
		var all: Array = [_client(0.5), _client(0.5), _client(0.5)]
		all[0].maker.start(&"ferro")
		_run(offsets[0])
		all[1].maker.start(&"ferro")
		_run(offsets[1])
		all[2].maker.start(&"ferro")
		_run(60.0)
		var playing := all.filter(func(c: World.Client) -> bool: return c.rooms.state == Service.State.IN_MATCH)
		assert_int(playing.size()).is_equal(2)
		var waiting: World.Client = all.filter(func(c: World.Client) -> bool: return c not in playing)[0]
		assert_bool(waiting.maker.active).is_true()
		assert_int(world.lobbies.size()).is_equal(2)
		assert_int(waiting.rooms.state).is_equal(Service.State.HOSTING)
	assert_array(reasons).is_empty()


func test_a_connection_that_fails_is_retried_later() -> void:
	world.broken_connections = 1
	var a := _client()
	var b := _client()
	a.maker.start(&"ferro")
	b.maker.start(&"ferro")
	_until_matched(a, b, 90.0)
	assert_bool(_same_single_room(a, b)).is_true()
	assert_array(reasons).is_empty()


func test_cancel_at_any_moment_leaves_no_room() -> void:
	for moment: float in [0.0, 0.1, 0.2, 0.3, 1.0, 5.1, 5.3, 12.0]:
		world.free_all()
		world = World.new()
		var a := _client(0.2)
		a.maker.start(&"ferro")
		_run(moment)
		a.maker.cancel()
		_run(10.0)
		assert_int(a.rooms.state).is_equal(Service.State.IDLE)
		assert_dict(world.lobbies).is_empty()


func test_searches_at_the_interval_only() -> void:
	var a := _client()
	a.maker.start(&"ferro")
	_run(30.0)
	assert_int(a.list_requests).is_between(5, 7)


func test_publishes_the_range_and_announces_it() -> void:
	var a := _client()
	var ranges: Array[int] = []
	a.maker.widened.connect(func(value: int) -> void: ranges.append(value))
	a.maker.start(&"ouro")
	_run(19.0)
	assert_array(ranges).is_empty()
	_run(2.0)
	assert_array(ranges).is_equal([1])
	assert_str(world.lobbies[a.rooms.room_id()].data.range).is_equal("1")
	_run(200.0)
	assert_array(ranges).is_equal([1, 2, 3, 4, 5])


## Alguém entrou na nossa sala e a conexão ainda não fechou: não largamos a sala
## nem procuramos mais.
func test_someone_entering_our_room_stops_the_search() -> void:
	var a := _client()
	var b := _client()
	a.maker.start(&"ferro")
	_run(1.0)
	var room := a.rooms.room_id()
	b.joinLobby(room)
	_run(0.2)
	var asked := a.list_requests
	## Uma resposta atrasada com uma sala melhor também não nos tira daqui.
	world.lobbies[1] = {"data": {"game": "school_tamers", "version": Service.game_version(), "league": "ferro", "range": "0"},
			"members": 1, "limit": 2, "owner": 99, "joinable": true, "visible_at": 0.0}
	world.members[1] = [99]
	a.rooms.search()
	_run(20.0)
	assert_int(a.list_requests).is_equal(asked + 1)
	assert_int(a.rooms.room_id()).is_equal(room)
	assert_int(a.rooms.state).is_equal(Service.State.HOSTING)
	## Quem entrou desiste: a procura volta.
	b.leaveLobby(room)
	_run(6.0)
	assert_int(a.rooms.room_id()).is_not_equal(room)


func test_repeated_create_failures_stop_the_search() -> void:
	world.refuse_create = true
	var a := _client()
	a.maker.start(&"ferro")
	_run(20.0)
	assert_bool(a.maker.active).is_false()
	assert_array(reasons).is_equal(["MULTI.ERR_CREATE"])


func test_start_without_steam_returns_the_reason() -> void:
	var a := _client()
	a.init_status = 2
	assert_str(a.maker.start(&"ferro")).is_equal("MULTI.ERR_NO_STEAM")
	assert_bool(a.maker.active).is_false()


func test_unknown_league_searches_as_the_first() -> void:
	var a := _client()
	a.maker.start(&"lata")
	assert_str(String(a.maker.league)).is_equal("ferro")
