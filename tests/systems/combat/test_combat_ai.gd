extends GdUnitTestSuite
## CombatAI (Story 1.9, FR11): Técnicas/Magias por dano esperado, alvo
## (Provocar, mais próximo visível), terreno alto e árvore no caminho. A IA só
## devolve comandos; os de ponta a ponta passam pelo submit().

var state: CombatState
var events: CombatEvents
var controller: CombatController
var ai: CombatAI
var foe: CombatUnit  ## a unidade da IA
var hero: CombatUnit  ## o alvo
var lines: Array = []


func _unit(team: int, pos: Vector2i, name: String) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = name
	u.creature.vida = Stat.new(100)
	u.creature.vigor = Stat.new(10)
	u.creature.energia.mana = Stat.new(10)
	u.team = team
	u.grid_pos = pos
	return u


func _attack(dice: int, range_squares: int = 1, area: bool = false, cost: int = 2) -> AttackData:
	var a := AttackData.new()
	a.attack_name = "Golpe%d" % dice
	a.attribute_used = CombatAttributes.AttributeType.MAGIA
	a.cost_type = AttackData.CostType.VIGOR
	a.cost_amount = cost
	a.damage_dice = dice
	a.range_squares = range_squares
	a.is_area_effect = area
	return a


func before_test() -> void:
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	ai = controller.ai
	foe = _unit(CombatState.TEAM_ENEMY, Vector2i(0, 0), "Lobo")
	foe.creature.attributes.combate = 1  # básico esperado = 1
	hero = _unit(CombatState.TEAM_PLAYER, Vector2i(1, 0), "Lia")
	state.units.assign([foe, hero])
	state.turn_order.assign([foe, hero])
	state.turn_index = -1
	state.round_number = 1
	for x in 6:
		for y in 6:
			state.valid_cells[Vector2i(x, y)] = true
	lines = []
	events.message_logged.connect(func(t: String) -> void: lines.append(t))
	controller.start_next_turn()
	ai.begin_turn()


# --- Técnica / Magia por dano esperado ---

func test_expected_damage_uses_die_average_plus_attribute() -> void:
	foe.creature.attributes.magia = 2
	assert_int(ai.expected_basic_damage(foe, hero)).is_equal(1)
	assert_int(ai.expected_attack_damage(foe, _attack(10), hero)).is_equal(8)  # 5.5 → 6, + 2


func test_uses_technique_when_it_beats_basic() -> void:
	foe.creature.attacks.assign([_attack(10)])
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("technique")
	assert_int(cmd.attack_index).is_equal(0)
	assert_object(cmd.cell).is_equal(hero.grid_pos)


func test_tie_or_worse_keeps_basic() -> void:
	foe.creature.attacks.assign([_attack(1)])  # média 1 = básico 1
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)
	assert_str(ai.next_command(foe).type).is_equal("basic_attack")


func test_first_of_equal_techniques_wins() -> void:
	foe.creature.attacks.assign([_attack(1), _attack(6), _attack(6)])
	assert_int(ai.best_attack(foe, hero)).is_equal(1)


func test_silenced_uses_basic() -> void:
	foe.creature.attacks.assign([_attack(10)])
	foe.active_negative_effect = {"kind": EffectCatalog.Kind.MUDEZ, "turns_left": 3, "magnitude": 1, "source": hero}
	assert_str(ai.next_command(foe).type).is_equal("basic_attack")


func test_without_resource_uses_basic() -> void:
	foe.creature.attacks.assign([_attack(10, 1, false, 5)])
	foe.creature.vigor = Stat.new(10, 4)
	assert_str(ai.next_command(foe).type).is_equal("basic_attack")


func test_out_of_range_technique_does_not_count() -> void:
	foe.creature.attacks.assign([_attack(10, 1)])
	hero.grid_pos = Vector2i(3, 0)
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("move")
	assert_str(cmd.ai_reason).is_equal("chase")


func test_attacks_from_range_without_chasing() -> void:
	foe.creature.attacks.assign([_attack(10, 3)])
	hero.grid_pos = Vector2i(3, 0)
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("technique")
	assert_object(cmd.cell).is_equal(Vector2i(3, 0))


func test_area_sums_targets_in_radius() -> void:
	var other := _unit(CombatState.TEAM_PLAYER, Vector2i(0, 1), "Rui")
	state.units.append(other)
	foe.creature.attacks.assign([_attack(4), _attack(2, 2, true)])  # 3 contra 2 + 2
	assert_int(ai.best_attack(foe, hero)).is_equal(1)
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("area_attack")
	assert_int(cmd.attack_index).is_equal(1)


func test_area_with_nobody_in_radius_is_skipped() -> void:
	hero.grid_pos = Vector2i(4, 0)
	foe.creature.attacks.assign([_attack(10, 2, true)])
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)


