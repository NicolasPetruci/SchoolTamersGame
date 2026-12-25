extends GdUnitTestSuite
## Story 8.4: estado por lado, item e troca pelo controlador, o que o cliente
## pode pedir, a ida e volta de cada campo sincronizado, o que NÃO passa no fio e
## a bolsa que vai com o time.

const Bridge := preload("res://systems/net/combat_net_bridge.gd")
const PvpMatch := preload("res://scenes/pvp/pvp_match.gd")
const HOST_ITEM := &"peixe_na_brasa"
const CLIENT_ITEM := &"pocao_pequena"

var state: CombatState
var events: CombatEvents
var controller: CombatController
var lines: Array[String]
var refusals: Array


func before_test() -> void:
	Dice.set_seed(3)
	lines = []
	refusals = []
	state = _state("host")
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	events.message_logged.connect(func(text: String) -> void: lines.append(text))
	events.action_refused.connect(func(side: int, key: String, args: Dictionary) -> void: refusals.append([side, key, args]))


func after_test() -> void:
	Dice.world.randomize()


func _creature(nick: String, species: StringName = &"lobo_sombrio") -> CreatureData:
	var creature := CreatureFactory.from_species(species, 10)
	creature.creature_name = nick
	return creature


func _stack(id: StringName, quantity: int) -> ItemStackData:
	var stack := ItemStackData.new()
	stack.item = ContentDB.item(id)
	stack.quantity = quantity
	return stack


## Arena 5x5; cada lado com a ativa, uma reserva e um item. A vez é do lado 1.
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
		side.roster[1] = _creature(tag + "Reserva", &"slime")
		side.bench.append(side.roster[1])
		side.bag.append(_stack(HOST_ITEM if team == 0 else CLIENT_ITEM, 2))
		var unit := CombatUnit.new()
		unit.creature = side.roster[0]
		unit.team = team
		unit.grid_pos = Vector2i(team * 4, team * 4)
		unit.dodges_remaining = unit.effective_max_dodges()
		out.units.append(unit)
	out.turn_order.assign(out.units)
	out.turn_index = 1
	out.current_unit = out.units[1]
	return out


## O controlador começa na fase de fim de turno: passa para a vez do lado 1.
func _start() -> void:
	state.turn_index = 0
	state.round_number = 1
	controller.start_next_turn()
	assert_object(state.current_unit).is_same(state.units[1])


func _command(type: StringName, extra: Dictionary) -> Dictionary:
	return CombatController.command(type, state.index_of(state.current_unit), extra)


## Como o cliente fica antes do primeiro estado: o time dele inteiro e, do host,
## só a criatura em campo.
func _client(host: CombatState) -> CombatState:
	var client := _state("client")
	client.side_state(0).bench.clear()
	client.side_state(0).bag.clear()
	client.side_state(0).roster = {0: _creature("HostAtiva")}
	client.side_state(0).hidden_reserves = 1
	client.units[0].creature = client.side_state(0).roster[0]
	client.current_unit = null
	return client


func _snapshot(from: CombatState, notice: Array = []) -> Dictionary:
	var log: Array[String] = ["linha"]
	return Bridge.serialize_state(from, log, true, -1, Bridge.CLIENT_SIDE, notice)


# --- Estado por lado ---

func test_item_uses_the_bag_and_bonus_of_the_side_that_acts() -> void:
	_start()
	state.units[1].creature.vida.current_value = 1
	controller.submit(_command(&"use_item", {"item_id": CLIENT_ITEM}))
	assert_int(state.side_state(1).bag[0].quantity).is_equal(1)
	assert_int(state.side_state(1).bonus_actions).is_equal(BalanceConfig.current().bonus_actions_per_combat - 1)
	assert_int(state.side_state(0).bonus_actions).is_equal(BalanceConfig.current().bonus_actions_per_combat)
	assert_int(state.side_state(0).bag[0].quantity).is_equal(2)
	assert_int(state.units[1].creature.vida.current_value).is_greater(1)
	assert_object(state.current_unit).is_same(state.units[1])


func test_item_of_the_other_bag_is_not_used() -> void:
	_start()
	controller.submit(_command(&"use_item", {"item_id": HOST_ITEM}))
	assert_int(state.side_state(0).bag[0].quantity).is_equal(2)
	assert_int(state.side_state(1).bonus_actions).is_equal(BalanceConfig.current().bonus_actions_per_combat)


