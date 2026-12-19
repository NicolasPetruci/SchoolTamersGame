extends GdUnitTestSuite
## Tela de escolha da criatura depois da punição (Story 4.6, T5): 1, 2 e 12
## criaturas, textos em pt-BR, confirmação com "Voltar", foco e anel, teclas no
## _input (push_input), clique, confirmação única e altura limitada à janela.

## Conta o que chega ao _unhandled_input: o que a tela engole não pode vazar
## para o resto do jogo (bolsa, hub).
class Spy extends Node:
	var leaked := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"toggle_bag"):
			leaked += 1


const CreatureChoiceUiScript := preload("res://scenes/school/creature_choice_ui.gd")

var ui: CreatureChoiceUi
var picked: Array[CreatureData] = []
var anchor: Button
var anchor_presses := 0
var leak_spy: Spy
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	picked = []
	anchor_presses = 0
	anchor = auto_free(Button.new())
	anchor.pressed.connect(func() -> void: anchor_presses += 1)
	add_child(anchor)
	leak_spy = auto_free(Spy.new())
	add_child(leak_spy)
	anchor.grab_focus()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	if is_instance_valid(ui) and ui.is_inside_tree():
		ui.queue_free()


func _creature(name: String, species_id: StringName = &"lobo_negro_do_mar", level: int = 3) -> CreatureData:
	var c := CreatureFactory.from_species(species_id, level)
	c.creature_name = name
	return c


func _open(creatures: Array[CreatureData]) -> void:
	ui = CreatureChoiceUiScript.new()
	add_child(ui)
	ui.chosen.connect(func(c: CreatureData) -> void: picked.append(c))
	ui.open(creatures)


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _space() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.keycode = KEY_SPACE
	event.pressed = true
	return event


func _is_freed() -> bool:
	return not is_instance_valid(ui) or ui.is_queued_for_deletion()


func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _assert_ring(enabled: Array[Control]) -> void:
	var count := enabled.size()
	for i in count:
		var control := enabled[i]
		for path: NodePath in [control.focus_neighbor_top, control.focus_neighbor_bottom, control.focus_neighbor_left, control.focus_neighbor_right, control.focus_previous, control.focus_next]:
			assert_bool(path.is_empty()).is_false()
			assert_bool(enabled.has(control.get_node(path))).is_true()
		assert_object(control.get_node(control.focus_previous)).is_same(enabled[(i - 1 + count) % count])
		assert_object(control.get_node(control.focus_next)).is_same(enabled[(i + 1) % count])


func test_layer_is_12_and_scroll_follows_focus() -> void:
	_open([_creature("Brisa")])
	assert_int(ui.layer).is_equal(12)
	var scrolls := ui.find_children("*", "ScrollContainer", true, false)
	assert_int(scrolls.size()).is_equal(1)
	assert_bool((scrolls[0] as ScrollContainer).follow_focus).is_true()


func test_open_with_empty_list_does_nothing() -> void:
	var empty: Array[CreatureData] = []
	_open(empty)
	assert_bool(ui.is_open()).is_false()
	assert_bool(ui.visible).is_false()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_false()


func test_title_and_row_text_with_species_and_level() -> void:
	var c1 := _creature("Brisa", &"lobo_negro_do_mar", 4)
	var c2 := _creature("Fagulha", &"serpente_basilisco", 2)
	_open([c1, c2])
	assert_str(ui.title_text()).is_equal("Uma criatura volta comigo. Qual?")
	var buttons := ui.creature_buttons()
	assert_int(buttons.size()).is_equal(2)
	assert_str(buttons[0].text).is_equal("Brisa, Lobo Negro do Mar (Nv 4)")
	assert_str(buttons[1].text).is_equal("Fagulha, Serpente Basilisco de Duas Cabeças (Nv 2)")


func test_initial_focus_and_focus_ring_on_list() -> void:
	_open([_creature("Um"), _creature("Dois"), _creature("Três")])
	var buttons := ui.creature_buttons()
	assert_bool(buttons[0].has_focus()).is_true()
	assert_bool(anchor.has_focus()).is_false()
	var ring: Array[Control] = []
	ring.assign(buttons)
	_assert_ring(ring)


