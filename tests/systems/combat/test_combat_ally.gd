extends GdUnitTestSuite
## Story 5.4 (FR23): a selvagem que passa para o lado do jogador, por rivalidade
## ou pelo Apaziguar. Sem cena: estado, eventos e controlador montados à mão.
## Seeds (primeiro d20 depois de Dice.set_seed): 1 -> 18, 24 -> 1, 57 -> 20.

const SEED_D20_18 := 1
const SEED_D20_1 := 24
const SEED_D20_20 := 57
const SIDE := CombatState.TEAM_PLAYER
const A := CombatAttributes.AttributeType
const RIVAL_A := [&"litoral_manha_4", &"litoral_noite_1", &"litoral_noite_3", &"litoral_qualquer_2", &"litoral_tarde_2"]
const RIVAL_B := [&"litoral_manha_2", &"litoral_noite_4", &"litoral_qualquer_3", &"litoral_tarde_1", &"litoral_tarde_3"]
## Turnos de uma luta simulada antes de acusar que travou.
const TURN_LIMIT := 600

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var wolf: CombatUnit
var beast: CombatUnit
var student: StudentData
var logs: Array = []
var rolls: Array = []
var switched: Array = []
var _previous_locale := ""


func _unit(team: int, pos: Vector2i, hp: int = 40, species: StringName = &"") -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "u%d_%d" % [team, pos.x]
	u.creature.species_id = species
	u.creature.vida = Stat.new(hp)
	u.creature.dodge_class = 10
	u.creature.level = 5
	u.team = team
	u.grid_pos = pos
	return u


func _student() -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.vida = Stat.new(18)
	s.vigor = Stat.new(10)
	s.energia = Stat.new(30)
	s.energy_resource_key = "RESOURCE.MANA"
	s.attributes.add_value(A.CARISMA, 3)
	s.known_skills.assign([&"apaziguar", &"cura_rapida", &"ataque_rapido", &"atrapalhar"])
	return s


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	Dice.set_seed(SEED_D20_18)
	_build(true)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


## Jogador, um lobo e uma fera (rivais entre si), em linha.
func _build(wild: bool, rivals: bool = true) -> void:
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	state.wild_fight = wild
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0), 40, &"slime")
	wolf = _unit(CombatState.TEAM_ENEMY, Vector2i(3, 0), 40, RIVAL_A[0])
	beast = _unit(CombatState.TEAM_ENEMY, Vector2i(5, 0), 40, RIVAL_B[0])
	if rivals:
		wolf.creature.rivals.assign(RIVAL_B)
		beast.creature.rivals.assign(RIVAL_A)
	state.units.assign([player, wolf, beast])
	state.turn_order.assign([player, wolf, beast])
	state.turn_index = -1
	state.round_number = 1
	for x in 8:
		state.valid_cells[Vector2i(x, 0)] = true
		state.valid_cells[Vector2i(x, 1)] = true
	state.grid_size = Vector2i(8, 2)
	student = _student()
	state.student = student
	logs = []
	rolls = []
	switched = []
	events.message_logged.connect(func(text: String) -> void: logs.append(text))
	events.roll_made.connect(func(roll: Dictionary) -> void: rolls.append(roll))
	events.side_switched.connect(func(ctx: Dictionary) -> void: switched.append(ctx))


func _start() -> void:
	controller.begin_first_round()
	controller.start_next_turn()


func _charm(target: CombatUnit) -> bool:
	return controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL,
			{"skill_id": &"apaziguar", "target": state.index_of(target)}))


func _skill() -> StudentSkillData:
	return ContentDB.student_skill(&"apaziguar")


# --- Dados ---

