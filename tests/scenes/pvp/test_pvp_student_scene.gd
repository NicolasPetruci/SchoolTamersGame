extends GdUnitTestSuite
## Story 8.5 pela cena de combate, host e cliente: o painel e o Intervir na vez
## do outro, o prompt com o anel só no dono, a espera no outro, a bolsa da troca
## obrigatória e os menus que um estado novo não fecha.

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


func _student(nick: String) -> StudentData:
	var student := StudentFactory.create(nick, 0, &"orc", [], [], &"mago", StudentData.Ambition.MILITAR, {CombatAttributes.AttributeType.SENTIDOS: 1}, 1)
	student.known_skills.assign([&"cura_rapida", &"ataque_rapido"])
	student.active_skills.clear()
	for stat: Stat in [student.vigor, student.energia]:
		stat.max_value = 30
		stat.current_value = 30
	return student


func _combat(mode: String) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.local_side = 0 if mode == "host" else 1
	combat.arena_seed = 77
	combat.forced_seed = 7
	combat.grants_creature_xp = false
	combat.team_items = [Bridge.read_items([{"id": "pocao_pequena", "quantity": 2}]), Bridge.read_items([{"id": "pocao_pequena", "quantity": 2}])]
	combat.team_students = [_student("Lia"), _student("Bia")]
	var hosts: Array[CreatureData] = [_creature("HostAtiva")]
	if mode == "host":
		hosts.append(_creature("HostReserva"))
	else:
		combat.team_items[0] = [] as Array[ItemStackData]
		combat.rival_reserves = 1
		combat.team_students[0] = StudentData.new()
		combat.team_students[0].student_name = "Lia"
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


## O estado que o host mandaria agora.
func _sync(host: Node, client: Node, notice: Array = []) -> void:
	var awaiting: bool = host.controller.phase() == CombatController.Phase.AWAITING_COMMAND
	client._on_net_state(Bridge.serialize_state(host.state, host._shared_log, awaiting, -1, 1, notice,
			Bridge.flow_of(host.controller, 1)))


## Os dois colados, para o ataque básico alcançar.
func _adjacent(host: Node) -> void:
	for pos: Vector2i in host.valid_cells:
		if pos != host.units[0].grid_pos and CombatState.grid_distance(pos, host.units[0].grid_pos) == 1 \
				and not host.state.is_movement_blocked(pos):
			host.units[1].grid_pos = pos
			return


func _miss(host: Node) -> void:
	_adjacent(host)
	var attacker: CombatUnit = host.current_unit
	var target: CombatUnit = host.units[1 - attacker.team]
	target.is_defending = false
	target.dodges_remaining = 1
	target.creature.dodge_class = 100
	Dice.set_seed(1)
	host.controller.submit(CombatController.command(&"basic_attack", host.state.index_of(attacker), {"cell": target.grid_pos}))


func _waiting(combat: Node) -> String:
	for child in combat.action_panel.get_children():
		if child is Label and not child.is_queued_for_deletion():
			return child.text
	return ""


func _forced(combat: Node) -> Array:
	return combat.get_children().filter(func(c: Node) -> bool:
		return "forced_swap" in c and c.forced_swap and not c.is_queued_for_deletion())


func test_each_side_sees_its_student_and_the_other_only_by_name() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	_sync(host, client)
	assert_str(host._student_panel._name_label.text).is_equal("Lia")
	assert_str(client._student_panel._name_label.text).is_equal("Bia")
	assert_str(client._reserve_label.text).contains("Aluno Lia: ação pronta")
	assert_str(host._reserve_label.text).contains("Aluno Bia: ação pronta")


func test_client_intervene_menu_opens_on_the_other_turn_and_survives_a_new_state() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	_sync(host, client)
	client._open_student_menu()
	assert_bool(client._student_menu.is_open()).is_true()
	## Atacar (depois das 4 vagas de skill) com um alvo só vai direto; a Cura
	## está desabilitada (vida cheia).
	## Ferida, mas longe de cair com o golpe do aluno.
	host.units[1].creature.vida.current_value = host.units[1].creature.vida.max_value - 1
	_sync(host, client)
	assert_bool(client._student_menu.is_open()).is_true()
	assert_bool(client._student_menu.option_buttons()[0].disabled).is_false()
	## A ação do host no meio não fecha o menu do cliente.
	host._on_student_action_chosen({"action": &"attack"}, 1)
	_sync(host, client)
	assert_bool(client._student_menu.is_open()).is_true()
	assert_str(client._reserve_label.text).contains("Aluno Lia: ação gasta")
	## A do próprio cliente vale pelo pedido: sem ação, o menu fecha.
	host._on_net_request({"type": "student_action", "action": "skill", "skill_id": "cura_rapida"})
	_sync(host, client)
	assert_bool(client._student_menu.is_open()).is_false()
	assert_bool(client._student_panel.is_action_lit()).is_false()


func test_new_state_keeps_the_client_aim_and_bag() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_sync(host, client)
	client._enter_target_mode(null)
	_sync(host, client)
	assert_str(client.pending_mode).is_equal("target_attack")
	client._open_combat_bag()
	host._on_student_action_chosen({"action": &"attack"}, 1)
	_sync(host, client)
	assert_bool(client._combat_bag_open).is_true()
	assert_bool(is_instance_valid(client._combat_bag) and not client._combat_bag.is_queued_for_deletion()).is_true()


