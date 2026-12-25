extends GdUnitTestSuite
## Story 2.5 (FR18, FR21; arquitetura P1): a janela de reação do aluno e as 3
## skills de reação iniciais. Sem cena: estado, eventos e controlador montados
## à mão. O inimigo começa (ordem [inimigo, jogador]) para a ação do aluno não
## ser renovada por uma rodada nova no meio do teste.
##
## Seeds (d20 seguidos depois de Dice.set_seed): 0 -> 4, 4; 1 -> 18, 9;
## 3 -> 5, 19; 4 -> 18, 20; 24 -> 1; 27 -> 5, 1.

const SIDE := CombatState.TEAM_PLAYER
const TEST_REACTION := &"teste_reacao"

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var student: StudentData
var opened: Array = []
var closed := 0
var acted: Array = []
var rolls: Array = []
var logs: Array = []
var _previous_locale := ""


func _unit(team: int, pos: Vector2i, hp: int = 20) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d_%d" % [team, pos.x]
	u.creature.vida = Stat.new(hp)
	u.creature.dodge_class = 10
	u.team = team
	u.grid_pos = pos
	return u


func _student(skills: Array[StringName]) -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.vida = Stat.new(18)
	s.vigor = Stat.new(10)
	s.energia = Stat.new(30)
	s.energy_resource_key = "RESOURCE.MANA"
	s.attributes.add_value(CombatAttributes.AttributeType.COMBATE, 3)
	s.known_skills.assign(skills)
	return s


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0))
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0))
	state.units.assign([player, enemy])
	state.turn_order.assign([enemy, player])
	state.turn_index = -1
	state.round_number = 1
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(2, 0): true, Vector2i(3, 0): true}
	student = _student([&"ataque_rapido"])
	state.student = student
	opened = []
	closed = 0
	acted = []
	rolls = []
	logs = []
	controller.reaction_window_opened.connect(func(ctx: Dictionary) -> void: opened.append(ctx))
	controller.reaction_window_closed.connect(func() -> void: closed += 1)
	events.student_acted.connect(func(ctx: Dictionary) -> void: acted.append(ctx))
	events.message_logged.connect(func(text: String) -> void: logs.append(text))
	events.roll_made.connect(func(roll: Dictionary) -> void: rolls.append(roll))
	controller.begin_first_round()
	controller.start_next_turn()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	ContentDB._skills.erase(TEST_REACTION)


# --- Ajudantes ---

func _use(skills: Array[StringName]) -> void:
	student.known_skills.assign(skills)


func _enemy_basic_attack() -> bool:
	return controller.submit(CombatController.command(&"basic_attack", state.index_of(enemy), {"cell": player.grid_pos}))


## Erro garantido do inimigo: seed 1 dá 18 natural, a aliada tem esquiva e CE 100.
func _force_enemy_miss() -> void:
	player.dodges_remaining = 1
	player.creature.dodge_class = 100
	Dice.set_seed(1)


## Acerto garantido do inimigo: sem esquivas o golpe acerta (seed 1 = 18, não 1).
func _force_enemy_hit() -> void:
	player.dodges_remaining = 0
	Dice.set_seed(1)


func _technique(area: bool = false, range_squares: int = 3) -> AttackData:
	var a := AttackData.new()
	a.attack_name = "Rajada"
	a.cost_type = AttackData.CostType.NENHUM
	a.cost_amount = 0
	a.damage_dice = 4
	a.range_squares = range_squares
	a.is_area_effect = area
	enemy.creature.attacks.assign([a])
	return a


func _enemy_technique(area: bool = false) -> bool:
	var type := &"area_attack" if area else &"technique"
	return controller.submit(CombatController.command(type, state.index_of(enemy), {"attack_index": 0, "cell": player.grid_pos}))


func _accept(skill_id: StringName) -> bool:
	return controller.submit(CombatController.reaction_command(SIDE, skill_id, true))


func _decline() -> bool:
	return controller.submit(CombatController.reaction_command(SIDE, &"", false))


