extends GdUnitTestSuite
## Confirmar e voltar no controle (UX, Interaction Primitives): A e B valem em
## todas as telas, sem tirar as teclas de sempre.


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event


func test_a_confirms_and_b_cancels() -> void:
	assert_bool(_pad(JOY_BUTTON_A).is_action_pressed(&"ui_accept")).is_true()
	assert_bool(_pad(JOY_BUTTON_B).is_action_pressed(&"ui_cancel")).is_true()
	assert_bool(_pad(JOY_BUTTON_A).is_action_pressed(&"ui_cancel")).is_false()
	assert_bool(_pad(JOY_BUTTON_B).is_action_pressed(&"ui_accept")).is_false()


func test_the_keyboard_still_confirms_and_cancels() -> void:
	for code: Key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		assert_bool(_key(code).is_action_pressed(&"ui_accept")).is_true()
	assert_bool(_key(KEY_ESCAPE).is_action_pressed(&"ui_cancel")).is_true()
