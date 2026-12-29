extends GdUnitTestSuite
## Story 9.13 pela cena em rede, host e cliente: o mesmo tempo nos dois lados,
## o estouro, o menu de quem estourou fechando e a troca obrigatória automática.
## O tempo entra pelo _process chamado à mão.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const Bridge := preload("res://systems/net/combat_net_bridge.gd")

var _player_before: PlayerData
var _previous_locale := ""


func before_test() -> void:
	_player_before = GameState.player
	GameState.player = null
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _player_before
	Dice.world.randomize()


func _creature(nick: String) -> CreatureData:
	var creature := CreatureFactory.from_species(&"lobo_sombrio", 10)
	creature.creature_name = nick
	return creature


func _combat(mode: String) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.local_side = 0 if mode == "host" else 1
	combat.arena_seed = 77
	combat.forced_seed = 7
	combat.grants_creature_xp = false
	var hosts: Array[CreatureData] = [_creature("HostAtiva")]
	if mode == "host":
		hosts.append(_creature("HostReserva"))
	else:
		combat.rival_reserves = 1
	var clients: Array[CreatureData] = [_creature("ClienteAtiva"), _creature("ClienteReserva")]
	add_child(combat)
	combat.start_combat(hosts, clients)
	return combat


func _turn_of(host: Node, side: int) -> void:
	for i in 4:
		if host.current_unit.team == side:
			return
		host.controller.submit(CombatController.command(&"defend", host.state.index_of(host.current_unit)))
	assert_int(host.current_unit.team).is_equal(side)


func _sync(host: Node, client: Node) -> void:
	var awaiting: bool = host.controller.phase() == CombatController.Phase.AWAITING_COMMAND
	client._on_net_state(Bridge.serialize_state(host.state, host._shared_log, awaiting, -1, 1, [],
			Bridge.flow_of(host.controller, 1)))


func _menu_size(combat: Node) -> int:
	return combat.main_action_menu.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()


func _forced(combat: Node) -> Array:
	return combat.get_children().filter(func(c: Node) -> bool:
		return "forced_swap" in c and c.forced_swap and not c.is_queued_for_deletion())


func test_both_sides_see_the_same_time_and_the_warning() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	host._process(0.0)
	client._process(0.0)
	assert_bool(host.turn_clock.visible).is_true()
	assert_str(host.turn_clock.text()).is_equal("30 s")
	assert_str(client.turn_clock.text()).is_equal("30 s")
	host._process(21.0)
	## A mensagem do host manda no relógio do cliente.
	client._apply_clock(Bridge.flow_of(host.controller, 1).clock)
	client._process(0.0)
	assert_str(host.turn_clock.text()).is_equal("9 s!")
	assert_str(client.turn_clock.text()).is_equal("9 s!")
	assert_bool(client.turn_clock.is_urgent()).is_true()


func test_client_clock_only_shows_and_stops_when_the_host_stops() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	client._process(100.0)
	assert_object(host.current_unit).is_same(host.units[1])
	assert_str(client.turn_clock.text()).is_equal("0 s!")
	var clock: Dictionary = Bridge.flow_of(host.controller, 1).clock
	clock.running = false
	clock.left = 12.0
	client._apply_clock(clock)
	client._process(5.0)
	assert_str(client.turn_clock.text()).is_equal("12 s")


func test_timeout_closes_the_client_menu_and_aim() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	client._enter_target_mode(null)
	client._press_pos = client.units[1].grid_pos
	client._drag_mode = "unit"
	host._process(30.0)
	assert_object(host.current_unit).is_same(host.units[0])
	assert_bool(host.units[1].is_defending).is_true()
	_sync(host, client)
	assert_str(client.pending_mode).is_empty()
	assert_str(client._drag_mode).is_empty()
	assert_object(client._press_pos).is_equal(client.INVALID_CELL)
	assert_int(_menu_size(client)).is_equal(0)
	assert_str(client.time_up_text()).is_equal("Tempo esgotado")
	assert_str(host.time_up_text()).is_equal("Tempo esgotado")


func test_host_timeout_closes_its_own_menu_and_cursor() -> void:
	var host := _combat("host")
	_turn_of(host, 0)
	host._enter_target_mode(null)
	host.cursor.enter()
	host._process(30.0)
	assert_str(host.pending_mode).is_empty()
	assert_bool(host.cursor.active).is_false()
	assert_int(_menu_size(host)).is_equal(0)


func test_request_that_crossed_the_timeout_is_ignored() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	var serial: int = client._net_clock.turn
	host._process(30.0)
	_turn_of(host, 1)
	host._on_net_request({"type": "defend", "turn": serial})
	assert_object(host.current_unit).is_same(host.units[1])
	assert_bool(host.units[1].is_defending).is_false()
	host._on_net_request({"type": "defend", "turn": host.controller.turn_serial})
	assert_object(host.current_unit).is_same(host.units[0])


func test_client_forced_swap_is_chosen_when_its_time_ends() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	host.units[1].creature.vida.current_value = 0
	_sync(host, client)
	assert_int(_forced(client).size()).is_equal(1)
	host._process(30.0)
	assert_str(host.units[1].creature.creature_name).is_equal("ClienteReserva")
	_sync(host, client)
	assert_array(_forced(client)).is_empty()
	assert_str(client.time_up_text()).is_equal("Tempo esgotado")


func test_host_forced_swap_bag_closes_when_its_time_ends() -> void:
	var host := _combat("host")
	_turn_of(host, 1)
	host.units[0].creature.vida.current_value = 0
	## O aviso de quem derrubou a criatura fora da vez dela.
	host._on_forced_swap_needed()
	assert_int(_forced(host).size()).is_equal(1)
	host._process(30.0)
	assert_str(host.units[0].creature.creature_name).is_equal("HostReserva")
	assert_array(_forced(host)).is_empty()