func test_litoral_rivals_are_wolves_against_beasts() -> void:
	for id: StringName in RIVAL_A:
		assert_array(ContentDB.species(id).rivals).contains_exactly_in_any_order(RIVAL_B)
	for id: StringName in RIVAL_B:
		assert_array(ContentDB.species(id).rivals).contains_exactly_in_any_order(RIVAL_A)
	var others := ContentDB.species_ids().filter(func(id: StringName) -> bool: return not RIVAL_A.has(id) and not RIVAL_B.has(id))
	for id: StringName in others:
		assert_array(ContentDB.species(id).rivals).is_empty()
	## A criatura nova leva a lista (a luta lê do CreatureData).
	assert_array(CreatureFactory.from_species(RIVAL_A[0]).rivals).contains_exactly_in_any_order(RIVAL_B)


func test_charm_dc_is_base_plus_half_level_rounded_down() -> void:
	var config := BalanceConfig.current()
	assert_int(config.charm_dc(1)).is_equal(12)
	assert_int(config.charm_dc(3)).is_equal(13)
	assert_int(config.charm_dc(5)).is_equal(14)
	assert_int(config.charm_dc(10)).is_equal(17)


func test_apaziguar_is_an_active_charisma_skill_paid_with_energy() -> void:
	var skill := _skill()
	assert_int(skill.kind).is_equal(StudentSkillData.Kind.ATIVA)
	assert_int(skill.effect).is_equal(StudentSkillData.Effect.AUXILIO)
	assert_int(skill.cost_resource).is_equal(StudentSkillData.CostResource.ENERGIA)
	assert_int(skill.cost_amount).is_equal(10)
	assert_int(skill.attack_attribute).is_equal(A.CARISMA)


# --- Rivalidade ---

func test_rival_pair_makes_one_of_them_switch() -> void:
	var order := state.turn_order.duplicate()
	var chosen := controller.apply_rivalry()
	assert_object(chosen).is_not_null()
	assert_bool(chosen == wolf or chosen == beast).is_true()
	assert_int(chosen.team).is_equal(SIDE)
	assert_bool(chosen.is_helper).is_true()
	assert_int(state.standing_enemies().size()).is_equal(1)
	assert_array(state.turn_order).is_equal(order)
	assert_int(switched.size()).is_equal(1)
	assert_str(String(switched[0].reason)).is_equal("rivalry")
	assert_str("\n".join(logs)).contains("passa a lutar ao seu lado")


func test_only_one_switches_per_fight_even_with_a_litter() -> void:
	var wolf_two := _unit(CombatState.TEAM_ENEMY, Vector2i(6, 0), 40, RIVAL_A[0])
	wolf_two.creature.rivals.assign(RIVAL_B)
	state.units.append(wolf_two)
	assert_object(controller.apply_rivalry()).is_not_null()
	assert_object(controller.apply_rivalry()).is_null()
	assert_int(state.units.filter(func(u: CombatUnit) -> bool: return u.is_helper).size()).is_equal(1)


func test_litter_copies_without_the_rival_do_not_switch() -> void:
	beast.creature.species_id = RIVAL_A[0]
	beast.creature.rivals.assign(RIVAL_B)
	assert_object(controller.apply_rivalry()).is_null()


func test_without_a_pair_no_roll_is_spent() -> void:
	_build(true, false)
	Dice.set_seed(SEED_D20_18)
	var expected := Dice.roll(20)
	Dice.set_seed(SEED_D20_18)
	assert_object(controller.apply_rivalry()).is_null()
	assert_int(Dice.roll(20)).is_equal(expected)


func test_no_switch_with_a_lone_enemy() -> void:
	beast.creature.vida.current_value = 0
	assert_object(controller.apply_rivalry()).is_null()


func test_not_a_wild_fight_never_switches() -> void:
	_build(false)
	assert_object(controller.apply_rivalry()).is_null()
	assert_bool(controller.side_switch(wolf, &"charm")).is_false()
	assert_int(wolf.team).is_equal(CombatState.TEAM_ENEMY)


func test_network_never_switches() -> void:
	state.network_mode = "host"
	assert_object(controller.apply_rivalry()).is_null()
	assert_bool(controller.side_switch(wolf, &"charm")).is_false()


