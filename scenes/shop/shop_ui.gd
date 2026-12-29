extends "res://scenes/common/modal_screen.gd"
## Tela de loja (Story 4.9, T4): a do Teo e, com o estoque da região, a da barraca
## (Story 5.5). Saldo, Comprar ou Vender (Story 9.11), a lista e a descrição da
## linha em foco. A linha que seria recusada NÃO fica desabilitada: ao apertar, a
## tela diz o motivo (desabilitada, ela sairia do anel de foco e quem usa controle
## não descobriria o porquê). Vender pede a quantidade e a confirmação antes. A
## regra é do `Shop`; aqui só se mostra.

enum Mode { BUY, SELL }
enum Step { LIST, CONFIRM }

const Loc := preload("res://common/loc.gd")
const AccessState := preload("res://common/access_state.gd")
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

var mode := Mode.BUY
var step := Step.LIST

var _data: PlayerData
## Estoque da região; nulo é a loja do Teo.
var _stock: RegionShopScript
var _title: Label
var _panel: PanelContainer
var _column: VBoxContainer
var _buy_tab: Button
var _sell_tab: Button
var _coins: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _description: Label
var _message: Label
var _exit: Button
## Uma escolha a mais, dada por quem abre (o manual no balcão do Teo, Story 10.6).
var _extra: Button
var _extra_action := Callable()
var _rows: Array[Button] = []
var _row_ids: Array[StringName] = []
## Na venda, a linha de peça vestida (que não sai) em vez de item da bolsa.
var _row_equipped: Array[bool] = []
var _confirm_box: VBoxContainer
var _confirm_icon: TextureRect
var _confirm_name: Label
var _quantity_label: Label
var _total: Label
var _minus: Button
var _plus: Button
var _confirm: Button
var _back: Button
var _sale_id: StringName = &""
var _sale_row := 0
var _quantity := 1
var _max_quantity := 1


func _init() -> void:
	super()
	layer = LAYER


func _enter_tree() -> void:
	if not GameEvents.coins_changed.is_connected(_on_game_events_coins_changed):
		GameEvents.coins_changed.connect(_on_game_events_coins_changed)


func _exit_tree() -> void:
	if GameEvents.coins_changed.is_connected(_on_game_events_coins_changed):
		GameEvents.coins_changed.disconnect(_on_game_events_coins_changed)


## Mostra um botão a mais, acima do Sair; vale até ser apertado ou até a próxima
## chamada. Texto vazio tira o botão. Chamar antes do `open_for`.
func set_extra(text: String, action: Callable = Callable()) -> void:
	_ensure_built()
	_extra.text = text
	_extra.visible = text != ""
	_extra_action = action


func extra_button() -> Button:
	return _extra


## Some antes de agir, com o foco já num lugar que continua na tela: quem a ação
## abrir devolve o foco a ele.
func _on_extra_pressed() -> void:
	var action := _extra_action
	set_extra("")
	_rebuild()
	if is_inside_tree():
		_first_focus().grab_focus()
	if action.is_valid():
		action.call()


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


func buy_tab() -> Button:
	return _buy_tab


func sell_tab() -> Button:
	return _sell_tab


func confirm_button() -> Button:
	return _confirm


func back_button() -> Button:
	return _back


func minus_button() -> Button:
	return _minus


func plus_button() -> Button:
	return _plus


func quantity_text() -> String:
	return _quantity_label.text


func total_text() -> String:
	return _total.text


## Troca entre Comprar e Vender; o foco vai à primeira linha, ou fica na aba se a
## lista está vazia.
func show_mode(new_mode: Mode) -> void:
	if not is_open() or step != Step.LIST or new_mode == mode:
		return
	mode = new_mode
	_message.text = ""
	_rebuild()
	_scroll.scroll_vertical = 0
	var tab := _buy_tab if mode == Mode.BUY else _sell_tab
	if is_inside_tree():
		(tab if _rows.is_empty() else _rows[0]).grab_focus()


func change_quantity(delta: int) -> void:
	if not is_open() or step != Step.CONFIRM:
		return
	_quantity = clampi(_quantity + delta, 1, _max_quantity)
	_show_quantity()


