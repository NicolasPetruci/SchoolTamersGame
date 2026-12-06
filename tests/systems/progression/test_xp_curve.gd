extends GdUnitTestSuite
## Curva de XP das criaturas e XP de vitória (Story 3.5, FR31, A10).
## Chegar ao nível N custa 50·N·(N−1) acumulados; cada inimigo vale 10% de
## (nível × 100).


func _config(factor: int, percent: float = 0.1, enemy_factor: int = 100) -> BalanceConfig:
	var c := BalanceConfig.new()
	c.creature_xp_curve_factor = factor
	c.xp_percent_of_enemy_level = percent
	c.enemy_xp_level_factor = enemy_factor
	return c


func test_total_for_level_follows_the_curve() -> void:
	assert_int(XpCurve.total_for_level(1)).is_equal(0)
	assert_int(XpCurve.total_for_level(2)).is_equal(100)
	assert_int(XpCurve.total_for_level(3)).is_equal(300)
	assert_int(XpCurve.total_for_level(4)).is_equal(600)
	assert_int(XpCurve.total_for_level(5)).is_equal(1000)
	assert_int(XpCurve.total_for_level(30)).is_equal(43500)


func test_level_zero_or_less_costs_nothing() -> void:
	assert_int(XpCurve.total_for_level(0)).is_equal(0)
	assert_int(XpCurve.total_for_level(-3)).is_equal(0)


func test_to_next_level_is_100_times_level() -> void:
	assert_int(XpCurve.to_next_level(1)).is_equal(100)
	assert_int(XpCurve.to_next_level(2)).is_equal(200)
	assert_int(XpCurve.to_next_level(29)).is_equal(2900)


func test_victory_xp_is_ten_times_enemy_level() -> void:
	assert_int(XpCurve.victory_xp(1)).is_equal(10)
	assert_int(XpCurve.victory_xp(7)).is_equal(70)
	assert_int(XpCurve.victory_xp(30)).is_equal(300)


func test_balance_config_changes_the_numbers() -> void:
	var c := _config(10, 0.5, 20)
	assert_int(XpCurve.total_for_level(3, c)).is_equal(60)
	assert_int(XpCurve.to_next_level(3, c)).is_equal(60)
	assert_int(XpCurve.victory_xp(4, c)).is_equal(40)


func test_creature_data_delegates_to_the_curve() -> void:
	assert_int(CreatureData.xp_required_for_level(5)).is_equal(1000)


# --- Save antigo: XP abaixo do piso do nível (Story 3.5) ---

func test_floor_xp_raises_old_save_xp_without_losing_level() -> void:
	var c := CreatureData.new()
	c.level = 5
	c.current_xp = 40
	assert_bool(XpCurve.floor_xp(c)).is_true()
	assert_int(c.current_xp).is_equal(1000)
	assert_int(c.level).is_equal(5)


func test_floor_xp_keeps_xp_already_above_the_floor() -> void:
	var c := CreatureData.new()
	c.level = 2
	c.current_xp = 250
	assert_bool(XpCurve.floor_xp(c)).is_false()
	assert_int(c.current_xp).is_equal(250)
	assert_bool(XpCurve.floor_xp(null)).is_false()


func test_settle_levels_up_an_old_save_that_already_paid_the_level() -> void:
	## Curva velha pedia 200 para o Nv 2; a nova pede 100 (revisão da 3.5).
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar")
	c.current_xp = 150
	var vida_max := c.vida.max_value
	assert_int(XpCurve.settle(c)).is_equal(1)
	assert_int(c.level).is_equal(2)
	assert_int(c.current_xp).is_equal(150)
	assert_int(c.vida.max_value).is_equal(vida_max + 2)


func test_settle_raises_xp_to_the_floor_without_new_levels() -> void:
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar", 5)
	c.current_xp = 40
	assert_int(XpCurve.settle(c)).is_equal(0)
	assert_int(c.level).is_equal(5)
	assert_int(c.current_xp).is_equal(1000)
	assert_int(XpCurve.settle(null)).is_equal(0)
