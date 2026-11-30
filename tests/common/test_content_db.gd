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