## Fecha a venda em confirmação. Só vale uma vez: depois, a tela já voltou à lista.
func confirm_sale() -> void:
	if not is_open() or step != Step.CONFIRM:
		return
	var total := Shop.sell_price(_data, _sale_id) * _quantity
	var error := Shop.sell(_data, _sale_id, _quantity)
	var message := ""
	if error != "":
		message = tr(error)
	else:
		Sfx.play(&"compra")
		message = tr("SHOP.SOLD").format({"name": Loc.t(ContentDB.item(_sale_id).item_name), "n": _quantity, "total": total})
	_show_list(_sale_row, message)


func cancel_sale() -> void:
	if is_open() and step == Step.CONFIRM:
		_show_list(_sale_row, "")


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
	_column = column
	_panel.add_child(column)
	_title = _label("", UiTheme.LABEL_TITLE)
	column.add_child(_title)
	var balance := HBoxContainer.new()
	column.add_child(balance)
	balance.add_child(ItemIcon.rect(ItemIcon.coins()))
	_coins = _label("", UiTheme.LABEL_ACCENT)
	_coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	balance.add_child(_coins)
	## Na mesma linha do saldo: a lista não perde altura em 640×360.
	_buy_tab = make_button("")
	Loc.bind(_buy_tab, "SHOP.TAB_BUY")
	_buy_tab.pressed.connect(show_mode.bind(Mode.BUY))
	balance.add_child(_buy_tab)
	_sell_tab = make_button("")
	Loc.bind(_sell_tab, "SHOP.TAB_SELL")
	_sell_tab.pressed.connect(show_mode.bind(Mode.SELL))
	balance.add_child(_sell_tab)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_list.minimum_size_changed.connect(_fit_later)
	_build_confirm(column)
	_description = _label("", &"")
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	## Com o texto maior a descrição pode pedir três linhas: nada é cortado.
	_description.max_lines_visible = 2 if AccessState.text_size == AccessState.TextSize.NORMAL else -1
	column.add_child(_description)
	_message = _label("", UiTheme.LABEL_MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.max_lines_visible = 2
	column.add_child(_message)
	_extra = make_button("")
	_extra.visible = false
	_extra.pressed.connect(_on_extra_pressed)
	column.add_child(_extra)
	_exit = make_button("")
	Loc.bind(_exit, "SHOP.EXIT")
	_exit.pressed.connect(close)
	column.add_child(_exit)


func _build_confirm(column: VBoxContainer) -> void:
	_confirm_box = VBoxContainer.new()
	_confirm_box.visible = false
	column.add_child(_confirm_box)
	var header := HBoxContainer.new()
	_confirm_box.add_child(header)
	_confirm_icon = ItemIcon.rect(null)
	header.add_child(_confirm_icon)
	_confirm_name = _label("", &"")
	_confirm_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_confirm_name)
	var stepper := HBoxContainer.new()
	stepper.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_box.add_child(stepper)
	_minus = make_button("-")
	_minus.custom_minimum_size.x = ItemIcon.SIZE
	_minus.pressed.connect(change_quantity.bind(-1))
	stepper.add_child(_minus)
	_quantity_label = _label("", &"")
	stepper.add_child(_quantity_label)
	_plus = make_button("+")
	_plus.custom_minimum_size.x = ItemIcon.SIZE
	_plus.pressed.connect(change_quantity.bind(1))
	stepper.add_child(_plus)
	_total = _label("", UiTheme.LABEL_ACCENT)
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_box.add_child(_total)
	var nav := HBoxContainer.new()
	_confirm_box.add_child(nav)
	_back = make_button("")
	Loc.bind(_back, "SHOP.BACK")
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back.pressed.connect(cancel_sale)
	nav.add_child(_back)
	_confirm = make_button("")
	Loc.bind(_confirm, "SHOP.CONFIRM_SELL")
	_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm.pressed.connect(confirm_sale)
	_confirm.gui_input.connect(_on_confirm_gui_input)
	nav.add_child(_confirm)


func _on_opened() -> void:
	mode = Mode.BUY
	step = Step.LIST
	_title.text = tr(_title_key())
	_message.text = ""
	_rebuild()
	_scroll.scroll_vertical = 0


## O clique direito e o Esc na confirmação voltam à lista; na lista, fecham.
func _on_cancel() -> void:
	if step == Step.CONFIRM:
		cancel_sale()
	else:
		close()


