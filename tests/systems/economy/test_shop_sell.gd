extends GdUnitTestSuite
## Story 9.11: a regra da venda (preço, recusas, atomicidade e sem lucro).

const TEO := &"teo_malaquias"

var _coin_signals := 0
var _bag_signals := 0


func _on_coins(_total: int) -> void:
	_coin_signals += 1


func _on_bag() -> void:
	_bag_signals += 1


func _player(coins: int = 100) -> PlayerData:
	var data := PlayerData.new()
	Economy.ensure_state(data).coins = coins
	return data


## Com o serviço do preço de amigo (nível 2 com o Teo).
func _friend(data: PlayerData) -> PlayerData:
	Friendship.meet(TEO, data)
	data.friendship.npcs[TEO].level = 2
	assert_bool(Friendship.has_service(FriendshipRules.SERVICE_SHOP_DISCOUNT, data)).is_true()
	return data


func _give(data: PlayerData, id: StringName, amount: int = 1) -> void:
	data.inventory.add_item(ContentDB.item(id), amount)


func _stocks() -> Array:
	var stocks: Array = [null]
	for region in ContentDB.regions():
		if region.shop != null:
			stocks.append(region.shop)
	return stocks


func test_price_is_half_rounded_down() -> void:
	var data := _player()
	assert_float(BalanceConfig.current().sell_price_factor).is_equal(0.5)
	assert_int(Shop.sell_price(data, &"sanduiche")).is_equal(4)
	assert_int(Shop.sell_price(data, &"pocao_de_energia")).is_equal(12)
	assert_int(Shop.sell_price(data, &"agua_de_coco")).is_equal(7)
	assert_int(Shop.sell_price(data, &"arpao_de_pesca")).is_equal(45)
	assert_int(Shop.sell_price(data, &"amuleto_draconico")).is_equal(15)
	assert_int(Shop.sell_price(data, &"mapa_vila_allegria")).is_equal(-1)
	assert_int(Shop.sell_price(data, &"pao_caseiro")).is_equal(-1)
	assert_int(Shop.sell_price(data, &"nao_existe")).is_equal(-1)
	## O preço de amigo não castiga quem vende.
	_friend(data)
	assert_int(Shop.sell_price(data, &"sanduiche")).is_equal(4)


func test_no_item_ever_profits_in_any_shop() -> void:
	var ids: Array[StringName] = ContentDB.item_ids()
	ids.append_array(ContentDB.adornment_ids())
	var checked := 0
	for data: PlayerData in [_player(), _friend(_player())]:
		for id in ids:
			var sale := Shop.sell_price(data, id)
			for stock in _stocks():
				var buy := Shop.final_price(data, id, stock)
				if buy > 0 and sale > 0:
					assert_int(sale).override_failure_message("%s: vende %d, compra %d" % [id, sale, buy]) \
							.is_less(buy)
					checked += 1
	assert_int(checked).is_greater(30)
	## O desconto de um jogador nunca deixa a venda de outro acima da compra dele.
	var friend := _friend(_player())
	for id in ids:
		for stock in _stocks():
			var buy := Shop.final_price(friend, id, stock)
			if buy > 0:
				assert_int(Shop.sell_price(_player(), id)).is_less(buy)


func test_selling_moves_bag_and_coins_together_once() -> void:
	var data := _player()
	_give(data, &"sanduiche", 5)
	_coin_signals = 0
	_bag_signals = 0
	GameEvents.coins_changed.connect(_on_coins)
	GameEvents.inventory_changed.connect(_on_bag)
	assert_str(Shop.sell(data, &"sanduiche", 3)).is_empty()
	GameEvents.coins_changed.disconnect(_on_coins)
	GameEvents.inventory_changed.disconnect(_on_bag)
	assert_int(data.economy.coins).is_equal(112)
	assert_int(Shop.owned(data, &"sanduiche")).is_equal(2)
	assert_int(_coin_signals).is_equal(1)
	assert_int(_bag_signals).is_equal(1)
	assert_str(Shop.sell(data, &"sanduiche", 2)).is_empty()
	assert_array(data.inventory.healing_items).is_empty()
	assert_str(Shop.sell(data, &"sanduiche")).is_equal(Shop.ERR_SELL_AMOUNT)
	assert_int(data.economy.coins).is_equal(120)


