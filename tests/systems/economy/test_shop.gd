extends GdUnitTestSuite
## Story 4.9: loja do Teo (estoque, preços, compra e recusas) e aluguel pago.

const T := CreatureType.Type

var _inventory_changes := 0


func _count() -> void:
	_inventory_changes += 1


func _player(coins: int = 200) -> PlayerData:
	var data := PlayerData.new()
	Economy.ensure_state(data).coins = coins
	return data


func test_sections_in_order_with_stock() -> void:
	var sections := Shop.sections()
	assert_array(sections.map(func(s: Dictionary) -> String: return s["title_key"])).is_equal(
			["SHOP.SECTION_FOOD", "SHOP.SECTION_DRINKS", "SHOP.SECTION_POTIONS", "SHOP.SECTION_MAPS", "SHOP.SECTION_BASICS"])
	assert_array(sections[0]["item_ids"]).is_equal([&"sanduiche", &"prato_do_dia"])
	assert_array(sections[1]["item_ids"]).is_equal([&"suco_de_frutas", &"cha_gelado"])
	assert_array(sections[2]["item_ids"]).is_equal([&"pocao_pequena", &"pocao_de_vigor", &"pocao_de_energia"])
	assert_array(sections[3]["item_ids"]).is_equal([&"mapa_vila_allegria"])
	assert_array(sections[4]["item_ids"]).is_equal([&"amuleto_draconico", &"entalhe_de_bestas", &"ninho_de_palha_de_golens", &"pena_espiritual"])


func test_prices_come_from_the_balance() -> void:
	assert_int(Shop.price_of(&"sanduiche")).is_equal(8)
	assert_int(Shop.price_of(&"entalhe_de_bestas")).is_equal(30)
	assert_int(Shop.price_of(&"tocha")).is_equal(-1)
	assert_int(Shop.price_of(&"nao_existe")).is_equal(-1)


func test_the_new_items_restore_what_they_say() -> void:
	var expected := {
		&"sanduiche": [HealingItemData.Target.VIDA, 10], &"prato_do_dia": [HealingItemData.Target.VIDA, 20],
		&"suco_de_frutas": [HealingItemData.Target.VIGOR, 6], &"cha_gelado": [HealingItemData.Target.VIGOR, 12],
		&"pocao_de_vigor": [HealingItemData.Target.VIGOR, 20], &"pocao_de_energia": [HealingItemData.Target.ENERGIA, 12],
		&"pocao_pequena": [HealingItemData.Target.VIDA, 20],
	}
	for id: StringName in expected:
		var item := ContentDB.item(id) as HealingItemData
		assert_int(item.target).is_equal(expected[id][0])
		assert_int(item.effect.effect_type).is_equal(EffectData.EffectType.CURA)
		assert_bool(item.effect.uses_dice).is_true()
		assert_int(item.effect.magnitude).is_equal(expected[id][1])
		assert_int(item.max_stack).is_equal(10)
	assert_int(ContentDB.item(&"mapa_vila_allegria").max_stack).is_equal(1)
	assert_bool(ContentDB.item(&"mapa_vila_allegria") is KeyItemData).is_true()


func test_buy_spends_and_gives_one_unit() -> void:
	var data := _player()
	_inventory_changes = 0
	GameEvents.inventory_changed.connect(_count)
	assert_str(Shop.buy(data, &"suco_de_frutas")).is_empty()
	GameEvents.inventory_changed.disconnect(_count)
	assert_int(data.economy.coins).is_equal(192)
	assert_int(data.inventory.count_of(ContentDB.item(&"suco_de_frutas"))).is_equal(1)
	assert_int(_inventory_changes).is_equal(1)


func test_refusals_change_nothing() -> void:
	var data := _player(7)
	assert_str(Shop.buy(data, &"sanduiche")).is_equal(Shop.ERR_NO_COINS)
	assert_int(Shop.missing_coins(data, &"sanduiche")).is_equal(1)
	data.economy.coins = 100
	data.inventory.add_item(ContentDB.item(&"mapa_vila_allegria"))
	assert_str(Shop.buy(data, &"mapa_vila_allegria")).is_equal(Shop.ERR_OWNED)
	data.inventory.add_item(ContentDB.item(&"sanduiche"), 10)
	assert_str(Shop.buy(data, &"sanduiche")).is_equal(Shop.ERR_STACK_FULL)
	assert_str(Shop.buy(data, &"tocha")).is_equal(Shop.ERR_NOT_SOLD)
	assert_str(Shop.buy(null, &"sanduiche")).is_equal(Shop.ERR_NOT_SOLD)
	assert_int(data.economy.coins).is_equal(100)
	assert_int(data.inventory.count_of(ContentDB.item(&"sanduiche"))).is_equal(10)
	assert_int(data.inventory.count_of(ContentDB.item(&"mapa_vila_allegria"))).is_equal(1)


func test_rent_paid_charges_the_incubator() -> void:
	var data := _player(60)
	assert_str(Hatchery.rent_paid(data, T.BESTAS)).is_empty()
	assert_int(data.economy.coins).is_equal(10)
	assert_array(data.hatchery.rented_incubators).is_equal([T.BESTAS])


func test_rent_paid_refusals_charge_nothing() -> void:
	var data := _player(49)
	assert_str(Hatchery.rent_paid(data, T.BESTAS)).is_equal(Hatchery.ERR_NO_COINS)
	assert_array(data.hatchery.rented_incubators).is_empty()
	data.hatchery.rented_incubators.append(T.BESTAS)
	data.economy.coins = 100
	assert_str(Hatchery.rent_paid(data, T.BESTAS)).is_equal(Hatchery.ERR_ALREADY_RENTED)
	assert_str(Hatchery.rent_paid(data, 11)).is_equal(Hatchery.ERR_BAD_TYPE)
	assert_int(data.economy.coins).is_equal(100)
