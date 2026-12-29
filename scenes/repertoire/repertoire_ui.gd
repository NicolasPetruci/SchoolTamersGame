extends CanvasLayer
## Tela do repertório do aluno (Story 2.6, FR20): as skills conhecidas (até
## 10), uma linha por skill, e o jogador marca até 4 para levar à luta. A
## seleção é local: só vale no Confirmar (StudentData.set_active_skills);
## Cancelar e B/Esc descartam. Abre pela Bolsa, fora de combate; quando o
## Caderno do Aluno existir (UX-DR4) vira uma aba dele. Entra por preload.
##
## Jogável só com teclado/controle: o direcional anda nas linhas, A/Enter marca
## ou desmarca, a primeira linha recebe o foco. A marca de ativa é texto
## ("[x]"), não só cor; o foco usa star-gold.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const BigText := preload("res://scenes/common/big_text.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
## Acima da bolsa (10) e abaixo dos slots de save (30).
const LAYER := 20
## Cores da DESIGN.md.
const COLOR_BACKGROUND := T.NIGHT_900  ## night-900
const COLOR_TEXT := T.TEXT_LIGHT        ## text-light
const COLOR_MUTED := T.MUTED       ## muted
const COLOR_FOCUS := T.STAR_GOLD       ## star-gold
## Largura do cartão em fração da viewport (layout pela viewport, sem pixel fixo).
const WIDTH_FRACTION := 0.75
## Aberto, o avatar do mapa não anda (o direcional navega as linhas): mesmo
## nome do player.gd:MOVEMENT_BLOCKER_GROUP (decisão da revisão da 2.6).
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"

## O jogador confirmou e as ativas mudaram para `ids`.
signal confirmed(ids: Array[StringName])
## O jogador saiu sem mudar nada.
signal cancelled

var _student: StudentData
## Seleção local (ids), só aplicada no Confirmar.
var _selected: Array[StringName] = []
var _open := false
var _built := false
var _panel: PanelContainer
var _title: Label
var _counter: Label
var _message: Label
var _rows_box: VBoxContainer
var _scroll: ScrollContainer
var _confirm: Button
var _cancel: Button
var _debug: Button
var _previous_focus: Control


func _ready() -> void:
	layer = LAYER
	if not _built:
		_build_ui()
	visible = _open


## Mostra as conhecidas de `student` com as ativas de agora marcadas.
func open(student: StudentData) -> void:
	if not _built:
		_build_ui()
	_student = student
	_selected = student.active_skill_ids() if student != null else ([] as Array[StringName])
	if not _open and is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not _panel.is_ancestor_of(owner_focus) and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	## Largura relida a cada abertura: a janela pode ter mudado de tamanho.
	_panel.custom_minimum_size = Vector2(_viewport_width() * WIDTH_FRACTION, 0)
	_message.text = ""
	_scroll.scroll_vertical = 0
	_refresh()
	_fit_later()
	var buttons := rows()
	if is_inside_tree():
		if not buttons.is_empty():
			buttons[0].grab_focus()
		else:
			_cancel.grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null


func is_open() -> bool:
	return _open


# --- API de teste ---

## As linhas (uma por skill conhecida), na ordem das conhecidas.
func rows() -> Array[Button]:
	var buttons: Array[Button] = []
	if _rows_box == null:
		return buttons
	for child in _rows_box.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child)
	return buttons


## Marca ou desmarca a linha `index` (A/Enter na linha faz o mesmo).
func toggle(index: int) -> void:
	if _student == null or index < 0 or index >= _student.known_skills.size():
		return
	var id: StringName = _student.known_skills[index]
	_message.text = ""
	if _selected.has(id):
		_selected.erase(id)
	elif _selected.size() >= StudentData.ACTIVE_SKILL_SLOTS:
		_message.text = _reason_text(StudentData.REASON_FULL)
	else:
		_selected.append(id)
	_refresh()


## A seleção de agora, na ordem das conhecidas.
func selected_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if _student == null:
		return ids
	for id in _student.known_skills:
		if _selected.has(id):
			ids.append(id)
	return ids