func test_refusals_change_nothing() -> void:
	var data := _player()
	_give(data, &"sanduiche", 2)
	_give(data, &"mapa_vila_allegria")
	_give(data, &"pao_caseiro")
	assert_str(Shop.sell(data, &"mapa_vila_allegria")).is_equal(Shop.ERR_SELL_KEY)
	assert_str(Shop.sell(data, &"pao_caseiro")).is_equal(Shop.ERR_SELL_NO_PRICE)
	assert_str(Shop.sell(data, &"sanduiche", 3)).is_equal(Shop.ERR_SELL_AMOUNT)
	assert_str(Shop.sell(data, &"sanduiche", 0)).is_equal(Shop.ERR_SELL_AMOUNT)
	assert_str(Shop.sell(data, &"sanduiche", -1)).is_equal(Shop.ERR_SELL_AMOUNT)
	assert_str(Shop.sell(null, &"sanduiche")).is_equal(Shop.ERR_SELL_AMOUNT)
	assert_int(data.economy.coins).is_equal(100)
	assert_int(Shop.owned(data, &"sanduiche")).is_equal(2)
	assert_int(Shop.owned(data, &"mapa_vila_allegria")).is_equal(1)
	assert_int(Shop.owned(data, &"pao_caseiro")).is_equal(1)


func test_only_the_equipped_unit_stays() -> void:
	var data := _player()
	data.student = StudentData.new()
	_give(data, &"colar_de_buzios", 2)
	assert_str(EquipmentService.equip(data, data.student, &"accessory_1", &"colar_de_buzios")).is_empty()
	assert_dict(Shop.equipped_items(data)).is_equal({&"colar_de_buzios": 1})
	assert_int(Shop.sellable_count(data, &"colar_de_buzios")).is_equal(1)
	assert_str(Shop.sell(data, &"colar_de_buzios")).is_empty()
	assert_str(Shop.sell(data, &"colar_de_buzios")).is_equal(Shop.ERR_SELL_AMOUNT)
	assert_object(EquipmentService.equipped(data.student, &"accessory_1")).is_not_null()


func test_an_active_delivery_keeps_what_it_asks() -> void:
	var data := _player()
	var quest := ContentDB.quest(&"pescador_sede")
	_give(data, quest.item_id, 5)
	assert_int(Shop.sellable_count(data, quest.item_id)).is_equal(5)
	var entry := QuestState.new()
	entry.state = QuestState.State.ACTIVE
	data.quests[quest.id] = entry
	assert_int(Shop.sellable_count(data, quest.item_id)).is_equal(2)
	assert_str(Shop.sell(data, quest.item_id, 3)).is_equal(Shop.ERR_SELL_MISSION)
	assert_str(Shop.sell(data, quest.item_id, 2)).is_empty()
	assert_str(Shop.sell(data, quest.item_id)).is_equal(Shop.ERR_SELL_MISSION)
	entry.state = QuestState.State.COMPLETED
	assert_int(Shop.sellable_count(data, quest.item_id)).is_equal(3)


func test_an_active_gift_mission_keeps_what_it_asks() -> void:
	var data := _player()
	var npc := ContentDB.npc(&"tessalia_ceres")
	var mission := npc.mission_at(1)
	assert_int(mission.kind).is_equal(Friendship.MissionScript.Kind.PRESENTE)
	Friendship.meet(npc.id, data)
	var entry: NpcFriendshipState = data.friendship.npcs[npc.id]
	entry.level = 1
	entry.points = BalanceConfig.current().friendship_thresholds[0]
	assert_bool(Friendship.start_mission(npc, data)).is_true()
	_give(data, mission.item_id, mission.amount + 1)
	assert_int(Shop.reserved(data, mission.item_id)).is_equal(mission.amount)
	assert_int(Shop.sellable_count(data, mission.item_id)).is_equal(1)


func test_sale_is_kept_by_the_save() -> void:
	var data := _player()
	_give(data, &"sanduiche", 3)
	Shop.sell(data, &"sanduiche", 2)
	var back := SaveSerializer.player_from_dict(JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(data))))
	assert_int(back.economy.coins).is_equal(108)
	assert_int(Shop.owned(back, &"sanduiche")).is_equal(1)