func _window_open() -> bool:
	return controller.phase() == CombatController.Phase.REACTION_WINDOW


func _logged(fragment: String) -> bool:
	return logs.any(func(text: String) -> bool: return text.contains(fragment))


func _student_rolls() -> Array:
	return rolls.filter(func(r: Dictionary) -> bool: return r.get("against", {}).get("actor_name", "") == "Lia" or r.get("actor_name", "") == "Lia")


func _end_player_turn() -> void:
	controller.submit(CombatController.command(&"pass", state.index_of(player)))


# --- Janela: abre, pausa, responde ---

func test_enemy_miss_opens_window_after_the_command() -> void:
	_force_enemy_miss()
	assert_bool(_enemy_basic_attack()).is_true()
	assert_bool(_window_open()).is_true()
	assert_array(controller.reaction_options()).is_equal([&"ataque_rapido"])
	assert_int(opened.size()).is_equal(1)
	assert_str(String(opened[0].triggers[0].trigger)).is_equal("attack_missed")
	assert_object(opened[0].triggers[0].ctx.attacker).is_same(enemy)
	## Pausado antes do fim do turno do inimigo.
	assert_object(state.current_unit).is_same(enemy)


func test_window_pauses_creature_and_intervene_commands() -> void:
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_bool(controller.submit(CombatController.command(&"pass", state.index_of(enemy)))).is_false()
	assert_bool(controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ATTACK, {"target": state.index_of(enemy)}))).is_false()
	assert_bool(_window_open()).is_true()
	assert_bool(state.student_action_ready(SIDE)).is_true()


func test_accept_quick_attack_hits_the_enemy_that_missed() -> void:
	_force_enemy_miss()
	_enemy_basic_attack()
	enemy.dodges_remaining = 0
	Dice.set_seed(1)  ## d20 do aluno: 18
	assert_bool(_accept(&"ataque_rapido")).is_true()
	## 1d6 + Combate 3: entre 4 e 9.
	assert_int(enemy.creature.vida.current_value).is_between(11, 16)
	assert_int(student.vigor.current_value).is_equal(0)
	assert_bool(state.student_action_ready(SIDE)).is_false()
	assert_int(acted.size()).is_equal(1)
	assert_str(String(acted[0].action)).is_equal("reaction")
	assert_str(String(acted[0].skill_id)).is_equal("ataque_rapido")
	assert_object(acted[0].target).is_same(enemy)
	assert_int(closed).is_equal(1)
	## O fluxo continuou: o turno do inimigo acabou, é a vez da aliada.
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)
	assert_str(_student_rolls().back().actor_name).is_equal("Lia")


func test_quick_attack_miss_still_spends_action_and_cost() -> void:
	_force_enemy_miss()
	_enemy_basic_attack()
	enemy.dodges_remaining = 1
	enemy.creature.dodge_class = 100
	Dice.set_seed(1)
	_accept(&"ataque_rapido")
	assert_int(enemy.creature.vida.current_value).is_equal(20)
	assert_int(student.vigor.current_value).is_equal(0)
	assert_bool(state.student_action_ready(SIDE)).is_false()


func test_decline_spends_nothing_and_flow_continues() -> void:
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_bool(_decline()).is_true()
	assert_int(student.vigor.current_value).is_equal(10)
	assert_bool(state.student_action_ready(SIDE)).is_true()
	assert_int(acted.size()).is_equal(0)
	assert_int(closed).is_equal(1)
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)


func test_reaction_command_rejected_without_window() -> void:
	assert_bool(_accept(&"ataque_rapido")).is_false()
	assert_bool(_decline()).is_false()


func test_reaction_command_rejected_with_skill_not_offered() -> void:
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_bool(_accept(&"atrapalhar")).is_false()
	assert_bool(_window_open()).is_true()
	assert_bool(state.student_action_ready(SIDE)).is_true()


