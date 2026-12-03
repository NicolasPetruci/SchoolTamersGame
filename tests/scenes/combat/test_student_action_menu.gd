extends GdUnitTestSuite
## Menu do Intervir (Story 2.4): mostra as opções montadas pelo combate,
## desabilitadas com o motivo no texto, pede o alvo quando há mais de um e
## avisa a escolha. Navegável por foco (controle/teclado).

const StudentActionMenu := preload("res://scenes/combat/student_action_menu.gd")

var menu: Node
var chosen: Array = []
var closes: Array = []
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	menu = auto_free(StudentActionMenu.new())
	add_child(menu)
	chosen = []
	closes = []
	menu.action_chosen.connect(func(option: Dictionary, target: int) -> void: chosen.append([option.id, target]))
	menu.closed.connect(func() -> void: closes.append(true))


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _options() -> Array:
	return [
		{"id": &"heal", "text": "Cura Rápida (10 Mana)", "enabled": true, "targets": []},
		{"id": &"react", "text": "Ataque Rápido (10 Vigor) — reação: dispara sozinha", "enabled": false, "targets": []},
		{"id": &"attack", "text": "Atacar", "enabled": true, "targets": [{"name": "Lobo", "value": 1}, {"name": "Slime", "value": 2}]},
		{"id": &"solo", "text": "Golpe", "enabled": true, "targets": [{"name": "Lobo", "value": 4}]},
	]


func _texts() -> Array:
	return menu.option_buttons().map(func(b: Button) -> String: return b.text)


func test_starts_closed() -> void:
	assert_bool(menu.is_open()).is_false()
	assert_bool(menu.visible).is_false()


func test_open_lists_options_and_cancel() -> void:
	menu.open(_options())
	assert_bool(menu.visible).is_true()
	assert_str(menu.title_text()).is_equal("Ação do aluno")
	assert_array(_texts()).is_equal(["Cura Rápida (10 Mana)", "Ataque Rápido (10 Vigor) — reação: dispara sozinha", "Atacar", "Golpe", "Cancelar"])
	var buttons: Array[Button] = menu.option_buttons()
	assert_bool(buttons[0].disabled).is_false()
	assert_bool(buttons[1].disabled).is_true()


func test_focus_goes_to_first_enabled() -> void:
	var options := _options()
	options[0].enabled = false
	menu.open(options)
	assert_object(menu.get_viewport().gui_get_focus_owner()).is_same(menu.option_buttons()[2])


func test_option_without_target_is_chosen_and_closes() -> void:
	menu.open(_options())
	menu.press(0)
	assert_array(chosen).is_equal([[&"heal", -1]])
	assert_bool(menu.is_open()).is_false()
	assert_array(closes).is_equal([true])


func test_disabled_option_does_nothing() -> void:
	menu.open(_options())
	menu.press(1)
	assert_array(chosen).is_empty()
	assert_bool(menu.is_open()).is_true()


func test_single_target_is_chosen_directly() -> void:
	menu.open(_options())
	menu.press(3)
	assert_array(chosen).is_equal([[&"solo", 4]])


func test_several_targets_ask_which() -> void:
	menu.open(_options())
	menu.press(2)
	assert_bool(menu.is_choosing_target()).is_true()
	assert_str(menu.title_text()).is_equal("Escolha o alvo")
	assert_array(_texts()).is_equal(["Lobo", "Slime", "Voltar"])
	menu.press(1)
	assert_array(chosen).is_equal([[&"attack", 2]])
	assert_bool(menu.is_open()).is_false()


func test_back_from_targets_returns_to_options() -> void:
	menu.open(_options())
	menu.press(2)
	menu.press(2)
	assert_bool(menu.is_choosing_target()).is_false()
	assert_str(menu.title_text()).is_equal("Ação do aluno")
	assert_array(chosen).is_empty()


func test_cancel_closes_without_choice() -> void:
	menu.open(_options())
	menu.press(4)
	assert_array(chosen).is_empty()
	assert_array(closes).is_equal([true])


func test_ui_cancel_goes_back_then_closes() -> void:
	menu.open(_options())
	menu.press(2)
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	menu._unhandled_input(cancel)
	assert_bool(menu.is_choosing_target()).is_false()
	assert_bool(menu.is_open()).is_true()
	menu._unhandled_input(cancel)
	assert_bool(menu.is_open()).is_false()
	assert_array(chosen).is_empty()


func test_focus_wraps_and_stays_inside_menu() -> void:
	menu.open(_options())
	var buttons: Array[Button] = menu.option_buttons()
	var last := buttons.size() - 1
	assert_object(buttons[0].get_node(buttons[0].focus_neighbor_top)).is_same(buttons[last])
	assert_object(buttons[last].get_node(buttons[last].focus_neighbor_bottom)).is_same(buttons[0])
	assert_object(buttons[2].get_node(buttons[2].focus_neighbor_left)).is_same(buttons[2])
	assert_object(buttons[2].get_node(buttons[2].focus_neighbor_right)).is_same(buttons[2])


func test_close_gives_focus_back() -> void:
	var outside := Button.new()
	add_child(outside)
	outside.grab_focus()
	menu.open(_options())
	assert_object(menu.get_viewport().gui_get_focus_owner()).is_not_same(outside)
	menu.close()
	assert_object(menu.get_viewport().gui_get_focus_owner()).is_same(outside)
	outside.free()


func test_update_options_keeps_focused_index() -> void:
	menu.open(_options())
	menu.option_buttons()[3].grab_focus()
	var options := _options()
	options[3].text = "Golpe (novo)"
	menu.update_options(options)
	assert_str(menu.option_buttons()[3].text).is_equal("Golpe (novo)")
	assert_object(menu.get_viewport().gui_get_focus_owner()).is_same(menu.option_buttons()[3])


func test_update_options_while_choosing_target_rereads_targets() -> void:
	menu.open(_options())
	menu.press(2)
	var options := _options()
	options[2].targets = [{"name": "Slime", "value": 2}, {"name": "Lobo", "value": 1}, {"name": "Rato", "value": 5}]
	menu.update_options(options)
	assert_bool(menu.is_choosing_target()).is_true()
	assert_array(_texts()).is_equal(["Slime", "Lobo", "Rato", "Voltar"])


func test_update_options_leaves_targets_if_option_disabled() -> void:
	menu.open(_options())
	menu.press(2)
	var options := _options()
	options[2].enabled = false
	menu.update_options(options)
	assert_bool(menu.is_choosing_target()).is_false()
	assert_str(menu.title_text()).is_equal("Ação do aluno")
