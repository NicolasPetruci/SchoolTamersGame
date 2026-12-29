extends PanelContainer
## Prompt de reação do aluno (Story 2.5, UX-DR8; DESIGN.md "reaction-prompt"),
## desde a 9.13 um momento de botão: o glifo grande de confirmar no meio de um
## anel que esvazia, ao lado o efeito da skill em foco, e embaixo uma opção por
## gatilho (nome, custo e Usar). O Recusar fica no cabeçalho, sem tirar altura
## do resto. Só mostra e avisa: as opções, o tempo e a regra vêm do
## combate/controlador.
##
## Jogável só com teclado/controle: o direcional escolhe (dá a volta, o foco
## não escapa para a grade), ui_accept (A/Enter) aceita a opção com foco e
## ui_cancel (B/Esc) recusa; clicar no anel ou em Usar também vale. Um toque
## dado logo antes de o cartão abrir (para pular um resultado) é ignorado.
## No estouro quem recusa é o controlador; aqui o anel só mostra, com o número
## e um aviso escrito no fim, para não depender da cor. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## Cores da DESIGN.md.
const COLOR_GLOW := T.REACTION
const CARD_WIDTH := 200.0
## Cabe o glifo em dobro e o número dos segundos embaixo. O efeito e o motivo
## rolam nesta mesma altura, para o cartão não subir até a criatura da vez.
const RING_SIZE := 84.0
const RING_WIDTH := 4.0
const RING_URGENT_WIDTH := 6.0
const GLYPH_LIFT := 5.0
## Toques de confirmar, recusar e cliques neste começo são do que veio antes.
const ARM_SECONDS := 0.35
const ENTRY_SCALE := 1.3
const ENTRY_SECONDS := 0.25
const PULSE := 0.06
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const State := preload("res://common/access_state.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")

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
var _ring: Button
var _glyph: TextureRect
var _warning: Label
var _seconds_left := 0.0
var _seconds_total := 0.0
## Falso quando quem conta é o controlador (solo e host): o anel só repete.
var auto_run := true
## Segundos finais com aviso; quem monta passa o do BalanceConfig.
var warning_seconds := 3.0
## Quanto o cartão ignora toques ao abrir (os testes trocam).
var arm_seconds := ARM_SECONDS
var _arm_left := 0.0
var _selected := &""
var _entry: Tween
## Largura livre no miolo da tela.
var max_width := 400.0
var _card_width := CARD_WIDTH
var _detail: Label
var _detail_scroll: ScrollContainer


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
	_arm_left = arm_seconds
	visible = true
	_show_options()
	_highlight_entry()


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


## O tempo restante; total 0 = sem relógio (o anel fica cheio e sem número).
func show_time(left: float, total: float) -> void:
	if not _built:
		_build_ui()
	_seconds_left = maxf(0.0, left)
	_seconds_total = total
	_warning.visible = is_urgent()
	_ring.queue_redraw()


func is_urgent() -> bool:
	return _seconds_total > 0.0 and _seconds_left <= warning_seconds


## Já aceita toques.
func is_armed() -> bool:
	return _open and _arm_left <= 0.0


func _process(delta: float) -> void:
	if not _open:
		return
	_arm_left = maxf(0.0, _arm_left - delta)
	if auto_run and _seconds_total > 0.0 and _seconds_left > 0.0:
		show_time(_seconds_left - delta, _seconds_total)
	if _entry != null and _entry.is_running():
		return
	var pulse := 0.0
	if is_urgent() and not State.reduce_effects:
		pulse = PULSE * absf(sin(_seconds_left * PI))
	_ring.scale = Vector2.ONE * (1.0 + pulse)


## O anel chega maior e assenta; com "reduzir efeitos" já nasce no lugar.
func _highlight_entry() -> void:
	if _entry != null:
		_entry.kill()
		_entry = null
	_ring.pivot_offset = Vector2.ONE * RING_SIZE / 2.0
	_ring.scale = Vector2.ONE
	if State.reduce_effects or not is_inside_tree():
		return
	_ring.scale = Vector2.ONE * ENTRY_SCALE
	_entry = create_tween()
	_entry.tween_property(_ring, "scale", Vector2.ONE, ENTRY_SECONDS)