func test_quick_attack_knocking_out_last_enemy_wins() -> void:
	controller.turn_gate = func() -> StringName:
		return CombatController.GATE_FINISHED if state.battle_outcome() != &"ongoing" else CombatController.GATE_CONTINUE
	_force_enemy_miss()
	_enemy_basic_attack()
	enemy.creature.vida.current_value = 1
	enemy.dodges_remaining = 0
	Dice.set_seed(1)
	_accept(&"ataque_rapido")
	assert_str(String(state.battle_outcome())).is_equal("victory")
	assert_int(controller.phase()).is_equal(CombatController.Phase.FINISHED)


# --- Quando NÃO abre ---

func test_no_window_when_enemy_hits() -> void:
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_bool(_window_open()).is_false()
	assert_int(opened.size()).is_equal(0)


func test_no_window_without_action() -> void:
	state.student_action_available[SIDE] = false
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)
	assert_object(state.current_unit).is_same(player)


func test_no_window_without_resource() -> void:
	student.vigor.current_value = 9
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)


func test_no_window_when_skill_is_not_among_the_four_active() -> void:
	_use([&"cura_rapida", &"x2", &"x3", &"x4", &"ataque_rapido"])
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)


func test_no_window_without_student() -> void:
	state.student = null
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)
	assert_object(state.current_unit).is_same(player)


## Story 8.5: em rede a reação também abre (os dois lados em test_pvp_student).
func test_window_opens_in_network_too() -> void:
	state.network_mode = "host"
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(1)


func test_no_window_when_the_player_creature_misses() -> void:
	_force_enemy_hit()
	_enemy_basic_attack()  ## turno do inimigo acaba (acerto: sem janela)
	enemy.dodges_remaining = 1
	enemy.creature.dodge_class = 100
	Dice.set_seed(1)
	controller.submit(CombatController.command(&"basic_attack", state.index_of(player), {"cell": enemy.grid_pos}))
	assert_int(opened.size()).is_equal(0)


func test_enemy_fumble_counts_as_a_miss() -> void:
	Dice.set_seed(24)  ## 1 natural
	_enemy_basic_attack()
	assert_bool(_window_open()).is_true()
	assert_array(controller.reaction_options()).is_equal([&"ataque_rapido"])


func test_option_dropped_when_the_enemy_that_missed_fell() -> void:
	enemy.creature.vida.current_value = 1
	Dice.set_seed(24)  ## 1 natural: o contra-ataque da aliada derruba o inimigo
	_enemy_basic_attack()
	assert_bool(enemy.is_alive()).is_false()
	assert_int(opened.size()).is_equal(0)


# --- Defesa Rápida ---

func _defender(resistencia: int) -> void:
	_use([&"defesa_rapida"])
	student.attributes.add_value(CombatAttributes.AttributeType.RESISTENCIA, resistencia)
	player.dodges_remaining = 0


func test_enemy_technique_opens_window_before_the_roll() -> void:
	_defender(0)
	_technique()
	assert_bool(_enemy_technique()).is_true()
	assert_bool(_window_open()).is_true()
	assert_array(controller.reaction_options()).is_equal([&"defesa_rapida"])
	assert_str(String(opened[0].triggers[0].trigger)).is_equal("technique_used")
	assert_str(opened[0].triggers[0].ctx.attack.attack_name).is_equal("Rajada")
	assert_int(rolls.size()).is_equal(0)
	assert_int(player.creature.vida.current_value).is_equal(20)


func test_defense_win_nullifies_the_damage() -> void:
	_defender(0)
	_technique()
	_enemy_technique()
	Dice.set_seed(3)  ## inimigo 5; aluno 19
	assert_bool(_accept(&"defesa_rapida")).is_true()
	assert_int(player.creature.vida.current_value).is_equal(20)
	assert_int(student.vigor.current_value).is_equal(0)
	assert_bool(state.student_action_ready(SIDE)).is_false()
	var roll: Dictionary = rolls.back()
	assert_str(String(roll.kind)).is_equal("opposed")
	assert_str(String(roll.outcome)).is_equal("nullified")
	assert_int(roll.total).is_equal(5)
	assert_int(roll.against.total).is_equal(19)
	assert_str(roll.against.actor_name).is_equal("Lia")
	assert_bool(_logged("anula o golpe")).is_true()
	## O turno do inimigo terminou normalmente.
	assert_object(state.current_unit).is_same(player)


