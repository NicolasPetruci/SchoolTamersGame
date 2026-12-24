extends GdUnitTestSuite
## Tela do estábulo (Story 3.4, FR30): o time (até 3) e as guardadas; pôr na
## frente, guardar, levar e trocar, com o motivo de cada recusa; foco, anel,
## mouse e ui_cancel (guia de foco do project-context).

const Scene := preload("res://scenes/stable/stable_ui.tscn")

var ui
var data: PlayerData


func before_test() -> void:
	data = PlayerData.new()
	ui = auto_free(Scene.instantiate())
	add_child(ui)


func _creature(name: String, species: String = "Slime", vida: int = 10) -> CreatureData:
	var c := CreatureData.new()
	c.creature_name = name
	c.species = species
	c.vida = Stat.new(vida)
	return c


func _team(names: Array) -> Array[CreatureData]:
	var out: Array[CreatureData] = []
	for n in names:
		var c := _creature(n)
		data.inventory.tamed_creatures.append(c)
		out.append(c)
	return out


func _stable(names: Array) -> Array[CreatureData]:
	var out: Array[CreatureData] = []
	for n in names:
		var c := _creature(n)
		data.inventory.stable_creatures.append(c)
		out.append(c)
	return out


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)


func _texts(buttons: Array) -> Array:
	return buttons.map(func(b: Button) -> String: return b.text)


func _names(list: Array[CreatureData]) -> Array:
	return list.map(func(c: CreatureData) -> String: return c.creature_name)


func test_layer_and_open_close() -> void:
	assert_int(ui.layer).is_equal(12)
	assert_bool(ui.is_open()).is_false()
	ui.open(data)
	assert_bool(ui.is_open()).is_true()
	assert_bool(ui.visible).is_true()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_true()
	ui.close()
	assert_bool(ui.is_open()).is_false()
	assert_bool(ui.visible).is_false()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_false()


func test_list_shows_team_and_stored() -> void:
	_team(["Breu", "Maré"])
	_stable(["Pedra"])
	data.inventory.tamed_creatures[1].vida.current_value = 0
	ui.open(data)
	assert_str(ui.title_text()).is_equal("Estábulo")
	assert_array(ui.section_texts()).is_equal(["Time (2/3)", "Guardadas (1)"])
	assert_array(_texts(ui.rows())).is_equal([
		"1. Breu — Slime · Nv 1 · Vida 10/10",
		"2. Maré — Slime · Nv 1 · Vida 0/10 · caída",
		"Pedra — Slime · Nv 1 · Vida 10/10",
	])
	assert_object(_focus()).is_same(ui.rows()[0])


func test_species_name_comes_from_the_translation() -> void:
	var lobo := _creature("Breu", "lobo")
	lobo.species_id = &"lobo_negro_do_mar"
	data.inventory.tamed_creatures.append(lobo)
	ui.open(data)
	assert_str(ui.rows()[0].text).is_equal("1. Breu — Lobo Negro do Mar · Nv 1 · Vida 10/10")


func test_empty_stable_shows_a_line() -> void:
	_team(["Breu"])
	ui.open(data)
	assert_array(ui.section_texts()).is_equal(["Time (1/3)", "Guardadas (0)", "Nenhuma criatura guardada."])
	assert_int(ui.rows().size()).is_equal(1)


func test_team_creature_actions() -> void:
	var team := _team(["Breu", "Maré"])
	ui.open(data)
	ui.rows()[1].pressed.emit()
	assert_bool(ui.is_choosing()).is_true()
	assert_array(_texts(ui.rows())).is_equal(["Pôr na frente", "Guardar no estábulo"])
	assert_object(_focus()).is_same(ui.rows()[0])
	ui.select_creature(team[0])
	assert_array(_texts(ui.rows())).is_equal(["Guardar no estábulo"])


func test_move_to_front() -> void:
	var team := _team(["Breu", "Maré", "Pedra"])
	ui.open(data)
	ui.select_creature(team[2])
	ui.rows()[0].pressed.emit()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["Pedra", "Breu", "Maré"])
	assert_bool(ui.is_choosing()).is_false()
	assert_str(ui.message_text()).is_equal("Pedra vai na frente.")
	assert_object(_focus()).is_same(ui.rows()[0])


func test_store_moves_to_the_stable() -> void:
	var team := _team(["Breu", "Maré"])
	ui.open(data)
	ui.select_creature(team[1])
	ui.rows()[1].pressed.emit()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["Breu"])
	assert_array(_names(data.inventory.stable_creatures)).is_equal(["Maré"])
	assert_str(ui.message_text()).is_equal("Maré foi guardada no estábulo.")
	assert_object(_focus()).is_same(ui.rows()[1])


func test_last_creature_cannot_be_stored() -> void:
	var team := _team(["Breu"])
	ui.open(data)
	ui.select_creature(team[0])
	var store: Button = ui.rows()[0]
	assert_str(store.text).is_equal("Guardar no estábulo")
	assert_bool(store.disabled).is_true()
	assert_str(ui.message_text()).is_equal("O time precisa de uma criatura. Leve outra antes.")
	assert_object(_focus()).is_same(ui.back_button())
	ui.store_chosen()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["Breu"])


