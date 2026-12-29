extends GdUnitTestSuite
## O Caderno hospedando as páginas (Story 4.8, T4): aba 0 = Calendário, aba 1 = Bolsa, as
## outras seguem vazias; as páginas cabem nos retângulos reais de 640x360, 683x384 e
## 1152x648; a direita entra na página, a esquerda e o B voltam um nível e o B nas abas
## fecha; o Espaço fecha; a página aberta se refaz nos sinais do GameEvents (e só aberta);
## o repertório por cima não deixa o Caderno reagir às teclas; `open_on`.

const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")

var ui: NotebookUiScript
var anchor: Button
var _previous_locale := ""
var _previous_player: PlayerData
var _previous_at_school := false
var _saved_tab := 0
var _saved_cursors: Dictionary = {}
var _data: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_saved_tab = GameState.notebook_tab
	_saved_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_tab = 0
	GameState.notebook_cursors = {}
	GameState.set_at_school(true)
	_data = PlayerData.new()
	_data.student = StudentData.new()
	_data.student.student_name = "Lia"
	_data.student.vida = Stat.new(10)
	_data.student.vigor = Stat.new(6)
	_data.student.energia = Stat.new(4)
	_data.calendar.day = 10
	GameState.player = _data
	anchor = auto_free(Button.new())
	add_child(anchor)
	anchor.grab_focus()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.notebook_tab = _saved_tab
	GameState.notebook_cursors = _saved_cursors
	if is_instance_valid(ui) and ui.is_inside_tree():
		ui.queue_free()


func _open(size: Vector2i = Vector2i(1152, 648)) -> SubViewport:
	var sub: SubViewport = auto_free(SubViewport.new())
	sub.size = size
	add_child(sub)
	ui = NotebookUiScript.new()
	sub.add_child(ui)
	ui.open()
	return sub


func _action(action: StringName, pressed: bool = true) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func _focused() -> Control:
	return ui.get_viewport().gui_get_focus_owner()


func _potion() -> HealingItemData:
	var item := HealingItemData.new()
	item.item_name = "Poção de Cura"
	item.effect = EffectData.new()
	item.effect.uses_dice = false
	item.effect.magnitude = 12
	return item


func _creature(life: int, current: int) -> CreatureData:
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar", 3)
	c.creature_name = "Fagulha"
	c.vida = Stat.new(life, current)
	return c


# --- Hospedagem ---

func test_tab_zero_shows_the_calendar_and_tab_one_the_bag() -> void:
	_open()
	assert_bool(ui.calendar_page().visible).is_true()
	assert_bool(ui.bag_page().visible).is_false()
	assert_str(ui.title_text()).is_equal("Calendário")
	ui.select_tab(1)
	assert_bool(ui.calendar_page().visible).is_false()
	assert_bool(ui.bag_page().visible).is_true()
	assert_str(ui.title_text()).is_equal("Bolsa")
	ui.select_tab(3)
	assert_bool(ui.calendar_page().visible).is_false()
	assert_bool(ui.bag_page().visible).is_false()
	assert_str(ui.empty_text()).is_equal("Nenhuma anotação ainda.")
	assert_bool((ui.find_child("Empty", true, false) as Label).visible).is_true()


func test_empty_state_is_hidden_on_the_hosted_tabs() -> void:
	_open()
	assert_bool((ui.find_child("Empty", true, false) as Label).visible).is_false()
	ui.select_tab(1)
	assert_bool((ui.find_child("Empty", true, false) as Label).visible).is_false()


func test_calendar_page_shows_the_current_week() -> void:
	_open()
	assert_str(ui.calendar_page().header_text()).is_equal("Semana 2 · dia 10 do mês 1")


func test_open_on_opens_straight_on_the_tab_with_focus_on_it() -> void:
	ui = NotebookUiScript.new()
	add_child(ui)
	ui.open_on(1)
	assert_bool(ui.is_open()).is_true()
	assert_int(ui.current_tab()).is_equal(1)
	assert_object(_focused()).is_same(ui.tab_buttons()[1])
	assert_bool(ui.bag_page().visible).is_true()


