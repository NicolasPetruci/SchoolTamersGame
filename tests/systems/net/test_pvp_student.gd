extends GdUnitTestSuite
## Story 8.5 sem cena: o aluno de cada lado (Intervir e reações), o relógio da
## janela, a troca obrigatória, o vencedor com banco, o que o cliente pode pedir
## (inclusive pedidos hostis) e o que passa no fio.

const Bridge := preload("res://systems/net/combat_net_bridge.gd")
const PvpMatch := preload("res://scenes/pvp/pvp_match.gd")
const ITEM := &"pocao_pequena"

var state: CombatState
var events: CombatEvents
var controller: CombatController
var lines: Array[String]
var opened: Array
var needed: Array


func before_test() -> void:
	Dice.set_seed(3)
	lines = []
	opened = []
	needed = []
	state = _state("host")
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	events.message_logged.connect(func(text: String) -> void: lines.append(text))
	controller.reaction_window_opened.connect(func(ctx: Dictionary) -> void: opened.append(ctx))
	controller.forced_swap_needed.connect(func() -> void: needed.append(true))


func after_test() -> void:
	Dice.world.randomize()


func _creature(nick: String) -> CreatureData:
	var creature := CreatureFactory.from_species(&"lobo_sombrio", 10)
	creature.creature_name = nick
	return creature


func _student(nick: String) -> StudentData:
	var s := StudentData.new()
	s.student_name = nick
	s.vida = Stat.new(18)
	s.vigor = Stat.new(30)
	s.energia = Stat.new(30)
	s.energy_resource_key = "RESOURCE.MANA"
	s.attributes.add_value(CombatAttributes.AttributeType.COMBATE, 3)
	s.known_skills.assign([&"cura_rapida", &"ataque_rapido", &"defesa_rapida", &"atrapalhar"])
	return s


## Arena 5x5; cada lado com a ativa, uma reserva, um item e um aluno, colados.
func _state(mode: String) -> CombatState:
	var out := CombatState.new()
	out.network_mode = mode
	out.grid_size = Vector2i(5, 5)
	for x in 5:
		for y in 5:
			out.valid_cells[Vector2i(x, y)] = true
	for team in 2:
		var side := out.side_state(team)
		var tag := "Host" if team == 0 else "Cliente"
		side.roster[0] = _creature(tag + "Ativa")
		side.roster[1] = _creature(tag + "Reserva")
		side.bench.append(side.roster[1])
		var stack := ItemStackData.new()
		stack.item = ContentDB.item(ITEM)
		stack.quantity = 2
		side.bag.append(stack)
		side.student = _student("Aluno" + tag)
		var unit := CombatUnit.new()
		unit.creature = side.roster[0]
		unit.team = team
		unit.grid_pos = Vector2i(1 + team, 1)
		unit.dodges_remaining = 0
		out.units.append(unit)
	out.turn_order.assign(out.units)
	return out


## A primeira rodada, com a vez do lado `side`.
func _start(side: int = 1) -> void:
	state.turn_index = side - 1
	state.round_number = 1
	controller.begin_first_round()
	controller.start_next_turn()
	assert_object(state.current_unit).is_same(state.units[side])


func _actor() -> int:
	return state.index_of(state.current_unit)


## A criatura da vez erra o ataque básico na outra.
func _force_miss() -> void:
	var target := state.units[1 - state.current_unit.team]
	target.dodges_remaining = 1
	target.creature.dodge_class = 100
	Dice.set_seed(1)
	controller.submit(CombatController.command(&"basic_attack", _actor(), {"cell": target.grid_pos}))


func _raw(raw: Dictionary, side: int) -> Dictionary:
	return Bridge.sanitize_command(raw, state, side, controller.window_info())


func _ask(raw: Dictionary, side: int) -> bool:
	var command := _raw(raw, side)
	return not command.is_empty() and controller.submit(command)


func test_both_sides_get_the_round_action() -> void:
	_start()
	assert_bool(state.student_action_ready(0)).is_true()
	assert_bool(state.student_action_ready(1)).is_true()


