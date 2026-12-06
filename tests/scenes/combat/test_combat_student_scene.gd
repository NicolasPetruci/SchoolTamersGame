extends GdUnitTestSuite
## Story 2.3 pela cena de combate de verdade (start_combat): o aluno entra no
## solo sem virar unidade, o painel aparece e a gema acende na rodada 1; sem
## aluno ou fora do solo, nada de painel.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const A := CombatAttributes.AttributeType

var _previous_locale := ""
var _previous_player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


func _creature(name: String) -> CreatureData:
	var c := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	c.creature_name = name
	return c


func _combat(student: StudentData, mode: String = "local") -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.forced_seed = 7
	combat.student = student
	add_child(combat)
	var players: Array[CreatureData] = [_creature("aliada")]
	var enemies: Array[CreatureData] = [_creature("inimiga")]
	if mode == "host":
		## Coop: uma criatura por peer.
		players.append(_creature("aliada2"))
		combat.unit_owner_peer_by_index = {0: 1, 1: 2}
	combat.start_combat(players, enemies)
	return combat


func _student() -> StudentData:
	return StudentFactory.create("Lia", 0, &"orc", [], [], &"espadachim", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)


func test_solo_student_gets_panel_and_no_unit() -> void:
	var student := _student()
	var combat := _combat(student)
	assert_object(combat.state.student).is_same(student)
	assert_int(combat.state.units.size()).is_equal(2)
	for u in combat.state.units:
		assert_str(u.creature.creature_name).is_not_equal("Lia")
	assert_object(combat._student_panel).is_not_null()
	assert_bool(combat._student_panel.is_action_lit()).is_true()
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_true()
	assert_bool(combat.state.student_action_available.has(CombatState.TEAM_ENEMY)).is_false()
	assert_that(combat._student_panel.bar_values(&"energia")).is_equal(Vector2i(10, 10))


func test_no_student_no_panel() -> void:
	var combat := _combat(null)
	assert_object(combat._student_panel).is_null()
	assert_bool(combat.state.has_student()).is_false()
	assert_dict(combat.state.student_action_available).is_empty()


func test_host_ignores_student() -> void:
	var combat := _combat(_student(), "host")
	assert_object(combat._student_panel).is_null()
	assert_bool(combat.state.has_student()).is_false()


func test_forced_swap_closes_intervene_but_keeps_gem() -> void:
	var combat := _combat(_student())
	assert_bool(combat._intervene_open()).is_true()
	combat._awaiting_forced_swap = true
	combat._refresh_student_panel()
	assert_bool(combat._student_panel.is_action_lit()).is_true()
	assert_bool(combat._student_panel.intervene_button().disabled).is_true()


# --- Story 2.4: Intervir ---

func _healer() -> StudentData:
	return StudentFactory.create("Bia", 1, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)


## Leva a luta até o turno do inimigo (passando o do jogador, se for o caso).
func _to_enemy_turn(combat: Node) -> void:
	if combat.state.current_unit.team == CombatState.TEAM_PLAYER:
		combat.controller.submit(CombatController.command(&"pass", combat.state.index_of(combat.state.current_unit)))


func _menu_texts(combat: Node) -> Array:
	return combat._student_menu.option_buttons().map(func(b: Button) -> String: return b.text)


## Aliada ferida: a Cura Rápida tem o que curar.
func _hurt_ally(combat: Node) -> void:
	var vida: Stat = combat.state.player_unit().creature.vida
	vida.current_value = vida.max_value - 5


func _with_potions(quantity: int) -> ItemStackData:
	var item := HealingItemData.new()
	item.item_name = "Poção"
	item.effect = EffectData.new()
	item.effect.effect_type = EffectData.EffectType.CURA
	item.effect.magnitude = 5
	var stack := ItemStackData.new()
	stack.item = item
	stack.quantity = quantity
	GameState.player = PlayerData.new()
	GameState.player.inventory.healing_items.assign([stack])
	return stack


func test_intervene_opens_menu_with_skills_attack_and_cancel() -> void:
	GameState.player = null
	var combat := _combat(_healer())
	_hurt_ally(combat)
	assert_bool(combat._student_menu.is_open()).is_false()
	combat._student_panel.request_intervene()
	assert_bool(combat._student_menu.is_open()).is_true()
	var texts := _menu_texts(combat)
	assert_str(texts[0]).is_equal("Cura Rápida (10 Mana)")
	assert_str(texts[1]).is_equal("(vazio)")
	assert_str(texts[4]).is_equal("Atacar (grátis; d20 + Combate contra a CE)")
	assert_str(texts.back()).is_equal("Cancelar")
	assert_int(texts.size()).is_equal(6)
	assert_bool(combat._student_menu.option_buttons()[0].disabled).is_false()


