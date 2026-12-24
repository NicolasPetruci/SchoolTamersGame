extends Control
## Página Bolsa do Caderno (Story 4.8, T3, FR55), aba 1: a mochila de couro com 4 bolsos
## (Criaturas, Cura, Gerais, Chave). O bolso escolhido fica na página esquerda e o
## conteúdo dele na direita. Construída em código; o Caderno a hospeda (como a
## CalendarPage). API:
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
## Story 5.1: no bolso Chave, um mapa (KeyItemData.reveals_area) abre os detalhes com
## "Usar o mapa" (regra do `AreaMap`).

const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")

enum Pocket { CREATURES, HEALING, GENERAL, KEY }

const POCKET_COUNT := 4
const COLOR_PAPER := Color("#efe4c8")
const COLOR_PAPER_SHADE := Color("#d9caa3")
const COLOR_INK := Color("#2b2118")
const COLOR_INK_SOFT := Color("#5a4a3a")
const COLOR_GOLD := Color("#f2c14e")
const COLOR_HOVER := Color("#e6dab8")
## Marca do bolso aberto: o texto também diz qual é, não só a cor.
const ACTIVE_MARK := "▸ "
const MAX_FONT_SIZE := 14
const MIN_FONT_SIZE := 9
const CURSOR_POCKET_KEY := "bag_pocket"
const CURSOR_ROW_KEY := "bag_cursor_%d"

var _button_factory := Callable()
var _data: PlayerData
var _left_rect := Rect2()
var _right_rect := Rect2()
var _font_size := MAX_FONT_SIZE
var _pocket := int(Pocket.CREATURES)
var _choice_stack: ItemStackData
var _selected_creature: CreatureData
## O mapa aberto nos detalhes (bolso Chave).
var _map_stack: ItemStackData
var _use_map_button: Button
var _result := ""
var _info := ""
var _left: VBoxContainer
var _right: Control
var _scroll: ScrollContainer
var _content: VBoxContainer
var _result_label: Label
var _pocket_buttons: Array[Button] = []
var _repertoire_button: Button
var _repertoire_ui: CanvasLayer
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
	_left = VBoxContainer.new()
	_left.name = "Left"
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_theme_constant_override("separation", 4)
	add_child(_left)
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
	_content.add_theme_constant_override("separation", 3)
	_scroll.add_child(_content)
	_result_label = Label.new()
	_result_label.name = "Result"
	_result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.add_theme_color_override("font_color", COLOR_INK)
	_right.add_child(_result_label)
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
	_font_size = _font_for(right_rect)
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


## O repertório está aberto por cima: o Caderno ignora as teclas enquanto isso.
func overlay_open() -> bool:
	return _repertoire_ui != null and is_instance_valid(_repertoire_ui) and _repertoire_ui.is_open()


## Fecha o repertório por cima sem aplicar (o Caderno fechou).
func close_overlay() -> void:
	if overlay_open():
		_repertoire_ui.cancel()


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


## O retângulo realmente ocupado pelo conteúdo da direita.
func right_content_rect() -> Rect2:
	return _right_content


# --- Montagem ---

func _font_for(rect: Rect2) -> int:
	var size := MAX_FONT_SIZE
	if rect.size.y < 330.0:
		size = 12
	if rect.size.y < 230.0:
		size = 11
	if rect.size.y < 170.0:
		size = 10
	if rect.size.x < 200.0:
		size -= 1
	return maxi(size, MIN_FONT_SIZE)


func _row_height() -> float:
	var font := get_theme_default_font()
	return ceilf(font.get_height(_font_size)) + 8.0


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
	_left.size = _left_rect.size
	for child in _left.get_children():
		_left.remove_child(child)
		child.queue_free()
	_pocket_buttons.clear()
	_repertoire_button = null
	for i in POCKET_COUNT:
		var button := _make_button("", false)
		button.name = "Pocket%d" % i
		button.pressed.connect(select_pocket.bind(i))
		button.focus_entered.connect(_on_pocket_focus_entered.bind(i))
		_left.add_child(button)
		_pocket_buttons.append(button)
	_repertoire_button = _make_button(tr("REPERTOIRE.OPEN"), true)
	_repertoire_button.name = "RepertoireButton"
	_repertoire_button.pressed.connect(open_repertoire)
	_left.add_child(_repertoire_button)
	_style_pockets()


