extends GdUnitTestSuite
## StudentFactory e StudentData (Story 2.1): aluno criado com raça, classe,
## ambição, bônus aplicados e skill inicial; classe fixa.

const A := CombatAttributes.AttributeType


func test_creates_student_with_race_bonuses_and_skill() -> void:
	var s := StudentFactory.create("  Lia ", 2, &"fada", [], [], &"defensor", StudentData.Ambition.ESTUDANTE_COMUM, {A.SENTIDOS: 1}, 1)
	assert_object(s).is_not_null()
	assert_str(s.student_name).is_equal("Lia")
	assert_int(s.appearance_index).is_equal(2)
	assert_str(String(s.race_id)).is_equal("fada")
	assert_str(String(s.student_class_id)).is_equal("defensor")
	assert_int(s.ambition).is_equal(StudentData.Ambition.ESTUDANTE_COMUM)
	assert_int(s.attributes.magia).is_equal(2)
	assert_int(s.attributes.carisma).is_equal(1)
	assert_int(s.attributes.combate).is_equal(-1)
	assert_int(s.attributes.resistencia).is_equal(0)
	assert_array(s.known_skills).is_equal([&"defesa_rapida"])
	## Story 2.6: a skill inicial já sai escolhida como ativa.
	assert_array(s.active_skills).is_equal([&"defesa_rapida"])
	assert_int(s.level).is_equal(1)


func test_human_choices_are_applied() -> void:
	var s := StudentFactory.create("Rui", 0, &"humano", [A.COMBATE, A.PERICIA, A.SENTIDOS], [A.CARISMA], &"espadachim", StudentData.Ambition.MILITAR, {A.CONHECIMENTO: 1}, 1)
	assert_int(s.attributes.combate).is_equal(1)
	assert_int(s.attributes.pericia).is_equal(1)
	assert_int(s.attributes.sentidos).is_equal(1)
	assert_int(s.attributes.carisma).is_equal(-1)
	assert_array(s.known_skills).is_equal([&"ataque_rapido"])


func test_invalid_input_gives_null() -> void:
	assert_object(StudentFactory.create("", 0, &"fada", [], [], &"mago", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"nao_existe", [], [], &"mago", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"nao_existe", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"humano", [A.COMBATE], [], &"mago", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)).is_null()


func test_class_is_fixed_after_creation() -> void:
	var s := StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", StudentData.Ambition.MAIOR_DOMADOR, {A.SENTIDOS: 1}, 1)
	assert_bool(s.set_student_class(&"defensor")).is_false()
	assert_str(String(s.student_class_id)).is_equal("mago")


func test_each_class_has_its_initial_skill() -> void:
	var expected := {&"mago": &"atrapalhar", &"espadachim": &"ataque_rapido", &"curandeiro": &"cura_rapida", &"defensor": &"defesa_rapida"}
	assert_array(ContentDB.student_class_ids()).contains_exactly_in_any_order(expected.keys())
	for id in expected:
		assert_str(String(ContentDB.student_class(id).initial_skill)).is_equal(String(expected[id]))


func test_student_survives_in_player_data_copy() -> void:
	var player := PlayerData.new()
	player.student = StudentFactory.create("Lia", 1, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	var copy: PlayerData = player.duplicate(true)
	assert_str(copy.student.student_name).is_equal("Lia")
	assert_int(copy.student.attributes.resistencia).is_equal(2)
	assert_object(copy.student).is_not_same(player.student)


func test_invalid_ambition_or_appearance_gives_null() -> void:
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", -1, {A.SENTIDOS: 1}, 1)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 7, {A.SENTIDOS: 1}, 1)).is_null()
	assert_object(StudentFactory.create("Lia", StudentData.APPEARANCE_COUNT, &"fada", [], [], &"mago", 0, {A.SENTIDOS: 1}, 1)).is_null()


func test_student_data_class_is_set_once() -> void:
	var s := StudentData.new()
	assert_bool(s.set_student_class(&"")).is_false()
	assert_bool(s.set_student_class(&"mago")).is_true()
	assert_bool(s.set_student_class(&"mago")).is_false()
	assert_str(String(s.student_class_id)).is_equal("mago")


func test_student_survives_a_real_tres_save() -> void:
	var data := SaveGameData.new()
	data.player_data = PlayerData.new()
	data.player_data.student = StudentFactory.create("Lia", 2, &"humano", [A.COMBATE, A.MAGIA, A.SENTIDOS], [A.MAGIA], &"mago", StudentData.Ambition.MILITAR, {A.FORTUNA: 2}, 2)
	data.player_data.student.pending_attribute_points = 3
	var path := "user://test_student_save.tres"
	assert_int(ResourceSaver.save(data, path)).is_equal(OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveGameData
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s: StudentData = loaded.player_data.student
	assert_str(s.student_name).is_equal("Lia")
	assert_int(s.appearance_index).is_equal(2)
	assert_str(String(s.race_id)).is_equal("humano")
	assert_str(String(s.student_class_id)).is_equal("mago")
	assert_int(s.ambition).is_equal(StudentData.Ambition.MILITAR)
	assert_int(s.attributes.combate).is_equal(1)
	assert_int(s.attributes.magia).is_equal(0)
	assert_array(s.known_skills).is_equal([&"atrapalhar"])
	assert_bool(s.set_student_class(&"defensor")).is_false()
	# Story 2.2: pontos e recursos também voltam do .tres
	assert_int(s.attributes.fortuna).is_equal(2)
	assert_int(s.vida.max_value).is_equal(16)
	assert_int(s.vida.current_value).is_equal(16)
	assert_int(s.vigor.max_value).is_equal(10)
	assert_int(s.vigor.current_value).is_equal(10)
	assert_int(s.energia.max_value).is_equal(30)
	assert_int(s.energia.current_value).is_equal(30)
	assert_str(s.energy_resource_key).is_equal("RESOURCE.MANA")
	assert_int(s.pending_attribute_points).is_equal(3)  # posto antes de salvar


# --- Story 2.2 ---

func test_points_are_applied_over_race_bonuses() -> void:
	var s := StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 0, {A.MAGIA: 2, A.SENTIDOS: 1}, 3)
	assert_int(s.attributes.magia).is_equal(4)  # +2 da fada, +2 de pontos
	assert_int(s.attributes.sentidos).is_equal(1)


func test_points_must_match_the_roll() -> void:
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 0, {A.MAGIA: 1}, 3)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 0, {A.MAGIA: 4}, 3)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 0, {}, 0)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 0, {A.SENTIDOS: 5}, 5)).is_null()  # mais que o d4
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", 0, {A.MAGIA: 4}, 4)).is_null()  # 2 + 4 > +5


func test_each_class_gets_its_resources() -> void:
	var expected := {&"mago": [16, 10, 30, "RESOURCE.MANA"], &"curandeiro": [18, 10, 30, "RESOURCE.MANA"], &"espadachim": [24, 30, 10, "RESOURCE.KI"], &"defensor": [28, 30, 10, "RESOURCE.KI"]}
	for id in expected:
		var s := StudentFactory.create("Lia", 0, &"orc", [], [], id, 0, {A.SENTIDOS: 1}, 1)
		var e: Array = expected[id]
		assert_array([s.vida.max_value, s.vigor.max_value, s.energia.max_value, s.energy_resource_key]).override_failure_message(String(id)).is_equal(e)
		assert_int(s.vida.current_value).is_equal(s.vida.max_value)
