extends GdUnitTestSuite
## Hatchery (Story 3.2, FR28): aluguel, pôr o ovo na incubadora certa, contar
## os dias (incubadora ou clima), ovo pronto e nascimento com nome no time.

const T := CreatureType.Type

var state: HatcheryState
var climate_backup: int


func before_test() -> void:
	state = HatcheryState.new()
	climate_backup = ContentDB.species(&"lobo_negro_do_mar").hatch_climate


func after_test() -> void:
	ContentDB.species(&"lobo_negro_do_mar").hatch_climate = climate_backup


func _egg(id: StringName = &"lobo_negro_do_mar") -> EggState:
	var egg := EggFactory.from_species(id)
	Hatchery.add_egg(state, egg)
	return egg


func _days(n: int, climate: int = -1) -> Array:
	var ready: Array = []
	for i in n:
		ready.append_array(Hatchery.on_day_advanced(state, climate))
	return ready


func test_rent_and_its_refusals() -> void:
	assert_str(Hatchery.rent(state, T.BESTAS)).is_empty()
	assert_array(state.rented_incubators).is_equal([T.BESTAS])
	assert_str(Hatchery.rent(state, T.BESTAS)).is_equal(Hatchery.ERR_ALREADY_RENTED)
	assert_str(Hatchery.rent(state, 11)).is_equal(Hatchery.ERR_BAD_TYPE)
	assert_str(Hatchery.rent(state, -1)).is_equal(Hatchery.ERR_BAD_TYPE)


func test_rent_cost_lives_in_balance() -> void:
	assert_int(BalanceConfig.current().incubator_rent_cost).is_equal(50)
	assert_str(FileAccess.get_file_as_string(BalanceConfig.DEFAULT_PATH)).contains("incubator_rent_cost = 50")


func test_place_refusals_with_reason() -> void:
	var lobo := _egg()
	assert_str(Hatchery.place(state, lobo, T.BESTAS)).is_equal(Hatchery.ERR_NOT_RENTED)
	Hatchery.rent(state, T.GOLENS)
	assert_str(Hatchery.place(state, lobo, T.GOLENS)).is_equal(Hatchery.ERR_WRONG_TYPE)
	Hatchery.rent(state, T.BESTAS)
	assert_str(Hatchery.place(state, lobo, T.BESTAS)).is_empty()
	assert_int(lobo.incubator_type).is_equal(T.BESTAS)
	var serpente := _egg(&"serpente_basilisco")
	assert_str(Hatchery.place(state, serpente, T.BESTAS)).is_equal(Hatchery.ERR_OCCUPIED)
	var stranger := EggFactory.from_species(&"lobo_negro_do_mar")
	assert_str(Hatchery.place(state, stranger, T.BESTAS)).is_equal(Hatchery.ERR_NO_EGG)


func test_five_days_in_the_right_incubator() -> void:
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	assert_array(_days(4)).is_empty()
	assert_int(lobo.days_left).is_equal(1)
	assert_bool(Hatchery.is_ready(lobo)).is_false()
	var ready := _days(1)
	assert_array(ready).is_equal([lobo])
	assert_bool(Hatchery.is_ready(lobo)).is_true()
	## Nunca negativo, e não "fica pronto" de novo.
	assert_array(_days(3)).is_empty()
	assert_int(lobo.days_left).is_equal(0)


func test_egg_outside_does_not_count() -> void:
	var lobo := _egg()
	_days(3)
	assert_int(lobo.days_left).is_equal(5)


func test_removed_egg_stops_counting_and_frees_the_incubator() -> void:
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	_days(2)
	Hatchery.remove(state, lobo)
	assert_int(lobo.incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_object(Hatchery.occupant(state, T.BESTAS)).is_null()
	_days(2)
	assert_int(lobo.days_left).is_equal(3)


func test_ready_egg_cannot_be_moved() -> void:
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	_days(5)
	assert_str(Hatchery.place(state, lobo, T.BESTAS)).is_equal(Hatchery.ERR_EGG_READY)


func test_right_climate_counts_outside_the_incubator() -> void:
	ContentDB.species(&"lobo_negro_do_mar").hatch_climate = 3
	var lobo := _egg()
	_days(2, 1)
	assert_int(lobo.days_left).is_equal(5)
	_days(2, 3)
	assert_int(lobo.days_left).is_equal(3)
	## Sem clima no jogo (-1), nada conta fora.
	_days(2)
	assert_int(lobo.days_left).is_equal(3)


func test_hatch_gives_named_creature_to_the_team() -> void:
	var inventory := InventoryData.new()
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	assert_str(Hatchery.hatch_error(state, lobo, "Breu", inventory)).is_equal(Hatchery.ERR_NOT_READY)
	assert_object(Hatchery.hatch(state, lobo, "Breu", inventory)).is_null()
	_days(5)
	assert_str(Hatchery.hatch_error(state, lobo, " ", inventory)).is_equal(StarterEggs.ERR_NAME_EMPTY)
	var creature := Hatchery.hatch(state, lobo, "  Breu ", inventory)
	assert_object(creature).is_not_null()
	assert_str(creature.creature_name).is_equal("Breu")
	assert_str(String(creature.species_id)).is_equal("lobo_negro_do_mar")
	assert_array(inventory.tamed_creatures).contains([creature])
	assert_array(state.eggs).is_empty()
	assert_object(Hatchery.occupant(state, T.BESTAS)).is_null()
	assert_array(state.rented_incubators).is_equal([T.BESTAS])


func test_full_team_keeps_the_egg_waiting() -> void:
	var inventory := InventoryData.new()
	for i in InventoryData.MAX_TAMED_CREATURES:
		inventory.add_creature(CreatureFactory.from_species(&"slime"))
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	_days(5)
	assert_str(Hatchery.hatch_error(state, lobo, "Breu", inventory)).is_equal(Hatchery.ERR_TEAM_FULL)
	assert_object(Hatchery.hatch(state, lobo, "Breu", inventory)).is_null()
	assert_array(state.eggs).is_equal([lobo])
	assert_bool(Hatchery.is_ready(lobo)).is_true()


func test_add_egg_ignores_null_and_duplicates() -> void:
	var lobo := _egg()
	Hatchery.add_egg(state, lobo)
	Hatchery.add_egg(state, null)
	assert_int(state.eggs.size()).is_equal(1)


## Revisão da 3.2: com o time cheio, o ovo pronto sai da incubadora e espera
## na mão (senão Lobo e Serpente, que usam Bestas, ficavam travados).
func test_ready_egg_can_leave_the_incubator_and_hatch_from_hand() -> void:
	var inventory := InventoryData.new()
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	_days(5)
	Hatchery.remove(state, lobo)
	assert_int(lobo.incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_object(Hatchery.occupant(state, T.BESTAS)).is_null()
	assert_bool(Hatchery.is_ready(lobo)).is_true()
	var serpente := _egg(&"serpente_basilisco")
	assert_str(Hatchery.place(state, serpente, T.BESTAS)).is_empty()
	assert_object(Hatchery.hatch(state, lobo, "Breu", inventory)).is_not_null()


func test_egg_of_removed_species_is_refused_with_reason() -> void:
	var orphan := EggState.new()
	orphan.species_id = &"especie_que_saiu"
	orphan.days_left = 0
	Hatchery.add_egg(state, orphan)
	assert_str(Hatchery.hatch_error(state, orphan, "X", InventoryData.new())).is_equal(Hatchery.ERR_NO_SPECIES)
