extends GdUnitTestSuite
## Fim de luta (Story 1.10): resultado (FR12), troca obrigatória (FR13),
## Fugir (FR7) e Portal do Fim definitivo (FR14). Sem cena.

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var reserve: CreatureData
var lines: Array = []


func _creature(name: String, hp: int = 30) -> CreatureData:
	var c := CreatureData.new()
	c.creature_name = name
	c.vida = Stat.new(hp)
	c.vigor = Stat.new(10)
	return c


func _unit(team: int, pos: Vector2i, name: String) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = _creature(name)
	u.team = team
	u.grid_pos = pos
	return u


func before_test() -> void:
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0), "Lia")
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0), "Lobo")
	reserve = _creature("Rui")
	state.player_bench.assign([reserve])
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.turn_index = -1
	state.round_number = 1
	for x in 4:
		for y in 4:
			state.valid_cells[Vector2i(x, y)] = true
	lines = []
	events.message_logged.connect(func(t: String) -> void: lines.append(t))
	controller.start_next_turn()


func _threshold() -> int:
	return BalanceConfig.current().flee_threshold


func _cmd(type: StringName, extra: Dictionary = {}) -> Dictionary:
	return CombatController.command(type, state.index_of(state.current_unit), extra)


## Deixa o Dice num seed cujo primeiro d20 atende o predicado.
func _seed_for_natural(predicate: Callable) -> void:
	for s in range(1, 2000):
		Dice.set_seed(s)
		if predicate.call(Dice.roll(20)):
			Dice.set_seed(s)
			return
	assert_bool(false).override_failure_message("nenhum seed atende").is_true()


func _knock_out(u: CombatUnit) -> void:
	u.creature.vida.current_value = 0


func _give_portal(u: CombatUnit) -> void:
	var portal := PassiveTraitData.new()
	portal.kind = PassiveTraitData.Kind.PORTAL_DO_FIM
	portal.escape_dc = 10
	u.creature.passive_trait = portal


# --- Resultado (FR12) ---

func test_outcome_ongoing() -> void:
	assert_str(state.battle_outcome()).is_equal("ongoing")


func test_outcome_victory_when_enemies_fall() -> void:
	_knock_out(enemy)
	assert_str(state.battle_outcome()).is_equal("victory")


func test_outcome_victory_when_enemies_flee() -> void:
	enemy.has_fled = true
	assert_str(state.battle_outcome()).is_equal("victory")


func test_outcome_defeat_when_whole_team_falls() -> void:
	_knock_out(player)
	reserve.vida.current_value = 0
	assert_str(state.battle_outcome()).is_equal("defeat")


func test_outcome_ongoing_while_a_substitute_waits() -> void:
	_knock_out(player)
	assert_str(state.battle_outcome()).is_equal("ongoing")
	state.network_mode = "host"  # sem troca obrigatória fora do solo
	assert_str(state.battle_outcome()).is_equal("defeat")


func test_outcome_fled_when_player_left() -> void:
	player.has_fled = true  # Fugir: a unidade sai e o jogador fugiu
	state.player_fled = true
	assert_str(state.battle_outcome()).is_equal("fled")


func test_both_sides_down_is_victory() -> void:
	_knock_out(player)
	_knock_out(enemy)
	assert_str(state.battle_outcome()).is_equal("victory")


# --- Troca obrigatória (FR13) ---

func test_forced_swap_needed_with_living_reserve() -> void:
	_knock_out(player)
	assert_bool(controller.needs_forced_swap()).is_true()


func test_no_forced_swap_without_reserve() -> void:
	_knock_out(player)
	reserve.vida.current_value = 0
	assert_bool(controller.needs_forced_swap()).is_false()
	state.player_bench.clear()
	assert_bool(controller.needs_forced_swap()).is_false()


func test_no_forced_swap_when_player_fled() -> void:
	player.has_fled = true
	state.player_fled = true
	assert_bool(controller.needs_forced_swap()).is_false()


func test_no_forced_swap_when_enemies_are_out() -> void:
	_knock_out(player)
	_knock_out(enemy)
	assert_bool(controller.needs_forced_swap()).is_false()


## Story 8.5: em rede a troca obrigatória também vale.
func test_forced_swap_online_too() -> void:
	_knock_out(player)
	state.network_mode = "host"
	assert_bool(controller.needs_forced_swap()).is_true()


func test_forced_swap_is_free_same_cell_same_initiative() -> void:
	_knock_out(player)
	var bonus := state.player_bonus_actions_remaining
	var order := state.turn_order.duplicate()
	assert_object(controller.replace_player_creature(reserve)).is_same(player)
	assert_object(player.creature).is_same(reserve)
	assert_object(player.grid_pos).is_equal(Vector2i(0, 0))
	assert_int(state.player_bonus_actions_remaining).is_equal(bonus)
	assert_array(state.turn_order).is_equal(order)
	assert_str(state.battle_outcome()).is_equal("ongoing")


# --- Fugir (FR7) ---

func test_flee_succeeds_above_threshold() -> void:
	var limit := _threshold()
	_seed_for_natural(func(n: int) -> bool: return n > limit and n < 20)
	controller.submit(_cmd(&"flee"))
	assert_bool(player.has_fled).is_true()
	assert_bool(state.player_fled).is_true()
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("fugiu do combate!"))).is_true()
	assert_str(state.battle_outcome()).is_equal("fled")
	assert_bool(controller.needs_forced_swap()).is_false()