## Na confirmação, esquerda e direita mudam a quantidade (teclado, direcional e
## analógico); os botões de baixo se alcançam por cima e por baixo.
func _handle_input(event: InputEvent) -> bool:
	if step != Step.CONFIRM:
		return false
	for action: StringName in [&"ui_left", &"ui_right"]:
		if not event.is_action(action):
			continue
		## O analógico manda um evento a cada tremida: só conta o empurrão.
		var pushed := event.is_action_pressed(action, true)
		if event is InputEventJoypadMotion:
			pushed = pushed and Input.is_action_just_pressed(action)
		if pushed:
			change_quantity(-1 if action == &"ui_left" else 1)
		return true
	return false


func _first_focus() -> Control:
	return _rows[0] if not _rows.is_empty() else _exit


## Lista, textos, anel e tamanho, do modo atual.
func _rebuild() -> void:
	_confirm_box.visible = false
	_exit.visible = true
	_extra.visible = _extra.text != ""
	_message.visible = true
	_buy_tab.theme_type_variation = UiTheme.BUTTON_TAB_ACTIVE if mode == Mode.BUY else UiTheme.BUTTON_TAB
	_sell_tab.theme_type_variation = UiTheme.BUTTON_TAB_ACTIVE if mode == Mode.SELL else UiTheme.BUTTON_TAB
	_description.text = ""
	_description.visible = true
	_build_rows()
	_scroll.visible = not _rows.is_empty()
	if mode == Mode.SELL and Shop.bag_ids(_data).is_empty():
		_description.text = tr("SHOP.SELL_EMPTY")
	_refresh()
	_fit()
	var ring: Array[Control] = [_buy_tab, _sell_tab]
	ring.append_array(_rows)
	if _extra.visible:
		ring.append(_extra)
	ring.append(_exit)
	link_focus(ring)


## Volta à lista com o resultado, no mesmo lugar; se ela esvaziou, no Sair.
func _show_list(focus_index: int, message: String) -> void:
	step = Step.LIST
	_rebuild()
	_message.text = message
	if is_inside_tree():
		if _rows.is_empty():
			_exit.grab_focus()
		else:
			_rows[clampi(focus_index, 0, _rows.size() - 1)].grab_focus()


func _ask_quantity(id: StringName, row: int) -> void:
	step = Step.CONFIRM
	_sale_id = id
	_sale_row = row
	_quantity = 1
	_max_quantity = Shop.sellable_count(_data, id)
	_scroll.visible = false
	_description.visible = false
	_message.visible = false
	_exit.visible = false
	_extra.visible = false
	_confirm_box.visible = true
	_confirm_icon.texture = ItemIcon.of_id(id)
	_confirm_name.text = tr("SHOP.SELL_ASK").format({"name": Loc.t(ContentDB.item(id).item_name), "price": Shop.sell_price(_data, id)})
	var ring: Array[Control] = []
	_minus.visible = _max_quantity > 1
	_plus.visible = _max_quantity > 1
	if _max_quantity > 1:
		ring.append_array([_minus, _plus])
	ring.append_array([_back, _confirm])
	link_focus(ring)
	_show_quantity()
	if is_inside_tree():
		## O foco inicial é o "Voltar": um Enter a mais não vende sem querer.
		_back.grab_focus()


func _show_quantity() -> void:
	_quantity_label.text = tr("SHOP.QUANTITY").format({"n": _quantity, "max": _max_quantity})
	_total.text = tr("SHOP.TOTAL").format({"total": Shop.sell_price(_data, _sale_id) * _quantity})


## O segundo clique de um clique duplo na linha cairia em cima do "Vender".
func _on_confirm_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).double_click:
		_confirm.accept_event()


## Com o preço de amigo (Story 6.3) o título avisa que os preços já o têm.
func _title_key() -> String:
	if _stock != null:
		return _stock.title_key
	return "SHOP.TITLE_FRIEND" if Friendship.has_service(FriendshipRules.SERVICE_SHOP_DISCOUNT, _data) else "SHOP.TITLE"


## A lista é refeita a cada abertura, troca de aba e venda; a compra só troca os
## textos, e o foco fica na mesma linha.
func _build_rows() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_rows.clear()
	_row_ids.clear()
	_row_equipped.clear()
	if mode == Mode.SELL:
		_build_sell_rows()
		return
	for section: Dictionary in Shop.sections(_stock):
		_list.add_child(_label(tr(section["title_key"]), UiTheme.LABEL_MUTED))
		for id: StringName in section["item_ids"]:
			## O ovo à venda é o que está na tabela de ovos.
			_add_row(id, ItemIcon.egg(id) if _is_egg(id) else ItemIcon.of_id(id), false)


