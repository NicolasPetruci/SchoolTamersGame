extends GdUnitTestSuite
## Subida de nível e evolução das criaturas pelo XP (Story 3.5, FR31).
## Curva 50·N·(N−1); +2 Vida e +1 Vigor por nível (BalanceConfig, igual para
## toda espécie); 1 ponto nos níveis 5/10/15/20/25/30; teto no 30; evolução
## automática no 9 e no 16; caída que sobe volta com 1 de Vida.

const STARTERS: Array[StringName] = [&"dragao_do_fim_filhote", &"lobo_negro_do_mar", &"serpente_basilisco", &"tartaruga_de_cristal"]


func _starter(id: StringName = &"lobo_negro_do_mar") -> CreatureData:
	return CreatureFactory.from_species(id)


## XP que falta para a criatura chegar ao nível `target`.
func _xp_to(c: CreatureData, target: int) -> int:
	return XpCurve.total_for_level(target) - c.current_xp


func test_one_level_up_with_exact_xp() -> void:
	var c := _starter()
	assert_int(c.level).is_equal(1)
	assert_int(c.add_xp(99)).is_equal(0)
	assert_int(c.level).is_equal(1)
	assert_int(c.add_xp(1)).is_equal(1)
	assert_int(c.level).is_equal(2)
	assert_int(c.current_xp).is_equal(100)


func test_level_gives_two_vida_and_one_vigor() -> void:
	var c := _starter()
	var vida_max := c.vida.max_value
	var vigor_max := c.vigor.max_value
	c.add_xp(_xp_to(c, 4))
	assert_int(c.level).is_equal(4)
	assert_int(c.vida.max_value).is_equal(vida_max + 6)
	assert_int(c.vigor.max_value).is_equal(vigor_max + 3)


func test_vida_growth_comes_from_balance_not_species() -> void:
	## O slime tinha 3 de Vida por nível no GrowthData; agora é 2 como todo mundo.
	var c := CreatureFactory.from_species(&"slime")
	var vida_max := c.vida.max_value
	c.add_xp(_xp_to(c, c.level + 1))
	assert_int(c.vida.max_value).is_equal(vida_max + 2)


func test_several_levels_in_one_gain() -> void:
	var c := _starter()
	var vida_max := c.vida.max_value
	assert_int(c.add_xp(XpCurve.total_for_level(5))).is_equal(4)
	assert_int(c.level).is_equal(5)
	assert_int(c.vida.max_value).is_equal(vida_max + 8)
	assert_int(c.pending_attribute_points).is_equal(1)


func test_attribute_points_at_5_10_15_20_25_30() -> void:
	var c := _starter()
	var points_at := {}
	for target in range(2, 31):
		c.add_xp(_xp_to(c, target))
		points_at[target] = c.pending_attribute_points
	assert_int(points_at[4]).is_equal(0)
	assert_int(points_at[5]).is_equal(1)
	assert_int(points_at[9]).is_equal(1)
	assert_int(points_at[10]).is_equal(2)
	assert_int(points_at[15]).is_equal(3)
	assert_int(points_at[20]).is_equal(4)
	assert_int(points_at[25]).is_equal(5)
	assert_int(points_at[30]).is_equal(6)


func test_level_cap_is_30_but_xp_keeps_adding() -> void:
	var c := _starter()
	assert_int(c.add_xp(XpCurve.total_for_level(30) + 5000)).is_equal(29)
	assert_int(c.level).is_equal(30)
	assert_int(c.add_xp(10000)).is_equal(0)
	assert_int(c.level).is_equal(30)
	assert_int(c.current_xp).is_equal(XpCurve.total_for_level(30) + 15000)


func test_all_starter_lines_evolve_at_9_and_16() -> void:
	for id in STARTERS:
		var c := _starter(id)
		var base_name := c.species
		c.add_xp(_xp_to(c, 8))
		assert_int(c.level).is_equal(8)
		assert_str(c.species).override_failure_message("%s nao deveria evoluir no 8" % id).is_equal(base_name)
		c.add_xp(_xp_to(c, 9))
		assert_int(c.level).is_equal(9)
		assert_str(c.species).override_failure_message("%s no 9" % id).contains("Desenvolvid")
		assert_int(c.last_evolutions.size()).is_equal(1)
		assert_str(String(c.species_id)).is_equal(String(id))
		c.add_xp(_xp_to(c, 16))
		assert_int(c.level).is_equal(16)
		assert_bool(c.species.contains("(Alfa)") or c.species.contains("(Alpha)")) \
			.override_failure_message("%s no 16: %s" % [id, c.species]).is_true()
		assert_str(String(c.species_id)).is_equal(String(id))


func test_skipped_stages_apply_in_order() -> void:
	var c := _starter(&"lobo_negro_do_mar")
	c.add_xp(XpCurve.total_for_level(16))
	assert_int(c.level).is_equal(16)
	assert_array(c.last_evolutions).contains_exactly(["Desenvolvido", "Alfa"])
	assert_str(c.species).is_equal("Lobo Negro do Mar (Alfa)")


func test_fallen_creature_that_levels_up_stands_with_1_vida() -> void:
	var c := _starter()
	c.vida.current_value = 0
	c.add_xp(_xp_to(c, 3))
	assert_int(c.level).is_equal(3)
	assert_int(c.vida.current_value).is_equal(1)
	assert_bool(c.last_revived).is_true()


func test_fallen_creature_without_level_up_stays_down() -> void:
	var c := _starter()
	c.vida.current_value = 0
	c.add_xp(10)
	assert_int(c.vida.current_value).is_equal(0)
	assert_bool(c.last_revived).is_false()


func test_standing_creature_keeps_the_max_gain_in_current() -> void:
	var c := _starter()
	c.vida.current_value = 5
	c.add_xp(_xp_to(c, 2))
	assert_int(c.vida.current_value).is_equal(7)
	assert_bool(c.last_revived).is_false()


func test_manual_level_up_keeps_xp_on_the_level_floor() -> void:
	## level_up() (debug/fábrica) não pode deixar o XP abaixo do piso: senão o
	## próximo add_xp gasta XP só para cobrir o buraco (revisão da 3.5).
	var c := _starter()
	c.level_up()
	c.level_up()
	assert_int(c.level).is_equal(3)
	assert_int(c.current_xp).is_equal(XpCurve.total_for_level(3))
