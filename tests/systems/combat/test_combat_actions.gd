extends GdUnitTestSuite
## Ações do CombatController (Story 1.5, FR7/FR8): Técnica, área, habilidade,
## defender, bolsa (item e troca), mover e desfazer. Sem cena.

const P := CombatController.Phase

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var lines: Array = []


func _unit(team: int, pos: Vector2i, hp: int = 30) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.vida = Stat.new(hp)
	u.creature.vigor = Stat.new(10)
	u.creature.energia.mana = Stat.new(10)
	u.team = team
	u.grid_pos = pos
	return u


func _attack(cost: int, area: bool = false, range_squares: int = 1) -> AttackData:
	var a := AttackData.new()
	a.attack_name = "Golpe"
	a.cost_type = AttackData.CostType.VIGOR
	a.cost_amount = cost
	a.damage_dice = 4
	a.range_squares = range_squares
	a.is_area_effect = area
	return a


func before_test() -> void:
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0))
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0))
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.turn_index = -1
	state.round_number = 1
	for x in 5:
		for y in 5:
			state.valid_cells[Vector2i(x, y)] = true
	lines = []
	events.message_logged.connect(func(text: String) -> void: lines.append(text))
	controller.start_next_turn()


func _cmd(type: StringName, extra: Dictionary = {}) -> Dictionary:
	return CombatController.command(type, state.index_of(state.current_unit), extra)


func _seed_for(want: StringName) -> int:
	for s in range(1, 2000):
		Dice.set_seed(s)
		var n := Dice.roll(20)
		if (want == &"fumble" and CombatRules.is_fumble(n)) or (want == &"critical" and CombatRules.is_critical(n)) \
				or (want == &"normal" and not CombatRules.is_fumble(n) and not CombatRules.is_critical(n)):
			return s
	return -1


# --- Técnica ---

func test_technique_spends_cost_and_ends_turn() -> void:
	player.creature.attacks.assign([_attack(3)])
	Dice.set_seed(_seed_for(&"normal"))
	assert_bool(controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))).is_true()
	assert_int(player.creature.vigor.current_value).is_equal(7)
	assert_object(state.current_unit).is_same(enemy)


func test_technique_without_resource_does_not_end_turn() -> void:
	player.creature.attacks.assign([_attack(50)])
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(10)
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)
	assert_bool(lines.has("Recursos insuficientes para Golpe.")).is_true()


func test_technique_critical_is_free() -> void:
	player.creature.attacks.assign([_attack(3)])
	Dice.set_seed(_seed_for(&"critical"))
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(10)
	assert_int(enemy.creature.vida.current_value).is_less(30)


func test_technique_fumble_spends_cost_and_gives_counter() -> void:
	var hits: Array = []
	events.hit_landed.connect(func(ctx: Dictionary) -> void: hits.append(ctx))
	player.creature.attacks.assign([_attack(3)])
	Dice.set_seed(_seed_for(&"fumble"))
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(7)
	assert_str(String(hits[0].kind)).is_equal("counter")
	assert_object(hits[0].target).is_same(player)


func test_technique_reserve_is_spent_first() -> void:
	player.creature.attacks.assign([_attack(5)])
	player.add_guard(EffectCatalog.Kind.SOBREVIGOR, 3, 3)
	Dice.set_seed(_seed_for(&"normal"))
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	# 3 da reserva + 2 do Vigor
	assert_int(player.creature.vigor.current_value).is_equal(8)
	assert_int(player.reserve_total(EffectCatalog.Kind.SOBREVIGOR)).is_equal(0)


func test_technique_out_of_range_is_refused() -> void:
	player.creature.attacks.assign([_attack(1)])
	enemy.grid_pos = Vector2i(3, 0)
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(10)
	assert_object(state.current_unit).is_same(player)


func test_silenced_unit_cannot_use_technique() -> void:
	player.creature.attacks.assign([_attack(1)])
	player.active_negative_effect = {"kind": EffectCatalog.Kind.MUDEZ, "turns_left": 2, "magnitude": 0}
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(10)
	assert_object(state.current_unit).is_same(player)
	assert_bool(CombatController.is_silenced(player)).is_true()


func test_technique_bonus_effect_is_applied_to_target() -> void:
	var a := _attack(1)
	a.has_bonus_effect = true
	a.bonus_effect = EffectCatalog.Kind.ENVENENADO
	a.bonus_effect_use_level_scaling = false
	a.bonus_effect_magnitude = 2
	player.creature.attacks.assign([a])
	Dice.set_seed(_seed_for(&"critical"))
	controller.submit(_cmd(&"technique", {"cell": enemy.grid_pos, "attack_index": 0}))
	assert_object(enemy.active_negative_effect).is_not_null()
	assert_int(enemy.active_negative_effect.kind).is_equal(EffectCatalog.Kind.ENVENENADO)
	assert_int(enemy.active_negative_effect.magnitude).is_equal(2)