func _build_sell_rows() -> void:
	var bag := Shop.bag_ids(_data)
	if not bag.is_empty():
		_list.add_child(_label(tr("SHOP.SECTION_BAG"), UiTheme.LABEL_MUTED))
		for id in bag:
			_add_row(id, ItemIcon.of_id(id), false)
	var worn := Shop.equipped_items(_data)
	if not worn.is_empty():
		_list.add_child(_label(tr("SHOP.SECTION_EQUIPPED"), UiTheme.LABEL_MUTED))
		for id: StringName in worn:
			_add_row(id, ItemIcon.of_id(id), true)


func _add_row(id: StringName, icon: Texture2D, equipped: bool) -> void:
	var row := make_button("")
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.theme_type_variation = UiTheme.BUTTON_ROW
	## Nome longo quebra a linha em vez de ser cortado.
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.pressed.connect(_on_row_pressed.bind(id, _rows.size()))
	row.focus_entered.connect(_on_row_focus_entered.bind(id, _rows.size()))
	ItemIcon.apply(row, icon)
	_list.add_child(row)
	_rows.append(row)
	_row_ids.append(id)
	_row_equipped.append(equipped)


func _refresh() -> void:
	_coins.text = tr("CALENDAR.COINS").format({"coins": Economy.coins(_data)})
	for i in _rows.size():
		var id := _row_ids[i]
		if mode == Mode.SELL:
			_rows[i].text = _sell_row_text(id, _row_equipped[i])
		elif _is_egg(id):
			_rows[i].text = tr("SHOP.EGG_ROW").format({
				"name": _egg_name(id), "price": Shop.egg_price_of(id, _stock), "n": Shop.owned_eggs(_data, id)})
		else:
			_rows[i].text = tr("SHOP.ROW").format({
				"name": Loc.t(ContentDB.item(id).item_name), "price": Shop.final_price(_data, id, _stock), "n": Shop.owned(_data, id)})


func _sell_row_text(id: StringName, equipped: bool) -> String:
	var name_text := Loc.t(ContentDB.item(id).item_name)
	if equipped:
		return tr("SHOP.SELL_ROW_EQUIPPED").format({"name": name_text, "n": Shop.equipped_items(_data).get(id, 0)})
	var price := Shop.sell_price(_data, id)
	var key := "SHOP.ROW" if price > 0 else "SHOP.SELL_ROW_NONE"
	return tr(key).format({"name": name_text, "price": price, "n": Shop.owned(_data, id)})


## Ids de espécie e de item não se repetem: o ovo é o que está na tabela de ovos.
func _is_egg(id: StringName) -> bool:
	return _stock != null and _stock.egg_prices.has(id)


func _egg_name(species_id: StringName) -> String:
	return ContentDB.species(species_id).species


## Adiado um quadro para o texto que quebra já ter largura.
func _fit_later() -> void:
	if is_inside_tree():
		_fit.call_deferred()


## Largura e altura pela janela de agora (cabe em 640×360): só a lista rola.
func _fit() -> void:
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(T.BASE_SIZE)
	var width := minf(PANEL_WIDTH, view.x - 2.0 * SCREEN_MARGIN) - 2.0 * PADDING
	_scroll.custom_minimum_size = Vector2(width, 0)
	## A confirmação esconde a lista: o painel não encolhe por isso.
	_column.custom_minimum_size.x = width
	var line := ceilf(_description.get_theme_font("font").get_height(T.FONT_BODY))
	for label: Label in [_description, _message]:
		label.custom_minimum_size = Vector2(width, 2.0 * line + 3.0)
	## Tudo menos a lista, medido com ela zerada.
	var rest := _panel.get_combined_minimum_size().y
	var available := view.y - 2.0 * SCREEN_MARGIN - rest
	var wanted := _list.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(wanted, MIN_LIST_HEIGHT, maxf(available, MIN_LIST_HEIGHT))


func _on_row_pressed(id: StringName, index: int) -> void:
	if mode == Mode.SELL:
		var refusal := Shop.ERR_SELL_EQUIPPED if _row_equipped[index] else Shop.sell_error(_data, id)
		if refusal != "":
			_message.text = tr(refusal)
		else:
			_ask_quantity(id, index)
		return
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
			_message.text = tr("SHOP.BOUGHT").format({"name": Loc.t(ContentDB.item(id).item_name)})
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
