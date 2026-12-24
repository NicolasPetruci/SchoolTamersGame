extends GdUnitTestSuite
## Story 5.6 (T3): o equipamento no save (chave opcional `equipment`).

const A := CombatAttributes.AttributeType

var data: PlayerData


func before_test() -> void:
	data = PlayerData.new()
	data.student = StudentData.new()
	data.student.student_name = "Lia"


func _creature() -> CreatureData:
	return CreatureFactory.from_species(&"lobo_negro_do_mar", 3)


func _round_trip(d: Dictionary) -> PlayerData:
	return SaveSerializer.player_from_dict(JSON.parse_string(JSON.stringify(d)))


func _count(player: PlayerData, id: StringName) -> int:
	return player.inventory.count_of(ContentDB.item(id))


func test_round_trip_of_student_team_stable_and_seized() -> void:
	data.student.equipment = {&"main_weapon": &"arpao_de_pesca", &"accessory_2": &"anel_da_mare"}
	for list in [data.inventory.tamed_creatures, data.inventory.stable_creatures, data.inventory.seized_creatures]:
		var c := _creature()
		c.equipment = {&"armor": &"peitoral_de_escamas", &"accessory_1": &"guizo_de_concha"}
		list.append(c)
	var back := _round_trip(SaveSerializer.player_to_dict(data))
	assert_dict(back.student.equipment).is_equal(data.student.equipment)
	for list in [back.inventory.tamed_creatures, back.inventory.stable_creatures, back.inventory.seized_creatures]:
		assert_dict(list[0].equipment).is_equal({&"armor": &"peitoral_de_escamas", &"accessory_1": &"guizo_de_concha"})
	assert_array(back.inventory.general_items).is_empty()


func test_nothing_equipped_writes_no_key_and_old_save_loads_empty() -> void:
	data.inventory.add_creature(_creature())
	var d := SaveSerializer.player_to_dict(data)
	assert_bool(d["student"].has("equipment")).is_false()
	assert_bool(d["inventory"]["tamed_creatures"][0].has("equipment")).is_false()
	var back := _round_trip(d)
	assert_dict(back.student.equipment).is_empty()
	assert_dict(back.inventory.tamed_creatures[0].equipment).is_empty()


func test_garbage_and_removed_ids_are_dropped() -> void:
	data.inventory.add_creature(_creature())
	var d := SaveSerializer.player_to_dict(data)
	d["student"]["equipment"] = {"armor": 7, "main_weapon": "sumiu_do_jogo", "cauda": null}
	d["inventory"]["tamed_creatures"][0]["equipment"] = "lixo"
	var back := _round_trip(d)
	assert_dict(back.student.equipment).is_empty()
	assert_dict(back.inventory.tamed_creatures[0].equipment).is_empty()
	assert_array(back.inventory.general_items).is_empty()


func test_piece_that_does_not_fit_goes_back_to_the_bag() -> void:
	data.inventory.add_creature(_creature())
	data.inventory.add_item(ContentDB.item(&"garras_de_coral"), 1)
	var d := SaveSerializer.player_to_dict(data)
	## Peça de criatura no aluno, espaço errado e espaço que não existe.
	d["student"]["equipment"] = {"main_weapon": "garras_de_coral", "armor": "anel_da_mare", "cauda": "arpao_de_pesca"}
	d["inventory"]["tamed_creatures"][0]["equipment"] = {"secondary_weapon": "broquel_de_concha", "armor": "peitoral_de_escamas"}
	var back := _round_trip(d)
	assert_dict(back.student.equipment).is_empty()
	assert_dict(back.inventory.tamed_creatures[0].equipment).is_equal({&"armor": &"peitoral_de_escamas"})
	assert_int(_count(back, &"garras_de_coral")).is_equal(2)
	for id: StringName in [&"anel_da_mare", &"arpao_de_pesca", &"broquel_de_concha"]:
		assert_int(_count(back, id)).is_equal(1)


func test_pieces_of_a_removed_species_go_back_to_the_bag() -> void:
	data.inventory.add_creature(_creature())
	var d := SaveSerializer.player_to_dict(data)
	d["inventory"]["tamed_creatures"][0]["species_id"] = "especie_que_sumiu"
	d["inventory"]["tamed_creatures"][0]["equipment"] = {"armor": "peitoral_de_escamas"}
	var back := _round_trip(d)
	assert_array(back.inventory.tamed_creatures).is_empty()
	assert_int(_count(back, &"peitoral_de_escamas")).is_equal(1)