# --- Área ---

func test_area_hits_enemies_in_radius_with_one_damage_roll() -> void:
	var hits: Array = []
	events.hit_landed.connect(func(ctx: Dictionary) -> void: hits.append(ctx))
	var far := _unit(CombatState.TEAM_ENEMY, Vector2i(4, 4))
	state.units.append(far)
	player.creature.attacks.assign([_attack(2, true, 2)])
	assert_array(state.area_targets(player, 2)).is_equal([enemy])
	Dice.set_seed(_seed_for(&"critical"))
	controller.submit(_cmd(&"area_attack", {"attack_index": 0}))
	assert_int(hits.size()).is_equal(1)
	assert_object(hits[0].target).is_same(enemy)
	assert_int(player.creature.vigor.current_value).is_equal(10)  # 20 natural: sem custo


func test_area_without_targets_spends_and_ends_turn() -> void:
	enemy.grid_pos = Vector2i(4, 4)
	player.creature.attacks.assign([_attack(2, true, 1)])
	controller.submit(_cmd(&"area_attack", {"attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(8)
	assert_object(state.current_unit).is_same(enemy)


func test_area_fumble_spends_cost_and_ends_turn() -> void:
	player.creature.attacks.assign([_attack(2, true, 2)])
	Dice.set_seed(_seed_for(&"fumble"))
	controller.submit(_cmd(&"area_attack", {"attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(8)
	assert_int(enemy.creature.vida.current_value).is_equal(30)
	assert_object(state.current_unit).is_same(enemy)


## Story 7.4: o ataque de área aprendido com o Pergaminho sai pelo caminho normal.
func test_a_learned_area_attack_works_like_any_other() -> void:
	var data := PlayerData.new()
	data.inventory.add_creature(player.creature)
	var item := ContentDB.item(&"pergaminho_tubarao_alfa")
	data.inventory.add_item(item, 1)
	assert_str(ScrollLearning.learn(data, item, player.creature, 1)).is_empty()
	Dice.set_seed(_seed_for(&"normal"))
	controller.submit(_cmd(&"area_attack", {"attack_index": 0}))
	assert_int(player.creature.energia.mana.current_value).is_equal(6)
	assert_int(enemy.creature.vida.current_value).is_less(30)
	assert_bool(player.creature.is_alpha).is_false()


func test_silenced_unit_cannot_use_area() -> void:
	player.creature.attacks.assign([_attack(2, true, 2)])
	player.active_negative_effect = {"kind": EffectCatalog.Kind.MUDEZ, "turns_left": 2, "magnitude": 0}
	controller.submit(_cmd(&"area_attack", {"attack_index": 0}))
	assert_int(player.creature.vigor.current_value).is_equal(10)
	assert_object(state.current_unit).is_same(player)


func test_area_command_refuses_single_target_attack() -> void:
	player.creature.attacks.assign([_attack(2, false)])
	controller.submit(_cmd(&"area_attack", {"attack_index": 0}))
	assert_object(state.current_unit).is_same(player)


# --- Habilidade e Defender ---

func test_ability_applies_effect_and_ends_turn() -> void:
	var ability := AbilityData.new()
	ability.ability_name = "Grito"
	ability.effect = EffectData.EffectType.BUFF_ATAQUE
	ability.magnitude = 3
	ability.range_squares = 2
	player.creature.special_ability = ability
	controller.submit(_cmd(&"ability", {"cell": enemy.grid_pos}))
	# Habilidade sem catálogo usa o EffectData antigo (padrão: +Combate).
	assert_int(enemy.get_attribute(CombatAttributes.AttributeType.COMBATE)).is_equal(3)
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("Grito"))).is_true()
	assert_object(state.current_unit).is_same(enemy)


func test_ability_refused_out_of_range_or_silenced() -> void:
	var ability := AbilityData.new()
	ability.ability_name = "Grito"
	ability.effect = EffectData.EffectType.BUFF_ATAQUE
	ability.range_squares = 1
	player.creature.special_ability = ability
	enemy.grid_pos = Vector2i(3, 0)
	controller.submit(_cmd(&"ability", {"cell": enemy.grid_pos}))
	enemy.grid_pos = Vector2i(1, 0)
	player.active_negative_effect = {"kind": EffectCatalog.Kind.INUTILIZACAO, "turns_left": 2, "magnitude": 0}
	controller.submit(_cmd(&"ability", {"cell": enemy.grid_pos}))
	assert_int(enemy.get_attribute(CombatAttributes.AttributeType.COMBATE)).is_equal(0)
	assert_object(state.current_unit).is_same(player)
	assert_bool(lines.has("time0 esta silenciado e so' pode usar ataque basico, defender ou fugir.")).is_true()


func test_defend_lasts_until_next_turn() -> void:
	controller.submit(_cmd(&"defend"))
	assert_bool(player.is_defending).is_true()
	assert_object(state.current_unit).is_same(enemy)
	controller.submit(_cmd(&"defend"))
	# De volta ao jogador: a defesa acaba no começo do turno dele.
	assert_object(state.current_unit).is_same(player)
	assert_bool(player.is_defending).is_false()


# --- Bolsa ---

func _potion(qty: int) -> ItemStackData:
	var item := HealingItemData.new()
	item.id = &"pocao_teste"
	item.item_name = "Pocao"
	item.effect.uses_dice = false
	item.effect.magnitude = 5
	var stack := ItemStackData.new()
	stack.item = item
	stack.quantity = qty
	return stack


func test_item_uses_bonus_action_and_keeps_turn() -> void:
	state.player_bonus_actions_remaining = 3
	var consumed: Array = []
	events.item_consumed.connect(func(s: ItemStackData) -> void: consumed.append(s))
	var stack := _potion(2)
	player.creature.vida = Stat.new(30, 20)
	_use(stack)
	assert_int(stack.quantity).is_equal(1)
	assert_int(state.player_bonus_actions_remaining).is_equal(2)
	assert_array(consumed).is_equal([stack])
	assert_int(player.creature.vida.current_value).is_equal(25)
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)


func test_item_refused_without_bonus_actions() -> void:
	state.player_bonus_actions_remaining = 0
	var stack := _potion(1)
	player.creature.vida = Stat.new(30, 20)
	_use(stack)
	assert_int(stack.quantity).is_equal(1)
	assert_int(player.creature.vida.current_value).is_equal(20)


func test_item_in_network_mode_empties_only_the_copy() -> void:
	state.network_mode = "host"
	state.player_bonus_actions_remaining = 3
	player.creature.vida = Stat.new(30, 20)
	var stack := _potion(1)
	_use(stack)
	assert_int(stack.quantity).is_equal(0)
	assert_int(player.creature.vida.current_value).is_equal(25)
	assert_array(state.side_state(0).bag).is_empty()
	assert_int(state.player_bonus_actions_remaining).is_equal(2)


func test_item_refused_when_the_fight_forbids_items() -> void:
	state.items_allowed = false
	state.player_bonus_actions_remaining = 3
	var stack := _potion(2)
	player.creature.vida = Stat.new(30, 20)
	_use(stack)
	assert_int(stack.quantity).is_equal(2)
	assert_int(state.player_bonus_actions_remaining).is_equal(3)
	assert_int(player.creature.vida.current_value).is_equal(20)
	assert_array(lines).contains([tr("COMBAT.ITEM.LOG_FORBIDDEN")])
	assert_object(state.current_unit).is_same(player)


func test_swap_uses_bonus_action_and_keeps_turn() -> void:
	state.player_bonus_actions_remaining = 3
	var bench := CreatureData.new()
	bench.creature_name = "Reserva"
	bench.vida = Stat.new(10)
	var old := player.creature
	state.player_bench.assign([bench])
	controller.submit(_cmd(&"swap", {"bench_index": 0}))
	assert_object(player.creature).is_same(bench)
	assert_array(state.player_bench).is_equal([old])
	assert_bool(state.player_creatures_used.has(bench)).is_true()
	assert_int(state.player_bonus_actions_remaining).is_equal(2)
	assert_object(state.current_unit).is_same(player)
	assert_bool(lines.has("Voce troca para Reserva!")).is_true()


func test_swap_refused_without_bonus_actions() -> void:
	state.player_bonus_actions_remaining = 0
	var bench := CreatureData.new()
	bench.vida = Stat.new(10)
	state.player_bench.assign([bench])
	controller.submit(_cmd(&"swap", {"bench_index": 0}))
	assert_object(player.creature).is_not_same(bench)
	assert_array(state.player_bench).is_equal([bench])


func test_swap_refused_for_fallen_creature() -> void:
	state.player_bonus_actions_remaining = 3
	var fallen := CreatureData.new()
	fallen.vida = Stat.new(10, 0)
	state.player_bench.assign([fallen])
	controller.submit(_cmd(&"swap", {"bench_index": 0}))
	assert_int(state.player_bonus_actions_remaining).is_equal(3)
	assert_object(player.creature).is_not_same(fallen)


## O comando leva o id; o controlador acha a pilha na bolsa do lado.
func _use(stack: ItemStackData) -> void:
	state.side_state(0).bag.assign([stack])
	controller.submit(_cmd(&"use_item", {"item_id": stack.item.id}))


# --- Movimento ---

func test_move_within_range_in_parts_and_keeps_turn() -> void:
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 2)}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 2))
	assert_int(state.movement_used_this_turn).is_equal(2)
	controller.submit(_cmd(&"move", {"cell": Vector2i(1, 3)}))  # diagonal custa 1
	assert_int(state.movement_used_this_turn).is_equal(3)
	assert_object(state.current_unit).is_same(player)


