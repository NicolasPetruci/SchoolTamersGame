extends GdUnitTestSuite
## ContentDB (Story 1.11, D7): espécies por id e o validador do conteúdo.

const FIXTURES := "res://tests/fixtures/content/species/"


func test_loads_species_by_id() -> void:
	assert_bool(ContentDB.has_species(&"slime")).is_true()
	var slime: CreatureData = ContentDB.species(&"slime")
	assert_object(slime).is_not_null()
	assert_str(slime.species).is_equal("Slime")


func test_unknown_id_is_null() -> void:
	assert_bool(ContentDB.has_species(&"nao_existe")).is_false()
	assert_object(ContentDB.species(&"nao_existe")).is_null()


func test_species_ids_are_sorted() -> void:
	var ids := ContentDB.species_ids()
	assert_array(ids).contains([&"slime", &"lobo_sombrio", &"fera_vermelha", &"dragao_do_fim_filhote"])
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	assert_array(ids).is_equal(sorted)


func test_real_content_is_valid() -> void:
	var config := BalanceConfig.current()
	var errors: PackedStringArray = ContentDB.validate()
	errors.append_array(ContentDB.validate_ids(config.wild_species_pool, "wild_species_pool"))
	errors.append_array(ContentDB.validate_ids([config.debug_player_species, config.debug_enemy_species], "debug"))
	errors.append_array(ContentDB.validate_ids(config.coop_player_species, "coop_player_species"))
	assert_array(Array(errors)).is_empty()


func test_validator_flags_bad_duplicate_and_wrong_type() -> void:
	var errors := ContentDB.validate(FIXTURES)
	var text := "\n".join(errors)
	assert_int(errors.size()).is_equal(3)
	assert_str(text).contains("id invalido 'Id Ruim'")
	assert_str(text).contains("id duplicado 'bom'")
	assert_str(text).contains("nao_criatura.tres' nao e' uma especie")


func test_validate_ids_flags_missing() -> void:
	var errors := ContentDB.validate_ids([&"slime", &"fantasma"], "teste")
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("'fantasma'")


func test_races_and_classes_are_registered() -> void:
	assert_array(ContentDB.race_ids()).is_equal([&"amaldicoado", &"anao", &"elfo", &"fada", &"goblinoide", &"humano", &"orc", &"semi_criatura"])
	assert_array(ContentDB.student_class_ids()).is_equal([&"curandeiro", &"defensor", &"espadachim", &"mago"])
	assert_object(ContentDB.race(&"nao_existe")).is_null()
	assert_object(ContentDB.student_class(&"nao_existe")).is_null()


func test_validator_checks_races() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/races/", "RaceData")
	var text := "\n".join(errors)
	assert_str(text).contains("raca 'chave_ruim' usa atributo invalido 9")
	assert_str(text).contains("raca 'desbalanceada' soma +4/-1")
	assert_str(text).contains("id_trocado.tres' tem id 'outro_nome' diferente do nome do arquivo")
	assert_str(text).contains("nao_raca.tres' nao e' uma raca (RaceData)")
	assert_int(errors.size()).is_equal(4)


func test_validator_checks_classes() -> void:
	var errors := ContentDB.validate_kind("res://tests/fixtures/content/classes/", "StudentClassData")
	var text := "\n".join(errors)
	assert_str(text).contains("classe 'sem_skill' sem skill inicial")
	assert_str(text).contains("classe 'sem_skill' sem recursos base")
	assert_str(text).contains("classe 'sem_skill' com sugestao de atributos vazia ou invalida")
	assert_str(text).contains("nao_classe.tres' nao e' uma classe (StudentClassData)")
	assert_str(text).contains("classe 'sugestao_ruim' com sugestao de atributos vazia ou invalida")
	assert_int(errors.size()).is_equal(5)
