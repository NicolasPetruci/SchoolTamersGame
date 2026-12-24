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


func test_progression_values_story_3_5() -> void:
	var b := BalanceConfig.current()
	assert_int(b.creature_xp_curve_factor).is_equal(50)
	assert_int(b.enemy_xp_level_factor).is_equal(100)
	assert_int(b.creature_vida_per_level).is_equal(2)
	assert_int(b.creature_vigor_per_level).is_equal(1)


func test_matchmaking_values_story_8_2() -> void:
	var b := BalanceConfig.current()
	assert_float(b.matchmaking_search_interval_sec).is_equal(5.0)
	assert_float(b.matchmaking_widen_after_sec).is_equal(20.0)
	assert_float(b.matchmaking_retry_room_sec).is_equal(30.0)


func test_current_is_cached() -> void:
	assert_object(BalanceConfig.current()).is_same(BalanceConfig.current())


# --- Sinergia espécie × classe (Story 2.7, FR22) ---

func _config(table: Dictionary) -> BalanceConfig:
	var c := BalanceConfig.new()
	c.species_class_synergy = table
	return c


func test_synergy_known_row() -> void:
	var c := _config({&"dragao": {&"mago": 3, &"curandeiro": 0}})
	assert_int(c.synergy_bonus(&"dragao", &"mago")).is_equal(3)
	assert_int(c.synergy_bonus(&"dragao", &"curandeiro")).is_equal(0)


func test_synergy_unknown_or_empty_ids_give_zero() -> void:
	var c := _config({&"dragao": {&"mago": 3}})
	assert_int(c.synergy_bonus(&"slime", &"mago")).is_equal(0)
	assert_int(c.synergy_bonus(&"dragao", &"defensor")).is_equal(0)
	assert_int(c.synergy_bonus(&"", &"mago")).is_equal(0)
	assert_int(c.synergy_bonus(&"dragao", &"")).is_equal(0)


func test_synergy_out_of_range_is_clamped() -> void:
	var c := _config({&"a": {&"mago": 5, &"defensor": -1}})
	assert_int(c.synergy_bonus(&"a", &"mago")).is_equal(BalanceConfig.SYNERGY_MAX)
	assert_int(c.synergy_bonus(&"a", &"defensor")).is_equal(BalanceConfig.SYNERGY_MIN)


func test_synergy_bad_row_gives_zero() -> void:
	var c := _config({&"a": 3})
	assert_int(c.synergy_bonus(&"a", &"mago")).is_equal(0)


func test_balance_tres_has_dragon_synergy_row() -> void:
	## O padrão do script tem a mesma linha: conferir que ela está escrita no
	## .tres, que é a fonte da verdade.
	var text := FileAccess.get_file_as_string(BalanceConfig.DEFAULT_PATH)
	assert_str(text).contains("species_class_synergy")
	assert_str(text).contains("&\"dragao_do_fim_filhote\"")
	var b := BalanceConfig.current()
	assert_int(b.synergy_bonus(&"dragao_do_fim_filhote", &"mago")).is_equal(3)
	assert_int(b.synergy_bonus(&"dragao_do_fim_filhote", &"espadachim")).is_equal(2)
	assert_int(b.synergy_bonus(&"dragao_do_fim_filhote", &"curandeiro")).is_equal(0)
	assert_int(b.synergy_bonus(&"dragao_do_fim_filhote", &"defensor")).is_equal(1)
	assert_int(b.synergy_bonus(&"slime", &"mago")).is_equal(0)


func test_synergy_accepts_string_keys_from_the_inspector() -> void:
	var c := _config({"dragao": {"mago": 2}})
	assert_int(c.synergy_bonus(&"dragao", &"mago")).is_equal(2)


func test_synergy_non_numeric_value_gives_zero() -> void:
	var c := _config({&"a": {&"mago": [3], &"defensor": "2"}})
	assert_int(c.synergy_bonus(&"a", &"mago")).is_equal(0)
	assert_int(c.synergy_bonus(&"a", &"defensor")).is_equal(0)


func test_synergy_warns_once_per_pair() -> void:
	var c := _config({&"a": {&"mago": 5}})
	c.synergy_bonus(&"a", &"mago")
	c.synergy_bonus(&"a", &"mago")
	assert_int(c._synergy_warned.size()).is_equal(1)
	assert_bool(c._synergy_warned.has("a|mago")).is_true()


## As 4 linhas do GDD M2 (Story 3.1): uma por ovo inicial.
func test_balance_tres_has_all_starter_egg_rows() -> void:
	var gdd := {
		&"dragao_do_fim_filhote": [3, 2, 0, 1],
		&"lobo_negro_do_mar": [0, 3, 1, 2],
		&"serpente_basilisco": [2, 0, 3, 1],
		&"tartaruga_de_cristal": [1, 0, 2, 3],
	}
	var text := FileAccess.get_file_as_string(BalanceConfig.DEFAULT_PATH)
	var b := BalanceConfig.current()
	for species_id in gdd:
		assert_str(text).contains("&\"%s\"" % species_id)
		var values: Array = gdd[species_id]
		var classes := [&"mago", &"espadachim", &"curandeiro", &"defensor"]
		for i in classes.size():
			assert_int(b.synergy_bonus(species_id, classes[i])).override_failure_message("%s x %s" % [species_id, classes[i]]).is_equal(values[i])


## O padrão do script (sem balance.tres) também tem as 4 linhas do GDD.
func test_script_default_has_all_starter_egg_rows() -> void:
	var b := BalanceConfig.new()
	var gdd := {
		&"dragao_do_fim_filhote": [3, 2, 0, 1],
		&"lobo_negro_do_mar": [0, 3, 1, 2],
		&"serpente_basilisco": [2, 0, 3, 1],
		&"tartaruga_de_cristal": [1, 0, 2, 3],
	}
	var classes := [&"mago", &"espadachim", &"curandeiro", &"defensor"]
	for species_id in gdd:
		for i in classes.size():
			assert_int(b.synergy_bonus(species_id, classes[i])).override_failure_message("%s x %s" % [species_id, classes[i]]).is_equal(gdd[species_id][i])


## Story 3.3: preço do adorno no BalanceConfig (a Story 4.9 cobra).
func test_adornment_price_lives_in_balance() -> void:
	assert_int(BalanceConfig.current().adornment_price).is_equal(30)
	assert_str(FileAccess.get_file_as_string(BalanceConfig.DEFAULT_PATH)).contains("adornment_price = 30")
