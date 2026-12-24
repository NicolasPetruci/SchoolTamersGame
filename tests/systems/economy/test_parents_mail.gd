extends GdUnitTestSuite
## Cartas dos pais (Story 4.10): itens, bilhete, carta do mês, pedido e entrega.

const LetterText := preload("res://scenes/mail/letter_text.gd")

var _previous_locale := ""
var _data: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_data = PlayerData.new()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _count(id: StringName) -> int:
	return _data.inventory.count_of(ContentDB.item(id))


## Leva o calendário à noite do último dia do mês `month`.
func _last_night_of(month: int) -> void:
	_data.calendar.day = month * CalendarRules.DAYS_PER_MONTH
	_data.calendar.period = CalendarState.Period.NOITE


func test_parents_food_restores_what_it_says() -> void:
	for spec in [[&"pao_caseiro", "Pão Caseiro", 6, HealingItemData.Target.VIDA],
			[&"torta_da_mamae", "Torta da Mamãe", 20, HealingItemData.Target.VIDA],
			[&"cha_de_ervas", "Chá de Ervas da Vó", 12, HealingItemData.Target.VIGOR]]:
		var item := ContentDB.item(spec[0]) as HealingItemData
		assert_str(item.item_name).is_equal(spec[1])
		assert_int(item.effect.magnitude).is_equal(spec[2])
		assert_bool(item.effect.uses_dice).is_equal((ContentDB.item(&"sanduiche") as HealingItemData).effect.uses_dice)
		assert_int(item.target).is_equal(spec[3])


func test_there_is_one_adornment_and_one_nest_per_egg_type() -> void:
	assert_array(ParentsMail.type_options()).is_equal([0, 2, 4, 5, 7, 8, 9])
	for type in ParentsMail.type_options():
		var carved := ContentDB.adornment(ParentsMail.resolve_id(ParentsMail.options()[3], type))
		assert_int(carved.kind).is_equal(AdornmentData.Kind.ATRIBUTO)
		assert_int(carved.attribute).is_equal(CombatAttributes.AttributeType.RESISTENCIA)
		assert_int(carved.attribute_bonus).is_equal(1)
		assert_int(carved.creature_type).is_equal(type)
		var nest := ContentDB.adornment(ParentsMail.resolve_id(ParentsMail.options()[4], type))
		assert_int(nest.kind).is_equal(AdornmentData.Kind.CHOCAR)
		assert_int(nest.hatch_days_cut).is_equal(1)
		assert_int(nest.creature_type).is_equal(type)


func test_the_shop_does_not_sell_the_parents_items() -> void:
	var ids: Array[StringName] = [&"pao_caseiro", &"torta_da_mamae", &"cha_de_ervas"]
	for option in [ParentsMail.options()[3], ParentsMail.options()[4]]:
		for type in ParentsMail.type_options():
			ids.append(ParentsMail.resolve_id(option, type))
	for id in ids:
		assert_bool(ContentDB.has_item(id)).is_true()
		assert_int(Shop.price_of(id)).is_equal(-1)


func test_farewell_gives_three_breads_only_once() -> void:
	assert_bool(ParentsMail.deliver_farewell(_data)).is_true()
	assert_bool(ParentsMail.deliver_farewell(_data)).is_false()
	assert_int(_count(&"pao_caseiro")).is_equal(3)
	assert_int(_data.mail.letters.size()).is_equal(1)
	var letter := _data.mail.letters[0]
	assert_str(String(letter.kind)).is_equal("farewell")
	assert_str(LetterText.title(letter)).is_equal("Bilhete dos pais")
	assert_str(LetterText.received(letter)).is_equal("Veio junto: 3 × Pão Caseiro.")
	assert_bool(ParentsMail.asks_for_item(letter)).is_false()


func test_month_turn_brings_the_letter_and_the_coins_once() -> void:
	_last_night_of(1)
	var before := Economy.coins(_data)
	Calendar.advance_period(_data)
	assert_int(_data.calendar.day).is_equal(29)
	assert_int(_data.mail.letters.size()).is_equal(1)
	assert_int(_data.mail.letters[0].month).is_equal(1)
	assert_int(_data.mail.letters[0].coins).is_equal(50)
	assert_int(Economy.coins(_data)).is_equal(before + BalanceConfig.current().monthly_allowance + 50)
	## A carta não entra no aviso da mesada.
	assert_int(_data.economy.allowance_notice).is_equal(BalanceConfig.current().monthly_allowance)
	assert_bool(ParentsMail.on_month_ended(_data, 1)).is_false()
	assert_int(_data.mail.letters.size()).is_equal(1)
	assert_int(Economy.coins(_data)).is_equal(before + BalanceConfig.current().monthly_allowance + 50)