func test_each_side_intervenes_once_even_out_of_turn() -> void:
	_start(1)
	var enemy_hp := state.units[1].creature.vida.current_value
	## O host, fora da vez, ataca a criatura do cliente.
	Dice.set_seed(57)  ## 20 natural
	assert_bool(controller.submit(CombatController.student_command(0, &"attack", {"target": 1}))).is_true()
	assert_int(state.units[1].creature.vida.current_value).is_less(enemy_hp)
	assert_bool(state.student_action_ready(0)).is_false()
	assert_bool(state.student_action_ready(1)).is_true()
	assert_bool(controller.submit(CombatController.student_command(0, &"attack", {"target": 1}))).is_false()
	assert_bool(_ask({"type": "student_action", "action": "attack", "target": 0}, 1)).is_true()
	assert_bool(state.student_action_ready(1)).is_false()
	assert_object(state.current_unit).is_same(state.units[1])


func test_client_item_and_heal_use_its_own_side() -> void:
	_start(0)
	state.units[1].creature.vida.current_value = 2
	assert_bool(_ask({"type": "student_action", "action": "item", "item_id": String(ITEM)}, 1)).is_true()
	assert_int(state.units[1].creature.vida.current_value).is_greater(2)
	assert_int(state.side_state(1).bag[0].quantity).is_equal(1)
	assert_int(state.side_state(0).bag[0].quantity).is_equal(2)
	assert_int(state.side_state(1).bonus_actions).is_equal(BalanceConfig.current().bonus_actions_per_combat - 1)

	controller.start_new_round()
	state.units[1].creature.vida.current_value = 2
	var energy: int = state.side_state(1).student.energia.current_value
	assert_bool(_ask({"type": "student_action", "action": "skill", "skill_id": "cura_rapida"}, 1)).is_true()
	assert_int(state.units[1].creature.vida.current_value).is_greater(2)
	assert_int(state.side_state(1).student.energia.current_value).is_less(energy)
	assert_int(state.side_state(0).student.energia.current_value).is_equal(30)


func test_side_from_the_request_is_ignored() -> void:
	_start(0)
	var command := _raw({"type": "student_action", "action": "attack", "target": 0, "side": 0, "actor": 0}, 1)
	assert_int(command.side).is_equal(1)
	assert_int(command.actor).is_equal(-1)


func test_hostile_student_requests_are_refused() -> void:
	_start(0)
	state.side_state(1).student.known_skills.assign([&"cura_rapida", &"ataque_rapido"])
	var bad: Array = [
		{"type": "student_action"}, {"type": "student_action", "action": 3}, {"type": "student_action", "action": "x"},
		{"type": "student_action", "action": "attack"}, {"type": "student_action", "action": "attack", "target": "0"},
		{"type": "student_action", "action": "attack", "target": 1}, {"type": "student_action", "action": "attack", "target": 9},
		{"type": "student_action", "action": "attack", "target": -1},
		{"type": "student_action", "action": "skill"}, {"type": "student_action", "action": "skill", "skill_id": "x".repeat(500)},
		{"type": "student_action", "action": "skill", "skill_id": "atrapalhar"},
		{"type": "student_action", "action": "skill", "skill_id": "ataque_rapido"},
		{"type": "student_action", "action": "skill", "skill_id": "apaziguar", "target": 0},
		## Vida cheia.
		{"type": "student_action", "action": "skill", "skill_id": "cura_rapida"},
		{"type": "student_action", "action": "item"}, {"type": "student_action", "action": "item", "item_id": "nao_existe"},
		{"type": "student_action", "action": "item", "item_id": 5},
		{"type": "student_reaction", "accept": false}, {"type": "student_reaction", "accept": false, "window": 1},
		{"type": "forced_swap", "bench_index": 0}, {"type": "forced_swap"},
	]
	for raw: Dictionary in bad:
		assert_dict(_raw(raw, 1)).override_failure_message("aceitou %s" % [raw]).is_empty()
	assert_dict(Bridge.sanitize_command({"type": "student_action", "action": "attack", "target": 0}, state, 7)).is_empty()
	state.side_state(1).student = null
	assert_dict(_raw({"type": "student_action", "action": "attack", "target": 0}, 1)).is_empty()