func test_take_from_stable_with_room() -> void:
	_team(["Breu"])
	var stored := _stable(["Pedra"])
	ui.open(data)
	ui.select_creature(stored[0])
	assert_array(_texts(ui.rows())).is_equal(["Levar para o time"])
	ui.rows()[0].pressed.emit()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["Breu", "Pedra"])
	assert_array(data.inventory.stable_creatures).is_empty()
	assert_str(ui.message_text()).is_equal("Pedra entrou no time.")
	assert_object(_focus()).is_same(ui.rows()[1])


func test_swap_when_the_team_is_full() -> void:
	_team(["Breu", "Maré", "Pedra"])
	var stored := _stable(["Brisa"])
	ui.open(data)
	ui.rows()[3].pressed.emit()
	assert_str(ui.message_text()).is_equal("Time cheio: escolha quem sai.")
	assert_array(_texts(ui.rows())).is_equal(["Trocar por Breu", "Trocar por Maré", "Trocar por Pedra"])
	ui.rows()[1].pressed.emit()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["Breu", "Brisa", "Pedra"])
	assert_array(_names(data.inventory.stable_creatures)).is_equal(["Maré"])
	assert_str(ui.message_text()).is_equal("Brisa entrou no time no lugar de Maré.")
	assert_object(_focus()).is_same(ui.rows()[1])
	assert_object(stored[0]).is_same(data.inventory.tamed_creatures[1])


func test_cancel_goes_back_then_closes() -> void:
	var team := _team(["Breu", "Maré"])
	ui.open(data)
	ui.select_creature(team[1])
	_escape()
	await await_idle_frame()
	assert_bool(ui.is_open()).is_true()
	assert_bool(ui.is_choosing()).is_false()
	assert_object(_focus()).is_same(ui.rows()[1])
	_escape()
	await await_idle_frame()
	assert_bool(ui.is_open()).is_false()


func test_focus_ring_wraps() -> void:
	_team(["Breu", "Maré"])
	ui.open(data)
	var rows: Array = ui.rows()
	var back: Control = ui.back_button()
	assert_object(rows[0].get_node(rows[0].focus_previous)).is_same(back)
	assert_object(back.get_node(back.focus_next)).is_same(rows[0])
	assert_object(rows[0].get_node(rows[0].focus_neighbor_bottom)).is_same(rows[1])
	assert_object(rows[1].get_node(rows[1].focus_neighbor_bottom)).is_same(back)


func test_mouse_gives_focus() -> void:
	_team(["Breu", "Maré"])
	ui.open(data)
	ui.rows()[1].mouse_entered.emit()
	assert_object(_focus()).is_same(ui.rows()[1])


func test_previous_focus_is_restored() -> void:
	var outside := Button.new()
	outside.focus_mode = Control.FOCUS_ALL
	add_child(outside)
	auto_free(outside)
	outside.grab_focus()
	_team(["Breu"])
	ui.open(data)
	assert_object(_focus()).is_not_same(outside)
	ui.close()
	assert_object(_focus()).is_same(outside)


func test_reopen_refreshes_after_outside_change() -> void:
	_team(["Breu"])
	ui.open(data)
	ui.close()
	_stable(["Pedra"])
	ui.open(data)
	assert_int(ui.rows().size()).is_equal(2)
	assert_str(ui.message_text()).is_empty()


## Revisão da 3.4: a recusa também volta à lista, com o motivo em pt-BR.
func test_refused_take_returns_to_list_with_reason() -> void:
	_team(["Breu"])
	var stored := _stable(["Pedra"])
	ui.open(data)
	ui.select_creature(stored[0])
	## O time enche por fora (ex.: outra tela) enquanto o passo está aberto.
	_team(["Maré", "Sal"])
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_choosing()).is_false()
	assert_str(ui.message_text()).is_equal("Time cheio: troque uma do time.")
	assert_object(_focus()).is_same(ui.rows()[3])


func test_refused_take_of_missing_creature() -> void:
	_team(["Breu"])
	var stored := _stable(["Pedra"])
	ui.open(data)
	ui.select_creature(stored[0])
	data.inventory.stable_creatures.clear()
	ui.rows()[0].pressed.emit()
	assert_bool(ui.is_choosing()).is_false()
	assert_str(ui.message_text()).is_equal("Essa criatura não está no estábulo. Escolha outra.")


func test_refused_front_of_creature_no_longer_in_team() -> void:
	var team := _team(["Breu", "Maré"])
	ui.open(data)
	ui.select_creature(team[1])
	data.inventory.tamed_creatures.erase(team[1])
	ui.move_chosen_to_front()
	assert_bool(ui.is_choosing()).is_false()
	assert_str(ui.message_text()).is_equal("Essa criatura não está no time. Escolha outra.")


