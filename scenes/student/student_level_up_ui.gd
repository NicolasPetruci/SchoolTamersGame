class_name StudentLevelUpUi
extends CanvasLayer
## Subida de nível do aluno (Story 4.5, T5): mostra os pontos de atributo
## rolados e deixa o jogador distribuí-los (ou usar a sugestão da classe).
## Montada em código. Nada muda no aluno até o Confirmar, que gasta os pontos
## (StudentProgression.spend_points), emite `closed` e se libera. Tela
## obrigatória: ui_cancel é engolido e NÃO fecha. Segue as regras de "tela por
## cima de outra": fundo STOP, teclas no _input e foco em anel entre os
## controles habilitados.

## Saiu depois do Confirmar (uma vez só).
signal closed

## Mesma camada do quiz: abaixo do repertório (20).
const LAYER := 12
## O avatar não anda enquanto a tela está aberta (player.gd).
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
## Chaves de tradução dos atributos, na ordem de CombatAttributes.AttributeType.
const ATTR_KEYS := ["ATTR.COMBATE", "ATTR.MAGIA", "ATTR.CONHECIMENTO", "ATTR.PERICIA", "ATTR.RESISTENCIA", "ATTR.CARISMA", "ATTR.FORTUNA", "ATTR.SENTIDOS"]
## Cores da DESIGN.md.
const COLOR_BACKGROUND := Color("#141a2e")  ## night-900
const COLOR_TEXT := Color("#f2ecdd")        ## text-light
const COLOR_FOCUS := Color("#f2c14e")       ## star-gold
const COLOR_MUTED := Color("#9aa3bf")       ## texto secundário
const BACKDROP_COLOR := Color(0, 0, 0, 0.6)
## Largura máxima do painel (px). Recalculada a cada abertura.
const MAX_WIDTH := 520.0
const MIN_WIDTH := 240.0
## Respiro do painel até a borda da janela, para decidir se precisa rolar.
const SCREEN_MARGIN := 40.0

var _open := false
var _built := false
var _student: StudentData
## Pontos que precisam ser gastos: todos, ou só o que cabe nos atributos.
var _to_spend := 0
## AttributeType -> pontos dados nesta tela.
var _distribution := {}
var _backdrop: ColorRect
var _scroll: ScrollContainer
var _column: VBoxContainer
var _title: Label
var _points_label: Label
var _suggestion: Button
var _grid: GridContainer
var _value_labels := {}
var _given_labels := {}
var _minus_buttons := {}
var _plus_buttons := {}
var _confirm: Button
var _previous_focus: Control


func _init() -> void:
	layer = LAYER
	## Fechada até o open(): a tela não aparece sozinha ao entrar na árvore.
	visible = false


func _ready() -> void:
	if not _built:
		_build_ui()


## Abre para o aluno. false (sem mostrar nada nem emitir) se ele é nulo, não
## tem pontos pendentes ou a tela já está aberta.
func open(student: StudentData) -> bool:
	if _open or student == null or student.pending_attribute_points <= 0:
		return false
	if not _built:
		_build_ui()
	_student = student
	_distribution = {}
	_to_spend = StudentProgression.spendable(student.attributes, student.pending_attribute_points)
	## Sugestão só para classe conhecida (um save antigo pode ter classe vazia).
	_suggestion.visible = ContentDB.student_class_ids().has(student.student_class_id)
	_title.text = tr("STUDENT_LEVEL.TITLE").format({"n": student.level})
	if is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	_refresh()
	_fit_width()
	if is_inside_tree():
		## Nenhum botão da tela de baixo fica com foco (Enter não vaza).
		get_viewport().gui_release_focus()
		var ring := _ring()
		if not ring.is_empty():
			ring[0].grab_focus()
		_fit_height.call_deferred()
	return true


func is_open() -> bool:
	return _open


## Pontos que ainda faltam distribuir.
func points_left() -> int:
	var given := 0
	for attr in _distribution:
		given += int(_distribution[attr])
	return _to_spend - given


## Dá 1 ponto ao atributo. false se não há pontos, ou ele está no teto.
func add_point(attr: CombatAttributes.AttributeType) -> bool:
	if not _open or points_left() <= 0 or _value_of(attr) >= CombatAttributes.MAX_VALUE:
		return false
	_distribution[attr] = int(_distribution.get(attr, 0)) + 1
	_after_change(_plus_buttons[attr], _minus_buttons[attr])
	return true