func test_swap_uses_the_bench_of_the_side_that_acts() -> void:
	_start()
	var leaving := state.units[1].creature
	var entering := state.side_state(1).bench[0]
	state.units[1].apply_modifier(CombatAttributes.AttributeType.COMBATE, -2, 3)
	controller.submit(_command(&"swap", {"bench_index": 0}))
	assert_object(state.units[1].creature).is_same(entering)
	assert_array(state.side_state(1).bench).is_equal([leaving])
	assert_array(state.side_state(0).bench).is_equal([state.side_state(0).roster[1]])
	assert_array(state.units[1].modifier_list()).is_empty()
	assert_bool(state.side_state(1).creatures_used.has(entering)).is_true()
	assert_int(state.side_state(1).bonus_actions).is_equal(BalanceConfig.current().bonus_actions_per_combat - 1)
	assert_array(lines).contains(["ClienteAtiva sai e ClienteReserva entra em campo!"])


func test_flee_and_portal_are_kept_by_side() -> void:
	_start()
	var unit := state.units[1]
	unit.creature.passive_trait = load("res://resources/passive_trait/portal_do_fim.tres")
	for i in 40:
		unit.has_fled = false
		unit.creature.vida.current_value = 1
		controller.deal_damage(unit, 50)
		if unit.has_fled:
			break
	assert_bool(state.side_state(1).creatures_out.has(unit.creature)).is_true()
	assert_dict(state.creatures_out).is_empty()


func test_useless_item_is_refused_privately() -> void:
	_start()
	state.side_state(1).bag.assign([_stack(&"agua_de_coco", 1)])
	controller.submit(_command(&"use_item", {"item_id": &"agua_de_coco"}))
	assert_int(state.side_state(1).bag[0].quantity).is_equal(1)
	assert_int(state.side_state(1).bonus_actions).is_equal(BalanceConfig.current().bonus_actions_per_combat)
	assert_int(refusals.size()).is_equal(1)
	assert_int(refusals[0][0]).is_equal(1)
	assert_str(refusals[0][1]).is_equal("COMBAT.ITEM.LOG_NOTHING")
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("coco"))).is_false()


# --- Pedido do cliente ---

func test_item_and_swap_requests_become_commands() -> void:
	var item := Bridge.sanitize_command({"type": "use_item", "item_id": "pocao_pequena", "item": 1, "target": 0}, state, 1)
	assert_dict(item).is_equal(CombatController.command(&"use_item", 1, {"item_id": CLIENT_ITEM}))
	var swap := Bridge.sanitize_command({"type": "swap", "bench_index": 0, "creature": {}}, state, 1)
	assert_dict(swap).is_equal(CombatController.command(&"swap", 1, {"bench_index": 0}))


func test_hostile_item_and_swap_requests_are_refused() -> void:
	var bad: Array = [
		{"type": "use_item"}, {"type": "use_item", "item_id": 3}, {"type": "use_item", "item_id": ["pocao_pequena"]},
		{"type": "use_item", "item_id": "nao_existe"}, {"type": "use_item", "item_id": "x".repeat(5000)},
		{"type": "use_item", "item_id": String(HOST_ITEM)}, {"type": "use_item", "item_id": ""},
		{"type": "swap"}, {"type": "swap", "bench_index": -1}, {"type": "swap", "bench_index": 1},
		{"type": "swap", "bench_index": 999999999999}, {"type": "swap", "bench_index": 0.0},
		{"type": "swap", "bench_index": "0"}, {"type": "swap", "bench_index": [0]},
	]
	for raw: Variant in bad:
		assert_dict(Bridge.sanitize_command(raw, state, 1)).override_failure_message("aceitou %s" % [raw]).is_empty()
	## Fora da vez do cliente.
	state.current_unit = state.units[0]
	assert_dict(Bridge.sanitize_command({"type": "swap", "bench_index": 0}, state, 1)).is_empty()


func test_requests_refused_without_stock_bonus_or_living_reserve() -> void:
	var item := {"type": "use_item", "item_id": String(CLIENT_ITEM)}
	var swap := {"type": "swap", "bench_index": 0}
	var side := state.side_state(1)
	side.bag[0].quantity = 0
	assert_dict(Bridge.sanitize_command(item, state, 1)).is_empty()
	side.bag[0].quantity = 1
	state.items_allowed = false
	assert_dict(Bridge.sanitize_command(item, state, 1)).is_empty()
	state.items_allowed = true
	side.bonus_actions = 0
	assert_dict(Bridge.sanitize_command(item, state, 1)).is_empty()
	assert_dict(Bridge.sanitize_command(swap, state, 1)).is_empty()
	side.bonus_actions = 1
	side.bench[0].vida.current_value = 0
	assert_dict(Bridge.sanitize_command(swap, state, 1)).is_empty()
	side.bench[0].vida.current_value = 1
	side.creatures_out[side.bench[0]] = true
	assert_dict(Bridge.sanitize_command(swap, state, 1)).is_empty()