# --- Apaziguar ---

func test_charm_success_switches_and_spends() -> void:
	_start()
	Dice.set_seed(SEED_D20_18)
	assert_bool(_charm(wolf)).is_true()
	assert_bool(wolf.is_helper).is_true()
	assert_int(student.energia.current_value).is_equal(20)
	assert_bool(state.student_action_ready(SIDE)).is_false()
	var roll: Dictionary = rolls.back()
	assert_int(roll.natural).is_equal(18)
	assert_int(roll.total).is_equal(21)
	assert_int(roll.against.value).is_equal(14)
	assert_str(RollText.format(roll)).is_equal("Lia: d20 (18) + Carisma 3 = 21 contra CD 14: convenceu!")
	## Continua a vez do jogador.
	assert_object(state.current_unit).is_same(player)


func test_charm_failure_changes_nothing_but_spends() -> void:
	_start()
	assert_bool(controller.resolve_charm(5, wolf, _skill())).is_true()
	assert_bool(wolf.is_helper).is_false()
	assert_int(wolf.team).is_equal(CombatState.TEAM_ENEMY)
	assert_int(student.energia.current_value).is_equal(20)
	assert_str(RollText.format(rolls.back())).is_equal("Lia: d20 (5) + Carisma 3 = 8 contra CD 14: não convenceu.")


func test_charm_meets_the_dc_exactly() -> void:
	_start()
	assert_bool(controller.resolve_charm(11, wolf, _skill())).is_true()
	assert_bool(wolf.is_helper).is_true()


func test_natural_one_fails_even_with_a_huge_bonus() -> void:
	student.attributes.add_value(A.CARISMA, 2)
	wolf.creature.level = 1
	_start()
	Dice.set_seed(SEED_D20_1)
	_charm(wolf)
	assert_bool(wolf.is_helper).is_false()
	assert_str(RollText.format(rolls.back())).contains("1 natural, não convenceu.")
	assert_int(student.energia.current_value).is_equal(20)


func test_natural_twenty_succeeds_against_any_dc_and_still_costs() -> void:
	wolf.creature.level = 30
	_start()
	Dice.set_seed(SEED_D20_20)
	_charm(wolf)
	assert_bool(wolf.is_helper).is_true()
	assert_str(RollText.format(rolls.back())).contains("20 natural, convenceu!")
	assert_int(student.energia.current_value).is_equal(20)


func _assert_refused(target: CombatUnit) -> void:
	Dice.set_seed(SEED_D20_18)
	var expected := Dice.roll(20)
	Dice.set_seed(SEED_D20_18)
	var energy := student.energia.current_value
	var rolled := rolls.size()
	_charm(target)
	assert_int(student.energia.current_value).is_equal(energy)
	assert_bool(state.student_action_ready(SIDE)).is_true()
	assert_int(rolls.size()).is_equal(rolled)
	assert_int(Dice.roll(20)).is_equal(expected)


func test_charm_refused_without_resource() -> void:
	student.energia.current_value = 9
	_start()
	_assert_refused(wolf)
	assert_bool(wolf.is_helper).is_false()


func test_charm_refused_with_a_lone_enemy() -> void:
	beast.creature.vida.current_value = 0
	_start()
	assert_str(controller.charm_block_reason()).is_equal("COMBAT.STUDENT.REASON_LONE_ENEMY")
	_assert_refused(wolf)


func test_charm_refused_with_a_helper_already() -> void:
	var third := _unit(CombatState.TEAM_ENEMY, Vector2i(6, 0))
	var fourth := _unit(CombatState.TEAM_ENEMY, Vector2i(7, 0))
	state.units.append_array([third, fourth])
	controller.side_switch(beast, &"charm")
	_start()
	assert_str(controller.charm_block_reason()).is_equal("COMBAT.STUDENT.REASON_HAS_HELPER")
	_assert_refused(wolf)