## Tira 1 ponto dado ao atributo nesta tela. false se não havia.
func remove_point(attr: CombatAttributes.AttributeType) -> bool:
	if not _open or int(_distribution.get(attr, 0)) <= 0:
		return false
	_distribution[attr] = int(_distribution[attr]) - 1
	if _distribution[attr] == 0:
		_distribution.erase(attr)
	_after_change(_minus_buttons[attr], _plus_buttons[attr])
	return true


## Troca a distribuição pela sugestão da classe. false se a classe é
## desconhecida.
func apply_suggestion() -> bool:
	if not _open or not _suggestion.visible:
		return false
	var student_class: StudentClassData = ContentDB.student_class(_student.student_class_id)
	_distribution = StudentProgression.suggested_distribution(student_class, _student.attributes, _to_spend)
	_after_change(_suggestion, _confirm)
	return true


## Gasta os pontos e fecha. false (sem efeito) se a distribuição não é válida
## ainda ou já fechou.
func confirm() -> bool:
	if not _open or _confirm.disabled:
		return false
	if not StudentProgression.spend_points(_student, _distribution):
		return false
	_finish()
	return true


func confirm_button() -> Button:
	return _confirm


func plus_button(attr: CombatAttributes.AttributeType) -> Button:
	return _plus_buttons[attr]


func minus_button(attr: CombatAttributes.AttributeType) -> Button:
	return _minus_buttons[attr]


# --- Interno ---

## ui_accept aperta o botão com foco; ui_cancel e toggle_bag são engolidos (a
## tela é obrigatória, e o Espaço também é toggle_bag). Lidas aqui, antes da
## GUI, para não chegarem à tela de baixo.
func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action(&"ui_accept"):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and (focused as Button).is_visible_in_tree() and not (focused as Button).disabled and is_ancestor_of(focused):
				(focused as Button).pressed.emit()
	elif event.is_action(&"ui_cancel") or event.is_action(&"toggle_bag"):
		get_viewport().set_input_as_handled()


func _value_of(attr: int) -> int:
	return _student.attributes.get_value(attr) + int(_distribution.get(attr, 0))


## Atualiza textos e botões, refaz o anel e põe o foco: no `preferred` se ele
## ainda está habilitado; senão no `pair` (da mesma linha); senão no Confirmar.
func _after_change(preferred: Button, pair: Button) -> void:
	_refresh()
	if not is_inside_tree():
		return
	for target: Button in [preferred, pair, _confirm]:
		if target.is_visible_in_tree() and not target.disabled:
			target.grab_focus()
			return
	var ring := _ring()
	if not ring.is_empty():
		ring[0].grab_focus()


## Textos e estado dos botões a partir da distribuição atual; refaz o anel.
func _refresh() -> void:
	_points_label.text = tr("CREATION.POINTS_LEFT").format({"n": points_left()})
	var left := points_left()
	for attr in CombatAttributes.AttributeType.values():
		var given := int(_distribution.get(attr, 0))
		_value_labels[attr].text = "%s %+d" % [tr(ATTR_KEYS[attr]), _value_of(attr)]
		_given_labels[attr].text = tr("CREATION.POINTS_GIVEN").format({"n": given})
		_minus_buttons[attr].disabled = given <= 0
		_plus_buttons[attr].disabled = left <= 0 or _value_of(attr) >= CombatAttributes.MAX_VALUE
	_confirm.disabled = StudentProgression.validate_distribution(_student.attributes, _distribution, _student.pending_attribute_points) != ""
	_link_focus()


## Controles habilitados, em ordem de leitura: sugestão, cada linha (− e +), Confirmar.
func _ring() -> Array[Control]:
	var ring: Array[Control] = []
	if _suggestion.visible:
		ring.append(_suggestion)
	for attr in CombatAttributes.AttributeType.values():
		for button: Button in [_minus_buttons[attr], _plus_buttons[attr]]:
			if not button.disabled:
				ring.append(button)
	if not _confirm.disabled:
		ring.append(_confirm)
	return ring


## Anel só entre os controles habilitados. Esquerda/direita e Tab andam na ordem
## de leitura; cima/baixo pulam para a mesma coluna (− ou +) da linha vizinha
## habilitada, e dão a volta. Os desabilitados apontam para o 1º do anel.
func _link_focus() -> void:
	var ring := _ring()
	var all: Array[Control] = [_suggestion, _confirm]
	for attr in CombatAttributes.AttributeType.values():
		all.append(_minus_buttons[attr])
		all.append(_plus_buttons[attr])
	if ring.is_empty():
		return
	var count := ring.size()
	for control in all:
		var i := ring.find(control)
		if i < 0:
			_link(control, ring[0], ring[0], ring[0], ring[0])
			continue
		_link(control, _column_neighbor(ring, i, -1), _column_neighbor(ring, i, 1), ring[(i - 1 + count) % count], ring[(i + 1) % count])