# --- Estado enviado ---

func test_every_synced_field_round_trips() -> void:
	var unit := state.units[0]
	var other := state.units[1]
	unit.grid_pos = Vector2i(2, 1)
	unit.has_fled = true
	unit.is_defending = true
	unit.creature.vida.current_value = 3
	unit.creature.vigor.current_value = 1
	unit.creature.energia.mana.current_value = 0
	unit.stunned_turns = 2
	unit.poison_turns = 3
	unit.poison_damage = 4
	unit.regen_turns = 5
	unit.regen_amount = 6
	unit.hit_penalty = 2
	unit.rage_bonus_percent = 0.5
	unit.add_guard(EffectCatalog.Kind.CAMUFLAGEM, 2, 3)
	unit.add_guard(EffectCatalog.Kind.SOBREVIGOR, 4, 7)
	unit.dodges_remaining = 2
	unit.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, -3, 4)
	unit.apply_modifier(CombatAttributes.AttributeType.COMBATE, 2, 1)
	var defense := DefenseData.new()
	defense.kind = DefenseData.Kind.ARCANA
	unit.temp_defenses.append(defense)
	unit.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 2, "magnitude": 4, "source": other}
	other.creature.vida.current_value = 9
	var mine := state.side_state(1)
	mine.bonus_actions = 1
	mine.bag[0].quantity = 7
	mine.bench[0].vida.current_value = 2
	mine.bench[0].vigor.current_value = 0
	mine.creatures_out[mine.bench[0]] = true
	var client := _client(state)

	Bridge.apply_state(client, _snapshot(state))

	var copy := client.units[0]
	assert_object(copy.grid_pos).is_equal(unit.grid_pos)
	assert_bool(copy.has_fled).is_true()
	assert_bool(copy.is_defending).is_true()
	assert_int(copy.creature.vida.current_value).is_equal(3)
	assert_int(copy.creature.vigor.current_value).is_equal(1)
	assert_int(copy.creature.energia.mana.current_value).is_equal(0)
	assert_int(copy.stunned_turns).is_equal(2)
	assert_array([copy.poison_turns, copy.poison_damage]).is_equal([3, 4])
	assert_array([copy.regen_turns, copy.regen_amount]).is_equal([5, 6])
	assert_int(copy.hit_penalty).is_equal(2)
	assert_float(copy.rage_bonus_percent).is_equal(0.5)
	assert_array(copy.active_guards).is_equal(unit.active_guards)
	assert_int(copy.dodges_remaining).is_equal(2)
	assert_int(copy.effective_max_dodges()).is_equal(unit.effective_max_dodges())
	assert_int(copy.effective_movement()).is_equal(unit.effective_movement())
	assert_int(copy.reserve_total(EffectCatalog.Kind.SOBREVIGOR)).is_equal(7)
	assert_array(copy.modifier_list()).is_equal(unit.modifier_list())
	for attr: int in CombatAttributes.AttributeType.values():
		assert_int(copy.get_attribute(attr)).is_equal(unit.get_attribute(attr))
	assert_array(copy.temp_defenses.map(func(d: DefenseData) -> int: return d.kind)).is_equal([DefenseData.Kind.ARCANA])
	assert_int(copy.active_negative_effect.kind).is_equal(EffectCatalog.Kind.PROVOCAR)
	assert_int(copy.active_negative_effect.turns_left).is_equal(2)
	assert_int(copy.active_negative_effect.magnitude).is_equal(4)
	assert_object(copy.active_negative_effect.source).is_same(client.units[1])
	assert_int(client.units[1].creature.vida.current_value).is_equal(9)
	var theirs := client.side_state(1)
	assert_int(theirs.bonus_actions).is_equal(1)
	assert_int(theirs.bag[0].quantity).is_equal(7)
	assert_str(String(theirs.bag[0].item.id)).is_equal(String(CLIENT_ITEM))
	assert_int(theirs.bench[0].vida.current_value).is_equal(2)
	assert_int(theirs.bench[0].vigor.current_value).is_equal(0)
	assert_bool(theirs.creatures_out.has(theirs.bench[0])).is_true()
	assert_int(client.side_state(0).reserve_count()).is_equal(1)
	## E o cliente, serializado, dá o mesmo que o host mandou.
	assert_dict(_snapshot(client)).is_equal(_snapshot(state))


