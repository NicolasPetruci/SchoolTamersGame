extends GdUnitTestSuite
## Story 8.6: a conta de uma partida, a promoção, o número do leaderboard e a
## conferência das rolagens do host.


func _state(league: StringName, points: int, streak: int) -> RankedState:
	var state := RankedState.new()
	state.league = league
	state.points = points
	state.streak = streak
	return state


func test_config_values() -> void:
	var config := BalanceConfig.current()
	assert_int(config.pvp_win_die).is_equal(10)
	assert_int(config.pvp_loss_die).is_equal(20)
	assert_int(config.pvp_promotion_points).is_equal(100)
	assert_int(config.pvp_promotion_streak).is_equal(3)


func test_win_adds_the_roll_and_the_streak_with_this_victory() -> void:
	var state := _state(&"ferro", 42, 1)
	var result := RankedRules.apply_result(state, true, 7)
	assert_int(result.streak_bonus).is_equal(2)
	assert_int(result.change).is_equal(9)
	assert_int(result.after.points).is_equal(51)
	assert_int(result.after.streak).is_equal(2)
	assert_int(result.sides).is_equal(10)
	assert_bool(result.promoted).is_false()
	## O estado recebido não muda.
	assert_int(state.points).is_equal(42)


func test_first_win_is_plus_one_and_the_bonus_has_no_ceiling() -> void:
	assert_int(RankedRules.apply_result(_state(&"ferro", 0, 0), true, 1).change).is_equal(2)
	assert_int(RankedRules.apply_result(_state(&"infinito", 0, 40), true, 10).change).is_equal(51)


func test_loss_takes_the_roll_resets_the_streak_and_keeps_the_league() -> void:
	var result := RankedRules.apply_result(_state(&"ouro", 30, 5), false, 14)
	assert_int(result.change).is_equal(-14)
	assert_int(result.after.points).is_equal(16)
	assert_int(result.after.streak).is_equal(0)
	assert_str(String(result.after.league)).is_equal("ouro")
	assert_int(result.sides).is_equal(20)


func test_loss_stops_at_zero() -> void:
	var result := RankedRules.apply_result(_state(&"prata", 5, 0), false, 20)
	assert_int(result.after.points).is_equal(0)
	assert_int(result.change).is_equal(-5)
	assert_str(String(result.after.league)).is_equal("prata")


func test_promotion_needs_points_and_streak_and_keeps_the_excess() -> void:
	var result := RankedRules.apply_result(_state(&"ferro", 97, 2), true, 7)
	assert_bool(result.promoted).is_true()
	assert_int(result.points).is_equal(107)
	assert_int(result.after.points).is_equal(7)
	assert_str(String(result.after.league)).is_equal("prata")
	assert_int(result.after.streak).is_equal(3)


func test_hundred_points_without_the_streak_waits_for_it() -> void:
	var first := RankedRules.apply_result(_state(&"ferro", 99, 0), true, 5)
	assert_bool(first.promoted).is_false()
	assert_int(first.after.points).is_equal(105)
	var second := RankedRules.apply_result(first.after, true, 5)
	assert_bool(second.promoted).is_false()
	var third := RankedRules.apply_result(second.after, true, 5)
	assert_bool(third.promoted).is_true()
	assert_int(third.after.points).is_equal(105 + 7 + 8 - 100)


func test_streak_without_hundred_points_does_not_promote() -> void:
	var result := RankedRules.apply_result(_state(&"ferro", 10, 8), true, 10)
	assert_bool(result.promoted).is_false()
	assert_str(String(result.after.league)).is_equal("ferro")


func test_one_promotion_per_match() -> void:
	var result := RankedRules.apply_result(_state(&"ferro", 250, 5), true, 1)
	assert_str(String(result.after.league)).is_equal("prata")
	assert_int(result.after.points).is_equal(157)


func test_top_league_only_piles_up_points() -> void:
	var result := RankedRules.apply_result(_state(&"infinito", 500, 9), true, 10)
	assert_bool(result.promoted).is_false()
	assert_int(result.after.points).is_equal(520)
	assert_dict(RankedRules.next_league(result.after)).is_empty()


