extends Control
## Página Bolsa do Caderno (Story 4.8, T3, FR55), aba 1: a mochila de couro com 4 bolsos
## (Criaturas, Cura, Gerais, Chave). Os bolsos ficam no corpo de couro da página
## esquerda; na direita, o bolso aberto (grade de objetos, ou as criaturas) e, nos
## bolsos de item, o papel com os detalhes do item em foco e o que dá para fazer com
## ele (Story 9.6). Construída em código; o Caderno a hospeda (como a CalendarPage).
## O Q/E e o LB/RB aqui são das abas do Caderno, então os bolsos trocam por foco. API:
## - `setup(button_factory)`: o Caderno passa o `make_button` dele (anel de foco star-gold e
##   clique direito cancelando). Sem isso, um botão comum com o mesmo anel.
## - `refresh(data)`: relê o PlayerData e refaz as duas páginas, guardando o foco.
## - `layout(left_rect, right_rect)`: encaixa as páginas (coordenadas do pai); a fonte e as
##   alturas saem dos retângulos, com piso, para caber em 640x360.
## - `first_focus()`, `handle_left()`, `handle_back()`, `overlay_open()`: a navegação que o
##   Caderno costura (entrar com a direita, esquerda e B voltam um nível).
## Os bolsos trocam por clique ou foco do teclado, NUNCA pelo mouse passando (mesma lição
## das abas). O cursor fica em `GameState.notebook_cursors` (estado de execução, fora do
## save) com chaves de texto, para não colidir com o cursor por aba do Caderno (chaves
## inteiras): "bag_pocket" (o bolso aberto) e "bag_cursor_N" (a linha do bolso N).
## Usar item fora do combate é a regra do `ItemUse` (sem cena); aqui só se lê e se chama.
## Story 7.4: o Pergaminho de Conhecimento abre a tela de ensinar (ScrollTeachUi).
## Story 9.6: apertar a casa do item age como antes; o botão dos detalhes faz o mesmo.
## Story 5.1: no bolso Chave, um mapa (KeyItemData.reveals_area) abre os detalhes com
## "Usar o mapa" (regra do `AreaMap`).

