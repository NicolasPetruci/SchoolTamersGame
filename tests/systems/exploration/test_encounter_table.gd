extends GdUnitTestSuite
## Ecossistema do litoral e sorteio do encontro escondido (Story 5.2).

const EcosystemScript := preload("res://resources/region/ecosystem_data.gd")
const TableScript := preload("res://systems/exploration/encounter_table.gd")
const SerializerScript := preload("res://systems/save/save_serializer.gd")
const ECOSYSTEM_PATH := "res://data/regions/region_1/ecosystem_litoral.tres"
const PERIODS: Array[int] = [CalendarState.Period.MANHA, CalendarState.Period.TARDE, CalendarState.Period.NOITE]
const BASES: Array[StringName] = [&"slime", &"lobo_sombrio", &"fera_vermelha"]


func _eco() -> EcosystemScript:
	return load(ECOSYSTEM_PATH)


func _config(chance: float) -> BalanceConfig:
	var c := BalanceConfig.new()
	c.encounter_chance_per_cell = chance
	return c


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## A espécie base de que a provisória é cópia: a única com o mesmo golpe e vida.
func _base_of(copy: CreatureData) -> CreatureData:
	for id in BASES:
		var base: CreatureData = ContentDB.species(id)
		if copy.creature_name.begins_with(base.creature_name + " ("):
			return base
	return null


# --- Dados ---

func test_ecosystem_has_sixteen_distinct_species_four_per_group() -> void:
	var eco := _eco()
	for group: Array[StringName] in [eco.morning, eco.afternoon, eco.night, eco.any_time]:
		assert_int(group.size()).is_equal(4)
	var seen := {}
	for id in eco.all_species():
		assert_bool(ContentDB.has_species(id)).override_failure_message(String(id)).is_true()
		seen[id] = true
	assert_int(seen.size()).is_equal(16)


func test_the_ids_are_the_stable_ones() -> void:
	var eco := _eco()
	var groups := {"manha": eco.morning, "tarde": eco.afternoon, "noite": eco.night, "qualquer": eco.any_time}
	for name: String in groups:
		var expected: Array[StringName] = []
		for i in range(1, 5):
			expected.append(StringName("litoral_%s_%d" % [name, i]))
		assert_array(groups[name]).is_equal(expected)


func test_the_litoral_map_points_to_its_ecosystem() -> void:
	var map: RegionMapData = load("res://data/regions/region_1/litoral.tres")
	assert_object(map.ecosystem).is_same(_eco())


func test_each_provisional_species_is_a_full_copy_of_a_current_one() -> void:
	var used := {}
	for id in _eco().all_species():
		var copy: CreatureData = ContentDB.species(id)
		var base := _base_of(copy)
		assert_object(base).override_failure_message(String(id)).is_not_null()
		used[base.creature_name] = true
		assert_int(copy.level).is_equal(base.level)
		assert_int(copy.vida.max_value).is_equal(base.vida.max_value)
		assert_int(copy.vigor.max_value).is_equal(base.vigor.max_value)
		assert_int(copy.movement).is_equal(base.movement)
		assert_array(copy.types).is_equal(base.types)
		assert_array(copy.arcane_affinities).is_equal(base.arcane_affinities)
		assert_array(copy.attacks.map(func(a: Resource) -> String: return a.attack_name)) \
				.is_equal(base.attacks.map(func(a: Resource) -> String: return a.attack_name))
		assert_bool(copy.special_ability == null).is_equal(base.special_ability == null)
		## Story 5.3: as provisórias põem ovo, com dias e chance por base.
		var egg: Array = {&"Slime": [3, 25], &"Fera Selvagem": [5, 15], &"Lobo": [7, 10]}[StringName(base.species)]
		assert_int(copy.hatch_days).is_equal(egg[0])
		assert_int(copy.egg_drop_chance).is_equal(egg[1])
	assert_int(used.size()).is_equal(3)


func test_every_period_has_variety() -> void:
	for period in PERIODS:
		var bases := {}
		for id in _eco().species_for(period):
			bases[_base_of(ContentDB.species(id)).creature_name] = true
		assert_int(bases.size()).is_equal(3)


func test_species_names_are_unique_across_the_content() -> void:
	var seen := {}
	for id in ContentDB.species_ids():
		var name: String = ContentDB.species(id).species.to_lower()
		assert_bool(seen.has(name)).override_failure_message("%s %s" % [id, name]).is_false()
		seen[name] = true


func test_the_provisional_species_stay_out_of_eggs_and_the_wild_pool() -> void:
	for id in _eco().all_species():
		assert_bool(StarterEggs.EGG_SPECIES.has(id)).is_false()
		assert_bool(BalanceConfig.current().wild_species_pool.has(id)).is_false()


