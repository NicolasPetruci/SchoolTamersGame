extends GdUnitTestSuite
## EncounterBuilder (Story 1.11, FR15): até 4 inimigos, ninhada 1d6 limitada a
## 4 e grupo misto de outras espécies.


func _config(litter: float, mixed: float, pool: Array[StringName] = [&"slime", &"lobo_sombrio", &"fera_vermelha"]) -> BalanceConfig:
	var c := BalanceConfig.new()
	c.litter_chance = litter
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


func test_litter_is_capped_at_four_and_splits_life() -> void:
	var base: int = ContentDB.species(&"lobo_sombrio").vida.max_value
	var seen_cap := false
	for s in 200:
		var rng := _rng(s)
		var probe := _rng(s)
		probe.randf()
		var roll := probe.randi_range(1, 6)
		var team := EncounterBuilder.build(&"lobo_sombrio", rng, _config(1.0, 0.0))
		var expected := mini(roll, 4)
		assert_int(team.size()).is_equal(expected)
		for c in team:
			assert_str(String(c.species_id)).is_equal("lobo_sombrio")
			if expected > 1:
				assert_int(c.vida.max_value).is_equal(maxi(1, base / expected))
		if roll >= 5:
			seen_cap = true
	assert_bool(seen_cap).is_true()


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


func test_same_seed_same_encounter() -> void:
	var a := _ids(EncounterBuilder.build(&"slime", _rng(42), _config(0.5, 0.5)))
	var b := _ids(EncounterBuilder.build(&"slime", _rng(42), _config(0.5, 0.5)))
	assert_array(a).is_equal(b)
