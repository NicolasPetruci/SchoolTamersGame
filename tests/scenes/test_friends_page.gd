extends GdUnitTestSuite
## Aba Amizades do Caderno (Story 6.3, T5): vazia, com pedido pendente e com o
## que já foi liberado; foco, direcional e cursor lembrado.

const NotebookScript := preload("res://scenes/notebook/notebook_ui.gd")
const TEO := &"teo_malaquias"

var _previous_player: PlayerData
var _previous_locale := ""
var _previous_tab := 0
var _previous_cursors: Dictionary
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_tab = GameState.notebook_tab
	_previous_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_cursors.clear()
	_player = PlayerData.new()
	GameState.player = _player


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.notebook_tab = _previous_tab
	GameState.notebook_cursors = _previous_cursors


func _open() -> NotebookScript:
	var ui: NotebookScript = auto_free(NotebookScript.new())
	add_child(ui)
	ui.open_on(NotebookScript.TAB_FRIENDS)
	return ui


func _action(ui: Node, action: StringName) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	ui.get_viewport().push_input(press)


func test_empty_page_in_the_voice_of_the_notebook() -> void:
	var ui := _open()
	var page = ui.friends_page()
	assert_bool(page.visible).is_true()
	assert_str(page.empty_text()).contains("Nenhum nome anotado ainda")
	assert_array(page.rows()).is_empty()
	assert_object(page.first_focus()).is_null()
	assert_object(ui.get_viewport().gui_get_focus_owner()).is_same(ui.tab_buttons()[4])


func test_pending_mission_and_unlocked_rewards() -> void:
	Friendship.meet(TEO, _player)
	var entry: NpcFriendshipState = _player.friendship.npcs[TEO]
	entry.points = 4
	var ui := _open()
	var page = ui.friends_page()
	assert_int(page.rows().size()).is_equal(1)
	assert_str(page.rows()[0].text).is_equal("Teo Malaquias\nNível 1")
	assert_str(page.detail_text()).contains("Teo Malaquias quer falar comigo.")
	assert_str(page.detail_text()).contains("Nada ainda.")
	assert_str(page.detail_text()).contains("Tem um pedido esperando")
	assert_int(page.level_marks()).is_equal(1)
	assert_float(page.progress()).is_equal(1.0)
	Friendship.start_mission(ContentDB.npc(TEO), _player)
	page.refresh(_player)
	assert_str(page.detail_text()).contains("Passar um período ajudando o Teo no balcão.")
	Friendship.level_up(ContentDB.npc(TEO), _player)
	assert_int(page.level_marks()).is_equal(2)
	assert_float(page.progress()).is_equal(0.0)
	assert_str(page.detail_text()).contains("Nível 2 de 7")
	assert_str(page.detail_text()).contains("Preço de amigo na loja do Teo")
	assert_str(page.detail_text()).contains("Nada pendente.")


func test_level_without_mission_says_it_continues_later() -> void:
	Friendship.meet(TEO, _player)
	_player.friendship.npcs[TEO].level = 3
	_player.friendship.npcs[TEO].points = 8
	var page = _open().friends_page()
	assert_str(page.detail_text()).contains("Essa amizade continua depois.")
	assert_str(page.detail_text()).contains("3 x Poção de Cura")


func test_focus_goes_in_and_back_and_the_cursor_is_remembered() -> void:
	Friendship.meet(TEO, _player)
	var ui := _open()
	var page = ui.friends_page()
	var viewport := ui.get_viewport()
	_action(ui, &"ui_right")
	assert_object(viewport.gui_get_focus_owner()).is_same(page.rows()[0])
	## Com um só, cima e baixo voltam nele.
	assert_object(page.rows()[0].get_node(page.rows()[0].focus_neighbor_bottom)).is_same(page.rows()[0])
	_action(ui, &"ui_right")
	assert_object(viewport.gui_get_focus_owner()).is_same(page.detail_scroll())
	_action(ui, &"ui_cancel")
	assert_object(viewport.gui_get_focus_owner()).is_same(page.rows()[0])
	_action(ui, &"ui_cancel")
	assert_object(viewport.gui_get_focus_owner()).is_same(ui.tab_buttons()[4])
	assert_bool(GameState.notebook_cursors.has("friends_cursor")).is_true()
