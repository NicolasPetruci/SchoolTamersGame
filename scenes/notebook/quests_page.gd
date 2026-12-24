extends Control
## Página Missões do Caderno (Story 6.4), aba 5: à esquerda as missões que o aluno
## conhece, por estado (ativas, disponíveis que ele ouviu e recusou, concluídas,
## falhadas e expiradas); à direita a escolhida: quem pediu, objetivo, progresso,
## recompensa e prazo. Só leitura. Mesmo contrato das Amizades: `setup`,
## `refresh(data)`, `layout(left, right)`, `first_focus()`, `handle_left()`,
## `handle_back()`; a direita entra no texto, onde cima e baixo rolam.

const PageStyle := preload("res://scenes/notebook/page_style.gd")
const QuestText := preload("res://scenes/common/quest_text.gd")

const CURSOR_KEY := "quests_cursor"
const SCROLL_STEP := 32
## A ordem das seções.
const SECTIONS: Array = [
	[QuestState.State.ACTIVE, "QUESTS.SECTION.ACTIVE"],
	[QuestState.State.AVAILABLE, "QUESTS.SECTION.AVAILABLE"],
	[QuestState.State.COMPLETED, "QUESTS.SECTION.COMPLETED"],
	[QuestState.State.FAILED, "QUESTS.SECTION.FAILED"],
	[QuestState.State.EXPIRED, "QUESTS.SECTION.EXPIRED"],
]

var _button_factory := Callable()
var _on_cancel := Callable()
var _data: PlayerData
var _quests: Array[QuestData] = []
var _rows: Array[Button] = []
var _headers: Array[Label] = []
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _detail_scroll: ScrollContainer
var _detail: VBoxContainer
var _title: Label
var _giver: Label
var _objective: Label
var _progress: Label
var _reward: Label
var _deadline: Label
var _empty: Label
var _font_size := PageStyle.MAX_FONT_SIZE


func _init() -> void:
	name = "QuestsPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_scroll = _make_scroll("List")
	_list_scroll.follow_focus = true
	_list = _make_column(_list_scroll, 4)
	_detail_scroll = _make_scroll("Detail")
	_detail_scroll.focus_mode = Control.FOCUS_ALL
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = PageStyle.COLOR_INK
	ring.set_border_width_all(2)
	_detail_scroll.add_theme_stylebox_override("focus", ring)
	_detail_scroll.gui_input.connect(_on_detail_gui_input)
	_detail = _make_column(_detail_scroll, 6)
	_title = _make_label(PageStyle.COLOR_INK)
	_giver = _make_label(PageStyle.COLOR_INK_SOFT)
	_objective = _make_label(PageStyle.COLOR_INK)
	_progress = _make_label(PageStyle.COLOR_INK)
	_reward = _make_label(PageStyle.COLOR_INK)
	_deadline = _make_label(PageStyle.COLOR_INK_SOFT)
	for label in [_title, _giver, _objective, _progress, _reward, _deadline]:
		_detail.add_child(label)
	_empty = _make_label(PageStyle.COLOR_INK_SOFT)
	_empty.name = "Empty"
	add_child(_empty)


# --- API pública ---

func setup(button_factory: Callable, on_cancel: Callable = Callable()) -> void:
	_button_factory = button_factory
	_on_cancel = on_cancel


## Relê as missões e refaz a lista, mantendo o foco no mesmo índice.
func refresh(data: PlayerData) -> void:
	var focused := -1
	if is_inside_tree():
		focused = _rows.find(get_viewport().gui_get_focus_owner())
	_data = data
	_build_rows()
	var known := not _quests.is_empty()
	_list_scroll.visible = known
	_detail_scroll.visible = known
	_empty.visible = not known
	_empty.text = tr("QUESTS.EMPTY")
	_select(cursor())
	if focused >= 0 and known:
		_rows[cursor() if focused >= _rows.size() else focused].grab_focus()


func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_font_size = PageStyle.font_for(right_rect)
	_list_scroll.position = left_rect.position
	_list_scroll.size = left_rect.size
	_list.custom_minimum_size.x = maxf(left_rect.size.x - 12.0, 0.0)
	_detail_scroll.position = right_rect.position
	_detail_scroll.size = right_rect.size
	## Folga para a barra de rolagem não cobrir o texto.
	_detail.custom_minimum_size.x = maxf(right_rect.size.x - 12.0, 0.0)
	_detail.add_theme_constant_override("separation", 2 if right_rect.size.y < 280.0 else 6)
	_empty.position = right_rect.position
	_empty.size = right_rect.size
	for label: Label in [_title, _giver, _objective, _progress, _reward, _deadline, _empty]:
		label.add_theme_font_size_override("font_size", _font_size)
	if _data != null:
		refresh(_data)


func first_focus() -> Control:
	return _rows[cursor()] if not _rows.is_empty() else null


func handle_left() -> bool:
	return _leave_detail()


func handle_back() -> bool:
	return _leave_detail()


func cursor() -> int:
	if _quests.is_empty():
		return 0
	return clampi(int(GameState.notebook_cursors.get(CURSOR_KEY, 0)), 0, _quests.size() - 1)


func rows() -> Array[Button]:
	return _rows


## Os títulos das seções que aparecem, na ordem.
func section_texts() -> Array[String]:
	var texts: Array[String] = []
	for header in _headers:
		texts.append(header.text)
	return texts


func empty_text() -> String:
	return _empty.text if _empty.visible else ""


