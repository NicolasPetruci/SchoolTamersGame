extends GdUnitTestSuite
## Story 2.4 (FR17, FR19): a ação do aluno pelo Intervir. O comando
## `student_action` entra pelo submit(), roda no próximo ponto de interrupção
## (na hora, ou logo depois do comando que está resolvendo), gasta a ação da
## rodada e não troca o turno de ninguém. Sem cena: estado, eventos e
## controlador montados à mão.
##
## Seeds (primeiro d20 depois de Dice.set_seed): 1 -> 18, 2 -> 11, 24 -> 1,
## 57 -> 20.

const SEED_D20_18 := 1
const SEED_D20_1 := 24
const SEED_D20_20 := 57
const SIDE := CombatState.TEAM_PLAYER

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var student: StudentData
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


func _student() -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.vida = Stat.new(18)
	s.vigor = Stat.new(10)
	s.energia = Stat.new(30)
	s.energy_resource_key = "RESOURCE.MANA"
	s.attributes.add_value(CombatAttributes.AttributeType.COMBATE, 3)
	s.known_skills.assign([&"cura_rapida", &"ataque_rapido"])
	return s


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	Dice.set_seed(SEED_D20_18)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0))
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(3, 0))
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.turn_index = -1
	state.round_number = 1
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(3, 0): true}
	student = _student()
	state.student = student
	acted = []
	rolls = []
	logs = []
	events.student_acted.connect(func(ctx: Dictionary) -> void: acted.append(ctx))
	events.message_logged.connect(func(text: String) -> void: logs.append(text))
	events.roll_made.connect(func(roll: Dictionary) -> void: rolls.append(roll))
	controller.begin_first_round()
	controller.start_next_turn()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	ContentDB._skills.erase(TEST_ATTACK_SKILL)


## Skill ativa de ataque só do teste (os dados de M1 ainda não têm uma).
const TEST_ATTACK_SKILL := &"teste_golpe"


func _register_attack_skill() -> StudentSkillData:
	var skill := StudentSkillData.new()
	skill.id = TEST_ATTACK_SKILL
	skill.name_key = "Golpe"
	skill.kind = StudentSkillData.Kind.ATIVA
	skill.cost_resource = StudentSkillData.CostResource.VIGOR
	skill.cost_amount = 10
	skill.effect = StudentSkillData.Effect.ATAQUE
	skill.attack_attribute = CombatAttributes.AttributeType.COMBATE
	skill.damage_die = 6
	ContentDB._skills[TEST_ATTACK_SKILL] = skill
	student.known_skills.assign([TEST_ATTACK_SKILL, &"cura_rapida"])
	return skill


func _logged(fragment: String) -> bool:
	return logs.any(func(text: String) -> bool: return text.contains(fragment))


func _attack_cmd(target: CombatUnit) -> Dictionary:
	return CombatController.student_command(SIDE, CombatController.STUDENT_ATTACK, {"target": state.index_of(target)})


func _pass_current() -> void:
	controller.submit(CombatController.command(&"pass", state.index_of(state.current_unit)))


func _heal_stack(amount: int, qty: int = 2) -> ItemStackData:
	var item := HealingItemData.new()
	item.item_name = "Poção"
	item.effect = EffectData.new()
	item.effect.effect_type = EffectData.EffectType.CURA
	item.effect.uses_dice = false
	item.effect.magnitude = amount
	var stack := ItemStackData.new()
	stack.item = item
	stack.quantity = qty
	return stack


func _action_ready() -> bool:
	return state.student_action_ready(SIDE)


# --- aceito / recusado ---

func test_accepted_on_player_turn_spends_action_and_keeps_turn() -> void:
	assert_object(state.current_unit).is_same(player)
	assert_bool(controller.submit(_attack_cmd(enemy))).is_true()
	assert_bool(_action_ready()).is_false()
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)
	assert_int(acted.size()).is_equal(1)
	assert_str(String(acted[0].action)).is_equal("attack")


func test_accepted_on_enemy_turn() -> void:
	_pass_current()
	assert_object(state.current_unit).is_same(enemy)
	assert_bool(controller.submit(_attack_cmd(enemy))).is_true()
	assert_bool(_action_ready()).is_false()
	assert_object(state.current_unit).is_same(enemy)
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)


