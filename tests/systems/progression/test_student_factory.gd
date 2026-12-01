extends GdUnitTestSuite
## StudentFactory e StudentData (Story 2.1): aluno criado com raça, classe,
## ambição, bônus aplicados e skill inicial; classe fixa.

const A := CombatAttributes.AttributeType


func test_creates_student_with_race_bonuses_and_skill() -> void:
	var s := StudentFactory.create("  Lia ", 2, &"fada", [], [], &"defensor", StudentData.Ambition.ESTUDANTE_COMUM)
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
	assert_int(s.level).is_equal(1)


func test_human_choices_are_applied() -> void:
	var s := StudentFactory.create("Rui", 0, &"humano", [A.COMBATE, A.PERICIA, A.SENTIDOS], [A.CARISMA], &"espadachim", StudentData.Ambition.MILITAR)
	assert_int(s.attributes.combate).is_equal(1)
	assert_int(s.attributes.pericia).is_equal(1)
	assert_int(s.attributes.sentidos).is_equal(1)
	assert_int(s.attributes.carisma).is_equal(-1)
	assert_array(s.known_skills).is_equal([&"ataque_rapido"])


func test_invalid_input_gives_null() -> void:
	assert_object(StudentFactory.create("", 0, &"fada", [], [], &"mago", StudentData.Ambition.MILITAR)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"nao_existe", [], [], &"mago", StudentData.Ambition.MILITAR)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"fada", [], [], &"nao_existe", StudentData.Ambition.MILITAR)).is_null()
	assert_object(StudentFactory.create("Lia", 0, &"humano", [A.COMBATE], [], &"mago", StudentData.Ambition.MILITAR)).is_null()


func test_class_is_fixed_after_creation() -> void:
	var s := StudentFactory.create("Lia", 0, &"fada", [], [], &"mago", StudentData.Ambition.MAIOR_DOMADOR)
	assert_bool(s.set_student_class(&"defensor")).is_false()
	assert_str(String(s.student_class_id)).is_equal("mago")


func test_each_class_has_its_initial_skill() -> void:
	var expected := {&"mago": &"atrapalhar", &"espadachim": &"ataque_rapido", &"curandeiro": &"cura_rapida", &"defensor": &"defesa_rapida"}
	assert_array(ContentDB.student_class_ids()).contains_exactly_in_any_order(expected.keys())
	for id in expected:
		assert_str(String(ContentDB.student_class(id).initial_skill)).is_equal(String(expected[id]))


func test_student_survives_in_player_data_copy() -> void:
	var player := PlayerData.new()
	player.student = StudentFactory.create("Lia", 1, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR)
	var copy: PlayerData = player.duplicate(true)
	assert_str(copy.student.student_name).is_equal("Lia")
	assert_int(copy.student.attributes.resistencia).is_equal(2)
	assert_object(copy.student).is_not_same(player.student)