func test_last_creature_standing_cannot_be_stored() -> void:
	var team := _team(["Breu", "Maré"])
	team[1].vida.current_value = 0
	ui.open(data)
	ui.select_creature(team[0])
	assert_str(ui.message_text()).is_equal("O time precisa de uma criatura de pé. Descanse no dormitório.")
	var store: Button = ui.rows()[0]
	assert_str(store.text).is_equal("Guardar no estábulo")
	assert_bool(store.disabled).is_true()


func test_swap_of_last_standing_for_fallen_is_disabled() -> void:
	var team := _team(["Breu", "Maré", "Sal"])
	team[1].vida.current_value = 0
	team[2].vida.current_value = 0
	var stored := _stable(["Pedra"])
	stored[0].vida.current_value = 0
	ui.open(data)
	ui.select_creature(stored[0])
	var rows: Array = ui.rows()
	assert_bool(rows[0].disabled).is_true()
	assert_bool(rows[1].disabled).is_false()
	assert_object(_focus()).is_same(rows[1])


func test_creature_step_ring_skips_disabled_buttons() -> void:
	var team := _team(["Breu"])
	ui.open(data)
	ui.select_creature(team[0])
	var back: Button = ui.back_button()
	assert_object(back.get_node(back.focus_next)).is_same(back)
	assert_object(back.get_node(back.focus_previous)).is_same(back)


func test_creature_step_ring_wraps() -> void:
	var team := _team(["Breu", "Maré"])
	ui.open(data)
	ui.select_creature(team[1])
	var rows: Array = ui.rows()
	var back: Button = ui.back_button()
	assert_object(rows[0].get_node(rows[0].focus_previous)).is_same(back)
	assert_object(rows[1].get_node(rows[1].focus_next)).is_same(back)
	assert_object(back.get_node(back.focus_next)).is_same(rows[0])


func test_actions_before_open_do_nothing() -> void:
	ui.store_chosen()
	ui.take_chosen()
	ui.move_chosen_to_front()
	ui.swap_chosen_with(null)
	assert_bool(ui.is_open()).is_false()


func _seized(names: Array) -> void:
	for n in names:
		data.inventory.seized_creatures.append(_creature(n))


## Time vazio com criaturas confiscadas (Story 4.6): a linha diz onde elas estão e o
## rótulo diz quantas, sem botão.
func test_empty_team_with_seized_creatures_says_they_are_with_the_school() -> void:
	_seized(["Breu"])
	ui.open(data)
	assert_array(ui.section_texts()).is_equal([
		"Time (0/3)",
		"As criaturas estão com a escola.",
		"Guardadas (0)",
		"Nenhuma criatura guardada.",
	])
	assert_array(_texts(ui.rows())).is_equal(["Resgatar confiscadas (1): 10 pontos cada, tenho 0"])


func test_seized_line_counts_them_and_is_a_button() -> void:
	_team(["Breu"])
	_seized(["Maré", "Pedra"])
	ui.open(data)
	assert_array(ui.section_texts()).is_equal([
		"Time (1/3)",
		"Guardadas (0)",
		"Nenhuma criatura guardada.",
	])
	assert_int(ui.rows().size()).is_equal(2)
	assert_object(ui.rows()[1]).is_same(ui.ransom_button())
	assert_str(ui.ransom_button().text).is_equal("Resgatar confiscadas (2): 10 pontos cada, tenho 0")


## Time e estábulo vazios: a tela abre, o foco vai para Fechar e Esc fecha.
func test_empty_team_and_stable_open_focus_close_and_escape() -> void:
	ui.open(data)
	assert_bool(ui.is_open()).is_true()
	assert_array(ui.rows()).is_empty()
	assert_object(_focus()).is_same(ui.back_button())
	_escape()
	await await_idle_frame()
	assert_bool(ui.is_open()).is_false()


func test_seized_only_focuses_the_ransom_line_and_the_shop_gives_back_focus() -> void:
	_seized(["Breu"])
	data.trials.points = 10
	ui.open(data)
	assert_object(_focus()).is_same(ui.ransom_button())
	ui.ransom_button().pressed.emit()
	assert_bool(ui.shop().is_open()).is_true()
	_escape()
	await await_idle_frame()
	assert_bool(ui.shop().is_open()).is_false()
	assert_bool(ui.is_open()).is_true()
	assert_object(_focus()).is_same(ui.ransom_button())
	ui.ransom_button().pressed.emit()
	ui.shop().pick(0)
	ui.shop().confirm()
	ui.shop().close()
	assert_array(_names(data.inventory.tamed_creatures)).is_equal(["Breu"])
	assert_array(ui.section_texts()).is_equal(["Time (1/3)", "Guardadas (0)", "Nenhuma criatura guardada."])
	assert_object(ui.ransom_button()).is_null()
	assert_object(_focus()).is_same(ui.rows()[0])


func test_during_the_punishment_the_seized_line_is_only_a_label() -> void:
	_seized(["Breu"])
	data.calendar.detention_until = data.calendar.day + 3
	ui.open(data)
	assert_array(ui.rows()).is_empty()
	assert_object(ui.ransom_button()).is_null()
	assert_array(ui.section_texts()).contains(["Confiscadas: 1 (10 pontos de Provação cada)"])
	assert_object(_focus()).is_same(ui.back_button())