func test_continues_the_turn_after_acting() -> void:
	var ready_calls: Array = []
	controller.turn_ready.connect(func(unit: CombatUnit, first: bool) -> void: ready_calls.append([unit, first]))
	controller.submit(_attack_cmd(enemy))
	assert_array(ready_calls).is_equal([[player, false]])


func test_rejected_without_student() -> void:
	state.student = null
	assert_bool(controller.submit(_attack_cmd(enemy))).is_false()
	assert_array(acted).is_empty()


func test_rejected_when_already_spent() -> void:
	controller.submit(_attack_cmd(enemy))
	var hp := enemy.creature.vida.current_value
	assert_bool(controller.submit(_attack_cmd(enemy))).is_false()
	assert_int(acted.size()).is_equal(1)
	assert_int(enemy.creature.vida.current_value).is_equal(hp)


func test_rejected_when_fight_is_over_and_action_kept() -> void:
	controller.turn_gate = func() -> StringName: return CombatController.GATE_FINISHED
	_pass_current()
	assert_int(controller.phase()).is_equal(CombatController.Phase.FINISHED)
	assert_bool(controller.submit(_attack_cmd(enemy))).is_false()
	assert_bool(_action_ready()).is_true()


func test_rejected_during_forced_swap_and_action_kept() -> void:
	controller.turn_gate = func() -> StringName: return CombatController.GATE_PAUSE
	_pass_current()
	assert_int(controller.phase()).is_equal(CombatController.Phase.TURN_END)
	assert_bool(controller.submit(_attack_cmd(enemy))).is_false()
	assert_bool(_action_ready()).is_true()


## Story 8.5: o Intervir também vale em rede (os dois lados em test_pvp_student).
func test_accepted_in_network_too() -> void:
	state.network_mode = "host"
	assert_bool(controller.submit(_attack_cmd(enemy))).is_true()
	assert_bool(_action_ready()).is_false()


## Ponto de interrupção: enviado de dentro de uma resolução, o comando do aluno
## roda logo depois dela e antes do próximo comando que entrou na fila (como a
## IA, que pede o próximo passo no turn_ready, ainda dentro da drenagem).
## O próximo comando (mark) entra na fila ANTES do aluno: só o push_front
## faz o aluno rodar primeiro.
func test_sent_during_resolution_runs_after_it_and_before_next_queued() -> void:
	var order: Array = []
	var queued := [false]
	controller.register_handler(&"test_mark", func(_cmd: Dictionary) -> void: order.append("mark"))
	controller.register_handler(&"test_probe", func(_cmd: Dictionary) -> void: order.append("probe_end"))
	controller.turn_ready.connect(func(_unit: CombatUnit, _first: bool) -> void:
		if queued[0]:
			return
		queued[0] = true
		assert_bool(controller.submit(CombatController.command(&"test_mark", state.index_of(player)))).is_true()
		assert_bool(controller.submit(_attack_cmd(enemy))).is_true())
	events.student_acted.connect(func(_ctx: Dictionary) -> void: order.append("student"))
	controller.submit(CombatController.command(&"test_probe", state.index_of(player)))
	assert_array(order).is_equal(["probe_end", "student", "mark"])


func test_only_one_student_command_in_queue() -> void:
	var results: Array = []
	controller.register_handler(&"test_probe", func(_cmd: Dictionary) -> void:
		results.append(controller.submit(_attack_cmd(enemy)))
		results.append(controller.submit(_attack_cmd(enemy))))
	controller.submit(CombatController.command(&"test_probe", state.index_of(player)))
	assert_array(results).is_equal([true, false])
	assert_int(acted.size()).is_equal(1)


func test_stale_queued_command_is_dropped_without_spending() -> void:
	controller.register_handler(&"test_probe", func(_cmd: Dictionary) -> void:
		controller.submit(_attack_cmd(enemy))
		## O lado gastou a ação por outro caminho antes da vez do comando.
		state.student_action_available[SIDE] = false)
	controller.submit(CombatController.command(&"test_probe", state.index_of(player)))
	assert_array(acted).is_empty()
	assert_bool(_logged("A ação do aluno não aconteceu")).is_true()


func test_not_acted_logs_and_does_not_emit_turn_ready() -> void:
	var ready_calls: Array = []
	controller.turn_ready.connect(func(unit: CombatUnit, first: bool) -> void: ready_calls.append([unit, first]))
	controller.submit(_attack_cmd(player))
	assert_array(ready_calls).is_empty()
	assert_bool(_logged("A ação do aluno não aconteceu")).is_true()
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)


