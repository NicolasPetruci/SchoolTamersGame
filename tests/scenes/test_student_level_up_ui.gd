extends GdUnitTestSuite
## Tela de subida de nível do aluno (Story 4.5, T5): distribuição dos pontos
## rolados, sugestão da classe, limites, foco em anel e o aluno intacto até
## o Confirmar.

class Spy extends Node:
	var leaked := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"toggle_bag"):
			leaked += 1


const COMBATE := CombatAttributes.AttributeType.COMBATE
const MAGIA := CombatAttributes.AttributeType.MAGIA
const PERICIA := CombatAttributes.AttributeType.PERICIA
const SENTIDOS := CombatAttributes.AttributeType.SENTIDOS

var screen: StudentLevelUpUi
var student: StudentData
var closed := 0
var anchor: Button
var anchor_presses := 0
var leak_spy: Spy
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	closed = 0
	anchor_presses = 0
	anchor = auto_free(Button.new())
	anchor.pressed.connect(func() -> void: anchor_presses += 1)
	add_child(anchor)
	leak_spy = auto_free(Spy.new())
	add_child(leak_spy)
	anchor.grab_focus()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	if is_instance_valid(screen) and screen.is_inside_tree():
		screen.queue_free()


## Aluno do nível 2 com `points` pendentes; espadachim sugere COMBATE, PERICIA, SENTIDOS.
func _student(points: int = 3, class_id: StringName = &"espadachim") -> StudentData:
	var result := StudentData.new()
	result.student_name = "Lia"
	result.student_class_id = class_id
	result.level = 2
	result.pending_attribute_points = points
	return result


func _open(points: int = 3, class_id: StringName = &"espadachim") -> bool:
	student = _student(points, class_id)
	return _open_with(student)


func _open_with(value: StudentData) -> bool:
	student = value
	screen = StudentLevelUpUi.new()
	add_child(screen)
	screen.closed.connect(func() -> void: closed += 1)
	return screen.open(value)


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
	return not is_instance_valid(screen) or screen.is_queued_for_deletion()


func _label_texts() -> Array[String]:
	var texts: Array[String] = []
	for node in screen.find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	return texts


func _suggestion_button() -> Button:
	for node in screen.find_children("*", "Button", true, false):
		if (node as Button).text == "Usar a sugestão da classe" and (node as Button).visible:
			return node
	return null


## Controles habilitados da tela, que formam o anel.
func _enabled() -> Array[Control]:
	var result: Array[Control] = []
	for node in screen.find_children("*", "Button", true, false):
		var button := node as Button
		if not button.disabled and button.is_visible_in_tree():
			result.append(button)
	return result


func _assert_ring() -> void:
	var enabled := _enabled()
	var count := enabled.size()
	assert_int(count).is_greater(0)
	for i in count:
		var control := enabled[i]
		for path: NodePath in [control.focus_neighbor_top, control.focus_neighbor_bottom, control.focus_neighbor_left, control.focus_neighbor_right, control.focus_previous, control.focus_next]:
			assert_bool(path.is_empty()).is_false()
			assert_bool(enabled.has(control.get_node(path))).is_true()
	assert_object(enabled[0].get_node(enabled[0].focus_previous)).is_same(enabled[count - 1])
	assert_object(enabled[count - 1].get_node(enabled[count - 1].focus_next)).is_same(enabled[0])
	for i in count:
		assert_object(enabled[i].get_node(enabled[i].focus_next)).is_same(enabled[(i + 1) % count])


func test_open_returns_false_for_null_student() -> void:
	screen = StudentLevelUpUi.new()
	add_child(screen)
	screen.closed.connect(func() -> void: closed += 1)
	assert_bool(screen.open(null)).is_false()
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_false()
	assert_int(closed).is_equal(0)


func test_open_returns_false_without_pending_points_and_shows_nothing() -> void:
	assert_bool(_open(0)).is_false()
	assert_bool(screen.visible).is_false()
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_false()
	assert_bool(anchor.has_focus()).is_true()
	assert_int(closed).is_equal(0)


func test_layer_is_12_and_group_enters() -> void:
	assert_bool(_open()).is_true()
	assert_int(screen.layer).is_equal(12)
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_true()


