extends GdUnitTestSuite
## Story 5.5: o equipamento, o estoque da região, a compra de cada tipo, os ovos
## e o save.

const EquipmentScript := preload("res://resources/equipment/equipment_data.gd")
const RegionShopScript := preload("res://resources/region/region_shop_data.gd")
const SHOP_PATH := "res://data/regions/region_1/comercio_vila_allegria.tres"
const EQUIPMENT_BAD := "res://tests/fixtures/content/equipment_bad/"

var _previous_locale := ""
var _sources: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_sources = []


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	if GameEvents.egg_found.is_connected(_on_egg_found):
		GameEvents.egg_found.disconnect(_on_egg_found)


func _on_egg_found(_egg: EggState, source: StringName) -> void:
	_sources.append(source)


func _stock() -> RegionShopScript:
	return load(SHOP_PATH)


func _player(coins: int = 1000) -> PlayerData:
	var data := PlayerData.new()
	Economy.ensure_state(data).coins = coins
	return data


func _equipment(id: StringName) -> EquipmentScript:
	return ContentDB.item(id) as EquipmentScript


# --- Dados ---

func test_the_region_points_to_its_shop() -> void:
	var map: RegionMapData = load("res://data/regions/region_1/litoral.tres")
	assert_object(map.shop).is_same(_stock())


func test_sections_in_order_with_the_eggs_last() -> void:
	var sections := Shop.sections(_stock())
	assert_array(sections.map(func(s: Dictionary) -> String: return s["title_key"])).is_equal(
			["SHOP.SECTION_WEAPONS", "SHOP.SECTION_ARMOR", "SHOP.SECTION_ACCESSORIES", "SHOP.SECTION_ITEMS", "SHOP.SECTION_EGGS"])
	assert_array(sections[0]["item_ids"]).is_equal(
			[&"arpao_de_pesca", &"cajado_de_coral", &"broquel_de_concha", &"garras_de_coral"])
	assert_array(sections[4]["item_ids"]).is_equal([&"litoral_qualquer_1", &"litoral_qualquer_3", &"litoral_qualquer_2"])
	assert_bool(sections[4].get("eggs", false)).is_true()


func test_each_shop_sells_only_its_own_stock() -> void:
	assert_int(Shop.price_of(&"arpao_de_pesca", _stock())).is_equal(90)
	assert_int(Shop.price_of(&"agua_de_coco", _stock())).is_equal(15)
	assert_int(Shop.price_of(&"arpao_de_pesca")).is_equal(-1)
	assert_int(Shop.price_of(&"sanduiche", _stock())).is_equal(-1)
	assert_int(Shop.egg_price_of(&"litoral_qualquer_2", _stock())).is_equal(150)
	assert_int(Shop.egg_price_of(&"slime", _stock())).is_equal(-1)
	assert_int(Shop.egg_price_of(&"nao_existe", _stock())).is_equal(-1)


func test_equipment_says_who_uses_the_slot_and_the_bonus() -> void:
	assert_str(_equipment(&"arpao_de_pesca").summary()).is_equal("Aluno · Arma principal · Combate +1")
	assert_str(_equipment(&"broquel_de_concha").summary()).is_equal("Aluno · Arma secundária · Resistência +1")
	assert_str(_equipment(&"peitoral_de_escamas").summary()).is_equal("Criatura · Armadura · Resistência +1")
	assert_str(_equipment(&"guizo_de_concha").summary()).is_equal("Criatura · Acessório · Sentidos +1")
	assert_str(_equipment(&"anel_da_mare").detail_text()).ends_with("\nAluno · Acessório · Sentidos +1")


func test_creature_has_no_secondary_weapon() -> void:
	assert_bool(EquipmentScript.slot_allowed(EquipmentScript.Wearer.STUDENT, EquipmentScript.Slot.SECONDARY_WEAPON)).is_true()
	assert_bool(EquipmentScript.slot_allowed(EquipmentScript.Wearer.CREATURE, EquipmentScript.Slot.SECONDARY_WEAPON)).is_false()
	assert_bool(EquipmentScript.slot_allowed(5, EquipmentScript.Slot.ARMOR)).is_false()