func test_window_opens_only_for_the_side_that_was_hit_and_only_it_answers() -> void:
	_start(0)
	_force_miss()
	assert_int(opened.size()).is_equal(1)
	assert_int(opened[0].side).is_equal(1)
	assert_bool(state.student_action_ready(1)).is_true()
	var id: int = opened[0].id
	assert_bool(_ask({"type": "student_reaction", "accept": false, "window": id}, 0)).is_false()
	for raw: Dictionary in [
			{"type": "student_reaction", "accept": true, "window": id, "skill_id": "defesa_rapida"},
			{"type": "student_reaction", "accept": "sim", "window": id, "skill_id": "ataque_rapido"},
			{"type": "student_reaction", "accept": true, "window": id + 1, "skill_id": "ataque_rapido"},
			{"type": "student_reaction", "accept": true, "window": "1", "skill_id": "ataque_rapido"},
			{"type": "student_reaction", "accept": true, "skill_id": "ataque_rapido"}]:
		assert_dict(_raw(raw, 1)).override_failure_message("aceitou %s" % [raw]).is_empty()
	## Com a janela aberta nada mais anda.
	assert_bool(controller.submit(CombatController.command(&"defend", _actor()))).is_false()
	assert_bool(controller.submit(CombatController.student_command(0, &"attack", {"target": 1}))).is_false()
	assert_bool(_ask({"type": "student_reaction", "accept": true, "window": id, "skill_id": "ataque_rapido"}, 1)).is_true()
	assert_bool(state.student_action_ready(1)).is_false()
	assert_object(state.current_unit).is_same(state.units[1])


func test_late_answer_of_an_old_window_does_not_answer_the_next() -> void:
	_start(0)
	_force_miss()
	var old: int = opened[0].id
	assert_bool(controller.submit(CombatController.reaction_command(1, &"", false, old))).is_true()
	controller.start_new_round()
	_force_miss()  ## agora o cliente erra o host
	assert_int(opened[1].side).is_equal(0)
	assert_int(opened[1].id).is_greater(old)
	assert_bool(controller.submit(CombatController.reaction_command(0, &"", false, old))).is_false()
	assert_bool(controller.is_reaction_window_open()).is_true()


func test_expired_window_counts_as_refusal_on_both_sides() -> void:
	controller.reaction_time_limit = 0.5
	_start(0)
	for side in [1, 0]:
		_force_miss()
		assert_int(controller.window_info().side).is_equal(side)
		controller.tick_reaction(0.3)
		assert_bool(controller.is_reaction_window_open()).is_true()
		controller.tick_reaction(0.3)
		assert_bool(controller.is_reaction_window_open()).is_false()
		assert_bool(state.student_action_ready(side)).is_true()
		assert_bool(lines.any(func(line: String) -> bool: return line.ends_with("guarda a ação."))).is_true()
		lines.clear()


func test_default_window_is_fifteen_seconds_and_solo_has_no_clock() -> void:
	assert_float(BalanceConfig.current().reaction_window_sec).is_equal(15.0)
	_start(0)
	_force_miss()
	assert_float(controller.window_info().left).is_equal(15.0)
	controller.submit(CombatController.reaction_command(1, &"", false))
	state.network_mode = "local"
	state.side_state(1).student = null
	controller.start_new_round()
	_force_miss()  ## o lado 1 erra o lado 0
	assert_float(controller.window_info().limit).is_equal(0.0)
	controller.tick_reaction(999.0)
	assert_bool(controller.is_reaction_window_open()).is_true()


func test_defense_holds_the_command_and_nullifies_for_either_side() -> void:
	_start(0)
	var attack_index := -1
	for i in state.units[0].creature.attacks.size():
		if not state.units[0].creature.attacks[i].is_area_effect:
			attack_index = i
	controller.submit(CombatController.command(&"technique", 0, {"cell": state.units[1].grid_pos, "attack_index": attack_index}))
	assert_bool(controller.is_reaction_window_open()).is_true()
	assert_int(controller.window_info().side).is_equal(1)
	assert_array(controller.window_info().options).contains([&"defesa_rapida"])
	var vigor: int = state.side_state(1).student.vigor.current_value
	var energy: int = state.side_state(1).student.energia.current_value
	Dice.set_seed(1)
	assert_bool(_ask({"type": "student_reaction", "accept": true, "window": controller.window_info().id,
			"skill_id": "defesa_rapida"}, 1)).is_true()
	assert_bool(state.student_action_ready(1)).is_false()
	assert_int(state.side_state(1).student.vigor.current_value + state.side_state(1).student.energia.current_value).is_less(vigor + energy)
	## O comando guardado rodou e o turno passou.
	assert_object(state.current_unit).is_same(state.units[1])


