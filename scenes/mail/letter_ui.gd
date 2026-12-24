extends "res://scenes/common/modal_screen.gd"
## A carta dos pais na tela (Story 4.10): o papel, o texto, o que veio junto e, nas
## cartas de mês par, o pedido. Passos: opções -> (tipo de criatura) -> confirmação.
## A carta que espera resposta não fecha pelo cancelar (ele só volta um passo); a
## outra fecha guardando. `closed` só sai com a carta lida. Entra por preload.

const LetterText := preload("res://scenes/mail/letter_text.gd")

## Telas do mapa: acima da bolsa (10), abaixo do diálogo (15).
const LAYER := 12
## Cores da DESIGN.md (as mesmas do Caderno).
const COLOR_PAPER := Color("#efe4c8")
const COLOR_PAPER_SHADE := Color("#d9caa3")
const COLOR_INK := Color("#2b2118")
const COLOR_INK_SOFT := Color("#5a4a3a")
const MAX_WIDTH := 600.0
## Respiro até a borda da janela e a borda interna do papel.
const SCREEN_MARGIN := 8.0
const PAPER_PADDING := 10.0
const FONT_SIZE := 14
const TITLE_FONT_SIZE := 18
## Janela baixa (640x360): letra menor para a carta e o pedido caberem sem rolar.
const SMALL_HEIGHT := 500.0
const SMALL_FONT_SIZE := 12
const SMALL_TITLE_FONT_SIZE := 15
## Quanto o direcional rola quando a tela só tem o "Guardar".
const SCROLL_STEP := 40

enum Step { OPTIONS, TYPE, CONFIRM, KEEP }

var _letter: LetterState
var _step := Step.KEEP
## O pedido em andamento: índice em ParentsMail.options() (-1 = "nada") e o tipo.
var _option := -1
var _type := -1
var _font_size := FONT_SIZE
var _scroll: ScrollContainer
var _column: VBoxContainer
var _title: Label
var _body: Label
var _received: Label
var _prompt: Label
var _grid: GridContainer
var _buttons: Array[Button] = []


func _init() -> void:
	super()
	layer = LAYER
	dim_alpha = 0.6


# --- API pública ---

## Abre com a carta. Sem efeito se já está aberta ou sem carta.
func open_for(letter: LetterState) -> void:
	if is_open() or letter == null:
		return
	_letter = letter
	open()


func letter() -> LetterState:
	return _letter


func step() -> Step:
	return _step


## Os botões do passo atual, na ordem do foco.
func buttons() -> Array[Button]:
	return _buttons


func title_text() -> String:
	return _title.text if _title != null else ""


func body_text() -> String:
	return _body.text if _body != null else ""


func received_text() -> String:
	return _received.text if _received != null else ""


func prompt_text() -> String:
	return _prompt.text if _prompt != null else ""


func scroll() -> ScrollContainer:
	return _scroll


# --- Ganchos da ModalScreen ---

func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PAPER
	style.border_color = COLOR_PAPER_SHADE
	style.set_border_width_all(2)
	style.set_content_margin_all(PAPER_PADDING)
	panel.add_theme_stylebox_override("panel", style)
	## O clique direito no papel cancela, como no fundo.
	panel.gui_input.connect(_on_backdrop_gui_input)
	center.add_child(panel)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(_scroll)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 6)
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_column)

	_title = _make_label(COLOR_INK, TITLE_FONT_SIZE)
	_body = _make_label(COLOR_INK, FONT_SIZE)
	_received = _make_label(COLOR_INK_SOFT, FONT_SIZE)
	_prompt = _make_label(COLOR_INK, FONT_SIZE)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 4)
	_column.add_child(_grid)


func _on_opened() -> void:
	_title.text = LetterText.title(_letter)
	_body.text = LetterText.body(_letter)
	_received.text = LetterText.received(_letter)
	var width := MAX_WIDTH
	if is_inside_tree():
		width = minf(MAX_WIDTH, get_viewport().get_visible_rect().size.x - 2.0 * (SCREEN_MARGIN + PAPER_PADDING + 2.0))
	_column.custom_minimum_size.x = width
	_scroll.custom_minimum_size.x = width
	var small := is_inside_tree() and get_viewport().get_visible_rect().size.y < SMALL_HEIGHT
	_font_size = SMALL_FONT_SIZE if small else FONT_SIZE
	_title.add_theme_font_size_override("font_size", SMALL_TITLE_FONT_SIZE if small else TITLE_FONT_SIZE)
	for label in [_body, _received, _prompt]:
		label.add_theme_font_size_override("font_size", _font_size)
	_scroll.scroll_vertical = 0
	if ParentsMail.awaits_answer(_letter):
		_show_options(0)
	else:
		_show_keep()


func _first_focus() -> Control:
	return _buttons[0] if not _buttons.is_empty() else null


