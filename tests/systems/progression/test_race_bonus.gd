extends GdUnitTestSuite
## RaceBonus (Story 2.1): bônus de raça na criação do aluno.

const A := CombatAttributes.AttributeType


func _sum(deltas: Dictionary) -> Array:
	var plus := 0
	var minus := 0
	for v in deltas.values():
		if v > 0:
			plus += v
		else:
			minus -= v
	return [plus, minus]


func test_every_race_gives_plus_three_minus_one() -> void:
	for id in ContentDB.race_ids():
		var race := ContentDB.race(id)
		var plus: Array = []
		for i in race.choice_plus_count:
			plus.append([A.COMBATE, A.PERICIA, A.SENTIDOS][i])
		var minus: Array = []
		for i in race.choice_minus_count:
			minus.append(A.CARISMA)
		assert_str(RaceBonus.validate(race, plus, minus)).override_failure_message(String(id)).is_empty()
		assert_array(_sum(RaceBonus.deltas(race, plus, minus))).override_failure_message(String(id)).is_equal([3, 1])
	assert_int(ContentDB.race_ids().size()).is_equal(8)


func test_fixed_race_values_from_gdd() -> void:
	var anao := RaceBonus.deltas(ContentDB.race(&"anao"), [], [])
	assert_dict(anao).is_equal({A.RESISTENCIA: 2, A.PERICIA: 1, A.MAGIA: -1})
	var fada := RaceBonus.deltas(ContentDB.race(&"fada"), [], [])
	assert_dict(fada).is_equal({A.MAGIA: 2, A.CARISMA: 1, A.COMBATE: -1})


func test_human_choices() -> void:
	var humano := ContentDB.race(&"humano")
	assert_str(RaceBonus.validate(humano, [A.COMBATE, A.MAGIA], [A.SENTIDOS])).is_equal("CREATION.ERR_PLUS_COUNT")
	assert_str(RaceBonus.validate(humano, [A.COMBATE, A.MAGIA, A.FORTUNA], [])).is_equal("CREATION.ERR_MINUS_COUNT")
	assert_str(RaceBonus.validate(humano, [A.COMBATE, A.COMBATE, A.FORTUNA], [A.SENTIDOS])).is_equal("CREATION.ERR_PLUS_REPEATED")
	assert_str(RaceBonus.validate(humano, [A.COMBATE, 99, A.FORTUNA], [A.SENTIDOS])).is_equal("CREATION.ERR_ATTRIBUTE")
	assert_str(RaceBonus.validate(humano, [A.COMBATE, A.MAGIA, A.FORTUNA], [A.SENTIDOS])).is_empty()


func test_minus_may_fall_on_a_plus_attribute() -> void:
	# decisão do Project Lead (2026-11-30): o −1 à escolha pode anular um +1
	var humano := ContentDB.race(&"humano")
	assert_str(RaceBonus.validate(humano, [A.COMBATE, A.MAGIA, A.FORTUNA], [A.MAGIA])).is_empty()
	var deltas := RaceBonus.deltas(humano, [A.COMBATE, A.MAGIA, A.FORTUNA], [A.MAGIA])
	assert_int(deltas[A.MAGIA]).is_equal(0)
	var elfo := ContentDB.race(&"elfo")
	assert_str(RaceBonus.validate(elfo, [], [A.MAGIA])).is_empty()
	assert_int(RaceBonus.deltas(elfo, [], [A.MAGIA])[A.MAGIA]).is_equal(0)


func test_apply_respects_attribute_limits() -> void:
	var attrs := CombatAttributes.new()
	attrs.magia = 4
	RaceBonus.apply(attrs, {A.MAGIA: 2})
	assert_int(attrs.magia).is_equal(5)


func test_elf_invalid_choices() -> void:
	var elfo := ContentDB.race(&"elfo")
	assert_str(RaceBonus.validate(elfo, [], [])).is_equal("CREATION.ERR_MINUS_COUNT")
	assert_str(RaceBonus.validate(elfo, [], [A.MAGIA, A.SENTIDOS])).is_equal("CREATION.ERR_MINUS_COUNT")
	assert_str(RaceBonus.validate(elfo, [A.COMBATE], [A.SENTIDOS])).is_equal("CREATION.ERR_PLUS_COUNT")
	assert_str(RaceBonus.validate(elfo, [], [42])).is_equal("CREATION.ERR_ATTRIBUTE")


func test_all_races_match_the_gdd_table() -> void:
	var table := {
		&"elfo": {A.MAGIA: 1, A.CONHECIMENTO: 1, A.FORTUNA: 1},
		&"anao": {A.RESISTENCIA: 2, A.PERICIA: 1, A.MAGIA: -1},
		&"orc": {A.RESISTENCIA: 2, A.COMBATE: 1, A.CARISMA: -1},
		&"goblinoide": {A.PERICIA: 1, A.SENTIDOS: 1, A.COMBATE: 1, A.CONHECIMENTO: -1},
		&"semi_criatura": {A.RESISTENCIA: 1, A.CONHECIMENTO: 1, A.PERICIA: 1, A.FORTUNA: -1},
		&"fada": {A.MAGIA: 2, A.CARISMA: 1, A.COMBATE: -1},
		&"amaldicoado": {A.COMBATE: 1, A.MAGIA: 1, A.SENTIDOS: 1, A.CARISMA: -1},
		&"humano": {},
	}
	for id in table:
		assert_dict(RaceBonus.deltas(ContentDB.race(id), [], [])).override_failure_message(String(id)).is_equal(table[id])
	assert_int(ContentDB.race(&"humano").choice_plus_count).is_equal(3)
	assert_int(ContentDB.race(&"humano").choice_minus_count).is_equal(1)
	assert_int(ContentDB.race(&"elfo").choice_minus_count).is_equal(1)