func test_the_new_healing_items_restore_what_they_say() -> void:
	var expected := {&"peixe_na_brasa": [HealingItemData.Target.VIDA, 20], &"agua_de_coco": [HealingItemData.Target.VIGOR, 10]}
	for id: StringName in expected:
		var item := ContentDB.item(id) as HealingItemData
		assert_int(item.target).is_equal(expected[id][0])
		assert_int(item.effect.effect_type).is_equal(EffectData.EffectType.CURA)
		assert_bool(item.effect.uses_dice).is_true()
		assert_int(item.effect.magnitude).is_equal(expected[id][1])
		assert_int(item.max_stack).is_equal(10)


# --- Validador ---

func test_validator_flags_bad_equipment() -> void:
	var errors := ContentDB.validate_kind(EQUIPMENT_BAD, "ItemData")
	var text := "\n".join(errors)
	assert_int(errors.size()).is_equal(6)
	assert_str(text).contains("equipamento 'sem_bonus' sem bonus")
	assert_str(text).contains("equipamento 'atributo_ruim' com atributo invalido 99")
	assert_str(text).contains("equipamento 'bonus_zero' sem bonus positivo")
	assert_str(text).contains("equipamento 'escudo_de_bicho' com espaco impossivel 2")
	assert_str(text).contains("equipamento 'espaco_ruim' com espaco impossivel 9")
	assert_str(text).contains("equipamento 'dono_ruim' com quem usa invalido 7")


func test_validator_flags_bad_stock() -> void:
	var shop := RegionShopScript.new()
	shop.title_key = "SHOP.TITLE_VILLAGE"
	shop.sections = [
		{"title_key": "SHOP.SECTION_ITEMS", "prices": {&"fantasma": 5, &"agua_de_coco": 0, &"sanduiche": 3}},
		{"title_key": "", "prices": {&"agua_de_coco": 4, &"pena_espiritual": 9}},
	]
	shop.egg_prices = {&"ninguem": 10, &"slime_sem_ovo": 10, &"litoral_qualquer_1": -2, &"fera_vermelha": 10}
	var errors := ContentDB.validate_region_shop(shop, "ruim")
	var text := "\n".join(errors)
	assert_str(text).contains("vende o item 'fantasma', que nao existe")
	assert_str(text).contains("preco 0 em 'agua_de_coco'")
	assert_str(text).contains("vende 'sanduiche', que a loja do Teo tambem vende")
	assert_str(text).contains("vende 'pena_espiritual', que a loja do Teo tambem vende")
	assert_str(text).contains("secao sem title_key")
	assert_str(text).contains("repete o item 'agua_de_coco'")
	assert_str(text).contains("especie 'ninguem', que nao existe")
	assert_str(text).contains("especie 'fera_vermelha', que nao choca")
	assert_str(text).contains("preco -2 no ovo 'litoral_qualquer_1'")
	assert_array(Array(ContentDB.validate_region_shop(_stock(), "vila"))).is_empty()


# --- Compra ---

func test_buys_each_kind_of_item_into_the_bag() -> void:
	var data := _player()
	for id: StringName in [&"arpao_de_pesca", &"colete_de_couro_de_arraia", &"colar_de_buzios", &"garras_de_coral", &"peixe_na_brasa"]:
		assert_str(Shop.buy(data, id, _stock())).is_empty()
		assert_int(Shop.owned(data, id)).is_equal(1)
	assert_int(data.economy.coins).is_equal(1000 - 90 - 90 - 60 - 90 - 20)
	assert_int(data.inventory.general_items.size()).is_equal(4)
	assert_int(data.inventory.healing_items.size()).is_equal(1)


func test_equipment_stacks() -> void:
	var data := _player()
	Shop.buy(data, &"anel_da_mare", _stock())
	Shop.buy(data, &"anel_da_mare", _stock())
	assert_int(data.inventory.general_items.size()).is_equal(1)
	assert_int(data.inventory.general_items[0].quantity).is_equal(2)


