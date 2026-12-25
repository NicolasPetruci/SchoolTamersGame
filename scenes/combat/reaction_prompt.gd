extends PanelContainer
## Prompt de reação do aluno (Story 2.5, UX-DR8; DESIGN.md "reaction-prompt"):
## cartão night-900 com brilho `reaction`, uma opção por gatilho, lado a lado,
## cada uma com nome, custo, efeito e o motivo do gatilho; um botão aceita (a
## opção com foco) e outro recusa. Só mostra e avisa: as opções e a regra vêm
## do combate/controlador.
##
## Jogável só com teclado/controle: o direcional escolhe (dá a volta, o foco
## não escapa para a grade), ui_accept (A/Enter) aceita a opção com foco e
## ui_cancel (B/Esc) recusa. No solo espera sem limite; no PvP (Story 8.5) o
## anel mostra o tempo que o host mandou, sem decidir nada: quem recusa no
## estouro é o host. Entra por preload (sem class_name).

## Cores da DESIGN.md.
const COLOR_BACKGROUND := Color("#141a2e")  ## night-900
const COLOR_GLOW := Color("#7fe3ff")        ## reaction
const COLOR_CARD := Color("#222b47")        ## night-700
const COLOR_TEXT := Color("#f2ecdd")        ## text-light
const COLOR_MUTED := Color("#9aa3bf")       ## muted
const COLOR_FOCUS := Color("#f2c14e")       ## star-gold
const CARD_WIDTH := 220.0
const RING_SIZE := 30.0
const RING_WIDTH := 4.0

## O jogador aceitou a reação `skill_id`.
signal accepted(skill_id: StringName)
## O jogador recusou (botão Recusar ou ui_cancel).
signal declined

## Cada opção: {skill_id, name, cost, effect, reason} (textos já traduzidos).
var _options: Array = []
var _open := false
var _built := false
var _title: Label
var _cards: HBoxContainer
var _decline: Button
var _previous_focus: Control
var _ring: Control
var _seconds_left := 0.0
var _seconds_total := 0.0


func _ready() -> void:
	if not _built:
		_build_ui()
	visible = _open


## Mostra as opções e põe o foco na primeira.
func open(options: Array) -> void:
	if not _built:
		_build_ui()
	_options = options
	if not _open and is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		## Botão da barra de ações que o combate acabou de liberar não recebe o
		## foco de volta (revisão da 2.5).
		var keep := owner_focus != null and not is_ancestor_of(owner_focus) and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	_show_options()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	show_time(0.0, 0.0)
	_clear_cards()
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null


func is_open() -> bool:
	return _open


## Liga o anel com o tempo restante; total 0 esconde (solo).
func show_time(left: float, total: float) -> void:
	if not _built:
		_build_ui()
	_seconds_left = maxf(0.0, left)
	_seconds_total = total
	_ring.visible = total > 0.0
	_ring.queue_redraw()


func _process(delta: float) -> void:
	if _open and _seconds_total > 0.0 and _seconds_left > 0.0:
		show_time(_seconds_left - delta, _seconds_total)