func test_defense_loss_lets_the_damage_through() -> void:
	_defender(2)
	_technique()
	_enemy_technique()
	Dice.set_seed(1)  ## inimigo 18; aluno 9 + 2 = 11
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_less(20)
	assert_str(String(rolls.back().outcome)).is_not_equal("nullified")
	assert_int(student.vigor.current_value).is_equal(0)


func test_defense_tie_goes_to_the_attacker() -> void:
	_defender(0)
	_technique()
	_enemy_technique()
	Dice.set_seed(0)  ## inimigo 4; aluno 4
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_less(20)


func test_defense_natural_20_always_wins() -> void:
	_defender(0)
	enemy.creature.attributes.add_value(CombatAttributes.AttributeType.COMBATE, 5)
	_technique()
	_enemy_technique()
	Dice.set_seed(4)  ## inimigo 18 + 5 = 23; aluno 20 natural
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_equal(20)


func test_defense_natural_1_always_loses() -> void:
	_defender(5)
	_technique()
	_enemy_technique()
	Dice.set_seed(27)  ## inimigo 5; aluno 1 + 5 = 6, mas 1 natural
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_less(20)


func test_enemy_fumble_skips_the_defense_roll_but_spends_it() -> void:
	_defender(0)
	_technique()
	_enemy_technique()
	Dice.set_seed(24)  ## inimigo 1 natural
	_accept(&"defesa_rapida")
	assert_int(_student_rolls().size()).is_equal(0)
	assert_int(student.vigor.current_value).is_equal(0)
	assert_bool(state.student_action_ready(SIDE)).is_false()


func test_decline_defense_runs_the_attack_normally() -> void:
	_defender(5)
	_technique()
	_enemy_technique()
	Dice.set_seed(1)
	_decline()
	assert_int(player.creature.vida.current_value).is_less(20)
	assert_int(student.vigor.current_value).is_equal(10)
	assert_object(state.current_unit).is_same(player)


func test_no_defense_window_for_a_technique_out_of_range() -> void:
	_defender(0)
	enemy.grid_pos = Vector2i(3, 0)
	_technique(false, 1)
	_enemy_technique()
	assert_int(opened.size()).is_equal(0)


func test_no_defense_window_for_a_basic_attack() -> void:
	_defender(0)
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)


func test_no_defense_window_without_resource_for_the_technique() -> void:
	_defender(0)
	var a := _technique()
	a.cost_type = AttackData.CostType.VIGOR
	a.cost_amount = 50
	enemy.creature.vigor = Stat.new(10)
	_enemy_technique()
	assert_int(opened.size()).is_equal(0)


func test_area_defense_nullifies_only_for_the_ally() -> void:
	_defender(0)
	_technique(true, 3)
	assert_bool(_enemy_technique(true)).is_true()
	assert_bool(_window_open()).is_true()
	Dice.set_seed(3)  ## d20 do feitiço 5; aluno 19
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_equal(20)
	assert_str(String(rolls.back().outcome)).is_equal("nullified")


# --- Atrapalhar ---

func _mage() -> void:
	_use([&"atrapalhar"])


## Turno do inimigo de novo: a aliada passa e a rodada vira (ação renovada).
func _next_enemy_turn() -> void:
	_end_player_turn()
	assert_object(state.current_unit).is_same(enemy)


func test_two_hits_in_a_row_open_hinder() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)
	assert_int(controller.reactions.streak_of(enemy)).is_equal(1)
	_next_enemy_turn()
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_bool(_window_open()).is_true()
	assert_array(controller.reaction_options()).is_equal([&"atrapalhar"])
	assert_str(String(opened[0].triggers[0].trigger)).is_equal("hit_streak_2")
	assert_int(controller.reactions.streak_of(enemy)).is_equal(0)


