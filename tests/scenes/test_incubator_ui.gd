extends GdUnitTestSuite
## Tela da incubadora (Story 3.2, UX "Incubadora"): lista dos ovos, aluguel,
## pôr o ovo na incubadora certa (recusas com motivo), nascimento com
## rachadura, banner e nome; foco, anel, mouse e ui_cancel (guia de foco).

const Scene := preload("res://scenes/incubator/incubator_ui.tscn")
const T := CreatureType.Type

var ui
var data: PlayerData
var hatched: Array = []


func before_test() -> void:
	data = PlayerData.new()
	hatched = []
	GameEvents.egg_hatched.connect(_on_hatched)
	ui = auto_free(Scene.instantiate())
	ui.animate = false
	add_child(ui)


func after_test() -> void:
	GameEvents.egg_hatched.disconnect(_on_hatched)


func _on_hatched(egg: EggState, creature: CreatureData) -> void:
	hatched.append([egg, creature])


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _give(id: StringName) -> EggState:
	var egg := EggFactory.from_species(id)
	Hatchery.add_egg(data.hatchery, egg)
	return egg


func _escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)


func _texts(buttons: Array) -> Array:
	return buttons.map(func(b: Button) -> String: return b.text)


func test_layer_and_open_close() -> void:
	assert_int(ui.layer).is_equal(12)
	assert_bool(ui.is_open()).is_false()
	ui.open(data)
	assert_bool(ui.is_open()).is_true()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_true()
	ui.close()
	assert_bool(ui.is_open()).is_false()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_false()


func test_empty_list_focuses_close() -> void:
	ui.open(data)
	assert_array(ui.rows()).is_empty()
	assert_str(ui.message_text()).is_equal("Nenhum ovo.")
	assert_object(_focus()).is_same(ui.back_button())


func test_list_shows_eggs_with_days() -> void:
	_give(&"lobo_negro_do_mar")
	ui.open(data)
	assert_array(_texts(ui.rows())).is_equal(["Lobo Negro do Mar — 5 dias, fora da incubadora"])
	assert_object(_focus()).is_same(ui.rows()[0])
	assert_str(ui.title_text()).is_equal("Incubadora · Dia 1")


func test_rent_then_place_in_the_right_incubator() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_choosing_incubator()).is_true()
	var rows: Array = ui.rows()
	assert_int(rows.size()).is_equal(11)
	assert_str(rows[T.BESTAS].text).is_equal("Bestas — Alugar (50 moedas)")
	assert_object(_focus()).is_same(rows[T.BESTAS])
	rows[T.BESTAS].pressed.emit()
	assert_array(data.hatchery.rented_incubators).is_equal([T.BESTAS])
	assert_str(ui.rows()[T.BESTAS].text).is_equal("Bestas — Livre")
	assert_object(_focus()).is_same(ui.rows()[T.BESTAS])
	ui.rows()[T.BESTAS].pressed.emit()
	assert_int(lobo.incubator_type).is_equal(T.BESTAS)
	assert_bool(ui.is_choosing_incubator()).is_false()
	assert_str(ui.message_text()).is_equal("Lobo Negro do Mar na incubadora de Bestas: 5 dias.")
	assert_array(_texts(ui.rows())).is_equal(["Lobo Negro do Mar — 5 dias, incubadora de Bestas"])


func test_wrong_type_is_refused_with_reason() -> void:
	_give(&"tartaruga_de_cristal")
	Hatchery.rent(data.hatchery, T.BESTAS)
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.BESTAS].pressed.emit()
	assert_str(ui.message_text()).is_equal("Este ovo não choca aqui. Use a incubadora do tipo dele.")
	assert_bool(ui.is_choosing_incubator()).is_true()


func test_occupied_incubator_shows_the_egg() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	_give(&"serpente_basilisco")
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, lobo, T.BESTAS)
	ui.open(data)
	ui.rows()[1].pressed.emit()
	assert_str(ui.rows()[T.BESTAS].text).is_equal("Bestas — Ocupada: Lobo Negro do Mar")