const Loc := preload("res://common/loc.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const PageStyle := preload("res://scenes/notebook/page_style.gd")
const LeatherPanel := preload("res://scenes/common/leather_panel.gd")
const ItemViews := preload("res://scenes/common/item_views.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const PAPER_THEME := preload(UiTheme.PAPER_PATH)
const EquipmentScript := preload("res://resources/equipment/equipment_data.gd")
const ScrollScript := preload("res://resources/knowledge_scroll/knowledge_scroll_data.gd")
const ScrollTeachUi := preload("res://scenes/notebook/scroll_teach_ui.gd")

enum Pocket { CREATURES, HEALING, GENERAL, KEY }

const POCKET_COUNT := 4
const ACTIVE_MARK := PageStyle.ACTIVE_MARK
const CURSOR_POCKET_KEY := "bag_pocket"
const CURSOR_ROW_KEY := "bag_cursor_%d"
## Altura dos detalhes: esta parte da página, entre estes limites (o texto de uma
## peça de equipamento tem de caber sem rolar, que o controle não rola o papel).
const DETAIL_FRACTION := 0.6
const DETAIL_MIN_HEIGHT := 124.0
const DETAIL_MAX_HEIGHT := 190.0

var _button_factory := Callable()
var _data: PlayerData
var _left_rect := Rect2()
var _right_rect := Rect2()
var _pocket := int(Pocket.CREATURES)
var _choice_stack: ItemStackData
var _selected_creature: CreatureData
## O mapa aberto nos detalhes (bolso Chave).
var _map_stack: ItemStackData
var _use_map_button: Button
var _result := ""
var _info := ""
var _left: PanelContainer
var _pockets_box: VBoxContainer
var _right: Control
## Os detalhes do item em foco (só nos bolsos de item com algo dentro).
var _detail: PanelContainer
var _detail_scroll: ScrollContainer
var _detail_box: VBoxContainer
var _action_button: Button
var _detail_stack: ItemStackData
## Colunas da grade do bolso aberto (1 nas listas).
var _columns := 1
var _scroll: ScrollContainer
var _content: VBoxContainer
var _result_label: Label
var _pocket_buttons: Array[Button] = []
var _repertoire_button: Button
var _repertoire_ui: CanvasLayer
var _teach_ui: ScrollTeachUi
## Os botões focáveis do conteúdo (linhas e botões de pontos), na ordem.
var _right_buttons: Array[Button] = []
## Quantos dos botões acima são linhas da lista (o cursor guarda só estas).
var _row_count := 0
var _empty_label: Label
var _info_label: Label
var _sheet_box: VBoxContainer
var _points_box: VBoxContainer
var _choice_rows: Array[Button] = []
var _back_button: Button
var _point_buttons: Array[Button] = []
var _selecting := false
var _building := false
var _right_content := Rect2()


func _init() -> void:
	name = "BagPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left = LeatherPanel.new(true)
	_left.name = "Left"
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left)
	_pockets_box = VBoxContainer.new()
	_pockets_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_pockets_box)
	_right = Control.new()
	_right.name = "Right"
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_right)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_right.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.name = "Content"
	_scroll.add_child(_content)
	_result_label = Label.new()
	_result_label.name = "Result"
	_result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right.add_child(_result_label)
	_detail = PanelContainer.new()
	_detail.name = "Detail"
	_detail.theme = PAPER_THEME
	_detail.theme_type_variation = UiTheme.PANEL_PAPER
	_detail.mouse_filter = Control.MOUSE_FILTER_PASS
	_right.add_child(_detail)
	var detail_column := VBoxContainer.new()
	detail_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_detail.add_child(detail_column)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	detail_column.add_child(_detail_scroll)
	StickScroll.attach(_detail_scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.add_child(_detail_box)
	_action_button = Button.new()
	_action_button.name = "Action"
	_action_button.focus_mode = Control.FOCUS_ALL
	_action_button.mouse_entered.connect(_action_button.grab_focus)
	_action_button.pressed.connect(_on_action_pressed)
	_action_button.gui_input.connect(_on_action_gui_input)
	detail_column.add_child(_action_button)
	_pocket = clampi(int(GameState.notebook_cursors.get(CURSOR_POCKET_KEY, 0)), 0, POCKET_COUNT - 1)


# --- API pública ---

## O Caderno passa o `make_button` dele: (text: String, hover_focus: bool) -> Button.
func setup(button_factory: Callable) -> void:
	_button_factory = button_factory


## Relê o jogador e refaz as duas páginas. O foco que estava na página volta ao mesmo lugar.
func refresh(data: PlayerData) -> void:
	_data = data
	_rebuild_all()


## Encaixa as páginas e mede a fonte e as alturas.
func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_left_rect = left_rect
	_right_rect = right_rect
	_rebuild_all()


## O bolso aberto (0 a 3).
func current_pocket() -> int:
	return _pocket


## Abre o bolso `index` e guarda no cursor. Fora de 0 a 3, não faz nada.
func select_pocket(index: int) -> void:
	if index < 0 or index >= POCKET_COUNT:
		return
	GameState.notebook_cursors[CURSOR_POCKET_KEY] = index
	if index != _pocket:
		_pocket = index
		_choice_stack = null
		_map_stack = null
		_info = ""
		_result = ""
	_style_pockets()
	_rebuild_right()


func pocket_buttons() -> Array[Button]:
	return _pocket_buttons


## As linhas da lista do bolso (criaturas ou itens) e os botões de pontos, na ordem.
func content_buttons() -> Array[Button]:
	var rows: Array[Button] = []
	rows.assign(_right_buttons.slice(0, _row_count))
	return rows


## Os botões "+1 atributo" da criatura aberta.
func point_buttons() -> Array[Button]:
	return _point_buttons


## A linha do bolso `pocket` em que o cursor ficou (0 se nunca foi guardada).
func cursor_of_pocket(pocket: int) -> int:
	return int(GameState.notebook_cursors.get(CURSOR_ROW_KEY % pocket, 0))


## Escolhendo a criatura que recebe o item (o segundo nível).
func choice_open() -> bool:
	return _choice_stack != null


## Os detalhes de um mapa estão abertos (o segundo nível do bolso Chave).
func map_open() -> bool:
	return _map_stack != null


## O botão "Usar o mapa"; nulo com os detalhes fechados ou o mapa já usado.
func use_map_button() -> Button:
	return _use_map_button


## As linhas da criatura na escolha (inclui as desabilitadas), sem o "Voltar".
func choice_rows() -> Array[Button]:
	return _choice_rows


func back_button() -> Button:
	return _back_button


## "Bolso vazio." quando o bolso não tem nada; senão vazio.
func empty_text() -> String:
	return _empty_label.text if _empty_label != null and is_instance_valid(_empty_label) else ""


## O resultado do último uso, "Fagulha recuperou 12 de vida.".
func result_text() -> String:
	return _result


## A descrição do último item sem uso mostrado.
func info_text() -> String:
	return _info


## O texto da ficha da criatura aberta (vazio sem ficha), para os testes.
func sheet_text() -> String:
	if _sheet_box == null or not is_instance_valid(_sheet_box):
		return ""
	var parts: Array[String] = []
	_collect_text(_sheet_box, parts)
	return "\n".join(parts)


func repertoire_button() -> Button:
	return _repertoire_button


func repertoire_ui() -> CanvasLayer:
	return _repertoire_ui


func teach_ui() -> ScrollTeachUi:
	return _teach_ui


## O repertório ou a tela do Pergaminho está por cima: o Caderno ignora as teclas
## enquanto isso.
func overlay_open() -> bool:
	return _repertoire_open() or (_teach_ui != null and _teach_ui.is_open())


## Fecha o que está por cima sem aplicar (o Caderno fechou).
func close_overlay() -> void:
	if _repertoire_open():
		_repertoire_ui.cancel()
	if _teach_ui != null and _teach_ui.is_open():
		_teach_ui.close()


func _repertoire_open() -> bool:
	return _repertoire_ui != null and is_instance_valid(_repertoire_ui) and _repertoire_ui.is_open()


## O foco do teclado está em algum controle desta página.
func focus_inside() -> bool:
	if not is_inside_tree():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	return owner != null and is_ancestor_of(owner)


## Onde o foco entra vindo das abas: o botão do bolso aberto.
func first_focus() -> Control:
	if _pocket_buttons.is_empty():
		return null
	return _pocket_buttons[clampi(_pocket, 0, _pocket_buttons.size() - 1)]


## A esquerda: do conteúdo volta para o botão do bolso (true); já no bolso, false, e o
## Caderno leva o foco para a aba.
func handle_left() -> bool:
	if not focus_inside():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	if _pocket_buttons.has(owner) or owner == _repertoire_button:
		return false
	## Na grade, a esquerda anda uma casa antes de voltar ao bolso.
	var cell := _right_buttons.find(owner)
	if cell >= 0 and cell < _row_count and cell % _columns > 0:
		_right_buttons[cell - 1].grab_focus()
		return true
	if owner == _action_button and _row_count > 0:
		_right_buttons[clampi(cursor_of_pocket(_pocket), 0, _row_count - 1)].grab_focus()
		return true
	var target := first_focus()
	if target == null:
		return false
	target.grab_focus()
	return true


## B/Esc: na escolha da criatura volta para a lista de itens (true); fora dela, false, e
## o Caderno leva o foco para a aba.
func handle_back() -> bool:
	var stack := _choice_stack if _choice_stack != null else _map_stack
	if stack == null:
		return false
	_choice_stack = null
	_map_stack = null
	_rebuild_right()
	_focus_row_of(stack)
	return true


## O botão dos detalhes ("Usar", "Ensinar", "Abrir o mapa"); nulo sem ação.
func action_button() -> Button:
	return _action_button if _detail.visible and _action_button.visible else null


## O texto dos detalhes do item em foco (vazio sem detalhes).
func detail_text() -> String:
	if not _detail.visible:
		return ""
	var parts: Array[String] = []
	_collect_text(_detail_box, parts)
	return "\n".join(parts)


## O retângulo realmente ocupado pelo conteúdo da direita.
func right_content_rect() -> Rect2:
	return _right_content


# --- Montagem ---

func _row_height() -> float:
	var font := get_theme_default_font()
	return ceilf(font.get_height(T.FONT_BODY)) + 8.0


## Refaz esquerda e direita, guardando o foco para devolver no mesmo lugar.
func _rebuild_all() -> void:
	var zone := _capture_focus()
	_building = true
	_rebuild_left()
	_rebuild_right()
	_building = false
	_restore_focus(zone)


func _inventory() -> InventoryData:
	if _data != null and _data.inventory != null:
		return _data.inventory
	return InventoryData.new()


func _pocket_stacks(pocket: int) -> Array[ItemStackData]:
	var inventory := _inventory()
	match pocket:
		Pocket.HEALING:
			return inventory.healing_items
		Pocket.GENERAL:
			return inventory.general_items
		Pocket.KEY:
			return inventory.key_items
	return []


func _pocket_count(pocket: int) -> int:
	if pocket == Pocket.CREATURES:
		return _inventory().tamed_creatures.size()
	return _pocket_stacks(pocket).size()


func _rebuild_left() -> void:
	_left.position = _left_rect.position
	for child in _pockets_box.get_children():
		_pockets_box.remove_child(child)
		child.queue_free()
	var buckle_room := Control.new()
	buckle_room.custom_minimum_size.y = LeatherPanel.ROOM
	buckle_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pockets_box.add_child(buckle_room)
	_pocket_buttons.clear()
	_repertoire_button = null
	for i in POCKET_COUNT:
		var button := _make_button("", false)
		button.name = "Pocket%d" % i
		button.pressed.connect(select_pocket.bind(i))
		button.focus_entered.connect(_on_pocket_focus_entered.bind(i))
		_pockets_box.add_child(button)
		_pocket_buttons.append(button)
	_repertoire_button = _make_button("", true)
	Loc.bind(_repertoire_button, "REPERTOIRE.OPEN")
	_repertoire_button.name = "RepertoireButton"
	_repertoire_button.pressed.connect(open_repertoire)
	_pockets_box.add_child(_repertoire_button)
	_style_pockets()
	_left.size = _left_rect.size


## Texto, destaque e vizinhos dos botões da esquerda (o bolso aberto fica dourado).
func _style_pockets() -> void:
	if _repertoire_button == null:
		return
	for i in _pocket_buttons.size():
		var button := _pocket_buttons[i]
		var name := tr("BAG_PAGE.POCKET_%d" % i)
		var text := tr("BAG_PAGE.POCKET_ROW").format({"name": name, "n": _pocket_count(i)})
		button.text = (ACTIVE_MARK + text) if i == _pocket else text
		button.theme_type_variation = UiTheme.BUTTON_POCKET_ACTIVE if i == _pocket else UiTheme.BUTTON_POCKET
	var show_repertoire := _pocket == Pocket.CREATURES and _can_open_repertoire()
	_repertoire_button.visible = show_repertoire
	_skin(_repertoire_button, false)
	var ring: Array[Button] = []
	ring.append_array(_pocket_buttons)
	if show_repertoire:
		ring.append(_repertoire_button)
	PageStyle.link_vertical(ring)


## Só fora de combate, na escola e com o aluno sem as skills travadas (como na bolsa antiga).
func _can_open_repertoire() -> bool:
	var data := GameState.player if _data == null else _data
	if data == null or data.student == null or not GameState.at_school():
		return false
	return not data.student.active_skills_locked


## Abre o repertório por cima; o foco volta ao botão quando ele fecha.
func open_repertoire() -> void:
	if not _can_open_repertoire():
		return
	if _repertoire_ui == null or not is_instance_valid(_repertoire_ui):
		_repertoire_ui = RepertoireUI.new()
		add_child(_repertoire_ui)
	var data := GameState.player if _data == null else _data
	_repertoire_ui.open(data.student)


func _rebuild_right() -> void:
	_right.position = _right_rect.position
	_right.size = _right_rect.size
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_right_buttons.clear()
	_choice_rows.clear()
	_point_buttons.clear()
	_row_count = 0
	_back_button = null
	_use_map_button = null
	_empty_label = null
	_info_label = null
	_columns = 1
	_detail_stack = null
	_detail.visible = false
	_sheet_box = null
	_points_box = null
	var inventory := _inventory()
	var has_choice := _choice_stack != null and _pocket == Pocket.HEALING \
			and inventory.healing_items.has(_choice_stack)
	if not has_choice:
		_choice_stack = null
	if _map_stack != null and (_pocket != Pocket.KEY or not inventory.key_items.has(_map_stack)):
		_map_stack = null
	if has_choice:
		_build_choice(inventory)
	elif _map_stack != null:
		_build_map()
	elif _pocket == Pocket.CREATURES:
		_build_creatures(inventory)
	else:
		_build_items(_pocket_stacks(_pocket))
	_result_label.text = _result
	_result_label.visible = not _result.is_empty()
	var result_h := 0.0
	if _result_label.visible:
		_result_label.size = Vector2(_right_rect.size.x, 0.0)
		result_h = _result_label.get_combined_minimum_size().y
	var scroll_h := maxf(_right_rect.size.y - result_h - (4.0 if result_h > 0.0 else 0.0), 0.0)
	var detail_h := 0.0
	if _detail_stack != null:
		detail_h = minf(clampf(floorf(_right_rect.size.y * DETAIL_FRACTION), DETAIL_MIN_HEIGHT, DETAIL_MAX_HEIGHT), scroll_h)
		scroll_h = maxf(scroll_h - detail_h - 4.0, 0.0)
		_detail.position = Vector2(0.0, scroll_h + 4.0)
		_detail.visible = true
		_show_detail(_detail_stack)
		_detail.size = Vector2(_right_rect.size.x, detail_h)
		detail_h += 4.0
	_scroll.position = Vector2.ZERO
	_scroll.size = Vector2(_right_rect.size.x, scroll_h)
	_content.custom_minimum_size.x = maxf(_right_rect.size.x - 10.0, 0.0)
	_result_label.position = Vector2(0.0, scroll_h + detail_h + 4.0)
	_result_label.size = Vector2(_right_rect.size.x, result_h)
	_link_right_buttons()
	_right_content = Rect2(_right_rect.position, Vector2(_right_rect.size.x, scroll_h + detail_h + result_h + (4.0 if result_h > 0.0 else 0.0)))


func _build_creatures(inventory: InventoryData) -> void:
	var header := _label(tr("BAG_PAGE.TEAM").format({
		"n": inventory.tamed_creatures.size(), "max": InventoryData.MAX_TAMED_CREATURES}), UiTheme.LABEL_MUTED)
	_content.add_child(header)
	if inventory.tamed_creatures.is_empty():
		_empty_label = _label(tr("BAG_PAGE.NO_TEAM"))
		_content.add_child(_empty_label)
		return
	var pouch := _pouch()
	for creature in inventory.tamed_creatures:
		var points := ""
		if creature.pending_attribute_points > 0:
			points = tr("BAG_PAGE.POINTS").format({"n": creature.pending_attribute_points})
		var text := tr("BAG_PAGE.CREATURE_ROW").format({
			"name": Loc.t(creature.creature_name), "level": creature.level,
			"max": CreatureData.MAX_LEVEL, "points": points})
		text += "\n" + tr("BACKPACK.LIFE").format({"cur": creature.vida.current_value, "max": creature.vida.max_value})
		var row := _row_button(text)
		row.icon = ArtLibrary.creature_icon(creature, CreatureSheet.PORTRAIT_SCALE - 1)
		row.pressed.connect(_on_creature_pressed.bind(creature))
		pouch.add_child(row)
		_right_buttons.append(row)
	_row_count = _right_buttons.size()
	if _selected_creature != null and inventory.tamed_creatures.has(_selected_creature):
		_sheet_box = VBoxContainer.new()
		_content.add_child(_sheet_box)
		CreatureSheet.build_detail(_sheet_box, _selected_creature, null, true)
		_points_box = VBoxContainer.new()
		_content.add_child(_points_box)
		var factory := func(text: String) -> Button: return _row_button(text)
		_point_buttons = CreatureSheet.build_points(_points_box, _selected_creature, _on_point_chosen, true, factory)
		for button in _point_buttons:
			_right_buttons.append(button)


## O forro de couro onde o conteúdo do bolso aberto fica.
func _pouch() -> VBoxContainer:
	var panel := LeatherPanel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(box)
	return box


func _build_items(stacks: Array[ItemStackData]) -> void:
	var pouch := _pouch()
	if stacks.is_empty():
		var key: String = ["BACKPACK.EMPTY_HEALING", "BACKPACK.EMPTY_GENERAL", "BACKPACK.EMPTY_KEY"][_pocket - 1]
		_empty_label = _label(tr(key))
		_empty_label.add_theme_color_override("font_color", T.TEXT_LIGHT)
		pouch.add_child(_empty_label)
		return
	## 10 px são da barra de rolagem e 16 das margens do couro.
	_columns = ItemViews.columns_for(_right_rect.size.x - 10.0 - 2.0 * T.SPACE_3)
	var cells := ItemViews.grid(_columns)
	pouch.add_child(cells)
	for stack in stacks:
		var cell := _make_button("", true)
		ItemViews.make_cell(cell, stack.item, stack.quantity)
		cell.pressed.connect(_on_item_pressed.bind(stack))
		cell.focus_entered.connect(_show_detail.bind(stack))
		cells.add_child(cell)
		_right_buttons.append(cell)
	_row_count = _right_buttons.size()
	_detail_stack = stacks[clampi(cursor_of_pocket(_pocket), 0, stacks.size() - 1)]


## Os detalhes do item e o botão do que dá para fazer com ele agora.
func _show_detail(stack: ItemStackData) -> void:
	if not _detail.visible or stack == null or stack.item == null:
		return
	_detail_stack = stack
	for child in _detail_box.get_children():
		_detail_box.remove_child(child)
		child.queue_free()
	ItemViews.build_detail(_detail_box, stack.item, stack.quantity)
	## Story 5.6: a Bolsa só mostra a peça; vestir é na outra aba.
	if stack.item is EquipmentScript:
		_info_label = _label(tr("EQUIP.BAG_HINT"), UiTheme.LABEL_MUTED)
		_detail_box.add_child(_info_label)
	var key := _action_key(stack)
	_action_button.visible = key != ""
	if key != "":
		_action_button.text = tr(key)
	_link_cells()


## A grade, com o botão dos detalhes embaixo quando o item em foco tem ação.
func _link_cells() -> void:
	if _detail_stack == null or _right_buttons.is_empty():
		return
	var below: Control = _action_button if _action_key(_detail_stack) != "" else null
	ItemViews.link_grid(_right_buttons, _columns, null, below)


func _action_key(stack: ItemStackData) -> String:
	if ItemUse.can_use_outside_combat(stack.item):
		return "BACKPACK.USE"
	if stack.item is ScrollScript:
		return "BACKPACK.TEACH"
	return "BACKPACK.OPEN_MAP" if AreaMap.area_of(stack.item) != &"" else ""


func _on_action_pressed() -> void:
	if _detail_stack != null:
		_on_item_pressed(_detail_stack)


## Do botão dos detalhes, cima volta à casa do cursor.
func _on_action_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_up") and _row_count > 0:
		_action_button.accept_event()
		_right_buttons[clampi(cursor_of_pocket(_pocket), 0, _row_count - 1)].grab_focus()


## O segundo nível: a criatura que recebe o item. As recusadas ficam desabilitadas com o
## motivo no texto; o "Voltar" sempre existe, para o foco nunca ficar sem destino.
func _build_choice(inventory: InventoryData) -> void:
	var item := _choice_stack.item
	_content.add_child(_titled(item, tr("BAG_PAGE.CHOOSE").format({"item": Loc.t(item.item_name)})))
	if not item.description.is_empty():
		_content.add_child(_label(Loc.t(item.description), UiTheme.LABEL_MUTED))
	var target := ItemUse.target_of(item)
	var row_key: String = ["BAG_PAGE.LIFE_ROW", "BAG_PAGE.VIGOR_ROW", "BAG_PAGE.ENERGY_ROW"][target]
	var full_key: String = ["BAG_PAGE.FULL", "BAG_PAGE.FULL_VIGOR", "BAG_PAGE.FULL_ENERGY"][target]
	for creature in inventory.tamed_creatures:
		var text := tr(row_key).format({
			"name": Loc.t(creature.creature_name), "cur": ItemUse.current_total(creature, target),
			"max": ItemUse.max_total(creature, target)})
		var error := ItemUse.target_error(item, creature)
		if error == ItemUse.ERROR_FAINTED:
			text += " · " + tr("BAG_PAGE.FAINTED")
		elif error == ItemUse.ERROR_FULL:
			text += " · " + tr(full_key)
		elif error == ItemUse.ERROR_NO_ENERGY:
			text = "%s · %s" % [Loc.t(creature.creature_name), tr("BAG_PAGE.NO_ENERGY")]
		var row := _row_button(text)
		row.disabled = error != &""
		row.pressed.connect(_on_target_pressed.bind(creature))
		_content.add_child(row)
		_choice_rows.append(row)
		if not row.disabled:
			_right_buttons.append(row)
	_back_button = _row_button(tr("BAG_PAGE.BACK"))
	_back_button.pressed.connect(handle_back)
	_content.add_child(_back_button)
	_right_buttons.append(_back_button)
	_row_count = 0


## Os detalhes do mapa: descrição e "Usar o mapa"; já usado, só o aviso. O
## "Voltar" sempre existe, para o foco nunca ficar sem destino.
func _build_map() -> void:
	var item := _map_stack.item
	_content.add_child(_titled(item, Loc.t(item.item_name)))
	if not item.description.is_empty():
		_content.add_child(_label(Loc.t(item.description), UiTheme.LABEL_MUTED))
	var data := _data if _data != null else GameState.player
	if AreaMap.is_revealed(data, AreaMap.area_of(item)):
		_content.add_child(_label(tr("BAG_PAGE.MAP_USED")))
	else:
		_use_map_button = _row_button(tr("BAG_PAGE.USE_MAP"))
		_use_map_button.pressed.connect(_on_use_map_pressed)
		_content.add_child(_use_map_button)
		_right_buttons.append(_use_map_button)
	_back_button = _row_button(tr("BAG_PAGE.BACK"))
	_back_button.pressed.connect(handle_back)
	_content.add_child(_back_button)
	_right_buttons.append(_back_button)
	_row_count = 0


## O desenho do item ao lado do título do segundo nível.
func _titled(item: ItemData, text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ItemIcon.rect(ItemIcon.of(item)))
	var label := _label(text)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


# --- Ações ---

func _on_pocket_focus_entered(index: int) -> void:
	if _building or _selecting or index == _pocket:
		return
	_selecting = true
	select_pocket(index)
	_selecting = false


func _on_creature_pressed(creature: CreatureData) -> void:
	_selected_creature = creature
	var index := _inventory().tamed_creatures.find(creature)
	_rebuild_right_keeping_focus(index)


func _on_point_chosen(creature: CreatureData, attr: CombatAttributes.AttributeType) -> void:
	creature.apply_attribute_point(attr)
	_selected_creature = creature
	var zone := _capture_focus()
	_rebuild_right()
	_restore_focus(zone)


func _on_item_pressed(stack: ItemStackData) -> void:
	_result = ""
	if ItemUse.can_use_outside_combat(stack.item):
		_info = ""
		_choice_stack = stack
		_rebuild_right()
		_focus_first_choice()
		return
	if stack.item is ScrollScript:
		_info = ""
		_open_teach(stack)
		return
	if AreaMap.area_of(stack.item) != &"":
		_info = ""
		_map_stack = stack
		_rebuild_right()
		_focus_first_choice()
		return
	## Sem efeito fora do combate (buff, geral, chave): os detalhes já mostram.
	_info = stack.item.detail_text() if not stack.item.description.is_empty() else Loc.t(stack.item.item_name)
	if stack.item is EquipmentScript:
		_info += "\n" + tr("EQUIP.BAG_HINT")
	var index := _pocket_stacks(_pocket).find(stack)
	_rebuild_right_keeping_focus(index)


func _open_teach(stack: ItemStackData) -> void:
	if _teach_ui == null:
		_teach_ui = ScrollTeachUi.new()
		add_child(_teach_ui)
		_teach_ui.learned.connect(func(message: String) -> void: _result = message)
		_teach_ui.closed.connect(_on_teach_closed)
	_teach_ui.open_for(_data if _data != null else GameState.player, stack.item)


## Gasto o Pergaminho, a linha dele sumiu: a lista se refaz e o foco volta a ela
## (ou à mais próxima).
func _on_teach_closed() -> void:
	if not is_visible_in_tree():
		return
	var index := _right_buttons.find(get_viewport().gui_get_focus_owner())
	_style_pockets()
	_rebuild_right()
	if index < 0:
		index = cursor_of_pocket(_pocket)
	if _row_count > 0:
		_right_buttons[clampi(index, 0, _row_count - 1)].grab_focus()
	elif not _pocket_buttons.is_empty():
		_pocket_buttons[_pocket].grab_focus()


func _on_target_pressed(creature: CreatureData) -> void:
	var stack := _choice_stack
	var data := _data if _data != null else GameState.player
	if stack == null or data == null:
		return
	var result := ItemUse.use_on(data, stack, creature, Dice.world)
	if not result["used"]:
		return
	Sfx.play(&"cura")
	var healed_key: String = ["BAG_PAGE.HEALED", "BAG_PAGE.HEALED_VIGOR", "BAG_PAGE.HEALED_ENERGY"][ItemUse.target_of(stack.item)]
	_result = tr(healed_key).format({"name": Loc.t(creature.creature_name), "n": result["healed"]})
	_choice_stack = null
	_style_pockets()
	_rebuild_right()
	_focus_row_of(stack)


func _on_use_map_pressed() -> void:
	var stack := _map_stack
	var data := _data if _data != null else GameState.player
	if stack == null or not AreaMap.use(data, stack.item):
		return
	_result = tr("BAG_PAGE.MAP_REVEALED")
	_map_stack = null
	_rebuild_right()
	_focus_row_of(stack)


func _rebuild_right_keeping_focus(row_index: int) -> void:
	_rebuild_right()
	if is_inside_tree() and row_index >= 0 and row_index < _right_buttons.size() and focus_inside():
		_right_buttons[row_index].grab_focus()


# --- Foco ---

## Onde o foco está: {zone: "none"|"left"|"right", index}.
func _capture_focus() -> Dictionary:
	if not is_inside_tree():
		return {"zone": "none", "index": 0}
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not is_ancestor_of(owner):
		return {"zone": "none", "index": 0}
	var left_index := _pocket_buttons.find(owner)
	if left_index >= 0:
		return {"zone": "left", "index": left_index}
	if owner == _repertoire_button:
		return {"zone": "left", "index": POCKET_COUNT}
	if owner == _action_button:
		return {"zone": "right", "index": maxi(_pocket_stacks(_pocket).find(_detail_stack), 0)}
	var right_index := _right_buttons.find(owner)
	if right_index >= 0:
		return {"zone": "right", "index": right_index}
	return {"zone": "none", "index": 0}


func _restore_focus(zone: Dictionary) -> void:
	if not is_inside_tree() or zone["zone"] == "none":
		return
	if zone["zone"] == "left":
		var index: int = zone["index"]
		if index >= POCKET_COUNT and _repertoire_button != null and _repertoire_button.visible:
			_repertoire_button.grab_focus()
		elif not _pocket_buttons.is_empty():
			_pocket_buttons[mini(index, POCKET_COUNT - 1)].grab_focus()
	elif not _right_buttons.is_empty():
		_right_buttons[clampi(int(zone["index"]), 0, _right_buttons.size() - 1)].grab_focus()
	elif not _pocket_buttons.is_empty():
		_pocket_buttons[_pocket].grab_focus()


func _focus_first_choice() -> void:
	if is_inside_tree() and not _right_buttons.is_empty():
		_right_buttons[0].grab_focus()


## Foca a linha do item `stack` na lista (a mais próxima se ele sumiu).
func _focus_row_of(stack: ItemStackData) -> void:
	if not is_inside_tree():
		return
	var index := _pocket_stacks(_pocket).find(stack)
	if index < 0:
		index = cursor_of_pocket(_pocket)
	if _row_count > 0:
		_right_buttons[clampi(index, 0, _row_count - 1)].grab_focus()
	elif not _pocket_buttons.is_empty():
		_pocket_buttons[_pocket].grab_focus()


func _link_right_buttons() -> void:
	PageStyle.link_vertical(_right_buttons)
	if _detail_stack != null:
		_link_cells()
		## A ação muda com o item em foco; o botão volta sempre pela grade.
		var self_path := _action_button.get_path_to(_action_button)
		for side: String in ["focus_neighbor_left", "focus_neighbor_right", "focus_neighbor_bottom",
				"focus_neighbor_top", "focus_next", "focus_previous"]:
			_action_button.set(side, self_path)
	## A direita dos bolsos entra na linha do cursor (ou no primeiro botão do conteúdo).
	var target: Button = null
	if not _right_buttons.is_empty():
		target = _right_buttons[clampi(cursor_of_pocket(_pocket), 0, _right_buttons.size() - 1)]
	var left_buttons: Array[Button] = []
	left_buttons.append_array(_pocket_buttons)
	if _repertoire_button != null:
		left_buttons.append(_repertoire_button)
	for button in left_buttons:
		button.focus_neighbor_right = button.get_path_to(target if target != null else button)
	for i in _row_count:
		_right_buttons[i].focus_entered.connect(_remember_row.bind(i))


func _remember_row(index: int) -> void:
	if _building or _choice_stack != null or _map_stack != null:
		return
	GameState.notebook_cursors[CURSOR_ROW_KEY % _pocket] = index


# --- Controles ---

func _make_button(text: String, hover_focus: bool) -> Button:
	var button := PageStyle.make_button(_button_factory, text, hover_focus)
	## Nome comprido quebra a linha em vez de ser cortado.
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = _row_height()
	_skin(button, false)
	return button


func _row_button(text: String) -> Button:
	var button := _make_button(text, true)
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


func _skin(button: Button, active: bool) -> void:
	PageStyle.skin(button, active)


func _label(text: String, variation: StringName = &"") -> Label:
	return PageStyle.label(text, variation)


func _collect_text(node: Node, parts: Array[String]) -> void:
	if node is Label:
		parts.append((node as Label).text)
	for child in node.get_children():
		_collect_text(child, parts)