func test_backdrop_stops_mouse_and_group_tracks_open_state() -> void:
	var c := _creature("Brisa")
	_open([c])
	var found := false
	for node in ui.get_children():
		if node is ColorRect:
			assert_int((node as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
			found = true
	assert_bool(found).is_true()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_true()
	var screen := ui
	ui.creature_buttons()[0].pressed.emit()
	ui.confirm_button().pressed.emit()
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_false()


func test_ui_cancel_on_list_does_not_close_and_does_not_leak() -> void:
	_open([_creature("Brisa")])
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_true()
	assert_bool(_is_freed()).is_false()
	assert_array(picked).is_empty()
	assert_int(leak_spy.leaked).is_equal(0)


func test_space_and_toggle_bag_do_not_leak() -> void:
	_open([_creature("Brisa")])
	ui.get_viewport().push_input(_space())
	ui.get_viewport().push_input(_action(&"toggle_bag"))
	assert_int(leak_spy.leaked).is_equal(0)
	assert_int(anchor_presses).is_equal(0)


func test_confirm_texts_for_one_two_and_twelve_creatures() -> void:
	var one := _creature("Sola")
	_open([one])
	ui.creature_buttons()[0].pressed.emit()
	assert_bool(ui.is_confirming()).is_true()
	assert_str(ui.confirm_text()).is_equal("Fico com Sola.")
	assert_str(ui.back_button().text).is_equal("Voltar")
	assert_str(ui.confirm_button().text).is_equal("Confirmar")
	assert_bool(ui.back_button().has_focus()).is_true()
	var confirm_ring: Array[Control] = [ui.back_button(), ui.confirm_button()]
	_assert_ring(confirm_ring)
	ui.queue_free()

	_open([_creature("A"), _creature("B")])
	ui.creature_buttons()[0].pressed.emit()
	assert_str(ui.confirm_text()).is_equal("Fico com A. A outra fica confiscada.")
	ui.queue_free()

	var twelve: Array[CreatureData] = []
	for i in 12:
		twelve.append(_creature("Criatura %d" % (i + 1)))
	_open(twelve)
	assert_int(ui.creature_buttons().size()).is_equal(12)
	ui.creature_buttons()[7].pressed.emit()
	assert_str(ui.confirm_text()).is_equal("Fico com Criatura 8. As outras 11 ficam confiscadas.")


func test_back_button_and_ui_cancel_return_focus_to_picked_creature() -> void:
	_open([_creature("Um"), _creature("Dois"), _creature("Três")])
	ui.creature_buttons()[2].pressed.emit()
	assert_bool(ui.is_confirming()).is_true()
	ui.back_button().pressed.emit()
	assert_bool(ui.is_confirming()).is_false()
	assert_bool(ui.creature_buttons()[2].has_focus()).is_true()

	ui.creature_buttons()[1].pressed.emit()
	assert_bool(ui.is_confirming()).is_true()
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_confirming()).is_false()
	assert_bool(ui.creature_buttons()[1].has_focus()).is_true()
	assert_int(leak_spy.leaked).is_equal(0)


func test_confirm_by_click_emits_once_restores_focus_and_frees() -> void:
	var c1 := _creature("Brisa")
	var c2 := _creature("Fagulha")
	_open([c1, c2])
	ui.creature_buttons()[1].pressed.emit()
	ui.confirm_button().pressed.emit()
	## Segunda confirmação no mesmo quadro é ignorada.
	ui.confirm_button().pressed.emit()
	ui.confirm()
	assert_int(picked.size()).is_equal(1)
	assert_object(picked[0]).is_same(c2)
	assert_bool(_is_freed()).is_true()
	assert_bool(anchor.has_focus()).is_true()


func test_confirm_by_keyboard_push_input_emits_once_without_leaking() -> void:
	var c1 := _creature("Brisa")
	var c2 := _creature("Fagulha")
	_open([c1, c2])
	## Navega até a segunda criatura e aperta ui_accept.
	ui.creature_buttons()[1].grab_focus()
	ui.get_viewport().push_input(_action(&"ui_accept"))
	assert_bool(ui.is_confirming()).is_true()
	assert_bool(ui.back_button().has_focus()).is_true()
	## Move o foco para Confirmar e aperta ui_accept duas vezes no mesmo quadro.
	ui.confirm_button().grab_focus()
	ui.get_viewport().push_input(_action(&"ui_accept"))
	ui.get_viewport().push_input(_action(&"ui_accept"))
	assert_int(picked.size()).is_equal(1)
	assert_object(picked[0]).is_same(c2)
	assert_bool(_is_freed()).is_true()
	assert_int(anchor_presses).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_twelve_creatures_panel_never_exceeds_viewport_height() -> void:
	var twelve: Array[CreatureData] = []
	for i in 12:
		twelve.append(_creature("Criatura %d" % (i + 1)))
	_open(twelve)
	await _wait_frames(5)
	var scroll := ui.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	var limit := ui.get_viewport().get_visible_rect().size.y - CreatureChoiceUiScript.SCREEN_MARGIN
	assert_float(scroll.custom_minimum_size.y).is_less_equal(limit + 1.0)
	## Na confirmação o painel encolhe para acompanhar o conteúdo menor.
	ui.creature_buttons()[0].pressed.emit()
	await _wait_frames(5)
	assert_float(scroll.custom_minimum_size.y).is_less(limit)
