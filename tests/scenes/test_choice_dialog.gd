extends GdUnitTestSuite
## Diálogo de escolha do overworld (Story 4.3): texto e botões montados em
## código, foco inicial no primeiro, anel de foco, ui_cancel = -1, fundo que
## pega o mouse e grupos de bloqueio do avatar.

const ChoiceScript := preload("res://scenes/common/choice_dialog.gd")

var dialog: ChoiceDialog
var results: Array[int] = []
var anchor: Button


func before_test() -> void:
	results = []
	anchor = auto_free(Button.new())
	add_child(anchor)
	anchor.grab_focus()


func after_test() -> void:
	if is_instance_valid(dialog) and dialog.is_inside_tree():
		dialog.queue_free()


func _open(options: Array[String]) -> void:
	dialog = ChoiceScript.new()
	add_child(dialog)
	dialog.chosen.connect(func(index: int) -> void: results.append(index))
	dialog.open("Quer sair da escola?", options)


func _buttons() -> Array[Button]:
	var out: Array[Button] = []
	for node in dialog.find_children("*", "Button", true, false):
		out.append(node as Button)
	return out


func test_layer_is_15() -> void:
	_open(["Sim", "Não"])
	assert_int(dialog.layer).is_equal(15)


func test_initial_focus_on_first_button() -> void:
	_open(["Sim", "Não"])
	var buttons := _buttons()
	assert_int(buttons.size()).is_equal(2)
	assert_str(buttons[0].text).is_equal("Sim")
	assert_bool(buttons[0].has_focus()).is_true()
	assert_bool(dialog.is_open()).is_true()


func test_focus_ring_wraps_both_ways() -> void:
	_open(["A", "B", "C"])
	var b := _buttons()
	assert_object(b[2].get_node(b[2].focus_neighbor_bottom)).is_same(b[0])
	assert_object(b[2].get_node(b[2].focus_neighbor_right)).is_same(b[0])
	assert_object(b[2].get_node(b[2].focus_next)).is_same(b[0])
	assert_object(b[0].get_node(b[0].focus_neighbor_top)).is_same(b[2])
	assert_object(b[0].get_node(b[0].focus_neighbor_left)).is_same(b[2])
	assert_object(b[0].get_node(b[0].focus_previous)).is_same(b[2])
	assert_object(b[0].get_node(b[0].focus_neighbor_bottom)).is_same(b[1])


func test_single_option_ring_points_to_itself() -> void:
	_open(["OK"])
	var b := _buttons()
	assert_int(b.size()).is_equal(1)
	assert_object(b[0].get_node(b[0].focus_neighbor_top)).is_same(b[0])
	assert_object(b[0].get_node(b[0].focus_neighbor_bottom)).is_same(b[0])
	assert_object(b[0].get_node(b[0].focus_next)).is_same(b[0])


func test_ui_cancel_emits_minus_one_and_frees() -> void:
	_open(["Sim", "Não"])
	var ev := InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	dialog.get_viewport().push_input(ev)
	assert_array(results).is_equal([-1])
	assert_bool(not is_instance_valid(dialog) or dialog.is_queued_for_deletion()).is_true()


func test_pressing_second_button_emits_1() -> void:
	_open(["Sim", "Não"])
	_buttons()[1].pressed.emit()
	assert_array(results).is_equal([1])
	assert_bool(not is_instance_valid(dialog) or dialog.is_queued_for_deletion()).is_true()


func test_backdrop_stops_mouse() -> void:
	_open(["Sim", "Não"])
	var found := false
	for node in dialog.get_children():
		if node is ColorRect:
			assert_int((node as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
			found = true
	assert_bool(found).is_true()


func test_groups_on_open_and_off_on_close() -> void:
	_open(["Sim", "Não"])
	assert_bool(dialog.is_in_group(&"blocks_player_movement")).is_true()
	assert_bool(dialog.is_in_group(&"overworld_dialog")).is_true()
	var d := dialog
	_buttons()[0].pressed.emit()
	assert_bool(d.is_in_group(&"blocks_player_movement")).is_false()
	assert_bool(d.is_in_group(&"overworld_dialog")).is_false()


func test_previous_focus_is_restored() -> void:
	_open(["Sim", "Não"])
	assert_bool(anchor.has_focus()).is_false()
	_buttons()[0].pressed.emit()
	assert_bool(anchor.has_focus()).is_true()


func test_cancel_emits_minus_one_and_frees() -> void:
	_open(["Sim", "Não"])
	var d := dialog
	d.cancel()
	assert_array(results).is_equal([-1])
	assert_bool(d.is_in_group(&"overworld_dialog")).is_false()
	assert_bool(d.is_in_group(&"blocks_player_movement")).is_false()
	assert_bool(d.is_queued_for_deletion()).is_true()


func test_cancel_twice_emits_once() -> void:
	_open(["Sim", "Não"])
	dialog.cancel()
	dialog.cancel()
	assert_array(results).is_equal([-1])


func _accept_event() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = true
	return event


func test_ui_accept_presses_the_focused_button_through_push_input() -> void:
	_open(["Sim", "Não"])
	_buttons()[1].grab_focus()
	dialog.get_viewport().push_input(_accept_event())
	assert_array(results).is_equal([1])


func test_ui_accept_presses_the_first_button_by_default() -> void:
	_open(["Sim", "Não"])
	dialog.get_viewport().push_input(_accept_event())
	assert_array(results).is_equal([0])


func test_long_text_wraps_instead_of_widening_the_panel() -> void:
	_open(["OK"])
	dialog.open("Desmaiei na exploração e acordei no dormitório. Perdi o resto do dia, as aulas e a chance de explorar de novo hoje.", ["OK"])
	var label: Label = dialog.find_children("*", "Label", true, false)[0]
	assert_int(label.autowrap_mode).is_not_equal(TextServer.AUTOWRAP_OFF)
	assert_float(label.custom_minimum_size.x).is_equal(ChoiceDialog.MAX_TEXT_WIDTH)


func test_short_text_keeps_a_narrow_label() -> void:
	_open(["OK"])
	var label: Label = dialog.find_children("*", "Label", true, false)[0]
	assert_float(label.custom_minimum_size.x).is_less(ChoiceDialog.MAX_TEXT_WIDTH)