## 1 natural do host: o cliente vê um erro e o host leva o contra-ataque.
func test_both_windows_open_one_at_a_time_struck_side_first() -> void:
	_start(0)
	controller.reactions._on_hit_landed({"attacker": state.units[1], "target": state.units[0], "kind": &"basic"})
	controller.reactions.take_post_command_windows()
	Dice.set_seed(24)  ## 1 natural
	controller.submit(CombatController.command(&"basic_attack", 0, {"cell": state.units[1].grid_pos}))
	assert_int(opened.size()).is_equal(1)
	assert_int(opened[0].side).is_equal(0)
	controller.submit(CombatController.reaction_command(0, &"", false, opened[0].id))
	assert_int(opened.size()).is_equal(2)
	assert_int(opened[1].side).is_equal(1)
	assert_int(opened[1].id).is_not_equal(opened[0].id)
	controller.submit(CombatController.reaction_command(1, &"", false, opened[1].id))
	assert_bool(controller.is_reaction_window_open()).is_false()
	assert_object(state.current_unit).is_same(state.units[1])


func test_forced_swap_pauses_until_the_owner_chooses() -> void:
	controller.turn_gate = func() -> StringName:
		return CombatController.GATE_PAUSE if not controller.pending_forced_swaps().is_empty() else CombatController.GATE_CONTINUE
	_start(0)
	state.units[1].creature.vida.current_value = 1
	controller.reaction_time_limit = 1.0
	Dice.set_seed(57)  ## 20 natural
	controller.submit(CombatController.command(&"basic_attack", 0, {"cell": state.units[1].grid_pos}))
	assert_array(controller.swap_waiting()).is_equal([1])
	assert_int(state.winner_side()).is_equal(-1)
	assert_bool(controller.submit(CombatController.command(&"defend", 0))).is_false()
	assert_bool(controller.submit(CombatController.student_command(0, &"attack", {"target": 1}))).is_false()
	assert_dict(_raw({"type": "forced_swap", "bench_index": 1}, 1)).is_empty()
	assert_dict(_raw({"type": "forced_swap", "bench_index": "0"}, 1)).is_empty()
	assert_dict(_raw({"type": "forced_swap", "bench_index": 0.0}, 1)).is_empty()
	assert_bool(_ask({"type": "forced_swap", "bench_index": 0}, 0)).is_false()
	var bonus := state.side_state(1).bonus_actions
	assert_bool(_ask({"type": "forced_swap", "bench_index": 0}, 1)).is_true()
	assert_str(state.units[1].creature.creature_name).is_equal("ClienteReserva")
	assert_int(state.side_state(1).bonus_actions).is_equal(bonus)
	assert_array(controller.pending_forced_swaps()).is_empty()
	assert_object(state.current_unit).is_same(state.units[1])
	assert_bool(_ask({"type": "forced_swap", "bench_index": 0}, 1)).is_false()


func test_intervene_that_fells_the_other_pauses_inside_the_turn() -> void:
	_start(0)
	state.units[1].creature.vida.current_value = 1
	Dice.set_seed(57)
	controller.submit(CombatController.student_command(0, &"attack", {"target": 1}))
	assert_int(needed.size()).is_equal(1)
	assert_array(controller.swap_waiting()).is_equal([1])
	assert_bool(controller.submit(CombatController.command(&"defend", 0))).is_false()
	controller.submit(CombatController.forced_swap_command(1, 0))
	assert_object(state.current_unit).is_same(state.units[0])
	assert_bool(controller.submit(CombatController.command(&"defend", 0))).is_true()