## Uma ação do aluno não pede outra no meio dela (ex.: alguém reagindo a uma
## rolagem do aluno).
func test_student_command_rejected_while_one_resolves() -> void:
	var nested: Array = []
	events.roll_made.connect(func(_roll: Dictionary) -> void:
		if nested.is_empty():
			nested.append(controller.submit(_attack_cmd(enemy))))
	controller.submit(_attack_cmd(enemy))
	assert_array(nested).is_equal([false])
	assert_int(acted.size()).is_equal(1)


# --- ação gasta em cada desfecho ---

func test_action_spent_on_miss() -> void:
	enemy.creature.dodge_class = 100
	enemy.dodges_remaining = 2
	Dice.set_seed(SEED_D20_18)
	controller.submit(_attack_cmd(enemy))
	assert_bool(_action_ready()).is_false()
	assert_int(enemy.creature.vida.current_value).is_equal(20)


func test_action_spent_on_fumble_without_counter() -> void:
	Dice.set_seed(SEED_D20_1)
	controller.submit(_attack_cmd(enemy))
	assert_bool(_action_ready()).is_false()
	assert_int(enemy.creature.vida.current_value).is_equal(20)
	assert_int(player.creature.vida.current_value).is_equal(20)
	assert_str(String(rolls.back().outcome)).is_equal("fumble")


func test_action_spent_on_critical() -> void:
	Dice.set_seed(SEED_D20_20)
	controller.submit(_attack_cmd(enemy))
	assert_bool(_action_ready()).is_false()
	## Combate 3, crítico ×2.
	assert_int(enemy.creature.vida.current_value).is_equal(14)


func test_action_renewed_next_round() -> void:
	controller.submit(_attack_cmd(enemy))
	assert_bool(_action_ready()).is_false()
	_pass_current()
	_pass_current()
	assert_bool(_action_ready()).is_true()


# --- acerto do aluno (FR19) ---

func test_hit_is_d20_plus_attribute_against_dodge_class() -> void:
	enemy.creature.dodge_class = 13
	enemy.dodges_remaining = 2
	controller.resolve_student_attack(10, enemy, CombatAttributes.AttributeType.COMBATE, 0, null)
	## 10 + Combate 3 = 13 >= CE 13: acerta; dano do ataque básico = Combate.
	assert_int(enemy.creature.vida.current_value).is_equal(17)
	assert_int(enemy.dodges_remaining).is_equal(1)
	var roll: Dictionary = rolls.back()
	assert_str(String(roll.outcome)).is_equal("hit")
	assert_int(roll.total).is_equal(13)
	assert_str(roll.actor_name).is_equal("Lia")
	assert_object(roll.actor).is_null()


func test_miss_below_dodge_class_uses_a_dodge() -> void:
	enemy.creature.dodge_class = 14
	enemy.dodges_remaining = 2
	controller.resolve_student_attack(10, enemy, CombatAttributes.AttributeType.COMBATE, 0, null)
	assert_int(enemy.creature.vida.current_value).is_equal(20)
	assert_int(enemy.dodges_remaining).is_equal(1)
	assert_str(String(rolls.back().outcome)).is_equal("miss")


func test_no_dodges_left_hits() -> void:
	enemy.creature.dodge_class = 100
	enemy.dodges_remaining = 0
	controller.resolve_student_attack(2, enemy, CombatAttributes.AttributeType.COMBATE, 0, null)
	assert_int(enemy.creature.vida.current_value).is_equal(17)
	assert_str(String(rolls.back().outcome)).is_equal("no_dodges")


func test_critical_does_not_spend_cost() -> void:
	var skill: StudentSkillData = ContentDB.student_skill(&"ataque_rapido")
	controller.resolve_student_attack(20, enemy, CombatAttributes.AttributeType.COMBATE, 0, skill)
	assert_int(student.vigor.current_value).is_equal(10)
	assert_int(enemy.creature.vida.current_value).is_equal(14)


func test_fumble_spends_cost() -> void:
	var skill: StudentSkillData = ContentDB.student_skill(&"ataque_rapido")
	controller.resolve_student_attack(1, enemy, CombatAttributes.AttributeType.COMBATE, 0, skill)
	assert_int(student.vigor.current_value).is_equal(0)
	assert_int(enemy.creature.vida.current_value).is_equal(20)


