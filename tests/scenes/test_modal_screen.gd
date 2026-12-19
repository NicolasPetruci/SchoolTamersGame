extends GdUnitTestSuite
## Base das telas modais (Story 4.7, T2): abrir e fechar com guarda de dupla chamada,
## grupo que trava o avatar, fundo STOP, ui_cancel lido no _input, clique direito no
## fundo, ganchos virtuais, devolução do foco, botão e anel de foco. Usa uma subclasse
## mínima criada aqui, como as telas de verdade fazem.

const ModalScreenScript := preload("res://scenes/common/modal_screen.gd")

## Conta o que chega ao _unhandled_input: o que a base engole não pode vazar.
class Spy extends Node:
	var leaked := 0
	## Quantos ui_cancel chegaram ao `_input` deste nó (que entra na árvore antes da tela,
	## então lê depois dela): só os que a tela não consumiu.
	var seen_in_input := 0

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			seen_in_input += 1

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interact"):
			leaked += 1


## Subclasse mínima: um botão e contadores dos ganchos.
class Probe extends "res://scenes/common/modal_screen.gd":
	var build_count := 0
	var opened_hook := 0
	var closed_hook := 0
	var cancel_hook := 0
	var handled_hook := 0
	## A tela pega o ui_cancel no _handle_input (como o Caderno faz com as suas teclas).
	var swallow_cancel := false
	## A tela não fecha no cancelar.
	var keep_open_on_cancel := false
	var button: Button

	func _build_content() -> void:
		build_count += 1
		button = make_button("Um")
		add_child(button)

	func _first_focus() -> Control:
		return button

	func _handle_input(event: InputEvent) -> bool:
		if event.is_action(&"interact"):
			handled_hook += 1
			return true
		if swallow_cancel and event.is_action(&"ui_cancel"):
			return true
		return false

	func _on_cancel() -> void:
		cancel_hook += 1
		if not keep_open_on_cancel:
			close()

	func _on_opened() -> void:
		opened_hook += 1

	func _on_closed() -> void:
		closed_hook += 1


var screen: Probe
var anchor: Button
var leak_spy: Spy
var opened_count := 0
var closed_count := 0


func before_test() -> void:
	opened_count = 0
	closed_count = 0
	anchor = auto_free(Button.new())
	add_child(anchor)
	leak_spy = auto_free(Spy.new())
	add_child(leak_spy)
	anchor.grab_focus()


func after_test() -> void:
	if is_instance_valid(screen) and screen.is_inside_tree():
		screen.queue_free()


func _make(swallow: bool = false) -> Probe:
	screen = Probe.new()
	screen.swallow_cancel = swallow
	add_child(screen)
	screen.opened.connect(func() -> void: opened_count += 1)
	screen.closed.connect(func() -> void: closed_count += 1)
	return screen


func _action(action: StringName, pressed: bool = true) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func _click(button: MouseButton, pressed: bool = true) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func test_starts_closed_and_hidden() -> void:
	_make()
	assert_bool(screen.is_open()).is_false()
	assert_bool(screen.visible).is_false()
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_false()


func test_open_and_close_toggle_state_group_and_signals() -> void:
	_make()
	screen.open()
	assert_bool(screen.is_open()).is_true()
	assert_bool(screen.visible).is_true()
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_true()
	assert_int(opened_count).is_equal(1)
	screen.close()
	assert_bool(screen.is_open()).is_false()
	assert_bool(screen.visible).is_false()
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_false()
	assert_int(closed_count).is_equal(1)


func test_double_open_and_double_close_do_nothing() -> void:
	_make()
	screen.close()
	assert_int(closed_count).is_equal(0)
	screen.open()
	screen.open()
	assert_int(opened_count).is_equal(1)
	assert_int(screen.opened_hook).is_equal(1)
	screen.close()
	screen.close()
	assert_int(closed_count).is_equal(1)
	assert_int(screen.closed_hook).is_equal(1)


func test_build_content_runs_once_across_openings() -> void:
	_make()
	screen.open()
	screen.close()
	screen.open()
	assert_int(screen.build_count).is_equal(1)