func test_a_miss_resets_the_streak() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	_next_enemy_turn()
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(controller.reactions.streak_of(enemy)).is_equal(0)
	_next_enemy_turn()
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)
	assert_int(controller.reactions.streak_of(enemy)).is_equal(1)


func test_streak_is_per_attacker() -> void:
	_mage()
	var other := _unit(CombatState.TEAM_ENEMY, Vector2i(0, 1))
	state.valid_cells[Vector2i(0, 1)] = true
	state.units.append(other)
	state.turn_order.assign([enemy, other, player])
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_object(state.current_unit).is_same(other)
	player.dodges_remaining = 0
	Dice.set_seed(1)
	controller.submit(CombatController.command(&"basic_attack", state.index_of(other), {"cell": player.grid_pos}))
	assert_int(opened.size()).is_equal(0)
	assert_int(controller.reactions.streak_of(enemy)).is_equal(1)
	assert_int(controller.reactions.streak_of(other)).is_equal(1)


func test_counter_attack_counts_as_a_hit() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	## Vez da aliada: 1 natural no ataque dela dá o contra-ataque garantido ao inimigo.
	Dice.set_seed(24)
	controller.submit(CombatController.command(&"basic_attack", state.index_of(player), {"cell": enemy.grid_pos}))
	assert_bool(_window_open()).is_true()
	assert_array(controller.reaction_options()).is_equal([&"atrapalhar"])
	## Janela no turno da aliada: recusar fecha o turno dela (o 1 encerra).
	_decline()
	assert_object(state.current_unit).is_same(enemy)


func test_accept_hinder_rolls_d4_and_penalizes_the_next_attack_once() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	_next_enemy_turn()
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_bool(_accept(&"atrapalhar")).is_true()
	var penalty := enemy.hit_penalty
	assert_int(penalty).is_between(1, 4)
	assert_int(student.energia.current_value).is_equal(20)
	assert_bool(_logged("leva −%d no acerto" % penalty)).is_true()
	## Próximo golpe do inimigo: o termo aparece na conta e sai do total.
	_next_enemy_turn()
	player.dodges_remaining = 1
	player.creature.dodge_class = 10
	Dice.set_seed(1)  ## 18 natural
	_enemy_basic_attack()
	var roll: Dictionary = rolls.back()
	var hinder: Array = roll.terms.filter(func(t: Dictionary) -> bool: return t.label == &"HINDER")
	assert_int(hinder.size()).is_equal(1)
	assert_int(hinder[0].value).is_equal(-penalty)
	assert_int(roll.total).is_equal(18 - penalty)
	assert_int(enemy.hit_penalty).is_equal(0)


func test_hinder_penalty_is_consumed_even_on_natural_20_or_1() -> void:
	enemy.hit_penalty = 3
	_force_enemy_hit()
	Dice.set_seed(24)  ## 1 natural
	_enemy_basic_attack()
	assert_int(enemy.hit_penalty).is_equal(0)


# --- Várias opções ---

func _register_test_reaction() -> void:
	var skill := StudentSkillData.new()
	skill.id = TEST_REACTION
	skill.name_key = "Teste"
	skill.kind = StudentSkillData.Kind.REACAO
	skill.trigger = &"attack_missed"
	skill.cost_resource = StudentSkillData.CostResource.ENERGIA
	skill.cost_amount = 10
	skill.effect = StudentSkillData.Effect.PENALIDADE_ACERTO
	skill.penalty_die = 4
	ContentDB._skills[TEST_REACTION] = skill


func test_two_skills_on_the_same_trigger_share_one_window() -> void:
	_register_test_reaction()
	_use([&"ataque_rapido", TEST_REACTION])
	_force_enemy_miss()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(1)
	assert_array(controller.reaction_options()).is_equal([&"ataque_rapido", TEST_REACTION])
	assert_int(opened[0].triggers.size()).is_equal(2)
	## Escolhe uma: só ela é paga.
	_accept(TEST_REACTION)
	assert_int(student.energia.current_value).is_equal(20)
	assert_int(student.vigor.current_value).is_equal(10)
	assert_int(enemy.hit_penalty).is_between(1, 4)


