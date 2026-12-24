extends "res://scenes/common/modal_screen.gd"
## Gastar os pontos de Provação (Story 7.2): a lista do que dá para resgatar (no
## estábulo) ou aprender (nas salas), a confirmação com o saldo que sobra e a
## volta à lista com o resultado. A regra é do TrialPoints; esta tela só mostra e
## encaminha. Sem pontos, os itens continuam focáveis e dizem quanto falta.

enum Mode { CREATURES, SKILLS }
enum Step { LIST, CONFIRM }

## Acima do estábulo (12), abaixo do diálogo (15).
const LAYER := 14
const COLOR_BACKGROUND := Color("#141a2e")  ## night-900
const COLOR_TEXT := Color("#f2ecdd")        ## text-light
const COLOR_MUTED := Color("#9aa3bf")       ## muted
const MAX_WIDTH := 520.0
## Respiro do painel até a borda da janela.
const SCREEN_MARGIN := 24.0

var step := Step.LIST
var mode := Mode.CREATURES

var _data: PlayerData
## O que está na lista, na ordem dos botões: CreatureData ou id de skill.
var _entries: Array = []
var _picked := -1
var _column: VBoxContainer
var _title: Label
var _balance: Label
var _scroll: ScrollContainer
var _rows_box: VBoxContainer
var _message: Label
var _close: Button
var _back: Button
var _confirm: Button


func _init() -> void:
	super()
	layer = LAYER


func open_for(data: PlayerData, shop_mode: Mode) -> void:
	_data = data
	mode = shop_mode
	open()


# --- API (testes) ---

func rows() -> Array[Button]:
	var buttons: Array[Button] = []
	if _rows_box != null:
		for child in _rows_box.get_children():
			if child is Button and not child.is_queued_for_deletion():
				buttons.append(child)
	return buttons


func title_text() -> String:
	return _title.text


func balance_text() -> String:
	return _balance.text


func message_text() -> String:
	return _message.text


func close_button() -> Button:
	return _close


func back_button() -> Button:
	return _back


func confirm_button() -> Button:
	return _confirm


## Escolhe o item `index`: pede a confirmação ou diz por que não dá.
func pick(index: int) -> void:
	if not is_open() or step != Step.LIST or index < 0 or index >= _entries.size():
		return
	var problem := _problem(index)
	if problem != "":
		_say(_reason(problem))
		return
	_picked = index
	step = Step.CONFIRM
	var price := _price()
	var key := "TRIAL.SHOP.CONFIRM_CREATURE" if mode == Mode.CREATURES else "TRIAL.SHOP.CONFIRM_SKILL"
	_say(tr(key).format({"name": _entry_name(index), "price": price,
			"left": TrialPoints.balance(_data) - price}))
	_scroll.visible = false
	_close.visible = false
	_back.visible = true
	_confirm.visible = true
	link_focus([_back, _confirm] as Array[Control])
	_fit_later()
	if is_inside_tree():
		## O foco inicial é o "Voltar": um Enter a mais não gasta sem querer.
		_back.grab_focus()


func confirm() -> void:
	if not is_open() or step != Step.CONFIRM or _picked < 0:
		return
	var index := _picked
	var name_text := _entry_name(index)
	var problem := ""
	var done := ""
	if mode == Mode.CREATURES:
		var creature: CreatureData = _entries[index]
		problem = TrialPoints.redeem(_data, creature)
		done = "TRIAL.SHOP.DONE_TEAM" if _data.inventory.tamed_creatures.has(creature) else "TRIAL.SHOP.DONE_STABLE"
	else:
		problem = TrialPoints.buy_skill(_data, _entries[index])
		done = "TRIAL.SHOP.DONE_SKILL"
	_show_list(index, _reason(problem) if problem != "" else tr(done).format({"name": name_text}))


func back_to_list() -> void:
	if is_open() and step == Step.CONFIRM:
		_show_list(_picked, "")


# --- Ganchos da ModalScreen ---

func _on_opened() -> void:
	_show_list(0, "")


func _on_cancel() -> void:
	if step == Step.CONFIRM:
		back_to_list()
	else:
		close()


# --- Desenho ---

## Refaz a lista, com o foco no item `focus_index` (ou no Fechar, sem itens).
func _show_list(focus_index: int, message: String) -> void:
	step = Step.LIST
	_picked = -1
	_entries = _available()
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()
	_title.text = tr("TRIAL.SHOP.TITLE_CREATURES" if mode == Mode.CREATURES else "TRIAL.SHOP.TITLE_SKILLS")
	var price := _price()
	_balance.text = tr("TRIAL.SHOP.BALANCE").format({"points": TrialPoints.balance(_data), "price": price})
	var short := TrialPoints.missing(_data, price)
	if short > 0:
		_balance.text += "\n" + tr(TrialPoints.ERR_POINTS).format({"n": short})
	for i in _entries.size():
		var button := make_button(_row_text(i))
		button.name = "Entry%d" % i
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(pick.bind(i))
		_rows_box.add_child(button)
	_scroll.visible = not _entries.is_empty()
	_scroll.scroll_vertical = 0
	## Lista vazia: diz por quê, depois do resultado do último gasto.
	var closed := _closed_reason()
	if closed != "":
		message = closed if message == "" else "%s\n%s" % [message, closed]
	_say(message)
	_back.text = tr("TRIAL.SHOP.BACK")
	_confirm.text = tr("TRIAL.SHOP.CONFIRM")
	_close.text = tr("TRIAL.SHOP.CLOSE")
	_back.visible = false
	_confirm.visible = false
	_close.visible = true
	var ring: Array[Control] = []
	ring.assign(rows())
	ring.append(_close)
	link_focus(ring)
	_fit_later()
	if is_inside_tree() and is_open():
		ring[clampi(focus_index, 0, maxi(ring.size() - 2, 0))].grab_focus()


