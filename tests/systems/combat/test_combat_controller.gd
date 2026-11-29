extends GdUnitTestSuite
## CombatController (Story 1.4): fases, submit, ataque básico, eventos, fila
## sem recursão e esquivas renovadas por rodada. Sem cena: só estado e unidades.

const P := CombatController.Phase

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var lines: Array = []


func _unit(team: int, pos: Vector2i, hp: int = 10) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.vida = Stat.new(hp)
	u.team = team
	u.grid_pos = pos
	return u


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
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true}
	lines = []
	events.message_logged.connect(func(text: String) -> void: lines.append(text))
	controller.register_handler(&"pass", func(_cmd: Dictionary) -> void: controller.end_turn())


func _cmd(type: StringName, unit: CombatUnit, extra: Dictionary = {}) -> Dictionary:
	return CombatController.command(type, state.index_of(unit), extra)


# --- fases ---

func test_allowed_transitions() -> void:
	assert_bool(CombatController.can_transition(P.TURN_END, P.TURN_START)).is_true()
	assert_bool(CombatController.can_transition(P.TURN_START, P.AWAITING_COMMAND)).is_true()
	assert_bool(CombatController.can_transition(P.TURN_START, P.TURN_END)).is_true()
	assert_bool(CombatController.can_transition(P.AWAITING_COMMAND, P.RESOLVING)).is_true()
	assert_bool(CombatController.can_transition(P.RESOLVING, P.AWAITING_COMMAND)).is_true()
	assert_bool(CombatController.can_transition(P.RESOLVING, P.TURN_END)).is_true()
	for from in [P.TURN_START, P.AWAITING_COMMAND, P.RESOLVING, P.TURN_END]:
		assert_bool(CombatController.can_transition(from, P.FINISHED)).is_true()


func test_invalid_transitions() -> void:
	assert_bool(CombatController.can_transition(P.AWAITING_COMMAND, P.TURN_START)).is_false()
	assert_bool(CombatController.can_transition(P.AWAITING_COMMAND, P.TURN_END)).is_false()
	assert_bool(CombatController.can_transition(P.TURN_END, P.RESOLVING)).is_false()
	assert_bool(CombatController.can_transition(P.TURN_START, P.RESOLVING)).is_false()
	for to in [P.TURN_START, P.AWAITING_COMMAND, P.RESOLVING, P.TURN_END, P.FINISHED]:
		assert_bool(CombatController.can_transition(P.FINISHED, to)).is_false()


func test_first_turn_waits_for_command() -> void:
	var ready: Array = []
	controller.turn_ready.connect(func(u: CombatUnit, first: bool) -> void: ready.append([u, first]))
	controller.start_next_turn()
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)
	assert_object(state.current_unit).is_same(player)
	assert_array(ready).is_equal([[player, true]])
	assert_bool(lines.has("--- Turno de time0 ---")).is_true()


# --- submit ---

func test_submit_rejected_before_turn_starts() -> void:
	assert_bool(controller.submit(_cmd(&"pass", player))).is_false()


func test_submit_rejects_actor_out_of_turn() -> void:
	controller.start_next_turn()
	assert_bool(controller.submit(_cmd(&"pass", enemy))).is_false()
	assert_object(state.current_unit).is_same(player)


func test_submit_rejects_unknown_type() -> void:
	controller.start_next_turn()
	assert_bool(controller.submit(_cmd(&"voar", player))).is_false()
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)


func test_pass_ends_turn_and_next_unit_plays() -> void:
	controller.start_next_turn()
	assert_bool(controller.submit(_cmd(&"pass", player))).is_true()
	assert_object(state.current_unit).is_same(enemy)
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)


func test_command_that_does_not_end_turn_returns_to_same_unit() -> void:
	var ready: Array = []
	controller.register_handler(&"noop", func(_cmd: Dictionary) -> void: pass)
	controller.turn_ready.connect(func(u: CombatUnit, first: bool) -> void: ready.append([u, first]))
	controller.start_next_turn()
	controller.submit(_cmd(&"noop", player))
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)
	assert_array(ready).is_equal([[player, true], [player, false]])


# --- ataque básico ---

