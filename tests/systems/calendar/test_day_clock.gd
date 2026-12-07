extends GdUnitTestSuite
## Dia mínimo (Story 3.2, retro do Epic 2): CalendarState só com o dia, o
## DayClock que o avança, o GameEvents e o estado de tempo garantido no save.


func test_day_starts_at_1_and_advance_adds_one() -> void:
	var calendar := CalendarState.new()
	assert_int(calendar.day).is_equal(1)
	assert_int(DayClock.advance(calendar)).is_equal(2)
	assert_int(DayClock.advance(calendar)).is_equal(3)
	assert_int(calendar.day).is_equal(3)


func test_game_events_has_the_signals() -> void:
	assert_bool(GameEvents.has_signal("day_advanced")).is_true()
	assert_bool(GameEvents.has_signal("egg_hatched")).is_true()


func test_old_save_gets_calendar_and_hatchery() -> void:
	var data := PlayerData.new()
	data.calendar = null
	data.hatchery = null
	assert_bool(Hatchery.ensure_state(data)).is_true()
	assert_int(data.calendar.day).is_equal(1)
	assert_array(data.hatchery.eggs).is_empty()
	assert_array(data.hatchery.rented_incubators).is_empty()
	## Já com estado, não mexe.
	assert_bool(Hatchery.ensure_state(data)).is_false()


func test_save_round_trip_keeps_day_eggs_and_rentals() -> void:
	var data := PlayerData.new()
	Hatchery.ensure_state(data)
	data.calendar.day = 7
	data.hatchery.rented_incubators.append(CreatureType.Type.BESTAS)
	var egg := EggFactory.from_species(&"lobo_negro_do_mar")
	egg.days_left = 2
	egg.incubator_type = CreatureType.Type.BESTAS
	data.hatchery.eggs.append(egg)
	var path := "user://test_hatchery_roundtrip.tres"
	assert_int(ResourceSaver.save(data.duplicate(true), path)).is_equal(OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_int(loaded.calendar.day).is_equal(7)
	assert_array(loaded.hatchery.rented_incubators).is_equal([CreatureType.Type.BESTAS])
	assert_int(loaded.hatchery.eggs.size()).is_equal(1)
	assert_str(String(loaded.hatchery.eggs[0].species_id)).is_equal("lobo_negro_do_mar")
	assert_int(loaded.hatchery.eggs[0].days_left).is_equal(2)
	assert_int(loaded.hatchery.eggs[0].incubator_type).is_equal(CreatureType.Type.BESTAS)


## Save de verdade de antes da 3.2 (.tres sem os campos): abre no dia 1, sem ovos.
func test_real_old_save_loads_with_day_1_and_no_eggs() -> void:
	var loaded := ResourceLoader.load("res://tests/fixtures/saves/player_antes_da_3_2.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	assert_str(loaded.player_name).is_equal("Lia")
	Hatchery.ensure_state(loaded)
	assert_object(loaded.calendar).is_not_null()
	assert_int(loaded.calendar.day).is_equal(1)
	assert_array(loaded.hatchery.eggs).is_empty()
	assert_array(loaded.hatchery.rented_incubators).is_empty()


## Story 3.3: save de antes do adorno (ovo sem adornment_id) abre sem adorno.
func test_egg_saved_before_3_3_has_no_adornment() -> void:
	var loaded := ResourceLoader.load("res://tests/fixtures/saves/player_ovo_antes_da_3_3.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	assert_int(loaded.hatchery.eggs.size()).is_equal(1)
	assert_str(String(loaded.hatchery.eggs[0].adornment_id)).is_empty()
	assert_int(loaded.hatchery.eggs[0].days_left).is_equal(3)


## Story 3.3: ida e volta pelo .tres do protótipo (o caminho da importação
## da 4.1; o JSON tem o seu teste no test_save_serializer) mantém o adorno no
## ovo e o da bolsa como o mesmo do ContentDB (a bolsa empilha por referência).
func test_save_round_trip_keeps_adornments() -> void:
	var data := PlayerData.new()
	Hatchery.ensure_state(data)
	var entalhe: AdornmentData = ContentDB.adornment(&"entalhe_de_bestas")
	data.inventory.add_item(entalhe, 2)
	var egg := EggFactory.from_species(&"lobo_negro_do_mar")
	Hatchery.add_egg(data.hatchery, egg)
	egg.incubator_type = CreatureType.Type.BESTAS
	assert_str(Hatchery.apply_adornment(data.hatchery, egg, entalhe, data.inventory)).is_empty()
	var path := "user://test_adornment_roundtrip.tres"
	assert_int(ResourceSaver.save(data.duplicate(true), path)).is_equal(OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_str(String(loaded.hatchery.eggs[0].adornment_id)).is_equal("entalhe_de_bestas")
	assert_object(loaded.inventory.general_items[0].item).is_same(entalhe)
	assert_int(loaded.inventory.count_of(entalhe)).is_equal(1)
	## Depois do load, ganhar outro empilha na mesma pilha.
	loaded.inventory.add_item(ContentDB.adornment(&"entalhe_de_bestas"))
	assert_int(loaded.inventory.general_items.size()).is_equal(1)
