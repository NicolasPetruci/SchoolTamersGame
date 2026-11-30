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
	assert_int(copy.vida.max_value).is_equal(vida_before + 2 * template.growth.vida_per_level)
	# o modelo não subiu junto
	assert_int(template.level).is_equal(level_before)
	assert_int(template.vida.max_value).is_equal(vida_before)


func test_lower_or_zero_level_keeps_template_level() -> void:
	var template: CreatureData = ContentDB.species(&"lobo_sombrio")
	assert_int(CreatureFactory.from_species(&"lobo_sombrio").level).is_equal(template.level)
	assert_int(CreatureFactory.from_species(&"lobo_sombrio", 1).level).is_equal(template.level)


func test_unknown_species_is_null() -> void:
	assert_object(CreatureFactory.from_species(&"nao_existe")).is_null()