func test_ready_egg_hatches_with_banner_and_name() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, lobo, T.BESTAS)
	for i in 5:
		Hatchery.on_day_advanced(data.hatchery)
	ui.open(data)
	assert_array(_texts(ui.rows())).is_equal(["Lobo Negro do Mar — Pronto!"])
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_true()
	assert_bool(ui.banner_shown()).is_true()
	assert_str(ui.banner_text()).is_equal("OVO CHOCOU!")
	assert_object(_focus()).is_same(ui.name_edit())
	assert_str(ui.name_edit().text).is_equal("Maré")
	ui.set_creature_name("Breu")
	var creature: CreatureData = ui.confirm_name()
	assert_object(creature).is_not_null()
	assert_str(creature.creature_name).is_equal("Breu")
	assert_array(data.inventory.tamed_creatures).contains([creature])
	assert_array(data.hatchery.eggs).is_empty()
	assert_int(hatched.size()).is_equal(1)
	assert_object(hatched[0][1]).is_same(creature)
	assert_bool(ui.is_naming()).is_false()
	assert_str(ui.message_text()).is_equal("Breu nasceu!")


func test_empty_name_is_refused() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	lobo.days_left = 0
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.set_creature_name("  ")
	assert_object(ui.confirm_name()).is_null()
	assert_str(ui.message_text()).is_equal("Dê um nome à criatura.")
	assert_int(hatched.size()).is_equal(0)


## Story 3.4: o ovo pronto choca mesmo com o time cheio, e a criatura vai
## para o estábulo, com a mensagem dizendo isso.
func test_full_team_hatches_to_the_stable() -> void:
	for i in InventoryData.MAX_TAMED_CREATURES:
		data.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	var lobo := _give(&"lobo_negro_do_mar")
	lobo.days_left = 0
	ui.open(data)
	assert_array(_texts(ui.rows())).is_equal(["Lobo Negro do Mar — Pronto!"])
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_true()
	ui.set_creature_name("Breu")
	var creature: CreatureData = ui.confirm_name()
	assert_object(creature).is_not_null()
	assert_array(data.inventory.stable_creatures).is_equal([creature])
	assert_int(data.inventory.tamed_creatures.size()).is_equal(InventoryData.MAX_TAMED_CREATURES)
	assert_str(ui.message_text()).is_equal("Breu nasceu e foi para o estábulo.")


func test_focus_ring_wraps_on_list() -> void:
	_give(&"lobo_negro_do_mar")
	_give(&"serpente_basilisco")
	ui.open(data)
	var rows: Array = ui.rows()
	var back: Control = ui.back_button()
	assert_object(rows[0].get_node(rows[0].focus_previous)).is_same(back)
	assert_object(back.get_node(back.focus_next)).is_same(rows[0])
	assert_object(rows[1].get_node(rows[1].focus_next)).is_same(back)


func test_mouse_gives_focus_but_not_over_the_name_field() -> void:
	_give(&"lobo_negro_do_mar")
	_give(&"serpente_basilisco")
	ui.open(data)
	ui.rows()[1].mouse_entered.emit()
	assert_object(_focus()).is_same(ui.rows()[1])
	data.hatchery.eggs[0].days_left = 0
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.back_button().mouse_entered.emit()
	assert_object(_focus()).is_same(ui.name_edit())


func test_escape_steps_back_then_closes_and_restores_focus() -> void:
	var before: Button = auto_free(Button.new())
	add_child(before)
	before.grab_focus()
	_give(&"lobo_negro_do_mar")
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_choosing_incubator()).is_true()
	_escape()
	assert_bool(ui.is_choosing_incubator()).is_false()
	assert_bool(ui.is_open()).is_true()
	assert_object(_focus()).is_same(ui.rows()[0])
	_escape()
	assert_bool(ui.is_open()).is_false()
	assert_object(_focus()).is_same(before)


func test_escape_on_the_name_field_returns_to_list() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	lobo.days_left = 0
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_object(_focus()).is_same(ui.name_edit())
	_escape()
	assert_bool(ui.is_naming()).is_false()
	assert_bool(ui.is_open()).is_true()
	assert_array(data.hatchery.eggs).is_equal([lobo])


func test_remove_from_incubator() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, lobo, T.BESTAS)
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.remove_button().pressed.emit()
	assert_int(lobo.incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_bool(ui.is_choosing_incubator()).is_false()


func _ready_in_bestas(id: StringName = &"lobo_negro_do_mar") -> EggState:
	var egg := _give(id)
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, egg, T.BESTAS)
	egg.days_left = 0
	return egg