func test_title_and_points_texts() -> void:
	_open()
	var texts := _label_texts()
	assert_bool(texts.has("Nível 2!")).is_true()
	assert_bool(texts.has("Pontos para distribuir: 3")).is_true()
	assert_bool(texts.has("Combate +0")).is_true()
	assert_bool(texts.has("Sentidos +0")).is_true()
	assert_bool(texts.has("(+0)")).is_true()


func test_initial_focus_on_suggestion_and_released_from_below() -> void:
	_open()
	assert_object(_suggestion_button()).is_not_null()
	assert_bool(_suggestion_button().has_focus()).is_true()
	assert_bool(anchor.has_focus()).is_false()


func test_unknown_class_hides_suggestion_and_focuses_first_enabled() -> void:
	_open(3, &"classe_que_nao_existe")
	assert_object(_suggestion_button()).is_null()
	assert_bool(screen.plus_button(COMBATE).has_focus()).is_true()


func test_focus_ring_wraps() -> void:
	_open()
	_assert_ring()


func test_focus_ring_skips_disabled_after_changes() -> void:
	_open()
	screen.add_point(MAGIA)
	_assert_ring()
	screen.add_point(MAGIA)
	screen.add_point(MAGIA)
	_assert_ring()
	screen.remove_point(MAGIA)
	_assert_ring()


