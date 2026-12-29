extends GdUnitTestSuite
## Story 9.13: os relógios do controlador. O tempo entra por tick_reaction() e
## tick_turn(), sem relógio de parede: a janela do solo, o turno em rede e a
## troca obrigatória. Sem limite ligado, nada corre.
##
## Seed 1: d20 18 (erro contra CE 100 com esquiva).

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var student: StudentData
var resolved: Array = []
var timeouts: Array = []
var logs: Array = []
var _previous_locale := ""


func _unit(team: int, pos: Vector2i, nick: String) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = _creature(nick)
	u.team = team
	u.grid_pos = pos
	return u


func _creature(nick: String) -> CreatureData:
	var creature := CreatureData.new()
	creature.creature_name = nick
	creature.vida = Stat.new(20)
	creature.dodge_class = 10
	return creature


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0), "Aliada")
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0), "Rival")
	state.units.assign([player, enemy])
	state.turn_order.assign([enemy, player])
	state.turn_index = -1
	state.round_number = 1
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(2, 0): true}
	resolved = []
	timeouts = []
	logs = []
	events.command_resolved.connect(func(cmd: Dictionary) -> void: resolved.append(cmd))
	events.message_logged.connect(func(text: String) -> void: logs.append(text))
	controller.reaction_timed_out.connect(func(side: int) -> void: timeouts.append(["reaction", side]))
	controller.turn_timed_out.connect(func(unit: CombatUnit) -> void: timeouts.append(["turn", unit.team]))
	controller.forced_swap_timed_out.connect(func(side: int) -> void: timeouts.append(["swap", side]))


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _begin(mode: String = "local", with_student: bool = false) -> void:
	state.network_mode = mode
	if with_student:
		student = StudentData.new()
		student.student_name = "Lia"
		student.vida = Stat.new(18)
		student.vigor = Stat.new(10)
		student.energia = Stat.new(30)
		student.energy_resource_key = "RESOURCE.MANA"
		student.known_skills.assign([&"ataque_rapido"])
		state.student = student
	controller.begin_first_round()
	controller.start_next_turn()


## O inimigo erra a aliada: abre a janela do Ataque Rápido.
func _open_window() -> void:
	player.dodges_remaining = 1
	player.creature.dodge_class = 100
	Dice.set_seed(1)
	controller.submit(CombatController.command(&"basic_attack", state.index_of(enemy), {"cell": player.grid_pos}))
	assert_bool(controller.is_reaction_window_open()).is_true()


func _defend(unit: CombatUnit) -> bool:
	return controller.submit(CombatController.command(&"defend", state.index_of(unit)))


# --- Janela do solo ---

func test_solo_window_without_a_limit_never_runs_out() -> void:
	_begin("local", true)
	_open_window()
	assert_float(controller.window_info().limit).is_equal(0.0)
	controller.tick_reaction(999.0)
	assert_bool(controller.is_reaction_window_open()).is_true()


func test_solo_accept_in_time_spends_the_action() -> void:
	controller.solo_reaction_time_limit = 10.0
	_begin("local", true)
	_open_window()
	controller.tick_reaction(9.9)
	assert_float(controller.window_info().left).is_equal_approx(0.1, 0.001)
	assert_bool(controller.submit(CombatController.reaction_command(0, &"ataque_rapido", true))).is_true()
	assert_bool(state.student_action_ready(0)).is_false()
	assert_array(timeouts).is_empty()


func test_solo_timeout_is_a_refusal_once() -> void:
	controller.solo_reaction_time_limit = 10.0
	_begin("local", true)
	_open_window()
	controller.tick_reaction(10.0)
	assert_bool(controller.is_reaction_window_open()).is_false()
	assert_array(timeouts).is_equal([["reaction", 0]])
	assert_bool(state.student_action_ready(0)).is_true()
	assert_bool(logs.has("Lia guarda a ação.")).is_true()
	assert_bool(resolved.back().accept).is_false()
	## A resposta que cruzou com o estouro não vale.
	assert_bool(controller.submit(CombatController.reaction_command(0, &"ataque_rapido", true))).is_false()
	controller.tick_reaction(10.0)
	assert_int(timeouts.size()).is_equal(1)