func test_defense_against_the_type_changes_the_choice() -> void:
	var physical := _attack(2)  # média 2 contra básico 1
	physical.has_damage_type = true
	physical.damage_type = DamageType.Type.CORTANTE
	foe.creature.attacks.assign([physical])
	assert_int(ai.best_attack(foe, hero)).is_equal(0)
	var defense := DefenseData.new()
	defense.kind = DefenseData.Kind.FISICA
	hero.creature.defenses.assign([defense])  # metade: 1, empata com o básico
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)


# --- Alvo ---

func test_taunt_wins_over_closest() -> void:
	var taunter := _unit(CombatState.TEAM_PLAYER, Vector2i(0, 1), "Rui")
	state.units.append(taunter)
	foe.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 3, "magnitude": 1, "source": taunter}
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("basic_attack")
	assert_object(cmd.cell).is_equal(taunter.grid_pos)


func test_invisible_enemy_is_ignored() -> void:
	hero.add_guard(EffectCatalog.Kind.INVISIBILIDADE, 3, 0)
	var other := _unit(CombatState.TEAM_PLAYER, Vector2i(3, 0), "Rui")
	state.units.append(other)
	assert_object(ai.closest_enemy_of(foe)).is_same(other)


func test_defends_when_every_enemy_is_immune() -> void:
	foe.creature.types.assign([CreatureType.Type.BESTAS])
	var immune_type: int = -1
	for t in CreatureType.Type.values():
		if CreatureType.attack_multiplier([CreatureType.Type.BESTAS], [t]) == 0.0:
			immune_type = t
	assert_int(immune_type).is_not_equal(-1)
	hero.creature.types.assign([immune_type])
	assert_str(ai.next_command(foe).type).is_equal("defend")
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("se defende"))).is_true()


# --- Terreno ---

func test_climbs_to_higher_cell_next_to_target() -> void:
	hero.grid_pos = Vector2i(2, 0)
	state.terrain_heights[Vector2i(2, 0)] = 1
	state.terrain_heights[Vector2i(1, 0)] = 1
	state.terrain_obstacles[Vector2i(1, 0)] = "pedra"
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("move")
	assert_str(cmd.ai_reason).is_equal("height")
	assert_object(cmd.cell).is_equal(Vector2i(1, 0))


func test_attacks_tree_when_path_is_blocked() -> void:
	hero.grid_pos = Vector2i(4, 0)
	for y in 6:
		state.terrain_obstacles[Vector2i(1, y)] = "arvore"
		state.trees[Vector2i(1, y)] = {"hp": 3, "max_hp": 3, "fallen": false}
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("attack_tree")
	assert_object(cmd.cell).is_equal(Vector2i(1, 0))


# --- Fluxo ---

func test_refused_final_command_turns_into_pass() -> void:
	assert_str(ai.next_command(foe).type).is_equal("basic_attack")
	assert_str(ai.next_command(foe).type).is_equal("pass")
	ai.begin_turn()
	assert_str(ai.next_command(foe).type).is_equal("basic_attack")


func test_technique_goes_through_submit() -> void:
	foe.creature.attacks.assign([_attack(10)])
	for s in range(1, 200):  # d20 sem 1 nem 20 (o crítico não gasta)
		Dice.set_seed(s)
		var n := Dice.roll(20)
		if n > 1 and n < 20:
			Dice.set_seed(s)
			break
	assert_bool(controller.submit(ai.next_command(foe))).is_true()
	assert_int(foe.creature.vigor.current_value).is_equal(8)
	assert_object(state.current_unit).is_same(hero)


func test_chase_goes_through_submit_within_budget() -> void:
	hero.grid_pos = Vector2i(5, 0)
	assert_bool(controller.submit(ai.next_command(foe))).is_true()
	assert_object(foe.grid_pos).is_equal(Vector2i(3, 0))
	assert_int(state.movement_used_this_turn).is_equal(3)
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("se aproxima"))).is_true()


# --- Revisão da Story 1.9 ---

func test_same_arcane_type_makes_a_tied_technique_win() -> void:
	foe.creature.attributes.combate = 4  # básico 4
	var fire := _attack(7)  # média 4, empata
	fire.has_damage_type = true
	fire.damage_type = DamageType.Type.IGNEO
	foe.creature.attacks.assign([fire])
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)
	foe.creature.arcane_affinities.assign([DamageType.Type.IGNEO])  # +25%: 5
	assert_int(ai.best_attack(foe, hero)).is_equal(0)


func test_target_that_nullifies_the_type_gets_the_basic() -> void:
	var fire := _attack(10)
	fire.has_damage_type = true
	fire.damage_type = DamageType.Type.IGNEO
	foe.creature.attacks.assign([fire])
	assert_int(ai.best_attack(foe, hero)).is_equal(0)
	var nullifier: int = -1
	for t in DamageType.Type.values():
		if DamageType.get_arcane_relation(t, DamageType.Type.IGNEO) == DamageType.ArcaneRelation.ANULA:
			nullifier = t
	assert_int(nullifier).is_not_equal(-1)
	hero.creature.arcane_affinities.assign([nullifier])
	assert_int(ai.expected_attack_damage(foe, fire, hero)).is_equal(0)
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)


