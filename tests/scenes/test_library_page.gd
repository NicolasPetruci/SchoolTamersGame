extends GdUnitTestSuite
## Aba Biblioteca do Caderno (Story 4.10, T4): lista, texto, foco, rolagem e vazio.

const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")

var _previous_locale := ""
var _previous_player: PlayerData
var _saved_tab := 0
var _saved_cursors := {}
var _data: PlayerData
var _ui: NotebookUiScript


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_saved_tab = GameState.notebook_tab
	_saved_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_tab = NotebookUiScript.TAB_LIBRARY
	GameState.notebook_cursors = {}
	_data = PlayerData.new()
	GameState.player = _data


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.notebook_tab = _saved_tab
	GameState.notebook_cursors = _saved_cursors


func _letters() -> void:
	ParentsMail.deliver_farewell(_data)
	_data.mail.letters[0].read = true
	ParentsMail.on_month_ended(_data, 1)
	ParentsMail.on_month_ended(_data, 2)


func _open(size: Vector2i = Vector2i(1152, 648)) -> Control:
	var sub: SubViewport = auto_free(SubViewport.new())
	sub.size = size
	add_child(sub)
	_ui = NotebookUiScript.new()
	sub.add_child(_ui)
	_ui.open()
	return _ui.library_page()


func _push(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		_ui.get_viewport().push_input(event)


func _focused() -> Control:
	return _ui.get_viewport().gui_get_focus_owner()


func test_empty_library() -> void:
	var page := _open()
	assert_bool(page.visible).is_true()
	assert_str(page.empty_text()).is_equal("Nenhuma anotação ainda.")
	assert_array(page.rows()).is_empty()
	## O estado vazio é o da página; o do Caderno fica escondido.
	assert_bool((_ui.find_child("Empty", true, false) as Label).visible).is_false()
	assert_object(page.first_focus()).is_null()


func test_lists_newest_first_and_marks_unread() -> void:
	_letters()
	var page := _open()
	var titles: Array = page.rows().map(func(b: Button) -> String: return b.text)
	assert_array(titles).is_equal(["Carta do mês 2 (não lida)", "Carta do mês 1 (não lida)", "Bilhete dos pais"])
	assert_str(page.shown_title()).is_equal("Carta do mês 2")
	assert_str(page.empty_text()).is_equal("")


func test_right_page_follows_the_focus_and_shows_gift_and_request() -> void:
	_letters()
	ParentsMail.answer(_data.mail.letters[2], &"pao_caseiro")
	var page := _open()
	_push(&"ui_right")
	assert_object(_focused()).is_same(page.rows()[0])
	assert_str(page.shown_text()).contains("Vieram 50 moedas.")
	assert_str(page.shown_text()).contains("Você pediu: Pão Caseiro.")
	_push(&"ui_down")
	_push(&"ui_down")
	assert_str(page.shown_title()).is_equal("Bilhete dos pais")
	assert_str(page.shown_text()).contains("Veio junto: 3 × Pão Caseiro.")
	## Ler aqui não marca como lida: a pergunta continua na fila do hub.
	assert_bool(_data.mail.letters[1].read).is_false()


func test_text_is_reachable_scrolls_and_back_returns_to_the_list() -> void:
	_letters()
	var page := _open(Vector2i(640, 360))
	_push(&"ui_right")
	_push(&"ui_right")
	assert_object(_focused()).is_same(page.text_scroll())
	await await_millis(50)
	_push(&"ui_down")
	assert_int(page.text_scroll().scroll_vertical).is_greater(0)
	_push(&"ui_up")
	assert_int(page.text_scroll().scroll_vertical).is_equal(0)
	_push(&"ui_left")
	assert_object(_focused()).is_same(page.rows()[0])
	_push(&"ui_right")
	_push(&"ui_cancel")
	assert_object(_focused()).is_same(page.rows()[0])
	_push(&"ui_cancel")
	assert_object(_focused()).is_same(_ui.tab_buttons()[6])
	assert_bool(_ui.is_open()).is_true()


func test_cursor_is_remembered_and_new_letters_appear() -> void:
	_letters()
	var page := _open()
	_push(&"ui_right")
	_push(&"ui_down")
	_ui.close()
	_ui.open()
	assert_str(page.shown_title()).is_equal("Carta do mês 1")
	ParentsMail.on_month_ended(_data, 3)
	assert_int(page.rows().size()).is_equal(4)


func test_pages_fit_inside_the_book() -> void:
	_letters()
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1152, 648)]:
		var page := _open(size)
		await await_millis(50)
		for holder: Control in [page.text_scroll(), page.find_child("List", true, false)]:
			assert_bool(_ui.book_rect().encloses(holder.get_global_rect())).is_true()
