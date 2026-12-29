extends "res://scenes/common/modal_screen.gd"
## Tela de loja (Story 4.9, T4): a do Teo e, com o estoque da região, a da barraca
## (Story 5.5). Saldo, as seções do `Shop` com uma linha por item ou ovo e a
## descrição da linha em foco. A linha que seria recusada NÃO fica desabilitada: ao
## apertar, a tela diz o motivo (desabilitada, ela sairia do anel de foco e quem usa
## controle não descobriria o porquê). A regra é do `Shop`; aqui só se mostra.

const ItemIcon := preload("res://common/item_icon.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const RegionShopScript := preload("res://resources/region/region_shop_data.gd")

## Telas do mapa (tabela do project-context).
const LAYER := 12
const PANEL_WIDTH := 460.0
const SCREEN_MARGIN := float(T.SPACE_3)
const PADDING := T.SPACE_3
const MIN_LIST_HEIGHT := 60.0

var _data: PlayerData
## Estoque da região; nulo é a loja do Teo.
var _stock: RegionShopScript
var _title: Label
var _panel: PanelContainer
var _coins: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _description: Label
var _message: Label
var _exit: Button
var _rows: Array[Button] = []
var _row_ids: Array[StringName] = []


func _init() -> void:
	super()
	layer = LAYER


func _enter_tree() -> void:
	if not GameEvents.coins_changed.is_connected(_on_game_events_coins_changed):
		GameEvents.coins_changed.connect(_on_game_events_coins_changed)


func _exit_tree() -> void:
	if GameEvents.coins_changed.is_connected(_on_game_events_coins_changed):
		GameEvents.coins_changed.disconnect(_on_game_events_coins_changed)


## Abre a loja para o jogador `data`, com o estoque `stock` (nulo: a do Teo).
func open_for(data: PlayerData, stock: RegionShopScript = null) -> void:
	if is_open() or data == null:
		return
	_data = data
	_stock = stock
	open()


func rows() -> Array[Button]:
	return _rows


## Os ids vendidos, na ordem das linhas.
func row_ids() -> Array[StringName]:
	return _row_ids


func section_titles() -> Array[String]:
	var titles: Array[String] = []
	for child in _list.get_children():
		if child is Label and not child.is_queued_for_deletion():
			titles.append((child as Label).text)
	return titles


func title_text() -> String:
	return _title.text


func coins_text() -> String:
	return _coins.text


func description_text() -> String:
	return _description.text


func message_text() -> String:
	return _message.text


func exit_button() -> Button:
	return _exit


func panel() -> Control:
	return _panel


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	## Sem o IGNORE ele engoliria o clique direito que é do fundo.
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(_panel)

	var column := VBoxContainer.new()
	_panel.add_child(column)
	_title = _label("", UiTheme.LABEL_TITLE)
	column.add_child(_title)
	var balance := HBoxContainer.new()
	column.add_child(balance)
	balance.add_child(ItemIcon.rect(ItemIcon.coins()))
	_coins = _label("", UiTheme.LABEL_ACCENT)
	balance.add_child(_coins)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_description = _label("", &"")
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.max_lines_visible = 2
	column.add_child(_description)
	_message = _label("", UiTheme.LABEL_MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.max_lines_visible = 2
	column.add_child(_message)
	_exit = make_button(tr("SHOP.EXIT"))
	_exit.pressed.connect(close)
	column.add_child(_exit)


func _on_opened() -> void:
	_title.text = tr(_title_key())
	_message.text = ""
	_description.text = ""
	_build_rows()
	_refresh()
	_fit()
	var ring: Array[Control] = []
	ring.append_array(_rows)
	ring.append(_exit)
	link_focus(ring)
	_scroll.scroll_vertical = 0


func _first_focus() -> Control:
	return _rows[0] if not _rows.is_empty() else _exit


## Com o preço de amigo (Story 6.3) o título avisa que os preços já o têm.
func _title_key() -> String:
	if _stock != null:
		return _stock.title_key
	return "SHOP.TITLE_FRIEND" if Friendship.has_service(FriendshipRules.SERVICE_SHOP_DISCOUNT, _data) else "SHOP.TITLE"


## O estoque é refeito a cada abertura; a compra só troca os textos, e o foco fica
## na mesma linha.
func _build_rows() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_rows.clear()
	_row_ids.clear()
	for section: Dictionary in Shop.sections(_stock):
		_list.add_child(_label(tr(section["title_key"]), UiTheme.LABEL_MUTED))
		for id: StringName in section["item_ids"]:
			var row := make_button("")
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.theme_type_variation = UiTheme.BUTTON_ROW
			## Nome longo quebra a linha em vez de ser cortado.
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.pressed.connect(_on_row_pressed.bind(id))
			row.focus_entered.connect(_on_row_focus_entered.bind(id, _rows.size()))
			## O ovo à venda é o que está na tabela de ovos.
			ItemIcon.apply(row, ItemIcon.egg(id) if _is_egg(id) else ItemIcon.of_id(id))
			_list.add_child(row)
			_rows.append(row)
			_row_ids.append(id)


func _refresh() -> void:
	_coins.text = tr("CALENDAR.COINS").format({"coins": Economy.coins(_data)})
	for i in _rows.size():
		var id := _row_ids[i]
		if _is_egg(id):
			_rows[i].text = tr("SHOP.EGG_ROW").format({
				"name": _egg_name(id), "price": Shop.egg_price_of(id, _stock), "n": Shop.owned_eggs(_data, id)})
		else:
			_rows[i].text = tr("SHOP.ROW").format({
				"name": ContentDB.item(id).item_name, "price": Shop.final_price(_data, id, _stock), "n": Shop.owned(_data, id)})


## Ids de espécie e de item não se repetem: o ovo é o que está na tabela de ovos.
func _is_egg(id: StringName) -> bool:
	return _stock != null and _stock.egg_prices.has(id)


func _egg_name(species_id: StringName) -> String:
	return ContentDB.species(species_id).species


## Largura e altura pela janela de agora (cabe em 640×360): só a lista rola.
func _fit() -> void:
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(T.BASE_SIZE)
	var width := minf(PANEL_WIDTH, view.x - 2.0 * SCREEN_MARGIN) - 2.0 * PADDING
	_scroll.custom_minimum_size = Vector2(width, 0)
	var line := ceilf(_description.get_theme_font("font").get_height(T.FONT_BODY))
	for label: Label in [_description, _message]:
		label.custom_minimum_size = Vector2(width, 2.0 * line + 3.0)
	## Tudo menos a lista, medido com ela zerada.
	var rest := _panel.get_combined_minimum_size().y
	var available := view.y - 2.0 * SCREEN_MARGIN - rest
	var wanted := _list.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(wanted, MIN_LIST_HEIGHT, maxf(available, MIN_LIST_HEIGHT))


func _on_row_pressed(id: StringName) -> void:
	var egg := _is_egg(id)
	var error := Shop.buy_egg(_data, id, _stock) if egg else Shop.buy(_data, id, _stock)
	if error != "":
		var missing := Shop.missing_egg_coins(_data, id, _stock) if egg else Shop.missing_coins(_data, id, _stock)
		_message.text = tr(error).format({"n": missing})
	else:
		Sfx.play(&"compra")
		if egg:
			_message.text = tr("SHOP.BOUGHT_EGG").format({"name": _egg_name(id)})
		else:
			_message.text = tr("SHOP.BOUGHT").format({"name": ContentDB.item(id).item_name})
	_refresh()


func _on_row_focus_entered(id: StringName, index: int) -> void:
	if _is_egg(id):
		var days := ContentDB.species(id).hatch_days
		_description.text = tr("SHOP.EGG_INFO_ONE" if days == 1 else "SHOP.EGG_INFO").format({"n": days})
	else:
		_description.text = ContentDB.item(id).detail_text()
	## De volta à primeira linha, o título da seção dela também aparece.
	if index == 0:
		_scroll.set_deferred(&"scroll_vertical", 0)


func _on_game_events_coins_changed(_total: int) -> void:
	if is_open():
		_refresh()


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = variation
	return label