# --- Turno em rede ---

func test_turn_clock_is_off_by_default() -> void:
	_begin("host")
	controller.tick_turn(999.0)
	assert_object(state.current_unit).is_same(enemy)
	assert_dict(controller.clock_info()).is_empty()


func test_turn_timeout_defends_and_passes_once() -> void:
	controller.turn_time_limit = 30.0
	_begin("host")
	var serial := controller.turn_serial
	controller.tick_turn(29.0)
	assert_object(state.current_unit).is_same(enemy)
	assert_float(controller.clock_info().left).is_equal_approx(1.0, 0.001)
	controller.tick_turn(1.0)
	assert_bool(enemy.is_defending).is_true()
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.turn_serial).is_equal(serial + 1)
	assert_float(controller.turn_left).is_equal(30.0)
	assert_array(timeouts).is_equal([["turn", 1]])
	assert_bool(logs.has("Rival: tempo esgotado.")).is_true()
	assert_array(resolved.map(func(c: Dictionary) -> StringName: return c.type)).is_equal([&"defend"])
	## O pedido de quem estourou chega depois: fora da vez, nada conta duas vezes.
	assert_bool(_defend(enemy)).is_false()
	assert_int(resolved.size()).is_equal(1)
	assert_object(state.current_unit).is_same(player)


func test_action_before_the_limit_restarts_the_clock() -> void:
	controller.turn_time_limit = 30.0
	_begin("host")
	controller.tick_turn(29.0)
	assert_bool(_defend(enemy)).is_true()
	controller.tick_turn(29.0)
	assert_object(state.current_unit).is_same(player)
	assert_array(timeouts).is_empty()


func test_turn_clock_stops_during_the_reaction_window() -> void:
	controller.turn_time_limit = 30.0
	controller.reaction_time_limit = 15.0
	_begin("host", true)
	controller.tick_turn(10.0)
	_open_window()
	assert_bool(controller.clock_info().running).is_false()
	controller.tick_turn(100.0)
	assert_float(controller.turn_left).is_equal(20.0)
	assert_array(timeouts).is_empty()
	controller.tick_reaction(15.0)
	assert_array(timeouts).is_equal([["reaction", 0]])


func test_forced_swap_has_its_own_clock_and_picks_the_first_able() -> void:
	controller.turn_time_limit = 30.0
	controller.swap_time_limit = 30.0
	var down := _creature("Caida")
	down.vida.current_value = 0
	var able := _creature("Reserva")
	state.side_state(0).bench.assign([down, able])
	_begin("host")
	controller.tick_turn(5.0)
	player.creature.vida.current_value = 0
	assert_array(controller.pending_forced_swaps()).is_equal([0])
	assert_bool(controller.clock_info().running).is_false()
	controller.tick_turn(29.0)
	assert_float(controller.clock_info().swaps[0]).is_equal_approx(1.0, 0.001)
	assert_float(controller.turn_left).is_equal(25.0)
	controller.tick_turn(1.0)
	assert_array(timeouts).is_equal([["swap", 0]])
	assert_str(player.creature.creature_name).is_equal("Reserva")
	assert_array(controller.pending_forced_swaps()).is_empty()
	## A escolha atrasada não troca de novo.
	assert_bool(controller.submit(CombatController.forced_swap_command(0, 0))).is_false()
	controller.tick_turn(1.0)
	assert_float(controller.turn_left).is_equal(24.0)


func test_a_request_from_a_past_turn_is_stale() -> void:
	const Bridge := preload("res://systems/net/combat_net_bridge.gd")
	assert_bool(Bridge.is_stale({"type": "defend", "turn": 3}, 4)).is_true()
	assert_bool(Bridge.is_stale({"type": "defend", "turn": "4"}, 4)).is_true()
	assert_bool(Bridge.is_stale({"type": "defend", "turn": 4}, 4)).is_false()
	assert_bool(Bridge.is_stale({"type": "defend"}, 4)).is_false()
	## O Intervir e a reação não são do turno.
	assert_bool(Bridge.is_stale({"type": "student_action", "turn": 3}, 4)).is_false()
	assert_bool(Bridge.is_stale("lixo", 4)).is_false()
