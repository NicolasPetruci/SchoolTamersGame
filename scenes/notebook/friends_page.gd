extends Control
## Página Amizades do Caderno (Story 6.3, T5), aba 4: à esquerda os NPCs que o
## aluno conheceu (retrato, nome e nível); à direita o escolhido: nível em marcas,
## barra até o limiar (sem número de pontos), o pedido pendente e o que já foi
## liberado. Só leitura. Construída em código; o Caderno a hospeda (como a
## Biblioteca): `setup(button_factory, on_cancel)`, `refresh(data)`,
## `layout(left_rect, right_rect)`, `first_focus()`, `handle_left()`,
## `handle_back()`. A direita entra no texto, onde cima e baixo rolam.

const PageStyle := preload("res://scenes/notebook/page_style.gd")
const NpcPortrait := preload("res://scenes/dialogue/npc_portrait.gd")
const MissionScript := preload("res://resources/npc/grade_mission_data.gd")

const CURSOR_KEY := "friends_cursor"
const SCROLL_STEP := 32

var _button_factory := Callable()
var _on_cancel := Callable()
var _data: PlayerData
var _npcs: Array[NpcData] = []
var _rows: Array[Button] = []
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _detail_scroll: ScrollContainer
var _detail: VBoxContainer
var _portrait: NpcPortrait
var _name: Label
var _level: Label
var _marks: Marks
var _progress_label: Label
var _progress: Bar
var _mission_title: Label
var _mission: Label
var _unlocked_title: Label
var _unlocked: Label
var _empty: Label
var _font_size := PageStyle.MAX_FONT_SIZE
var _row_height := 48.0


## Os 7 níveis: preenchidos até o atual (forma, e não só cor).
class Marks extends Control:
	var filled := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(7 * 18, 16)

	func _draw() -> void:
		for i in FriendshipRules.MAX_LEVEL:
			var center := Vector2(8 + i * 18, 8)
			if i < filled:
				draw_circle(center, 7.0, PageStyle.COLOR_INK)
			else:
				draw_arc(center, 6.5, 0.0, TAU, 20, PageStyle.COLOR_INK_SOFT, 1.0)


## Barra até o limiar, sem número.
class Bar extends Control:
	var fraction := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(120, 10)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), PageStyle.COLOR_PAPER_SHADE)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * fraction, size.y)), PageStyle.COLOR_INK)
		draw_rect(Rect2(Vector2.ZERO, size), PageStyle.COLOR_INK_SOFT, false, 1.0)


func _init() -> void:
	name = "FriendsPage"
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
	_detail = _make_column(_detail_scroll, 4)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_theme_constant_override("separation", 8)
	_detail.add_child(header)
	_portrait = NpcPortrait.new()
	header.add_child(_portrait)
	var titles := VBoxContainer.new()
	titles.mouse_filter = Control.MOUSE_FILTER_PASS
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	_name = _make_label(PageStyle.COLOR_INK)
	titles.add_child(_name)
	_level = _make_label(PageStyle.COLOR_INK_SOFT)
	titles.add_child(_level)
	_marks = Marks.new()
	titles.add_child(_marks)
	_progress_label = _make_label(PageStyle.COLOR_INK_SOFT)
	_detail.add_child(_progress_label)
	_progress = Bar.new()
	_detail.add_child(_progress)
	_mission_title = _make_label(PageStyle.COLOR_INK_SOFT)
	_detail.add_child(_mission_title)
	_mission = _make_label(PageStyle.COLOR_INK)
	_detail.add_child(_mission)
	_unlocked_title = _make_label(PageStyle.COLOR_INK_SOFT)
	_detail.add_child(_unlocked_title)
	_unlocked = _make_label(PageStyle.COLOR_INK)
	_detail.add_child(_unlocked)
	_empty = _make_label(PageStyle.COLOR_INK_SOFT)
	_empty.name = "Empty"
	add_child(_empty)


# --- API pública ---