## Caminho animado de verdade: 3 rachaduras, banner na camada 28, depois o nome.
func test_animated_hatching_cracks_then_banner_then_name() -> void:
	ui.animate = true
	ui.crack_seconds = 0.01
	ui.banner_seconds = 0.05
	_ready_in_bestas()
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_hatching()).is_true()
	assert_int(ui.crack_count()).is_equal(0)
	## Esc na rachadura não faz nada.
	_escape()
	assert_bool(ui.is_hatching()).is_true()
	await get_tree().create_timer(0.4).timeout
	assert_int(ui.crack_count()).is_equal(3)
	assert_bool(ui.banner_shown()).is_true()
	assert_int(ui.banner_layer()).is_equal(28)
	assert_bool(ui.is_naming()).is_true()
	assert_object(_focus()).is_same(ui.name_edit())


## Fechar no meio da rachadura (ex.: começou um combate) mata a animação: o
## banner não aparece por cima e reabrir volta à lista.
func test_close_during_hatching_stops_the_animation() -> void:
	ui.animate = true
	ui.crack_seconds = 0.05
	ui.banner_seconds = 0.05
	_ready_in_bestas()
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.close()
	await get_tree().create_timer(0.4).timeout
	assert_bool(ui.banner_visible()).is_false()
	assert_bool(ui.banner_shown()).is_false()
	ui.open(data)
	assert_bool(ui.is_hatching()).is_false()
	assert_bool(ui.is_naming()).is_false()


func test_rent_of_wrong_type_is_refused_before_renting() -> void:
	_give(&"tartaruga_de_cristal")
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.BESTAS].pressed.emit()
	assert_str(ui.message_text()).is_equal("Este ovo não choca aqui. Use a incubadora do tipo dele.")
	assert_array(data.hatchery.rented_incubators).is_empty()


## Story 3.4: o ovo pronto numa incubadora, com o time cheio, choca e libera
## a incubadora (antes ele precisava sair dela para não travá-la).
func test_full_team_ready_egg_in_incubator_hatches_and_frees_it() -> void:
	for i in InventoryData.MAX_TAMED_CREATURES:
		data.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	_ready_in_bestas()
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_true()
	ui.set_creature_name("Breu")
	var creature: CreatureData = ui.confirm_name()
	assert_object(creature).is_not_null()
	assert_array(data.inventory.stable_creatures).is_equal([creature])
	assert_int(data.inventory.tamed_creatures.size()).is_equal(InventoryData.MAX_TAMED_CREATURES)
	assert_object(Hatchery.occupant(data.hatchery, T.BESTAS)).is_null()


func test_egg_of_removed_species_shows_reason_and_does_not_hatch() -> void:
	var orphan := EggState.new()
	orphan.species_id = &"especie_que_saiu"
	orphan.days_left = 0
	Hatchery.add_egg(data.hatchery, orphan)
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_false()
	assert_str(ui.message_text()).is_equal("Este ovo não existe mais no jogo. Escolha outro.")


# --- Adornos (Story 3.3, UX: ovo → incubadora → adorno opcional → contagem) ---

func _bag(ids: Array) -> void:
	for id in ids:
		data.inventory.add_item(ContentDB.adornment(id))


func _place_lobo() -> EggState:
	var egg := _give(&"lobo_negro_do_mar")
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.BESTAS].pressed.emit()  ## aluga
	ui.rows()[T.BESTAS].pressed.emit()  ## põe o ovo
	return egg


func test_placing_egg_with_fitting_adornment_opens_the_step() -> void:
	_bag([&"pena_espiritual", &"entalhe_de_bestas", &"entalhe_de_bestas", &"ninho_de_palha_de_golens"])
	_place_lobo()
	assert_bool(ui.is_choosing_adornment()).is_true()
	assert_array(_texts(ui.rows())).is_equal([
		"Entalhe de Bestas ×2 — +1 em Combate",
		"Pena Espiritual ×1 — +1 em Sentidos",
		"Sem adorno",
	])
	assert_object(_focus()).is_same(ui.rows()[0])
	assert_str(ui.message_text()).is_equal("Lobo Negro do Mar na incubadora de Bestas: 5 dias.")


func test_placing_egg_without_fitting_adornment_goes_back_to_list() -> void:
	_bag([&"ninho_de_palha_de_golens"])
	_place_lobo()
	assert_bool(ui.is_choosing_adornment()).is_false()
	assert_array(_texts(ui.rows())).is_equal(["Lobo Negro do Mar — 5 dias, incubadora de Bestas"])