func test_open_on_while_open_only_switches_the_tab_and_ignores_bad_index() -> void:
	ui = NotebookUiScript.new()
	add_child(ui)
	ui.open()
	ui.open_on(1)
	assert_int(ui.current_tab()).is_equal(1)
	ui.open_on(9)
	assert_int(ui.current_tab()).is_equal(1)


func _assert_pages_fit(size: Vector2i) -> void:
	_open(size)
	_data.inventory.add_creature(_creature(30, 25))
	_data.inventory.add_item(_potion(), 2)
	_data.calendar.warnings = 10
	_data.calendar.detention_until = 15
	ui.select_tab(0)
	var rects: Array[Rect2] = ui.page_rects()
	assert_bool(rects[0].size.x > 100.0 and rects[0].size.y > 60.0).is_true()
	assert_bool(rects[0].intersects(rects[1])).is_false()
	assert_bool(ui.book_rect().encloses(rects[0])).is_true()
	assert_bool(ui.book_rect().encloses(rects[1])).is_true()
	assert_bool(rects[0].encloses(ui.calendar_page().left_content_rect())).is_true()
	assert_bool(rects[1].encloses(ui.calendar_page().right_content_rect())).is_true()
	ui.select_tab(1)
	await await_idle_frame()
	assert_bool(rects[1].encloses(ui.bag_page().right_content_rect())).is_true()
	for button in ui.bag_page().pocket_buttons():
		assert_bool(rects[0].encloses(Rect2(button.global_position, button.size))).is_true()


func test_pages_fit_the_real_rects_at_640x360() -> void:
	await _assert_pages_fit(Vector2i(640, 360))


## 683x384 é a área lógica de uma tela 1366x768. Menor que 640x360 não existe mais
## (janela mínima e escala inteira, 9.1).
func test_pages_fit_the_real_rects_at_683x384() -> void:
	await _assert_pages_fit(Vector2i(683, 384))


func test_pages_fit_the_real_rects_at_1152x648() -> void:
	await _assert_pages_fit(Vector2i(1152, 648))


func test_pages_follow_the_window_when_it_changes_while_open() -> void:
	_open(Vector2i(1152, 648))
	var before: Array[Rect2] = ui.page_rects()
	ui.apply_layout(Vector2(640, 360))
	var after: Array[Rect2] = ui.page_rects()
	assert_float(after[0].size.x).is_less(before[0].size.x)
	assert_bool(after[0].encloses(ui.calendar_page().left_content_rect())).is_true()


# --- Foco ---

func test_right_from_the_bag_tab_enters_the_page() -> void:
	_open()
	ui.select_tab(1)
	assert_object(_focused()).is_same(ui.tab_buttons()[1])
	ui.get_viewport().push_input(_action(&"ui_right"))
	assert_object(_focused()).is_same(ui.bag_page().pocket_buttons()[0])
	assert_int(ui.current_tab()).is_equal(1)


func test_right_on_the_calendar_tab_keeps_the_old_ring_behavior() -> void:
	_open()
	ui.get_viewport().push_input(_action(&"ui_right"))
	assert_int(ui.current_tab()).is_equal(1)


func test_left_inside_the_page_goes_back_to_the_active_tab() -> void:
	_open()
	ui.select_tab(1)
	ui.get_viewport().push_input(_action(&"ui_right"))
	ui.get_viewport().push_input(_action(&"ui_left"))
	assert_object(_focused()).is_same(ui.tab_buttons()[1])
	assert_bool(ui.is_open()).is_true()


func test_cancel_inside_the_page_goes_back_to_the_tab_and_then_closes() -> void:
	_open()
	ui.select_tab(1)
	ui.get_viewport().push_input(_action(&"ui_right"))
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_true()
	assert_object(_focused()).is_same(ui.tab_buttons()[1])
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_false()


func test_cancel_in_the_creature_choice_goes_back_to_the_item_list() -> void:
	_data.inventory.add_item(_potion(), 1)
	_data.inventory.add_creature(_creature(30, 10))
	_open()
	ui.select_tab(1)
	ui.bag_page().select_pocket(1)
	ui.bag_page().content_buttons()[0].pressed.emit()
	assert_bool(ui.bag_page().choice_open()).is_true()
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_true()
	assert_bool(ui.bag_page().choice_open()).is_false()
	assert_bool(ui.bag_page().focus_inside()).is_true()
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_object(_focused()).is_same(ui.tab_buttons()[1])
	assert_bool(ui.is_open()).is_true()