func test_an_old_save_still_finds_the_original_species() -> void:
	for id in BASES:
		var creature := CreatureFactory.from_species(id)
		creature.species_id = &""
		assert_bool(CreatureFactory.backfill_species_id(creature)).is_true()
		assert_str(String(creature.species_id)).is_equal(String(id))


func test_a_provisional_creature_survives_a_save_round_trip() -> void:
	for id in _eco().all_species():
		var creature := CreatureFactory.from_species(id)
		var loaded: CreatureData = SerializerScript.creature_from_dict(SerializerScript.creature_to_dict(creature))
		assert_str(String(loaded.species_id)).is_equal(String(id))
		assert_str(loaded.creature_name).is_equal(creature.creature_name)
		assert_str(loaded.species).is_equal(creature.species)
		assert_int(loaded.level).is_equal(creature.level)


# --- Validação ---

func _copy_eco() -> EcosystemScript:
	var eco := EcosystemScript.new()
	var real := _eco()
	eco.morning = real.morning.duplicate()
	eco.afternoon = real.afternoon.duplicate()
	eco.night = real.night.duplicate()
	eco.any_time = real.any_time.duplicate()
	return eco


func test_the_real_ecosystem_is_valid() -> void:
	assert_array(Array(ContentDB.validate_ecosystem(_eco(), "litoral"))).is_empty()
	assert_array(Array(ContentDB.validate_ecosystems(ContentDB.REGIONS_DIR))).is_empty()


func test_validator_flags_an_unknown_species() -> void:
	var eco := _copy_eco()
	eco.night[2] = &"fantasma"
	var errors := ContentDB.validate_ecosystem(eco, "teste")
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("'fantasma', que nao existe")


func test_validator_flags_a_repeated_species() -> void:
	var eco := _copy_eco()
	eco.any_time[0] = eco.morning[0]
	var errors := ContentDB.validate_ecosystem(eco, "teste")
	assert_int(errors.size()).is_equal(1)
	assert_str(errors[0]).contains("repete a especie 'litoral_manha_1'")


func test_validator_flags_a_group_that_is_not_four() -> void:
	var eco := _copy_eco()
	eco.morning.remove_at(0)
	eco.afternoon.append(&"slime")
	var text := "\n".join(ContentDB.validate_ecosystem(eco, "teste"))
	assert_str(text).contains("com 3 especies em morning").contains("com 5 especies em afternoon")


# --- Sorteio ---

func test_each_period_draws_its_eight_and_never_another_period() -> void:
	var eco := _eco()
	for period in PERIODS:
		var expected := eco.species_for(period)
		assert_int(expected.size()).is_equal(8)
		var rng := _rng(100 + period)
		var drawn := {}
		for i in 600:
			var id := TableScript.roll(eco, period, rng, _config(1.0))
			assert_bool(expected.has(id)).override_failure_message("%s %s" % [period, id]).is_true()
			drawn[id] = true
		assert_int(drawn.size()).is_equal(8)


func test_chance_zero_never_and_chance_one_always() -> void:
	var rng := _rng(7)
	for i in 300:
		assert_str(String(TableScript.roll(_eco(), CalendarState.Period.TARDE, rng, _config(0.0)))).is_equal("")
		assert_str(String(TableScript.roll(_eco(), CalendarState.Period.TARDE, rng, _config(1.0)))).is_not_equal("")


func test_one_roll_for_the_chance_and_one_more_only_when_it_comes() -> void:
	var rng := _rng(42)
	var mirror := _rng(42)
	TableScript.roll(_eco(), CalendarState.Period.MANHA, rng, _config(0.0))
	mirror.randf()
	assert_int(rng.state).is_equal(mirror.state)
	TableScript.roll(_eco(), CalendarState.Period.MANHA, rng, _config(1.0))
	mirror.randf()
	mirror.randi_range(0, 7)
	assert_int(rng.state).is_equal(mirror.state)


func test_the_configured_rate_is_the_default() -> void:
	var config := BalanceConfig.current()
	assert_float(config.encounter_chance_per_cell).is_equal_approx(0.04, 0.0001)
	assert_int(config.encounter_grace_cells).is_equal(8)


func test_mixed_group_extras_come_only_from_the_period() -> void:
	var config := BalanceConfig.new()
	config.litter_chance = 0.0
	config.mixed_group_chance = 1.0
	var pool := _eco().species_for(CalendarState.Period.NOITE)
	var rng := _rng(3)
	for i in 40:
		var team := EncounterBuilder.build(&"litoral_noite_1", rng, config, pool)
		assert_int(team.size()).is_greater(1)
		assert_str(String(team[0].species_id)).is_equal("litoral_noite_1")
		for k in range(1, team.size()):
			assert_bool(pool.has(team[k].species_id)).is_true()
			assert_str(String(team[k].species_id)).is_not_equal("litoral_noite_1")