func test_normal_hit_spends_cost_and_rolls_damage_die() -> void:
	var skill: StudentSkillData = ContentDB.student_skill(&"ataque_rapido")
	enemy.dodges_remaining = 0
	Dice.set_seed(SEED_D20_18)
	controller.resolve_student_attack(10, enemy, CombatAttributes.AttributeType.COMBATE, 6, skill)
	assert_int(student.vigor.current_value).is_equal(0)
	## 1d6 + Combate 3: entre 4 e 9.
	assert_int(enemy.creature.vida.current_value).is_between(11, 16)


func test_attack_without_resource_is_refused() -> void:
	var skill: StudentSkillData = ContentDB.student_skill(&"ataque_rapido")
	student.vigor.current_value = 5
	assert_bool(controller.resolve_student_attack(10, enemy, CombatAttributes.AttributeType.COMBATE, 0, skill)).is_false()
	assert_int(enemy.creature.vida.current_value).is_equal(20)
	assert_array(rolls).is_empty()


# --- skills ---

func test_quick_heal_heals_ten_percent_and_costs_mana() -> void:
	player.creature.vida = Stat.new(30, 10)
	var cmd := CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"})
	controller.submit(cmd)
	assert_int(player.creature.vida.current_value).is_equal(13)
	assert_int(student.energia.current_value).is_equal(20)
	assert_bool(_action_ready()).is_false()


func test_quick_heal_heals_at_least_one() -> void:
	player.creature.vida = Stat.new(4, 1)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"}))
	assert_int(player.creature.vida.current_value).is_equal(2)


func test_quick_heal_refused_without_mana_keeps_action() -> void:
	player.creature.vida = Stat.new(30, 10)
	student.energia.current_value = 9
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"}))
	assert_int(player.creature.vida.current_value).is_equal(10)
	assert_int(student.energia.current_value).is_equal(9)
	assert_bool(_action_ready()).is_true()


func test_quick_heal_refused_at_full_life_without_spending() -> void:
	player.creature.vida = Stat.new(30)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"}))
	assert_int(student.energia.current_value).is_equal(30)
	assert_bool(_action_ready()).is_true()
	assert_bool(_logged("vida cheia")).is_true()


func test_attack_skill_without_resource_does_not_roll() -> void:
	_register_attack_skill()
	student.vigor.current_value = 5
	Dice.set_seed(SEED_D20_18)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": TEST_ATTACK_SKILL, "target": state.index_of(enemy)}))
	assert_array(rolls).is_empty()
	assert_bool(_action_ready()).is_true()
	assert_bool(_logged("não tem Vigor")).is_true()
	## Nenhum d20 foi gasto: a próxima rolagem é a primeira da semente.
	assert_int(Dice.roll(20)).is_equal(18)


func test_attack_skill_hits_and_spends_cost() -> void:
	_register_attack_skill()
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": TEST_ATTACK_SKILL, "target": state.index_of(enemy)}))
	assert_int(student.vigor.current_value).is_equal(0)
	assert_bool(_action_ready()).is_false()
	assert_int(rolls.size()).is_equal(1)


func test_no_resource_message_falls_back_to_energy() -> void:
	student.energy_resource_key = ""
	student.energia.current_value = 0
	player.creature.vida = Stat.new(30, 10)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"}))
	assert_bool(_logged("não tem Energia")).is_true()


func test_reaction_skill_is_refused_by_intervene() -> void:
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"ataque_rapido", "target": state.index_of(enemy)}))
	assert_bool(_action_ready()).is_true()
	assert_int(enemy.creature.vida.current_value).is_equal(20)


func test_skill_outside_active_slots_is_refused() -> void:
	student.known_skills.assign([&"ataque_rapido"])
	player.creature.vida = Stat.new(30, 10)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_SKILL, {"skill_id": &"cura_rapida"}))
	assert_int(player.creature.vida.current_value).is_equal(10)
	assert_bool(_action_ready()).is_true()


func test_active_skills_are_the_first_four_known() -> void:
	student.known_skills.assign([&"a", &"b", &"c", &"d", &"e"])
	assert_array(student.active_skill_ids()).is_equal([&"a", &"b", &"c", &"d"])