## Tudo o que a direita diz, uma linha por texto (para os testes).
func detail_text() -> String:
	var lines: Array[String] = []
	for label: Label in [_title, _giver, _objective, _progress, _reward, _deadline]:
		if _detail_scroll.visible and label.visible and not label.text.is_empty():
			lines.append(label.text)
	return "\n".join(lines)


func detail_scroll() -> ScrollContainer:
	return _detail_scroll


# --- Interno ---

func _build_rows() -> void:
	for node: Control in _rows + _headers:
		_list.remove_child(node)
		node.queue_free()
	_rows.clear()
	_headers.clear()
	_quests.clear()
	if _data == null:
		return
	for section: Array in SECTIONS:
		var found: Array[QuestData] = []
		for quest in ContentDB.quests():
			var entry := Quests.entry_of(quest.id, _data)
			## Só o que o aluno ouviu: nada do que está por vir aparece.
			if entry != null and entry.state == section[0] and (entry.heard > 0 or entry.accepted_day > 0):
				found.append(quest)
		if found.is_empty():
			continue
		var header := PageStyle.label(tr(section[1]), PageStyle.COLOR_INK_SOFT, _font_size)
		_list.add_child(header)
		_headers.append(header)
		for quest in found:
			var index := _quests.size()
			var row := PageStyle.make_button(_button_factory, tr(quest.title_key), true)
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.focus_entered.connect(_select.bind(index))
			row.pressed.connect(_select.bind(index))
			_list.add_child(row)
			_rows.append(row)
			_quests.append(quest)
	_link_rows()


## Cima e baixo dão a volta na lista; a direita entra no detalhe.
func _link_rows() -> void:
	var count := _rows.size()
	for i in count:
		var row := _rows[i]
		var prev := row.get_path_to(_rows[(i - 1 + count) % count])
		var next := row.get_path_to(_rows[(i + 1) % count])
		row.focus_neighbor_top = prev
		row.focus_neighbor_bottom = next
		row.focus_previous = prev
		row.focus_next = next
		row.focus_neighbor_left = row.get_path_to(row)
		row.focus_neighbor_right = row.get_path_to(_detail_scroll)
	var self_path := NodePath(".")
	for side in ["focus_neighbor_top", "focus_neighbor_bottom", "focus_neighbor_left", "focus_neighbor_right", "focus_previous", "focus_next"]:
		_detail_scroll.set(side, self_path)


func _select(index: int) -> void:
	if index < 0 or index >= _quests.size():
		return
	if index != cursor():
		_detail_scroll.scroll_vertical = 0
	GameState.notebook_cursors[CURSOR_KEY] = index
	_show(_quests[index])
	for i in _rows.size():
		PageStyle.skin(_rows[i], i == index, _font_size)


func _show(quest: QuestData) -> void:
	var entry := Quests.entry_of(quest.id, _data)
	_title.text = tr(quest.title_key)
	_giver.text = tr("QUESTS.GIVER").format({"name": QuestText.person_name(quest.giver_id),
			"state": tr("QUESTS.STATE.%s" % QuestState.State.keys()[entry.state])})
	_objective.text = tr(quest.objective_key)
	_progress.text = QuestText.progress(quest, _data) if entry.state == QuestState.State.ACTIVE else ""
	var reward := tr("QUEST.REWARD").format({"reward": QuestText.reward(quest)})
	if quest.indemnity > 0:
		reward += "\n" + tr("QUEST.IF_FAIL").format({"n": quest.indemnity})
	if not entry.pending_items.is_empty():
		reward += "\n" + tr("QUEST.STORED").format({"name": QuestText.person_name(quest.giver_id),
				"list": QuestText.item_list(entry.pending_items)})
	_reward.text = reward
	_deadline.text = _deadline_text(quest, entry)
	_progress.visible = _progress.text != ""
	_deadline.visible = _deadline.text != ""


## Quantos dias ainda há, pelo prazo dela ou pelo fim da região; só nas abertas.
func _deadline_text(quest: QuestData, entry: QuestState) -> String:
	if entry.state != QuestState.State.ACTIVE and entry.state != QuestState.State.AVAILABLE:
		return ""
	if _data.calendar == null or not ContentDB.has_region(quest.region_id):
		return ""
	var left := QuestRules.last_day(quest, entry, ContentDB.region(quest.region_id).last_open_day) - _data.calendar.day + 1
	if left <= 0:
		return ""
	var text := tr("QUESTS.DEADLINE_ONE" if left == 1 else "QUESTS.DEADLINE_MANY").format({"n": left})
	## Antes de aceitar, o prazo próprio ainda não corre.
	if entry.state == QuestState.State.AVAILABLE and quest.deadline_days > 0:
		text += "\n" + tr("QUEST.DEADLINE_AFTER").format({"n": quest.deadline_days})
	return text


func _leave_detail() -> bool:
	if not is_inside_tree() or get_viewport().gui_get_focus_owner() != _detail_scroll or _rows.is_empty():
		return false
	_rows[cursor()].grab_focus()
	return true


func _on_detail_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_down", true):
		_detail_scroll.scroll_vertical += SCROLL_STEP
		_detail_scroll.accept_event()
	elif event.is_action_pressed(&"ui_up", true):
		_detail_scroll.scroll_vertical -= SCROLL_STEP
		_detail_scroll.accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and _on_cancel.is_valid():
		_detail_scroll.accept_event()
		_on_cancel.call()


func _make_scroll(node_name: String) -> ScrollContainer:
	var holder := ScrollContainer.new()
	holder.name = node_name
	holder.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(holder)
	return holder


func _make_column(parent: ScrollContainer, separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(column)
	return column


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	return label
