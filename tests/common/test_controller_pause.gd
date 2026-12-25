extends GdUnitTestSuite
## Story 8.5: o aviso do controle desconectado. Só aparece para quem usava o
## controle, pausa a árvore no solo (não na partida em rede) e some ao
## reconectar ou ao usar teclado/mouse.

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	ControllerPause.dismiss()


func after_test() -> void:
	ControllerPause.dismiss()
	_press_key()
	get_tree().paused = false
	TranslationServer.set_locale(_previous_locale)


func _press_joypad() -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	ControllerPause._input(event)


func _press_key() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SHIFT
	event.pressed = true
	ControllerPause._input(event)


## A suíte roda com a árvore ativa: o aviso é conferido e fechado no mesmo
## quadro.
func test_keyboard_user_is_not_interrupted() -> void:
	_press_key()
	ControllerPause._on_joy_connection_changed(0, false)
	assert_bool(ControllerPause.is_showing()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_solo_pauses_and_reconnection_resumes() -> void:
	_press_joypad()
	ControllerPause._on_joy_connection_changed(0, false)
	var shown := ControllerPause.is_showing()
	var paused := get_tree().paused
	var text := ControllerPause.message()
	ControllerPause._on_joy_connection_changed(0, true)
	assert_bool(shown).is_true()
	assert_bool(paused).is_true()
	assert_str(text).is_equal("Reconecte o controle")
	assert_bool(ControllerPause.is_showing()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_keyboard_or_mouse_dismisses_and_keeps_a_previous_pause() -> void:
	get_tree().paused = true
	_press_joypad()
	ControllerPause._on_joy_connection_changed(0, false)
	_press_key()
	var paused := get_tree().paused
	get_tree().paused = false
	assert_bool(ControllerPause.is_showing()).is_false()
	assert_bool(paused).is_true()


func test_match_in_network_does_not_pause_the_tree() -> void:
	var match_marker: Node = auto_free(Node.new())
	add_child(match_marker)
	match_marker.add_to_group(&"keeps_running")
	_press_joypad()
	ControllerPause._on_joy_connection_changed(0, false)
	var shown := ControllerPause.is_showing()
	var paused := get_tree().paused
	ControllerPause.dismiss()
	assert_bool(shown).is_true()
	assert_bool(paused).is_false()