func test_adornment_step_focus_ring_wraps() -> void:
	_bag([&"entalhe_de_bestas"])
	_place_lobo()
	var first: Button = ui.rows()[0]
	var back: Button = ui.back_button()
	assert_object(first.get_node(first.focus_neighbor_top)).is_same(back)
	assert_object(back.get_node(back.focus_neighbor_bottom)).is_same(first)


func test_choosing_adornment_applies_and_shows_on_the_egg_row() -> void:
	_bag([&"entalhe_de_bestas"])
	var egg := _place_lobo()
	ui.rows()[0].pressed.emit()
	assert_str(egg.adornment_id).is_equal("entalhe_de_bestas")
	assert_bool(ui.is_choosing_adornment()).is_false()
	assert_str(ui.message_text()).is_equal("Entalhe de Bestas aplicado no ovo de Lobo Negro do Mar.")
	assert_array(_texts(ui.rows())).is_equal(["Lobo Negro do Mar — 5 dias, incubadora de Bestas · Entalhe de Bestas"])
	assert_array(data.inventory.general_items).is_empty()


func test_no_adornment_row_and_escape_skip_without_applying() -> void:
	_bag([&"entalhe_de_bestas"])
	var egg := _place_lobo()
	ui.rows()[ui.rows().size() - 1].pressed.emit()
	assert_bool(ui.is_choosing_adornment()).is_false()
	assert_str(egg.adornment_id).is_empty()
	## Pelo botão "Adorno" de novo, e o Esc de verdade volta sem aplicar.
	ui.rows()[0].pressed.emit()
	ui.adornment_button().pressed.emit()
	assert_bool(ui.is_choosing_adornment()).is_true()
	_escape()
	await get_tree().process_frame
	assert_bool(ui.is_choosing_adornment()).is_false()
	## Revisão da 3.3: aberto pelo botão, o Esc volta um passo (a incubadora).
	assert_bool(ui.is_choosing_incubator()).is_true()
	assert_str(egg.adornment_id).is_empty()
	assert_int(data.inventory.count_of(ContentDB.adornment(&"entalhe_de_bestas"))).is_equal(1)


func test_adornment_button_only_when_it_fits() -> void:
	_place_lobo()
	ui.rows()[0].pressed.emit()
	assert_bool(ui.adornment_button().visible).is_false()
	ui.go_back()
	_bag([&"entalhe_de_bestas"])
	ui.rows()[0].pressed.emit()
	assert_bool(ui.adornment_button().visible).is_true()
	ui.adornment_button().pressed.emit()
	ui.rows()[0].pressed.emit()
	## Já tem adorno: o botão some.
	_bag([&"pena_espiritual"])
	ui.rows()[0].pressed.emit()
	assert_bool(ui.adornment_button().visible).is_false()


## Revisão da 3.3: o passo só abre com um adorno que dá para aplicar (um
## Ninho num ovo de 1 dia não conta), e o botão segue a mesma regra.
func test_unusable_adornment_does_not_open_the_step() -> void:
	var egg := _give(&"tartaruga_de_cristal")
	egg.days_left = 1
	_bag([&"ninho_de_palha_de_golens"])
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.GOLENS].pressed.emit()  ## aluga
	ui.rows()[T.GOLENS].pressed.emit()  ## põe o ovo
	assert_bool(ui.is_choosing_adornment()).is_false()
	assert_str(ui.message_text()).is_equal("Tartaruga de Cristal na incubadora de Golens: 1 dia.")
	ui.rows()[0].pressed.emit()
	assert_bool(ui.adornment_button().visible).is_false()
	assert_int(egg.days_left).is_equal(1)


## Decisão da revisão: ovo fora da incubadora não mostra o botão "Adorno".
func test_egg_outside_incubator_has_no_adornment_button() -> void:
	_give(&"lobo_negro_do_mar")
	_bag([&"entalhe_de_bestas"])
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_choosing_incubator()).is_true()
	assert_bool(ui.adornment_button().visible).is_false()


