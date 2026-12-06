extends GdUnitTestSuite
## Hatchery (Story 3.2, FR28): aluguel, pôr o ovo na incubadora certa, contar
## os dias (incubadora ou clima), ovo pronto e nascimento com nome no time.

const T := CreatureType.Type

var state: HatcheryState
var climate_backup: int
var combate_backup: int


func before_test() -> void:
	state = HatcheryState.new()
	climate_backup = ContentDB.species(&"lobo_negro_do_mar").hatch_climate
	combate_backup = ContentDB.species(&"lobo_negro_do_mar").attributes.combate


func after_test() -> void:
	ContentDB.species(&"lobo_negro_do_mar").hatch_climate = climate_backup
	ContentDB.species(&"lobo_negro_do_mar").attributes.combate = combate_backup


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


## Story 3.4: com o time cheio, a criatura nasce e vai para o estábulo.
func test_full_team_sends_the_newborn_to_the_stable() -> void:
	var inventory := InventoryData.new()
	for i in InventoryData.MAX_TAMED_CREATURES:
		inventory.add_creature(CreatureFactory.from_species(&"slime"))
	var team_before := inventory.tamed_creatures.duplicate()
	var lobo := _egg()
	Hatchery.rent(state, T.BESTAS)
	Hatchery.place(state, lobo, T.BESTAS)
	_days(5)
	assert_str(Hatchery.hatch_error(state, lobo, "Breu", inventory)).is_empty()
	var creature := Hatchery.hatch(state, lobo, "Breu", inventory)
	assert_object(creature).is_not_null()
	assert_array(inventory.tamed_creatures).is_equal(team_before)
	assert_array(inventory.stable_creatures).is_equal([creature])
	assert_array(state.eggs).is_empty()
	assert_object(Hatchery.occupant(state, T.BESTAS)).is_null()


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


# --- Adornos (Story 3.3, FR29) ---

func _adorn(id: StringName) -> AdornmentData:
	return ContentDB.adornment(id)


## Revisão da 3.3: adorno só vai em ovo que está na incubadora do tipo dele.
func _incubated(id: StringName = &"lobo_negro_do_mar") -> EggState:
	var egg := _egg(id)
	egg.incubator_type = EggFactory.incubator_type_for(id)
	return egg


func _bag(ids: Array = []) -> InventoryData:
	var inventory := InventoryData.new()
	for id in ids:
		inventory.add_item(_adorn(id))
	return inventory


func test_inventory_remove_and_count() -> void:
	var inventory := _bag([&"entalhe_de_bestas", &"entalhe_de_bestas"])
	var entalhe := _adorn(&"entalhe_de_bestas")
	assert_int(inventory.count_of(entalhe)).is_equal(2)
	assert_bool(inventory.remove_item(entalhe)).is_true()
	assert_int(inventory.count_of(entalhe)).is_equal(1)
	assert_bool(inventory.remove_item(entalhe)).is_true()
	assert_array(inventory.general_items).is_empty()
	assert_bool(inventory.remove_item(entalhe)).is_false()
	assert_bool(inventory.remove_item(null)).is_false()


func test_adornment_fits_any_type_of_the_species() -> void:
	var lobo := _egg()
	assert_bool(Hatchery.fits(lobo, _adorn(&"entalhe_de_bestas"))).is_true()
	assert_bool(Hatchery.fits(lobo, _adorn(&"pena_espiritual"))).is_true()
	assert_bool(Hatchery.fits(lobo, _adorn(&"ninho_de_palha_de_golens"))).is_false()
	assert_bool(Hatchery.fits(lobo, null)).is_false()


func test_adornments_for_lists_only_fitting_ones_by_id() -> void:
	var inventory := _bag([&"pena_espiritual", &"ninho_de_palha_de_golens", &"entalhe_de_bestas"])
	## Item que não é adorno fica de fora.
	inventory.add_item(ItemData.new())
	var ids := Hatchery.adornments_for(_egg(), inventory).map(func(a: AdornmentData) -> StringName: return a.id)
	assert_array(ids).is_equal([&"entalhe_de_bestas", &"pena_espiritual"])


func test_apply_adornment_consumes_and_records() -> void:
	var lobo := _incubated()
	var inventory := _bag([&"entalhe_de_bestas"])
	assert_str(Hatchery.apply_adornment(state, lobo, _adorn(&"entalhe_de_bestas"), inventory)).is_empty()
	assert_str(lobo.adornment_id).is_equal("entalhe_de_bestas")
	assert_array(inventory.general_items).is_empty()
	assert_int(lobo.days_left).is_equal(5)


func test_apply_adornment_refusals() -> void:
	var lobo := _incubated()
	var entalhe := _adorn(&"entalhe_de_bestas")
	var inventory := _bag([&"entalhe_de_bestas", &"pena_espiritual", &"ninho_de_palha_de_golens"])
	assert_str(Hatchery.apply_adornment(state, EggState.new(), entalhe, inventory)).is_equal(Hatchery.ERR_NO_EGG)
	assert_str(Hatchery.apply_adornment(state, lobo, _adorn(&"ninho_de_palha_de_golens"), inventory)).is_equal(Hatchery.ERR_ADORNMENT_TYPE)
	assert_str(Hatchery.apply_adornment(state, lobo, _adorn(&"amuleto_draconico"), inventory)).is_equal(Hatchery.ERR_NO_ADORNMENT)
	assert_str(Hatchery.apply_adornment(state, lobo, null, inventory)).is_equal(Hatchery.ERR_NO_ADORNMENT)
	assert_str(Hatchery.apply_adornment(state, lobo, entalhe, inventory)).is_empty()
	assert_str(Hatchery.apply_adornment(state, lobo, _adorn(&"pena_espiritual"), inventory)).is_equal(Hatchery.ERR_HAS_ADORNMENT)
	assert_int(inventory.count_of(_adorn(&"pena_espiritual"))).is_equal(1)
	var pronto := _egg()
	pronto.days_left = 0
	assert_str(Hatchery.apply_adornment(state, pronto, _adorn(&"pena_espiritual"), inventory)).is_equal(Hatchery.ERR_EGG_READY)