func test_backdrop_is_full_rect_stop_and_dims_by_alpha() -> void:
	_make()
	screen.dim_alpha = 0.6
	screen.open()
	var backdrop := screen.backdrop()
	assert_int(backdrop.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_float(backdrop.color.a).is_equal_approx(0.6, 0.001)
	assert_float(backdrop.anchor_right).is_equal(1.0)
	assert_float(backdrop.anchor_bottom).is_equal(1.0)


func test_dim_alpha_is_read_at_each_opening() -> void:
	_make()
	screen.open()
	screen.close()
	screen.dim_alpha = 0.3
	screen.open()
	assert_float(screen.backdrop().color.a).is_equal_approx(0.3, 0.001)


func test_open_releases_previous_focus_and_focuses_first_control() -> void:
	_make()
	screen.open()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_same(screen.button)


func test_close_returns_focus_to_previous_control() -> void:
	_make()
	screen.open()
	screen.close()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_same(anchor)


func test_close_does_not_return_focus_to_hidden_or_unfocusable_control() -> void:
	_make()
	screen.open()
	anchor.visible = false
	screen.close()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_not_same(anchor)
	anchor.visible = true
	anchor.grab_focus()
	screen.open()
	anchor.focus_mode = Control.FOCUS_NONE
	screen.close()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_not_same(anchor)


func test_close_does_not_return_focus_to_freed_control() -> void:
	_make()
	screen.open()
	anchor.queue_free()
	screen.close()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_not_same(anchor)


func test_escape_by_push_input_closes_and_does_not_leak() -> void:
	_make()
	screen.open()
	screen.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(screen.is_open()).is_false()
	assert_int(screen.cancel_hook).is_equal(1)
	assert_int(leak_spy.leaked).is_equal(0)


func test_escape_release_and_echo_do_not_close() -> void:
	_make()
	screen.open()
	screen.get_viewport().push_input(_action(&"ui_cancel", false))
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ESCAPE
	key.keycode = KEY_ESCAPE
	key.pressed = true
	key.echo = true
	## O eco precisa ser mesmo o ui_cancel, senão o teste passaria por engano.
	assert_bool(key.is_action(&"ui_cancel")).is_true()
	screen.get_viewport().push_input(key)
	assert_bool(screen.is_open()).is_true()
	assert_int(screen.cancel_hook).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_escape_ignored_when_closed() -> void:
	_make()
	screen.get_viewport().push_input(_action(&"ui_cancel"))
	assert_int(screen.cancel_hook).is_equal(0)
	## Fechada, a tela não consome a tecla: ela segue para o resto do jogo.
	assert_int(leak_spy.seen_in_input).is_equal(1)


func test_on_cancel_override_can_keep_screen_open() -> void:
	_make()
	screen.keep_open_on_cancel = true
	screen.open()
	screen.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(screen.is_open()).is_true()
	assert_int(screen.cancel_hook).is_equal(1)
	assert_int(leak_spy.leaked).is_equal(0)


func test_handle_input_hook_runs_before_cancel_and_can_swallow_it() -> void:
	_make(true)
	screen.open()
	screen.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(screen.is_open()).is_true()
	assert_int(screen.cancel_hook).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_handle_input_hook_consumes_own_keys_without_closing() -> void:
	_make()
	screen.open()
	screen.get_viewport().push_input(_action(&"interact"))
	assert_int(screen.handled_hook).is_equal(1)
	assert_bool(screen.is_open()).is_true()
	assert_int(leak_spy.leaked).is_equal(0)


func test_right_click_on_backdrop_closes() -> void:
	_make()
	screen.open()
	screen.backdrop().gui_input.emit(_click(MOUSE_BUTTON_RIGHT))
	assert_bool(screen.is_open()).is_false()
	assert_int(screen.cancel_hook).is_equal(1)


func test_left_click_wheel_and_right_release_on_backdrop_do_not_close() -> void:
	_make()
	screen.open()
	screen.backdrop().gui_input.emit(_click(MOUSE_BUTTON_LEFT))
	screen.backdrop().gui_input.emit(_click(MOUSE_BUTTON_WHEEL_UP))
	screen.backdrop().gui_input.emit(_click(MOUSE_BUTTON_WHEEL_DOWN))
	screen.backdrop().gui_input.emit(_click(MOUSE_BUTTON_RIGHT, false))
	assert_bool(screen.is_open()).is_true()


func test_hooks_opened_and_closed_run() -> void:
	_make()
	screen.open()
	assert_int(screen.opened_hook).is_equal(1)
	screen.close()
	assert_int(screen.closed_hook).is_equal(1)


func test_make_button_has_focus_ring_and_hover_focus() -> void:
	_make()
	screen.open()
	var button := screen.make_button("Teste")
	screen.add_child(button)
	assert_str(button.text).is_equal("Teste")
	assert_int(button.focus_mode).is_equal(Control.FOCUS_ALL)
	var style := button.get_theme_stylebox("focus") as StyleBoxFlat
	assert_object(style).is_not_null()
	assert_bool(style.draw_center).is_false()
	assert_object(style.border_color).is_equal(Color("#f2c14e"))
	assert_int(style.border_width_left).is_equal(2)
	button.mouse_entered.emit()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_same(button)


func test_link_focus_builds_a_wrapping_ring() -> void:
	_make()
	var ring: Array[Control] = []
	for i in 3:
		var b := screen.make_button("B%d" % i)
		screen.add_child(b)
		ring.append(b)
	screen.link_focus(ring)
	assert_object(ring[0].get_node(ring[0].focus_neighbor_top)).is_same(ring[2])
	assert_object(ring[2].get_node(ring[2].focus_neighbor_bottom)).is_same(ring[0])
	assert_object(ring[1].get_node(ring[1].focus_next)).is_same(ring[2])
	assert_object(ring[1].get_node(ring[1].focus_previous)).is_same(ring[0])
	assert_object(ring[0].get_node(ring[0].focus_previous)).is_same(ring[2])
	assert_object(ring[2].get_node(ring[2].focus_next)).is_same(ring[0])
	assert_object(ring[1].get_node(ring[1].focus_neighbor_left)).is_same(ring[0])
	assert_object(ring[1].get_node(ring[1].focus_neighbor_right)).is_same(ring[2])


func test_right_click_on_a_button_cancels_like_the_backdrop() -> void:
	_make()
	screen.open()
	screen.button.gui_input.emit(_click(MOUSE_BUTTON_RIGHT))
	assert_bool(screen.is_open()).is_false()
	assert_int(screen.cancel_hook).is_equal(1)


func test_left_click_wheel_and_right_release_on_a_button_do_not_cancel() -> void:
	_make()
	screen.open()
	screen.button.gui_input.emit(_click(MOUSE_BUTTON_LEFT))
	screen.button.gui_input.emit(_click(MOUSE_BUTTON_WHEEL_UP))
	screen.button.gui_input.emit(_click(MOUSE_BUTTON_RIGHT, false))
	assert_bool(screen.is_open()).is_true()
	assert_int(screen.cancel_hook).is_equal(0)


func test_make_button_without_hover_focus_keeps_focus_on_mouse_enter() -> void:
	_make()
	screen.open()
	var button := screen.make_button("Sem foco ao passar", false)
	screen.add_child(button)
	button.mouse_entered.emit()
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_not_same(button)
	assert_object(screen.get_viewport().gui_get_focus_owner()).is_same(screen.button)
