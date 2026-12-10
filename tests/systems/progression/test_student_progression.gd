extends GdUnitTestSuite
## StudentProgression (Story 2.2, FR25): 1d4 de pontos na criação e a cada
## nível, sugestão da classe, distribuição e recursos.

const A := CombatAttributes.AttributeType


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func test_roll_is_1d4() -> void:
	var seen := {}
	for s in 200:
		var n := StudentProgression.roll_points(_rng(s))
		assert_int(n).is_between(1, 4)
		seen[n] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([1, 2, 3, 4])
	assert_int(StudentProgression.roll_points(_rng(9))).is_equal(StudentProgression.roll_points(_rng(9)))


func test_suggestion_cycles_through_class_order() -> void:
	var mago := ContentDB.student_class(&"mago")  # Magia, Conhecimento, Sentidos
	var base := CombatAttributes.new()
	assert_dict(StudentProgression.suggested_distribution(mago, base, 1)).is_equal({A.MAGIA: 1})
	assert_dict(StudentProgression.suggested_distribution(mago, base, 3)).is_equal({A.MAGIA: 1, A.CONHECIMENTO: 1, A.SENTIDOS: 1})
	assert_dict(StudentProgression.suggested_distribution(mago, base, 4)).is_equal({A.MAGIA: 2, A.CONHECIMENTO: 1, A.SENTIDOS: 1})


func test_suggestion_skips_attributes_at_the_cap() -> void:
	var mago := ContentDB.student_class(&"mago")
	var base := CombatAttributes.new()
	base.magia = CombatAttributes.MAX_VALUE
	assert_dict(StudentProgression.suggested_distribution(mago, base, 2)).is_equal({A.CONHECIMENTO: 1, A.SENTIDOS: 1})
	base.conhecimento = CombatAttributes.MAX_VALUE
	base.sentidos = CombatAttributes.MAX_VALUE
	assert_dict(StudentProgression.suggested_distribution(mago, base, 2)).is_empty()


func test_class_suggestion_orders() -> void:
	assert_array(ContentDB.student_class(&"curandeiro").suggested_attributes).is_equal([A.MAGIA, A.CARISMA, A.RESISTENCIA])
	assert_array(ContentDB.student_class(&"espadachim").suggested_attributes).is_equal([A.COMBATE, A.PERICIA, A.SENTIDOS])
	assert_array(ContentDB.student_class(&"defensor").suggested_attributes).is_equal([A.RESISTENCIA, A.COMBATE, A.FORTUNA])


func test_validate_distribution() -> void:
	var base := CombatAttributes.new()
	assert_str(StudentProgression.validate_distribution(base, {A.MAGIA: 2, A.CARISMA: 1}, 3)).is_empty()
	assert_str(StudentProgression.validate_distribution(base, {A.MAGIA: 2}, 3)).is_equal("CREATION.ERR_POINTS_LEFT")
	assert_str(StudentProgression.validate_distribution(base, {A.MAGIA: 4}, 3)).is_equal("CREATION.ERR_POINTS_TOO_MANY")
	assert_str(StudentProgression.validate_distribution(base, {42: 3}, 3)).is_equal("CREATION.ERR_ATTRIBUTE")
	assert_str(StudentProgression.validate_distribution(base, {A.MAGIA: -1, A.CARISMA: 4}, 3)).is_equal("CREATION.ERR_ATTRIBUTE")
	base.magia = 4
	assert_str(StudentProgression.validate_distribution(base, {A.MAGIA: 2}, 2)).is_equal("CREATION.ERR_POINTS_OVER")


func test_level_up_rolls_pending_points() -> void:
	var s := StudentData.new()
	var probe := _rng(5)
	var expected := probe.randi_range(1, 4)
	var gained := StudentProgression.level_up(s, _rng(5))
	assert_int(gained).is_equal(expected)
	assert_int(s.level).is_equal(2)
	assert_int(s.pending_attribute_points).is_equal(expected)


func test_level_up_stops_at_max_level() -> void:
	var s := StudentData.new()
	s.level = BalanceConfig.current().student_max_level
	assert_int(StudentProgression.level_up(s, _rng(1))).is_equal(0)
	assert_int(s.level).is_equal(15)
	assert_int(s.pending_attribute_points).is_equal(0)


func test_spend_with_nothing_pending_fails() -> void:
	var s := StudentData.new()
	assert_bool(StudentProgression.spend_points(s, {})).is_false()


