extends GdUnitTestSuite
## Tela do Caderno do Aluno (Story 4.7, T3/T5): 8 abas na ordem, troca por Q/E, LB/RB,
## direcional e clique (dando a volta), memória da aba e do cursor fora do save, estado
## vazio, aba ativa com marca no texto, Tab/Esc/clique direito fecham, foco devolvido,
## tamanho dentro da viewport em 1152x648 e 640x360 e as cores da DESIGN.md.

const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")

const TAB_NAMES: Array[String] = [
	"Calendário", "Bolsa", "Criaturas", "Bestiário", "Amizades", "Missões", "Biblioteca", "Opções"]
const SERPENT_RED := Color("#c8343e")

## Conta o que chega ao _unhandled_input (o que o Caderno engole não pode vazar).
class Spy extends Node:
	var leaked := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"toggle_bag") or event.is_action_pressed(&"interact") or event.is_action_pressed(&"student_intervene"):
			leaked += 1


var ui: NotebookUiScript
var anchor: Button
var leak_spy: Spy
var _previous_locale := ""
var _saved_tab := 0
var _saved_cursors: Dictionary = {}


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_saved_tab = GameState.notebook_tab
	_saved_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_tab = 0
	GameState.notebook_cursors = {}
	anchor = auto_free(Button.new())
	add_child(anchor)
	leak_spy = auto_free(Spy.new())
	add_child(leak_spy)
	anchor.grab_focus()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.notebook_tab = _saved_tab
	GameState.notebook_cursors = _saved_cursors
	if is_instance_valid(ui) and ui.is_inside_tree():
		ui.queue_free()


func _open() -> NotebookUiScript:
	ui = NotebookUiScript.new()
	add_child(ui)
	ui.open()
	return ui


## O Caderno dentro de um SubViewport de `size`, para mudar o tamanho da janela de verdade.
func _open_in_subviewport(size: Vector2i) -> SubViewport:
	var sub: SubViewport = auto_free(SubViewport.new())
	sub.size = size
	add_child(sub)
	ui = NotebookUiScript.new()
	sub.add_child(ui)
	ui.open()
	return sub


func _label(label_name: String) -> Label:
	return ui.find_child(label_name, true, false) as Label


