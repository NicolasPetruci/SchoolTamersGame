extends GdUnitTestSuite
## Uso de item de cura fora do combate (Story 4.8, T1): quem pode usar, quem recusa
## (desmaiada ou com a vida cheia), a cura limitada ao que falta, o item só é gasto
## se curou e o sinal de inventário.

const ItemUseScript := preload("res://systems/items/item_use.gd")

var _changes := 0


func _count_change() -> void:
	_changes += 1


func _potion(sides: int = 20, uses_dice: bool = true, effect_type: int = EffectData.EffectType.CURA) -> HealingItemData:
	var item := HealingItemData.new()
	item.id = &"pocao_teste"
	item.item_name = "Poção de Teste"
	item.effect = EffectData.new()
	item.effect.effect_type = effect_type
	item.effect.uses_dice = uses_dice
	item.effect.magnitude = sides
	return item


func _creature(max_life: int, current: int) -> CreatureData:
	var creature := CreatureData.new()
	creature.creature_name = "Fagulha"
	creature.vida = Stat.new(max_life, current)
	return creature


func _player_with(item: ItemData, quantity: int) -> PlayerData:
	var data := PlayerData.new()
	data.inventory = InventoryData.new()
	data.inventory.add_item(item, quantity)
	return data


func _stack_of(data: PlayerData, item: ItemData) -> ItemStackData:
	for stack in data.inventory.healing_items:
		if stack.item == item:
			return stack
	return null


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_only_healing_cure_items_can_be_used_outside_combat() -> void:
	assert_bool(ItemUseScript.can_use_outside_combat(_potion())).is_true()
	assert_bool(ItemUseScript.can_use_outside_combat(_potion(20, true, EffectData.EffectType.BUFF_ATAQUE))).is_false()
	assert_bool(ItemUseScript.can_use_outside_combat(ItemData.new())).is_false()
	assert_bool(ItemUseScript.can_use_outside_combat(KeyItemData.new())).is_false()
	assert_bool(ItemUseScript.can_use_outside_combat(null)).is_false()


func test_target_error_says_why_a_creature_is_refused() -> void:
	assert_str(String(ItemUseScript.target_error(_potion(), _creature(30, 10)))).is_equal("")
	assert_str(String(ItemUseScript.target_error(_potion(), _creature(30, 0)))).is_equal("fainted")
	assert_str(String(ItemUseScript.target_error(_potion(), _creature(30, 30)))).is_equal("full")
	assert_str(String(ItemUseScript.target_error(_potion(), null))).is_equal("fainted")


func test_use_heals_the_rolled_amount_and_spends_one() -> void:
	var item := _potion()
	var data := _player_with(item, 3)
	var creature := _creature(100, 10)
	var rng := _seeded(7)
	var expected := _seeded(7).randi_range(1, 20)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, rng)
	assert_bool(result["used"]).is_true()
	assert_int(result["healed"]).is_equal(expected)
	assert_int(creature.vida.current_value).is_equal(10 + expected)
	assert_int(data.inventory.count_of(item)).is_equal(2)


func test_use_is_capped_at_the_missing_life() -> void:
	var item := _potion(20, false)
	var data := _player_with(item, 1)
	var creature := _creature(30, 25)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))
	assert_bool(result["used"]).is_true()
	assert_int(result["healed"]).is_equal(5)
	assert_int(creature.vida.current_value).is_equal(30)


func test_fixed_value_when_the_effect_has_no_dice() -> void:
	var item := _potion(8, false)
	var data := _player_with(item, 2)
	var creature := _creature(50, 10)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))
	assert_int(result["healed"]).is_equal(8)
	assert_int(creature.vida.current_value).is_equal(18)


func test_fainted_creature_refuses_and_keeps_the_item() -> void:
	var item := _potion()
	var data := _player_with(item, 2)
	var creature := _creature(30, 0)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))
	assert_bool(result["used"]).is_false()
	assert_int(result["healed"]).is_equal(0)
	assert_int(creature.vida.current_value).is_equal(0)
	assert_int(data.inventory.count_of(item)).is_equal(2)


func test_full_life_refuses_and_keeps_the_item() -> void:
	var item := _potion()
	var data := _player_with(item, 2)
	var creature := _creature(30, 30)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))
	assert_bool(result["used"]).is_false()
	assert_int(data.inventory.count_of(item)).is_equal(2)