func test_hatch_adornment_cuts_days_but_never_below_one() -> void:
	var tartaruga := _incubated(&"tartaruga_de_cristal")
	var inventory := _bag([&"ninho_de_palha_de_golens", &"ninho_de_palha_de_golens"])
	assert_str(Hatchery.apply_adornment(state, tartaruga, _adorn(&"ninho_de_palha_de_golens"), inventory)).is_empty()
	assert_int(tartaruga.days_left).is_equal(4)
	var outra := _incubated(&"tartaruga_de_cristal")
	outra.days_left = 1
	assert_str(Hatchery.apply_adornment(state, outra, _adorn(&"ninho_de_palha_de_golens"), inventory)).is_equal(Hatchery.ERR_LAST_DAY)
	assert_int(inventory.count_of(_adorn(&"ninho_de_palha_de_golens"))).is_equal(1)
	## Corte maior que os dias: para em 1.
	var corte := _adorn(&"ninho_de_palha_de_golens").duplicate() as AdornmentData
	corte.hatch_days_cut = 9
	inventory.add_item(corte)
	var terceira := _incubated(&"tartaruga_de_cristal")
	assert_str(Hatchery.apply_adornment(state, terceira, corte, inventory)).is_empty()
	assert_int(terceira.days_left).is_equal(1)


func _hatch_with(adornment_id: StringName, species: StringName = &"lobo_negro_do_mar") -> CreatureData:
	var egg := _egg(species)
	egg.adornment_id = adornment_id
	egg.days_left = 0
	return Hatchery.hatch(state, egg, "Nome", InventoryData.new())


func test_attribute_adornment_gives_bonus_at_birth() -> void:
	var before := ContentDB.species(&"lobo_negro_do_mar").attributes.combate
	var creature := _hatch_with(&"entalhe_de_bestas")
	assert_int(creature.attributes.combate).is_equal(before + 1)
	## O modelo da espécie não muda (valor lido antes do nascimento).
	assert_int(ContentDB.species(&"lobo_negro_do_mar").attributes.combate).is_equal(before)


func test_attribute_adornment_respects_cap() -> void:
	## O after_test devolve o valor da espécie, mesmo se o teste quebrar.
	ContentDB.species(&"lobo_negro_do_mar").attributes.combate = CombatAttributes.MAX_VALUE
	var creature := _hatch_with(&"entalhe_de_bestas")
	assert_int(creature.attributes.combate).is_equal(CombatAttributes.MAX_VALUE)


func test_skill_adornment_gives_a_copy_of_the_ability() -> void:
	var creature := _hatch_with(&"amuleto_draconico", &"dragao_do_fim_filhote")
	var ability := _adorn(&"amuleto_draconico").ability
	assert_object(creature.special_ability).is_not_null()
	assert_str(creature.special_ability.ability_name).is_equal("Sopro Quente")
	assert_object(creature.special_ability).is_not_same(ability)


func test_no_adornment_hatches_like_the_species() -> void:
	var plain := CreatureFactory.from_species(&"lobo_negro_do_mar")
	var creature := _hatch_with(&"")
	assert_int(creature.attributes.combate).is_equal(plain.attributes.combate)
	assert_object(creature.special_ability).is_null()


func test_missing_adornment_hatches_without_effect() -> void:
	var plain := CreatureFactory.from_species(&"lobo_negro_do_mar")
	var creature := _hatch_with(&"adorno_que_saiu")
	assert_object(creature).is_not_null()
	assert_int(creature.attributes.combate).is_equal(plain.attributes.combate)
	## O aviso vai para o log do jogo (AC 4).
	var log_text := FileAccess.get_file_as_string(Log._file.get_path_absolute())
	assert_str(log_text).contains("[WARN][eggs] Adorno 'adorno_que_saiu' nao existe mais")


## Revisão da 3.3 (decisão do Project Lead): adorno só com o ovo na
## incubadora, na ordem do UX (ovo → incubadora → adorno → contagem).
func test_adornment_needs_the_egg_in_the_incubator() -> void:
	var lobo := _egg()
	var inventory := _bag([&"entalhe_de_bestas"])
	assert_str(Hatchery.apply_adornment(state, lobo, _adorn(&"entalhe_de_bestas"), inventory)).is_equal(Hatchery.ERR_NOT_IN_INCUBATOR)
	assert_int(inventory.count_of(_adorn(&"entalhe_de_bestas"))).is_equal(1)
	assert_str(lobo.adornment_id).is_empty()


## Revisão da 3.3: a contagem e a remoção não podem divergir (uma pilha vazia
## antes da cheia fazia o adorno ir para o ovo sem sair da bolsa).
func test_apply_takes_from_the_stack_that_has_it() -> void:
	var entalhe := _adorn(&"entalhe_de_bestas")
	var inventory := InventoryData.new()
	for quantity in [0, 1]:
		var stack := ItemStackData.new()
		stack.item = entalhe
		stack.quantity = quantity
		inventory.general_items.append(stack)
	var lobo := _incubated()
	assert_str(Hatchery.apply_adornment(state, lobo, entalhe, inventory)).is_empty()
	assert_int(inventory.count_of(entalhe)).is_equal(0)