func test_save_ceilings() -> void:
	var result := RankedRules.apply_result(_state(&"infinito", RankedRules.MAX_POINTS - 3, RankedRules.MAX_STREAK), true, 10)
	assert_int(result.after.points).is_equal(RankedRules.MAX_POINTS)
	assert_int(result.after.streak).is_equal(RankedRules.MAX_STREAK)
	assert_int(result.change).is_equal(3)


func test_what_is_missing() -> void:
	var next := RankedRules.next_league(_state(&"ferro", 51, 2))
	assert_str(String(next.league)).is_equal("prata")
	assert_int(next.points).is_equal(49)
	assert_int(next.wins).is_equal(1)


func test_leaderboard_score_keeps_the_league_order() -> void:
	assert_int(RankedRules.score(_state(&"ferro", 42, 0))).is_equal(42)
	assert_int(RankedRules.score(_state(&"ouro", 7, 0))).is_equal(2000007)
	assert_bool(RankedRules.score(_state(&"prata", 0, 0)) > RankedRules.score(_state(&"ferro", RankedRules.MAX_POINTS, 0))).is_true()


func test_pending_upload_is_an_optional_key() -> void:
	var state := _state(&"ouro", 1, 1)
	assert_dict(RankedRules.to_dict(state)).not_contains_keys(["pending_upload"])
	state.upload_pending = true
	assert_bool(RankedRules.from_dict(RankedRules.to_dict(state)).upload_pending).is_true()
	assert_bool(RankedRules.from_dict({"pending_upload": "sim"}).upload_pending).is_false()


func test_rolls_of_the_host_are_checked() -> void:
	assert_array(RankedRules.read_rolls({"winner": 1, "rolls": [20, 10]}, 1)).is_equal([20, 10])
	## Vencedor que não é o da luta, faixa do dado e tipos.
	for raw: Variant in [{"winner": 0, "rolls": [5, 5]}, {"winner": 1, "rolls": [21, 5]}, {"winner": 1, "rolls": [5, 11]},
			{"winner": 1, "rolls": [0, 5]}, {"winner": 1, "rolls": [5, 5.0]}, {"winner": 1, "rolls": [5, "5"]},
			{"winner": 1, "rolls": [5]}, {"winner": 1, "rolls": [5, 5, 5]}, {"winner": 1.0, "rolls": [5, 5]},
			{"winner": 1}, "lixo", null]:
		assert_array(RankedRules.read_rolls(raw, 1)).is_empty()
	assert_array(RankedRules.read_rolls({"winner": -1, "rolls": [5, 5]}, -1)).is_empty()


func test_desertion_takes_the_points_and_the_streak_without_touching_the_league() -> void:
	assert_int(BalanceConfig.current().pvp_desertion_penalty).is_equal(20)
	var state := _state(&"ouro", 42, 3)
	state.open_match = true
	var penalty := RankedRules.apply_desertion(state)
	assert_int(penalty.lost).is_equal(20)
	assert_int(penalty.after.points).is_equal(22)
	assert_int(penalty.after.streak).is_equal(0)
	assert_str(String(penalty.after.league)).is_equal("ouro")
	assert_bool(penalty.after.open_match).is_false()
	assert_bool(penalty.after.upload_pending).is_true()
	## O estado recebido não muda.
	assert_int(state.points).is_equal(42)
	assert_bool(state.open_match).is_true()


func test_desertion_stops_at_zero() -> void:
	assert_int(RankedRules.apply_desertion(_state(&"ferro", 7, 0)).lost).is_equal(7)
	var penalty := RankedRules.apply_desertion(_state(&"ferro", 0, 1))
	assert_int(penalty.lost).is_equal(0)
	assert_int(penalty.after.points).is_equal(0)


func test_open_match_is_saved_only_when_open_and_the_result_closes_it() -> void:
	var state := _state(&"ferro", 10, 0)
	assert_dict(RankedRules.to_dict(state)).not_contains_keys(["open_match"])
	state.open_match = true
	assert_bool(RankedRules.from_dict(RankedRules.to_dict(state)).open_match).is_true()
	assert_bool(RankedRules.from_dict({"open_match": "sim"}).open_match).is_false()
	assert_bool(RankedRules.apply_result(state, true, 3).after.open_match).is_false()