func _action(action: StringName, pressed: bool = true) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func _joy(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	return event


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func _click(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _focused() -> Control:
	return ui.get_viewport().gui_get_focus_owner()


## As cores que valem na tela (do tema ou postas no nó), não só as sobrescritas.
func _colors_in(node: Node, found: Array[Color]) -> void:
	if node is ColorRect:
		found.append((node as ColorRect).color)
	if node is Label:
		found.append((node as Label).get_theme_color("font_color"))
	if node is Panel or node is PanelContainer or node is Button:
		var control := node as Control
		for style_name in ["panel", "normal", "hover", "pressed", "focus"]:
			if control.has_theme_stylebox(style_name):
				var style := control.get_theme_stylebox(style_name) as StyleBoxFlat
				if style != null:
					found.append(style.bg_color)
					found.append(style.border_color)
	for child in node.get_children():
		_colors_in(child, found)


# --- Abas ---

func test_has_eight_tabs_in_order() -> void:
	_open()
	assert_int(ui.tab_buttons().size()).is_equal(8)
	for i in 8:
		assert_str(ui.tab_buttons()[i].text.trim_prefix("▸ ")).is_equal(TAB_NAMES[i])


func test_layer_is_12_and_dim_is_60_percent() -> void:
	_open()
	assert_int(ui.layer).is_equal(12)
	assert_float(ui.backdrop().color.a).is_equal_approx(0.6, 0.001)
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_true()


func test_opens_on_first_tab_with_focus_on_it() -> void:
	_open()
	assert_int(ui.current_tab()).is_equal(0)
	assert_object(_focused()).is_same(ui.tab_buttons()[0])


func test_reopens_on_remembered_tab_with_focus_on_it() -> void:
	GameState.notebook_tab = 5
	_open()
	assert_int(ui.current_tab()).is_equal(5)
	assert_object(_focused()).is_same(ui.tab_buttons()[5])
	assert_str(ui.title_text()).is_equal("Missões")


func test_active_tab_has_marker_in_text_and_others_do_not() -> void:
	_open()
	ui.select_tab(2)
	for i in 8:
		var starts := ui.tab_buttons()[i].text.begins_with("▸ ")
		assert_bool(starts).is_equal(i == 2)
	assert_str(ui.tab_buttons()[2].text).is_equal("▸ Criaturas")
	assert_str(ui.tab_buttons()[3].text).is_equal("Bestiário")


func test_active_tab_is_gold_and_wider() -> void:
	_open()
	ui.select_tab(1)
	var active := ui.tab_buttons()[1].get_theme_stylebox("normal") as StyleBoxFlat
	var other := ui.tab_buttons()[0].get_theme_stylebox("normal") as StyleBoxFlat
	assert_object(active.bg_color).is_equal(Color("#f2c14e"))
	assert_object(other.bg_color).is_equal(Color("#d9caa3"))
	assert_float(ui.tab_buttons()[1].size.x).is_greater(ui.tab_buttons()[0].size.x)


func test_every_tab_shows_title_and_empty_state() -> void:
	_open()
	for i in 8:
		ui.select_tab(i)
		assert_str(ui.title_text()).is_equal(TAB_NAMES[i])
		assert_str(ui.empty_text()).is_equal("Nenhuma anotação ainda.")


func test_footer_shows_page_numbers() -> void:
	_open()
	assert_array(ui.page_footer_texts()).is_equal(["1", "2"])
	ui.select_tab(3)
	assert_array(ui.page_footer_texts()).is_equal(["7", "8"])


func test_hint_line_text() -> void:
	_open()
	## Story 9.8: as teclas são glifos (aqui, o código de cada um) do
	## dispositivo em uso.
	assert_str(ui.hint_text()).is_equal("[k:81] [k:69] abas [k:4194305] fechar")
	Controls.observe(_joy(JOY_BUTTON_Y))
	assert_str(ui.hint_text()).is_equal("[b:9] [b:10] abas [b:1] fechar")
	Controls.observe(_action_key(KEY_SHIFT))


func _action_key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	return event


# --- Troca de aba ---

func test_e_and_q_cycle_tabs_and_wrap() -> void:
	_open()
	ui.get_viewport().push_input(_action(&"notebook_tab_next"))
	assert_int(ui.current_tab()).is_equal(1)
	ui.get_viewport().push_input(_action(&"notebook_tab_prev"))
	ui.get_viewport().push_input(_action(&"notebook_tab_prev"))
	assert_int(ui.current_tab()).is_equal(7)
	ui.get_viewport().push_input(_action(&"notebook_tab_next"))
	assert_int(ui.current_tab()).is_equal(0)
	assert_object(_focused()).is_same(ui.tab_buttons()[0])


func test_real_q_and_e_keys_cycle_tabs() -> void:
	_open()
	ui.get_viewport().push_input(_key(KEY_E))
	assert_int(ui.current_tab()).is_equal(1)
	ui.get_viewport().push_input(_key(KEY_Q))
	assert_int(ui.current_tab()).is_equal(0)


func test_lb_and_rb_cycle_tabs_and_wrap() -> void:
	_open()
	ui.get_viewport().push_input(_joy(JOY_BUTTON_LEFT_SHOULDER))
	assert_int(ui.current_tab()).is_equal(7)
	ui.get_viewport().push_input(_joy(JOY_BUTTON_RIGHT_SHOULDER))
	assert_int(ui.current_tab()).is_equal(0)
	ui.get_viewport().push_input(_joy(JOY_BUTTON_RIGHT_SHOULDER))
	assert_int(ui.current_tab()).is_equal(1)


func test_tab_cycling_ignores_release_and_echo() -> void:
	_open()
	ui.get_viewport().push_input(_action(&"notebook_tab_next", false))
	var echo := _key(KEY_E)
	echo.echo = true
	ui.get_viewport().push_input(echo)
	assert_int(ui.current_tab()).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_directional_moves_between_tabs_with_wrap() -> void:
	_open()
	ui.get_viewport().push_input(_action(&"ui_down"))
	assert_int(ui.current_tab()).is_equal(1)
	ui.get_viewport().push_input(_action(&"ui_up"))
	ui.get_viewport().push_input(_action(&"ui_up"))
	assert_int(ui.current_tab()).is_equal(7)


func test_focusing_a_tab_shows_it() -> void:
	_open()
	ui.tab_buttons()[4].grab_focus()
	assert_int(ui.current_tab()).is_equal(4)
	assert_str(ui.title_text()).is_equal("Amizades")


func test_clicking_a_tab_selects_it() -> void:
	_open()
	ui.tab_buttons()[6].pressed.emit()
	assert_int(ui.current_tab()).is_equal(6)
	assert_str(ui.title_text()).is_equal("Biblioteca")


func test_select_tab_ignores_out_of_range() -> void:
	_open()
	ui.select_tab(3)
	ui.select_tab(8)
	ui.select_tab(-1)
	assert_int(ui.current_tab()).is_equal(3)


# --- Memória (fora do save) ---

func test_selected_tab_is_remembered_by_game_state_and_new_instance() -> void:
	_open()
	ui.select_tab(5)
	assert_int(GameState.notebook_tab).is_equal(5)
	ui.close()
	ui.queue_free()
	_open()
	assert_int(ui.current_tab()).is_equal(5)
	assert_object(_focused()).is_same(ui.tab_buttons()[5])


func test_cursor_per_tab_defaults_to_zero_and_is_kept() -> void:
	_open()
	assert_int(ui.cursor_of(2)).is_equal(0)
	ui.remember_cursor(2, 4)
	ui.remember_cursor(3, 1)
	assert_int(ui.cursor_of(2)).is_equal(4)
	assert_int(ui.cursor_of(3)).is_equal(1)
	assert_int(ui.cursor_of(0)).is_equal(0)
	assert_int(GameState.notebook_cursors[2]).is_equal(4)


func test_cursor_ignores_invalid_tab_and_negative_index() -> void:
	_open()
	ui.remember_cursor(9, 3)
	ui.remember_cursor(1, -2)
	assert_int(ui.cursor_of(9)).is_equal(0)
	assert_int(ui.cursor_of(1)).is_equal(0)


func test_cursor_survives_a_new_instance() -> void:
	_open()
	ui.remember_cursor(4, 7)
	ui.close()
	ui.queue_free()
	_open()
	assert_int(ui.cursor_of(4)).is_equal(7)


# --- Fechar ---

func test_tab_key_action_closes_and_does_not_leak() -> void:
	_open()
	ui.get_viewport().push_input(_action(&"open_notebook"))
	assert_bool(ui.is_open()).is_false()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_false()
	assert_int(leak_spy.leaked).is_equal(0)


func test_physical_tab_key_closes_instead_of_moving_focus() -> void:
	_open()
	ui.get_viewport().push_input(_key(KEY_TAB))
	assert_bool(ui.is_open()).is_false()


func test_interact_and_intervene_are_consumed_in_every_phase() -> void:
	_open()
	## Story 9.8: o X do controle virou a bolsa (fecha o Caderno, como o Espaço).
	for index in [JOY_BUTTON_Y]:
		var press := _joy(index)
		ui.get_viewport().push_input(press)
		assert_bool(ui.get_viewport().is_input_handled()).is_true()
		var release := _joy(index)
		release.pressed = false
		ui.get_viewport().push_input(release)
		assert_bool(ui.get_viewport().is_input_handled()).is_true()
	for action in [&"interact", &"student_intervene"]:
		ui.get_viewport().push_input(_action(action))
		assert_bool(ui.get_viewport().is_input_handled()).is_true()
		ui.get_viewport().push_input(_action(action, false))
		assert_bool(ui.get_viewport().is_input_handled()).is_true()
	assert_int(leak_spy.leaked).is_equal(0)
	assert_bool(ui.is_open()).is_true()
	assert_int(ui.current_tab()).is_equal(0)


func test_right_click_on_a_tab_closes() -> void:
	_open()
	ui.tab_buttons()[3].gui_input.emit(_click(MOUSE_BUTTON_RIGHT))
	assert_bool(ui.is_open()).is_false()


func test_left_click_on_a_tab_does_not_close() -> void:
	_open()
	ui.tab_buttons()[3].gui_input.emit(_click(MOUSE_BUTTON_LEFT))
	assert_bool(ui.is_open()).is_true()


func test_hover_does_not_switch_tabs_but_pressing_does() -> void:
	_open()
	ui.tab_buttons()[4].mouse_entered.emit()
	assert_int(ui.current_tab()).is_equal(0)
	assert_object(_focused()).is_same(ui.tab_buttons()[0])
	ui.tab_buttons()[4].pressed.emit()
	assert_int(ui.current_tab()).is_equal(4)


func test_start_button_closes() -> void:
	_open()
	ui.get_viewport().push_input(_joy(JOY_BUTTON_START))
	assert_bool(ui.is_open()).is_false()


func test_escape_closes_and_returns_focus() -> void:
	anchor.grab_focus()
	_open()
	assert_object(_focused()).is_not_same(anchor)
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_false()
	assert_object(_focused()).is_same(anchor)


func test_right_click_on_backdrop_closes() -> void:
	_open()
	ui.backdrop().gui_input.emit(_click(MOUSE_BUTTON_RIGHT))
	assert_bool(ui.is_open()).is_false()


func test_left_click_and_wheel_do_not_close() -> void:
	_open()
	ui.backdrop().gui_input.emit(_click(MOUSE_BUTTON_LEFT))
	ui.backdrop().gui_input.emit(_click(MOUSE_BUTTON_WHEEL_DOWN))
	assert_bool(ui.is_open()).is_true()


func test_open_notebook_when_closed_does_nothing() -> void:
	_open()
	ui.close()
	ui.get_viewport().push_input(_action(&"open_notebook"))
	assert_bool(ui.is_open()).is_false()


func test_backdrop_stops_the_mouse() -> void:
	_open()
	assert_int(ui.backdrop().mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)


# --- Tamanho ---

func _assert_fits(size: Vector2) -> void:
	ui.apply_layout(size)
	var screen := Rect2(Vector2.ZERO, size)
	assert_bool(screen.encloses(ui.book_rect())).is_true()
	assert_bool(screen.encloses(ui.tabs_rect())).is_true()
	assert_bool(screen.encloses(ui.hint_rect())).is_true()
	assert_bool(ui.book_rect().size.x > 200.0 and ui.book_rect().size.y > 100.0).is_true()
	for button in ui.tab_buttons():
		assert_bool(button.size.x >= button.get_combined_minimum_size().x).is_true()
		assert_bool(button.size.y >= button.get_combined_minimum_size().y).is_true()
		assert_bool(button.size.y >= 18.0).is_true()
	## As abas ficam à direita da página e não a cobrem por inteiro.
	assert_float(ui.tabs_rect().position.x).is_greater(ui.book_rect().position.x + ui.book_rect().size.x * 0.5)
	## Nenhuma aba passa da borda de baixo da página.
	assert_float(ui.tabs_rect().end.y).is_less_equal(ui.book_rect().end.y + 0.01)
	assert_float(ui.tabs_rect().position.y).is_greater_equal(ui.book_rect().position.y - 0.01)
	## Dica abaixo da página.
	assert_float(ui.hint_rect().position.y).is_greater_equal(ui.book_rect().end.y - 0.5)
	## Nenhuma largura de página negativa.
	for label_name in ["Title", "Empty", "FooterLeft", "FooterRight"]:
		assert_float(_label(label_name).size.x).is_greater_equal(0.0)
		assert_float(_label(label_name).size.y).is_greater_equal(0.0)
	## A coluna reservada é a da aba mais larga de verdade: o conjunto fica centrado.
	var group := ui.book_rect().merge(ui.tabs_rect())
	assert_float(absf(group.get_center().x - size.x * 0.5)).is_less(2.0)


func test_layout_fits_1152x648() -> void:
	_open()
	_assert_fits(Vector2(1152, 648))


func test_layout_fits_640x360_with_every_tab_active() -> void:
	_open()
	for i in 8:
		ui.select_tab(i)
		_assert_fits(Vector2(640, 360))


func test_layout_fits_small_viewports_with_every_tab_active() -> void:
	_open()
	for size in [Vector2(480, 270), Vector2(400, 240), Vector2(1152, 648)]:
		for i in 8:
			ui.select_tab(i)
			_assert_fits(size)


func test_layout_is_centered() -> void:
	_open()
	ui.apply_layout(Vector2(1152, 648))
	var group := ui.book_rect().merge(ui.tabs_rect())
	assert_float(absf(group.get_center().x - 576.0)).is_less(2.0)


func test_open_measures_the_real_viewport_each_time() -> void:
	_open_in_subviewport(Vector2i(800, 450))
	var screen := Rect2(Vector2.ZERO, Vector2(800, 450))
	assert_bool(screen.encloses(ui.book_rect())).is_true()
	assert_bool(screen.encloses(ui.tabs_rect())).is_true()
	ui.apply_layout(Vector2(640, 360))
	var small := ui.book_rect()
	ui.close()
	ui.open()
	assert_bool(screen.encloses(ui.book_rect())).is_true()
	assert_bool(ui.book_rect() != small).is_true()


func test_relayouts_when_the_viewport_size_changes_while_open() -> void:
	var sub := _open_in_subviewport(Vector2i(800, 450))
	sub.size = Vector2i(480, 270)
	await get_tree().process_frame
	var screen := Rect2(Vector2.ZERO, Vector2(480, 270))
	assert_bool(screen.encloses(ui.book_rect())).is_true()
	assert_bool(screen.encloses(ui.tabs_rect())).is_true()
	assert_bool(screen.encloses(ui.hint_rect())).is_true()
	## Fechado, deixa de ouvir: nada é refeito até abrir de novo.
	ui.close()
	var closed_rect := ui.book_rect()
	sub.size = Vector2i(1000, 600)
	await get_tree().process_frame
	assert_bool(ui.book_rect() == closed_rect).is_true()
	assert_bool(sub.size_changed.is_connected(ui._on_viewport_size_changed)).is_false()
	ui.open()
	assert_bool(Rect2(Vector2.ZERO, Vector2(1000, 600)).encloses(ui.book_rect())).is_true()
	assert_bool(ui.book_rect().size.x > closed_rect.size.x).is_true()


func test_shadow_is_a_hard_offset_rect_behind_the_book() -> void:
	_open()
	ui.apply_layout(Vector2(1152, 648))
	var shadow := ui.find_child("Shadow", true, false) as ColorRect
	assert_object(shadow).is_not_null()
	assert_int(shadow.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	var book := ui.book_rect()
	assert_bool(shadow.position == book.position + Vector2(NotebookUiScript.SHADOW_OFFSET, NotebookUiScript.SHADOW_OFFSET)).is_true()
	assert_bool(shadow.size == book.size).is_true()
	assert_bool(shadow.get_index() < ui.find_child("Book", true, false).get_index()).is_true()
	## Sem desfoque na página: a sombra é o retângulo, não o StyleBox.
	var style := ui.find_child("Book", true, false).get_theme_stylebox("panel") as StyleBoxFlat
	assert_int(style.shadow_size).is_equal(0)


# --- GameState ---

func test_register_player_resets_notebook_memory_only_for_a_different_player() -> void:
	var previous := GameState.player
	var first := PlayerData.new()
	var second := PlayerData.new()
	GameState.register_player(first)
	GameState.notebook_tab = 5
	GameState.notebook_cursors = {2: 3}
	## O mesmo jogador (viagem entre mapas) guarda a memória.
	GameState.register_player(first)
	assert_int(GameState.notebook_tab).is_equal(5)
	assert_int(GameState.notebook_cursors[2]).is_equal(3)
	## Outro jogador (jogo novo ou slot carregado) começa do zero.
	GameState.register_player(second)
	assert_int(GameState.notebook_tab).is_equal(0)
	assert_bool(GameState.notebook_cursors.is_empty()).is_true()
	GameState.player = previous


# --- Cores ---

func test_uses_design_colors_and_never_serpent_red() -> void:
	_open()
	var colors: Array[Color] = []
	_colors_in(ui, colors)
	assert_bool(colors.has(Color("#efe4c8"))).is_true()
	assert_bool(colors.has(Color("#d9caa3"))).is_true()
	assert_bool(colors.has(Color("#2b2118"))).is_true()
	assert_bool(colors.has(Color("#5a4a3a"))).is_true()
	assert_bool(colors.has(Color("#f2c14e"))).is_true()
	assert_bool(colors.has(Color("#f2ecdd"))).is_true()
	assert_bool(colors.has(SERPENT_RED)).is_false()