func test_no_letter_inside_the_month() -> void:
	_data.calendar.day = 10
	Calendar.advance_to_next_day(_data)
	assert_array(_data.mail.letters).is_empty()


func test_only_even_months_ask() -> void:
	for month in [1, 2, 3, 4]:
		ParentsMail.on_month_ended(_data, month)
	var asks := _data.mail.letters.map(func(l: LetterState) -> bool: return ParentsMail.asks_for_item(l))
	assert_array(asks).is_equal([false, true, false, true])
	assert_str(LetterText.body(_data.mail.letters[1])).contains("Peça uma")
	assert_str(LetterText.body(_data.mail.letters[0])).not_contains("Peça uma")


func test_the_monthly_messages_rotate() -> void:
	for month in [1, 3, 5, 7]:
		ParentsMail.on_month_ended(_data, month)
	var bodies := _data.mail.letters.map(func(l: LetterState) -> String: return LetterText.body(l))
	assert_str(bodies[0]).is_not_equal(bodies[1])
	assert_str(bodies[1]).is_not_equal(bodies[2])
	assert_str(bodies[0]).is_equal(bodies[3])
	for body: String in bodies:
		assert_str(body).starts_with("Meu bem,")


func test_requested_item_comes_with_the_next_letter_once() -> void:
	ParentsMail.on_month_ended(_data, 2)
	var asking := _data.mail.letters[0]
	assert_bool(ParentsMail.answer(asking, &"torta_da_mamae")).is_true()
	assert_int(_count(&"torta_da_mamae")).is_equal(0)
	ParentsMail.on_month_ended(_data, 3)
	assert_int(_count(&"torta_da_mamae")).is_equal(1)
	assert_str(LetterText.received(_data.mail.letters[1])).is_equal("Vieram 50 moedas.\nVeio junto: 1 × Torta da Mamãe.")
	assert_str(LetterText.requested(asking)).is_equal("Você pediu: Torta da Mamãe.")
	ParentsMail.on_month_ended(_data, 3)
	ParentsMail.on_month_ended(_data, 4)
	assert_int(_count(&"torta_da_mamae")).is_equal(1)


func test_asking_for_nothing_brings_nothing() -> void:
	ParentsMail.on_month_ended(_data, 2)
	assert_bool(ParentsMail.answer(_data.mail.letters[0], &"")).is_true()
	ParentsMail.on_month_ended(_data, 3)
	assert_str(String(_data.mail.letters[1].gift_id)).is_equal("")
	assert_int(_data.inventory.general_items.size() + _data.inventory.healing_items.size()).is_equal(0)
	assert_str(LetterText.requested(_data.mail.letters[0])).is_equal("Você disse que não precisava de nada.")


func test_answer_refuses_what_is_not_offered() -> void:
	ParentsMail.on_month_ended(_data, 1)
	ParentsMail.on_month_ended(_data, 2)
	assert_bool(ParentsMail.answer(_data.mail.letters[0], &"pao_caseiro")).is_false()
	var asking := _data.mail.letters[1]
	assert_bool(ParentsMail.answer(asking, &"tocha")).is_false()
	assert_bool(ParentsMail.answer(asking, &"adorno_entalhado")).is_false()
	assert_bool(asking.request_answered).is_false()
	assert_bool(ParentsMail.answer(asking, &"ninho_trancado_golens")).is_true()
	assert_bool(ParentsMail.answer(asking, &"pao_caseiro")).is_false()
	assert_str(String(asking.request_id)).is_equal("ninho_trancado_golens")
	assert_str(String(ParentsMail.resolve_id(ParentsMail.options()[3], 6))).is_equal("")


func test_unread_letters_come_in_order_and_asking_needs_an_answer() -> void:
	ParentsMail.deliver_farewell(_data)
	ParentsMail.on_month_ended(_data, 1)
	ParentsMail.on_month_ended(_data, 2)
	for expected in [0, 1]:
		var letter := ParentsMail.next_unread(_data)
		assert_int(letter.month).is_equal(expected)
		assert_bool(ParentsMail.mark_read(letter)).is_true()
	var asking := ParentsMail.next_unread(_data)
	assert_bool(ParentsMail.mark_read(asking)).is_false()
	ParentsMail.answer(asking, &"")
	assert_bool(ParentsMail.mark_read(asking)).is_true()
	assert_object(ParentsMail.next_unread(_data)).is_null()
