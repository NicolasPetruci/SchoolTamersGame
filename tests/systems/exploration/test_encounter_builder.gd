extends GdUnitTestSuite
## EncounterBuilder (Story 1.11, FR15): até 4 inimigos, ninhada 1d4 (revisão:
## o 1d6 limitado a 4 pesava o 4) e grupo misto de outras espécies.


func _config(litter: float, mixed: float, pool: Array[StringName] = [&"slime", &"lobo_sombrio", &"fera_vermelha"]) -> BalanceConfig:
	var c := BalanceConfig.new()
	c.litter_chance = litter
	c.litter_die = 4
	c.mixed_group_chance = mixed
	c.mixed_group_extra_die = 2
	c.max_wild_enemies = 4
	c.wild_species_pool = pool
	return c


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _ids(team: Array[CreatureData]) -> Array:
	return team.map(func(c: CreatureData) -> StringName: return c.species_id)


func test_no_litter_no_mix_is_one() -> void:
	var team := EncounterBuilder.build(&"slime", _rng(1), _config(0.0, 0.0))
	assert_int(team.size()).is_equal(1)
	assert_str(String(team[0].species_id)).is_equal("slime")
	assert_int(team[0].vida.max_value).is_equal(ContentDB.species(&"slime").vida.max_value)


func test_litter_rolls_1d4_and_splits_life() -> void:
	var base: int = ContentDB.species(&"lobo_sombrio").vida.max_value
	var seen := {}
	for s in 200:
		var rng := _rng(s)
		var probe := _rng(s)
		probe.randf()
		var roll := probe.randi_range(1, 4)
		var team := EncounterBuilder.build(&"lobo_sombrio", rng, _config(1.0, 0.0))
		var expected := roll
		seen[roll] = true
		assert_int(team.size()).is_equal(expected)
		for c in team:
			assert_str(String(c.species_id)).is_equal("lobo_sombrio")
			if expected > 1:
				assert_int(c.vida.max_value).is_equal(maxi(1, base / expected))
	assert_array(seen.keys()).contains_exactly_in_any_order([1, 2, 3, 4])


func test_bigger_die_is_still_capped_at_four() -> void:
	var config := _config(1.0, 0.0)
	config.litter_die = 6
	for s in 100:
		assert_int(EncounterBuilder.build(&"slime", _rng(s), config).size()).is_less_equal(4)


func test_mixed_group_adds_other_species_within_cap() -> void:
	var seen_mixed := false
	for s in 200:
		var team := EncounterBuilder.build(&"slime", _rng(s), _config(0.5, 1.0))
		assert_int(team.size()).is_less_equal(4)
		var ids := _ids(team)
		var litter: int = ids.count(&"slime")
		var extras := team.size() - litter
		if litter < 4:
			assert_int(extras).is_between(1, 2)  # 1d2 (moeda)
			seen_mixed = true
		for id in ids.slice(litter):
			assert_str(String(id)).is_not_equal("slime")
	assert_bool(seen_mixed).is_true()


func test_single_species_pool_never_mixes() -> void:
	var pool: Array[StringName] = [&"slime"]
	for s in 50:
		var team := EncounterBuilder.build(&"slime", _rng(s), _config(0.0, 1.0, pool))
		assert_int(team.size()).is_equal(1)


## O randf do misto só é gasto se ainda couber alguém e houver outra espécie:
## depois do encontro, o RNG está onde estaria só com as rolagens da ninhada.
func test_mixed_roll_is_skipped_when_it_cannot_happen() -> void:
	var pool: Array[StringName] = [&"slime"]
	var rng := _rng(7)
	var probe := _rng(7)
	EncounterBuilder.build(&"slime", rng, _config(0.0, 1.0, pool))
	probe.randf()  # só a da ninhada
	assert_float(rng.randf()).is_equal(probe.randf())


func test_unknown_species_gives_empty_team() -> void:
	assert_array(EncounterBuilder.build(&"nao_existe", _rng(1), _config(1.0, 1.0))).is_empty()


func test_same_seed_same_encounter() -> void:
	for s in 20:
		var a := EncounterBuilder.build(&"slime", _rng(s), _config(0.5, 0.5))
		var b := EncounterBuilder.build(&"slime", _rng(s), _config(0.5, 0.5))
		assert_array(_ids(a)).is_equal(_ids(b))
		assert_array(a.map(func(c: CreatureData) -> int: return c.vida.max_value)).is_equal(b.map(func(c: CreatureData) -> int: return c.vida.max_value))
