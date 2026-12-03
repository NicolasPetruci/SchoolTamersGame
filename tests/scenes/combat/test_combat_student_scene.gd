extends GdUnitTestSuite
## Story 2.3 pela cena de combate de verdade (start_combat): o aluno entra no
## solo sem virar unidade, o painel aparece e a gema acende na rodada 1; sem
## aluno ou fora do solo, nada de painel.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const A := CombatAttributes.AttributeType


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
