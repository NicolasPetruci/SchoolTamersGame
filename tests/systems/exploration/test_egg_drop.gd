extends GdUnitTestSuite
## Sexo e rolagem do ovo (Story 5.3), sem cena.


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _creature(chance: int) -> CreatureData:
	var c := CreatureFactory.from_species(&"litoral_manha_1")
	c.egg_drop_chance = chance
	return c


## Um seed cujo 1º 1d100 dá `natural`.
func _rng_giving(natural: int) -> RandomNumberGenerator:
	for seed_value in 5000:
		if _rng(seed_value).randi_range(1, 100) == natural:
			return _rng(seed_value)
	return null


func test_sexes_are_split_about_half_and_one_roll_each() -> void:
	var team: Array[CreatureData] = []
	for i in 400:
		team.append(CreatureData.new())
	var rng := _rng(21)
	var mirror := _rng(21)
	EggDrop.assign_sexes(team, rng)
	var females := 0
	for c in team:
		assert_int(c.sex).is_not_equal(CreatureData.Sex.NONE)
		females += 1 if c.sex == CreatureData.Sex.FEMALE else 0
		mirror.randf()
	assert_int(females).is_between(160, 240)
	assert_int(rng.state).is_equal(mirror.state)


func test_the_female_chance_comes_from_the_balance() -> void:
	var config := BalanceConfig.new()
	var team: Array[CreatureData] = [CreatureData.new()]
	config.wild_female_chance = 0.0
	EggDrop.assign_sexes(team, _rng(1), config)
	assert_int(team[0].sex).is_equal(CreatureData.Sex.MALE)
	config.wild_female_chance = 1.0
	EggDrop.assign_sexes(team, _rng(1), config)
	assert_int(team[0].sex).is_equal(CreatureData.Sex.FEMALE)


func test_species_and_builder_never_set_a_sex() -> void:
	for id in ContentDB.species_ids():
		assert_int(ContentDB.species(id).sex).is_equal(CreatureData.Sex.NONE)
	for c in EncounterBuilder.build(&"slime", _rng(2)):
		assert_int(c.sex).is_equal(CreatureData.Sex.NONE)


func test_success_is_natural_up_to_the_chance() -> void:
	for case: Array in [[10, 10, true], [10, 11, false], [25, 25, true], [25, 26, false], [10, 1, true], [25, 100, false]]:
		var result := EggDrop.roll(_creature(case[0]), _rng_giving(case[1]))
		assert_dict(result).is_equal({"natural": case[1], "chance": case[0], "success": case[2]})


func test_grant_puts_one_egg_per_drop_in_the_incubator() -> void:
	var p := PlayerData.new()
	var drops: Array[StringName] = [&"litoral_manha_1", &"litoral_noite_1", &"slime", &"fantasma"]
	var eggs := EggDrop.grant(p, drops)
	assert_int(eggs.size()).is_equal(2)
	assert_array(p.hatchery.eggs).is_equal(eggs)
	assert_str(String(eggs[1].species_id)).is_equal("litoral_noite_1")
	assert_array(EggDrop.grant(null, drops)).is_empty()