## Texto, destaque e vizinhos dos botões da esquerda (o bolso aberto fica dourado).
func _style_pockets() -> void:
	if _repertoire_button == null:
		return
	for i in _pocket_buttons.size():
		var button := _pocket_buttons[i]
		var name := tr("BAG_PAGE.POCKET_%d" % i)
		var text := tr("BAG_PAGE.POCKET_ROW").format({"name": name, "n": _pocket_count(i)})
		button.text = (ACTIVE_MARK + text) if i == _pocket else text
		_skin(button, i == _pocket)
	var show_repertoire := _pocket == Pocket.CREATURES and _can_open_repertoire()
	_repertoire_button.visible = show_repertoire
	_skin(_repertoire_button, false)
	var ring: Array[Button] = []
	ring.append_array(_pocket_buttons)
	if show_repertoire:
		ring.append(_repertoire_button)
	_link_vertical(ring)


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
	_result_label.add_theme_font_size_override("font_size", _font_size)
	_result_label.visible = not _result.is_empty()
	var result_h := 0.0
	if _result_label.visible:
		_result_label.size = Vector2(_right_rect.size.x, 0.0)
		result_h = _result_label.get_combined_minimum_size().y
	var scroll_h := maxf(_right_rect.size.y - result_h - (4.0 if result_h > 0.0 else 0.0), 0.0)
	_scroll.position = Vector2.ZERO
	_scroll.size = Vector2(_right_rect.size.x, scroll_h)
	_content.custom_minimum_size.x = maxf(_right_rect.size.x - 10.0, 0.0)
	_result_label.position = Vector2(0.0, scroll_h + 4.0)
	_result_label.size = Vector2(_right_rect.size.x, result_h)
	_link_right_buttons()
	_right_content = Rect2(_right_rect.position, Vector2(_right_rect.size.x, scroll_h + result_h + (4.0 if result_h > 0.0 else 0.0)))


func _build_creatures(inventory: InventoryData) -> void:
	var header := _label(tr("BAG_PAGE.TEAM").format({
		"n": inventory.tamed_creatures.size(), "max": InventoryData.MAX_TAMED_CREATURES}), COLOR_INK_SOFT)
	_content.add_child(header)
	if inventory.tamed_creatures.is_empty():
		_empty_label = _label(tr("BAG_PAGE.NO_TEAM"), COLOR_INK)
		_content.add_child(_empty_label)
		return
	for creature in inventory.tamed_creatures:
		var points := ""
		if creature.pending_attribute_points > 0:
			points = tr("BAG_PAGE.POINTS").format({"n": creature.pending_attribute_points})
		var text := tr("BAG_PAGE.CREATURE_ROW").format({
			"name": creature.creature_name, "level": creature.level,
			"max": CreatureData.MAX_LEVEL, "points": points})
		var row := _row_button(text)
		row.pressed.connect(_on_creature_pressed.bind(creature))
		_content.add_child(row)
		_right_buttons.append(row)
	_row_count = _right_buttons.size()
	if _selected_creature != null and inventory.tamed_creatures.has(_selected_creature):
		var style := _sheet_style()
		_sheet_box = VBoxContainer.new()
		_sheet_box.add_theme_constant_override("separation", 2)
		_content.add_child(_sheet_box)
		CreatureSheet.build_detail(_sheet_box, _selected_creature, null, style)
		_points_box = VBoxContainer.new()
		_points_box.add_theme_constant_override("separation", 2)
		_content.add_child(_points_box)
		var factory := func(text: String) -> Button: return _row_button(text)
		_point_buttons = CreatureSheet.build_points(_points_box, _selected_creature, _on_point_chosen, style, factory)
		for button in _point_buttons:
			_right_buttons.append(button)


func _sheet_style() -> Dictionary:
	return {"ink": COLOR_INK, "body_size": _font_size, "delta": _font_size - 14}


func _build_items(stacks: Array[ItemStackData]) -> void:
	if stacks.is_empty():
		_empty_label = _label(tr("BAG_PAGE.EMPTY"), COLOR_INK)
		_content.add_child(_empty_label)
		return
	for stack in stacks:
		var text := tr("BAG_PAGE.ITEM_ROW").format({"name": stack.item.item_name, "n": stack.quantity})
		var row := _row_button(text)
		row.pressed.connect(_on_item_pressed.bind(stack))
		_content.add_child(row)
		_right_buttons.append(row)
	_row_count = _right_buttons.size()
	if not _info.is_empty():
		_info_label = _label(_info, COLOR_INK_SOFT)
		_content.add_child(_info_label)