func test_points_that_do_not_fit_are_lost() -> void:
	# decisão da revisão da 2.2: com tudo quase no teto, gasta o que cabe
	var s := StudentData.new()
	for attr in CombatAttributes.AttributeType.values():
		s.attributes.add_value(attr, CombatAttributes.MAX_VALUE)
	s.attributes.magia = CombatAttributes.MAX_VALUE - 1  # só 1 ponto cabe
	s.pending_attribute_points = 4
	assert_int(StudentProgression.spendable(s.attributes, 4)).is_equal(1)
	assert_str(StudentProgression.validate_distribution(s.attributes, {}, 4)).is_equal("CREATION.ERR_POINTS_LEFT")
	assert_bool(StudentProgression.spend_points(s, {A.MAGIA: 1})).is_true()
	assert_int(s.attributes.magia).is_equal(CombatAttributes.MAX_VALUE)
	assert_int(s.pending_attribute_points).is_equal(0)
	# tudo no teto: nada cabe, a distribuição vazia gasta (perde) os pontos
	s.pending_attribute_points = 3
	assert_bool(StudentProgression.spend_points(s, {})).is_true()
	assert_int(s.pending_attribute_points).is_equal(0)


func test_balance_dice_are_real_dice() -> void:
	# regra do projeto: só dados reais (d2, d4, d6, d8, d10, d12, d20)
	var real := [2, 4, 6, 8, 10, 12, 20]
	var c := BalanceConfig.current()
	for die in [c.student_attribute_die, c.litter_die, c.mixed_group_extra_die, c.tree_fall_damage_dice]:
		assert_bool(real.has(die)).override_failure_message("dado d%d" % die).is_true()


func test_spend_points() -> void:
	var s := StudentData.new()
	s.pending_attribute_points = 2
	assert_bool(StudentProgression.spend_points(s, {A.COMBATE: 1})).is_false()
	assert_int(s.pending_attribute_points).is_equal(2)
	assert_bool(StudentProgression.spend_points(s, {A.COMBATE: 1, A.FORTUNA: 1})).is_true()
	assert_int(s.attributes.combate).is_equal(1)
	assert_int(s.attributes.fortuna).is_equal(1)
	assert_int(s.pending_attribute_points).is_equal(0)


# --- Story 2.3: save antigo sem recursos ---

func test_ensure_resources_fills_student_saved_without_them() -> void:
	var s := StudentData.new()
	s.student_class_id = &"espadachim"
	assert_bool(StudentProgression.ensure_resources(s)).is_true()
	assert_int(s.vida.max_value).is_equal(24)
	assert_int(s.vida.current_value).is_equal(24)
	assert_int(s.vigor.current_value).is_equal(30)
	assert_int(s.energia.current_value).is_equal(10)
	assert_str(s.energy_resource_key).is_equal("RESOURCE.KI")