func test_move_beyond_range_is_refused() -> void:
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 4)}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 0))
	assert_int(state.movement_used_this_turn).is_equal(0)


func test_move_to_blocked_or_occupied_cell_is_refused() -> void:
	state.terrain_obstacles[Vector2i(0, 1)] = "arvore"
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 1)}))
	controller.submit(_cmd(&"move", {"cell": enemy.grid_pos}))
	controller.submit(_cmd(&"move", {"cell": Vector2i(9, 9)}))  # fora da arena
	assert_object(player.grid_pos).is_equal(Vector2i(0, 0))


func test_ai_move_also_validates_cell() -> void:
	state.terrain_obstacles[Vector2i(0, 1)] = "arvore"
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 1), "ai_reason": &"chase"}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 0))
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 2), "ai_reason": &"chase"}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 2))
	# Story 1.9: a IA gasta o mesmo orçamento do jogador
	assert_int(state.movement_used_this_turn).is_equal(2)
	assert_bool(lines.has("time0 se aproxima.")).is_true()


func test_ai_move_over_budget_is_refused() -> void:
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 4), "ai_reason": &"chase"}))  # 4 > 3
	assert_object(player.grid_pos).is_equal(Vector2i(0, 0))
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 3), "ai_reason": &"height"}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 3))
	controller.submit(_cmd(&"move", {"cell": Vector2i(1, 3), "ai_reason": &"chase"}))  # orçamento acabou
	assert_object(player.grid_pos).is_equal(Vector2i(0, 3))


