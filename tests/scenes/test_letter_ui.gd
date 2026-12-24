extends GdUnitTestSuite
## A tela da carta (Story 4.10, T3): foco, anel, passos do pedido, cancelar e tamanho.

const LetterUiScript := preload("res://scenes/mail/letter_ui.gd")

var _previous_locale := ""
var _data: PlayerData
var _ui: LetterUiScript
var _closed := 0


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_data = PlayerData.new()
	_closed = 0


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _open(month: int, size: Vector2i = Vector2i(1152, 648)) -> LetterState:
	if month == 0:
		ParentsMail.deliver_farewell(_data)
	else:
		ParentsMail.on_month_ended(_data, month)
	var letter := _data.mail.letters[-1]
	var sub: SubViewport = auto_free(SubViewport.new())
	sub.size = size
	add_child(sub)
	_ui = LetterUiScript.new()
	sub.add_child(_ui)
	_ui.closed.connect(func() -> void: _closed += 1)
	_ui.open_for(letter)
	return letter


func _push(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		_ui.get_viewport().push_input(event)


func _focused() -> Control:
	return _ui.get_viewport().gui_get_focus_owner()


func _texts() -> Array:
	return _ui.buttons().map(func(b: Button) -> String: return b.text)


func _press(label: String) -> void:
	for button in _ui.buttons():
		if button.text == label:
			button.grab_focus()
			_push(&"ui_accept")
			return
	fail("Sem o botão '%s' em %s" % [label, _texts()])


func test_farewell_shows_the_note_and_keeping_marks_it_read() -> void:
	var letter := _open(0)
	assert_str(_ui.title_text()).is_equal("Bilhete dos pais")
	assert_str(_ui.body_text()).contains("três pães caseiros")
	assert_str(_ui.received_text()).is_equal("Veio junto: 3 × Pão caseiro.")
	assert_array(_texts()).is_equal(["Guardar a carta"])
	assert_object(_focused()).is_same(_ui.buttons()[0])
	assert_bool(_ui.is_in_group(&"blocks_player_movement")).is_true()
	_push(&"ui_accept")
	assert_bool(_ui.is_open()).is_false()
	assert_bool(letter.read).is_true()
	assert_int(_closed).is_equal(1)


func test_cancel_keeps_a_letter_without_request() -> void:
	var letter := _open(1)
	assert_str(_ui.received_text()).is_equal("Vieram 50 moedas.")
	_push(&"ui_cancel")
	assert_bool(letter.read).is_true()
	assert_int(_closed).is_equal(1)


func test_asking_letter_shows_the_options_and_cancel_does_not_close() -> void:
	var letter := _open(2)
	assert_array(_texts()).is_equal(["Pão caseiro", "Torta da mamãe", "Chá de ervas da vó", "Adorno entalhado", "Ninho de palha trançada", "Não preciso de nada"])
	assert_object(_focused()).is_same(_ui.buttons()[0])
	_push(&"ui_cancel")
	assert_bool(_ui.is_open()).is_true()
	assert_bool(letter.read).is_false()
	assert_int(_closed).is_equal(0)


func test_focus_ring_wraps_and_never_leaves_the_screen() -> void:
	_open(2)
	var buttons := _ui.buttons()
	assert_object(buttons[0].get_node(buttons[0].focus_previous)).is_same(buttons[-1])
	assert_object(buttons[-1].get_node(buttons[-1].focus_next)).is_same(buttons[0])
	for button in buttons:
		for path in [button.focus_neighbor_top, button.focus_neighbor_bottom, button.focus_neighbor_left, button.focus_neighbor_right]:
			assert_bool(buttons.has(button.get_node(path))).is_true()


func test_choosing_asks_for_confirmation_with_focus_on_back() -> void:
	var letter := _open(2)
	_press("Torta da mamãe")
	assert_str(_ui.prompt_text()).is_equal("Pedir Torta da mamãe?")
	assert_array(_texts()).is_equal(["Voltar", "Pedir"])
	assert_object(_focused()).is_same(_ui.buttons()[0])
	_push(&"ui_accept")
	assert_bool(letter.request_answered).is_false()
	assert_int(_ui.step()).is_equal(LetterUiScript.Step.OPTIONS)
	assert_object(_focused()).is_same(_ui.buttons()[1])
	_press("Torta da mamãe")
	_press("Pedir")
	assert_str(String(letter.request_id)).is_equal("torta_da_mamae")
	assert_bool(letter.read).is_true()
	assert_int(_closed).is_equal(1)


func test_father_work_asks_for_the_type_and_cancel_goes_back() -> void:
	var letter := _open(2)
	_press("Adorno entalhado")
	assert_int(_ui.step()).is_equal(LetterUiScript.Step.TYPE)
	assert_array(_texts()).is_equal(["Bestas", "Mortos-Vivos", "Celestiais", "Dracônicos", "Elementais", "Golens", "Espirituais", "Voltar"])
	_push(&"ui_cancel")
	assert_int(_ui.step()).is_equal(LetterUiScript.Step.OPTIONS)
	assert_object(_focused()).is_same(_ui.buttons()[3])
	_press("Ninho de palha trançada")
	_press("Golens")
	assert_str(_ui.prompt_text()).is_equal("Pedir Ninho de Palha Trançada (Golens)?")
	_push(&"ui_cancel")
	assert_int(_ui.step()).is_equal(LetterUiScript.Step.TYPE)
	assert_object(_focused()).is_same(_ui.buttons()[5])
	_press("Golens")
	_press("Pedir")
	assert_str(String(letter.request_id)).is_equal("ninho_trancado_golens")
	assert_int(_closed).is_equal(1)


func test_nothing_is_an_answer() -> void:
	var letter := _open(2)
	_press("Não preciso de nada")
	assert_str(_ui.prompt_text()).is_equal("Não pedir nada desta vez?")
	_press("Confirmar")
	assert_bool(letter.request_answered).is_true()
	assert_str(String(letter.request_id)).is_equal("")
	assert_int(_closed).is_equal(1)


func test_enter_repeating_from_the_previous_dialog_chooses_nothing() -> void:
	_open(2)
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = true
	event.echo = true
	_ui.get_viewport().push_input(event)
	assert_int(_ui.step()).is_equal(LetterUiScript.Step.OPTIONS)


func test_backdrop_holds_the_mouse() -> void:
	_open(2)
	assert_int(_ui.backdrop().mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)


func test_previous_focus_returns_on_close() -> void:
	var anchor: Button = auto_free(Button.new())
	add_child(anchor)
	ParentsMail.on_month_ended(_data, 1)
	anchor.grab_focus()
	_ui = auto_free(LetterUiScript.new())
	add_child(_ui)
	_ui.open_for(_data.mail.letters[0])
	_push(&"ui_cancel")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(anchor)


func test_every_step_fits_the_smallest_window_without_scrolling() -> void:
	_open(2, Vector2i(640, 360))
	for step_button: String in ["", "Adorno entalhado", "Bestas"]:
		if step_button != "":
			_press(step_button)
		await await_millis(50)
		var panel: Control = _ui.scroll().get_parent()
		assert_bool(Rect2(Vector2.ZERO, Vector2(640, 360)).encloses(panel.get_global_rect())) \
				.override_failure_message("passo '%s': %s" % [step_button, panel.get_global_rect()]).is_true()
		assert_float(_ui.scroll().get_v_scroll_bar().max_value).is_less_equal(_ui.scroll().size.y)