func test_ensure_resources_keeps_existing_resources() -> void:
	var s := StudentFactory.create("Lia", 0, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	s.vida.current_value = 5
	assert_bool(StudentProgression.ensure_resources(s)).is_false()
	assert_int(s.vida.current_value).is_equal(5)
	assert_int(s.vida.max_value).is_equal(18)


func test_ensure_resources_fills_when_only_vigor_is_missing() -> void:
	var s := StudentFactory.create("Lia", 0, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	s.vigor = Stat.new(0)
	assert_bool(StudentProgression.ensure_resources(s)).is_true()
	assert_int(s.vigor.max_value).is_equal(10)
	s.energia = null
	assert_bool(StudentProgression.ensure_resources(s)).is_true()
	assert_int(s.energia.current_value).is_equal(30)


func test_ensure_resources_adds_the_growth_of_the_levels_already_gained() -> void:
	var config := BalanceConfig.current()
	var s := StudentData.new()
	s.student_class_id = &"espadachim"
	s.level = 4
	assert_bool(StudentProgression.ensure_resources(s)).is_true()
	assert_int(s.vida.max_value).is_equal(24 + 3 * config.student_vida_per_level)
	assert_int(s.vida.current_value).is_equal(s.vida.max_value)
	assert_int(s.vigor.max_value).is_equal(30 + 3 * config.student_vigor_per_level)
	assert_int(s.vigor.current_value).is_equal(s.vigor.max_value)
	assert_int(s.energia.max_value).is_equal(10 + 3 * config.student_energy_per_level)
	assert_int(s.energia.current_value).is_equal(s.energia.max_value)


func test_ensure_resources_with_unknown_class_does_nothing() -> void:
	var s := StudentData.new()
	s.student_class_id = &"nao_existe"
	assert_bool(StudentProgression.ensure_resources(s)).is_false()
	assert_int(s.vida.max_value).is_equal(0)


# --- Story 4.5: XP, níveis e cura do aluno ---

func test_xp_for_level_curve() -> void:
	assert_int(StudentProgression.xp_for_level(1)).is_equal(0)
	assert_int(StudentProgression.xp_for_level(2)).is_equal(60)
	assert_int(StudentProgression.xp_for_level(3)).is_equal(180)
	assert_int(StudentProgression.xp_for_level(4)).is_equal(360)
	assert_int(StudentProgression.xp_for_level(15)).is_equal(6300)


func test_add_xp_reaches_level_two_and_gives_points() -> void:
	var s := StudentData.new()
	var result := StudentProgression.add_xp(s, 60, _rng(3))
	assert_int(s.level).is_equal(2)
	assert_int(result["levels"]).is_equal(1)
	assert_int(result["points"]).is_between(1, 4)
	assert_int(s.pending_attribute_points).is_equal(result["points"])


func test_add_xp_below_next_level_does_not_level_up() -> void:
	var s := StudentData.new()
	StudentProgression.add_xp(s, 59, _rng(3))
	assert_int(s.level).is_equal(1)
	assert_int(s.current_xp).is_equal(59)


func test_add_xp_many_levels_at_once() -> void:
	var s := StudentData.new()
	var result := StudentProgression.add_xp(s, 360, _rng(7))
	assert_int(s.level).is_equal(4)
	assert_int(result["levels"]).is_equal(3)
	assert_int(result["points"]).is_between(3, 12)
	assert_int(s.pending_attribute_points).is_equal(result["points"])


func test_add_xp_with_zero_or_negative_changes_nothing() -> void:
	var s := StudentData.new()
	s.current_xp = 10
	assert_dict(StudentProgression.add_xp(s, 0, _rng(1))).is_equal({"levels": 0, "points": 0})
	assert_dict(StudentProgression.add_xp(s, -5, _rng(1))).is_equal({"levels": 0, "points": 0})
	assert_int(s.current_xp).is_equal(10)
	assert_int(s.level).is_equal(1)
	assert_int(s.pending_attribute_points).is_equal(0)


func test_add_xp_with_null_student_is_safe() -> void:
	var result := StudentProgression.add_xp(null, 100, _rng(1))
	assert_dict(result).is_equal({"levels": 0, "points": 0})


func test_add_xp_stops_at_max_level() -> void:
	var s := StudentData.new()
	var result := StudentProgression.add_xp(s, 100000, _rng(2))
	assert_int(s.level).is_equal(15)
	assert_int(s.current_xp).is_equal(6300)
	assert_int(result["levels"]).is_equal(14)
	var again := StudentProgression.add_xp(s, 500, _rng(2))
	assert_dict(again).is_equal({"levels": 0, "points": 0})
	assert_int(s.level).is_equal(15)
	assert_int(s.current_xp).is_equal(6300)


func test_level_up_grows_vida_vigor_and_energia() -> void:
	var s := StudentData.new()
	s.vida = Stat.new(18, 5)
	s.vigor = Stat.new(10)
	s.energia = Stat.new(8)
	StudentProgression.level_up(s, _rng(1))
	assert_int(s.vida.max_value).is_equal(20)
	assert_int(s.vida.current_value).is_equal(7)
	assert_int(s.vigor.max_value).is_equal(11)
	assert_int(s.vigor.current_value).is_equal(11)
	assert_int(s.energia.max_value).is_equal(9)
	assert_int(s.energia.current_value).is_equal(9)


func test_floor_xp_raises_current_to_the_level_floor() -> void:
	var s := StudentData.new()
	s.level = 3
	s.current_xp = 0
	assert_bool(StudentProgression.floor_xp(s)).is_true()
	assert_int(s.current_xp).is_equal(180)
	assert_int(s.level).is_equal(3)


func test_floor_xp_does_nothing_when_xp_is_enough() -> void:
	var s := StudentData.new()
	s.current_xp = 10
	assert_bool(StudentProgression.floor_xp(s)).is_false()
	assert_int(s.current_xp).is_equal(10)
	assert_bool(StudentProgression.floor_xp(null)).is_false()


func test_restore_fills_resources_keeping_max() -> void:
	var s := StudentData.new()
	s.vida = Stat.new(20, 3)
	s.vigor = Stat.new(10, 0)
	s.energia = Stat.new(8, 2)
	StudentProgression.restore(s)
	assert_int(s.vida.max_value).is_equal(20)
	assert_int(s.vida.current_value).is_equal(20)
	assert_int(s.vigor.max_value).is_equal(10)
	assert_int(s.vigor.current_value).is_equal(10)
	assert_int(s.energia.max_value).is_equal(8)
	assert_int(s.energia.current_value).is_equal(8)


func test_restore_null_is_safe() -> void:
	StudentProgression.restore(null)
	assert_bool(true).is_true()