func test_reaction_rule_quick_defense_wins() -> void:
	assert_bool(CombatRules.quick_defense_wins(20, 20, 30)).is_true()
	assert_bool(CombatRules.quick_defense_wins(1, 30, 5)).is_false()
	assert_bool(CombatRules.quick_defense_wins(10, 12, 12)).is_false()
	assert_bool(CombatRules.quick_defense_wins(10, 13, 12)).is_true()


# --- Revisão da Story 2.5 ---

func test_no_window_when_the_enemy_is_silenced() -> void:
	_defender(0)
	_technique()
	enemy.active_negative_effect = {"kind": EffectCatalog.Kind.MUDEZ, "turns_left": 2, "magnitude": 0}
	_enemy_technique()
	assert_int(opened.size()).is_equal(0)


func test_no_window_for_an_invalid_attack_index() -> void:
	_defender(0)
	_technique()
	controller.submit(CombatController.command(&"technique", state.index_of(enemy), {"attack_index": 5, "cell": player.grid_pos}))
	assert_int(opened.size()).is_equal(0)


func test_no_window_when_the_technique_aims_at_another_cell() -> void:
	_defender(0)
	_technique()
	controller.submit(CombatController.command(&"technique", state.index_of(enemy), {"attack_index": 0, "cell": Vector2i(2, 0)}))
	assert_int(opened.size()).is_equal(0)


func test_no_window_when_the_ally_is_outside_the_area() -> void:
	_defender(0)
	enemy.grid_pos = Vector2i(3, 0)
	_technique(true, 1)
	_enemy_technique(true)
	assert_int(opened.size()).is_equal(0)


func test_no_technique_window_without_student() -> void:
	_defender(0)
	state.student = null
	_technique()
	_enemy_technique()
	assert_int(opened.size()).is_equal(0)


func test_streak_not_counted_without_student() -> void:
	state.student = null
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_int(controller.reactions.streak_of(enemy)).is_equal(0)


func test_hinder_penalty_is_consumed_on_natural_20() -> void:
	enemy.hit_penalty = 3
	player.dodges_remaining = 0
	Dice.set_seed(57)  ## 20 natural
	_enemy_basic_attack()
	assert_int(enemy.hit_penalty).is_equal(0)


func test_hinder_penalty_applies_to_a_technique_and_is_consumed() -> void:
	_technique()
	enemy.hit_penalty = 2
	player.dodges_remaining = 1
	Dice.set_seed(1)  ## 18 natural
	_enemy_technique()
	var hinder: Array = rolls.back().terms.filter(func(t: Dictionary) -> bool: return t.label == &"HINDER")
	assert_int(hinder.size()).is_equal(1)
	assert_int(hinder[0].value).is_equal(-2)
	assert_int(enemy.hit_penalty).is_equal(0)


func test_hinder_penalty_applies_to_every_area_target_then_is_consumed() -> void:
	var second := _unit(CombatState.TEAM_PLAYER, Vector2i(2, 0))
	second.dodges_remaining = 1
	state.units.append(second)
	_technique(true, 3)
	enemy.hit_penalty = 2
	player.dodges_remaining = 1
	Dice.set_seed(1)
	_enemy_technique(true)
	var area_rolls: Array = rolls.filter(func(r: Dictionary) -> bool: return r.actor == enemy)
	assert_int(area_rolls.size()).is_equal(2)
	for roll in area_rolls:
		assert_bool(roll.terms.any(func(t: Dictionary) -> bool: return t.label == &"HINDER" and t.value == -2)).is_true()
	assert_int(enemy.hit_penalty).is_equal(0)


func test_defense_against_an_enemy_natural_20() -> void:
	_defender(5)
	_technique()
	_enemy_technique()
	Dice.set_seed(57)  ## inimigo 20 natural; aluno 16 + 5 = 21
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_equal(20)
	assert_str(String(rolls.back().outcome)).is_equal("nullified")