func test_a_new_charm_is_allowed_after_the_helper_falls() -> void:
	var third := _unit(CombatState.TEAM_ENEMY, Vector2i(6, 0))
	state.units.append(third)
	controller.side_switch(beast, &"charm")
	beast.creature.vida.current_value = 0
	assert_str(controller.charm_block_reason()).is_equal("")


func test_charm_refused_outside_wild_fight() -> void:
	_build(false)
	_start()
	assert_str(controller.charm_block_reason()).is_equal("COMBAT.STUDENT.REASON_NOT_WILD")
	_assert_refused(wolf)


func test_charm_refused_on_invalid_targets() -> void:
	_start()
	_assert_refused(player)
	_assert_refused(null)


## O aluno apazigua quem está jogando: a vez segue, agora pela IA do lado novo.
func test_charm_on_the_current_enemy_lets_it_act_for_the_new_side() -> void:
	var ready: Array = []
	controller.turn_ready.connect(func(unit: CombatUnit, first: bool) -> void: ready.append([unit, first]))
	state.turn_order.assign([wolf, player, beast])
	_start()
	assert_object(state.current_unit).is_same(wolf)
	## A IA já tinha escolhido o jogador como alvo antes da troca.
	controller.ai.begin_turn()
	var first_command := controller.ai.next_command(wolf)
	assert_that(first_command.type).is_equal(&"move")
	controller.submit(first_command)
	Dice.set_seed(SEED_D20_18)
	_charm(wolf)
	assert_bool(wolf.is_helper).is_true()
	assert_object(state.current_unit).is_same(wolf)
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)
	assert_array(ready.back()).is_equal([wolf, false])
	var command := controller.ai.next_command(wolf)
	assert_bool(command.type == &"move" or command.type == &"basic_attack" or command.type == &"technique").is_true()
	if command.type != &"move":
		assert_object(state.unit_at(command.cell)).is_same(beast)
	else:
		assert_int(CombatState.grid_distance(command.cell, beast.grid_pos)).is_less(CombatState.grid_distance(wolf.grid_pos, beast.grid_pos))


func test_switch_that_takes_the_last_enemy_is_a_victory() -> void:
	beast.creature.vida.current_value = 0
	assert_bool(controller.side_switch(wolf, &"charm")).is_true()
	assert_str(String(state.battle_outcome())).is_equal("victory")


# --- Limpeza entre aliados ---

func test_switch_clears_taunt_hinder_and_streak() -> void:
	wolf.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 3, "magnitude": 0, "source": player}
	wolf.hit_penalty = 3
	player.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 3, "magnitude": 0, "source": wolf}
	_start()
	events.hit_landed.emit({"attacker": wolf, "target": player, "damage": 1, "critical": false, "kind": &"basic"})
	assert_int(controller.reactions.streak_of(wolf)).is_equal(1)
	controller.side_switch(wolf, &"charm")
	assert_object(wolf.active_negative_effect).is_null()
	assert_object(player.active_negative_effect).is_null()
	assert_int(wolf.hit_penalty).is_equal(0)
	assert_int(controller.reactions.streak_of(wolf)).is_equal(0)


func test_switch_keeps_a_taunt_from_the_other_side() -> void:
	beast.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 3, "magnitude": 0, "source": player}
	controller.side_switch(wolf, &"charm")
	assert_object(beast.active_negative_effect).is_not_null()


# --- Auditoria do time do jogador ---

func test_player_unit_never_returns_the_helper() -> void:
	state.units.assign([wolf, player, beast])
	controller.side_switch(wolf, &"charm")
	assert_object(state.player_unit()).is_same(player)
	player.creature.vida.current_value = 0
	assert_object(state.player_unit()).is_same(player)