func test_quick_heal_disabled_at_full_life() -> void:
	var combat := _combat(_healer())
	combat._student_panel.request_intervene()
	var first: Button = combat._student_menu.option_buttons()[0]
	assert_bool(first.disabled).is_true()
	assert_str(first.text).is_equal("Cura Rápida (10 Mana) — vida cheia")


func test_quick_heal_disabled_without_mana() -> void:
	var combat := _combat(_healer())
	_hurt_ally(combat)
	combat.state.student.energia.current_value = 0
	combat._student_panel.request_intervene()
	var first: Button = combat._student_menu.option_buttons()[0]
	assert_bool(first.disabled).is_true()
	assert_str(first.text).is_equal("Cura Rápida (10 Mana) — sem Mana")


func test_open_menu_rereads_options_when_state_changes() -> void:
	var combat := _combat(_healer())
	_hurt_ally(combat)
	combat._student_panel.request_intervene()
	assert_bool(combat._student_menu.option_buttons()[0].disabled).is_false()
	combat.state.student.energia.current_value = 0
	combat._refresh_student_panel()
	assert_bool(combat._student_menu.is_open()).is_true()
	assert_str(_menu_texts(combat)[0]).is_equal("Cura Rápida (10 Mana) — sem Mana")


func test_healing_items_are_listed_with_quantity() -> void:
	_with_potions(3)
	var combat := _combat(_student())
	combat._student_panel.request_intervene()
	var texts := _menu_texts(combat)
	assert_str(texts[5]).is_equal("Poção (×3, 1 ação bônus)")
	assert_bool(combat._student_menu.option_buttons()[5].disabled).is_false()


func test_item_disabled_without_bonus_action() -> void:
	_with_potions(1)
	var combat := _combat(_student())
	combat.player_bonus_actions_remaining = 0
	combat._student_panel.request_intervene()
	var item_button: Button = combat._student_menu.option_buttons()[5]
	assert_bool(item_button.disabled).is_true()
	assert_str(item_button.text).is_equal("Poção (×1, 1 ação bônus) — sem ação bônus")


func test_choosing_item_heals_ally_and_spends_bonus() -> void:
	var stack := _with_potions(2)
	var combat := _combat(_student())
	_hurt_ally(combat)
	var bonus: int = combat.player_bonus_actions_remaining
	combat._student_panel.request_intervene()
	combat._student_menu.press(5)
	assert_int(stack.quantity).is_equal(1)
	assert_int(combat.player_bonus_actions_remaining).is_equal(bonus - 1)
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_false()


func test_voluntary_bag_blocks_intervene() -> void:
	var combat := _combat(_student())
	combat._combat_bag_open = true
	assert_bool(combat._intervene_open()).is_false()
	combat._student_panel.request_intervene()
	assert_bool(combat._student_menu.is_open()).is_false()


func test_intervene_cancels_pending_targeting() -> void:
	var combat := _combat(_student())
	combat.pending_mode = "move"
	combat._press_pos = Vector2i(1, 1)
	combat._student_panel.request_intervene()
	assert_str(combat.pending_mode).is_equal("")
	assert_that(combat._press_pos).is_equal(combat.INVALID_CELL)


func test_reaction_skill_shows_disabled_with_reason() -> void:
	var combat := _combat(_student())
	combat._student_panel.request_intervene()
	var first: Button = combat._student_menu.option_buttons()[0]
	assert_bool(first.disabled).is_true()
	assert_str(first.text).is_equal("Ataque Rápido (10 Vigor) — reação: dispara sozinha")


func test_choosing_attack_spends_action_and_dims_gem() -> void:
	var combat := _combat(_student())
	var acted: Array = []
	combat.events.student_acted.connect(func(ctx: Dictionary) -> void: acted.append(ctx.action))
	combat._student_panel.request_intervene()
	## Atacar é a 5ª opção (depois dos 4 slots); um inimigo só: sem lista de alvos.
	combat._student_menu.press(4)
	assert_array(acted).is_equal([&"attack"])
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_false()
	assert_bool(combat._student_panel.is_action_lit()).is_false()
	assert_bool(combat._student_panel.intervene_button().disabled).is_true()
	assert_bool(combat._student_menu.is_open()).is_false()


func test_without_student_ai_is_synchronous() -> void:
	var combat := _combat(null)
	_to_enemy_turn(combat)
	## Sem aluno o turno inimigo resolve no mesmo quadro: volta ao jogador (ou acaba).
	assert_bool(combat.state.current_unit.team == CombatState.TEAM_PLAYER or combat.controller.phase() == CombatController.Phase.FINISHED).is_true()


