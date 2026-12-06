extends GdUnitTestSuite
## CreatureFactory (Story 1.11): cópia da espécie + nível, modelo intacto.


func test_copy_is_deep_and_template_untouched() -> void:
	var template: CreatureData = ContentDB.species(&"slime")
	var vida_max := template.vida.max_value
	var copy := CreatureFactory.from_species(&"slime")
	assert_object(copy).is_not_same(template)
	assert_object(copy.vida).is_not_same(template.vida)
	assert_object(copy.attributes).is_not_same(template.attributes)
	copy.vida.modify(-5)
	copy.attributes.combate = 5
	assert_int(template.vida.max_value).is_equal(vida_max)
	assert_int(template.vida.current_value).is_equal(vida_max)
	assert_str(String(copy.species_id)).is_equal("slime")
	assert_str(String(template.species_id)).is_empty()


func test_level_up_applies_growth() -> void:
	var template: CreatureData = ContentDB.species(&"slime")
	var level_before := template.level
	var vida_before := template.vida.max_value
	var copy := CreatureFactory.from_species(&"slime", level_before + 2)
	assert_int(copy.level).is_equal(level_before + 2)
	assert_int(copy.vida.max_value).is_equal(vida_before + 2 * BalanceConfig.current().creature_vida_per_level)
	# o modelo não subiu junto
	assert_int(template.level).is_equal(level_before)
	assert_int(template.vida.max_value).is_equal(vida_before)


func test_lower_or_zero_level_keeps_template_level() -> void:
	var template: CreatureData = ContentDB.species(&"lobo_sombrio")
	assert_int(CreatureFactory.from_species(&"lobo_sombrio").level).is_equal(template.level)
	assert_int(CreatureFactory.from_species(&"lobo_sombrio", 1).level).is_equal(template.level)


func test_unknown_species_is_null() -> void:
	assert_object(CreatureFactory.from_species(&"nao_existe")).is_null()


# --- Save antigo sem species_id (revisão da Story 2.7) ---

const OLD_SAVE_PATH := "user://test_backfill_species_id.tres"


func after_test() -> void:
	if FileAccess.file_exists(OLD_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OLD_SAVE_PATH))


## Como a Fagulha de antes da 2.7: cópia do .tres (sem species_id), salva e
## carregada pelo PlayerData; depois de evoluir o nome muda, a linha não.
func test_old_save_starter_gets_species_id_back() -> void:
	var old: CreatureData = load("res://data/species/dragao_do_fim_filhote.tres").duplicate(true)
	old.species = "Dragao do Fim (Desenvolvido)"
	var player := PlayerData.new()
	player.inventory.add_creature(old)
	assert_int(ResourceSaver.save(player.duplicate(true), OLD_SAVE_PATH)).is_equal(OK)
	var loaded := ResourceLoader.load(OLD_SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	var creature: CreatureData = loaded.inventory.tamed_creatures[0]
	assert_str(String(creature.species_id)).is_empty()
	assert_bool(CreatureFactory.backfill_species_id(creature)).is_true()
	assert_str(String(creature.species_id)).is_equal("dragao_do_fim_filhote")


func test_backfill_by_species_name_without_line() -> void:
	var old: CreatureData = ContentDB.species(&"slime").duplicate(true)
	assert_bool(CreatureFactory.backfill_species_id(old)).is_true()
	assert_str(String(old.species_id)).is_equal("slime")


func test_backfill_keeps_existing_id_and_ignores_unknown() -> void:
	var known := CreatureFactory.from_species(&"slime")
	assert_bool(CreatureFactory.backfill_species_id(known)).is_false()
	assert_str(String(known.species_id)).is_equal("slime")
	var unknown := CreatureData.new()
	unknown.species = "Especie que nao existe"
	assert_bool(CreatureFactory.backfill_species_id(unknown)).is_false()
	assert_str(String(unknown.species_id)).is_empty()


# --- XP coerente com o nível (Story 3.5) ---

func test_new_creature_starts_with_the_xp_of_its_level() -> void:
	assert_int(CreatureFactory.from_species(&"lobo_negro_do_mar", 5).current_xp).is_equal(1000)
	assert_int(CreatureFactory.from_species(&"lobo_negro_do_mar").current_xp).is_equal(0)
	## O modelo do slime já nasce no Nv 3.
	var slime := CreatureFactory.from_species(&"slime")
	assert_int(slime.current_xp).is_equal(XpCurve.total_for_level(slime.level))