func test_item_refusals_change_nothing() -> void:
	var data := _player(14)
	assert_str(Shop.buy(data, &"agua_de_coco", _stock())).is_equal(Shop.ERR_NO_COINS)
	assert_int(Shop.missing_coins(data, &"agua_de_coco", _stock())).is_equal(1)
	data.economy.coins = 100
	data.inventory.add_item(ContentDB.item(&"agua_de_coco"), 10)
	assert_str(Shop.buy(data, &"agua_de_coco", _stock())).is_equal(Shop.ERR_STACK_FULL)
	assert_str(Shop.buy(data, &"sanduiche", _stock())).is_equal(Shop.ERR_NOT_SOLD_HERE)
	assert_str(Shop.buy(null, &"agua_de_coco", _stock())).is_equal(Shop.ERR_NOT_SOLD_HERE)
	assert_int(data.economy.coins).is_equal(100)


func test_egg_is_charged_once_and_goes_to_the_incubator_list() -> void:
	var data := _player(100)
	GameEvents.egg_found.connect(_on_egg_found)
	assert_str(Shop.buy_egg(data, &"litoral_qualquer_1", _stock())).is_empty()
	assert_int(data.economy.coins).is_equal(20)
	assert_int(data.hatchery.eggs.size()).is_equal(1)
	assert_int(data.hatchery.eggs[0].days_left).is_equal(3)
	assert_int(data.hatchery.eggs[0].incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_int(Shop.owned_eggs(data, &"litoral_qualquer_1")).is_equal(1)
	assert_int(Shop.owned_eggs(data, &"litoral_qualquer_2")).is_equal(0)
	assert_array(_sources).is_equal([&"shop"])


func test_egg_refusals_change_nothing() -> void:
	var data := _player(79)
	GameEvents.egg_found.connect(_on_egg_found)
	assert_str(Shop.buy_egg(data, &"litoral_qualquer_1", _stock())).is_equal(Shop.ERR_NO_COINS)
	assert_int(Shop.missing_egg_coins(data, &"litoral_qualquer_1", _stock())).is_equal(1)
	assert_str(Shop.buy_egg(data, &"slime", _stock())).is_equal(Shop.ERR_NOT_SOLD_HERE)
	assert_str(Shop.buy_egg(data, &"litoral_qualquer_1", null)).is_equal(Shop.ERR_NOT_SOLD_HERE)
	## Espécie que não choca: não cria o ovo e não cobra.
	var bad := RegionShopScript.new()
	bad.egg_prices = {&"fera_vermelha": 5}
	assert_str(Shop.buy_egg(data, &"fera_vermelha", bad)).is_equal(Shop.ERR_NOT_SOLD_HERE)
	assert_int(data.economy.coins).is_equal(79)
	assert_int(Shop.owned_eggs(data, &"litoral_qualquer_1")).is_equal(0)
	assert_array(_sources).is_empty()


func test_bought_egg_and_equipment_survive_the_save_and_the_egg_hatches() -> void:
	var data := _player()
	Shop.buy(data, &"cajado_de_coral", _stock())
	Shop.buy_egg(data, &"litoral_qualquer_1", _stock())
	var text := JSON.stringify(SaveSerializer.player_to_dict(data))
	var back := SaveSerializer.player_from_dict(JSON.parse_string(text))
	assert_int(back.inventory.count_of(ContentDB.item(&"cajado_de_coral"))).is_equal(1)
	assert_int(back.hatchery.eggs.size()).is_equal(1)
	var egg := back.hatchery.eggs[0]
	var type := EggFactory.incubator_type_for(egg.species_id)
	assert_str(Hatchery.rent_paid(back, type)).is_empty()
	assert_str(Hatchery.place(back.hatchery, egg, type)).is_empty()
	for _day in 3:
		Hatchery.on_day_advanced(back.hatchery)
	var creature := Hatchery.hatch(back.hatchery, egg, "Concha", back.inventory)
	assert_object(creature).is_not_null()
	assert_str(String(creature.species_id)).is_equal("litoral_qualquer_1")
	assert_int(Shop.owned_eggs(back, &"litoral_qualquer_1")).is_equal(0)
