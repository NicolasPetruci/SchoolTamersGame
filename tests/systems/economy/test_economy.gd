extends GdUnitTestSuite
## Story 4.9: estado das moedas, autoload Economy, mesada na virada do mês e save.

const P := CalendarState.Period

var _saved_player: PlayerData
var _totals: Array[int] = []
var _order: Array[String] = []


func before_test() -> void:
	_saved_player = GameState.player
	GameState.player = null
	_totals = []
	_order = []
	GameEvents.coins_changed.connect(_on_coins_changed)
	GameEvents.day_advanced.connect(_on_day_advanced)


func after_test() -> void:
	GameEvents.coins_changed.disconnect(_on_coins_changed)
	GameEvents.day_advanced.disconnect(_on_day_advanced)
	GameState.player = _saved_player


func _on_coins_changed(total: int) -> void:
	_totals.append(total)
	_order.append("coins")


func _on_day_advanced(_day: int) -> void:
	_order.append("day")


func _player(day: int = 1, period: int = P.MANHA) -> PlayerData:
	var data := PlayerData.new()
	data.calendar.day = day
	data.calendar.period = period
	data.calendar.schedule_week = CalendarRules.week_of(day)
	return data


func test_balance_values_live_in_the_tres() -> void:
	var config := BalanceConfig.current()
	assert_int(config.starting_coins).is_equal(200)
	assert_int(config.monthly_allowance).is_equal(200)
	assert_array(config.shop_prices.keys()).is_equal([&"sanduiche", &"prato_do_dia", &"suco_de_frutas", &"cha_gelado", &"pocao_pequena", &"pocao_de_vigor", &"pocao_de_energia", &"mapa_vila_allegria"])
	assert_array(config.shop_prices.values()).is_equal([8, 18, 8, 18, 20, 20, 25, 10])
	assert_array(config.shop_adornments).is_equal([&"amuleto_draconico", &"entalhe_de_bestas", &"ninho_de_palha_de_golens", &"pena_espiritual"])
	var text := FileAccess.get_file_as_string(BalanceConfig.DEFAULT_PATH)
	for key in ["starting_coins = 200", "monthly_allowance = 200", "shop_prices = {", "shop_categories = {", "shop_adornments = "]:
		assert_str(text).contains(key)


func test_ensure_state_starts_with_the_balance_coins_once() -> void:
	var data := _player()
	assert_object(data.economy).is_null()
	assert_int(Economy.coins(data)).is_equal(200)
	data.economy.coins = 7
	assert_int(Economy.ensure_state(data).coins).is_equal(7)


func test_add_spend_and_can_afford_refuse_non_positive_and_never_go_negative() -> void:
	var data := _player()
	assert_bool(Economy.add_coins(10, data)).is_true()
	assert_bool(Economy.spend(210, data)).is_true()
	assert_int(Economy.coins(data)).is_equal(0)
	assert_bool(Economy.spend(1, data)).is_false()
	assert_bool(Economy.can_afford(1, data)).is_false()
	for amount in [0, -5]:
		assert_bool(Economy.add_coins(amount, data)).is_false()
		assert_bool(Economy.spend(amount, data)).is_false()
		assert_bool(Economy.can_afford(amount, data)).is_false()
	assert_int(Economy.coins(data)).is_equal(0)
	assert_array(_totals).is_equal([210, 0])


func test_uses_the_game_player_when_data_is_omitted_and_ignores_no_player() -> void:
	assert_int(Economy.coins()).is_equal(0)
	assert_bool(Economy.add_coins(5)).is_false()
	assert_bool(Economy.spend(5)).is_false()
	Economy.pay_allowance()
	assert_array(_totals).is_empty()
	GameState.player = _player()
	assert_bool(Economy.add_coins(5)).is_true()
	assert_int(GameState.player.economy.coins).is_equal(205)


func test_pay_allowance_credits_and_accumulates_the_notice() -> void:
	var data := _player()
	Economy.pay_allowance(data)
	Economy.pay_allowance(data)
	assert_int(data.economy.coins).is_equal(600)
	assert_int(data.economy.allowance_notice).is_equal(400)


func test_month_turn_pays_once_before_day_advanced() -> void:
	var data := _player(28, P.NOITE)
	Economy.ensure_state(data)
	Calendar.advance_period(data)
	assert_int(data.calendar.day).is_equal(29)
	## 200 de saldo + 200 de mesada + 50 da carta dos pais (Story 4.10).
	assert_int(data.economy.coins).is_equal(450)
	assert_int(data.economy.allowance_notice).is_equal(200)
	assert_array(_order).is_equal(["coins", "coins", "day"])
	Calendar.advance_to_next_day(data)
	assert_int(data.economy.coins).is_equal(450)


func test_day_turn_inside_the_month_pays_nothing() -> void:
	var data := _player(27, P.NOITE)
	Calendar.advance_period(data)
	assert_array(_totals).is_empty()


func test_month_turn_on_the_way_back_from_the_region_pays() -> void:
	var data := _player(28, P.NOITE)
	Economy.ensure_state(data)
	Exploration.come_back(data)
	assert_int(data.calendar.day).is_equal(29)
	## Com os 50 da carta dos pais (Story 4.10).
	assert_int(data.economy.coins).is_equal(450)


func test_save_keeps_coins_and_pending_notice() -> void:
	var data := _player()
	Economy.pay_allowance(data)
	var text := JSON.stringify(SaveSerializer.player_to_dict(data))
	var loaded := SaveSerializer.player_from_dict(JSON.parse_string(text))
	assert_int(loaded.economy.coins).is_equal(400)
	assert_int(loaded.economy.allowance_notice).is_equal(200)


func test_old_save_opens_with_starting_coins_and_bad_values_are_clamped() -> void:
	var old := SaveSerializer.player_to_dict(_player())
	old.erase("economy")
	var loaded := SaveSerializer.player_from_dict(old)
	assert_int(loaded.economy.coins).is_equal(200)
	assert_int(loaded.economy.allowance_notice).is_equal(0)
	for raw: Variant in [null, "x", [], {"coins": "muitas", "allowance_notice": null}]:
		old["economy"] = raw
		assert_int(SaveSerializer.player_from_dict(old).economy.coins).is_equal(200)
	## Saldo negativo é dívida (Story 6.4) e fica.
	old["economy"] = {"coins": -30, "allowance_notice": -1}
	loaded = SaveSerializer.player_from_dict(old)
	assert_int(loaded.economy.coins).is_equal(-30)
	assert_int(loaded.economy.allowance_notice).is_equal(0)