func test_with_student_ai_waits_and_holds_while_menu_open() -> void:
	var combat := _combat(_student())
	_to_enemy_turn(combat)
	var enemy: CombatUnit = combat.state.current_unit
	assert_int(enemy.team).is_equal(CombatState.TEAM_ENEMY)
	var resolved: Array = []
	combat.events.command_resolved.connect(func(cmd: Dictionary) -> void: resolved.append(cmd.type))
	## O passo da IA está agendado; com o menu aberto ele não sai.
	combat._student_panel.request_intervene()
	combat._on_ai_step_timeout(combat._ai_step_token)
	assert_array(resolved).is_empty()
	assert_bool(combat._ai_waiting_for_menu).is_true()
	## Fechou o menu: novo passo agendado, e ele sai quando o tempo vence.
	combat._student_menu.close()
	assert_bool(combat._ai_waiting_for_menu).is_false()
	combat._on_ai_step_timeout(combat._ai_step_token)
	assert_array(resolved).is_not_empty()


func test_stale_ai_step_is_ignored() -> void:
	var combat := _combat(_student())
	_to_enemy_turn(combat)
	var resolved: Array = []
	combat.events.command_resolved.connect(func(cmd: Dictionary) -> void: resolved.append(cmd.type))
	combat._on_ai_step_timeout(combat._ai_step_token - 1)
	assert_array(resolved).is_empty()


func test_intervene_on_enemy_turn_acts_before_the_ai_step() -> void:
	var combat := _combat(_student())
	_to_enemy_turn(combat)
	assert_int(combat.state.current_unit.team).is_equal(CombatState.TEAM_ENEMY)
	var order: Array = []
	combat.events.command_resolved.connect(func(cmd: Dictionary) -> void: order.append(String(cmd.type)))
	combat._student_panel.request_intervene()
	## Nada do inimigo resolveu antes do aperto (o passo da IA está agendado).
	assert_array(order).is_empty()
	combat._student_menu.press(4)
	assert_array(order).is_equal(["student_action"])
	combat._on_ai_step_timeout(combat._ai_step_token)
	assert_str(order[0]).is_equal("student_action")
	assert_int(order.size()).is_greater(1)


func test_menu_closes_when_forced_swap_opens() -> void:
	var combat := _combat(_student())
	combat._student_panel.request_intervene()
	combat._awaiting_forced_swap = true
	combat._refresh_student_panel()
	assert_bool(combat._student_menu.is_open()).is_false()


# --- Story 2.5: janela de reação ---

## Espadachim (Ataque Rápido) e o inimigo da vez forçado a errar: a cena abre o
## prompt pelo controlador.
func _open_quick_attack_window(combat: Node) -> CombatUnit:
	_to_enemy_turn(combat)
	var enemy: CombatUnit = combat.state.current_unit
	var ally: CombatUnit = combat.state.player_unit()
	ally.dodges_remaining = 1
	ally.creature.dodge_class = 100
	## Aliada encostada no inimigo para o ataque básico valer.
	enemy.grid_pos = ally.grid_pos + Vector2i(1, 0)
	combat.state.valid_cells[enemy.grid_pos] = true
	Dice.set_seed(1)  ## 18 natural, contra CE 100: erro
	combat.controller.submit(CombatController.command(&"basic_attack", combat.state.index_of(enemy), {"cell": ally.grid_pos}))
	return enemy


func test_reaction_window_opens_prompt_dims_hud_not_grid() -> void:
	var combat := _combat(_student())
	_open_quick_attack_window(combat)
	assert_int(combat.controller.phase()).is_equal(CombatController.Phase.REACTION_WINDOW)
	assert_bool(combat._reaction_prompt.is_open()).is_true()
	assert_that(combat.log_label.modulate).is_equal(Color(0.7, 0.7, 0.7))
	assert_that(combat._student_panel.modulate).is_equal(Color(0.7, 0.7, 0.7))
	assert_that(combat.grid_viewport.modulate).is_equal(Color.WHITE)
	assert_bool(combat._intervene_open()).is_false()
	assert_bool(combat._student_panel.intervene_button().disabled).is_true()
	## Opção com nome, custo e motivo traduzidos.
	var texts: PackedStringArray = combat._reaction_prompt.card_texts(0)
	assert_bool(texts.has("Ataque Rápido (10 Vigor)")).is_true()