func setup(button_factory: Callable, on_cancel: Callable = Callable()) -> void:
	_button_factory = button_factory
	_on_cancel = on_cancel


## Relê as amizades e refaz a lista, mantendo o foco no mesmo índice.
func refresh(data: PlayerData) -> void:
	var focused := -1
	if is_inside_tree():
		focused = _rows.find(get_viewport().gui_get_focus_owner())
	_data = data
	_npcs.clear()
	if data != null and data.friendship != null:
		for npc in ContentDB.npcs():
			## Save antigo pode ter o NPC antes da trava: ele só volta quando ela abrir.
			if data.friendship.npcs.has(npc.id) and not Friendship.is_closed(npc.id, data):
				_npcs.append(npc)
	_build_rows()
	var known := not _npcs.is_empty()
	_list_scroll.visible = known
	_detail_scroll.visible = known
	_empty.visible = not known
	_empty.text = tr("FRIENDS.EMPTY")
	_select(cursor())
	if focused >= 0 and known:
		_rows[cursor() if focused >= _rows.size() else focused].grab_focus()


func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_font_size = PageStyle.font_for(right_rect)
	var small := right_rect.size.y < 280.0
	_row_height = 36.0 if small else 56.0
	_list_scroll.position = left_rect.position
	_list_scroll.size = left_rect.size
	_list.custom_minimum_size.x = left_rect.size.x
	_detail_scroll.position = right_rect.position
	_detail_scroll.size = right_rect.size
	## Folga para a barra de rolagem não cobrir o texto.
	_detail.custom_minimum_size.x = maxf(right_rect.size.x - 12.0, 0.0)
	_detail.add_theme_constant_override("separation", 2 if small else 6)
	_portrait.custom_minimum_size = Vector2(48, 60) if small else Vector2(80, 100)
	_empty.position = right_rect.position
	_empty.size = right_rect.size
	for label: Label in [_name, _level, _progress_label, _mission_title, _mission, _unlocked_title, _unlocked, _empty]:
		label.add_theme_font_size_override("font_size", _font_size)
	if _data != null:
		refresh(_data)


func first_focus() -> Control:
	return _rows[cursor()] if not _rows.is_empty() else null


## A esquerda na direita volta à lista; na lista, o Caderno volta às abas.
func handle_left() -> bool:
	return _leave_detail()


func handle_back() -> bool:
	return _leave_detail()


func cursor() -> int:
	if _npcs.is_empty():
		return 0
	return clampi(int(GameState.notebook_cursors.get(CURSOR_KEY, 0)), 0, _npcs.size() - 1)


func rows() -> Array[Button]:
	return _rows


func empty_text() -> String:
	return _empty.text if _empty.visible else ""


## Tudo o que a direita diz, uma linha por texto (para os testes).
func detail_text() -> String:
	var lines: Array[String] = []
	for label: Label in [_name, _level, _progress_label, _mission_title, _mission, _unlocked_title, _unlocked]:
		if label.visible and not label.text.is_empty():
			lines.append(label.text)
	return "\n".join(lines)


func level_marks() -> int:
	return _marks.filled


## A fração da barra; -1 sem barra.
func progress() -> float:
	return _progress.fraction if _progress.visible else -1.0


func detail_scroll() -> ScrollContainer:
	return _detail_scroll


# --- Interno ---

func _build_rows() -> void:
	for row in _rows:
		_list.remove_child(row)
		row.queue_free()
	_rows.clear()
	for i in _npcs.size():
		var npc := _npcs[i]
		var text := "%s\n%s" % [tr(npc.name_key), tr("FRIENDS.LEVEL").format({"n": Friendship.level_of(npc.id, _data)})]
		var row := PageStyle.make_button(_button_factory, text, true)
		row.clip_text = true
		row.custom_minimum_size.y = _row_height
		var face := NpcPortrait.new()
		face.setup(npc)
		face.position = Vector2(4, 3)
		face.size = Vector2((_row_height - 6.0) * 0.8, _row_height - 6.0)
		row.add_child(face)
		row.focus_entered.connect(_select.bind(i))
		row.pressed.connect(_select.bind(i))
		_list.add_child(row)
		_rows.append(row)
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
	if index < 0 or index >= _npcs.size():
		return
	if index != cursor():
		_detail_scroll.scroll_vertical = 0
	GameState.notebook_cursors[CURSOR_KEY] = index
	_show(_npcs[index])
	for i in _rows.size():
		PageStyle.skin(_rows[i], i == index, _font_size)
		## O texto começa depois do retrato.
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := _rows[i].get_theme_stylebox(state) as StyleBoxFlat
			box.content_margin_left = _row_height * 0.8 + 8.0