func _draw_ring() -> void:
	var center := Vector2.ONE * RING_SIZE / 2.0
	var radius := RING_SIZE / 2.0 - RING_URGENT_WIDTH / 2.0
	var urgent := is_urgent()
	_ring.draw_circle(center, radius, T.NIGHT_900)
	_ring.draw_arc(center, radius, 0.0, TAU, 64, T.NIGHT_700, RING_WIDTH)
	if _seconds_total <= 0.0:
		_ring.draw_arc(center, radius, 0.0, TAU, 64, COLOR_GLOW, RING_WIDTH)
	else:
		var part := clampf(_seconds_left / _seconds_total, 0.0, 1.0)
		if part > 0.0:
			_ring.draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * part, 64,
					T.HEALTH_LOW if urgent else T.STAR_GOLD, RING_URGENT_WIDTH if urgent else RING_WIDTH)
		var font := _ring.get_theme_default_font()
		var text := str(ceili(_seconds_left))
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_LABEL)
		_ring.draw_string(font, center + Vector2(-text_size.x / 2.0, 22.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_LABEL, T.TEXT_LIGHT)
	## Tecla larga (ENTER, ESPACO) que não cabe em dobro fica no tamanho dela.
	var art := _glyph.texture
	if art != null:
		_glyph.scale = Vector2.ONE * (2.0 if art.get_width() * 2 <= RING_SIZE - 10.0 else 1.0)


# --- API de teste do anel ---

## O anel conta um tempo (com "sem limite" ele fica cheio, parado).
func ring_visible() -> bool:
	return _ring != null and _seconds_total > 0.0


func seconds_left() -> float:
	return _seconds_left


## O botão grande: aceita a opção em foco.
func big_button() -> Button:
	return _ring


func glyph() -> TextureRect:
	return _glyph


func warning_visible() -> bool:
	return _warning != null and _warning.visible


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

## Lido antes da GUI: segura os toques do começo e a repetição de tecla. Cima
## e baixo rolam o texto quando ele não cabe (esquerda e direita seguem
## escolhendo).
func _input(event: InputEvent) -> void:
	if not _open:
		return
	var confirms := event.is_action(&"ui_accept") or event.is_action(&"ui_cancel")
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if confirms and event.is_echo() or _arm_left > 0.0 and (confirms or click):
		get_viewport().set_input_as_handled()
		return
	if _detail_scroll.get_v_scroll_bar().max_value <= _detail_scroll.size.y:
		return
	var step := 0
	if event.is_action_pressed(&"ui_down", true):
		step = 1
	elif event.is_action_pressed(&"ui_up", true):
		step = -1
	if step == 0:
		return
	get_viewport().set_input_as_handled()
	_detail_scroll.scroll_vertical += step * int(RING_SIZE / 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	_on_declined()


func _show_options() -> void:
	_clear_cards()
	## Os cartões ficam lado a lado, estreitando para caber no miolo.
	var count := maxi(_options.size(), 1)
	_card_width = minf(floorf((max_width - 16.0) / count) - T.SPACE_2, CARD_WIDTH)
	_detail.custom_minimum_size = Vector2(max_width - 16.0 - RING_SIZE - T.SPACE_3 - 8.0, 0)
	_title.text = tr("COMBAT.REACTION.TITLE")
	_warning.text = tr("COMBAT.REACTION.HURRY")
	_decline.text = tr("COMBAT.REACTION.DECLINE")
	show_time(0.0, 0.0)
	for option: Dictionary in _options:
		_cards.add_child(_make_card(option))
	_selected = &""
	if not _options.is_empty():
		_show_detail(_options[0])
	_link_focus()
	if is_inside_tree():
		var buttons := option_buttons()
		if not buttons.is_empty():
			buttons[0].grab_focus()


## O conteúdo muda de altura a cada janela: o prompt volta a encolher na âncora.
func _tighten() -> void:
	offset_top = offset_bottom
	offset_left = 0.0
	offset_right = 0.0


## O efeito e o motivo do cartão em foco, ao lado do anel; o botão grande passa
## a valer por ele.
func _show_detail(option: Dictionary) -> void:
	_selected = StringName(option.get("skill_id", &""))
	_detail_scroll.scroll_vertical = 0
	_detail.text = "%s\n%s" % [option.get("effect", ""), option.get("reason", "")]


func _make_card(option: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(_card_width, 0)
	var column := VBoxContainer.new()
	card.theme_type_variation = UiTheme.PANEL_HUD
	column.add_theme_constant_override("separation", T.SPACE_1 / 2)
	card.add_child(column)

	column.add_child(_make_label(tr("COMBAT.REACTION.OPTION").format({"name": option.get("name", ""), "cost": option.get("cost", "")}), UiTheme.LABEL_ACCENT))
	for body: Label in [_make_label(String(option.get("effect", "")), &""), _make_label(String(option.get("reason", "")), UiTheme.LABEL_HINT)]:
		body.visible = false
		column.add_child(body)
	## Um botão aceita (UX-DR8): o verbo fica no botão, a skill no cartão.
	var accept := _make_button(tr("COMBAT.REACTION.ACCEPT"))
	accept.name = "Accept"
	accept.focus_entered.connect(_show_detail.bind(option))
	## O mouse sobre o cartão vale como o foco.
	card.mouse_entered.connect(accept.grab_focus)
	accept.pressed.connect(_on_accepted.bind(StringName(option.get("skill_id", &""))))
	column.add_child(accept)
	return card


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	return button


func _make_label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_card_width - 2.0 * T.SPACE_3, 0)
	label.theme_type_variation = variation
	return label


func _on_big_pressed() -> void:
	if _open and _selected != &"":
		_on_accepted(_selected)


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
	theme_type_variation = UiTheme.PANEL_REACTION

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", T.SPACE_2)
	add_child(column)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", T.SPACE_3)
	column.add_child(header)

	_title = Label.new()
	_title.theme_type_variation = UiTheme.LABEL_ACCENT
	header.add_child(_title)

	_warning = Label.new()
	_warning.visible = false
	header.add_child(_warning)

	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", T.SPACE_3)
	column.add_child(middle)

	_ring = Button.new()
	_ring.name = "Big"
	_ring.focus_mode = Control.FOCUS_NONE
	_ring.custom_minimum_size = Vector2(RING_SIZE, RING_SIZE)
	_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for style: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		_ring.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_ring.draw.connect(_draw_ring)
	_ring.pressed.connect(_on_big_pressed)
	middle.add_child(_ring)

	_glyph = InputGlyph.new(&"ui_accept")
	_glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glyph.offset_top = -GLYPH_LIFT
	_glyph.offset_bottom = -GLYPH_LIFT
	_glyph.pivot_offset = Vector2.ONE * RING_SIZE / 2.0
	_glyph.scale = Vector2.ONE * 2.0
	_glyph.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ring.add_child(_glyph)

	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.custom_minimum_size = Vector2(0, RING_SIZE)
	_detail_scroll.add_child(_detail)
	middle.add_child(_detail_scroll)
	StickScroll.attach(_detail_scroll)

	_decline = _make_button(tr("COMBAT.REACTION.DECLINE"))
	_decline.pressed.connect(_on_declined)
	header.add_child(_decline)

	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_cards)
	minimum_size_changed.connect(_tighten)