func test_creature_that_enters_reaches_the_client_on_both_sides() -> void:
	var client := _client(state)
	_start()
	controller.submit(_command(&"swap", {"bench_index": 0}))
	Bridge.apply_state(client, _snapshot(state))
	assert_object(client.units[1].creature).is_same(client.side_state(1).roster[1])
	assert_str(client.side_state(1).bench[0].creature_name).is_equal("ClienteAtiva")
	controller.submit(_command(&"defend", {}))
	controller.submit(_command(&"swap", {"bench_index": 0}))
	Bridge.apply_state(client, _snapshot(state))
	var entered := client.units[0].creature
	var real := state.units[0].creature
	assert_str(entered.creature_name).is_equal("HostReserva")
	assert_dict(SaveSerializer.creature_to_dict(entered)).is_equal(SaveSerializer.creature_to_dict(real))
	assert_array(entered.attacks.map(func(a: AttackData) -> String: return a.attack_name)).is_equal(
			real.attacks.map(func(a: AttackData) -> String: return a.attack_name))
	assert_object(entered.portrait).is_same(real.portrait)
	assert_int(client.side_state(0).reserve_count()).is_equal(1)


func test_host_bag_and_bench_never_go_on_the_wire() -> void:
	var text := var_to_str(_snapshot(state))
	assert_str(text).contains("HostAtiva")
	assert_str(text).contains(String(CLIENT_ITEM))
	assert_str(text).not_contains("HostReserva")
	assert_str(text).not_contains(String(HOST_ITEM))


func test_setup_sends_only_the_rival_creature_in_the_field() -> void:
	var teams := []
	for team in 2:
		var side := state.side_state(team)
		var creatures: Array[CreatureData] = [side.roster[0], side.roster[1]]
		teams.append({"student": {}, "creatures": Bridge.pack_team(creatures), "items": Bridge.pack_items(side.bag)})
	var setup := PvpMatch.setup_for_client("1", 5, teams)
	var text := var_to_str(setup)
	assert_str(text).contains("HostAtiva")
	assert_str(text).contains("ClienteReserva")
	assert_str(text).not_contains("HostReserva")
	assert_str(text).not_contains(String(HOST_ITEM))
	assert_int(setup.rival_reserves).is_equal(1)
	assert_str(TeamValidator.check(setup.rival)).is_equal("")
	assert_str(TeamValidator.check(setup.team)).is_equal("")


# --- A bolsa que vai com o time ---

func _team_dict(items: Array) -> Dictionary:
	var creatures: Array[CreatureData] = [CreatureFactory.from_species(&"slime")]
	return {"student": {}, "creatures": Bridge.pack_team(creatures), "items": items}


func test_every_healing_item_of_a_save_is_accepted_even_in_huge_stacks() -> void:
	var player := PlayerData.new()
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	var count := 0
	for id in ContentDB.item_ids():
		player.inventory.add_item(ContentDB.item(id), 5000)
		if ContentDB.item(id) is HealingItemData:
			count += 1
	var team := TeamValidator.pack(player)
	assert_str(TeamValidator.check(team)).is_equal("")
	assert_int(team["items"].size()).is_equal(count)
	for entry: Dictionary in team["items"]:
		assert_int(entry.quantity).is_equal(Bridge.MAX_ITEM_QUANTITY)
	assert_int(player.inventory.healing_items[0].quantity).is_equal(5000)


func test_team_without_items_has_an_empty_bag() -> void:
	var team := _team_dict([])
	team.erase("items")
	assert_str(TeamValidator.check(team)).is_equal("")
	assert_array(Bridge.read_items(team.get("items", []))).is_empty()


func test_impossible_bags_are_refused() -> void:
	var good := {"id": "pocao_pequena", "quantity": 1}
	var bad: Array = [
		"pocao", [7], [{}], [{"id": "pocao_pequena"}], [{"id": "pocao_pequena", "quantity": 0}],
		[{"id": "pocao_pequena", "quantity": 1000}], [{"id": "pocao_pequena", "quantity": 1.5}],
		[{"id": "pocao_pequena", "quantity": "1"}], [{"id": "nao_existe", "quantity": 1}],
		[{"id": "chave_antiga", "quantity": 1}], [{"id": 3, "quantity": 1}], [good, good],
		range(100).map(func(_i: int) -> Dictionary: return good.duplicate()),
	]
	for raw: Variant in bad:
		var team := _team_dict([])
		team["items"] = raw
		assert_str(TeamValidator.check(team)).override_failure_message("aceitou %s" % [raw]).is_equal(TeamValidator.ERR_ITEMS)