func test_tab_cycling_keys_work_from_inside_the_page() -> void:
	_open()
	ui.select_tab(1)
	ui.get_viewport().push_input(_action(&"ui_right"))
	ui.get_viewport().push_input(_action(&"notebook_tab_next"))
	assert_int(ui.current_tab()).is_equal(2)
	assert_object(_focused()).is_same(ui.tab_buttons()[2])
	ui.get_viewport().push_input(_action(&"notebook_tab_prev"))
	assert_int(ui.current_tab()).is_equal(1)


func test_space_closes_the_notebook() -> void:
	_open()
	ui.select_tab(1)
	ui.get_viewport().push_input(_action(&"toggle_bag"))
	assert_bool(ui.is_open()).is_false()


func test_space_closes_from_inside_the_page_too() -> void:
	_open()
	ui.select_tab(1)
	ui.get_viewport().push_input(_action(&"ui_right"))
	ui.get_viewport().push_input(_action(&"toggle_bag"))
	assert_bool(ui.is_open()).is_false()


func test_mouse_hover_over_a_pocket_does_not_change_it() -> void:
	_open()
	ui.select_tab(1)
	ui.bag_page().pocket_buttons()[2].mouse_entered.emit()
	assert_int(ui.bag_page().current_pocket()).is_equal(0)


func test_repertoire_on_top_makes_the_notebook_ignore_cancel() -> void:
	_open()
	ui.select_tab(1)
	ui.bag_page().open_repertoire()
	assert_bool(ui.bag_page().overlay_open()).is_true()
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_true()
	ui.bag_page().repertoire_ui().close()
	assert_bool(ui.bag_page().overlay_open()).is_false()
	## Sem o repertório, o foco está na aba e o B fecha como sempre.
	ui.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(ui.is_open()).is_false()


func test_closing_the_notebook_closes_the_repertoire() -> void:
	_open()
	ui.select_tab(1)
	ui.bag_page().open_repertoire()
	ui.close()
	assert_bool(ui.bag_page().overlay_open()).is_false()


# --- Atualização ---

func test_the_open_bag_refreshes_on_inventory_changed() -> void:
	_open()
	ui.select_tab(1)
	ui.bag_page().select_pocket(1)
	assert_str(ui.bag_page().empty_text()).is_equal("Nada de comida ou poção aqui. Preciso passar na loja.")
	_data.inventory.add_item(_potion(), 1)
	GameEvents.inventory_changed.emit()
	assert_int(ui.bag_page().content_buttons().size()).is_equal(1)


func test_the_open_calendar_refreshes_on_period_and_lesson_signals() -> void:
	_open()
	_data.calendar.day = 15
	GameEvents.day_advanced.emit(15)
	assert_str(ui.calendar_page().header_text()).is_equal("Semana 3 · dia 15 do mês 1")
	_data.calendar.warnings = 3
	GameEvents.warnings_changed.emit(3)
	assert_str(ui.calendar_page().warnings_line()).is_equal("Advertências: 3/10")
	GameEvents.period_changed.emit(15, 1)
	GameEvents.lesson_attended.emit(&"alquimia")
	GameEvents.lesson_missed.emit(&"alquimia")


func test_every_open_shows_the_current_state() -> void:
	_open()
	ui.close()
	_data.calendar.day = 20
	ui.open()
	assert_str(ui.calendar_page().header_text()).is_equal("Semana 3 · dia 20 do mês 1")


func test_signals_are_connected_only_while_open() -> void:
	_open()
	var connected_open := GameEvents.inventory_changed.get_connections().size()
	ui.close()
	var connected_closed := GameEvents.inventory_changed.get_connections().size()
	assert_int(connected_open).is_equal(connected_closed + 1)
	_data.calendar.day = 30
	GameEvents.day_advanced.emit(30)
	assert_str(ui.calendar_page().header_text()).is_not_equal("Semana 5 · dia 2 do mês 2")


func test_without_a_player_the_pages_do_not_break() -> void:
	GameState.player = null
	_open()
	ui.select_tab(1)
	ui.select_tab(0)
	assert_bool(ui.is_open()).is_true()