func test_natural_20_always_flees() -> void:
	_seed_for_natural(func(n: int) -> bool: return n == 20)
	controller.submit(_cmd(&"flee"))
	assert_bool(player.has_fled).is_true()
	assert_bool(state.player_fled).is_true()
	assert_str(state.battle_outcome()).is_equal("fled")
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("tira 20 e foge"))).is_true()


func test_flee_fails_at_or_below_threshold() -> void:
	var limit := _threshold()
	_seed_for_natural(func(n: int) -> bool: return n > 1 and n <= limit)
	controller.submit(_cmd(&"flee"))
	assert_bool(player.has_fled).is_false()
	assert_bool(state.player_fled).is_false()
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("tentou fugir mas falhou"))).is_true()
	assert_object(state.current_unit).is_same(enemy)


func test_natural_1_gives_enemy_a_guaranteed_attack() -> void:
	var hits: Array = []
	events.hit_landed.connect(func(h: Dictionary) -> void: hits.append(h))
	_seed_for_natural(func(n: int) -> bool: return n == 1)
	controller.submit(_cmd(&"flee"))
	assert_bool(player.has_fled).is_false()
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("tira 1 tentando fugir"))).is_true()
	assert_int(hits.size()).is_equal(1)
	assert_object(hits[0].attacker).is_same(enemy)
	assert_int(player.creature.vida.current_value).is_less(30)


func test_flee_emits_its_roll() -> void:
	var rolls: Array = []
	events.roll_made.connect(func(r: Dictionary) -> void: rolls.append(r))
	_seed_for_natural(func(n: int) -> bool: return n == 20)
	controller.submit(_cmd(&"flee"))
	assert_str(rolls[0].kind).is_equal("flee")
	assert_int(rolls[0].natural).is_equal(20)
	assert_str(rolls[0].outcome).is_equal("critical")
	assert_int(rolls[0].against.value).is_equal(_threshold())


func test_pass_ends_the_turn() -> void:
	assert_bool(controller.submit(_cmd(&"pass"))).is_true()
	assert_object(state.current_unit).is_same(enemy)


# --- Portal do Fim (FR14) ---

func _escape_through_portal() -> CreatureData:
	_give_portal(player)
	player.creature.vida = Stat.new(30, 5)
	_seed_for_natural(func(n: int) -> bool: return n > 10)
	var escaped := player.creature
	assert_int(controller.deal_damage(player, 50)).is_equal(0)
	assert_bool(player.has_fled).is_true()
	return escaped


func test_portal_escape_marks_the_creature_out() -> void:
	var escaped := _escape_through_portal()
	assert_bool(state.creatures_out.has(escaped)).is_true()
	assert_bool(controller.needs_forced_swap()).is_true()


func test_portal_creature_never_comes_back() -> void:
	var escaped := _escape_through_portal()
	controller.replace_player_creature(reserve)
	assert_bool(state.player_bench.has(escaped)).is_true()
	assert_bool(escaped.is_alive()).is_true()
	assert_object(controller.replace_player_creature(escaped)).is_null()  # troca obrigatória
	var bonus := state.player_bonus_actions_remaining
	controller.submit(_cmd(&"swap", {"bench_index": state.player_bench.find(escaped)}))  # troca voluntária
	assert_object(player.creature).is_same(reserve)
	assert_int(state.player_bonus_actions_remaining).is_equal(bonus)
	assert_bool(lines.any(func(l: String) -> bool: return l.contains("nao volta a esta luta"))).is_true()
	_knock_out(player)
	assert_bool(controller.needs_forced_swap()).is_false()  # só sobrou a que saiu
	# a que saiu está viva fora da luta: fuga, não derrota (decisão da revisão)
	assert_str(state.battle_outcome()).is_equal("fled")


func test_portal_with_only_fallen_reserve_ends_as_flight() -> void:
	reserve.vida.current_value = 0
	_escape_through_portal()
	assert_bool(controller.needs_forced_swap()).is_false()
	assert_str(state.battle_outcome()).is_equal("fled")


func test_substitute_escapes_after_first_fell_is_flight() -> void:
	_knock_out(player)
	controller.replace_player_creature(reserve)
	_escape_through_portal()
	assert_bool(controller.needs_forced_swap()).is_false()  # a primeira caiu
	assert_str(state.battle_outcome()).is_equal("fled")


func test_portal_without_reserve_ends_as_flight() -> void:
	state.player_bench.clear()
	_escape_through_portal()
	assert_bool(controller.needs_forced_swap()).is_false()
	assert_str(state.battle_outcome()).is_equal("fled")


func test_enemy_portal_escape_is_victory_and_not_out() -> void:
	_give_portal(enemy)
	enemy.creature.vida = Stat.new(30, 5)
	_seed_for_natural(func(n: int) -> bool: return n > 10)
	assert_int(controller.deal_damage(enemy, 50)).is_equal(0)
	assert_bool(enemy.has_fled).is_true()
	assert_bool(state.creatures_out.is_empty()).is_true()
	assert_str(state.battle_outcome()).is_equal("victory")