## O segundo nível: a criatura que recebe o item. As recusadas ficam desabilitadas com o
## motivo no texto; o "Voltar" sempre existe, para o foco nunca ficar sem destino.
func _build_choice(inventory: InventoryData) -> void:
	var item := _choice_stack.item
	_content.add_child(_label(tr("BAG_PAGE.CHOOSE").format({"item": item.item_name}), COLOR_INK))
	if not item.description.is_empty():
		_content.add_child(_label(item.description, COLOR_INK_SOFT))
	var target := ItemUse.target_of(item)
	var row_key: String = ["BAG_PAGE.LIFE_ROW", "BAG_PAGE.VIGOR_ROW", "BAG_PAGE.ENERGY_ROW"][target]
	var full_key: String = ["BAG_PAGE.FULL", "BAG_PAGE.FULL_VIGOR", "BAG_PAGE.FULL_ENERGY"][target]
	for creature in inventory.tamed_creatures:
		var text := tr(row_key).format({
			"name": creature.creature_name, "cur": ItemUse.current_total(creature, target),
			"max": ItemUse.max_total(creature, target)})
		var error := ItemUse.target_error(item, creature)
		if error == ItemUse.ERROR_FAINTED:
			text += " · " + tr("BAG_PAGE.FAINTED")
		elif error == ItemUse.ERROR_FULL:
			text += " · " + tr(full_key)
		elif error == ItemUse.ERROR_NO_ENERGY:
			text = "%s · %s" % [creature.creature_name, tr("BAG_PAGE.NO_ENERGY")]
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
	_content.add_child(_label(item.item_name, COLOR_INK))
	if not item.description.is_empty():
		_content.add_child(_label(item.description, COLOR_INK_SOFT))
	var data := _data if _data != null else GameState.player
	if AreaMap.is_revealed(data, AreaMap.area_of(item)):
		_content.add_child(_label(tr("BAG_PAGE.MAP_USED"), COLOR_INK))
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
	if AreaMap.area_of(stack.item) != &"":
		_info = ""
		_map_stack = stack
		_rebuild_right()
		_focus_first_choice()
		return
	## Sem efeito fora do combate (buff, geral, chave): só mostra a descrição.
	_info = stack.item.detail_text() if not stack.item.description.is_empty() else stack.item.item_name
	var index := _pocket_stacks(_pocket).find(stack)
	_rebuild_right_keeping_focus(index)


func _on_target_pressed(creature: CreatureData) -> void:
	var stack := _choice_stack
	var data := _data if _data != null else GameState.player
	if stack == null or data == null:
		return
	var result := ItemUse.use_on(data, stack, creature, Dice.world)
	if not result["used"]:
		return
	var healed_key: String = ["BAG_PAGE.HEALED", "BAG_PAGE.HEALED_VIGOR", "BAG_PAGE.HEALED_ENERGY"][ItemUse.target_of(stack.item)]
	_result = tr(healed_key).format({"name": creature.creature_name, "n": result["healed"]})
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


## Foco vertical em anel e a direita/esquerda parados: o foco nunca escapa da página.
func _link_vertical(ring: Array[Button]) -> void:
	var count := ring.size()
	for i in count:
		var control := ring[i]
		var prev := ring[(i - 1 + count) % count]
		var next := ring[(i + 1) % count]
		control.focus_neighbor_top = control.get_path_to(prev)
		control.focus_neighbor_bottom = control.get_path_to(next)
		control.focus_neighbor_left = control.get_path_to(control)
		control.focus_neighbor_right = control.get_path_to(control)


func _link_right_buttons() -> void:
	_link_vertical(_right_buttons)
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
	var button: Button
	if _button_factory.is_valid():
		button = _button_factory.call(text, hover_focus)
	else:
		button = Button.new()
		button.text = text
		button.focus_mode = Control.FOCUS_ALL
		var focus_style := StyleBoxFlat.new()
		focus_style.draw_center = false
		focus_style.border_color = COLOR_GOLD
		focus_style.set_border_width_all(2)
		button.add_theme_stylebox_override("focus", focus_style)
		if hover_focus:
			button.mouse_entered.connect(button.grab_focus)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size.y = _row_height()
	button.add_theme_font_size_override("font_size", _font_size)
	_skin(button, false)
	return button


func _row_button(text: String) -> Button:
	var button := _make_button(text, true)
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


## Papel e tinta: fundo paper-shade, texto ink, o bolso aberto em star-gold.
func _skin(button: Button, active: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COLOR_GOLD if active else COLOR_PAPER_SHADE
	normal.border_color = COLOR_INK_SOFT
	normal.set_border_width_all(1)
	normal.content_margin_left = 6.0
	normal.content_margin_right = 6.0
	normal.content_margin_top = 2.0
	normal.content_margin_bottom = 2.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_GOLD if active else COLOR_HOVER
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = COLOR_PAPER
	disabled.border_color = COLOR_PAPER_SHADE
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("hover_pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, COLOR_INK)
	button.add_theme_color_override("font_disabled_color", COLOR_INK_SOFT)
	button.add_theme_font_size_override("font_size", _font_size)


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", _font_size)
	return label


func _collect_text(node: Node, parts: Array[String]) -> void:
	if node is Label:
		parts.append((node as Label).text)
	for child in node.get_children():
		_collect_text(child, parts)
