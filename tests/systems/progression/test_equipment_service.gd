extends GdUnitTestSuite
## Story 5.6 (T1): espaços, equipar, trocar e tirar pelo EquipmentService, sem
## perder nem duplicar peça, e o bônus somado.

const S := preload("res://systems/progression/equipment_service.gd")
const A := CombatAttributes.AttributeType

var data: PlayerData
var student: StudentData
var creature: CreatureData


func before_test() -> void:
	data = PlayerData.new()
	student = StudentData.new()
	student.student_name = "Lia"
	data.student = student
	creature = CreatureFactory.from_species(&"lobo_negro_do_mar", 3)
	data.inventory.add_creature(creature)


func _give(id: StringName, amount: int = 1) -> void:
	data.inventory.add_item(ContentDB.item(id), amount)


func _count(id: StringName) -> int:
	return data.inventory.count_of(ContentDB.item(id))


## Peças na Bolsa somadas às vestidas: tem de ficar constante.
func _total_pieces() -> int:
	var total := 0
	for stack in data.inventory.general_items:
		total += stack.quantity
	total += student.equipment.size()
	for c in data.inventory.tamed_creatures + data.inventory.stable_creatures:
		total += c.equipment.size()
	return total


func test_slots_of_student_and_creature() -> void:
	assert_array(S.slots_of(student)).is_equal([&"armor", &"main_weapon", &"secondary_weapon", &"accessory_1", &"accessory_2"])
	assert_array(S.slots_of(creature)).is_equal([&"armor", &"main_weapon", &"accessory_1"])


func test_each_student_slot_takes_its_piece() -> void:
	var pieces := {&"armor": &"colete_de_couro_de_arraia", &"main_weapon": &"arpao_de_pesca",
		&"secondary_weapon": &"broquel_de_concha", &"accessory_1": &"anel_da_mare", &"accessory_2": &"colar_de_buzios"}
	for slot: StringName in pieces:
		_give(pieces[slot])
	var before := _total_pieces()
	for slot: StringName in pieces:
		assert_str(S.equip(data, student, slot, pieces[slot])).is_equal("")
		assert_int(_count(pieces[slot])).is_equal(0)
	assert_int(student.equipment.size()).is_equal(5)
	assert_int(_total_pieces()).is_equal(before)


func test_each_creature_slot_takes_its_piece() -> void:
	var pieces := {&"armor": &"peitoral_de_escamas", &"main_weapon": &"garras_de_coral", &"accessory_1": &"guizo_de_concha"}
	for slot: StringName in pieces:
		_give(pieces[slot])
		assert_str(S.equip(data, creature, slot, pieces[slot])).is_equal("")
	assert_int(creature.equipment.size()).is_equal(3)
	assert_bool(data.inventory.general_items.is_empty()).is_true()


func test_refusals_change_nothing() -> void:
	_give(&"arpao_de_pesca")
	_give(&"garras_de_coral")
	_give(&"item_generico")
	var before := _total_pieces()
	## Peça de aluno na criatura e de criatura no aluno.
	assert_str(S.equip(data, creature, &"main_weapon", &"arpao_de_pesca")).is_equal(S.ERR_NOT_FIT)
	assert_str(S.equip(data, student, &"main_weapon", &"garras_de_coral")).is_equal(S.ERR_NOT_FIT)
	## Espaço errado, espaço que não há, item que não é peça, peça fora da bolsa.
	assert_str(S.equip(data, student, &"armor", &"arpao_de_pesca")).is_equal(S.ERR_NOT_FIT)
	assert_str(S.equip(data, creature, &"secondary_weapon", &"garras_de_coral")).is_equal(S.ERR_SLOT)
	assert_str(S.equip(data, student, &"armor", &"item_generico")).is_equal(S.ERR_NOT_FIT)
	assert_str(S.equip(data, student, &"accessory_1", &"anel_da_mare")).is_equal(S.ERR_NOT_IN_BAG)
	assert_str(S.unequip(data, student, &"armor")).is_equal(S.ERR_EMPTY)
	## Quem não é do jogador (ou está confiscada).
	var stranger := CreatureFactory.from_species(&"lobo_negro_do_mar", 1)
	assert_str(S.equip(data, stranger, &"main_weapon", &"garras_de_coral")).is_equal(S.ERR_NOT_YOURS)
	data.inventory.seized_creatures.append(stranger)
	assert_str(S.equip(data, stranger, &"main_weapon", &"garras_de_coral")).is_equal(S.ERR_NOT_YOURS)
	assert_int(_total_pieces()).is_equal(before)
	assert_dict(student.equipment).is_empty()
	assert_dict(creature.equipment).is_empty()


