extends GdUnitTestSuite
## Story 2.3 (FR16): o aluno entra na luta fora da grade. Não é CombatUnit,
## nunca é alvo, nunca cai; a ação da rodada mora no CombatState e é renovada
## a cada rodada (round_started). Sem cena: só estado, eventos e controlador.

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var student: StudentData
var rounds: Array = []


func _unit(team: int, pos: Vector2i, hp: int = 10) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.vida = Stat.new(hp)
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
	return s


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
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(2, 0): true}
	student = _student()
	state.student = student
	rounds = []
	events.round_started.connect(func(ctx: Dictionary) -> void: rounds.append(ctx.round))


# --- fora da grade ---

func test_student_is_not_a_unit_nor_in_turn_order() -> void:
	controller.begin_first_round()
	controller.start_next_turn()
	assert_int(state.units.size()).is_equal(2)
	assert_int(state.turn_order.size()).is_equal(2)
	for u in state.units:
		assert_object(u.creature).is_not_null()
	assert_bool(state.has_student()).is_true()


## Guardas de regressão: o aluno só existe em state.student, então nenhuma
## leitura de alvo pode devolvê-lo (falham se alguém o puser em `units`).
func test_student_never_appears_as_target() -> void:
	assert_object(state.unit_at(Vector2i(0, 0))).is_same(player)
	assert_object(state.unit_at(Vector2i(1, 0))).is_same(enemy)
	assert_object(state.unit_at(Vector2i(2, 0))).is_null()
	assert_array(state.area_targets(enemy, 20)).is_equal([player])
	assert_object(controller.ai.closest_enemy_of(enemy)).is_same(player)


func test_ai_turn_only_targets_the_creature() -> void:
	controller.begin_first_round()
	controller.start_next_turn()
	controller.submit(CombatController.command(&"pass", state.index_of(player)))
	assert_object(state.current_unit).is_same(enemy)
	controller.ai.begin_turn()
	var cmd := controller.ai.next_command(enemy)
	assert_str(String(cmd.type)).is_equal("basic_attack")
	assert_that(cmd.cell).is_equal(player.grid_pos)


func test_action_key_only_for_the_student_side() -> void:
	controller.begin_first_round()
	assert_array(state.student_action_available.keys()).is_equal([CombatState.TEAM_PLAYER])


func test_defeat_when_creatures_fall_even_with_student_standing() -> void:
	player.creature.vida.current_value = 0
	assert_str(String(state.battle_outcome())).is_equal("defeat")
	assert_int(student.vida.current_value).is_equal(18)


func test_student_resources_untouched_after_a_whole_fight() -> void:
	Dice.begin_combat(42)
	controller.begin_first_round()
	controller.start_next_turn()
	var guard := 0
	while player.is_alive() and enemy.is_alive() and guard < 300:
		var other := enemy if state.current_unit == player else player
		controller.submit(CombatController.command(&"basic_attack", state.index_of(state.current_unit), {"cell": other.grid_pos}))
		guard += 1
	assert_bool(player.is_alive() and enemy.is_alive()).is_false()
	assert_int(student.vida.current_value).is_equal(18)
	assert_int(student.vigor.current_value).is_equal(10)
	assert_int(student.energia.current_value).is_equal(30)


# --- rodada e ação ---

func test_round_started_fires_on_first_and_next_rounds() -> void:
	controller.begin_first_round()
	controller.start_next_turn()
	assert_array(rounds).is_equal([1])
	controller.submit(CombatController.command(&"pass", state.index_of(player)))
	controller.submit(CombatController.command(&"pass", state.index_of(enemy)))
	assert_array(rounds).is_equal([1, 2])
	assert_int(state.round_number).is_equal(2)


func test_first_round_adds_no_log_line() -> void:
	var lines: Array = []
	events.message_logged.connect(func(text: String) -> void: lines.append(text))
	controller.begin_first_round()
	assert_array(lines).is_empty()


func test_action_is_renewed_every_round() -> void:
	controller.begin_first_round()
	assert_bool(state.student_action_ready(CombatState.TEAM_PLAYER)).is_true()
	controller.start_next_turn()
	state.student_action_available[CombatState.TEAM_PLAYER] = false
	controller.submit(CombatController.command(&"pass", state.index_of(player)))
	assert_bool(state.student_action_ready(CombatState.TEAM_PLAYER)).is_false()
	controller.submit(CombatController.command(&"pass", state.index_of(enemy)))
	assert_bool(state.student_action_ready(CombatState.TEAM_PLAYER)).is_true()


func test_action_is_renewed_before_round_started() -> void:
	var seen: Array = []
	events.round_started.connect(func(_ctx: Dictionary) -> void: seen.append(state.student_action_ready(CombatState.TEAM_PLAYER)))
	state.student_action_available[CombatState.TEAM_PLAYER] = false
	controller.begin_first_round()
	assert_array(seen).is_equal([true])


func test_without_student_nothing_breaks() -> void:
	state.student = null
	controller.begin_first_round()
	controller.start_next_turn()
	controller.submit(CombatController.command(&"pass", state.index_of(player)))
	controller.submit(CombatController.command(&"pass", state.index_of(enemy)))
	assert_bool(state.has_student()).is_false()
	assert_dict(state.student_action_available).is_empty()
	assert_bool(state.student_action_ready(CombatState.TEAM_PLAYER)).is_false()
	assert_array(rounds).is_equal([1, 2])
