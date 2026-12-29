extends Control
## Página Criaturas do Caderno (Story 5.6, T4), aba 2: à esquerda o aluno e o time,
## à direita os atributos (base e bônus à parte) e os espaços de equipamento de
## quem está escolhido. Apertar um espaço troca a direita pela lista de peças da
## Bolsa que servem, com "Tirar" e "Voltar". Construída em código; o Caderno a
## hospeda (como a BagPage). API: `setup(button_factory)`, `refresh(data)`,
## `layout(left_rect, right_rect)`, `first_focus()`, `handle_left()`,
## `handle_back()`. A regra é do EquipmentService; aqui só se lê e se chama.
## O cursor fica em `GameState.notebook_cursors` (fora do save).

const Loc := preload("res://common/loc.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const PageStyle := preload("res://scenes/notebook/page_style.gd")
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")
const EquipmentServiceScript := preload("res://systems/progression/equipment_service.gd")
const AccessState := preload("res://common/access_state.gd")
const CURSOR_HOLDER_KEY := "creatures_holder"
const CURSOR_SLOT_KEY := "creatures_slot"

var _button_factory := Callable()
var _data: PlayerData
var _left_rect := Rect2()
var _right_rect := Rect2()
## O aluno (se houver) e depois o time, na ordem das linhas.
var _holders: Array[Resource] = []
## O espaço cuja lista de peças está aberta; &"" = os espaços.
var _choice_slot: StringName = &""
## A recusa do último equipar/tirar (não acontece pela tela; fica por garantia).
var _error := ""
var _left_scroll: ScrollContainer
var _left: VBoxContainer
var _right_scroll: ScrollContainer
var _right: VBoxContainer
var _holder_rows: Array[Button] = []
var _slot_rows: Array[Button] = []
var _piece_rows: Array[Button] = []
var _remove_button: Button
var _back_button: Button
var _attribute_labels: Array[Label] = []
var _note: Label
var _building := false


func _init() -> void:
	name = "CreaturesPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_scroll = _make_scroll("Left")
	_left = _make_column(_left_scroll)
	_right_scroll = _make_scroll("Right")
	_right = _make_column(_right_scroll)


# --- API pública ---

func setup(button_factory: Callable) -> void:
	_button_factory = button_factory


## Relê o jogador e refaz as duas páginas. O foco volta ao mesmo lugar.
func refresh(data: PlayerData) -> void:
	_data = data
	_rebuild_all()


func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_left_rect = left_rect
	_right_rect = right_rect
	_rebuild_all()


func first_focus() -> Control:
	return null if _holder_rows.is_empty() else _holder_rows[cursor()]


## Da direita volta para a linha de quem está escolhido; na esquerda, o Caderno
## leva o foco para a aba.
func handle_left() -> bool:
	if not _focus_in_right():
		return false
	if _choice_slot != &"":
		_choice_slot = &""
		_rebuild_right()
	_focus_holder()
	return true


## B/Esc volta um nível: peças → espaços → quem está escolhido → aba.
func handle_back() -> bool:
	if _choice_slot != &"":
		var slot := _choice_slot
		_choice_slot = &""
		_rebuild_right()
		_focus_slot(slot)
		return true
	return handle_left()


## A linha escolhida na esquerda.
func cursor() -> int:
	if _holders.is_empty():
		return 0
	return clampi(int(GameState.notebook_cursors.get(CURSOR_HOLDER_KEY, 0)), 0, _holders.size() - 1)


## Quem está escolhido (aluno ou criatura); null se não há ninguém.
func holder() -> Resource:
	return null if _holders.is_empty() else _holders[cursor()]


func holder_rows() -> Array[Button]:
	return _holder_rows


func slot_rows() -> Array[Button]:
	return _slot_rows


func piece_rows() -> Array[Button]:
	return _piece_rows


func remove_button() -> Button:
	return _remove_button


func back_button() -> Button:
	return _back_button


## O espaço cuja lista está aberta (&"" = nenhum).
func choice_slot() -> StringName:
	return _choice_slot


func attribute_texts() -> Array[String]:
	var texts: Array[String] = []
	for label in _attribute_labels:
		texts.append(label.text)
	return texts


## "Nada na Bolsa serve aqui.", "Nenhuma criatura no time." ou a recusa.
func note_text() -> String:
	return _note.text if _note != null and is_instance_valid(_note) else ""


func right_scroll() -> ScrollContainer:
	return _right_scroll


func left_scroll() -> ScrollContainer:
	return _left_scroll


# --- Montagem ---

func _rebuild_all() -> void:
	var owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var holder_index := _holder_rows.find(owner)
	var right := _right_buttons()
	var right_index := right.find(owner)
	_building = true
	_rebuild_left()
	_rebuild_right()
	_building = false
	if holder_index >= 0:
		_focus_holder()
	elif right_index >= 0:
		right = _right_buttons()
		if right.is_empty():
			_focus_holder()
		else:
			right[mini(right_index, right.size() - 1)].grab_focus()


func _rebuild_left() -> void:
	_left_scroll.position = _left_rect.position
	_left_scroll.size = _left_rect.size
	_left.custom_minimum_size.x = maxf(_left_rect.size.x - 10.0, 0.0)
	_clear(_left)
	_holder_rows.clear()
	_holders.clear()
	if _data != null:
		if _data.student != null:
			_holders.append(_data.student)
		if _data.inventory != null:
			_holders.append_array(_data.inventory.tamed_creatures)
	for i in _holders.size():
		## Passar o mouse não troca de ficha (a mesma lição das abas): só foco e clique.
		var row := _button(_holder_name(_holders[i]), false)
		if _holders[i] is StudentData:
			row.icon = ArtLibrary.student_icon(_holders[i])
		else:
			row.icon = ArtLibrary.creature_icon(_holders[i])
		row.focus_entered.connect(_on_holder_focused.bind(i))
		row.pressed.connect(_on_holder_pressed.bind(i))
		_left.add_child(row)
		_holder_rows.append(row)
	_style_holders()
	PageStyle.link_vertical(_holder_rows)


func _style_holders() -> void:
	for i in _holder_rows.size():
		var chosen := i == cursor()
		_holder_rows[i].text = (PageStyle.ACTIVE_MARK if chosen else "") + _holder_name(_holders[i])
		PageStyle.skin(_holder_rows[i], chosen)


func _rebuild_right() -> void:
	_right_scroll.position = _right_rect.position
	_right_scroll.size = _right_rect.size
	## Folga para a barra de rolagem não cobrir o texto.
	_right.custom_minimum_size.x = maxf(_right_rect.size.x - 10.0, 0.0)
	_clear(_right)
	_slot_rows.clear()
	_piece_rows.clear()
	_attribute_labels.clear()
	_remove_button = null
	_back_button = null
	_note = null
	var current := holder()
	if current == null:
		_choice_slot = &""
		_add_note(tr("BAG_PAGE.NO_TEAM"))
		return
	if not EquipmentServiceScript.slots_of(current).has(_choice_slot):
		_choice_slot = &""
	if _choice_slot == &"":
		_build_sheet(current)
	else:
		_build_choice(current)
	PageStyle.link_vertical(_right_buttons())
	_link_holders_to_right()


func _build_sheet(current: Resource) -> void:
	_right.add_child(PageStyle.label(_holder_name(current)))
	var grid := GridContainer.new()
	## Com o texto grande, duas colunas quebrariam o nome no meio.
	grid.columns = 1 if AccessState.text_size == AccessState.TextSize.LARGE else 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.add_child(grid)
	var attributes: CombatAttributes = current.get("attributes")
	var equipment: Dictionary = current.get("equipment")
	for key in CombatAttributes.AttributeType.keys():
		var attr: int = CombatAttributes.AttributeType[key]
		var bonus := EquipmentServiceScript.bonus(equipment, attr)
		var text := tr("CREATURES_PAGE.ATTRIBUTE_BONUS" if bonus > 0 else "CREATURES_PAGE.ATTRIBUTE").format({
			"attribute": CreatureSheet.attribute_name(attr), "value": attributes.get_value(attr), "bonus": bonus})
		var label := PageStyle.label(text)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		_attribute_labels.append(label)
	_right.add_child(PageStyle.label(tr("CREATURES_PAGE.SLOTS"), UiTheme.LABEL_MUTED))
	var slots := EquipmentServiceScript.slots_of(current)
	for i in slots.size():
		var slot := slots[i]
		var piece := EquipmentServiceScript.equipped(current, slot)
		var row := _button(tr("CREATURES_PAGE.SLOT_ROW").format({"slot": _slot_name(current, slot),
			"item": Loc.t(piece.item_name) if piece != null else tr("CREATURES_PAGE.EMPTY_SLOT")}), true)
		if piece != null:
			ItemIcon.apply(row, ItemIcon.of(piece))
		row.pressed.connect(_on_slot_pressed.bind(slot))
		row.focus_entered.connect(_remember_slot.bind(i))
		_right.add_child(row)
		_slot_rows.append(row)
	if not _error.is_empty():
		_add_note(_error)


func _build_choice(current: Resource) -> void:
	_right.add_child(PageStyle.label(tr("CREATURES_PAGE.CHOOSE").format({
		"slot": _slot_name(current, _choice_slot), "name": _short_name(current)})))
	var pieces := EquipmentServiceScript.candidates(_data, current, _choice_slot)
	for piece in pieces:
		var row := _button(tr("CREATURES_PAGE.PIECE_ROW").format({"item": Loc.t(piece.item_name),
			"n": _data.inventory.count_of(piece), "bonus": piece.bonus_text()}), true)
		ItemIcon.apply(row, ItemIcon.of(piece))
		row.pressed.connect(_on_piece_pressed.bind(piece.id))
		_right.add_child(row)
		_piece_rows.append(row)
	if pieces.is_empty():
		_add_note(tr("CREATURES_PAGE.NOTHING"))
	var worn := EquipmentServiceScript.equipped(current, _choice_slot)
	if worn != null:
		_remove_button = _button(tr("CREATURES_PAGE.REMOVE").format({"item": Loc.t(worn.item_name)}), true)
		ItemIcon.apply(_remove_button, ItemIcon.of(worn))
		_remove_button.pressed.connect(_on_remove_pressed)
		_right.add_child(_remove_button)
	_back_button = _button(tr("BAG_PAGE.BACK"), true)
	_back_button.pressed.connect(handle_back)
	_right.add_child(_back_button)


# --- Ações ---

func _on_holder_focused(index: int) -> void:
	if _building or index == cursor():
		return
	_select_holder(index)


## Apertar alguém da lista escolhe e já entra nos espaços.
func _on_holder_pressed(index: int) -> void:
	if index != cursor():
		_select_holder(index)
	if not _slot_rows.is_empty():
		_focus_slot(_remembered_slot())


func _select_holder(index: int) -> void:
	GameState.notebook_cursors[CURSOR_HOLDER_KEY] = index
	_choice_slot = &""
	_error = ""
	_style_holders()
	_right_scroll.scroll_vertical = 0
	_rebuild_right()


func _on_slot_pressed(slot: StringName) -> void:
	_choice_slot = slot
	_error = ""
	_right_scroll.scroll_vertical = 0
	_rebuild_right()
	var buttons := _right_buttons()
	if is_inside_tree() and not buttons.is_empty():
		buttons[0].grab_focus()


func _on_piece_pressed(item_id: StringName) -> void:
	_finish_choice(func(current: Resource, slot: StringName) -> String:
		return EquipmentServiceScript.equip(_data, current, slot, item_id))


func _on_remove_pressed() -> void:
	_finish_choice(func(current: Resource, slot: StringName) -> String:
		return EquipmentServiceScript.unequip(_data, current, slot))


## Fecha a lista antes de chamar a regra: o sinal inventory_changed já redesenha
## a página. Depois o foco volta ao espaço.
func _finish_choice(action: Callable) -> void:
	var slot := _choice_slot
	_choice_slot = &""
	var problem: String = action.call(holder(), slot)
	_error = "" if problem == "" else tr(problem)
	_rebuild_right()
	_focus_slot(slot)


func _remember_slot(index: int) -> void:
	if not _building:
		GameState.notebook_cursors[CURSOR_SLOT_KEY] = index
		_link_holders_to_right()


# --- Foco ---

func _right_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	buttons.append_array(_slot_rows)
	buttons.append_array(_piece_rows)
	if _remove_button != null:
		buttons.append(_remove_button)
	if _back_button != null:
		buttons.append(_back_button)
	return buttons


## A direita da lista entra no espaço em que o cursor ficou (ou na primeira peça).
func _link_holders_to_right() -> void:
	var buttons := _right_buttons()
	if buttons.is_empty():
		return
	var target := buttons[0]
	if not _slot_rows.is_empty():
		target = _slot_rows[_slot_index(_remembered_slot())]
	for row in _holder_rows:
		row.focus_neighbor_right = row.get_path_to(target)


func _remembered_slot() -> StringName:
	var slots := EquipmentServiceScript.slots_of(holder())
	if slots.is_empty():
		return &""
	return slots[clampi(int(GameState.notebook_cursors.get(CURSOR_SLOT_KEY, 0)), 0, slots.size() - 1)]


func _slot_index(slot: StringName) -> int:
	return maxi(0, EquipmentServiceScript.slots_of(holder()).find(slot))


func _focus_slot(slot: StringName) -> void:
	if is_inside_tree() and not _slot_rows.is_empty():
		_slot_rows[mini(_slot_index(slot), _slot_rows.size() - 1)].grab_focus()


func _focus_holder() -> void:
	if is_inside_tree() and not _holder_rows.is_empty():
		_holder_rows[cursor()].grab_focus()


func _focus_in_right() -> bool:
	if not is_inside_tree():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	return owner != null and _right_scroll.is_ancestor_of(owner)


# --- Controles ---

func _holder_name(current: Resource) -> String:
	if current is StudentData:
		return tr("CREATURES_PAGE.STUDENT").format({"name": _short_name(current)})
	return tr("CREATURES_PAGE.CREATURE").format({"name": _short_name(current), "level": (current as CreatureData).level})


func _short_name(current: Resource) -> String:
	if current is StudentData:
		return (current as StudentData).student_name
	return Loc.t((current as CreatureData).creature_name)


## "Arma principal"; o aluno tem dois acessórios, e eles saem numerados.
func _slot_name(current: Resource, slot: StringName) -> String:
	var kind := EquipmentServiceScript.slot_kind(slot)
	if current is StudentData and kind == EquipmentData.Slot.ACCESSORY:
		return tr("CREATURES_PAGE.ACCESSORY").format({"n": 1 if slot == &"accessory_1" else 2})
	return tr("EQUIP.SLOT_" + String(EquipmentData.Slot.keys()[kind]))


## O botão da página: quebra em linhas em vez de cortar o bônus.
func _button(text: String, hover_focus: bool) -> Button:
	var button := PageStyle.make_button(_button_factory, text, hover_focus)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PageStyle.skin(button, false)
	return button


func _add_note(text: String) -> void:
	_note = PageStyle.label(text, UiTheme.LABEL_MUTED)
	_right.add_child(_note)


func _make_scroll(node_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	return scroll


func _make_column(parent: ScrollContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(column)
	return column


func _clear(column: VBoxContainer) -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