func test_the_last_of_the_stack_leaves_the_inventory() -> void:
	var item := _potion(20, false)
	var data := _player_with(item, 1)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), _creature(50, 10), _seeded(1))
	assert_bool(result["used"]).is_true()
	assert_object(_stack_of(data, item)).is_null()
	assert_int(data.inventory.healing_items.size()).is_equal(0)


func test_non_usable_item_or_empty_arguments_do_nothing() -> void:
	var general := ItemData.new()
	var data := PlayerData.new()
	data.inventory = InventoryData.new()
	data.inventory.add_item(general, 1)
	var stack: ItemStackData = data.inventory.general_items[0]
	var creature := _creature(30, 10)
	assert_bool(ItemUseScript.use_on(data, stack, creature, _seeded(1))["used"]).is_false()
	assert_bool(ItemUseScript.use_on(null, stack, creature, _seeded(1))["used"]).is_false()
	assert_bool(ItemUseScript.use_on(data, null, creature, _seeded(1))["used"]).is_false()
	assert_bool(ItemUseScript.use_on(data, stack, null, _seeded(1))["used"]).is_false()
	assert_int(creature.vida.current_value).is_equal(10)


func test_inventory_changed_is_emitted_only_when_it_heals() -> void:
	_changes = 0
	GameEvents.inventory_changed.connect(_count_change)
	var item := _potion(20, false)
	var data := _player_with(item, 2)
	ItemUseScript.use_on(data, _stack_of(data, item), _creature(30, 30), _seeded(1))
	assert_int(_changes).is_equal(0)
	ItemUseScript.use_on(data, _stack_of(data, item), _creature(30, 10), _seeded(1))
	GameEvents.inventory_changed.disconnect(_count_change)
	assert_int(_changes).is_equal(1)


# --- Vigor e Energia (Story 4.9) ---

func _restorer(target: HealingItemData.Target, amount: int) -> HealingItemData:
	var item := _potion(amount, false)
	item.target = target
	return item


func test_vigor_item_restores_vigor_only() -> void:
	var item := _restorer(HealingItemData.Target.VIGOR, 6)
	var data := _player_with(item, 2)
	var creature := _creature(30, 10)
	creature.vigor = Stat.new(10, 7)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))
	assert_int(result["healed"]).is_equal(3)
	assert_int(creature.vigor.current_value).is_equal(10)
	assert_int(creature.vida.current_value).is_equal(10)
	assert_int(data.inventory.count_of(item)).is_equal(1)
	assert_that(ItemUseScript.target_error(item, creature)).is_equal(ItemUseScript.ERROR_FULL)


func test_energy_item_adds_the_same_amount_to_each_used_pool() -> void:
	var item := _restorer(HealingItemData.Target.ENERGIA, 5)
	var data := _player_with(item, 2)
	var creature := _creature(30, 30)
	creature.energia.mana = Stat.new(10, 2)
	creature.energia.ki = Stat.new(4, 3)
	var result := ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))
	assert_int(result["healed"]).is_equal(6)
	assert_int(creature.energia.mana.current_value).is_equal(7)
	assert_int(creature.energia.ki.current_value).is_equal(4)
	assert_int(creature.energia.usos.current_value).is_equal(0)


func test_energy_item_refusals_keep_the_item() -> void:
	var item := _restorer(HealingItemData.Target.ENERGIA, 5)
	var data := _player_with(item, 1)
	var creature := _creature(30, 10)
	assert_that(ItemUseScript.target_error(item, creature)).is_equal(ItemUseScript.ERROR_NO_ENERGY)
	assert_bool(ItemUseScript.use_on(data, _stack_of(data, item), creature, _seeded(1))["used"]).is_false()
	creature.energia.runas = Stat.new(3, 3)
	assert_that(ItemUseScript.target_error(item, creature)).is_equal(ItemUseScript.ERROR_FULL)
	creature.vida.current_value = 0
	assert_that(ItemUseScript.target_error(item, creature)).is_equal(ItemUseScript.ERROR_FAINTED)
	assert_int(data.inventory.count_of(item)).is_equal(1)
