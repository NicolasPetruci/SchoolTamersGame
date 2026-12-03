extends GdUnitTestSuite
## Garante que o BalanceConfig nasce com os MESMOS valores das constantes que
## ele substituiu (Story 1.1 não pode mudar comportamento de jogo) e que o
## jogo lê o recurso de verdade, não o fallback.


func test_default_resource_exists_and_loads_as_balance_config() -> void:
	assert_bool(ResourceLoader.exists(BalanceConfig.DEFAULT_PATH)).is_true()
	var res := load(BalanceConfig.DEFAULT_PATH)
	assert_bool(res is BalanceConfig).is_true()


func test_current_returns_the_resource_not_the_fallback() -> void:
	assert_str(BalanceConfig.current().resource_path).is_equal(BalanceConfig.DEFAULT_PATH)


func test_values_match_previous_constants() -> void:
	var b := BalanceConfig.current()
	assert_int(b.effect_duration_turns).is_equal(3)
	assert_int(b.arena_min_width).is_equal(7)
	assert_int(b.arena_max_width).is_equal(20)
	assert_int(b.arena_min_height).is_equal(5)
	assert_int(b.arena_max_height).is_equal(20)
	assert_int(b.arena_max_corner_cut).is_equal(4)
	assert_float(b.arena_hole_ratio).is_equal_approx(0.14, 0.0001)
	assert_int(b.rock_height).is_equal(1)
	assert_int(b.min_obstacles).is_equal(4)
	assert_int(b.max_obstacles).is_equal(7)
	assert_int(b.tree_min_hp).is_equal(1)
	assert_int(b.tree_max_hp).is_equal(5)
	assert_int(b.tree_fall_damage_dice).is_equal(6)
	assert_int(b.bonus_actions_per_combat).is_equal(3)
	assert_float(b.xp_percent_of_enemy_level).is_equal_approx(0.1, 0.0001)
	assert_float(b.category_weakness_multiplier).is_equal_approx(1.5, 0.0001)
	assert_int(b.flee_threshold).is_equal(10)
	assert_float(b.litter_chance).is_equal_approx(0.3, 0.0001)


func test_current_is_cached() -> void:
	assert_object(BalanceConfig.current()).is_same(BalanceConfig.current())