## Acha um seed cujo primeiro d20 cai no ramo pedido (1, 20 ou normal).
func _seed_for(want: StringName) -> int:
	for s in range(1, 2000):
		Dice.set_seed(s)
		var n := Dice.roll(20)
		if (want == &"fumble" and CombatRules.is_fumble(n)) or (want == &"critical" and CombatRules.is_critical(n)) \
				or (want == &"normal" and not CombatRules.is_fumble(n) and not CombatRules.is_critical(n)):
			return s
	return -1


func _attack_with_seed(want: StringName) -> Dictionary:
	var hits: Array = []
	var misses: Array = []
	events.hit_landed.connect(func(ctx: Dictionary) -> void: hits.append(ctx))
	events.attack_missed.connect(func(ctx: Dictionary) -> void: misses.append(ctx))
	player.creature.attributes.combate = 3
	controller.start_next_turn()
	Dice.set_seed(_seed_for(want))
	assert_bool(controller.submit(_cmd(&"basic_attack", player, {"cell": enemy.grid_pos}))).is_true()
	return {"hits": hits, "misses": misses}


func test_basic_attack_normal_hit_uses_combat_rules_damage() -> void:
	var r := _attack_with_seed(&"normal")
	var expected := CombatRules.basic_damage(3)
	assert_int(r.hits.size()).is_equal(1)
	assert_object(r.hits[0].target).is_same(enemy)
	assert_bool(r.hits[0].critical).is_false()
	assert_int(r.hits[0].damage).is_equal(expected)
	assert_int(enemy.creature.vida.current_value).is_equal(10 - expected)
	assert_object(state.current_unit).is_same(enemy)


func test_basic_attack_critical_doubles() -> void:
	var r := _attack_with_seed(&"critical")
	var expected: int = CombatRules.resolve_damage({"base": CombatRules.basic_damage(3), "critical": true}).damage
	assert_int(r.hits[0].damage).is_equal(expected)
	assert_bool(r.hits[0].critical).is_true()
	assert_int(enemy.creature.vida.current_value).is_equal(10 - expected)


func test_basic_attack_fumble_gives_counter() -> void:
	enemy.creature.attributes.combate = 2
	var r := _attack_with_seed(&"fumble")
	assert_int(r.misses.size()).is_equal(1)
	assert_object(r.hits[0].attacker).is_same(enemy)
	assert_object(r.hits[0].target).is_same(player)
	assert_str(String(r.hits[0].kind)).is_equal("counter")
	assert_int(player.creature.vida.current_value).is_equal(10 - CombatRules.basic_damage(2))


func test_basic_attack_miss_emits_attack_missed() -> void:
	var misses: Array = []
	events.attack_missed.connect(func(ctx: Dictionary) -> void: misses.append(ctx))
	# Com esquiva e CE altíssima, qualquer rolagem entre 2 e 19 erra.
	enemy.dodges_remaining = 1
	enemy.creature.dodge_class = 999
	for s in range(1, 400):
		Dice.set_seed(s)
		var natural := Dice.roll(20)
		if natural > 1 and natural < 20:
			Dice.set_seed(s)
			break
	controller.start_next_turn()
	controller.submit(_cmd(&"basic_attack", player, {"cell": enemy.grid_pos}))
	assert_int(misses.size()).is_equal(1)
	assert_object(misses[0].target).is_same(enemy)
	assert_str(String(misses[0].kind)).is_equal("basic")
	assert_int(enemy.dodges_remaining).is_equal(0)


func test_basic_attack_without_target_does_not_end_turn() -> void:
	controller.start_next_turn()
	controller.submit(_cmd(&"basic_attack", player, {"cell": Vector2i(5, 5)}))
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)


func test_unit_fell_when_life_reaches_zero() -> void:
	var fell: Array = []
	events.unit_fell.connect(func(ctx: Dictionary) -> void: fell.append(ctx.unit))
	enemy.creature.vida = Stat.new(1)
	controller.deal_damage(enemy, 5)
	assert_array(fell).is_equal([enemy])
	assert_bool(enemy.is_alive()).is_false()


func test_unit_fell_reports_source() -> void:
	var by: Array = []
	events.unit_fell.connect(func(ctx: Dictionary) -> void: by.append(ctx.by))
	enemy.creature.vida = Stat.new(1)
	controller.deal_damage(enemy, 5, player)
	assert_array(by).is_equal([player])