## Vizinho vertical de ring[i]: o próximo controle (para `step` -1 ou +1) da
## mesma coluna. A sugestão e o Confirmar ocupam a largura toda e valem para
## qualquer coluna; sem outro, cai na ordem de leitura.
func _column_neighbor(ring: Array[Control], i: int, step: int) -> Control:
	var count := ring.size()
	var control := ring[i]
	var full_width := control == _suggestion or control == _confirm
	for k in range(1, count):
		var candidate := ring[((i + step * k) % count + count) % count]
		var candidate_full := candidate == _suggestion or candidate == _confirm
		if full_width or candidate_full or _is_minus(candidate) == _is_minus(control):
			return candidate
	return ring[((i + step) % count + count) % count]


func _is_minus(control: Control) -> bool:
	return _minus_buttons.values().has(control)


func _link(control: Control, top: Control, bottom: Control, prev: Control, next: Control) -> void:
	control.focus_neighbor_top = control.get_path_to(top)
	control.focus_neighbor_bottom = control.get_path_to(bottom)
	control.focus_neighbor_left = control.get_path_to(prev)
	control.focus_neighbor_right = control.get_path_to(next)
	control.focus_previous = control.get_path_to(prev)
	control.focus_next = control.get_path_to(next)


## Largura do painel: a mais larga das linhas fixas, entre MIN_WIDTH e MAX_WIDTH.
func _fit_width() -> void:
	var font := _title.get_theme_font("font")
	var font_size := _title.get_theme_font_size("font_size")
	var width := 0.0
	for text in [_title.text, _points_label.text, _suggestion.text, _confirm.text]:
		width = maxf(width, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 24.0)
	width = clampf(ceilf(maxf(width, MIN_WIDTH)), MIN_WIDTH, MAX_WIDTH)
	_column.custom_minimum_size.x = width
	_scroll.custom_minimum_size.x = width + 16.0


## A rolagem só aparece se o conteúdo não cabe na janela (640x360 tem pouco espaço
## para as 8 linhas).
func _fit_height() -> void:
	if not is_inside_tree() or _scroll == null:
		return
	var limit := get_viewport().get_visible_rect().size.y - SCREEN_MARGIN
	_scroll.custom_minimum_size.y = minf(_column.get_combined_minimum_size().y, limit)


## Fecha uma vez só: sai do grupo, devolve o foco, avisa e se libera.
func _finish() -> void:
	if not _open:
		return
	_open = false
	visible = false
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	closed.emit()
	queue_free()


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	## Mouse sobre o item equivale ao foco (EXPERIENCE.md); travado não toma foco.
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	return button


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", color)
	return label


func _build_ui() -> void:
	_built = true
	_backdrop = ColorRect.new()
	_backdrop.color = BACKDROP_COLOR
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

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

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	panel.add_child(_scroll)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 6)
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_column)

	_title = _make_label(COLOR_FOCUS)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(_title)
	_points_label = _make_label(COLOR_TEXT)
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(_points_label)

	_suggestion = _make_button(tr("CREATION.SUGGESTION"))
	_suggestion.name = "Suggestion"
	_suggestion.pressed.connect(apply_suggestion)
	_column.add_child(_suggestion)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 8)
	_column.add_child(_grid)
	for attr in CombatAttributes.AttributeType.values():
		var value_label := _make_label(COLOR_TEXT)
		value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(value_label)
		_value_labels[attr] = value_label
		var given_label := _make_label(COLOR_MUTED)
		_grid.add_child(given_label)
		_given_labels[attr] = given_label
		var minus := _make_button(tr("CREATION.POINT_MINUS"))
		minus.name = "Minus%d" % attr
		minus.custom_minimum_size = Vector2(40, 28)
		minus.pressed.connect(remove_point.bind(attr))
		_grid.add_child(minus)
		_minus_buttons[attr] = minus
		var plus := _make_button(tr("CREATION.POINT_PLUS"))
		plus.name = "Plus%d" % attr
		plus.custom_minimum_size = Vector2(40, 28)
		plus.pressed.connect(add_point.bind(attr))
		_grid.add_child(plus)
		_plus_buttons[attr] = plus

	_confirm = _make_button(tr("REPERTOIRE.CONFIRM"))
	_confirm.name = "Confirm"
	_confirm.pressed.connect(confirm)
	_column.add_child(_confirm)