func test_swapping_returns_the_previous_piece() -> void:
	_give(&"arpao_de_pesca")
	_give(&"cajado_de_coral")
	S.equip(data, student, &"main_weapon", &"arpao_de_pesca")
	var before := _total_pieces()
	assert_str(S.equip(data, student, &"main_weapon", &"cajado_de_coral")).is_equal("")
	assert_int(_count(&"arpao_de_pesca")).is_equal(1)
	assert_int(_count(&"cajado_de_coral")).is_equal(0)
	assert_int(_total_pieces()).is_equal(before)
	assert_str(S.unequip(data, student, &"main_weapon")).is_equal("")
	assert_int(_count(&"cajado_de_coral")).is_equal(1)
	assert_dict(student.equipment).is_empty()
	assert_int(_total_pieces()).is_equal(before)


func test_full_stack_does_not_lose_the_returned_piece() -> void:
	var item := ContentDB.item(&"arpao_de_pesca")
	_give(&"arpao_de_pesca")
	S.equip(data, student, &"main_weapon", &"arpao_de_pesca")
	_give(&"arpao_de_pesca", item.max_stack)
	assert_str(S.unequip(data, student, &"main_weapon")).is_equal("")
	assert_int(_count(&"arpao_de_pesca")).is_equal(item.max_stack + 1)


func test_two_equal_accessories_need_two_pieces() -> void:
	_give(&"anel_da_mare")
	assert_str(S.equip(data, student, &"accessory_1", &"anel_da_mare")).is_equal("")
	assert_str(S.equip(data, student, &"accessory_2", &"anel_da_mare")).is_equal(S.ERR_NOT_IN_BAG)
	_give(&"anel_da_mare")
	assert_str(S.equip(data, student, &"accessory_2", &"anel_da_mare")).is_equal("")
	assert_int(S.bonus(student.equipment, A.SENTIDOS)).is_equal(2)
	assert_int(_total_pieces()).is_equal(2)


func test_equip_and_unequip_announce_the_bag_change() -> void:
	var calls := [0]
	var listener := func() -> void: calls[0] += 1
	GameEvents.inventory_changed.connect(listener)
	_give(&"arpao_de_pesca")
	S.equip(data, student, &"main_weapon", &"arpao_de_pesca")
	S.unequip(data, student, &"main_weapon")
	S.unequip(data, student, &"main_weapon")
	GameEvents.inventory_changed.disconnect(listener)
	assert_int(calls[0]).is_equal(2)


func test_candidates_are_only_the_pieces_that_fit() -> void:
	_give(&"arpao_de_pesca", 2)
	_give(&"cajado_de_coral")
	_give(&"garras_de_coral")
	_give(&"anel_da_mare")
	_give(&"item_generico")
	var ids := S.candidates(data, student, &"main_weapon").map(func(p: ItemData) -> StringName: return p.id)
	assert_array(ids).is_equal([&"arpao_de_pesca", &"cajado_de_coral"])
	assert_array(S.candidates(data, creature, &"accessory_1")).is_empty()
	assert_array(S.candidates(data, creature, &"secondary_weapon")).is_empty()


func test_bonus_ignores_unknown_ids() -> void:
	var equipment := {&"armor": &"nao_existe", &"main_weapon": &"arpao_de_pesca", &"accessory_1": &"tocha"}
	assert_int(S.bonus(equipment, A.COMBATE)).is_equal(1)
	assert_int(S.bonus(equipment, A.MAGIA)).is_equal(0)
	assert_int(S.bonus({}, A.COMBATE)).is_equal(0)


func test_bonus_goes_above_the_attribute_cap() -> void:
	student.attributes.add_value(A.COMBATE, CombatAttributes.MAX_VALUE)
	student.equipment[&"main_weapon"] = &"arpao_de_pesca"
	assert_int(S.attribute_total(student, A.COMBATE)).is_equal(CombatAttributes.MAX_VALUE + 1)
	assert_int(student.attributes.get_value(A.COMBATE)).is_equal(CombatAttributes.MAX_VALUE)


func test_duplicating_a_creature_does_not_share_the_equipment() -> void:
	creature.equipment[&"armor"] = &"peitoral_de_escamas"
	var copy := creature.duplicate(true) as CreatureData
	copy.equipment[&"main_weapon"] = &"garras_de_coral"
	copy.equipment.erase(&"armor")
	assert_dict(creature.equipment).is_equal({&"armor": &"peitoral_de_escamas"})


func test_stable_creature_keeps_and_can_change_equipment() -> void:
	var second := CreatureFactory.from_species(&"lobo_negro_do_mar", 2)
	data.inventory.add_creature(second)
	_give(&"garras_de_coral")
	S.equip(data, creature, &"main_weapon", &"garras_de_coral")
	Stable.store(data.inventory, creature)
	assert_dict(creature.equipment).is_equal({&"main_weapon": &"garras_de_coral"})
	assert_str(S.unequip(data, creature, &"main_weapon")).is_equal("")