func test_blocked_hit_has_no_bonus_effect_and_resets_the_streak() -> void:
	_defender(0)
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_int(controller.reactions.streak_of(enemy)).is_equal(1)
	_next_enemy_turn()
	var a := _technique()
	a.has_bonus_effect = true
	a.bonus_effect = EffectCatalog.Kind.ENVENENADO
	player.dodges_remaining = 0
	var hp_before := player.creature.vida.current_value
	_enemy_technique()
	Dice.set_seed(3)  ## inimigo 5; aluno 19
	_accept(&"defesa_rapida")
	assert_int(player.creature.vida.current_value).is_equal(hp_before)
	assert_int(player.poison_turns).is_equal(0)
	assert_object(player.active_negative_effect).is_null()
	assert_int(controller.reactions.streak_of(enemy)).is_equal(0)


func test_unused_defense_is_logged() -> void:
	_defender(0)
	_technique()
	_enemy_technique()
	Dice.set_seed(24)  ## inimigo 1 natural
	_accept(&"defesa_rapida")
	assert_bool(_logged("não foi necessária")).is_true()


func test_swapping_the_ally_resets_the_streak() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	var fresh := CreatureData.new()
	fresh.creature_name = "reserva"
	fresh.vida = Stat.new(20)
	fresh.dodge_class = 10
	player.creature = fresh
	_next_enemy_turn()
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_int(opened.size()).is_equal(0)
	assert_int(controller.reactions.streak_of(enemy)).is_equal(1)


func test_hinder_does_not_stack() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	_next_enemy_turn()
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_bool(_window_open()).is_true()
	## Penalidade de 4 ainda pendente (o contra-ataque não a consumiria): o
	## novo d4 (1 a 4) não soma, fica a maior.
	enemy.hit_penalty = 4
	_accept(&"atrapalhar")
	assert_int(enemy.hit_penalty).is_equal(4)


func test_no_window_after_the_fight_is_lost() -> void:
	_mage()
	_force_enemy_hit()
	_enemy_basic_attack()
	_next_enemy_turn()
	player.creature.vida.current_value = 1
	_force_enemy_hit()
	_enemy_basic_attack()
	assert_str(String(state.battle_outcome())).is_equal("defeat")
	assert_int(opened.size()).is_equal(0)
	assert_int(student.energia.current_value).is_equal(30)


func test_accept_rechecks_the_round_action() -> void:
	_force_enemy_miss()
	_enemy_basic_attack()
	state.student_action_available[SIDE] = false
	_accept(&"ataque_rapido")
	assert_int(acted.size()).is_equal(0)
	assert_int(student.vigor.current_value).is_equal(10)
	assert_bool(_logged("não aconteceu")).is_true()


func test_area_fumble_counts_as_a_miss() -> void:
	_technique(true, 3)
	Dice.set_seed(24)  ## 1 natural no feitiço
	_enemy_technique(true)
	assert_bool(_window_open()).is_true()
	assert_array(controller.reaction_options()).is_equal([&"ataque_rapido"])


## Story 2.6: reação conhecida mas fora das ativas escolhidas não abre janela.
func test_known_but_inactive_reaction_does_not_open_window() -> void:
	_use([&"cura_rapida", &"ataque_rapido"])
	var only_heal: Array[StringName] = [&"cura_rapida"]
	assert_str(student.set_active_skills(only_heal)).is_empty()
	_force_enemy_miss()
	assert_bool(_enemy_basic_attack()).is_true()
	assert_bool(_window_open()).is_false()
	assert_int(opened.size()).is_equal(0)


## Controle positivo do teste acima: o mesmo cenário, com a reação ativa, abre.
func test_same_reaction_opens_window_once_active() -> void:
	_use([&"cura_rapida", &"ataque_rapido"])
	var both: Array[StringName] = [&"cura_rapida", &"ataque_rapido"]
	assert_str(student.set_active_skills(both)).is_empty()
	_force_enemy_miss()
	assert_bool(_enemy_basic_attack()).is_true()
	assert_bool(_window_open()).is_true()