func counter_text() -> String:
	return _counter.text


func message_text() -> String:
	return _message.text


func confirm_button() -> Button:
	return _confirm


func debug_button() -> Button:
	return _debug


func title_text() -> String:
	return _title.text


## Aplica a seleção. Recusada (ex.: repertório travado), mostra o motivo e
## continua aberta.
func confirm() -> void:
	if not _open or _confirm.disabled or _student == null:
		return
	var ids := selected_ids()
	var reason := _student.set_active_skills(ids)
	if reason != "":
		_message.text = _reason_text(reason)
		return
	close()
	confirmed.emit(ids)


func cancel() -> void:
	if not _open:
		return
	close()
	cancelled.emit()


# --- Interno ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	cancel()


func _refresh() -> void:
	_title.text = tr("REPERTOIRE.TITLE")
	_confirm.text = tr("REPERTOIRE.CONFIRM")
	_cancel.text = tr("REPERTOIRE.CANCEL")
	_debug.text = tr("REPERTOIRE.DEBUG_LEARN_ALL")
	_counter.text = tr("REPERTOIRE.COUNTER").format({"count": _selected.size(), "max": StudentData.ACTIVE_SKILL_SLOTS})
	var known: Array[StringName] = _student.known_skills if _student != null else ([] as Array[StringName])
	var focused_index := -1
	var buttons := rows()
	for i in buttons.size():
		if buttons[i].has_focus():
			focused_index = i
	_clear_rows()
	if known.is_empty():
		_rows_box.add_child(_make_label(tr("REPERTOIRE.EMPTY"), UiTheme.LABEL_MUTED))
	for i in known.size():
		_add_row(i, known[i])
	## Sem nenhuma ativa não dá para confirmar (pelo menos 1, AC 3).
	_confirm.disabled = _selected.is_empty() and not known.is_empty()
	if _confirm.disabled and _message.text == "":
		_message.text = _reason_text(StudentData.REASON_NONE)
	_link_focus()
	var new_rows := rows()
	if focused_index >= 0 and focused_index < new_rows.size() and is_inside_tree():
		new_rows[focused_index].grab_focus()


func _add_row(index: int, id: StringName) -> void:
	var mark := tr("REPERTOIRE.ACTIVE_MARK") if _selected.has(id) else tr("REPERTOIRE.INACTIVE_MARK")
	var row := _make_button("")
	row.name = "Row%d" % index
	## A linha quebra em vez de empurrar a tela (Story 10.7: texto mais longo).
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.pressed.connect(toggle.bind(index))
	_rows_box.add_child(row)
	row.focus_entered.connect(func() -> void: _reveal.bind(row).call_deferred())
	if not ContentDB.has_student_skill(id):
		row.text = tr("REPERTOIRE.ROW_UNKNOWN").format({"mark": mark, "name": String(id), "reason": tr("COMBAT.STUDENT.REASON_UNKNOWN")})
		return
	var skill: StudentSkillData = ContentDB.student_skill(id)
	var kind := tr("SKILL.KIND.REACAO") if skill.kind == StudentSkillData.Kind.REACAO else tr("SKILL.KIND.ATIVA")
	row.text = tr("REPERTOIRE.ROW").format({"mark": mark, "name": tr(skill.name_key), "kind": kind, "cost": _cost_text(skill)})
	_rows_box.add_child(_make_label(tr(skill.effect_key), UiTheme.LABEL_MUTED))


## A skill com foco leva junto o texto do efeito, logo abaixo dela.
func _reveal(row: Variant) -> void:
	if not is_instance_valid(row) or not _rows_box.is_ancestor_of(row):
		return
	var next := (row as Node).get_index() + 1
	if next < _rows_box.get_child_count() and _rows_box.get_child(next) is Label:
		_scroll.ensure_control_visible(_rows_box.get_child(next))
	_scroll.ensure_control_visible(row)


## Dez skills com o efeito não cabem na janela: a lista rola.
func _fit_later() -> void:
	if is_inside_tree():
		_fit.call_deferred()


