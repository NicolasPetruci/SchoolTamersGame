extends GdUnitTestSuite
## Loja do Teo (Story 4.9, T4): textos em pt-BR, compra e recusas na tela, foco,
## anel, ui_cancel, camada, a venda (Story 9.11) e o tamanho em janelas pequenas.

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


## O anel começa nas abas Comprar e Vender (Story 9.11): antes da primeira linha
## vêm elas, e o Sair dá a volta até a de Comprar.
func test_focus_ring_wraps_through_tabs_rows_and_exit() -> void:
	_ui.open_for(_data)
	var first := _ui.rows()[0]
	var exit := _ui.exit_button()
	var buy := _ui.buy_tab()
	var sell := _ui.sell_tab()
	assert_object(first.get_node(first.focus_neighbor_top)).is_same(sell)
	assert_object(sell.get_node(sell.focus_neighbor_top)).is_same(buy)
	assert_object(buy.get_node(buy.focus_neighbor_top)).is_same(exit)
	assert_object(exit.get_node(exit.focus_neighbor_bottom)).is_same(buy)
	assert_object(exit.get_node(exit.focus_next)).is_same(buy)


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


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		get_viewport().push_input(key)


## Abre em Vender com `amount` sanduíches.
func _open_selling(amount: int) -> void:
	if amount > 0:
		_data.inventory.add_item(ContentDB.item(&"sanduiche"), amount)
	_ui.open_for(_data)
	_ui.sell_tab().pressed.emit()


func test_sell_tab_lists_the_bag_with_prices() -> void:
	_data.inventory.add_item(ContentDB.item(&"mapa_vila_allegria"))
	_open_selling(3)
	assert_str(_ui.buy_tab().text).is_equal("Comprar")
	assert_str(_ui.sell_tab().text).is_equal("Vender")
	assert_array(_ui.section_titles()).is_equal(["Na bolsa"])
	assert_str(_row(&"sanduiche").text).is_equal("Sanduíche · 4 (na bolsa: 3)")
	assert_str(_row(&"mapa_vila_allegria").text).is_equal("Mapa da Vila Allegria · não se vende (na bolsa: 1)")
	assert_object(_row(&"sanduiche").icon).is_not_null()
	assert_object(_focus()).is_same(_ui.rows()[0])
	_ui.buy_tab().pressed.emit()
	assert_int(_ui.rows().size()).is_equal(12)
	assert_object(_focus()).is_same(_ui.rows()[0])


func test_refused_sales_say_why() -> void:
	_data.student = StudentData.new()
	_data.student.equipment[&"accessory_1"] = &"colar_de_buzios"
	_data.inventory.add_item(ContentDB.item(&"mapa_vila_allegria"))
	_data.inventory.add_item(ContentDB.item(&"pao_caseiro"))
	_open_selling(0)
	_row(&"mapa_vila_allegria").pressed.emit()
	assert_str(_ui.message_text()).is_equal("Este é importante demais. Item-chave fica comigo.")
	_row(&"pao_caseiro").pressed.emit()
	assert_str(_ui.message_text()).is_equal("Loja nenhuma compra isto. Melhor guardar ou usar.")
	assert_str(_row(&"colar_de_buzios").text).is_equal("Colar de búzios · em uso (x1)")
	_row(&"colar_de_buzios").pressed.emit()
	assert_str(_ui.message_text()).is_equal("Está equipado. Preciso tirar antes de vender.")
	assert_int(_ui.step).is_equal(ShopUiScript.Step.LIST)


func test_quantity_total_and_one_sale_only() -> void:
	_open_selling(3)
	_row(&"sanduiche").pressed.emit()
	assert_object(_focus()).is_same(_ui.back_button())
	assert_str(_ui.quantity_text()).is_equal("Quantidade: 1 de 3")
	assert_str(_ui.total_text()).is_equal("Total: 4 moedas")
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	assert_str(_ui.quantity_text()).is_equal("Quantidade: 3 de 3")
	_key(KEY_LEFT)
	assert_str(_ui.total_text()).is_equal("Total: 8 moedas")
	_ui.confirm_button().pressed.emit()
	_ui.confirm_button().pressed.emit()
	assert_str(_ui.coins_text()).is_equal("Moedas: 208")
	assert_str(_ui.message_text()).is_equal("Vendido: Sanduíche x2. Moedas recebidas: 8.")
	assert_str(_row(&"sanduiche").text).is_equal("Sanduíche · 4 (na bolsa: 1)")
	assert_object(_focus()).is_same(_row(&"sanduiche"))


func test_confirm_ring_and_cancel_keep_the_item() -> void:
	_open_selling(2)
	_row(&"sanduiche").pressed.emit()
	var minus := _ui.minus_button()
	var confirm := _ui.confirm_button()
	assert_object(minus.get_node(minus.focus_neighbor_top)).is_same(confirm)
	assert_object(confirm.get_node(confirm.focus_neighbor_bottom)).is_same(minus)
	_key(KEY_ESCAPE)
	assert_bool(_ui.is_open()).is_true()
	assert_int(_ui.step).is_equal(ShopUiScript.Step.LIST)
	assert_object(_focus()).is_same(_row(&"sanduiche"))
	assert_str(_ui.coins_text()).is_equal("Moedas: 200")
	_key(KEY_ESCAPE)
	assert_bool(_ui.is_open()).is_false()


func test_selling_the_last_unit_focuses_exit_and_says_the_bag_is_empty() -> void:
	_open_selling(1)
	_row(&"sanduiche").pressed.emit()
	assert_bool(_ui.plus_button().visible).is_false()
	_ui.confirm_button().pressed.emit()
	assert_int(_ui.rows().size()).is_equal(0)
	assert_object(_focus()).is_same(_ui.exit_button())
	assert_str(_ui.description_text()).is_equal("Minha bolsa está vazia. Ainda não tenho nada para vender.")
	_ui.close()
	_ui.open_for(_data)
	assert_int(_ui.mode).is_equal(ShopUiScript.Mode.BUY)


func test_selling_screens_fit_small_windows() -> void:
	var window := get_tree().root
	var previous := window.content_scale_size
	for id: StringName in ContentDB.item_ids():
		_data.inventory.add_item(ContentDB.item(id), 2)
	for size in [Vector2i(640, 360), Vector2i(680, 384), Vector2i(683, 384)]:
		window.content_scale_size = size
		_ui.open_for(_data)
		for step in 2:
			if step == 0:
				_ui.sell_tab().pressed.emit()
			else:
				_row(&"sanduiche").pressed.emit()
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