## ui_accept aperta o botão com foco (só no aperto: o Enter que fechou o aviso de
## antes não escolhe nada). O Espaço (bolsa), o Tab e o interagir não passam.
func _handle_input(event: InputEvent) -> bool:
	if event.is_action(&"ui_accept"):
		if event.is_pressed() and not event.is_echo() and is_inside_tree():
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and is_ancestor_of(focused):
				(focused as Button).pressed.emit()
		return true
	## Só com o "Guardar" não há para onde o foco andar: o direcional rola o papel.
	if _step == Step.KEEP and (event.is_action(&"ui_up") or event.is_action(&"ui_down")):
		if event.is_pressed():
			_scroll.scroll_vertical += -SCROLL_STEP if event.is_action(&"ui_up") else SCROLL_STEP
		return true
	return event.is_action(&"toggle_bag") or event.is_action(&"open_notebook") \
			or event.is_action(&"interact") or event.is_action(&"student_intervene")


## Volta um passo do pedido. Nas opções não faz nada (a carta espera a resposta);
## sem pedido, é o mesmo que guardar.
func _on_cancel() -> void:
	match _step:
		Step.CONFIRM:
			if _option >= 0 and ParentsMail.options()[_option]["needs_type"]:
				_show_type(maxi(ParentsMail.type_options().find(_type), 0))
			else:
				_show_options(_option if _option >= 0 else ParentsMail.options().size())
		Step.TYPE:
			_show_options(_option)
		Step.KEEP:
			_keep()


# --- Passos ---

func _show_options(focus_index: int) -> void:
	_step = Step.OPTIONS
	_prompt.text = ""
	_show_letter_text(true)
	_clear_buttons(3)
	var options := ParentsMail.options()
	for i in options.size():
		_add_button(tr(options[i]["label_key"]), _on_option_pressed.bind(i))
	_add_button(tr("MAIL.OPT_NOTHING"), _on_nothing_pressed)
	_finish_step(focus_index)


func _show_type(focus_index: int) -> void:
	_step = Step.TYPE
	_prompt.text = tr("MAIL.CHOOSE_TYPE").format({"name": tr(ParentsMail.options()[_option]["label_key"])})
	_show_letter_text(false)
	_clear_buttons(4)
	for type in ParentsMail.type_options():
		_add_button(tr("INCUBATOR.TYPE_%d" % type), _on_type_pressed.bind(type))
	_add_button(tr("MAIL.BACK"), _on_cancel)
	_finish_step(focus_index)


func _show_confirm() -> void:
	_step = Step.CONFIRM
	var nothing := _option < 0
	if nothing:
		_prompt.text = tr("MAIL.CONFIRM_NOTHING")
	else:
		_prompt.text = tr("MAIL.CONFIRM").format({"name": LetterText.item_name(_chosen_id())})
	_show_letter_text(false)
	_clear_buttons(2)
	_add_button(tr("MAIL.BACK"), _on_cancel)
	_add_button(tr("MAIL.CONFIRM_YES" if nothing else "MAIL.REQUEST"), _on_confirm_pressed)
	## Foco no "Voltar": um Enter a mais não pede sem querer.
	_finish_step(0)


func _show_keep() -> void:
	_step = Step.KEEP
	_prompt.text = ""
	_show_letter_text(true)
	_clear_buttons(1)
	_add_button(tr("MAIL.KEEP"), _keep)
	_finish_step(0)


func _on_option_pressed(index: int) -> void:
	_option = index
	_type = -1
	if ParentsMail.options()[index]["needs_type"]:
		_show_type(0)
	else:
		_show_confirm()


func _on_nothing_pressed() -> void:
	_option = -1
	_type = -1
	_show_confirm()


func _on_type_pressed(type: int) -> void:
	_type = type
	_show_confirm()


func _on_confirm_pressed() -> void:
	if not is_open() or _step != Step.CONFIRM:
		return
	if ParentsMail.answer(_letter, _chosen_id()):
		_keep()


func _chosen_id() -> StringName:
	return &"" if _option < 0 else ParentsMail.resolve_id(ParentsMail.options()[_option], _type)


func _keep() -> void:
	if ParentsMail.mark_read(_letter):
		close()


# --- Interno ---

## Nos passos do tipo e da confirmação a mensagem (já lida) sai de cena: sobram só a
## pergunta e os botões, que cabem na janela menor.
func _show_letter_text(shown: bool) -> void:
	_body.visible = shown
	_received.visible = shown and _received.text != ""


func _clear_buttons(columns: int) -> void:
	for button in _buttons:
		_grid.remove_child(button)
		button.queue_free()
	_buttons.clear()
	_grid.columns = columns
	_prompt.visible = _prompt.text != ""


func _add_button(text: String, on_pressed: Callable) -> void:
	var button := make_button(text)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", _font_size)
	button.pressed.connect(on_pressed)
	_grid.add_child(button)
	_buttons.append(button)


func _finish_step(focus_index: int) -> void:
	var ring: Array[Control] = []
	ring.assign(_buttons)
	link_focus(ring)
	if is_inside_tree() and is_open():
		_buttons[clampi(focus_index, 0, _buttons.size() - 1)].grab_focus()
	_fit_later()


## A altura do papel acompanha o conteúdo até o limite da janela; adiado para o texto
## que quebra já ter a altura final.
func _fit_later() -> void:
	if is_inside_tree():
		_fit_height.call_deferred()


func _fit_height() -> void:
	if not is_inside_tree():
		return
	var limit := get_viewport().get_visible_rect().size.y - 2.0 * (SCREEN_MARGIN + PAPER_PADDING + 2.0)
	var height := minf(_column.get_combined_minimum_size().y, limit)
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height


func _make_label(color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	_column.add_child(label)
	return label