func test_adjacent_but_out_of_range_uses_basic() -> void:
	foe.creature.attacks.assign([_attack(10, 0)])
	assert_str(ai.next_command(foe).type).is_equal("basic_attack")


func test_zero_dice_expects_only_the_attribute() -> void:
	foe.creature.attributes.magia = 3
	assert_int(ai.expected_attack_damage(foe, _attack(0), hero)).is_equal(3)


func test_taunter_further_away_is_chased() -> void:
	var taunter := _unit(CombatState.TEAM_PLAYER, Vector2i(4, 0), "Rui")
	state.units.append(taunter)
	foe.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 3, "magnitude": 1, "source": taunter}
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("move")
	assert_int(CombatState.grid_distance(cmd.cell, taunter.grid_pos)).is_equal(1)


func test_taunted_area_must_hit_the_taunter() -> void:
	var taunter := _unit(CombatState.TEAM_PLAYER, Vector2i(4, 0), "Rui")
	state.units.append(taunter)
	foe.creature.attacks.assign([_attack(10, 2, true)])  # atinge o herói, não o provocador
	assert_int(ai.best_attack(foe, taunter)).is_equal(0)
	foe.active_negative_effect = {"kind": EffectCatalog.Kind.PROVOCAR, "turns_left": 3, "magnitude": 1, "source": taunter}
	assert_int(ai.best_attack(foe, taunter)).is_equal(CombatAI.BASIC)


func test_invisible_neighbour_makes_it_chase_the_other() -> void:
	hero.add_guard(EffectCatalog.Kind.INVISIBILIDADE, 3, 0)
	var other := _unit(CombatState.TEAM_PLAYER, Vector2i(4, 0), "Rui")
	state.units.append(other)
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("move")
	assert_int(CombatState.grid_distance(cmd.cell, other.grid_pos)).is_equal(1)


func test_uses_ranged_technique_when_chase_falls_short() -> void:
	foe.creature.attributes.combate = 4  # básico 4 vence a Técnica (média 2)
	foe.creature.movement = 1
	foe.creature.attacks.assign([_attack(2, 3)])
	hero.grid_pos = Vector2i(4, 0)  # a 4: fora do alcance 3; depois de 1 passo, dentro
	var move := ai.next_command(foe)
	assert_str(move.type).is_equal("move")
	assert_bool(controller.submit(move)).is_true()
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("technique")  # não colou: Técnica no alcance em vez de passar


func test_refused_technique_through_controller_then_passes() -> void:
	foe.creature.attacks.assign([_attack(10)])
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("technique")
	foe.creature.vigor = Stat.new(10, 0)  # o controlador recusa sem encerrar o turno
	controller.submit(cmd)
	assert_object(state.current_unit).is_same(foe)
	assert_bool(lines.has("Recursos insuficientes para Golpe10.")).is_true()
	var next := ai.next_command(foe)
	assert_str(next.type).is_equal("pass")
	controller.submit(next)
	assert_object(state.current_unit).is_same(hero)


func test_long_detour_prefers_the_tree() -> void:
	hero.grid_pos = Vector2i(4, 0)
	for y in 5:  # muro de árvores com uma brecha só em y = 5
		state.terrain_obstacles[Vector2i(1, y)] = "arvore"
		state.trees[Vector2i(1, y)] = {"hp": 3, "max_hp": 3, "fallen": false}
	assert_bool(ai.bfs_path_to_adjacent(foe.grid_pos, hero.grid_pos).size() > 4 + CombatAI.AI_DETOUR_ALLOWANCE).is_true()
	var cmd := ai.next_command(foe)
	assert_str(cmd.type).is_equal("attack_tree")


# --- Alfa (Story 7.1) ---

func _alpha(attacks: Array) -> void:
	foe.creature.is_alpha = true
	foe.creature.attacks.assign(attacks)


func test_alpha_uses_its_attack_even_when_basic_is_as_good() -> void:
	_alpha([_attack(1)])
	assert_int(ai.best_attack(foe, hero)).is_equal(0)
	assert_str(ai.next_command(foe).type).is_equal("technique")


func test_alpha_picks_the_attack_with_more_expected_damage() -> void:
	_alpha([_attack(4), _attack(10, 2, true)])
	assert_int(ai.best_attack(foe, hero)).is_equal(1)
	_alpha([_attack(10), _attack(4, 2, true)])
	assert_int(ai.best_attack(foe, hero)).is_equal(0)


func test_alpha_without_resource_or_range_falls_back_to_the_common_rule() -> void:
	_alpha([_attack(10, 1, false, 99)])
	assert_int(ai.best_attack(foe, hero)).is_equal(CombatAI.BASIC)
	_alpha([_attack(10)])
	hero.grid_pos = Vector2i(4, 0)
	assert_str(ai.next_command(foe).type).is_equal("move")