func _draw_ring() -> void:
	var center := _ring.size / 2.0
	var radius := RING_SIZE / 2.0 - RING_WIDTH / 2.0
	_ring.draw_arc(center, radius, 0.0, TAU, 40, COLOR_CARD, RING_WIDTH)
	var part := clampf(_seconds_left / _seconds_total, 0.0, 1.0) if _seconds_total > 0.0 else 0.0
	if part > 0.0:
		_ring.draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * part, 40, COLOR_GLOW, RING_WIDTH)
	var font := _ring.get_theme_default_font()
	var text := str(ceili(_seconds_left))
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	_ring.draw_string(font, center + Vector2(-text_size.x / 2.0, 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_TEXT)


# --- API de teste do anel ---

func ring_visible() -> bool:
	return _ring != null and _ring.visible


func seconds_left() -> float:
	return _seconds_left


# --- API de teste ---

## Os botões de aceitar, um por opção, na ordem (sem o Recusar).
func option_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	if _cards == null:
		return buttons
	for card in _cards.get_children():
		if card.is_queued_for_deletion():
			continue
		var button := card.find_child("Accept", true, false) as Button
		if button != null:
			buttons.append(button)
	return buttons


## O `HBoxContainer` das opções (lado a lado).
func cards() -> HBoxContainer:
	return _cards


func decline_button() -> Button:
	return _decline


func title_text() -> String:
	return _title.text


## Texto de cada cartão (nome/custo, efeito, motivo), para os testes.
func card_texts(index: int) -> PackedStringArray:
	var texts := PackedStringArray()
	var card := _cards.get_child(index)
	for node in card.find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	for node in card.find_children("*", "Button", true, false):
		texts.append((node as Button).text)
	return texts


func press(index: int) -> void:
	var buttons := option_buttons()
	if index >= 0 and index < buttons.size():
		buttons[index].pressed.emit()


func decline() -> void:
	if _open:
		_on_declined()


# --- Interno ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	_on_declined()


func _show_options() -> void:
	_clear_cards()
	_title.text = tr("COMBAT.REACTION.TITLE")
	_decline.text = tr("COMBAT.REACTION.DECLINE")
	for option: Dictionary in _options:
		_cards.add_child(_make_card(option))
	_link_focus()
	if is_inside_tree():
		var buttons := option_buttons()
		if not buttons.is_empty():
			buttons[0].grab_focus()


func _make_card(option: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_CARD
	style.border_color = COLOR_GLOW
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)

	column.add_child(_make_label(tr("COMBAT.REACTION.OPTION").format({"name": option.get("name", ""), "cost": option.get("cost", "")}), COLOR_GLOW))
	column.add_child(_make_label(String(option.get("effect", "")), COLOR_TEXT))
	column.add_child(_make_label(String(option.get("reason", "")), COLOR_MUTED))
	## Um botão aceita (UX-DR8): o verbo fica no botão, a skill no cartão.
	var accept := _make_button(tr("COMBAT.REACTION.ACCEPT"))
	accept.name = "Accept"
	accept.pressed.connect(_on_accepted.bind(StringName(option.get("skill_id", &""))))
	column.add_child(accept)
	return card


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	return button


func _make_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(CARD_WIDTH - 12.0, 0)
	label.add_theme_color_override("font_color", color)
	return label


func _on_accepted(skill_id: StringName) -> void:
	close()
	accepted.emit(skill_id)


func _on_declined() -> void:
	close()
	declined.emit()


## As opções e o Recusar formam um anel: esquerda/direita e cima/baixo dão a
## volta, Tab também; o foco não escapa para a barra de ações nem para a grade.
func _link_focus() -> void:
	var buttons: Array[Button] = option_buttons()
	buttons.append(_decline)
	var count := buttons.size()
	for i in count:
		var button := buttons[i]
		var prev := button.get_path_to(buttons[(i - 1 + count) % count])
		var next := button.get_path_to(buttons[(i + 1) % count])
		button.focus_neighbor_left = prev
		button.focus_neighbor_right = next
		button.focus_neighbor_top = prev
		button.focus_neighbor_bottom = next
		button.focus_previous = prev
		button.focus_next = next


func _clear_cards() -> void:
	if _cards == null:
		return
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()


func _build_ui() -> void:
	_built = true
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BACKGROUND
	style.border_color = COLOR_GLOW
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 10)
	column.add_child(header)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", COLOR_GLOW)
	header.add_child(_title)

	_ring = Control.new()
	_ring.custom_minimum_size = Vector2(RING_SIZE, RING_SIZE)
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	header.add_child(_ring)

	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 8)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_cards)

	_decline = _make_button(tr("COMBAT.REACTION.DECLINE"))
	_decline.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_decline.pressed.connect(_on_declined)
	column.add_child(_decline)
