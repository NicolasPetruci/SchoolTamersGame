extends GdUnitTestSuite
## Ninhos (Story 5.3): cheio, vazio, a volta do ovo, o save e o ciclo do ovo.

const ECOSYSTEM_PATH := "res://data/regions/region_1/ecosystem_litoral.tres"
const NEST := &"litoral_ninho_1"


func _eco() -> EcosystemData:
	return load(ECOSYSTEM_PATH)


func _rng(seed_value := 5) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _player(day := 1) -> PlayerData:
	var p := PlayerData.new()
	p.calendar.day = day
	return p


func _load(player: PlayerData) -> PlayerData:
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(player)))
	return SaveSerializer.player_from_dict(d)


func test_a_full_nest_gives_one_egg_to_the_incubator_and_empties() -> void:
	var p := _player(3)
	var found: Array = []
	var listener := func(egg: EggState, source: StringName) -> void: found.append([egg, source])
	GameEvents.egg_found.connect(listener)
	assert_bool(NestSpawner.is_full(p, NEST)).is_true()
	var egg := NestSpawner.take(p, NEST, _eco(), _rng())
	assert_object(egg).is_not_null()
	assert_array(p.hatchery.eggs).is_equal([egg])
	assert_bool(_eco().all_species().has(egg.species_id)).is_true()
	assert_int(egg.days_left).is_equal(ContentDB.species(egg.species_id).hatch_days)
	assert_int(egg.incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_bool(NestSpawner.is_full(p, NEST)).is_false()
	assert_int(NestSpawner.days_left(p, NEST)).is_equal(7)
	assert_object(NestSpawner.take(p, NEST, _eco(), _rng())).is_null()
	assert_int(p.hatchery.eggs.size()).is_equal(1)
	GameEvents.egg_found.disconnect(listener)
	assert_array(found).is_equal([[egg, &"nest"]])


func test_the_nest_refills_after_seven_days_across_the_month() -> void:
	var p := _player(27)
	NestSpawner.take(p, NEST, _eco(), _rng())
	p.calendar.day = 33
	assert_int(NestSpawner.days_left(p, NEST)).is_equal(1)
	assert_bool(NestSpawner.is_full(p, NEST)).is_false()
	p.calendar.day = 34
	assert_bool(NestSpawner.is_full(p, NEST)).is_true()
	assert_object(NestSpawner.take(p, NEST, _eco(), _rng())).is_not_null()
	assert_int(p.nests_taken[NEST]).is_equal(34)


func test_each_nest_counts_on_its_own() -> void:
	var p := _player()
	NestSpawner.take(p, NEST, _eco(), _rng())
	assert_bool(NestSpawner.is_full(p, &"litoral_ninho_2")).is_true()


func test_every_ecosystem_species_can_come_out_of_a_nest() -> void:
	var p := _player()
	var rng := _rng(11)
	var seen := {}
	for i in 600:
		p.nests_taken.clear()
		seen[NestSpawner.take(p, NEST, _eco(), rng).species_id] = true
	assert_int(seen.size()).is_equal(16)


func test_a_future_harvest_day_does_not_lock_the_nest() -> void:
	var p := _player(5)
	p.nests_taken[NEST] = 1000
	assert_bool(NestSpawner.is_full(p, NEST)).is_true()


func test_the_save_keeps_the_nests() -> void:
	var p := _player(9)
	NestSpawner.take(p, NEST, _eco(), _rng())
	var back := _load(p)
	assert_dict(back.nests_taken).is_equal({NEST: 9})
	assert_int(NestSpawner.days_left(back, NEST)).is_equal(7)


func test_an_old_save_opens_with_full_nests() -> void:
	var d := SaveSerializer.player_to_dict(_player(9))
	d.erase("nests_taken")
	var back := SaveSerializer.player_from_dict(d)
	assert_dict(back.nests_taken).is_empty()
	assert_bool(NestSpawner.is_full(back, NEST)).is_true()


func test_garbage_in_the_nests_is_dropped() -> void:
	var d := SaveSerializer.player_to_dict(_player(9))
	d["nests_taken"] = {"": 3, "a": "x", "b": 0, "c": -2, "d": 10, "e": null, "f": 4.0}
	assert_dict(SaveSerializer.player_from_dict(d).nests_taken).is_equal({&"f": 4})
	for junk: Variant in [null, "x", 3, [1, 2]]:
		d["nests_taken"] = junk
		assert_dict(SaveSerializer.player_from_dict(d).nests_taken).is_empty()


func test_a_nest_egg_goes_all_the_way_to_a_saved_creature() -> void:
	var p := _player()
	p.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	var egg := NestSpawner.take(p, NEST, _eco(), _rng())
	var type := EggFactory.incubator_type_for(egg.species_id)
	p.economy = EconomyState.new()
	p.economy.coins = 1000
	assert_str(Hatchery.rent_paid(p, type)).is_equal("")
	assert_str(Hatchery.place(p.hatchery, egg, type)).is_equal("")
	var loaded := _load(p)
	egg = loaded.hatchery.eggs[0]
	for i in 10:
		Hatchery.on_day_advanced(loaded.hatchery)
	assert_bool(Hatchery.is_ready(egg)).is_true()
	var species_id := egg.species_id
	var born := Hatchery.hatch(loaded.hatchery, egg, "Areia", loaded.inventory)
	assert_object(born).is_not_null()
	assert_array(loaded.hatchery.eggs).is_empty()
	var again := _load(loaded)
	var saved: CreatureData = again.inventory.tamed_creatures[1]
	assert_str(String(saved.species_id)).is_equal(String(species_id))
	assert_str(saved.creature_name).is_equal("Areia")
	assert_int(saved.sex).is_equal(CreatureData.Sex.NONE)


func test_adornments_and_synergy_work_with_a_provisional_species() -> void:
	var p := _player()
	p.calendar.day = 1
	var egg := EggFactory.from_species(&"litoral_manha_2")
	Hatchery.add_egg(p.hatchery, egg)
	var type := EggFactory.incubator_type_for(egg.species_id)
	assert_int(type).is_greater_equal(0)
	Hatchery.rent(p.hatchery, type)
	Hatchery.place(p.hatchery, egg, type)
	var fitting := 0
	for id in ContentDB.adornment_ids():
		if Hatchery.fits(egg, ContentDB.adornment(id)):
			fitting += 1
	assert_int(fitting).is_greater(0)
	assert_int(BalanceConfig.current().synergy_bonus(egg.species_id, &"mago")).is_equal(0)
