extends GdUnitTestSuite
## Story 8.4 pela cena de combate: a bolsa em rede (abre na vez, fecha sozinha,
## mostra o time da luta), a recusa com texto, as reservas do adversário e o
## inventário do save intacto.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const Bridge := preload("res://systems/net/combat_net_bridge.gd")

var _player_before: PlayerData


func before_test() -> void:
	_player_before = GameState.player
	GameState.player = null


func after_test() -> void:
	GameState.player = _player_before
	Dice.world.randomize()


func _creature(nick: String, species: StringName) -> CreatureData:
	var creature := CreatureFactory.from_species(species, 10)
	creature.creature_name = nick
	return creature


func _items() -> Array[ItemStackData]:
	return Bridge.read_items([{"id": "pocao_pequena", "quantity": 1}, {"id": "agua_de_coco", "quantity": 1}])


func _combat(mode: String) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.local_side = 0 if mode == "host" else 1
	combat.arena_seed = 77
	combat.forced_seed = 7
	combat.grants_creature_xp = false
	var hosts: Array[CreatureData] = [_creature("HostAtiva", &"lobo_sombrio")]
	if mode == "host":
		hosts.append(_creature("HostReserva", &"slime"))
		combat.team_items = [_items(), _items()]
	else:
		combat.team_items = [[], _items()]
		combat.rival_reserves = 1
	var clients: Array[CreatureData] = [_creature("ClienteAtiva", &"slime"), _creature("ClienteReserva", &"lobo_sombrio")]
	add_child(combat)
	combat.start_combat(hosts, clients)
	return combat


func _turn_of(host: Node, side: int) -> void:
	for i in 4:
		if host.current_unit.team == side:
			return
		host.controller.submit(CombatController.command(&"defend", host.state.index_of(host.current_unit)))
	assert_int(host.current_unit.team).is_equal(side)


func _sync(host: Node, client: Node, notice: Array = []) -> void:
	var awaiting: bool = host.controller.phase() == CombatController.Phase.AWAITING_COMMAND
	client._on_net_state(Bridge.serialize_state(host.state, host._shared_log, awaiting, -1, 1, notice))


func _bags(combat: Node) -> Array:
	return combat.get_children().filter(func(c: Node) -> bool: return "combat_inventory" in c and not c.is_queued_for_deletion())


func _bag_button(combat: Node) -> Button:
	for child in combat.main_action_menu.get_children():
		if not child.is_queued_for_deletion() and child.text.begins_with("Bolsa"):
			return child
	return null


func test_bag_opens_on_own_turn_with_the_fight_team_and_no_points() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	assert_bool(_bag_button(client).disabled).is_false()
	client.units[1].creature.pending_attribute_points = 2
	client._open_combat_bag()
	var bag: CanvasLayer = _bags(client)[0]
	assert_bool(bag.visible).is_true()
	assert_array(bag.combat_inventory.tamed_creatures.map(func(c: CreatureData) -> String: return c.creature_name)).is_equal(["ClienteAtiva", "ClienteReserva"])
	assert_array(bag.bench_creatures).is_equal(client.state.side_state(1).bench)
	assert_int(bag.combat_inventory.healing_items.size()).is_equal(2)
	bag._refresh()
	var labels: Array = bag.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_bool(labels.any(func(t: String) -> bool: return t.contains("ClienteAtiva"))).is_true()
	assert_bool(labels.any(func(t: String) -> bool: return t.contains("ponto"))).is_false()
	bag._show_creature_detail(client.units[1].creature)
	assert_int(bag._attribute_points_container.get_child_count()).is_equal(0)


func test_bag_does_not_open_on_the_other_turn_and_closes_when_it_passes() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	_sync(host, client)
	client._open_combat_bag()
	assert_array(_bags(client)).is_empty()
	host._open_combat_bag()
	assert_int(_bags(host).size()).is_equal(1)
	_turn_of(host, 1)
	assert_array(_bags(host)).is_empty()
	_sync(host, client)
	client._open_combat_bag()
	assert_int(_bags(client).size()).is_equal(1)
	_turn_of(host, 0)
	_sync(host, client)
	assert_array(_bags(client)).is_empty()


func test_bag_closes_when_the_match_ends() -> void:
	var host := _combat("host")
	_turn_of(host, 0)
	host._open_combat_bag()
	host.stop_net_input()
	assert_array(_bags(host)).is_empty()


func test_client_item_and_swap_go_as_id_and_index_and_show_on_both() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	host.units[1].creature.vida.current_value = 1
	host._on_net_request({"type": "use_item", "item_id": "pocao_pequena"})
	host._on_net_request({"type": "swap", "bench_index": 0})
	_sync(host, client)
	assert_str(client.units[1].creature.creature_name).is_equal("ClienteReserva")
	assert_str(client._player_panel.name_text()).is_equal("ClienteReserva")
	assert_int(client.state.side_state(1).bag.size()).is_equal(1)
	var left := BalanceConfig.current().bonus_actions_per_combat - 2
	assert_int(client.state.side_state(1).bonus_actions).is_equal(left)
	assert_str(_bag_button(client).text).is_equal("Bolsa (%d/%d)" % [left, BalanceConfig.current().bonus_actions_per_combat])


func test_refusal_gives_the_menu_back_with_the_reason() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	_sync(host, client, ["PVP.ACTION_REFUSED", {}])
	assert_str(client.inspect_label.text).is_equal("Esse pedido não valeu. Escolha outra ação.")
	assert_object(_bag_button(client)).is_not_null()
	client._request(&"defend")
	assert_str(client.inspect_label.text).is_equal(tr("COMBAT.HUD.INSPECT_HINT"))


func test_host_keeps_the_client_refusal_to_itself() -> void:
	var host := _combat("host")
	_turn_of(host, 1)
	var hint: String = host.inspect_label.text
	var log_before: Array = host._shared_log.duplicate()
	host._on_net_request({"type": "use_item", "item_id": "agua_de_coco"})
	assert_str(host.inspect_label.text).is_equal(hint)
	assert_array(host._shared_log).is_equal(log_before)


func test_rival_reserves_in_the_hud() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	assert_str(client._reserve_label.text).is_equal("Reservas do adversário: 1")
	assert_str(host._reserve_label.text).is_equal("Reservas do adversário: 1")


func test_pvp_item_never_touches_the_save_inventory() -> void:
	var player := PlayerData.new()
	player.inventory.add_item(ContentDB.item(&"pocao_pequena"), 1)
	GameState.player = player
	var host := _combat("host")
	_turn_of(host, 0)
	host._request(&"use_item", {"item_id": &"pocao_pequena"})
	assert_int(host.state.side_state(0).bag.size()).is_equal(1)
	assert_int(player.inventory.healing_items.size()).is_equal(1)
	assert_int(player.inventory.healing_items[0].quantity).is_equal(1)
