extends GdUnitTestSuite
## Story 5.4 pela cena de combate de verdade: a rivalidade na entrada da luta, o
## Apaziguar no Intervir, o desenho e a HUD da ajudante, e o fim com XP e ovo.
## Todas resistentes: o inimigo pode agir dentro do próprio start_combat e o
## resultado não pode depender da sorte.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const A := CombatAttributes.AttributeType
const WOLF := &"litoral_manha_4"
const BEAST := &"litoral_manha_2"
const SLIME := &"litoral_manha_1"

var _previous_locale := ""
var _previous_player: PlayerData
var _finished: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	GameState.player = null
	_finished = []


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


func _creature(species: StringName, name: String) -> CreatureData:
	var c := CreatureFactory.from_species(species)
	c.creature_name = name
	c.vida.max_value = 999
	c.vida.current_value = 999
	return c


func _student() -> StudentData:
	var s := StudentFactory.create("Lia", 0, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	s.known_skills.assign([&"apaziguar"])
	s.active_skills.assign([&"apaziguar"])
	return s


func _combat(enemy_species: Array, student: StudentData = null, wild: bool = true) -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = "local"
	combat.forced_seed = 7
	combat.student = student
	combat.wild_fight = wild
	combat.egg_roll_seconds = 0.01
	add_child(combat)
	var players: Array[CreatureData] = [_creature(&"slime", "Minha")]
	var enemies: Array[CreatureData] = []
	for i in enemy_species.size():
		enemies.append(_creature(enemy_species[i], "Selvagem%d" % i))
	combat.finished.connect(func(victory: bool) -> void: _finished.append(victory))
	combat.start_combat(players, enemies)
	return combat


func _helpers(combat: Node) -> Array:
	return combat.state.units.filter(func(u: CombatUnit) -> bool: return u.is_helper)


func _own(combat: Node) -> CombatUnit:
	return combat.state.player_unit()


func _marker(combat: Node, unit: CombatUnit) -> Polygon2D:
	return combat.cell_markers[unit.grid_pos]


func _option_texts(combat: Node) -> Array:
	return combat._student_menu.option_buttons().map(func(b: Button) -> String: return b.text)


func _log_has(combat: Node, text: String) -> bool:
	return combat.log_lines.any(func(line: String) -> bool: return line.contains(text))


func test_rivals_in_a_wild_fight_give_a_helper_with_its_own_look() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	assert_int(_helpers(combat).size()).is_equal(1)
	var helper: CombatUnit = _helpers(combat)[0]
	assert_bool(combat._is_ai_controlled(helper)).is_true()
	assert_str(combat._side_name(helper)).is_equal("Aliado")
	assert_str(combat._cell_description(helper.grid_pos)).contains("(Aliado)")
	var marker := _marker(combat, helper)
	var base := marker.get_node("AllyBase") as Polygon2D
	assert_bool(base.visible).is_true()
	assert_bool(_marker(combat, _own(combat)).get_node("AllyBase").visible).is_false()
	## Nem azul nem vermelho (a escuridão só escurece, não troca o matiz).
	assert_float(marker.color.r).is_greater(marker.color.b)
	assert_float(marker.color.g).is_greater(marker.color.r * 0.5)


func test_helper_keeps_the_sex_drawing() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	var helper: CombatUnit = _helpers(combat)[0]
	helper.creature.sex = CreatureData.Sex.FEMALE
	combat._refresh_grid_ui()
	assert_array(_marker(combat, helper).polygon).is_equal(combat._marker_shape_points("tail"))
	assert_bool(_marker(combat, helper).get_node("AllyBase").visible).is_true()


## O ícone com crista ou cauda sobe no tabuleiro, mas fica abaixo do Intervir.
func test_sexed_markers_stay_below_the_student_menu() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	var helper: CombatUnit = _helpers(combat)[0]
	helper.creature.sex = CreatureData.Sex.MALE
	combat._refresh_grid_ui()
	var marker := _marker(combat, helper)
	assert_int(combat.grid_viewport.z_index + marker.z_index).is_less_equal(combat._student_menu.z_index)


func test_non_wild_fight_and_missing_pair_have_no_helper() -> void:
	assert_array(_helpers(_combat([WOLF, BEAST], _student(), false))).is_empty()
	assert_array(_helpers(_combat([WOLF, SLIME], _student()))).is_empty()


func test_no_player_menu_nor_highlight_on_the_helper_turn() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	var helper: CombatUnit = _helpers(combat)[0]
	combat.state.current_unit = helper
	assert_bool(combat._is_local_player_turn()).is_false()
	combat._show_action_menu()
	await await_idle_frame()
	assert_int(combat.main_action_menu.get_child_count()).is_equal(0)
	combat.pending_mode = "move"
	combat._compute_highlighted_cells()
	assert_dict(combat.cell_highlights).is_empty()


func test_attack_highlight_and_click_skip_the_helper() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	var helper: CombatUnit = _helpers(combat)[0]
	var own := _own(combat)
	helper.grid_pos = own.grid_pos + Vector2i(0, 1)
	combat.state.valid_cells[helper.grid_pos] = true
	combat.state.current_unit = own
	combat.pending_mode = "target_attack"
	combat._compute_highlighted_cells()
	assert_int(combat.cell_highlights.get(helper.grid_pos, 0)).is_not_equal(combat.CellHighlight.ATTACK_TARGET)
	combat._on_cell_pressed(helper.grid_pos)
	assert_str(combat.pending_mode).is_equal("target_attack")
	assert_bool(_log_has(combat, "é seu aliado")).is_true()


func test_intervene_lists_apaziguar_with_cost_and_targets() -> void:
	var combat := _combat([WOLF, SLIME], _student())
	combat._student_panel.request_intervene()
	var first: Button = combat._student_menu.option_buttons()[0]
	assert_str(first.text).is_equal("Apaziguar (10 Mana)")
	assert_bool(first.disabled).is_false()
	combat._student_menu.press(0)
	assert_bool(combat._student_menu.is_choosing_target()).is_true()
	assert_array(_option_texts(combat)).contains(["Selvagem0", "Selvagem1"])


func test_apaziguar_disabled_reasons() -> void:
	var lone := _combat([WOLF], _student())
	lone._student_panel.request_intervene()
	assert_str(_option_texts(lone)[0]).is_equal("Apaziguar (10 Mana) — um inimigo só")

	var helped := _combat([WOLF, BEAST, SLIME], _student())
	helped._student_panel.request_intervene()
	assert_str(_option_texts(helped)[0]).is_equal("Apaziguar (10 Mana) — já há um aliado")

	var lesson := _combat([WOLF, SLIME], _student(), false)
	lesson._student_panel.request_intervene()
	assert_str(_option_texts(lesson)[0]).is_equal("Apaziguar (10 Mana) — só contra selvagens")

	var broke := _combat([WOLF, SLIME], _student())
	broke.state.student.energia.current_value = 0
	broke._student_panel.request_intervene()
	assert_str(_option_texts(broke)[0]).is_equal("Apaziguar (10 Mana) — sem Mana")


func test_victory_gives_no_xp_nor_egg_for_the_helper_and_says_it_leaves() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	var helper: CombatUnit = _helpers(combat)[0]
	var wild: CombatUnit = combat.state.standing_enemies()[0]
	## A ajudante caída também não dá nada.
	for u: CombatUnit in [helper, wild]:
		u.creature.sex = CreatureData.Sex.FEMALE
		u.creature.egg_drop_chance = 25
		u.creature.level = 4
	wild.creature.level = 2
	assert_array(combat._defeated_females()).is_empty()
	var own := _own(combat).creature
	var before := own.current_xp
	wild.creature.vida.current_value = 0
	assert_array(combat._defeated_females()).contains_exactly([wild])
	assert_bool(combat._check_victory()).is_true()
	assert_int(own.current_xp - before).is_equal(XpCurve.victory_xp(2))
	assert_bool(_log_has(combat, "%s foge para o mato, sem ser domada." % helper.creature.creature_name)).is_true()
	assert_int(int(combat.outcome)).is_equal(int(combat.Outcome.VITORIA))


func test_fallen_helper_gives_nothing() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	var helper: CombatUnit = _helpers(combat)[0]
	helper.creature.sex = CreatureData.Sex.FEMALE
	helper.creature.egg_drop_chance = 25
	helper.creature.vida.current_value = 0
	var wild: CombatUnit = combat.state.standing_enemies()[0]
	wild.creature.vida.current_value = 0
	var own := _own(combat).creature
	var before := own.current_xp
	assert_array(combat._defeated_females()).is_empty()
	assert_bool(combat._check_victory()).is_true()
	assert_int(own.current_xp - before).is_equal(XpCurve.victory_xp(wild.creature.level))
	assert_bool(_log_has(combat, "foge para o mato")).is_false()


func test_player_down_with_helper_standing_and_no_bench_is_defeat() -> void:
	var combat := _combat([WOLF, BEAST], _student())
	_own(combat).creature.vida.current_value = 0
	assert_bool(combat._check_victory()).is_true()
	assert_int(int(combat.outcome)).is_equal(int(combat.Outcome.DERROTA))
