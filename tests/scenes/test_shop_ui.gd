extends GdUnitTestSuite
## Loja do Teo (Story 4.9, T4): textos em pt-BR, compra e recusas na tela, foco,
## anel, ui_cancel, camada e o tamanho em 640×360 e 1152×648.

const ShopUiScript := preload("res://scenes/shop/shop_ui.gd")

var _previous_locale := ""
var _data: PlayerData
var _ui: ShopUiScript


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_data = PlayerData.new()
	_ui = auto_free(ShopUiScript.new())
	add_child(_ui)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _row(id: StringName) -> Button:
	return _ui.rows()[_ui.row_ids().find(id)]


func test_opens_with_balance_sections_rows_and_first_focus() -> void:
	_ui.open_for(_data)
	assert_int(_ui.layer).is_equal(12)
	assert_bool(_ui.is_in_group(&"blocks_player_movement")).is_true()
	assert_str(_ui.coins_text()).is_equal("Moedas: 200")
	assert_array(_ui.section_titles()).is_equal(["Comida", "Líquidos", "Poções", "Mapas", "Itens básicos"])
	assert_int(_ui.rows().size()).is_equal(12)
	assert_str(_row(&"sanduiche").text).is_equal("Sanduíche · 8 (na bolsa: 0)")
	assert_object(_focus()).is_same(_ui.rows()[0])
	assert_str(_ui.description_text()).is_equal("Recupera 1d10 de vida do monstro.")


func test_focus_ring_wraps_between_first_row_and_exit() -> void:
	_ui.open_for(_data)
	var first := _ui.rows()[0]
	var exit := _ui.exit_button()
	assert_object(first.get_node(first.focus_neighbor_top)).is_same(exit)
	assert_object(exit.get_node(exit.focus_neighbor_bottom)).is_same(first)
	assert_object(exit.get_node(exit.focus_next)).is_same(first)


func test_buying_updates_balance_and_keeps_focus_on_the_row() -> void:
	_ui.open_for(_data)
	var row := _row(&"cha_gelado")
	row.grab_focus()
	row.pressed.emit()
	assert_str(_ui.coins_text()).is_equal("Moedas: 182")
	assert_str(row.text).is_equal("Chá Gelado · 18 (na bolsa: 1)")
	assert_str(_ui.message_text()).is_equal("Comprado: Chá Gelado.")
	assert_object(_focus()).is_same(row)


func test_refused_rows_stay_enabled_and_say_why() -> void:
	Economy.ensure_state(_data).coins = 5
	_ui.open_for(_data)
	var row := _row(&"sanduiche")
	assert_bool(row.disabled).is_false()
	row.pressed.emit()
	assert_str(_ui.message_text()).is_equal("Moedas que faltam: 3. A mesada chega quando o mês vira.")
	assert_str(_ui.coins_text()).is_equal("Moedas: 5")
	_data.economy.coins = 100
	_data.inventory.add_item(ContentDB.item(&"mapa_vila_allegria"))
	_row(&"mapa_vila_allegria").pressed.emit()
	assert_str(_ui.message_text()).is_equal("Já tenho este item. Um basta.")
	_data.inventory.add_item(ContentDB.item(&"sanduiche"), 10)
	row.pressed.emit()
	assert_str(_ui.message_text()).is_equal("Não cabe mais deste item na bolsa. Use um antes.")


func test_escape_closes_and_returns_focus_and_reopening_clears_the_message() -> void:
	var outside: Button = auto_free(Button.new())
	add_child(outside)
	outside.grab_focus()
	_ui.open_for(_data)
	_ui.rows()[0].pressed.emit()
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)
	assert_bool(_ui.is_open()).is_false()
	assert_object(_focus()).is_same(outside)
	_ui.open_for(_data)
	assert_str(_ui.message_text()).is_empty()
	assert_int(_ui.rows().size()).is_equal(12)
	_ui.exit_button().pressed.emit()
	assert_bool(_ui.is_open()).is_false()


func test_fits_small_and_default_windows() -> void:
	var window := get_tree().root
	var previous := window.content_scale_size
	for size in [Vector2i(640, 360), Vector2i(1152, 648)]:
		window.content_scale_size = size
		_ui.open_for(_data)
		await get_tree().process_frame
		await get_tree().process_frame
		var view := _ui.get_viewport().get_visible_rect().size
		var rect := _ui.panel().get_global_rect()
		assert_float(rect.position.x).is_greater_equal(0.0)
		assert_float(rect.position.y).is_greater_equal(0.0)
		assert_float(rect.end.x).is_less_equal(view.x)
		assert_float(rect.end.y).is_less_equal(view.y)
		_ui.close()
	window.content_scale_size = previous
