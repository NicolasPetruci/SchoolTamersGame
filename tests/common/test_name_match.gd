extends GdUnitTestSuite
## Nomes de conteúdo sem acento e sem caixa (Story 4.11): o save antigo, escrito
## sem acento, continua achando a habilidade de adorno e a espécie.

const NameMatch := preload("res://common/name_match.gd")


func test_old_name_matches_accented_name() -> void:
	assert_bool(NameMatch.same("Regeneracao", "Regeneração")).is_true()
	assert_bool(NameMatch.same("dragao do fim", "Dragão do Fim")).is_true()
	assert_bool(NameMatch.same("Regeneracao", "Sopro Quente")).is_false()


func test_old_species_name_gets_species_id_back() -> void:
	var old: CreatureData = CreatureFactory.from_species(&"slime")
	old.species_id = &""
	old.species = "SLIME"
	assert_bool(CreatureFactory.backfill_species_id(old)).is_true()
	assert_str(String(old.species_id)).is_equal("slime")


## A habilidade da espécie ganhou acento: o save antigo, com o nome sem acento,
## não pode passar a "nascida com adorno".
func test_old_species_ability_is_not_taken_for_an_adornment() -> void:
	var old: CreatureData = CreatureFactory.from_species(&"slime")
	old.special_ability = old.special_ability.duplicate(true)
	old.special_ability.ability_name = "Regeneracao"
	SaveService._infer_birth_adornment(old)
	assert_str(String(old.birth_adornment_id)).is_empty()


## O adorno de skill é achado pelo nome mesmo com o acento diferente.
func test_adornment_skill_found_by_name_without_accent() -> void:
	var old: CreatureData = CreatureFactory.from_species(&"slime")
	var adornment := ContentDB.adornment(&"amuleto_draconico")
	old.special_ability = adornment.ability.duplicate(true)
	old.special_ability.ability_name = "SÓPRO quente"
	SaveService._infer_birth_adornment(old)
	assert_str(String(old.birth_adornment_id)).is_equal("amuleto_draconico")


func test_prototype_save_keeps_the_creature_with_accented_content() -> void:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/saves/slot_0_prototipo.tres")
	assert_str(text).contains("species = \"Dragao do Fim (Filhote)\"")
	for old_path: String in SaveService.LEGACY_ITEM_PATHS:
		text = text.replace("path=\"%s\"" % old_path, "path=\"%s\"" % SaveService.LEGACY_ITEM_PATHS[old_path])
	var copy := create_temp_dir("name_match") + "/slot_0.tres"
	var file := FileAccess.open(copy, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var save := ResourceLoader.load(copy, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveGameData
	var creature: CreatureData = save.player_data.inventory.tamed_creatures[0]
	assert_bool(CreatureFactory.backfill_species_id(creature)).is_true()
	assert_str(String(creature.species_id)).is_equal("dragao_do_fim_filhote")