func test_helper_does_not_hold_the_fight_when_the_player_falls() -> void:
	controller.side_switch(wolf, &"charm")
	player.creature.vida.current_value = 0
	assert_str(String(state.battle_outcome())).is_equal("defeat")
	assert_bool(controller.needs_forced_swap()).is_false()
	var reserve := CreatureData.new()
	reserve.vida = Stat.new(10)
	state.player_bench.append(reserve)
	assert_str(String(state.battle_outcome())).is_equal("ongoing")
	assert_bool(controller.needs_forced_swap()).is_true()
	assert_object(controller.replace_player_creature(reserve)).is_same(player)
	assert_object(player.creature).is_same(reserve)


func test_no_enemy_standing_is_victory_even_with_player_down() -> void:
	controller.side_switch(wolf, &"charm")
	player.creature.vida.current_value = 0
	beast.creature.vida.current_value = 0
	assert_str(String(state.battle_outcome())).is_equal("victory")
	assert_bool(controller.needs_forced_swap()).is_false()


func test_helper_fleeing_by_the_portal_is_not_the_player_fleeing() -> void:
	controller.side_switch(wolf, &"charm")
	wolf.creature.passive_trait = PassiveTraitData.new()
	wolf.creature.passive_trait.kind = PassiveTraitData.Kind.PORTAL_DO_FIM
	wolf.creature.passive_trait.escape_dc = 0
	controller.deal_damage(wolf, 999, beast)
	assert_bool(wolf.has_fled).is_true()
	assert_dict(state.creatures_out).is_empty()
	assert_bool(state.player_fled).is_false()
	player.creature.vida.current_value = 0
	assert_str(String(state.battle_outcome())).is_equal("defeat")


func test_helper_has_fled_by_command_is_not_player_fled() -> void:
	controller.side_switch(wolf, &"charm")
	state.turn_order.assign([wolf, player, beast])
	_start()
	Dice.set_seed(SEED_D20_20)
	controller.submit(CombatController.command(&"flee", state.index_of(wolf)))
	assert_bool(wolf.has_fled).is_true()
	assert_bool(state.player_fled).is_false()


func test_no_bag_item_nor_swap_on_the_helper_turn() -> void:
	controller.side_switch(wolf, &"charm")
	state.turn_order.assign([wolf, player, beast])
	var item := HealingItemData.new()
	item.effect = EffectData.new()
	item.effect.effect_type = EffectData.EffectType.CURA
	item.effect.magnitude = 5
	var stack := ItemStackData.new()
	stack.item = item
	stack.quantity = 1
	var reserve := CreatureData.new()
	reserve.vida = Stat.new(10)
	state.player_bench.append(reserve)
	var own := player.creature
	_start()
	var bonus := state.player_bonus_actions_remaining
	state.side_state(0).bag.assign([stack])
	controller.submit(CombatController.command(&"use_item", state.index_of(wolf), {"item_id": stack.item.id}))
	controller.submit(CombatController.command(&"swap", state.index_of(wolf), {"bench_index": 0}))
	assert_int(stack.quantity).is_equal(1)
	assert_int(state.player_bonus_actions_remaining).is_equal(bonus)
	assert_object(player.creature).is_same(own)


func test_student_heal_goes_to_the_player_creature() -> void:
	state.units.assign([wolf, player, beast])
	controller.side_switch(wolf, &"charm")
	state.turn_order.assign([player, wolf, beast])
	wolf.creature.vida.current_value = 5
	player.creature.vida.current_value = 5
	_start()
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"}))
	assert_int(player.creature.vida.current_value).is_equal(9)
	assert_int(wolf.creature.vida.current_value).is_equal(5)


func test_student_cannot_attack_the_helper() -> void:
	controller.side_switch(wolf, &"charm")
	_start()
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ATTACK, {"target": state.index_of(wolf)}))
	assert_bool(state.student_action_ready(SIDE)).is_true()