func _show(npc: NpcData) -> void:
	var level := Friendship.level_of(npc.id, _data)
	var threshold := Friendship.threshold_of(level)
	var locked := Friendship.is_locked(npc.id, _data)
	var mission := Friendship.mission_of(npc, _data)
	_portrait.setup(npc)
	_name.text = tr(npc.name_key)
	_level.text = tr("FRIENDS.LEVEL_OF").format({"n": level, "max": FriendshipRules.MAX_LEVEL})
	_marks.filled = level
	_marks.queue_redraw()
	_progress.visible = threshold > 0
	_progress.fraction = 0.0 if threshold <= 0 else clampf(float(Friendship.points_of(npc.id, _data)) / threshold, 0.0, 1.0)
	_progress.queue_redraw()
	if threshold <= 0:
		_progress_label.text = tr("FRIENDS.MAX")
	elif not locked:
		_progress_label.text = tr("FRIENDS.PROGRESS")
	else:
		_progress_label.text = tr("FRIENDS.PROGRESS_FULL" if mission != null else "FRIENDS.CONTINUES")
	_mission_title.text = tr("FRIENDS.MISSION")
	_mission.text = _mission_text(npc, mission)
	## Quem ficou numa região fechada: sem barra cheia prometendo nada (Story 6.6).
	var reachable := Friendship.is_map_open(npc.map_id, _data)
	_mission_title.visible = reachable
	_mission.visible = reachable
	if not reachable:
		_progress.visible = false
		_progress_label.text = tr("FRIENDS.REGION_CLOSED").format({"name": tr(npc.name_key)})
	_unlocked_title.text = tr("FRIENDS.UNLOCKED")
	_unlocked.text = _unlocked_text(npc, level)


func _mission_text(npc: NpcData, mission: MissionScript) -> String:
	if mission == null:
		return tr("FRIENDS.NO_MISSION")
	if not Friendship.mission_in_progress(npc, _data):
		return tr("FRIENDS.MISSION_ASK").format({"name": tr(npc.name_key)})
	var text := tr(mission.summary_key)
	if mission.kind == MissionScript.Kind.PEGAR:
		if not Friendship.wants_object(npc, _data):
			text += " " + tr("FRIENDS.FOUND")
		elif not Friendship.is_map_open(mission.map_id, _data):
			text += " " + tr("FRIENDS.OBJECT_SAVED")
	return text


func _unlocked_text(npc: NpcData, level: int) -> String:
	var lines: Array[String] = []
	for current in range(2, level + 1):
		var reward := npc.reward_at(current)
		if reward != null:
			lines.append(tr(reward.description_key))
	var state: NpcFriendshipState = _data.friendship.npcs[npc.id]
	var kept: Array[String] = []
	for id: StringName in state.pending_items:
		kept.append(tr("FRIEND.ITEM").format({"amount": state.pending_items[id], "item": ContentDB.item(id).item_name}))
	for id in state.pending_skills:
		kept.append(tr("FRIEND.SKILL").format({"skill": tr(ContentDB.student_skill(id).name_key)}))
	if not kept.is_empty():
		lines.append(tr("FRIENDS.STORED").format({"name": tr(npc.name_key), "list": ", ".join(kept)}))
	return tr("FRIENDS.NOTHING_YET") if lines.is_empty() else "\n".join(lines)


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