func test_ai_does_not_act_while_window_is_open() -> void:
	var combat := _combat(_student())
	_open_quick_attack_window(combat)
	var resolved: Array = []
	combat.events.command_resolved.connect(func(cmd: Dictionary) -> void: resolved.append(cmd.type))
	combat._on_ai_step_timeout(combat._ai_step_token)
	assert_array(resolved).is_empty()
	assert_int(combat.controller.phase()).is_equal(CombatController.Phase.REACTION_WINDOW)


func test_accepting_reaction_spends_action_and_undims() -> void:
	var combat := _combat(_student())
	var enemy := _open_quick_attack_window(combat)
	enemy.dodges_remaining = 0
	Dice.set_seed(1)
	combat._reaction_prompt.press(0)
	assert_bool(combat._reaction_prompt.is_open()).is_false()
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_false()
	assert_bool(combat._student_panel.is_action_lit()).is_false()
	assert_that(combat.log_label.modulate).is_equal(Color.WHITE)
	assert_int(combat.controller.phase()).is_not_equal(CombatController.Phase.REACTION_WINDOW)


func test_declining_reaction_keeps_action() -> void:
	var combat := _combat(_student())
	_open_quick_attack_window(combat)
	combat._reaction_prompt.decline()
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_true()
	assert_that(combat._student_panel.modulate).is_equal(Color.WHITE)


func test_no_reaction_prompt_without_student() -> void:
	var combat := _combat(null)
	assert_object(combat._reaction_prompt).is_null()
	var opened: Array = []
	combat.controller.reaction_window_opened.connect(func(ctx: Dictionary) -> void: opened.append(ctx))
	## Sem aluno a IA joga na hora: a aliada fica impossível de acertar, o
	## inimigo encostado nela, e o turno passa. A IA erra, e nenhuma janela abre.
	var misses: Array = []
	combat.events.attack_missed.connect(func(ctx: Dictionary) -> void: misses.append(ctx))
	var ally: CombatUnit = combat.state.player_unit()
	var enemy: CombatUnit = combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY)[0]
	ally.dodges_remaining = 1
	ally.creature.dodge_class = 100
	enemy.grid_pos = ally.grid_pos + Vector2i(1, 0)
	combat.state.valid_cells[enemy.grid_pos] = true
	for i in 2:
		if combat.state.current_unit.team == CombatState.TEAM_PLAYER:
			ally.dodges_remaining = 1
			combat.controller.submit(CombatController.command(&"pass", combat.state.index_of(combat.state.current_unit)))
	assert_array(misses).is_not_empty()
	assert_array(opened).is_empty()
	assert_int(combat.controller.phase()).is_not_equal(CombatController.Phase.REACTION_WINDOW)


## Revisão da 2.5: clarear devolve o modulate que o nó tinha (não força branco).
func test_undim_restores_the_previous_modulate() -> void:
	var combat := _combat(_student())
	combat.log_label.modulate = Color(1, 1, 1, 0.5)
	_open_quick_attack_window(combat)
	combat._reaction_prompt.decline()
	assert_that(combat.log_label.modulate).is_equal(Color(1, 1, 1, 0.5))


# --- Story 2.6: repertório ---

func test_combat_locks_repertoire_and_unlocks_on_exit() -> void:
	var student := _student()
	var combat := _combat(student)
	assert_bool(student.active_skills_locked).is_true()
	var ids: Array[StringName] = [&"ataque_rapido"]
	assert_str(student.set_active_skills(ids)).is_equal(StudentData.REASON_IN_COMBAT)
	remove_child(combat)
	assert_bool(student.active_skills_locked).is_false()
	assert_str(student.set_active_skills(ids)).is_empty()


func test_ending_fight_does_not_unlock_the_next_one() -> void:
	var student := _student()
	var first := _combat(student)
	var second := _combat(student)
	remove_child(first)
	assert_bool(student.active_skills_locked).is_true()
	remove_child(second)
	assert_bool(student.active_skills_locked).is_false()


func test_coop_does_not_lock_repertoire() -> void:
	var student := _student()
	_combat(student, "host")
	assert_bool(student.active_skills_locked).is_false()


func test_intervene_menu_shows_only_chosen_actives() -> void:
	GameState.player = null
	var student := _healer()
	student.learn_skill(&"ataque_rapido")
	var only_attack: Array[StringName] = [&"ataque_rapido"]
	assert_str(student.set_active_skills(only_attack)).is_empty()
	var combat := _combat(student)
	combat._student_panel.request_intervene()
	var texts := _menu_texts(combat)
	assert_str(texts[0]).starts_with("Ataque Rápido")
	assert_str(texts[1]).is_equal("(vazio)")
	for text: String in texts:
		assert_bool(text.begins_with("Cura Rápida")).is_false()