# --- item ---

func test_item_on_enemy_turn_heals_field_creature_and_spends_bonus() -> void:
	_pass_current()
	assert_object(state.current_unit).is_same(enemy)
	player.creature.vida.current_value = 5
	var consumed: Array = []
	events.item_consumed.connect(func(stack: ItemStackData) -> void: consumed.append(stack))
	var stack := _heal_stack(6)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ITEM, {"item": stack}))
	assert_int(player.creature.vida.current_value).is_equal(11)
	assert_int(enemy.creature.vida.current_value).is_equal(20)
	assert_int(stack.quantity).is_equal(1)
	assert_int(state.player_bonus_actions_remaining).is_equal(BalanceConfig.current().bonus_actions_per_combat - 1)
	assert_array(consumed).is_equal([stack])
	assert_bool(_action_ready()).is_false()
	assert_bool(_logged("Lia usa Poção em time0_0 (ação do aluno e 1 ação bônus)")).is_true()


func test_item_without_bonus_action_is_refused() -> void:
	state.player_bonus_actions_remaining = 0
	player.creature.vida.current_value = 5
	var stack := _heal_stack(6)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ITEM, {"item": stack}))
	assert_int(player.creature.vida.current_value).is_equal(5)
	assert_int(stack.quantity).is_equal(2)
	assert_bool(_action_ready()).is_true()


# --- fim de turno / de luta ---

func test_knocking_out_last_enemy_ends_the_fight() -> void:
	controller.turn_gate = func() -> StringName:
		return CombatController.GATE_FINISHED if state.battle_outcome() != &"ongoing" else CombatController.GATE_CONTINUE
	enemy.creature.vida.current_value = 1
	enemy.dodges_remaining = 0
	controller.submit(_attack_cmd(enemy))
	assert_str(String(state.battle_outcome())).is_equal("victory")
	assert_int(controller.phase()).is_equal(CombatController.Phase.FINISHED)


func test_knocking_out_current_enemy_passes_the_turn() -> void:
	var second := _unit(CombatState.TEAM_ENEMY, Vector2i(5, 0))
	state.units.append(second)
	state.turn_order.append(second)
	_pass_current()
	assert_object(state.current_unit).is_same(enemy)
	enemy.creature.vida.current_value = 1
	enemy.dodges_remaining = 0
	controller.submit(_attack_cmd(enemy))
	assert_bool(enemy.is_alive()).is_false()
	assert_object(state.current_unit).is_same(second)
	assert_int(controller.phase()).is_equal(CombatController.Phase.AWAITING_COMMAND)


func test_target_must_be_a_living_enemy() -> void:
	controller.submit(_attack_cmd(player))
	assert_bool(_action_ready()).is_true()
	assert_int(player.creature.vida.current_value).is_equal(20)


# --- item de Vigor e Energia (Story 4.9) ---

func _restore_stack(target: HealingItemData.Target) -> ItemStackData:
	var stack := _heal_stack(6)
	(stack.item as HealingItemData).target = target
	return stack


func test_student_vigor_and_energy_items_restore_the_field_creature() -> void:
	player.creature.vigor = Stat.new(20, 1)
	var stack := _restore_stack(HealingItemData.Target.VIGOR)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ITEM, {"item": stack}))
	assert_int(player.creature.vigor.current_value).is_equal(7)
	assert_int(stack.quantity).is_equal(1)
	assert_bool(_logged("recupera 6 de vigor.")).is_true()


func test_student_energy_item() -> void:
	player.creature.energia.ki = Stat.new(20, 1)
	var stack := _restore_stack(HealingItemData.Target.ENERGIA)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ITEM, {"item": stack}))
	assert_int(player.creature.energia.ki.current_value).is_equal(7)
	assert_bool(_logged("recupera 6 de energia.")).is_true()


func test_student_useless_item_spends_neither_item_nor_action() -> void:
	player.creature.vigor = Stat.new(10)
	var stack := _restore_stack(HealingItemData.Target.VIGOR)
	controller.submit(CombatController.student_command(SIDE, CombatController.STUDENT_ITEM, {"item": stack}))
	assert_int(stack.quantity).is_equal(2)
	assert_int(state.player_bonus_actions_remaining).is_equal(BalanceConfig.current().bonus_actions_per_combat)
	assert_bool(_action_ready()).is_true()