func test_backdrop_stops_mouse() -> void:
	_open()
	var found := false
	for node in screen.get_children():
		if node is ColorRect:
			assert_int((node as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
			found = true
	assert_bool(found).is_true()


func test_ui_cancel_does_not_close_and_does_not_leak() -> void:
	_open()
	screen.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(_is_freed()).is_false()
	assert_int(closed).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_ui_accept_presses_the_focused_button_only() -> void:
	_open()
	screen.plus_button(MAGIA).grab_focus()
	screen.get_viewport().push_input(_action(&"ui_accept"))
	assert_int(screen.points_left()).is_equal(2)
	assert_int(anchor_presses).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_space_does_not_leak_as_toggle_bag() -> void:
	_open()
	screen.get_viewport().push_input(_space())
	assert_int(leak_spy.leaked).is_equal(0)
	screen.get_viewport().push_input(_action(&"toggle_bag"))
	assert_int(leak_spy.leaked).is_equal(0)
	assert_int(anchor_presses).is_equal(0)


func test_confirm_locked_until_all_points_are_spent() -> void:
	_open()
	assert_bool(screen.confirm_button().disabled).is_true()
	screen.add_point(COMBATE)
	screen.add_point(MAGIA)
	assert_bool(screen.confirm_button().disabled).is_true()
	assert_bool(screen.confirm()).is_false()
	screen.add_point(PERICIA)
	assert_bool(screen.confirm_button().disabled).is_false()
	assert_int(screen.points_left()).is_equal(0)


func test_confirm_when_locked_does_nothing() -> void:
	_open()
	assert_bool(screen.confirm()).is_false()
	assert_int(closed).is_equal(0)
	assert_int(student.pending_attribute_points).is_equal(3)


func test_plus_and_minus_limits() -> void:
	_open(1)
	assert_bool(screen.minus_button(COMBATE).disabled).is_true()
	assert_bool(screen.plus_button(COMBATE).disabled).is_false()
	assert_bool(screen.add_point(COMBATE)).is_true()
	assert_bool(screen.minus_button(COMBATE).disabled).is_false()
	assert_bool(screen.plus_button(MAGIA).disabled).is_true()
	assert_bool(screen.add_point(MAGIA)).is_false()
	assert_bool(screen.remove_point(MAGIA)).is_false()
	assert_bool(screen.remove_point(COMBATE)).is_true()
	assert_int(screen.points_left()).is_equal(1)


func test_attribute_at_cap_cannot_receive_points() -> void:
	var value := _student()
	value.attributes.combate = CombatAttributes.MAX_VALUE
	_open_with(value)
	assert_bool(screen.plus_button(COMBATE).disabled).is_true()
	assert_bool(screen.add_point(COMBATE)).is_false()
	assert_bool(screen.plus_button(MAGIA).disabled).is_false()


func test_all_attributes_at_cap_makes_confirm_valid_and_loses_points() -> void:
	var value := _student()
	for attr in CombatAttributes.AttributeType.values():
		value.attributes.add_value(attr, CombatAttributes.MAX_VALUE)
	_open_with(value)
	assert_int(screen.points_left()).is_equal(0)
	assert_bool(screen.confirm_button().disabled).is_false()
	assert_bool(screen.plus_button(COMBATE).disabled).is_true()
	assert_bool(_suggestion_button().has_focus()).is_true()
	assert_bool(screen.confirm()).is_true()
	assert_int(value.pending_attribute_points).is_equal(0)
	assert_int(closed).is_equal(1)


func test_only_room_that_fits_is_spent() -> void:
	var value := _student()
	for attr in CombatAttributes.AttributeType.values():
		value.attributes.add_value(attr, CombatAttributes.MAX_VALUE)
	value.attributes.add_value(SENTIDOS, -1)
	_open_with(value)
	assert_int(screen.points_left()).is_equal(1)
	assert_bool(screen.confirm_button().disabled).is_true()
	screen.add_point(SENTIDOS)
	assert_bool(screen.confirm_button().disabled).is_false()
	assert_bool(screen.confirm()).is_true()
	assert_int(value.attributes.sentidos).is_equal(CombatAttributes.MAX_VALUE)
	assert_int(value.pending_attribute_points).is_equal(0)


func test_suggestion_distributes_the_class_points() -> void:
	_open()
	screen.apply_suggestion()
	assert_int(screen.points_left()).is_equal(0)
	assert_bool(screen.confirm_button().disabled).is_false()
	assert_bool(screen.minus_button(COMBATE).disabled).is_false()
	assert_bool(screen.minus_button(PERICIA).disabled).is_false()
	assert_bool(screen.minus_button(SENTIDOS).disabled).is_false()
	assert_bool(screen.minus_button(MAGIA).disabled).is_true()
	assert_bool(_suggestion_button().has_focus()).is_true()


func test_suggestion_button_click_applies_it() -> void:
	_open()
	_suggestion_button().pressed.emit()
	assert_int(screen.points_left()).is_equal(0)


func test_focus_stays_on_the_same_button() -> void:
	_open()
	screen.plus_button(MAGIA).grab_focus()
	screen.add_point(MAGIA)
	assert_bool(screen.plus_button(MAGIA).has_focus()).is_true()
	screen.minus_button(MAGIA).grab_focus()
	screen.add_point(COMBATE)
	screen.remove_point(MAGIA)
	assert_bool(screen.plus_button(MAGIA).has_focus() or screen.minus_button(MAGIA).has_focus()).is_true()


func test_focus_moves_to_the_pair_when_the_button_disables() -> void:
	_open(1)
	screen.plus_button(MAGIA).grab_focus()
	screen.add_point(MAGIA)
	assert_bool(screen.plus_button(MAGIA).disabled).is_true()
	assert_bool(screen.minus_button(MAGIA).has_focus()).is_true()
	screen.remove_point(MAGIA)
	assert_bool(screen.minus_button(MAGIA).disabled).is_true()
	assert_bool(screen.plus_button(MAGIA).has_focus()).is_true()


func test_student_is_untouched_until_confirm() -> void:
	_open()
	screen.apply_suggestion()
	screen.add_point(MAGIA)
	screen.remove_point(MAGIA)
	assert_int(student.pending_attribute_points).is_equal(3)
	assert_int(student.attributes.combate).is_equal(0)
	assert_int(student.attributes.pericia).is_equal(0)
	assert_int(student.attributes.sentidos).is_equal(0)


func test_confirm_applies_zeroes_pending_and_closes_once() -> void:
	_open()
	screen.apply_suggestion()
	var panel := screen
	assert_bool(screen.confirm()).is_true()
	assert_bool(screen.confirm()).is_false()
	assert_int(student.attributes.combate).is_equal(1)
	assert_int(student.attributes.pericia).is_equal(1)
	assert_int(student.attributes.sentidos).is_equal(1)
	assert_int(student.pending_attribute_points).is_equal(0)
	assert_int(closed).is_equal(1)
	assert_bool(_is_freed()).is_true()
	assert_bool(panel.is_in_group(&"blocks_player_movement")).is_false()


func test_enter_on_confirm_closes() -> void:
	_open()
	screen.apply_suggestion()
	screen.confirm_button().grab_focus()
	screen.get_viewport().push_input(_action(&"ui_accept"))
	assert_int(closed).is_equal(1)
	assert_int(anchor_presses).is_equal(0)


func test_previous_focus_is_restored_on_close() -> void:
	_open()
	assert_bool(anchor.has_focus()).is_false()
	screen.apply_suggestion()
	screen.confirm()
	assert_bool(anchor.has_focus()).is_true()