func test_player_and_helper_cannot_hit_each_other() -> void:
	wolf.grid_pos = Vector2i(1, 0)
	controller.side_switch(wolf, &"charm")
	_start()
	controller.submit(CombatController.command(&"basic_attack", state.index_of(player), {"cell": wolf.grid_pos}))
	assert_int(wolf.creature.vida.current_value).is_equal(40)
	assert_object(state.current_unit).is_same(player)
	assert_array(rolls).is_empty()


func test_areas_respect_the_new_side() -> void:
	controller.side_switch(wolf, &"charm")
	assert_array(state.area_targets(player, 9)).contains_exactly([beast])
	assert_array(state.area_targets(wolf, 9)).contains_exactly([beast])
	assert_array(state.area_targets(beast, 9)).contains_exactly_in_any_order([player, wolf])


func test_ai_of_helper_and_of_wild_pick_the_right_targets() -> void:
	controller.side_switch(wolf, &"charm")
	assert_object(controller.ai.closest_enemy_of(wolf)).is_same(beast)
	## A selvagem pode mirar a ajudante, que está mais perto que o jogador.
	assert_object(controller.ai.closest_enemy_of(beast)).is_same(wolf)


func test_hits_on_the_helper_open_no_reaction() -> void:
	controller.side_switch(wolf, &"charm")
	_start()
	events.hit_landed.emit({"attacker": beast, "target": wolf, "damage": 1, "critical": false, "kind": &"basic"})
	events.hit_landed.emit({"attacker": beast, "target": wolf, "damage": 1, "critical": false, "kind": &"basic"})
	events.attack_missed.emit({"attacker": beast, "target": wolf, "natural": 2, "kind": &"basic"})
	assert_int(controller.reactions.streak_of(beast)).is_equal(0)
	assert_array(controller.reactions.take_post_command_options().options).is_empty()


func test_technique_on_the_helper_does_not_open_quick_defense() -> void:
	var attack := AttackData.new()
	attack.cost_type = AttackData.CostType.NENHUM
	attack.range_squares = 9
	beast.creature.attacks.assign([attack])
	controller.side_switch(wolf, &"charm")
	state.turn_order.assign([beast, player, wolf])
	_start()
	assert_bool(controller.enemy_technique_hits_player(CombatController.command(&"technique", state.index_of(beast), {"attack_index": 0, "cell": wolf.grid_pos}))).is_false()
	assert_bool(controller.enemy_technique_hits_player(CombatController.command(&"technique", state.index_of(beast), {"attack_index": 0, "cell": player.grid_pos}))).is_true()


func test_helper_has_no_synergy() -> void:
	wolf.creature.species_id = &"lobo_negro_do_mar"
	student.student_class_id = &"espadachim"
	controller.side_switch(wolf, &"charm")
	var terms := controller.hit_terms(wolf, beast, A.COMBATE)
	assert_array(terms.map(func(t: Dictionary) -> StringName: return t.label)).not_contains([&"SYNERGY"])


func test_helper_does_not_reveal_the_arena() -> void:
	controller.side_switch(wolf, &"charm")
	wolf.grid_pos = Vector2i(7, 0)
	player.vision_range = 0
	assert_float(CombatArena.vision_factor(state, Vector2i(7, 0))).is_less(1.0)


# --- Lutas inteiras ---

