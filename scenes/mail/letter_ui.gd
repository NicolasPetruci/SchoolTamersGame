extends "res://scenes/common/modal_screen.gd"
## A carta dos pais na tela (Story 4.10): o papel, o texto, o que veio junto e, nas
## cartas de mês par, o pedido. Passos: opções -> (tipo de criatura) -> confirmação.
## A carta que espera resposta não fecha pelo cancelar (ele só volta um passo); a
## outra fecha guardando. `closed` só sai com a carta lida. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const LetterText := preload("res://scenes/mail/letter_text.gd")
const BigText := preload("res://scenes/common/big_text.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")

## Telas do mapa: acima da bolsa (10), abaixo do diálogo (15).
const LAYER := 12
const PAPER_THEME := preload(UiTheme.PAPER_PATH)
const MAX_WIDTH := 480.0
## Respiro até a borda da janela e a borda interna do papel.
const SCREEN_MARGIN := float(T.SPACE_3)
const PAPER_PADDING := float(T.SPACE_3)
## Quanto o direcional rola quando a tela só tem o "Guardar".
const SCROLL_STEP := 40

enum Step { OPTIONS, TYPE, CONFIRM, KEEP }

var _letter: LetterState
var _step := Step.KEEP
## O pedido em andamento: índice em ParentsMail.options() (-1 = "nada") e o tipo.
var _option := -1
var _type := -1
var _scroll: ScrollContainer
var _column: VBoxContainer
## Segura a rolagem e, com o texto maior, os botões fora dela.
var _page: VBoxContainer
var _title: Label
var _body: Label
var _received: Label
## Os desenhos das moedas e do presente que vieram junto (Story 9.6).
var _received_icons: HBoxContainer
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
	panel.theme = PAPER_THEME
	panel.theme_type_variation = UiTheme.PANEL_PAPER
	## O clique direito no papel cancela, como no fundo.
	panel.gui_input.connect(_on_backdrop_gui_input)
	center.add_child(panel)

	_page = VBoxContainer.new()
	_page.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(_page)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	StickScroll.attach(_scroll)
	_page.add_child(_scroll)

	_column = VBoxContainer.new()
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_column)

	_title = _make_label(UiTheme.LABEL_TITLE)
	_body = _make_label(&"")
	_received_icons = HBoxContainer.new()
	_received_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_received_icons)
	_received = _make_label(UiTheme.LABEL_MUTED)
	_prompt = _make_label(&"")
	_grid = GridContainer.new()
	_grid.minimum_size_changed.connect(_fit_later)
	_column.add_child(_grid)


func _on_opened() -> void:
	_title.text = LetterText.title(_letter)
	_body.text = LetterText.body(_letter)
	_received.text = LetterText.received(_letter)
	_build_received_icons()
	var width := MAX_WIDTH
	if is_inside_tree():
		width = minf(MAX_WIDTH, get_viewport().get_visible_rect().size.x - 2.0 * (SCREEN_MARGIN + PAPER_PADDING + 2.0))
	_column.custom_minimum_size.x = width
	_scroll.custom_minimum_size.x = width
	_scroll.scroll_vertical = 0
	## Com o texto maior só a carta rola: as respostas ficam sempre à vista.
	var home: Control = _page if BigText.on() else _column
	if _grid.get_parent() != home:
		_grid.reparent(home, false)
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
	## Com o texto maior, cima e baixo rolam a carta em todo passo (esquerda, direita
	## e Tab andam pelas respostas).
	if (_step == Step.KEEP or BigText.on()) and (event.is_action(&"ui_up") or event.is_action(&"ui_down")):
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
	## Com o texto maior, quatro colunas partiriam "Espirituais" no meio.
	_clear_buttons(3 if BigText.on() else 4)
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
	_received_icons.visible = _received.visible


func _build_received_icons() -> void:
	for child in _received_icons.get_children():
		_received_icons.remove_child(child)
		child.queue_free()
	if _letter.coins > 0:
		_received_icons.add_child(ItemIcon.rect(ItemIcon.coins()))
	if _letter.gift_id != &"" and _letter.gift_amount > 0:
		_received_icons.add_child(ItemIcon.rect(ItemIcon.of_id(_letter.gift_id)))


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
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	if _grid.get_parent() == _page:
		limit -= _grid.get_combined_minimum_size().y + _page.get_theme_constant("separation")
	var height := minf(_column.get_combined_minimum_size().y, limit)
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height


func _make_label(variation: StringName) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = variation
	_column.add_child(label)
	return label