func test_both_fall_with_benches_and_both_choose() -> void:
	controller.turn_gate = func() -> StringName:
		return CombatController.GATE_PAUSE if not controller.pending_forced_swaps().is_empty() else CombatController.GATE_CONTINUE
	_start(0)
	controller.register_handler(&"test_mutual", func(_cmd: Dictionary) -> void:
		for u in state.units:
			u.creature.vida.current_value = 0
		controller.end_turn())
	controller.submit(CombatController.command(&"test_mutual", 0))
	assert_array(controller.swap_waiting()).is_equal([0, 1])
	assert_bool(controller.submit(CombatController.forced_swap_command(1, 0))).is_true()
	assert_array(controller.swap_waiting()).is_equal([0])
	assert_bool(controller.submit(CombatController.forced_swap_command(0, 0))).is_true()
	assert_object(state.current_unit).is_same(state.units[1])
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)


func test_winner_counts_bench_flight_and_portal_per_side() -> void:
	_start(0)
	state.units[1].creature.vida.current_value = 0
	assert_int(Bridge.winner_side(state)).is_equal(-1)
	## Portal do Fim: a criatura sai, o banco segue.
	state.units[1].creature.vida.current_value = 5
	state.units[1].has_fled = true
	state.side_state(1).creatures_out[state.units[1].creature] = true
	assert_int(Bridge.winner_side(state)).is_equal(-1)
	assert_bool(controller.needs_forced_swap(1)).is_true()
	state.side_state(1).fled = true
	assert_int(Bridge.winner_side(state)).is_equal(0)
	assert_bool(controller.needs_forced_swap(1)).is_false()
	## Os dois sem ninguém na mesma ação: vence quem agiu.
	state.side_state(1).fled = false
	for side in 2:
		state.side_state(side).bench.clear()
		state.units[side].creature.vida.current_value = 0
	assert_int(Bridge.winner_side(state)).is_equal(0)


func test_wire_has_only_the_public_part_of_the_other_student() -> void:
	controller.reaction_time_limit = 15.0
	_start(0)
	state.side_state(0).student.energia.current_value = 7
	_force_miss()  ## janela do cliente
	var log: Array[String] = []
	var to_client := Bridge.serialize_state(state, log, false, -1, 1, [], Bridge.flow_of(controller, 1))
	assert_dict(to_client.students[0]).is_equal({"name": "AlunoHost", "acted": false})
	assert_dict(to_client.own.student).contains_keys(["vida", "vigor", "energy"])
	assert_array(to_client.window.options).is_equal(["ataque_rapido"])
	assert_str(to_client.window.triggers[0].enemy).is_equal("HostAtiva")
	assert_float(to_client.window.left).is_equal(15.0)
	## A mesma janela vista pelo outro lado não diz qual reação.
	var to_host := Bridge.flow_of(controller, 0)
	assert_dict(to_host.window).is_equal({"side": 1})
	var text := var_to_str(to_client)
	assert_str(text).not_contains("Object")
	assert_str(text).not_contains("Resource")

	var client := _state("client")
	client.side_state(0).student = StudentData.new()
	client.side_state(0).student.student_name = "AlunoHost"
	Bridge.apply_state(client, to_client)
	assert_dict(Bridge.serialize_state(client, log, false, -1, 1, [], {"swap": to_client.swap, "window": to_client.window})).is_equal(to_client)


func test_setup_for_client_hides_the_host_student_sheet() -> void:
	var host_student := {"student_name": "Lia", "known_skills": ["cura_rapida"], "vida": {"max": 10, "current": 10}}
	var teams := [{"student": host_student, "creatures": [{}, {}], "items": []}, {"student": {}, "creatures": [{}], "items": []}]
	var data := PvpMatch.setup_for_client("0.8.5", 1, teams)
	assert_str(data.rival_student).is_equal("Lia")
	assert_dict(data.rival.student).is_empty()
	assert_str(var_to_str(data)).not_contains("cura_rapida")


func test_match_student_is_a_full_copy_with_a_clean_name() -> void:
	var source := _student("Li\u202Ea\n")
	source.vida.current_value = 1
	var student: StudentData = PvpMatch._ready_student({"student": SaveSerializer.student_to_dict(source)})
	assert_str(student.student_name).is_equal("Lia")
	assert_int(student.vida.current_value).is_equal(18)
	assert_int(source.vida.current_value).is_equal(1)