func _fit() -> void:
	BigText.fit(_scroll, _rows_box, _panel)
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and _rows_box.is_ancestor_of(focused):
		_reveal.bind(focused).call_deferred()


## Custo como no menu do Intervir (combat.gd:_student_cost_text), com a
## energia da classe do aluno (Mana ou Ki).
func _cost_text(skill: StudentSkillData) -> String:
	if skill.cost_resource == StudentSkillData.CostResource.NENHUM or skill.cost_amount <= 0:
		return tr("COMBAT.STUDENT.FREE")
	var resource := tr("RESOURCE.VIGOR")
	if skill.cost_resource == StudentSkillData.CostResource.ENERGIA:
		resource = tr(_student.energy_resource_key) if _student.energy_resource_key != "" else tr("RESOURCE.ENERGY")
	return tr("COMBAT.STUDENT.COST").format({"amount": skill.cost_amount, "resource": resource})


## Só em build de debug: aprende todas as skills do conteúdo, para o teste
## manual enquanto as aulas (Epic 4) não existem. Aprender vale na hora (é o
## que uma aula faria); a seleção local ainda não confirmada é mantida e só
## ganha as aprendidas que cabem.
func _on_debug_learn_all() -> void:
	if _student == null:
		return
	for id in ContentDB.student_skill_ids():
		if _student.learn_skill(id) and _selected.size() < StudentData.ACTIVE_SKILL_SLOTS:
			_selected.append(id)
	_message.text = ""
	_refresh()


## Texto do motivo (REASON_*), com o número de vagas.
func _reason_text(reason: String) -> String:
	return tr(reason).format({"max": StudentData.ACTIVE_SKILL_SLOTS})


## Linhas, "Aprender todas", Confirmar e Cancelar em anel: o foco não escapa
## para a bolsa embaixo (revisão da 2.6).
func _link_focus() -> void:
	var ring: Array[Control] = []
	for row in rows():
		ring.append(row)
	if _debug.visible:
		ring.append(_debug)
	ring.append(_confirm)
	ring.append(_cancel)
	var count := ring.size()
	for i in count:
		var control := ring[i]
		var prev := control.get_path_to(ring[(i - 1 + count) % count])
		var next := control.get_path_to(ring[(i + 1) % count])
		control.focus_neighbor_top = prev
		control.focus_neighbor_bottom = next
		control.focus_neighbor_left = prev
		control.focus_neighbor_right = next
		control.focus_previous = prev
		control.focus_next = next


func _clear_rows() -> void:
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	## Mouse sobre o item equivale ao foco (EXPERIENCE.md, item de menu).
	button.mouse_entered.connect(button.grab_focus)
	return button


func _make_label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = variation
	return label


func _build_ui() -> void:
	_built = true
	var background := ColorRect.new()
	background.color = T.scrim(0.6)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(_panel)
	_panel.custom_minimum_size = Vector2(_viewport_width() * WIDTH_FRACTION, 0)

	var column := VBoxContainer.new()
	_panel.add_child(column)

	_title = _make_label("", UiTheme.LABEL_ACCENT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_counter = _make_label("", &"")
	column.add_child(_counter)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	StickScroll.attach(_scroll)
	column.add_child(_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_rows_box)

	_message = _make_label("", &"")
	_message.minimum_size_changed.connect(_fit_later)
	column.add_child(_message)

	_debug = _make_button("")
	_debug.name = "DebugLearnAll"
	_debug.visible = BuildFlags.debug_tools
	if BuildFlags.debug_tools:
		_debug.pressed.connect(_on_debug_learn_all)
	column.add_child(_debug)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	_confirm = _make_button("")
	_confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm.pressed.connect(confirm)
	buttons.add_child(_confirm)
	_cancel = _make_button("")
	_cancel.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.pressed.connect(cancel)
	buttons.add_child(_cancel)


func _viewport_width() -> float:
	if is_inside_tree():
		return get_viewport().get_visible_rect().size.x
	return float(ProjectSettings.get_setting("display/window/size/viewport_width", 640))
