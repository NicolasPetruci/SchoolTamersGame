extends GdUnitTestSuite
## Registros de rolagem do CombatController (Story 1.6): os números certos,
## sem rolagem nova (só o que o combate já rola).

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var rolls: Array = []


func _unit(team: int, pos: Vector2i) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.vida = Stat.new(50)
	u.creature.vigor = Stat.new(10)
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
	player.creature.attributes.combate = 2
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.round_number = 1
	for x in 4:
		for y in 4:
			state.valid_cells[Vector2i(x, y)] = true
	rolls = []
	events.roll_made.connect(func(r: Dictionary) -> void: rolls.append(r))
	controller.start_next_turn()


func _seed_for(want: StringName) -> int:
	for s in range(1, 2000):
		Dice.set_seed(s)
		var n := Dice.roll(20)
		if (want == &"fumble" and CombatRules.is_fumble(n)) or (want == &"critical" and CombatRules.is_critical(n)) \
				or (want == &"normal" and not CombatRules.is_fumble(n) and not CombatRules.is_critical(n)):
			return s
	return -1


func _basic_attack(want: StringName) -> void:
	var s := _seed_for(want)
	Dice.set_seed(s)
	controller.submit(CombatController.command(&"basic_attack", state.index_of(player), {"cell": enemy.grid_pos}))


func test_hit_against_dodge_class_has_terms_and_total() -> void:
	enemy.dodges_remaining = 1
	enemy.creature.dodge_class = 12
	_basic_attack(&"normal")
	var r: Dictionary = rolls[0]
	assert_str(String(r.kind)).is_equal("hit")
	assert_object(r.actor).is_same(player)
	assert_object(r.target).is_same(enemy)
	assert_str(String(r.terms[0].label)).is_equal("COMBATE")
	assert_int(r.terms[0].value).is_equal(2)
	assert_int(r.total).is_equal(r.natural + 2)
	assert_str(String(r.against.label)).is_equal("dodge_class")
	assert_int(r.against.value).is_equal(12)
	var expected := "hit" if r.total >= 12 else "miss"
	assert_str(String(r.outcome)).is_equal(expected)


func test_no_dodges_outcome() -> void:
	enemy.dodges_remaining = 0
	_basic_attack(&"normal")
	assert_str(String(rolls[0].outcome)).is_equal("no_dodges")


func test_opposed_roll_has_both_sides() -> void:
	enemy.dodges_remaining = 1
	enemy.is_defending = true
	enemy.creature.attributes.resistencia = 3
	_basic_attack(&"normal")
	var r: Dictionary = rolls[0]
	assert_str(String(r.kind)).is_equal("opposed")
	assert_object(r.against.actor).is_same(enemy)
	assert_int(r.against.total).is_equal(r.against.natural + 3)
	assert_str(String(r.against.terms[0].label)).is_equal("RESISTENCIA")
	assert_bool([&"hit", &"miss", &"defense_fumble", &"perfect_block"].has(r.outcome)).is_true()


func test_natural_20_and_1_are_flagged() -> void:
	_basic_attack(&"critical")
	assert_str(String(rolls[0].outcome)).is_equal("critical")
	assert_int(rolls[0].natural).is_equal(20)
	# vez do inimigo: passa para voltar ao jogador
	controller.register_handler(&"pass", func(_c: Dictionary) -> void: controller.end_turn())
	controller.submit(CombatController.command(&"pass", state.index_of(enemy)))
	rolls.clear()
	_basic_attack(&"fumble")
	assert_str(String(rolls[0].outcome)).is_equal("fumble")
	assert_int(rolls[0].natural).is_equal(1)


func test_blinded_target_is_auto_hit() -> void:
	enemy.active_negative_effect = {"kind": EffectCatalog.Kind.CEGUEIRA, "turns_left": 2, "magnitude": 0}
	_basic_attack(&"normal")
	assert_str(String(rolls[0].outcome)).is_equal("auto_hit")


func test_height_term_is_negative_against_higher_target() -> void:
	state.terrain_heights[enemy.grid_pos] = 1
	enemy.dodges_remaining = 0
	_basic_attack(&"normal")
	var labels: Array = rolls[0].terms.map(func(t): return t.label)
	assert_bool(labels.has(&"HEIGHT")).is_true()
	assert_int(rolls[0].terms[labels.find(&"HEIGHT")].value).is_equal(-5)


func test_area_emits_one_record_per_target_with_same_d20() -> void:
	var second := _unit(CombatState.TEAM_ENEMY, Vector2i(0, 1))
	state.units.append(second)
	var area := AttackData.new()
	area.attack_name = "Onda"
	area.is_area_effect = true
	area.range_squares = 1
	area.cost_type = AttackData.CostType.VIGOR
	area.cost_amount = 1
	player.creature.attacks.assign([area])
	Dice.set_seed(_seed_for(&"normal"))
	controller.submit(CombatController.command(&"area_attack", state.index_of(player), {"attack_index": 0}))
	assert_int(rolls.size()).is_equal(2)
	assert_int(rolls[0].natural).is_equal(rolls[1].natural)
	assert_array([rolls[0].target, rolls[1].target]).contains_exactly_in_any_order([enemy, second])


func test_records_do_not_roll_extra_dice() -> void:
	# Sem esquiva, o ataque básico só rola o d20 do atacante. Depois dele, a
	# próxima rolagem tem que ser a mesma de uma sequência que só rolou esse d20.
	enemy.dodges_remaining = 0
	var s := _seed_for(&"normal")
	Dice.set_seed(s)
	controller.submit(CombatController.command(&"basic_attack", state.index_of(player), {"cell": enemy.grid_pos}))
	var after_attack := Dice.roll(1000)
	Dice.set_seed(s)
	Dice.roll(20)
	assert_int(after_attack).is_equal(Dice.roll(1000))


func test_miss_against_dodge_class() -> void:
	enemy.dodges_remaining = 1
	enemy.creature.dodge_class = 999
	_basic_attack(&"normal")
	assert_str(String(rolls[0].outcome)).is_equal("miss")
	assert_int(rolls[0].against.value).is_equal(999)


func _technique(want: StringName) -> void:
	var a := AttackData.new()
	a.attack_name = "Golpe"
	a.cost_type = AttackData.CostType.VIGOR
	a.cost_amount = 1
	player.creature.attacks.assign([a])
	Dice.set_seed(_seed_for(want))
	controller.submit(CombatController.command(&"technique", state.index_of(player), {"cell": enemy.grid_pos, "attack_index": 0}))


func test_technique_natural_20_is_flagged() -> void:
	_technique(&"critical")
	assert_str(String(rolls[0].outcome)).is_equal("critical")
	assert_object(rolls[0].target).is_same(enemy)


func test_technique_natural_1_is_flagged() -> void:
	_technique(&"fumble")
	assert_str(String(rolls[0].outcome)).is_equal("fumble")


func test_area_natural_1_is_one_record_for_the_spell() -> void:
	var second := _unit(CombatState.TEAM_ENEMY, Vector2i(0, 1))
	state.units.append(second)
	var area := AttackData.new()
	area.attack_name = "Onda"
	area.is_area_effect = true
	area.range_squares = 1
	area.cost_type = AttackData.CostType.VIGOR
	area.cost_amount = 1
	player.creature.attacks.assign([area])
	Dice.set_seed(_seed_for(&"fumble"))
	controller.submit(CombatController.command(&"area_attack", state.index_of(player), {"attack_index": 0}))
	assert_int(rolls.size()).is_equal(1)
	assert_str(String(rolls[0].outcome)).is_equal("fumble")
	assert_object(rolls[0].target).is_null()