func test_undo_returns_to_turn_start_and_restores_movement() -> void:
	controller.submit(_cmd(&"move", {"cell": Vector2i(2, 2)}))
	controller.submit(_cmd(&"undo_move"))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 0))
	assert_int(state.movement_used_this_turn).is_equal(0)
	controller.submit(_cmd(&"move", {"cell": Vector2i(0, 3)}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 3))


# --- Itens de Vigor e Energia (Story 4.9) ---

func _restorer(target: HealingItemData.Target, qty: int) -> ItemStackData:
	var stack := _potion(qty)
	(stack.item as HealingItemData).target = target
	return stack


func test_vigor_item_restores_vigor_in_combat() -> void:
	state.player_bonus_actions_remaining = 3
	player.creature.vida = Stat.new(30, 20)
	player.creature.vigor = Stat.new(10, 2)
	var stack := _restorer(HealingItemData.Target.VIGOR, 2)
	_use(stack)
	assert_int(player.creature.vigor.current_value).is_equal(7)
	assert_int(player.creature.vida.current_value).is_equal(20)
	assert_int(stack.quantity).is_equal(1)
	assert_int(state.player_bonus_actions_remaining).is_equal(2)
	assert_bool(lines.any(func(l: String) -> bool: return l.ends_with("recupera 5 de vigor."))).is_true()


func test_energy_item_restores_used_pools_in_combat() -> void:
	state.player_bonus_actions_remaining = 3
	player.creature.energia.mana = Stat.new(10, 1)
	var stack := _restorer(HealingItemData.Target.ENERGIA, 1)
	_use(stack)
	assert_int(player.creature.energia.mana.current_value).is_equal(6)
	assert_int(stack.quantity).is_equal(0)
	assert_bool(lines.any(func(l: String) -> bool: return l.ends_with("recupera 5 de energia."))).is_true()


func test_useless_resource_item_spends_nothing() -> void:
	state.player_bonus_actions_remaining = 3
	for target in [HealingItemData.Target.VIGOR, HealingItemData.Target.ENERGIA]:
		var stack := _restorer(target, 1)
		_use(stack)
		assert_int(stack.quantity).is_equal(1)
	assert_int(state.player_bonus_actions_remaining).is_equal(3)
	assert_object(state.current_unit).is_same(player)
