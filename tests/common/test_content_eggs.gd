extends GdUnitTestSuite
## Validador e conteúdo dos ovos das espécies (Story 5.3).

const EcosystemScript := preload("res://resources/region/ecosystem_data.gd")
const FIXTURES := "res://tests/fixtures/content/species_egg/"


func test_validator_refuses_bad_drop_chance_and_chance_without_hatch_days() -> void:
	var errors := ContentDB.validate(FIXTURES)
	var text := "\n".join(errors)
	assert_int(errors.size()).is_equal(3)
	assert_str(text).contains("'chance_baixa' com egg_drop_chance 5")
	assert_str(text).contains("'chance_alta' com egg_drop_chance 30")
	assert_str(text).contains("'sem_choco' solta ovo (egg_drop_chance 15) sem hatch_days")


func test_validator_refuses_an_ecosystem_species_that_lays_no_egg() -> void:
	var eco: EcosystemScript = load("res://data/regions/region_1/ecosystem_litoral.tres").duplicate(true)
	eco.morning = eco.morning.duplicate()
	eco.morning[0] = &"slime"
	var errors := ContentDB.validate_ecosystem(eco, "teste")
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("'slime', que nao poe ovo")


func test_only_the_provisional_species_drop_eggs() -> void:
	for id: StringName in [&"slime", &"lobo_sombrio", &"fera_vermelha"]:
		assert_int(ContentDB.species(id).egg_drop_chance).is_equal(0)
		assert_int(ContentDB.species(id).hatch_days).is_equal(0)
	for id in StarterEggs.EGG_SPECIES:
		assert_int(ContentDB.species(id).egg_drop_chance).is_equal(0)
		assert_int(ContentDB.species(id).hatch_days).is_equal(5)


func test_the_balance_numbers() -> void:
	var config: BalanceConfig = load("res://data/balance/balance.tres")
	assert_int(config.nest_refill_days).is_equal(7)
	assert_float(config.wild_female_chance).is_equal_approx(0.5, 0.0001)
