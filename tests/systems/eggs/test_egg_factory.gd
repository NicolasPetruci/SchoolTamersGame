extends GdUnitTestSuite
## EggFactory (Story 3.2): o ovo nasce do hatch_days da espécie, fora da
## incubadora; espécie sem ovo ou desconhecida dá null.

const T := CreatureType.Type


func test_the_four_egg_species_give_5_day_eggs() -> void:
	for id in StarterEggs.EGG_SPECIES:
		var egg := EggFactory.from_species(id)
		assert_object(egg).is_not_null()
		assert_str(String(egg.species_id)).is_equal(String(id))
		assert_int(egg.days_left).is_equal(5)
		assert_int(egg.incubator_type).is_equal(-1)


func test_species_without_egg_and_unknown_give_null() -> void:
	assert_object(EggFactory.from_species(&"slime")).is_null()
	assert_object(EggFactory.from_species(&"nao_existe")).is_null()


func test_incubator_type_is_the_first_species_type() -> void:
	assert_int(EggFactory.incubator_type_for(&"dragao_do_fim_filhote")).is_equal(T.DRACONICOS)
	assert_int(EggFactory.incubator_type_for(&"lobo_negro_do_mar")).is_equal(T.BESTAS)
	assert_int(EggFactory.incubator_type_for(&"serpente_basilisco")).is_equal(T.BESTAS)
	assert_int(EggFactory.incubator_type_for(&"tartaruga_de_cristal")).is_equal(T.GOLENS)
	assert_int(EggFactory.incubator_type_for(&"nao_existe")).is_equal(-1)


func test_species_have_no_hatch_climate_yet() -> void:
	for id in StarterEggs.EGG_SPECIES:
		assert_int(ContentDB.species(id).hatch_climate).is_equal(-1)
