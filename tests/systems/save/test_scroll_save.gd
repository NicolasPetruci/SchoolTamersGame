extends GdUnitTestSuite
## Story 7.4 no save: o ataque aprendido e o esquecido continuam com a criatura no
## time, no estábulo, confiscada e depois de evoluir.

const SCROLL := &"pergaminho_tubarao_alfa"
const BITE := "Mandíbula Abissal"
const TIDE := "Maré Devoradora"


func _names(creature: CreatureData) -> Array:
	return creature.attacks.map(func(a: AttackData) -> String: return a.attack_name)


## Uma criatura que esqueceu o primeiro natural para aprender a mordida.
func _taught() -> CreatureData:
	var data := PlayerData.new()
	var creature := CreatureFactory.from_species(&"lobo_negro_do_mar", 4)
	data.inventory.add_creature(creature)
	var item := ContentDB.item(SCROLL)
	data.inventory.add_item(item, 1)
	while creature.attacks.size() < CreatureData.MAX_ATTACKS:
		var filler := AttackData.new()
		filler.attack_name = "Extra %d" % creature.attacks.size()
		creature.add_attack(filler)
	assert_str(ScrollLearning.learn(data, item, creature, 0, 0)).is_empty()
	## Os de enchimento não são da espécie: saem antes de salvar.
	for i in range(creature.attacks.size() - 1, -1, -1):
		if creature.attacks[i].attack_name.begins_with("Extra"):
			creature.attacks.remove_at(i)
	return creature


func _through_json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func test_learned_and_forgotten_attacks_come_back_in_every_list() -> void:
	var expected := _names(_taught())
	var inventory := InventoryData.new()
	inventory.tamed_creatures.append(_taught())
	inventory.stable_creatures.append(_taught())
	inventory.seized_creatures.append(_taught())
	var back := SaveSerializer.inventory_from_dict(_through_json(SaveSerializer.inventory_to_dict(inventory)))
	for creature: CreatureData in [back.tamed_creatures[0], back.stable_creatures[0], back.seized_creatures[0]]:
		assert_array(_names(creature)).is_equal(expected)
		assert_object(creature.attacks.back()).is_not_same(ContentDB.species(&"tubarao_alfa").attacks[0])
		assert_int(creature.forgotten_attacks.size()).is_equal(1)


func test_only_ids_go_to_the_save_and_only_when_used() -> void:
	var plain := SaveSerializer.creature_to_dict(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	assert_bool(plain.has("learned_attacks") or plain.has("forgotten_attacks")).is_false()
	var d := SaveSerializer.creature_to_dict(_taught())
	assert_array(d["learned_attacks"]).is_equal([{"species": "tubarao_alfa", "attack": BITE}])
	assert_array(d["forgotten_attacks"]).is_equal([_names(CreatureFactory.from_species(&"lobo_negro_do_mar"))[0]])


func test_evolving_keeps_the_learned_attack() -> void:
	var creature := SaveSerializer.creature_from_dict(_through_json(SaveSerializer.creature_to_dict(_taught())))
	var expected := _names(creature)
	while creature.level_up():
		pass
	assert_int(creature.evolution_stage_index).is_greater_equal(0)
	assert_array(_names(creature)).is_equal(expected)
	var back := SaveSerializer.creature_from_dict(_through_json(SaveSerializer.creature_to_dict(creature)))
	assert_array(_names(back)).is_equal(expected)


func test_what_left_the_content_is_ignored_and_the_forgotten_stays_forgotten() -> void:
	var d := SaveSerializer.creature_to_dict(_taught())
	var natural := _names(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	d["learned_attacks"] = [{"species": "tubarao_alfa", "attack": "Sumiu"}, {"species": "nada", "attack": BITE},
			{"species": "slime", "attack": BITE}, "lixo", 3]
	var back := SaveSerializer.creature_from_dict(d)
	assert_array(_names(back)).is_equal(natural.slice(1))


func test_a_creature_never_loads_without_attacks() -> void:
	var natural := _names(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	var d := SaveSerializer.creature_to_dict(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	d["forgotten_attacks"] = natural + [TIDE, 7]
	var back := SaveSerializer.creature_from_dict(d)
	assert_array(_names(back)).is_equal(natural)
	assert_array(back.forgotten_attacks).is_empty()