## Todos jogam pela IA (inclusive a criatura do jogador) e o aluno tenta o
## Apaziguar quando dá. A troca obrigatória é resolvida na hora. Devolve
## {"outcome", "turns", "helpers"}.
func _simulate(seed_value: int) -> Dictionary:
	Dice.set_seed(seed_value)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	state.wild_fight = true
	CombatArena.generate_shape(state)
	state.student = _student() if seed_value % 2 == 0 else null
	var pool: Array = RIVAL_A + RIVAL_B + [&"litoral_manha_1", &"litoral_noite_2"]
	var count := Dice.range_i(2, 4)
	var player_spawns := CombatArena.spawn_positions(state, 0, 1)
	var enemy_spawns := CombatArena.spawn_positions(state, state.grid_size.x - 1, count)
	var own := CombatUnit.new()
	own.creature = CreatureFactory.from_species(pool[Dice.range_i(0, pool.size() - 1)])
	own.team = CombatState.TEAM_PLAYER
	own.grid_pos = player_spawns[0]
	state.units.append(own)
	var reserve := CreatureFactory.from_species(pool[Dice.range_i(0, pool.size() - 1)])
	if seed_value % 3 != 0:
		state.player_bench.append(reserve)
	for i in count:
		var u := CombatUnit.new()
		u.creature = CreatureFactory.from_species(pool[Dice.range_i(0, pool.size() - 1)])
		u.team = CombatState.TEAM_ENEMY
		u.grid_pos = enemy_spawns[i]
		state.units.append(u)
	CombatArena.generate_terrain(state, player_spawns + enemy_spawns)
	for u in state.units:
		u.initiative = Dice.roll(20)
		u.dodges_remaining = u.effective_max_dodges()
	state.turn_order.assign(CombatRules.sort_by_initiative(state.units, func(u: CombatUnit) -> int: return u.initiative))
	state.round_number = 1

	var report := {"turns": 0, "helpers": 0, "friendly_hits": 0}
	events.side_switched.connect(func(_ctx: Dictionary) -> void: report.helpers += 1)
	events.hit_landed.connect(func(ctx: Dictionary) -> void:
		if ctx.kind != &"tree_fall" and ctx.attacker.team == ctx.target.team:
			report.friendly_hits += 1)
	controller.turn_gate = func() -> StringName:
		if controller.needs_forced_swap():
			controller.replace_player_creature(state.eligible_bench_creature())
		if state.battle_outcome() != &"ongoing":
			return CombatController.GATE_FINISHED
		return CombatController.GATE_CONTINUE
	controller.reaction_window_opened.connect(func(ctx: Dictionary) -> void:
		controller.submit(CombatController.reaction_command(ctx.side, ctx.options[0], true)))
	controller.turn_ready.connect(func(unit: CombatUnit, first: bool) -> void:
		if first:
			report.turns += 1
			controller.ai.begin_turn()
		if report.turns > TURN_LIMIT:
			return
		if state.has_student() and state.student_action_ready(SIDE) and controller.charm_block_reason() == "" \
				and CombatController.student_can_pay(state.student, _skill()):
			var targets := state.standing_enemies()
			## O alvo preferido é quem está jogando, para exercitar a troca na vez dela.
			var target: CombatUnit = unit if targets.has(unit) else targets[0]
			_charm(target)
			return
		controller.submit(controller.ai.next_command(unit)))
	controller.begin_first_round()
	controller.apply_rivalry()
	controller.start_next_turn()
	report["outcome"] = state.battle_outcome()
	report["phase"] = controller.phase()
	return report


func test_many_simulated_fights_always_end_with_a_result() -> void:
	var with_helper := 0
	var outcomes := {}
	for seed_value in range(1, 201):
		var report := _simulate(seed_value)
		var message := "seed %d: %s" % [seed_value, report]
		assert_int(report.turns).override_failure_message(message).is_less_equal(TURN_LIMIT)
		assert_int(report.phase).override_failure_message(message).is_equal(CombatController.Phase.FINISHED)
		assert_bool([&"victory", &"defeat", &"fled"].has(report.outcome)).override_failure_message(message).is_true()
		assert_int(report.friendly_hits).override_failure_message(message).is_equal(0)
		outcomes[report.outcome] = outcomes.get(report.outcome, 0) + 1
		if report.helpers > 0:
			with_helper += 1
	## A simulação precisa mesmo passar pelo caminho com ajudante.
	assert_int(with_helper).is_greater(50)
	assert_int(outcomes.get(&"victory", 0)).is_greater(0)
	assert_int(outcomes.get(&"defeat", 0)).is_greater(0)