func test_unit_fell_not_emitted_when_survives() -> void:
	var fell: Array = []
	events.unit_fell.connect(func(ctx: Dictionary) -> void: fell.append(ctx.unit))
	controller.deal_damage(enemy, 3)
	assert_array(fell).is_empty()
	assert_int(enemy.creature.vida.current_value).is_equal(7)


# --- fila sem recursão ---

func test_command_sent_from_next_turn_waits_for_current_one() -> void:
	var order: Array = []
	controller.register_handler(&"probe", func(_cmd: Dictionary) -> void: order.append("probe"))
	controller.register_handler(&"finish", func(_cmd: Dictionary) -> void:
		order.append("finish:inicio")
		controller.end_turn()
		order.append("finish:fim"))
	# Como a IA: quando chega a vez do inimigo, ele manda um comando na hora.
	controller.turn_ready.connect(func(u: CombatUnit, first: bool) -> void:
		if u == enemy and first:
			order.append("enemy:pede")
			controller.submit(_cmd(&"probe", enemy)))
	controller.start_next_turn()
	controller.submit(_cmd(&"finish", player))
	assert_array(order).is_equal(["finish:inicio", "finish:fim", "enemy:pede", "probe"])


func test_command_resolved_comes_before_next_turn() -> void:
	var order: Array = []
	events.command_resolved.connect(func(cmd: Dictionary) -> void: order.append("resolved:%s" % cmd.type))
	events.turn_started.connect(func(ctx: Dictionary) -> void: order.append("turn:%s" % ctx.unit.creature.creature_name))
	controller.start_next_turn()
	controller.submit(_cmd(&"pass", player))
	assert_array(order).is_equal(["turn:time0", "resolved:pass", "turn:time1"])


# --- turno e rodada ---

func test_new_round_renews_dodges_and_emits_round() -> void:
	var started: Array = []
	events.turn_started.connect(func(ctx: Dictionary) -> void: started.append([ctx.unit, ctx.round]))
	player.dodges_remaining = 0
	enemy.dodges_remaining = 0
	controller.start_next_turn()
	controller.submit(_cmd(&"pass", player))
	controller.submit(_cmd(&"pass", enemy))
	assert_int(state.round_number).is_equal(2)
	assert_int(player.dodges_remaining).is_equal(player.effective_max_dodges())
	assert_int(enemy.dodges_remaining).is_equal(enemy.effective_max_dodges())
	assert_array(started).is_equal([[player, 1], [enemy, 1], [player, 2]])
	assert_bool(lines.has("--- Rodada 2 ---")).is_true()


func test_gate_pause_and_finish() -> void:
	controller.turn_gate = func() -> StringName: return CombatController.GATE_PAUSE
	controller.start_next_turn()
	assert_int(controller.phase()).is_equal(P.TURN_END)
	assert_object(state.current_unit).is_null()
	controller.turn_gate = func() -> StringName: return CombatController.GATE_FINISHED
	controller.start_next_turn()
	assert_int(controller.phase()).is_equal(P.FINISHED)
	assert_bool(controller.submit(_cmd(&"pass", player))).is_false()


func test_gate_pause_then_resume() -> void:
	## Dicionário: a lambda do GDScript copia variáveis locais simples.
	var gate := {"paused": true}
	controller.turn_gate = func() -> StringName: return CombatController.GATE_PAUSE if gate.paused else CombatController.GATE_CONTINUE
	controller.start_next_turn()
	assert_int(controller.phase()).is_equal(P.TURN_END)
	gate.paused = false
	controller.start_next_turn()
	assert_object(state.current_unit).is_same(player)
	assert_int(controller.phase()).is_equal(P.AWAITING_COMMAND)


func test_poison_death_skips_to_next_unit() -> void:
	player.creature.vida = Stat.new(2)
	player.poison_turns = 2
	player.poison_damage = 5
	controller.start_next_turn()
	assert_bool(player.is_alive()).is_false()
	assert_object(state.current_unit).is_same(enemy)
	assert_bool(lines.has("time0 sucumbiu ao veneno.")).is_true()


func test_stunned_unit_loses_turn() -> void:
	player.stunned_turns = 1
	controller.start_next_turn()
	assert_object(state.current_unit).is_same(enemy)
	assert_bool(lines.has("time0 esta atordoado e perde o turno.")).is_true()