## Sem mensagem a linha some, para não sobrar um vão no painel.
func _say(text: String) -> void:
	_message.text = text
	_message.visible = text != ""


func _available() -> Array:
	if _data == null:
		return []
	if mode == Mode.CREATURES:
		if _data.inventory == null or WarningService.is_punished(_data.calendar):
			return []
		return _data.inventory.seized_creatures.duplicate()
	if TrialPoints.shop_error(_data) != "":
		return []
	return Array(TrialPoints.purchasable_skills(_data))


## Por que não há lista; "" se há o que escolher.
func _closed_reason() -> String:
	if not _entries.is_empty() or _data == null:
		return ""
	if mode == Mode.CREATURES:
		if WarningService.is_punished(_data.calendar):
			return tr(TrialPoints.ERR_PUNISHED)
		return tr("TRIAL.SHOP.EMPTY_CREATURES")
	var problem := TrialPoints.shop_error(_data)
	return _reason(problem) if problem != "" else tr("TRIAL.SHOP.EMPTY_SKILLS")


func _problem(index: int) -> String:
	if mode == Mode.CREATURES:
		return TrialPoints.redeem_error(_data, _entries[index])
	return TrialPoints.skill_error(_data, _entries[index])


func _reason(key: String) -> String:
	return tr(key).format({"n": TrialPoints.missing(_data, _price()), "max": StudentData.MAX_KNOWN_SKILLS})


func _price() -> int:
	return TrialPoints.creature_price() if mode == Mode.CREATURES else TrialPoints.skill_price()


func _entry_name(index: int) -> String:
	if mode == Mode.CREATURES:
		return (_entries[index] as CreatureData).creature_name
	var id: StringName = _entries[index]
	return tr(ContentDB.student_skill(id).name_key) if ContentDB.has_student_skill(id) else String(id)


## A criatura diz espécie e nível; a skill, o nome e o que faz.
func _row_text(index: int) -> String:
	if mode == Mode.CREATURES:
		var creature: CreatureData = _entries[index]
		return tr("DETENTION.CHOICE_ROW").format({"name": creature.creature_name,
				"species": _species_name(creature), "level": creature.level})
	var id: StringName = _entries[index]
	if not ContentDB.has_student_skill(id):
		return String(id)
	var skill: StudentSkillData = ContentDB.student_skill(id)
	var kind := tr("SKILL.KIND.REACAO" if skill.kind == StudentSkillData.Kind.REACAO else "SKILL.KIND.ATIVA")
	return "%s (%s)\n%s" % [tr(skill.name_key), kind, tr(skill.effect_key)]


func _species_name(creature: CreatureData) -> String:
	if creature.species_id != &"":
		var key := "EGG.SPECIES_" + String(creature.species_id).to_upper()
		var text := tr(key)
		if text != key:
			return text
	return creature.species


## Adiado um quadro para o texto que quebra já ter largura.
func _fit_later() -> void:
	if is_inside_tree():
		_fit.call_deferred()


## Largura pela janela; a lista ocupa o que sobra de altura e rola o resto,
## com o título, o saldo e o Fechar sempre à vista.
func _fit() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport().get_visible_rect().size
	var width := minf(MAX_WIDTH, viewport.x - 4.0 * SCREEN_MARGIN)
	_column.custom_minimum_size.x = width
	var chrome := _column.get_combined_minimum_size().y
	if _scroll.visible:
		chrome -= _scroll.get_combined_minimum_size().y
	var height := minf(_rows_box.get_combined_minimum_size().y, maxf(0.0, viewport.y - chrome - 2.0 * SCREEN_MARGIN))
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BACKGROUND
	style.border_color = COLOR_FOCUS
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 8)
	panel.add_child(_column)
	_title = _make_label(COLOR_FOCUS)
	_column.add_child(_title)
	_balance = _make_label(COLOR_TEXT)
	_column.add_child(_balance)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_column.add_child(_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 4)
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_rows_box)
	_message = _make_label(COLOR_TEXT)
	_message.minimum_size_changed.connect(_fit_later)
	_column.add_child(_message)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	_column.add_child(nav)
	_close = _nav_button(nav, close)
	_back = _nav_button(nav, back_to_list)
	_confirm = _nav_button(nav, confirm)


func _nav_button(parent: Control, callback: Callable) -> Button:
	var button := make_button("")
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
