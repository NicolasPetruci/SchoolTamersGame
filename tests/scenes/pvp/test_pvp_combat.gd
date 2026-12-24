extends GdUnitTestSuite
## Story 8.3 pela cena de combate: perspectiva de cada lado, o cliente que não
## decide nada, o pedido no host, a fuga e o save intacto.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const Bridge := preload("res://systems/net/combat_net_bridge.gd")
const ARENA_SEED := 77


func after_test() -> void:
	Dice.world.randomize()


func _team(species: StringName) -> Array[CreatureData]:
	var team: Array[CreatureData] = [CreatureFactory.from_species(species)]
	return team


## Sem conexão: a ponte não manda nada, o resto do combate roda igual.
func _combat(mode: String, hosts: Array[CreatureData] = [], clients: Array[CreatureData] = []) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.local_side = 0 if mode == "host" else 1
	combat.arena_seed = ARENA_SEED
	combat.forced_seed = 7
	combat.grants_creature_xp = false
	add_child(combat)
	combat.start_combat(_team(&"lobo_sombrio") if hosts.is_empty() else hosts,
			_team(&"slime") if clients.is_empty() else clients)
	return combat


func _menu_size(combat: Node) -> int:
	return combat.main_action_menu.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()


func _snapshot(host: Node) -> Dictionary:
	var awaiting: bool = host.controller.phase() == CombatController.Phase.AWAITING_COMMAND
	return Bridge.serialize_state(host.state, host._shared_log, awaiting, Bridge.winner_side(host.state))


## Passa a vez no host até ser a do lado `side`.
func _turn_of(host: Node, side: int) -> void:
	for i in 4:
		if host.current_unit.team == side:
			return
		host.controller.submit(CombatController.command(&"defend", host.state.index_of(host.current_unit)))
	assert_int(host.current_unit.team).is_equal(side)


func test_both_sides_build_the_same_arena_and_units() -> void:
	var host := _combat("host")
	var client := _combat("client")
	assert_object(client.grid_size).is_equal(host.grid_size)
	assert_dict(client.valid_cells).is_equal(host.valid_cells)
	assert_dict(client.terrain_obstacles).is_equal(host.terrain_obstacles)
	assert_dict(client.trees).is_equal(host.trees)
	assert_int(client.units.size()).is_equal(2)
	for i in 2:
		assert_int(client.units[i].team).is_equal(i)
		assert_object(client.units[i].grid_pos).is_equal(host.units[i].grid_pos)
	## O cliente não rola iniciativa nem tem vez antes do estado do host.
	assert_object(client.current_unit).is_null()


func test_each_side_sees_its_own_creature_as_its_own() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	client._on_net_state(_snapshot(host))
	assert_bool(client._is_local_player_turn()).is_true()
	assert_bool(host._is_local_player_turn()).is_false()
	assert_int(_menu_size(client)).is_greater(0)
	assert_int(_menu_size(host)).is_equal(0)
	assert_object(client._hud_tracked_unit).is_same(client.units[1])
	assert_object(host._hud_tracked_unit).is_same(host.units[0])
	assert_str(client._side_name(client.units[1])).is_equal(tr("COMBAT.HUD.SIDE_PLAYER"))
	assert_str(client._side_name(client.units[0])).is_equal(tr("COMBAT.HUD.SIDE_ENEMY"))
	assert_float(CombatArena.vision_factor(client.state, client.units[1].grid_pos, client.local_side)).is_equal(1.0)


func test_client_request_waits_for_the_host() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	client._on_net_state(_snapshot(host))
	var before := Dice.save_state()
	client._request(&"defend")
	assert_array(Dice.save_state()).is_equal(before)
	assert_bool(client.units[1].is_defending).is_false()
	assert_int(_menu_size(client)).is_equal(0)
	assert_bool(client._is_local_player_turn()).is_false()


func test_host_ignores_bad_and_out_of_turn_requests() -> void:
	var host := _combat("host")
	_turn_of(host, 0)
	var before := _snapshot(host)
	var dice := Dice.save_state()
	host._on_net_request({"type": "defend"})
	host._on_net_request("lixo")
	assert_dict(_snapshot(host)).is_equal(before)
	_turn_of(host, 1)
	before = _snapshot(host)
	dice = Dice.save_state()
	host._on_net_request({"type": "basic_attack", "cell": [999, 999]})
	assert_dict(_snapshot(host)).is_equal(before)
	assert_array(Dice.save_state()).is_equal(dice)


func test_host_does_not_act_on_the_client_turn() -> void:
	var host := _combat("host")
	_turn_of(host, 1)
	var before := _snapshot(host)
	host._request(&"defend")
	assert_dict(_snapshot(host)).is_equal(before)


func test_flee_is_defeat_for_who_fled() -> void:
	var host := _combat("host")
	var client := _combat("client")
	var won := [null, null]
	host.finished.connect(func(v: bool) -> void: won[0] = v)
	client.finished.connect(func(v: bool) -> void: won[1] = v)
	_turn_of(host, 1)
	## O crítico 1 faz a fuga falhar; tenta até sair.
	for i in 20:
		host._on_net_request({"type": "flee"})
		if host._net_over:
			break
		_turn_of(host, 1)
	assert_bool(host.units[1].has_fled).is_true()
	client._on_net_state(_snapshot(host))
	assert_bool(won[0]).is_true()
	assert_bool(won[1]).is_false()
	assert_int(client.outcome).is_equal(client.Outcome.FUGA)
	assert_int(_menu_size(client)).is_equal(0)


func test_pvp_gives_no_xp_and_leaves_the_originals_alone() -> void:
	var original := CreatureFactory.from_species(&"lobo_sombrio")
	original.vida.current_value = 5
	var before := SaveSerializer.creature_to_dict(original)
	var hosts := Bridge.read_team(Bridge.pack_team([original]))
	var host := _combat("host", hosts)
	_turn_of(host, 0)
	host.units[1].creature.vida.current_value = 0
	host._request(&"defend")
	assert_bool(host._net_over).is_true()
	assert_int(host.outcome).is_equal(host.Outcome.VITORIA)
	assert_int(hosts[0].current_xp).is_equal(original.current_xp)
	assert_dict(SaveSerializer.creature_to_dict(original)).is_equal(before)