func test_host_keeps_its_aim_when_the_client_intervenes() -> void:
	var host := _combat("host")
	_turn_of(host, 0)
	host._enter_target_mode(null)
	host._on_net_request({"type": "student_action", "action": "attack", "target": 0})
	assert_str(host.pending_mode).is_equal("target_attack")


func test_window_shows_ring_to_the_owner_and_waiting_to_the_other() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	_miss(host)
	_sync(host, client)
	assert_bool(client._reaction_prompt.is_open()).is_true()
	assert_bool(client._reaction_prompt.ring_visible()).is_true()
	assert_float(client._reaction_prompt.seconds_left()).is_equal(15.0)
	assert_bool(host._reaction_prompt.is_open()).is_false()
	assert_str(_waiting(host)).is_equal("Aguardando o outro jogador")
	assert_bool(host._intervene_open()).is_false()
	## O relógio é do host: o do cliente chegar a zero não decide nada.
	client._reaction_prompt._process(20.0)
	assert_bool(host.controller.is_reaction_window_open()).is_true()
	assert_bool(client._reaction_prompt.is_open()).is_true()
	host._process(20.0)
	assert_bool(host.controller.is_reaction_window_open()).is_false()
	assert_bool(host.state.student_action_ready(1)).is_true()
	_sync(host, client)
	assert_bool(client._reaction_prompt.is_open()).is_false()


func test_client_answer_closes_the_prompt_and_a_refusal_brings_it_back() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	_miss(host)
	_sync(host, client)
	client._reaction_prompt.press(0)
	assert_bool(client._reaction_prompt.is_open()).is_false()
	_sync(host, client)
	assert_bool(client._reaction_prompt.is_open()).is_false()
	_sync(host, client, ["PVP.ACTION_REFUSED", {}])
	assert_bool(client._reaction_prompt.is_open()).is_true()
	host._on_net_request({"type": "student_reaction", "accept": true, "skill_id": "ataque_rapido",
			"window": host.controller.window_info().id})
	_sync(host, client)
	assert_bool(client._reaction_prompt.is_open()).is_false()
	assert_bool(client.state.student_action_ready(1)).is_false()


func test_host_window_has_ring_and_client_waits() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_miss(host)
	_sync(host, client)
	assert_bool(host._reaction_prompt.is_open()).is_true()
	assert_bool(host._reaction_prompt.ring_visible()).is_true()
	assert_bool(client._reaction_prompt.is_open()).is_false()
	assert_str(_waiting(client)).is_equal("Aguardando o outro jogador")
	host._reaction_prompt.decline()
	assert_bool(host.controller.is_reaction_window_open()).is_false()


func test_forced_swap_bag_for_the_owner_and_waiting_for_the_other() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 0)
	_adjacent(host)
	host.units[1].creature.vida.current_value = 1
	host.units[1].dodges_remaining = 0
	Dice.set_seed(57)
	host._request(&"basic_attack", {"cell": host.units[1].grid_pos})
	_sync(host, client)
	assert_array(_forced(host)).is_empty()
	assert_str(_waiting(host)).is_equal("Aguardando o outro jogador escolher a próxima criatura")
	assert_int(_forced(client).size()).is_equal(1)
	var bag: CanvasLayer = _forced(client)[0]
	assert_bool(bag._bottom_row.visible).is_false()
	await get_tree().process_frame
	var focused := get_viewport().gui_get_focus_owner()
	assert_bool(focused != null and bag.is_ancestor_of(focused)).is_true()
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	get_viewport().push_input(cancel)
	_sync(host, client)
	assert_array(_forced(client)).is_equal([bag])
	host._on_net_request({"type": "forced_swap", "bench_index": 0})
	_sync(host, client)
	assert_array(_forced(client)).is_empty()
	assert_str(client.units[1].creature.creature_name).is_equal("ClienteReserva")


func test_host_chooses_its_substitute() -> void:
	var host := _combat("host")
	var client := _combat("client")
	_turn_of(host, 1)
	_adjacent(host)
	host.units[0].creature.vida.current_value = 1
	host.units[0].dodges_remaining = 0
	host.state.student_action_available[0] = false
	Dice.set_seed(57)
	host.controller.submit(CombatController.command(&"basic_attack", 1, {"cell": host.units[0].grid_pos}))
	_sync(host, client)
	assert_str(_waiting(client)).is_equal("Aguardando o outro jogador escolher a próxima criatura")
	var bag: CanvasLayer = _forced(host)[0]
	bag._on_creature_swap_pressed(bag.bench_creatures[0])
	assert_str(host.units[0].creature.creature_name).is_equal("HostReserva")
	assert_array(_forced(host)).is_empty()
	assert_array(host.controller.pending_forced_swaps()).is_empty()


func test_end_of_match_closes_everything() -> void:
	var host := _combat("host")
	_turn_of(host, 1)
	_miss(host)
	host.stop_net_input()
	assert_bool(host._reaction_prompt.is_open()).is_false()
	assert_bool(host._intervene_open()).is_false()
	assert_array(_forced(host)).is_empty()