## Revisão da 3.3: o Esc depois de pôr o ovo volta à lista mantendo o "N dias",
## como o "Sem adorno".
func test_escape_after_placing_keeps_the_days_message() -> void:
	_bag([&"entalhe_de_bestas"])
	_place_lobo()
	assert_bool(ui.is_choosing_adornment()).is_true()
	_escape()
	await get_tree().process_frame
	assert_bool(ui.is_choosing_adornment()).is_false()
	assert_bool(ui.is_choosing_incubator()).is_false()
	assert_str(ui.message_text()).is_equal("Lobo Negro do Mar na incubadora de Bestas: 5 dias.")


## Revisão da 3.3: atributo fora do enum (conteúdo inválido que o ContentDB
## carregou mesmo assim) não quebra o passo.
func test_invalid_attribute_does_not_break_the_step() -> void:
	var broken := ContentDB.adornment(&"entalhe_de_bestas").duplicate() as AdornmentData
	broken.attribute = 42
	data.inventory.add_item(broken)
	_place_lobo()
	assert_bool(ui.is_choosing_adornment()).is_true()
	assert_array(_texts(ui.rows())).is_equal(["Entalhe de Bestas ×1 — ", "Sem adorno"])


func test_skill_adornment_row_text() -> void:
	_give(&"dragao_do_fim_filhote")
	_bag([&"amuleto_draconico"])
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.DRACONICOS].pressed.emit()  ## aluga
	ui.rows()[T.DRACONICOS].pressed.emit()  ## põe o ovo: abre o passo do adorno
	assert_str(ui.rows()[0].text).is_equal("Amuleto Dracônico ×1 — Nasce com Sopro Quente")


## Punição em curso (Story 4.6): o ovo pronto não abre o nome; a tela diz por quê.
func test_punished_ready_egg_does_not_open_the_name_step() -> void:
	_ready_in_bestas()
	data.calendar.detention_until = data.calendar.day + 3
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_false()
	assert_bool(ui.is_hatching()).is_false()
	assert_str(ui.message_text()).is_equal("Os ovos ficam quietos até a punição acabar.")
	assert_int(data.hatchery.eggs.size()).is_equal(1)
	assert_array(hatched).is_empty()


## Defesa: se a punição começa com o nome já aberto, confirmar recusa e nada nasce.
func test_punished_confirm_name_is_refused() -> void:
	_ready_in_bestas()
	ui.open(data)
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_true()
	data.calendar.detention_until = data.calendar.day + 3
	ui.set_creature_name("Breu")
	assert_object(ui.confirm_name()).is_null()
	assert_array(data.inventory.tamed_creatures).is_empty()
	assert_int(data.hatchery.eggs.size()).is_equal(1)
	assert_array(hatched).is_empty()
	assert_str(ui.message_text()).is_equal("Os ovos ficam quietos até a punição acabar.")


## Alugar e pôr o ovo continuam na punição: só chocar espera.
func test_punished_rent_and_place_still_work() -> void:
	var lobo := _give(&"lobo_negro_do_mar")
	data.calendar.detention_until = data.calendar.day + 3
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.BESTAS].pressed.emit()
	ui.rows()[T.BESTAS].pressed.emit()
	assert_int(lobo.incubator_type).is_equal(T.BESTAS)
	assert_array(data.hatchery.rented_incubators).is_equal([T.BESTAS])


## Sem calendário a tela não quebra e o ovo pronto ainda choca.
func test_null_calendar_does_not_block_hatching() -> void:
	_ready_in_bestas()
	ui.open(data)
	data.calendar = null
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_naming()).is_true()


## Story 4.9: o aluguel cobra, e sem moedas a recusa diz quantas faltam.
func test_renting_charges_and_refuses_without_coins() -> void:
	var previous_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_give(&"lobo_negro_do_mar")
	Economy.ensure_state(data).coins = 30
	ui.open(data)
	ui.rows()[0].pressed.emit()
	ui.rows()[T.BESTAS].pressed.emit()
	assert_str(ui.message_text()).is_equal("Moedas que faltam: 20. A mesada chega quando o mês vira.")
	assert_array(data.hatchery.rented_incubators).is_empty()
	assert_int(data.economy.coins).is_equal(30)
	data.economy.coins = 80
	ui.rows()[T.BESTAS].pressed.emit()
	assert_array(data.hatchery.rented_incubators).is_equal([T.BESTAS])
	assert_int(data.economy.coins).is_equal(30)
	TranslationServer.set_locale(previous_locale)
